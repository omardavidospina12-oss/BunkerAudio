// Prueba de la "siguiente ya preparada" (solo con --dart-define=DIAG=cola), Fase 3 de la 1.0.4.
// Cada escenario escribe "DRCOLA <nombre> OK" o "DRCOLA <nombre> FALLO: motivo".
// No toca la base de datos del usuario: usar en la copia ".prueba".
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/models/track.dart';
import '../data/radio/radio_browser.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

const colaTestEnabled = String.fromEnvironment('DIAG') == 'cola';

void _log(String m) => debugPrint('DRCOLA $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<bool> _until(bool Function() cond, {int seconds = 30}) async {
  for (var i = 0; i < seconds * 5; i++) {
    if (cond()) return true;
    await _wait(200);
  }
  return cond();
}

Future<void> runColaTest(DrAudioHandler h, YoutubeRepository repo, RadioBrowser radioApi) async {
  h.recordHistory = false;
  var failures = 0;
  void check(String name, bool ok, [String detail = '']) {
    if (!ok) failures++;
    _log('$name ${ok ? 'OK' : 'FALLO'}${detail.isEmpty ? '' : ': $detail'}');
  }

  // Sin canciones recomendadas añadidas solas: la cola de cada escenario es la que se arma aquí.
  h.autoplayEnabled = () => false;
  var preparingEvents = 0;
  h.preparing.listen((p) {
    if (p != null) preparingEvents++;
  });
  bool playing() => h.playbackState.value.playing;
  // La lista de tiempos guarda como máximo 12: se compara por la hora del último, no por su tamaño.
  bool soundedSince(DateTime t) => h.startTimings.value.firstOrNull?.at.isAfter(t) ?? false;
  Future<void> nearEnd(int seconds) async {
    final d = h.mediaItem.value?.duration;
    if (d != null) await h.seek(d - Duration(seconds: seconds));
  }

  Future<void> reset() async {
    h.setSleepTimer();
    await h.setRepeatMode(AudioServiceRepeatMode.none);
    await h.setShuffleMode(AudioServiceShuffleMode.none);
  }

  /// Empieza la lista en [start], espera que suene y que la siguiente quede preparada.
  Future<bool> begin(List<Track> list, int start) async {
    await reset();
    final since = DateTime.now();
    unawaited(h.playTracks(list, start));
    final ok = await _until(() => soundedSince(since), seconds: 90);
    await _wait(4000);
    return ok;
  }

  _log('INICIO');
  await repo.autoUpdate();
  final found = await repo.search('Joe Arroyo exitos');
  final list = found.where((t) => t.duration != null && t.duration! < const Duration(minutes: 8) && !t.isLong).take(8).toList();
  _log('canciones de prueba: ${list.length}');
  for (var i = 0; i + 1 < list.length; i += 2) {
    await Future.wait([repo.resolve(list[i].id), repo.resolve(list[i + 1].id)]);
  }
  _log('enlaces listos');

  // S1: al terminar la canción pasa sola a la siguiente, sin "Preparando…" y sin hueco.
  check('S1 arranque', await begin(list, 0));
  preparingEvents = 0;
  var since = DateTime.now();
  await nearEnd(6);
  final advanced = await _until(() => h.index == 1, seconds: 30);
  await _wait(1500);
  final gap = soundedSince(since) ? h.startTimings.value.first.elapsed.inMilliseconds : -1;
  check('S1 paso automático', advanced && h.current?.id == list[1].id && playing(),
      'indice=${h.index} sonando=${playing()} hueco=$gap ms preparandoMostrado=$preparingEvents');
  check('S1 sin Preparando…', preparingEvents == 0, 'veces=$preparingEvents');

  // S2: repetir una → vuelve a empezar la misma, no pasa a la siguiente.
  check('S2 arranque', await begin(list, 0));
  await h.setRepeatMode(AudioServiceRepeatMode.one);
  await _wait(1500);
  await nearEnd(6);
  await _wait(15000);
  check('S2 repetir una', h.index == 0 && playing() && h.position < const Duration(seconds: 20),
      'indice=${h.index} sonando=${playing()} pos=${h.position.inSeconds}s');

  // S3: repetir todas en la última → vuelve a la primera.
  check('S3 arranque', await begin(list.take(3).toList(), 2));
  await h.setRepeatMode(AudioServiceRepeatMode.all);
  await _wait(3000);
  await nearEnd(6);
  final wrapped = await _until(() => h.index == 0, seconds: 30);
  await _wait(1500);
  check('S3 repetir todas', wrapped && playing(), 'indice=${h.index} sonando=${playing()}');

  // S4: "al terminar la canción" → no pasa a la siguiente; se pausa.
  check('S4 arranque', await begin(list, 0));
  h.setSleepTimer(endOfTrack: true);
  await _wait(2500);
  await nearEnd(6);
  await _wait(20000);
  check('S4 al terminar la canción', h.index == 0 && !playing(), 'indice=${h.index} sonando=${playing()}');
  h.setSleepTimer();

  // S5: aleatorio activado con la siguiente preparada → suena la que quedó siguiente; y al quitarlo no se pierde la actual.
  check('S5 arranque', await begin(list, 0));
  await h.setShuffleMode(AudioServiceShuffleMode.all);
  await _wait(3000);
  final expected = h.tracks[1].id;
  await nearEnd(6);
  await _until(() => h.index == 1, seconds: 30);
  await _wait(1500);
  check('S5 aleatorio', h.current?.id == expected && playing(), 'esperada=$expected suena=${h.current?.id}');
  final playingId = h.current?.id;
  await h.setShuffleMode(AudioServiceShuffleMode.none);
  check('S5 quitar aleatorio', h.index >= 0 && h.current?.id == playingId, 'indice=${h.index} id=${h.current?.id}');

  // S6: "reproducir después" con la siguiente preparada → suena la nueva.
  check('S6 arranque', await begin(list, 0));
  h.playNext(list[5]);
  await _wait(3000);
  await nearEnd(6);
  await _until(() => h.index == 1, seconds: 30);
  await _wait(1500);
  check('S6 reproducir después', h.current?.id == list[5].id && playing(), 'suena=${h.current?.id}');

  // S7: quitar de la cola la preparada → suena la siguiente que queda.
  check('S7 arranque', await begin(list, 0));
  await h.removeQueueItemAt(1);
  await _wait(3000);
  await nearEnd(6);
  await _until(() => h.index == 1, seconds: 30);
  await _wait(1500);
  check('S7 quitar de la cola', h.current?.id == list[2].id && playing(), 'suena=${h.current?.id}');

  // S8: "siguiente" con la siguiente preparada.
  check('S8 arranque', await begin(list, 0));
  since = DateTime.now();
  final skipWatch = Stopwatch()..start();
  await h.skipToNext();
  final skipped = await _until(() => soundedSince(since), seconds: 60);
  check('S8 siguiente', skipped && h.index == 1 && h.current?.id == list[1].id && playing(),
      'indice=${h.index} hasta oírse=${skipWatch.elapsedMilliseconds} ms medidor=${h.startTimings.value.firstOrNull?.elapsed.inMilliseconds} ms');

  // S9: de la radio a canciones y de nuevo a la radio (la lista del reproductor se reemplaza).
  final top = await radioApi.top('CO');
  since = DateTime.now();
  await h.playRadio(top, 0);
  check('S9 radio', await _until(() => soundedSince(since), seconds: 30) && h.isRadio, 'emisora=${h.currentStation?.shortName}');
  check('S9 de radio a canciones', await begin(list, 0) && !h.isRadio && playing(), 'indice=${h.index}');
  since = DateTime.now();
  await h.playRadio(top, 0);
  check('S9 de canciones a radio', await _until(() => soundedSince(since), seconds: 30) && h.isRadio && playing());

  // S10: error al final de la canción con la siguiente preparada → pasa a la siguiente con enlace nuevo.
  check('S10 arranque', await begin(list, 0));
  await nearEnd(8);
  await _wait(800);
  h.debugPlaybackError(PlayerException(0, 'Response code: 403', 0));
  final recovered = await _until(() => h.index == 1 && playing() && h.preparing.value == null, seconds: 120);
  check('S10 error al final', recovered && h.current?.id == list[1].id, 'indice=${h.index} sonando=${playing()}');

  // S11: error a mitad de canción con la siguiente preparada → se recupera la misma, sin saltar.
  check('S11 arranque', await begin(list, 2));
  h.debugPlaybackError(PlayerException(0, 'Source error', 0));
  final back = await _until(() => playing() && h.preparing.value == null && h.index == 2, seconds: 120);
  await _wait(3000);
  check('S11 error a mitad', back && h.index == 2 && h.current?.id == list[2].id, 'indice=${h.index} sonando=${playing()}');

  await h.pause();
  _log('FIN fallos=$failures');
}
