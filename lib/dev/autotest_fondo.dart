// Prueba de "buscar en mi música", la barra de filtro y el fondo de toda la app
// (solo con --dart-define=DIAG=fondo). Letra al 130 % (y acostado), capturas de cada pantalla
// con cada fondo, y revisa que nada se desborde. El PC respalda y restaura los datos del usuario.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../app/test_hooks.dart';
import '../core/app_settings.dart';
import '../core/title_parser.dart';
import '../data/library/library_filter.dart';
import '../data/library/library_repository.dart';
import '../player/dr_audio_handler.dart';
import '../widgets/app_backdrop.dart';

const fondoTestEnabled = String.fromEnvironment('DIAG') == 'fondo';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(350);
  }
}

Future<void> runFondoTest(DrAudioHandler h, LibraryRepository lib) async {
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

  await _wait(7000);
  _log('INICIO');
  final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!, listen: false);
  final settings = container.read(appSettingsProvider.notifier);
  final bgBefore = container.read(appSettingsProvider).background;

  Future<void> shot(String route, String name, {int wait = 2200, bool push = false}) async {
    overflows.clear();
    if (push) {
      unawaited(appRouter.push(route));
    } else {
      appRouter.go(route);
    }
    await _wait(wait);
    check(overflows.isEmpty, '$name ($route)${overflows.isEmpty ? '' : ': OVERFLOW ${overflows.toSet().join(' / ')}'}');
    _log('CAPTURA $name');
    await _wait(2200);
    if (push) await _popAll();
  }

  try {
    // ------------------------------------------------ datos
    final all = await lib.searchableSongs();
    // Una canción del celular con carátula, para el fondo "Colores de la carátula".
    final song = lib.localSongs.where((t) => t.artist.isNotEmpty && !t.isLongMix).firstOrNull ?? lib.localSongs.firstOrNull;
    final artistWord = song == null
        ? 'a'
        : normalizeName(song.artist).split(' ').firstWhere((w) => w.length > 3, orElse: () => normalizeName(song.title));
    _log('palabra de búsqueda: "$artistWord"');

    final mine = applyLibraryFilter(lib, all, LibraryFilter(query: artistWord, sort: LibrarySort.recent));
    check(mine.isNotEmpty && mine.every((t) => trackMatches(t, searchWords(artistWord))),
        'buscar en mi música "$artistWord": ${mine.length} canciones, todas coinciden');
    final byName = applyLibraryFilter(lib, all, const LibraryFilter(sort: LibrarySort.name));
    var sorted = true;
    for (var i = 1; i < byName.length; i++) {
      if (normalizeName(byName[i - 1].title).compareTo(normalizeName(byName[i].title)) > 0) sorted = false;
    }
    check(sorted && byName.length == all.length, 'orden por nombre: ${byName.length} canciones en orden');
    final played = applyLibraryFilter(lib, all, const LibraryFilter(sort: LibrarySort.mostPlayed));
    var desc = true;
    for (var i = 1; i < played.length; i++) {
      if (lib.playCountOf(played[i - 1]) < lib.playCountOf(played[i])) desc = false;
    }
    check(desc, 'más escuchadas: de más a menos (la primera, ${played.isEmpty ? 0 : lib.playCountOf(played.first)} veces)');
    final genres = await lib.genres();
    final genre = genres.where((g) => g.count > 0).firstOrNull;
    if (genre != null) {
      final g = applyLibraryFilter(lib, all, LibraryFilter(genre: genre.name));
      check(g.isNotEmpty && g.every((t) => normalizeName(t.genre) == normalizeName(genre.name)),
          'género "${genre.name}": ${g.length} canciones, todas de ese género');
    }
    final lists = await lib.playlists();

    if (song != null) {
      await h.playTracks([song], 0);
      await _wait(2500);
      await h.pause();
    }

    // ------------------------------------------------ pantallas nuevas con letra grande
    debugTextScale.value = 1.3;
    settings.setBackground('cover');
    await _wait(3000);
    if (song != null) {
      final img = container.read(blurredCoverProvider(song.id)).value;
      check(img != null, 'carátula difuminada para el fondo: ${img == null ? 'no hay' : '${img.width}×${img.height}'}');
    }
    final q = Uri.encodeQueryComponent(artistWord);
    await shot('/buscar?q=$q&en=all', 'buscar_todo', wait: 12000);
    await shot('/buscar?q=$q&en=mine', 'buscar_mi_musica');
    await shot('/buscar?q=zzqqxx&en=mine', 'buscar_mi_musica_sin_resultados');
    await shot('/biblioteca', 'biblioteca');
    await shot('/biblioteca?orden=name', 'biblioteca_por_nombre');
    await shot('/biblioteca?orden=mostPlayed', 'biblioteca_mas_escuchadas');
    if (genre != null) await shot('/biblioteca?genero=${Uri.encodeQueryComponent(genre.name)}', 'biblioteca_genero');
    await shot('/biblioteca/megusta', 'tus_me_gusta');
    await shot('/biblioteca/descargas', 'descargas');
    await shot('/biblioteca/celular', 'en_tu_celular');
    if (lists.isNotEmpty) await shot('/biblioteca/lista/${lists.first.id}', 'lista');

    // ------------------------------------------------ el fondo en toda la app
    for (final (route, name) in [('/', 'inicio'), ('/radio', 'radio'), ('/ajustes', 'ajustes')]) {
      await shot(route, 'caratula_$name');
    }
    await shot('/reproduciendo', 'caratula_reproduciendo', push: true);
    for (final bg in ['azul', 'aurora', 'atardecer', 'noche', 'negro']) {
      settings.setBackground(bg);
      await _wait(800);
      await shot('/', '${bg}_inicio');
      await shot('/biblioteca', '${bg}_biblioteca');
    }
    await shot('/reproduciendo', 'negro_reproduciendo', push: true);

    // ------------------------------------------------ acostado: solo que nada se desborde
    settings.setBackground('cover');
    for (final scale in [1.0, 1.3]) {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft]);
      debugTextScale.value = scale;
      await _wait(2500);
      for (final route in [
        '/buscar?q=$q&en=all',
        '/buscar?q=$q&en=mine',
        '/biblioteca',
        '/biblioteca?orden=name',
        '/biblioteca/megusta',
        '/biblioteca/descargas',
        '/biblioteca/celular',
        if (lists.isNotEmpty) '/biblioteca/lista/${lists.first.id}',
      ]) {
        overflows.clear();
        appRouter.go(route);
        await _wait(route.contains('en=all') ? 6000 : 1800);
        check(overflows.isEmpty,
            'acostado ${(scale * 100).round()} % $route${overflows.isEmpty ? '' : ': OVERFLOW ${overflows.toSet().join(' / ')}'}');
        if (overflows.isNotEmpty) {
          _log('CAPTURA acostado_${(scale * 100).round()}${route.replaceAll(RegExp('[/?=&]'), '_')}');
          await _wait(2200);
        }
      }
    }
    _log('CAPTURA acostado_ultima_pantalla');
    await _wait(2200);
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  debugTextScale.value = null;
  await SystemChrome.setPreferredOrientations([]);
  settings.setBackground(bgBefore);
  FlutterError.onError = prevOnError;
  await _popAll();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas (${failures.length}): ${failures.join(' | ')}');
}
