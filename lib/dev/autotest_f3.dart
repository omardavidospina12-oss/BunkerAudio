// Prueba automática de la F3 (solo con --dart-define=DIAG=f3): radio y música del celular.
// Usa las mismas señales que la F2 ("DRF2 CAPTURA", "DRF2 NOTIFICACION") para que el PC
// tome capturas. No imprime nombres de archivos del usuario: solo cantidades y tiempos.
// La base de datos del usuario la respalda y restaura el PC.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/router.dart';
import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../data/radio/radio_browser.dart';
import '../data/radio/radio_repository.dart';
import '../player/dr_audio_handler.dart';

const f3TestEnabled = String.fromEnvironment('DIAG') == 'f3';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<Duration?> _waitSound(DrAudioHandler h, int before, {int seconds = 30}) async {
  try {
    final l = await h.startTimings.firstWhere((l) => l.length > before).timeout(Duration(seconds: seconds));
    return l.first.elapsed;
  } on TimeoutException {
    return null;
  }
}

Future<void> runF3Test(DrAudioHandler h, LibraryRepository lib, RadioRepository radio, RadioBrowser api,
    SharedPreferences prefs) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(4000);
  _log('INICIO');
  final savedCountry = prefs.getString('radio.country');
  try {
    // ---------------------------------------------------------------- radio
    var sw = Stopwatch()..start();
    final top = await api.top('CO');
    check(top.length >= 20, 'populares de Colombia: ${top.length} en ${sw.elapsedMilliseconds} ms');
    _log('primeras: ${top.take(6).map((s) => s.shortName).join(' | ')}');
    sw = Stopwatch()..start();
    final countries = await api.countries();
    check(countries.any((c) => c.code == 'CO' && c.name == 'Colombia'),
        'países: ${countries.length} en ${sw.elapsedMilliseconds} ms');
    final salsa = await api.search('salsa', countryCode: 'CO');
    check(salsa.isNotEmpty, 'buscar "salsa" en Colombia: ${salsa.length}');
    final caracol = await api.search('caracol', countryCode: 'CO');
    check(caracol.isNotEmpty, 'buscar "caracol" por nombre: ${caracol.length}');
    final world = await api.byTag(['vallenato']);
    check(world.isNotEmpty, 'vallenato en todo el mundo: ${world.length}');

    // Sonar: se prueban las 8 primeras para saber cuántas conectan y en cuánto.
    var ok = 0;
    final times = <int>[];
    for (var i = 0; i < 8 && i < top.length; i++) {
      final before = h.startTimings.value.length;
      await h.playRadio(top, i);
      final t = await _waitSound(h, before, seconds: 20);
      if (t != null) {
        ok++;
        times.add(t.inMilliseconds);
      }
      _log('emisora ${i + 1} "${top[i].shortName}" (${top[i].codec} ${top[i].bitrate}): '
          '${t == null ? 'NO SONÓ' : '${t.inMilliseconds} ms'}');
    }
    times.sort();
    check(ok >= 6, 'emisoras que suenan: $ok de 8, mediana ${times.isEmpty ? '-' : times[times.length ~/ 2]} ms');

    // La primera que funcione, para el resto de la prueba.
    var idx = 0;
    for (var i = 0; i < top.length; i++) {
      final before = h.startTimings.value.length;
      await h.playRadio(top, i);
      if (await _waitSound(h, before, seconds: 20) != null) {
        idx = i;
        break;
      }
    }
    await _wait(8000);
    _log('suena: "${h.mediaItem.value?.title}" / "${h.mediaItem.value?.artist}" (con título si la emisora lo envía)');
    check(h.playbackState.value.playing && h.isRadio, 'radio sonando');
    await h.customAction('like');
    check(radio.isFavorite(top[idx].uuid), 'corazón = emisora favorita');
    _log('NOTIFICACION');
    await _wait(5000);
    appRouter.go('/radio');
    await _capture('radio');
    // push devuelve un Future que termina al cerrar la pantalla: no se espera.
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('radio_reproduciendo');
    if (appRouter.canPop()) appRouter.pop();

    // Pausa larga → al volver se reconecta en vivo.
    await h.pause();
    await _wait(2000);
    await h.play();
    await _wait(4000);
    check(h.playbackState.value.playing, 'pausa y seguir');
    final before = h.startTimings.value.length;
    await h.skipToNext();
    final next = await _waitSound(h, before, seconds: 20);
    _log('siguiente emisora: ${next == null ? 'no sonó' : '${next.inMilliseconds} ms'}');
    final recent = await radio.recent();
    check(recent.length >= 2, 'escuchadas hace poco: ${recent.length}');
    final favs = await radio.favorites();
    check(favs.length == 1, 'favoritas: ${favs.length}');
    // Otro país (México) y de vuelta a Colombia.
    final mx = await api.top('MX');
    check(mx.isNotEmpty && mx.every((s) => s.countryCode == 'MX'), 'populares de México: ${mx.length}');
    await h.pause();

    // ---------------------------------------------------------------- música del celular
    final granted = await localMusic.hasPermission();
    check(granted, 'permiso de audio');
    if (granted) {
      sw = Stopwatch()..start();
      final songs = await localMusic.scan();
      final scanMs = sw.elapsedMilliseconds;
      lib.setLocalSongs(songs);
      final unknown = songs.where((t) => t.artist == 'Artista desconocido').length;
      final albums = songs.where((t) => t.album != null).length;
      check(songs.isNotEmpty, 'canciones del celular: ${songs.length} en $scanMs ms '
          '($unknown sin artista, $albums con álbum)');
      check(songs.every((t) => t.duration == null || t.duration! >= const Duration(seconds: 30)), 'todas de 30 s o más');
      _log('biblioteca: ${lib.offlineSongs.length} en el celular, ${lib.artists.length} artistas, '
          '${lib.albums.length} álbumes');
      sw = Stopwatch()..start();
      var withArt = 0;
      for (final t in songs.take(20)) {
        if (await localMusic.art(t.id) != null) withArt++;
      }
      _log('carátulas: $withArt de ${songs.take(20).length} en ${sw.elapsedMilliseconds} ms');
      if (songs.isNotEmpty) {
        final t = songs.first;
        final b = h.startTimings.value.length;
        await h.playTracks(songs.take(5).toList(), 0);
        final took = await _waitSound(h, b);
        check(took != null && took < const Duration(seconds: 3), 'suena una del celular: ${took?.inMilliseconds} ms');
        await _wait(1500);
        _log('carátula en la notificación: ${h.mediaItem.value?.artUri == null ? 'no' : 'sí'}');
        await h.toggleLike(t);
        check(lib.likedSongs.any((x) => x.id == t.id), 'Me gusta a una del celular');
        final pl = await lib.createPlaylist('Prueba F3');
        await lib.addToPlaylist(pl, t);
        final items = await lib.playlistTracks(pl);
        check(items.length == 1 && items.first.track.isOffline, 'en una lista y suena sin internet');
        final mixes = await lib.mixes();
        _log('mixes: ${mixes.map((m) => '${m.title} (${m.tracks.length})').join(', ')}');
        check(mixes.isNotEmpty, 'mixes con música del celular');
        _log('NOTIFICACION');
        await _wait(5000);
        appRouter.go('/biblioteca/celular');
        await _capture('celular');
        appRouter.go('/biblioteca');
        await _capture('biblioteca');
        await h.toggleLike(t);
        await lib.deletePlaylist(pl);
        await h.pause();
      }
    }
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  if (savedCountry == null) {
    await prefs.remove('radio.country');
  } else {
    await prefs.setString('radio.country', savedCountry);
  }
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
