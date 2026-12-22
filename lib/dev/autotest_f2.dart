// Prueba automática de la F2 (solo con --dart-define=DIAG=f2).
// Recorre favoritas, listas, descargas, biblioteca, historial y mixes sin tocar la pantalla.
// Escribe "DRF2 CAPTURA <nombre>" (el PC toma la captura) y "DRF2 RED OFF/ON" (el PC
// apaga o enciende Wi-Fi y datos para probar las descargas sin internet).
// Al final borra todo lo de prueba y restaura los ajustes del usuario.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/router.dart';
import '../data/downloads/download_manager.dart';
import '../data/library/library_repository.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';
import '../widgets/playlist_picker.dart';

const f2TestEnabled = String.fromEnvironment('DIAG') == 'f2';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<Duration?> _waitSound(DrAudioHandler h, int before) async {
  try {
    final l = await h.startTimings.firstWhere((l) => l.length > before).timeout(const Duration(seconds: 90));
    return l.first.elapsed;
  } on TimeoutException {
    return null;
  }
}

Future<void> runF2Test(DrAudioHandler h, YoutubeRepository repo, LibraryRepository lib, DownloadManager dl,
    SharedPreferences prefs, Map<String, bool> savedPrefs) async {
  final failures = <String>[];
  final baseDownloads = <String>{};
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  try {
    await _wait(3000);
    // No se toca lo del usuario: se anota lo que ya había y el PC restaura la base al final.
    baseDownloads.addAll(lib.downloadedSongs.map((t) => t.id));
    final baseLiked = lib.likedSongs.length;
    final baseLists = (await lib.playlists()).length;
    final baseHistory = (await lib.history()).length;
    _log('INICIO');

    // 0) Diálogo "Nueva lista" → "Crear": no debe haber errores (pantalla roja).
    var flutterErrors = 0;
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (d) {
      flutterErrors++;
      _log('ERROR FLUTTER ${d.exceptionAsString()}');
      prevOnError?.call(d);
    };
    appRouter.go('/biblioteca');
    await _wait(1500);
    final ctx = rootNavigatorKey.currentContext!;
    // ignore: use_build_context_synchronously
    final dialog = promptName(ctx, title: 'Nueva lista', action: 'Crear');
    await _wait(1200);
    _log('CAPTURA dialogo');
    await _wait(1500);
    rootNavigatorKey.currentState!.pop('Lista del diálogo');
    final name = await dialog;
    if (name != null) await lib.createPlaylist(name);
    await _wait(1500);
    FlutterError.onError = prevOnError;
    check(flutterErrors == 0 && name == 'Lista del diálogo', 'diálogo Nueva lista sin errores ($flutterErrors)');

    // 1) Búsqueda con videos largos al final y etiquetas.
    appRouter.go('/buscar?q=${Uri.encodeQueryComponent('Joe Arroyo concierto')}');
    final concert = await repo.search('Joe Arroyo concierto');
    final longs = concert.where((t) => t.isLong).toList();
    _log('búsqueda "Joe Arroyo concierto": ${concert.length} resultados, ${longs.length} largos: '
        '${longs.map((t) => '[${t.label}] ${t.title}').take(3).join(' / ')}');
    await _capture('buscar_largos', waitMs: 4000);

    appRouter.go('/buscar?q=${Uri.encodeQueryComponent('Joe Arroyo')}');
    final salsa = (await repo.search('Joe Arroyo')).where((t) => !t.isLong).toList();
    for (final t in salsa.take(8)) {
      _log('limpieza: "${t.artist}" | "${t.title}"');
    }
    await _capture('buscar', waitMs: 4000);

    // 2) Me gusta (6 canciones).
    final toLike = salsa.where((t) => !lib.isLiked(t.id)).take(4).toList();
    for (final t in toLike) {
      await h.toggleLike(t);
    }
    check(lib.likedSongs.length == baseLiked + toLike.length, 'Me gusta: +${lib.likedSongs.length - baseLiked}');

    // 3) Listas: crear, añadir, reordenar, quitar, renombrar.
    final pl = await lib.createPlaylist('Salsa para probar');
    for (final t in salsa.take(5)) {
      await lib.addToPlaylist(pl, t);
    }
    var items = await lib.playlistTracks(pl);
    final firstId = items.first.track.id;
    await lib.reorderPlaylist(pl, [for (final e in items.reversed) e.itemId]);
    items = await lib.playlistTracks(pl);
    check(items.last.track.id == firstId, 'reordenar lista (la 1.ª pasó al final)');
    await lib.removeFromPlaylist(items.first.itemId);
    await lib.renamePlaylist(pl, 'Salsa brava');
    items = await lib.playlistTracks(pl);
    check(items.length == 4 && await lib.playlistName(pl) == 'Salsa brava', 'quitar y renombrar lista');
    final pl2 = await lib.createPlaylist('Para borrar');
    await lib.deletePlaylist(pl2);
    check((await lib.playlists()).length == baseLists + 2, 'borrar lista');

    // 4) Descargas: 2 canciones en cola con progreso.
    final toDownload = salsa.where((t) => !baseDownloads.contains(t.id)).take(2).toList();
    dl.enqueue(toDownload);
    appRouter.go('/biblioteca/descargas');
    await _capture('descargas_progreso', waitMs: 9000);
    final sw = Stopwatch()..start();
    while (dl.pending > 0 && sw.elapsed.inSeconds < 240) {
      await _wait(1000);
    }
    check(dl.pending == 0 && toDownload.every((t) => lib.localUri(t.id) != null),
        'descargas: 2 en ${sw.elapsed.inSeconds} s '
        '(${dl.tasks.map((t) => t.error).join(', ')})');
    for (final t in lib.downloadedSongs) {
      _log('descargada: "${t.artist}" | "${t.title}" | álbum ${t.album} | ${t.localUri}');
    }
    await _capture('descargas_listas');

    // 4b) Prioridad: tocar una canción con 2 precargas y 2 descargas en marcha.
    final busy = (await repo.search('Guns N Roses')).where((t) => !t.isLong).toList();
    dl.enqueue([busy[1], busy[2]]);
    repo.invalidate(busy[3].id);
    repo.invalidate(busy[4].id);
    repo.prefetch(busy[3].id);
    repo.prefetch(busy[4].id);
    await _wait(1500);
    repo.invalidate(busy[0].id);
    var before0 = h.startTimings.value.length;
    await h.playTracks([busy[0]], 0);
    final prio = await _waitSound(h, before0);
    check(prio != null && prio < const Duration(seconds: 25),
        'canción pedida con precargas y descargas en marcha: ${prio?.inMilliseconds} ms');
    await h.pause();
    while (dl.pending > 0) {
      await _wait(1000);
    }
    for (final t in [busy[1], busy[2]]) {
      final d = lib.byId(t.id);
      if (d != null && d.isDownloaded && !baseDownloads.contains(d.id)) await dl.deleteDownload(d);
    }

    // 5) Sin internet: la descargada suena al instante.
    _log('RED OFF');
    await _wait(6000);
    var before = h.startTimings.value.length;
    await h.playTracks(lib.enrichAll(toDownload), 0);
    final offline = await _waitSound(h, before);
    check(offline != null && offline < const Duration(seconds: 3),
        'descargada sin internet: ${offline?.inMilliseconds} ms');
    await _wait(4000);
    appRouter.push('/reproduciendo');
    await _capture('reproduciendo_descargada', waitMs: 3000);
    _log('NOTIFICACION');
    await _wait(4500);
    // Me gusta desde la notificación (mismo camino que el botón de la notificación).
    final cur = h.current!;
    final wasLiked = lib.isLiked(cur.id);
    await h.customAction('like');
    check(lib.isLiked(cur.id) != wasLiked, 'corazón desde la notificación');
    await h.customAction('like');
    if (appRouter.canPop()) appRouter.pop();
    _log('RED ON');
    // Espera a que vuelva internet (yt-dlp responde una búsqueda).
    for (var k = 0; k < 20; k++) {
      await _wait(3000);
      try {
        await repo.search('Joe Arroyo');
        break;
      } catch (_) {}
    }

    // 6) Historial: escuchar 3 canciones (salto a los 35 s para que cuenten).
    for (final t in salsa.skip(2).take(3)) {
      before = h.startTimings.value.length;
      await h.playTracks([t], 0);
      final took = await _waitSound(h, before);
      _log('suena "${t.title}" en ${took?.inMilliseconds} ms');
      await h.seek(const Duration(seconds: 34));
      await _wait(2500);
    }
    await h.pause();
    await h.stop();
    await _wait(1500);
    final hist = await lib.history();
    check(hist.length >= baseHistory + 4, 'historial: +${hist.length - baseHistory} escuchas');
    appRouter.go('/biblioteca/historial');
    await _capture('historial');

    // 7) Género y biblioteca.
    final baseSalsa = lib.songsByGenre('Salsa').length;
    final noGenre = salsa.where((t) => lib.byId(t.id)?.genre == null).take(3).toList();
    for (final t in noGenre) {
      await lib.setGenre(t, 'Salsa');
    }
    check(lib.songsByGenre('Salsa').length == baseSalsa + noGenre.length, 'género Salsa');
    _log('artistas: ${lib.artists.map((g) => '${g.name} (${g.count})').join(', ')}');
    _log('álbumes: ${lib.albums.map((g) => '${g.name} (${g.count})').join(', ')}');
    appRouter.go('/biblioteca');
    await _capture('biblioteca');
    appRouter.go('/biblioteca/megusta');
    await _capture('megusta');
    appRouter.go('/biblioteca/lista/$pl');
    await _capture('lista');
    appRouter.go('/biblioteca/artistas');
    await _capture('artistas');

    // 8) Mixes en Inicio.
    final mixes = await lib.mixes();
    _log('mixes: ${mixes.map((m) => '${m.title} (${m.tracks.length})').join(', ')}');
    check(mixes.any((m) => m.id == 'daily'), 'mix diario');
    appRouter.go('/');
    await _capture('inicio', waitMs: 3500);
    if (mixes.isNotEmpty) {
      appRouter.go('/mix/${Uri.encodeComponent(mixes.first.id)}');
      await _capture('mix');
    }
  } catch (e, st) {
    failures.add('excepción: $e');
    _log('EXCEPCIÓN $e\n$st');
  } finally {
    _log('RED ON');
    // Limpieza: nada de prueba queda en el celular.
    await h.stop();
    await dl.cancelAll();
    // Solo se borran los archivos que descargó la prueba (la base la restaura el PC).
    for (final t in lib.downloadedSongs.where((t) => !baseDownloads.contains(t.id))) {
      await dl.deleteDownload(t);
    }
    await h.setShuffleMode(AudioServiceShuffleMode.none);
    for (final e in savedPrefs.entries) {
      await prefs.setBool(e.key, e.value);
    }
    appRouter.go('/');
    _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
  }
}
