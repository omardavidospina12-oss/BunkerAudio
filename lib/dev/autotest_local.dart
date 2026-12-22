// Prueba con música del celular (solo con --dart-define=DIAG=local), Fase 3 de la 1.0.4.
// Comprueba que la "siguiente preparada" también funciona con archivos locales.
// Cada paso escribe "DRLOCAL <nombre> OK" o "DRLOCAL <nombre> FALLO: motivo". Sin datos: usar en la copia ".prueba".
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../player/dr_audio_handler.dart';

const localTestEnabled = String.fromEnvironment('DIAG') == 'local';

void _log(String m) => debugPrint('DRLOCAL $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<bool> _until(bool Function() cond, {int seconds = 30}) async {
  for (var i = 0; i < seconds * 5; i++) {
    if (cond()) return true;
    await _wait(200);
  }
  return cond();
}

Future<void> runLocalTest(DrAudioHandler h, LibraryRepository lib) async {
  var failures = 0;
  void check(String name, bool ok, [String detail = '']) {
    if (!ok) failures++;
    _log('$name ${ok ? 'OK' : 'FALLO'}${detail.isEmpty ? '' : ': $detail'}');
  }

  _log('INICIO');
  await lib.clearHistory();
  h.autoplayEnabled = () => false;
  if (!await localMusic.hasPermission()) {
    _log('FIN sin permiso de audio');
    return;
  }
  await _wait(6000); // que main termine de registrar la música del celular en la biblioteca
  final all = await localMusic.scan();
  final list = all.where((t) => t.duration != null && t.duration! > const Duration(seconds: 40)).take(5).toList();
  _log('canciones locales: ${all.length}, de prueba: ${list.length}');
  if (list.length < 3) {
    _log('FIN faltan canciones locales (se necesitan 3)');
    return;
  }
  h.errors.listen((e) => _log('error mostrado: $e'));
  bool playing() => h.playbackState.value.playing;
  bool soundedSince(DateTime t) => h.startTimings.value.firstOrNull?.at.isAfter(t) ?? false;
  var preparing = 0;
  h.preparing.listen((p) {
    if (p != null) preparing++;
  });
  Future<void> nearEnd(int s) async {
    final d = h.mediaItem.value?.duration;
    if (d != null) await h.seek(d - Duration(seconds: s));
  }

  // L1: arranque y paso automático a la siguiente.
  var since = DateTime.now();
  unawaited(h.playTracks(list, 0));
  check('L1 arranque', await _until(() => soundedSince(since), seconds: 20));
  await _wait(3000);
  preparing = 0;
  since = DateTime.now();
  await nearEnd(5);
  final adv = await _until(() => h.index == 1, seconds: 20);
  await _wait(1500);
  final gap = soundedSince(since) ? h.startTimings.value.first.elapsed.inMilliseconds : -1;
  check('L1 paso automático', adv && playing() && h.current?.id == list[1].id, 'indice=${h.index} hueco=$gap ms');
  check('L1 sin Preparando…', preparing == 0, 'veces=$preparing');

  // L2: siguiente a mano.
  await _wait(3000);
  await h.skipToNext();
  await _wait(2500);
  check('L2 siguiente', h.index == 2 && playing() && h.current?.id == list[2].id, 'indice=${h.index}');

  // L3: anterior y vuelve a avanzar solo (la lista se rehace).
  await h.skipToPrevious();
  await _wait(2500);
  check('L3 anterior', h.index == 1 && playing(), 'indice=${h.index}');
  await nearEnd(5);
  final adv2 = await _until(() => h.index == 2, seconds: 20);
  await _wait(1500);
  check('L3 avanza otra vez', adv2 && playing(), 'indice=${h.index}');

  // L4: repetir una.
  await h.setRepeatMode(AudioServiceRepeatMode.one);
  await _wait(1500);
  await nearEnd(5);
  await _wait(12000);
  check('L4 repetir una', h.index == 2 && playing() && h.position < const Duration(seconds: 15), 'indice=${h.index} pos=${h.position.inSeconds}s');
  await h.setRepeatMode(AudioServiceRepeatMode.none);

  // L5: temporizador "al terminar la canción".
  await _wait(2000);
  h.setSleepTimer(endOfTrack: true);
  await _wait(2000);
  await nearEnd(5);
  await _wait(15000);
  final idx = h.index;
  check('L5 al terminar la canción', !playing(), 'indice=$idx sonando=${playing()}');
  h.setSleepTimer();

  // L6: historial (cada canción terminada o saltada, una vez).
  await _wait(1500);
  final hist = await lib.history();
  final ids = hist.map((r) => r.track.id).toList();
  check('L6 historial', hist.isNotEmpty && ids.length >= 3, '${hist.length} registros: ${hist.reversed.map((r) => '${r.listened.inSeconds}s').join(' ')}');
  await lib.clearHistory();
  await h.pause();
  _log('FIN fallos=$failures');
}
