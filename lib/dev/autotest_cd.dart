// Prueba con capturas (solo con --dart-define=DIAG=cd): carátulas de la música del celular
// (de internet, con caché), título y artista desde el nombre del archivo, y la búsqueda en
// la biblioteca. La base de datos y los ajustes del usuario los respalda y restaura el PC.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../data/covers/cover_finder.dart';
import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../player/dr_audio_handler.dart';

const cdTestEnabled = String.fromEnvironment('DIAG') == 'cd';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(300);
  }
}

/// Lleva a la vista el texto [text] de la pantalla actual.
Future<bool> _scrollTo(String text) async {
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    final w = e.widget;
    if (w is Text && w.data == text) {
      found = e;
      return;
    }
    e.visitChildren(visit);
  }

  ScrollableState? scroll;
  void findScroll(Element e) {
    if (scroll != null) return;
    if (e is StatefulElement && e.state is ScrollableState) {
      scroll = e.state as ScrollableState;
      return;
    }
    e.visitChildren(findScroll);
  }

  // Las listas largas construyen sus filas al bajar: se baja hasta que aparezca.
  for (var i = 0; i < 20 && found == null; i++) {
    (rootNavigatorKey.currentContext as Element?)?.visitChildren(visit);
    if (found != null) break;
    scroll = null;
    (rootNavigatorKey.currentContext as Element?)?.visitChildren(findScroll);
    final p = scroll?.position;
    if (p == null) break;
    p.jumpTo((p.pixels + 500).clamp(0, p.maxScrollExtent));
    await _wait(250);
  }
  if (found == null) return false;
  await Scrollable.ensureVisible(found!, alignment: .1);
  return true;
}

Future<void> runCdTest(DrAudioHandler h, LibraryRepository lib) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(6000);
  _log('INICIO');
  try {
    // ------------------------------------------------------------ nombres de archivo
    for (final (file, title, artist) in [
      ('Juanes - La Camisa Negra (Official Video).mp3', 'La Camisa Negra', 'Juanes'),
      ('Héctor Lavoe – El Cantante [AbCdEfGhIjK].m4a', 'El Cantante', 'Héctor Lavoe'),
      ('Zeitgeist.mp3', 'Zeitgeist', null),
      ('Soda Stereo - De Música Ligera ｜ LETRA.mp3', 'De Música Ligera', 'Soda Stereo'),
    ]) {
      final g = guessFromFileName(file);
      check(g.title == title && g.artist == artist, 'nombre "$file" → "${g.title}" de ${g.artist}');
    }

    // ------------------------------------------------------------ carátulas
    if (lib.localCount == 0 && await localMusic.hasPermission()) lib.setLocalSongs(await localMusic.scan());
    final local = lib.localSongs;
    final unknown = local.where((t) => t.artist == 'Artista desconocido').length;
    _log('música del celular: ${local.length} canciones, $unknown sin artista');
    var inFile = 0, online = 0, none = 0;
    final withOnline = <String>[];
    final sw = Stopwatch()..start();
    for (final t in local.take(60)) {
      if (await localMusic.art(t.id) != null) {
        inFile++;
        continue;
      }
      final c = await coverFinder.coverFor(t);
      if (c == null) {
        none++;
      } else {
        online++;
        withOnline.add(t.id);
      }
    }
    check(online > 0, 'de 60: $inFile con carátula en el archivo, $online encontradas en internet, '
        '$none sin carátula (${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)} s)');
    // Segunda vez: sale de la caché, sin red.
    sw.reset();
    for (final id in withOnline) {
      await coverFinder.coverFor(local.firstWhere((t) => t.id == id));
    }
    check(sw.elapsedMilliseconds < 2000, 'otra vez desde la caché: ${sw.elapsedMilliseconds} ms');
    final pending = await coverFinder.pendingEmbeds();
    _log('pendientes de guardar en archivos: ${pending.length}');

    appRouter.go('/biblioteca');
    await _capture('biblioteca');
    appRouter.go('/biblioteca/celular');
    await _capture('celular', waitMs: 5000);

    // ------------------------------------------------------------ búsqueda en la biblioteca
    final all = await lib.searchableSongs();
    _log('para buscar: ${all.length} canciones');
    appRouter.go('/biblioteca?q=salsa');
    await _capture('buscar_salsa', waitMs: 3500);
    appRouter.go('/biblioteca?orden=artist');
    await _capture('buscar_artista', waitMs: 3500);
    appRouter.go('/biblioteca?orden=recent');
    await _capture('buscar_recientes', waitMs: 3500);

    // ------------------------------------------------------------ reproduciendo y notificación
    if (withOnline.isNotEmpty) {
      final t = local.firstWhere((t) => t.id == withOnline.first);
      appRouter.go('/');
      await h.playTracks([t], 0);
      await _wait(2500);
      check(h.mediaItem.value?.artUri != null, 'notificación con carátula: ${h.mediaItem.value?.artUri}');
      unawaited(appRouter.push('/reproduciendo'));
      await _capture('reproduciendo', waitMs: 4000);
      _log('NOTIFICACION');
      await _wait(4500);
      await h.pause();
      await _popAll();
    }

    // ------------------------------------------------------------ ajustes
    appRouter.go('/ajustes');
    await _wait(1200);
    check(await _scrollTo('Carátulas de tu música'), 'sección de carátulas en Ajustes');
    await _capture('ajustes', waitMs: 1500);
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  await _popAll();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
