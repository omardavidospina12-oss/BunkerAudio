// Prueba automática con capturas (solo con --dart-define=DIAG=extras y UPDATE_REPO=...):
// aviso de actualizaciones, copia de seguridad (exportar e importar de ida y vuelta),
// temporizador para dormir (bajada de volumen y "al terminar la canción") y "Buscar letra" a mano.
// La base de datos y los ajustes del usuario los respalda y restaura el PC.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/router.dart';
import '../data/backup/backup_service.dart';
import '../data/library/library_repository.dart';
import '../data/lyrics/lrclib.dart';
import '../data/lyrics/lyrics.dart';
import '../data/models/track.dart';
import '../data/radio/radio_repository.dart';
import '../data/updates/update_checker.dart';
import '../data/youtube/youtube_repository.dart';
import '../features/lyrics/manual_lyrics.dart';
import '../features/settings/update_dialog.dart';
import '../player/dr_audio_handler.dart';

const extrasTestEnabled = String.fromEnvironment('DIAG') == 'extras';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<Duration?> _waitSound(DrAudioHandler h, int before, {int seconds = 60}) async {
  try {
    final l = await h.startTimings.firstWhere((l) => l.length > before).timeout(Duration(seconds: seconds));
    return l.first.elapsed;
  } on TimeoutException {
    return null;
  }
}

/// Cierra diálogos y hojas abiertos sobre la app.
Future<void> _closePopups() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(300);
  }
}

/// Un WidgetRef cualquiera del árbol (para abrir hojas que lo piden).
WidgetRef? _anyRef() {
  WidgetRef? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is WidgetRef) {
      found = e as WidgetRef;
      return;
    }
    e.visitChildren(visit);
  }

  (rootNavigatorKey.currentContext as Element?)?.visitChildren(visit);
  return found;
}

