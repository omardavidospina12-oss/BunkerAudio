// Prueba de los géneros automáticos (solo con --dart-define=DIAG=generos): reglas de
// agrupación, género a mano, etiquetas, búsqueda en Deezer/iTunes en segundo plano, filtro
// por género, mixes por género y capturas con letra grande.
// El PC respalda y restaura la base de datos y los ajustes del usuario.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../app/test_hooks.dart';
import '../core/title_parser.dart';
import '../data/genres/genre_finder.dart';
import '../data/genres/genre_rules.dart';
import '../data/library/library_filter.dart';
import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../widgets/playlist_picker.dart';

const generosTestEnabled = String.fromEnvironment('DIAG') == 'generos';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(350);
  }
}

void _visit(void Function(Element) f) {
  void walk(Element e) {
    f(e);
    e.visitChildren(walk);
  }

  (rootNavigatorKey.currentContext as Element?)?.visitChildren(walk);
}

Future<void> runGenerosTest(LibraryRepository lib) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  final overflows = <String>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    final msg = d.exceptionAsString();
    if (msg.contains('overflowed')) overflows.add(msg.split('\n').first);
    prevOnError?.call(d);
  };

  Future<void> shot(String name, {String? route, int wait = 2500}) async {
    overflows.clear();
    if (route != null) appRouter.go(route);
    await _wait(wait);
    check(overflows.isEmpty, 'pantalla $name${overflows.isEmpty ? '' : ': OVERFLOW ${overflows.toSet().join(' / ')}'}');
    _log('CAPTURA $name');
    await _wait(2200);
  }

  await _wait(7000);
  _log('INICIO');
  try {
    // ------------------------------------------------ reglas
    for (final (raw, title, want) in [
      ('Salsa y Tropical', 'x', 'Salsa'),
      ('Urbano latino', 'x', 'Reguetón'),
      ('Latin Urban', 'x', 'Reguetón'),
      ('Rap/Hip Hop', 'x', 'Hip hop/Rap'),
      ('Regional Mexicano', 'x', 'Popular/Rancheras'),
      ('Pop Latino', 'x', 'Pop'),
      ('Dance', 'x', 'Electrónica'),
      ('Rock', 'De música ligera', 'Rock en español'),
      ('Rock', 'Bohemian Rhapsody', 'Rock'),
      ('Heavy Metal', 'x', 'Metal'),
      ('Vallenato', 'x', 'Vallenato'),
      ('Soundtrack', 'x', 'Otros'),
    ]) {
      final got = canonicalGenre(raw, title: title);
      check(got == want, 'regla "$raw" ("$title") → $got (esperado $want)');
    }
    check(canonicalGenre('Latin Music') == null && isVagueLatin('Latin Music'), '"Latin Music" se considera vago');
    for (final (text, want) in [
      ('Mix Vallenato 2024', 'Vallenato'),
      ('2023 House Mix', 'Electrónica'),
      ('House of the Rising Sun', null),
      ('SALSA VIEJA LEGENDARIA Héctor Lavoe', 'Salsa'),
      ('Popurrí de éxitos', null),
    ]) {
      check(genreFromText(text) == want, 'título "$text" → ${genreFromText(text)} (esperado $want)');
    }
    check(LocalMusic.tagGenre('Other', 'x') == null && LocalMusic.tagGenre('(12)', 'x') == null,
        'etiquetas sin sentido ("Other", "(12)") se ignoran');
    check(LocalMusic.tagGenre('Salsa y Tropical', 'x') == 'Salsa', 'etiqueta "Salsa y Tropical" → Salsa');
    check(LocalMusic.tagGenre('Entertainment', 'x') == null && LocalMusic.tagGenre('People & Blogs', 'x') == null,
        'categorías de YouTube ("Entertainment", "People & Blogs") no son géneros');
    check(LocalMusic.tagGenre('Cumbia Villera', 'x') == 'Cumbia', 'etiqueta "Cumbia Villera" → Cumbia');
    check(LocalMusic.tagGenre('Música Andina', 'x') == 'Música Andina', 'etiqueta desconocida "Música Andina" se respeta');

    // ------------------------------------------------ etiquetas de los archivos
    final local = lib.localSongs;
    final tagged = local.where((t) => t.genre != null).length;
    _log('canciones del celular: ${local.length}, con género en la etiqueta o a mano: $tagged');

    // ------------------------------------------------ a mano: gana a todo
    final t = local.firstWhere((t) => !t.isLongMix, orElse: () => local.first);
    final before = t.genre;
    await lib.setGenre(t, 'Bachata');
    check(lib.byId(t.id)?.genre == 'Bachata', 'género a mano "Bachata" en "${t.title}"');
    await lib.setGenre(t, null);
    check(lib.byId(t.id)?.genre == null && !lib.needsAutoGenre(lib.byId(t.id)!),
        'quitar el género a mano: queda sin género y no se le busca otro');

    // ------------------------------------------------ búsqueda en segundo plano
    final all0 = await lib.searchableSongs();
    final missing0 = all0.where(lib.needsAutoGenre).length;
    _log('sin género al empezar: $missing0 de ${all0.length}');
    final started = DateTime.now();
    genreFinder.start(lib);
    await _wait(1500);
    while (genreFinder.running && DateTime.now().difference(started) < const Duration(minutes: 14)) {
      _log('progreso: ${genreFinder.checked} revisadas, ${genreFinder.found} con género, '
          '${DateTime.now().difference(started).inSeconds} s');
      await _wait(30000);
    }
    final stillRunning = genreFinder.running;
    if (stillRunning) genreFinder.enabled = () => false; // se corta para seguir con la prueba
    await _wait(2000);
    final all = await lib.searchableSongs();
    final withGenre = all.where((t) => t.genre != null).length;
    _log('${stillRunning ? 'cortada a los 14 min' : 'terminó'}: ${genreFinder.checked} revisadas, '
        '${genreFinder.found} con género; en la biblioteca $withGenre de ${all.length} tienen género');
    check(genreFinder.found > 0 && withGenre > tagged, 'se encontraron géneros (${genreFinder.found})');
    final counts = <String, int>{};
    for (final t in all) {
      if (t.genre != null) counts[t.genre!] = (counts[t.genre!] ?? 0) + 1;
    }
    final top = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    _log('géneros: ${top.map((e) => '${e.key} ${e.value}').join(', ')}');
    check(counts.keys.where(isYoutubeCategory).isEmpty, 'ninguna categoría de YouTube como género');
    check(counts.keys.where((g) => !appGenres.contains(g)).length <= 5,
        'pocos géneros fuera de la lista (de etiquetas): ${counts.keys.where((g) => !appGenres.contains(g)).join(', ')}');
    check(lib.byId(t.id)?.genre == null, 'la canción con el género quitado a mano sigue sin género');
    if (before != null) await lib.setGenre(t, before);

    // ------------------------------------------------ filtro y mixes
    final genre = top.where((e) => e.key != 'Otros').firstOrNull?.key;
    if (genre != null) {
      final f = applyLibraryFilter(lib, all, LibraryFilter(genre: genre));
      check(f.length == counts[genre] && f.every((t) => normalizeName(t.genre) == normalizeName(genre)),
          'filtro "$genre": ${f.length} canciones, todas de ese género');
    }
    final mixes = await lib.mixes();
    final genreMixes = mixes.where((m) => m.id.startsWith('genre-')).toList();
    _log('mixes por género: ${genreMixes.map((m) => '${m.title} (${m.tracks.length})').join(', ')}');
    check(genreMixes.isNotEmpty, 'hay mixes por género (${genreMixes.length})');

    // ------------------------------------------------ capturas con letra grande
    debugTextScale.value = 1.3;
    await _wait(1500);
    await shot('generos_lista', route: '/biblioteca/generos');
    if (genre != null) await shot('biblioteca_genero', route: '/biblioteca?genero=${Uri.encodeQueryComponent(genre)}');
    // La hoja "Género" del filtro, abierta como si se tocara el botón.
    appRouter.go('/biblioteca');
    await _wait(2000);
    ActionChip? chip;
    _visit((e) {
      if (chip == null && e.widget is ActionChip) chip = e.widget as ActionChip;
    });
    chip?.onPressed?.call();
    await shot('filtro_generos_hoja', wait: 2000);
    await _popAll();
    if (genreMixes.isNotEmpty) await shot('mix_genero', route: '/mix/${genreMixes.first.id}');
    // El menú ⋮ → Género (cambiarlo a mano).
    appRouter.go('/biblioteca/celular');
    await _wait(2000);
    BuildContext? ctx;
    WidgetRef? ref;
    _visit((e) {
      if (ctx == null && e.widget is Scaffold && Navigator.maybeOf(e) != rootNavigatorKey.currentState) ctx = e;
      if (ref == null && e is WidgetRef) ref = e as WidgetRef;
    });
    final sample = all.firstWhere((t) => t.genre != null && t.isLocal, orElse: () => all.first);
    if (ctx != null && ref != null) {
      unawaited(showGenrePicker(ctx!, ref!, sample)); // ignore: use_build_context_synchronously
      await shot('menu_genero_a_mano', wait: 2000);
      await _popAll();
    }
    await shot('inicio_mixes', route: '/', wait: 3000);
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  debugTextScale.value = null;
  FlutterError.onError = prevOnError;
  await _popAll();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas (${failures.length}): ${failures.join(' | ')}');
}
