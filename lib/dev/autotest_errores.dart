// Prueba de errores de reproducción (solo con --dart-define=DIAG=errores), Fase 2 de la 1.0.4.
// El PC apaga y enciende el Wi-Fi cuando ve las líneas "MARCA WIFI_OFF" / "MARCA WIFI_ON" en logcat.
// No toca la base de datos del usuario: usar en la copia ".prueba".
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/radio/radio_browser.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

const erroresTestEnabled = String.fromEnvironment('DIAG') == 'errores';

void _log(String m) => debugPrint('DRERR $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<bool> _online() async {
  try {
    final r = await InternetAddress.lookup('www.youtube.com').timeout(const Duration(seconds: 4));
    return r.isNotEmpty;
  } catch (_) {
    return false;
  }
}

Future<bool> _waitOnline(bool wanted, {int seconds = 90}) async {
  for (var i = 0; i < seconds; i++) {
    if (await _online() == wanted) return true;
    await _wait(1000);
  }
  return false;
}

Future<void> runErroresTest(DrAudioHandler h, YoutubeRepository repo, RadioBrowser radioApi) async {
  h.recordHistory = false;
  var errorMessages = 0;
  var preparingChanges = 0;
  h.errors.listen((m) {
    errorMessages++;
    _log('MENSAJE AL USUARIO #$errorMessages: $m');
  });
  h.preparing.listen((p) {
    preparingChanges++;
    _log('preparando=${p == null ? 'no' : p.updatingEngine ? 'actualizando motor' : 'sí'}');
  });
  String state() {
    final s = h.playbackState.value;
    return 'sonando=${s.playing} estado=${s.processingState.name} pos=${h.position.inSeconds}s '
        'indice=${h.index} id=${h.current?.id} preparando=${h.preparing.value != null}';
  }

  Future<void> waitSound(int before, {int seconds = 90}) async {
    try {
      await h.startTimings.firstWhere((l) => l.length > before).timeout(Duration(seconds: seconds));
    } on TimeoutException {
      _log('NO SONÓ en $seconds s');
    }
  }

  _log('INICIO');
  await repo.autoUpdate();
  final results = await repo.search('Joe Arroyo exitos');

  // ---- S1: se pierde Internet a mitad de canción (se pide un salto fuera del buffer).
  var n = h.startTimings.value.length;
  unawaited(h.playTracks(results, 0));
  await waitSound(n);
  final idBefore = h.current?.id;
  await _wait(8000);
  _log('S1 antes: ${state()}');
  _log('MARCA WIFI_OFF');
  if (!await _waitOnline(false)) _log('S1: el Wi-Fi no se apagó');
  final d = h.mediaItem.value?.duration ?? const Duration(minutes: 4);
  final target = h.position + const Duration(seconds: 120);
  // Sin Internet este seek puede no terminar nunca: no se espera.
  unawaited(h.seek(target < d ? target : d - const Duration(seconds: 30)).then<void>((_) => _log('S1 seek terminó'), onError: (Object e) => _log('S1 seek falló: ${e.runtimeType}')));
  _log('S1 salto fuera del buffer hecho');
  for (var i = 0; i < 12; i++) {
    await _wait(10000);
    _log('S1 +${(i + 1) * 10}s: ${state()} mensajes=$errorMessages cambiosPreparando=$preparingChanges');
  }
  _log('S1 misma canción: ${h.current?.id == idBefore}');

  // ---- S2: vuelve Internet y el usuario toca "reproducir".
  _log('MARCA WIFI_ON');
  if (!await _waitOnline(true)) _log('S2: el Wi-Fi no volvió');
  await _wait(3000);
  _log('S2 antes de tocar play: ${state()}');
  n = h.startTimings.value.length;
  unawaited(h.play());
  await waitSound(n);
  await _wait(6000);
  _log('S2 después de play: ${state()} misma canción=${h.current?.id == idBefore}');

  if (const bool.fromEnvironment('SOLO_NORMALES')) {
    _log('FIN (solo S1 y S2)');
    return;
  }

  // ---- S3: YouTube responde 403 en plena reproducción (enlace caducado).
  var before = preparingChanges;
  final msgBefore = errorMessages;
  final posBefore = h.position;
  h.debugPlaybackError(PlayerException(0, 'Response code: 403', 0));
  n = h.startTimings.value.length;
  await waitSound(n, seconds: 120);
  await _wait(6000);
  _log('S3 tras el 403: ${state()} (antes pos=${posBefore.inSeconds}s) mensajes nuevos=${errorMessages - msgBefore} '
      'cambiosPreparando=${preparingChanges - before}');

  // ---- S4: el mismo error otra vez: no se reintenta sin fin, solo se avisa una vez.
  before = preparingChanges;
  final m4 = errorMessages;
  h.debugPlaybackError(PlayerException(0, 'Response code: 403', 0));
  await _wait(5000);
  _log('S4 segundo 403: ${state()} mensajes nuevos=${errorMessages - m4} cambiosPreparando=${preparingChanges - before}');

  // ---- S5: "Connection aborted" (al cambiar de fuente) no debe provocar nada.
  before = preparingChanges;
  final m5 = errorMessages;
  h.debugPlaybackError(PlayerException(10000000, 'Connection aborted', 0));
  await _wait(3000);
  _log('S5 abortada: ${state()} mensajes nuevos=${errorMessages - m5} cambiosPreparando=${preparingChanges - before}');

  // ---- S6: un cambio de canción normal no debe disparar recuperación ni saltos.
  n = h.startTimings.value.length;
  final m6 = errorMessages;
  await h.skipToNext();
  await waitSound(n);
  await _wait(5000);
  _log('S6 siguiente normal: ${state()} mensajes nuevos=${errorMessages - m6}');
  final idx6 = h.index;
  await _wait(15000);
  _log('S6 15 s después: indice ${h.index} (era $idx6) ${state()}');

  // ---- S7: error mientras se prepara una canción: se ignora.
  repo.invalidate(results[3].id);
  n = h.startTimings.value.length;
  unawaited(h.skipToQueueItem(3));
  await _wait(1500);
  final m7 = errorMessages;
  h.debugPlaybackError(PlayerException(0, 'Response code: 403', 0));
  await waitSound(n, seconds: 120);
  await _wait(4000);
  _log('S7 error durante la preparación: ${state()} mensajes nuevos=${errorMessages - m7}');

  // ---- S8: radio: un error en vivo reconecta una sola vez.
  final top = await radioApi.top('CO');
  var started = false;
  for (var i = 0; i < top.length && i < 8 && !started; i++) {
    n = h.startTimings.value.length;
    await h.playRadio(top, i);
    try {
      await h.startTimings.firstWhere((l) => l.length > n).timeout(const Duration(seconds: 20));
      started = true;
    } on TimeoutException {
      _log('S8 emisora $i no suena, se prueba otra');
    }
  }
  await _wait(5000);
  _log('S8 radio sonando: ${state()} emisora=${h.currentStation?.shortName}');
  n = h.startTimings.value.length;
  final m8 = errorMessages;
  h.debugPlaybackError(PlayerException(0, 'Source error', 0));
  await waitSound(n, seconds: 30);
  await _wait(5000);
  _log('S8 tras el primer corte: ${state()} mensajes nuevos=${errorMessages - m8} radio=${h.isRadio}');
  h.debugPlaybackError(PlayerException(0, 'Source error', 0));
  await _wait(8000);
  _log('S8 tras el segundo corte: ${state()} mensajes nuevos=${errorMessages - m8} radio=${h.isRadio}');
  await h.pause();
  _log('FIN');
}