Future<void> runExtrasTest(DrAudioHandler h, YoutubeRepository yt, LibraryRepository lib, RadioRepository radio,
    LyricsStore lyrics, SharedPreferences prefs) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(9000);
  _log('INICIO');
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    debugPrint('DRERR ${d.exceptionAsString()} | ${d.stack.toString().split('\n').take(8).join(' / ')}');
    prevOnError?.call(d);
  };
  try {
    // ------------------------------------------------------------ actualizaciones
    // Al abrir, la app ya debió revisar (una vez al día) y mostrar el aviso.
    await _capture('aviso_al_abrir', waitMs: 500);
    check(prefs.getInt('update.lastCheck') != null, 'revisión diaria al abrir: hecha');
    await _closePopups();
    final checker = UpdateChecker(prefs);
    check(await checker.checkDaily() == null, 'segunda revisión el mismo día: no vuelve a avisar');
    final r = await checker.check();
    check(r is UpdateAvailable && r.release.apkUrl != null,
        'buscar actualizaciones: ${switch (r) { UpdateAvailable(:final release, :final current) => 'nueva ${release.version} (tienes $current), APK ${release.apkSize} bytes', _ => '$r' }}');
    check(UpdateChecker.isNewer('1.0.1', '1.0.0') && !UpdateChecker.isNewer('1.0.0', '1.0.0') &&
        UpdateChecker.isNewer('v2.0', '1.9.9') && !UpdateChecker.isNewer('1.0.0-beta', '1.0.0'),
        'comparación de versiones');
    appRouter.go('/ajustes');
    await _wait(800);
    unawaited(appRouter.push('/ajustes/acerca'));
    await _capture('acerca');
    if (r is UpdateAvailable) {
      unawaited(showUpdateDialog(rootNavigatorKey.currentContext!, r));
      await _capture('aviso_boton');
      await _closePopups();
    }
    appRouter.go('/ajustes');

    // ------------------------------------------------------------ copia de seguridad
    final backup = BackupService(lib, radio, prefs);
    var sw = Stopwatch()..start();
    final json = await backup.exportJson();
    final data = BackupService.parse(json);
    final s1 = BackupService.summary(data);
    check(json.length > 100, 'exportar: ${(json.length / 1024).toStringAsFixed(0)} KB en ${sw.elapsedMilliseconds} ms · $s1');
    final likedBefore = lib.likedSongs.length;
    final downloadedBefore = lib.downloadedSongs.length;
    sw = Stopwatch()..start();
    await backup.import(data);
    final s2 = await backup.currentSummary();
    check(s1.toString() == s2.toString() && lib.likedSongs.length == likedBefore &&
        lib.downloadedSongs.length == downloadedBefore,
        'importar de ida y vuelta en ${sw.elapsedMilliseconds} ms: $s2 · descargas $downloadedBefore → ${lib.downloadedSongs.length}');
    var rejected = false;
    try {
      BackupService.parse(jsonEncode({'hola': 1}));
    } on BackupException {
      rejected = true;
    }
    check(rejected, 'archivo ajeno: rechazado');
    await _capture('ajustes_copia', waitMs: 1500);

    // ------------------------------------------------------------ temporizador
    final song = (await yt.searchPage('Juanes La Camisa Negra', 0)).where((t) => !t.isLong).first;
    var before = h.startTimings.value.length;
    await h.playTracks([song], 0);
    check(await _waitSound(h, before) != null, 'temporizador: suena "${song.title}"');
    // 45 s: los últimos 30 baja el volumen.
    h.setSleepTimer(after: const Duration(seconds: 45));
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('temporizador_cuenta', waitMs: 3000);
    for (var i = 0; i < 40 && (h.sleepRemaining()?.inSeconds ?? 0) > 12; i++) {
      await _wait(1000);
    }
    final vol = h.sleepVolume;
    check(vol < .6 && vol > 0 && h.playbackState.value.playing, 'bajando el volumen: ${(vol * 100).round()} % a ${h.sleepRemaining()?.inSeconds} s del final');
    await _capture('temporizador_bajando', waitMs: 300);
    for (var i = 0; i < 25 && h.playbackState.value.playing; i++) {
      await _wait(1000);
    }
    check(!h.playbackState.value.playing && h.sleepTimer.value == null && h.sleepVolume == 1,
        'pausó a tiempo y dejó el volumen normal (${(h.sleepVolume * 100).round()} %)');

    // "Al terminar la canción": no debe pasar a la siguiente.
    final two = (await yt.searchPage('Juanes A Dios le pido', 0)).where((t) => !t.isLong).take(2).toList();
    before = h.startTimings.value.length;
    await h.playTracks([song, ...two], 0);
    check(await _waitSound(h, before) != null, 'al terminar: suena la primera de ${h.tracks.length}');
    h.setSleepTimer(endOfTrack: true);
    await _capture('temporizador_fin', waitMs: 2000);
    final d = h.mediaItem.value?.duration;
    if (d != null) await h.seek(d - const Duration(seconds: 4));
    for (var i = 0; i < 20 && h.playbackState.value.playing; i++) {
      await _wait(1000);
    }
    await _wait(2500);
    check(!h.playbackState.value.playing && h.index == 0 && h.sleepTimer.value == null,
        'al terminar la canción: pausó sin pasar a la siguiente (índice ${h.index})');
    await _closePopups();

    // ------------------------------------------------------------ buscar letra a mano
    const fake = Track(id: 'drtest:letra', title: 'Camisa negra (en vivo xyz)', artist: 'Artista raro', duration: Duration(seconds: 216));
    final none = await lyrics.get(fake);
    _log('sin corrección: ${none.status.name}');
    sw = Stopwatch()..start();
    final found = await lyrics.searchManual('La Camisa Negra', 'Juanes', duration: fake.duration);
    check(found.isNotEmpty, 'búsqueda a mano: ${found.length} resultados en ${sw.elapsedMilliseconds} ms; 1º '
        '"${found.firstOrNull?.title} · ${found.firstOrNull?.artist}" ${found.firstOrNull?.synced == true ? 'sincronizada' : ''}');
    if (found.isNotEmpty) {
      await lyrics.useCandidate(fake, found.first, title: 'La Camisa Negra', artist: 'Juanes');
      final l = await lyrics.get(fake);
      final c = await lyrics.correction(fake.id);
      check(l.status == LyricsStatus.synced || l.status == LyricsStatus.plain,
          'letra elegida guardada: ${l.status.name}, ${l.lines.length} líneas');
      check(c?.title == 'La Camisa Negra' && c?.artist == 'Juanes', 'corrección recordada: ${c?.title} · ${c?.artist}');
      // "Buscar la letra de nuevo" usa la corrección, no el título original.
      await lyrics.refresh(fake);
      final again = await lyrics.get(fake);
      check(again.status == LyricsStatus.synced || again.status == LyricsStatus.plain,
          'al buscar de nuevo usa la corrección: ${again.status.name}');
    }
    // La hoja de búsqueda sobre la pantalla de letra.
    before = h.startTimings.value.length;
    await h.playTracks([song], 0);
    await _waitSound(h, before);
    unawaited(appRouter.push('/letra'));
    await _wait(3000);
    final ref = _anyRef();
    if (ref != null) {
      unawaited(showManualLyricsSearch(rootNavigatorKey.currentContext!, ref, song));
      await _capture('buscar_letra', waitMs: 2500);
    } else {
      check(false, 'no se encontró WidgetRef para abrir la hoja');
    }
    await _closePopups();
    await h.pause();
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  await _closePopups();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
