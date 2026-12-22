// Prueba con la pantalla apagada (solo con --dart-define=DIAG=pantalla), Fase 3 de la 1.0.4.
// Reproduce canciones del celular y las va cambiando sola cada ~30 s durante unos 4 minutos.
// La persona bloquea el celular a mano y revisa la notificación y los controles de la pantalla
// de bloqueo. Cada paso se anota como "DRPANT ..." con la hora, para comprobar después que
// los cambios ocurrieron con la pantalla apagada. Solo música del celular: usar en la copia ".prueba".
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local/local_music.dart';
import '../player/dr_audio_handler.dart';

const pantallaTestEnabled = String.fromEnvironment('DIAG') == 'pantalla';

void _log(String m) => debugPrint('DRPANT $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> runPantallaTest(DrAudioHandler h) async {
  h.recordHistory = false;
  h.autoplayEnabled = () => false;
  _log('INICIO');
  await _wait(7000);
  if (!await localMusic.hasPermission()) {
    _log('FIN sin permiso de audio');
    return;
  }
  final list = (await localMusic.scan()).where((t) => t.duration != null && t.duration! > const Duration(seconds: 90)).take(6).toList();
  if (list.length < 4) {
    _log('FIN faltan canciones locales');
    return;
  }
  unawaited(h.playTracks(list, 0));
  await _wait(3000);
  _log('LISTO suena "${h.current?.title}" — bloquear el celular ahora (primer cambio en ~75 s)');
  var failures = 0;
  // Margen para que la persona bloquee el celular antes del primer cambio.
  for (var i = 0; i < 60; i += 10) {
    await _wait(10000);
    _log('latido indice=${h.index} sonando=${h.playbackState.value.playing} pos=${h.position.inSeconds}s');
  }
  for (var step = 1; step < list.length; step++) {
    final d = h.mediaItem.value?.duration;
    if (d != null) await h.seek(d - const Duration(seconds: 8));
    var ok = false;
    for (var i = 0; i < 100 && !ok; i++) {
      await _wait(200);
      ok = h.index == step;
    }
    await _wait(1500);
    final playing = h.playbackState.value.playing;
    if (!ok || !playing) failures++;
    _log('cambio $step ${ok && playing ? 'OK' : 'FALLO'}: indice=${h.index} sonando=$playing "${h.current?.title}"');
    for (var i = 0; i < 2; i++) {
      await _wait(10000);
      _log('latido indice=${h.index} sonando=${h.playbackState.value.playing} pos=${h.position.inSeconds}s');
    }
  }
  _log('FIN fallos=$failures (la música sigue sonando; se puede desbloquear)');
}
