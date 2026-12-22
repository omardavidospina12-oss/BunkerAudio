// Prueba automática con capturas (solo con --dart-define=DIAG=f4): mejoras de la radio
// (Explorar el mundo, Sorpréndeme) y F4 (letra sincronizada y karaoke).
// Usa las señales "DRF2 CAPTURA" / "DRF2 FIN" para que el PC tome las capturas.
// La base de datos del usuario la respalda y restaura el PC.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../data/lyrics/lrclib.dart';
import '../data/lyrics/lyrics.dart';
import '../data/radio/radio_browser.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

const f4TestEnabled = String.fromEnvironment('DIAG') == 'f4';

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

Future<void> runF4Test(DrAudioHandler h, YoutubeRepository repo, RadioBrowser api, LyricsStore lyrics) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(4000);
  _log('INICIO');
  try {
    // ------------------------------------------------------------ radio
    appRouter.go('/radio');
    await _capture('radio');
    unawaited(appRouter.push('/radio/mundo'));
    await _capture('mundo', waitMs: 5000);
    unawaited(appRouter.push('/radio/mundo/JP'));
    await _capture('mundo_japon', waitMs: 5000);
    appRouter.go('/radio');

    // Sorpréndeme: igual que el botón (emisora al azar, salta las que no suenan).
    var sw = Stopwatch()..start();
    final list = await api.random();
    check(list.isNotEmpty, 'Sorpréndeme: ${list.length} emisoras al azar en ${sw.elapsedMilliseconds} ms');
    final before = h.startTimings.value.length;
    sw = Stopwatch()..start();
    await h.playRadio(list, 0, skipBroken: true);
    final took = await _waitSound(h, before, seconds: 60);
    check(took != null, 'Sorpréndeme suena en ${sw.elapsedMilliseconds} ms '
        '(${h.mediaItem.value?.album ?? '-'})');
    await _wait(4000);
    await _capture('sorprendeme_radio');
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('sorprendeme');
    if (appRouter.canPop()) appRouter.pop();
    await h.pause();

    // ------------------------------------------------------------ letra
    sw = Stopwatch()..start();
    final found = (await repo.search('Juanes La Camisa Negra')).where((t) => !t.isLong).toList();
    check(found.isNotEmpty, 'búsqueda de la canción: ${found.length}');
    final t = found.first;
    _log('pidiendo letra');
    final l = await lyrics.get(t).timeout(const Duration(seconds: 90));
    _log('letra recibida');
    check(l.status == LyricsStatus.synced,
        'letra: ${l.status.name}, ${l.lines.length} líneas en ${sw.elapsedMilliseconds} ms');
    final b = h.startTimings.value.length;
    await h.playTracks([t], 0);
    check(await _waitSound(h, b, seconds: 60) != null, 'la canción suena');
    // A una parte con letra (la primera línea con texto + 20 s).
    final first = l.lines.indexWhere((x) => x.text.isNotEmpty);
    if (first >= 0) await h.seek(l.lines[first].time + const Duration(seconds: 20));
    await _wait(2000);
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('reproduciendo');
    unawaited(appRouter.push('/letra'));
    await _capture('letra', waitMs: 4000);
    await _capture('letra_2', waitMs: 4000);
    if (appRouter.canPop()) appRouter.pop();
    unawaited(appRouter.push('/karaoke'));
    await _capture('karaoke', waitMs: 3000);
    // Los controles se esconden solos: segunda captura sin ellos.
    await _capture('karaoke_2', waitMs: 5000);
    while (appRouter.canPop()) {
      appRouter.pop();
      await _wait(300);
    }
    await h.pause();
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
