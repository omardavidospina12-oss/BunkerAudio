// Prueba automática en el celular (solo se compila con --dart-define=AUTOTEST=1).
// Recorre el flujo real del reproductor sin tocar la pantalla y escribe los
// tiempos en logcat con el prefijo DRAUTO. Las líneas "CAPTURA <nombre>" avisan
// al PC para tomar una captura de pantalla.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/router.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

const autotestEnabled = bool.fromEnvironment('AUTOTEST');

void _log(String m) => debugPrint('DRAUTO $m');

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await Future.delayed(Duration(milliseconds: waitMs));
  _log('CAPTURA $name');
  await Future.delayed(const Duration(milliseconds: 1500));
}

/// Espera hasta que suene la canción actual y devuelve el tiempo medido.
Future<StartTiming?> _waitStart(DrAudioHandler h, int before) async {
  try {
    final list = await h.startTimings
        .firstWhere((l) => l.length > before)
        .timeout(const Duration(seconds: 90));
    return list.first;
  } on TimeoutException {
    return null;
  }
}

String _fmt(StartTiming? t) => t == null
    ? 'NO SONÓ en 90 s'
    : '${(t.elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s (${t.source.label}) "${t.track.title}"';

Future<void> runAutotest(DrAudioHandler h, YoutubeRepository repo, SharedPreferences prefs) async {
  // Evita los diálogos de primera vez durante la prueba (se restauran al final).
  await prefs.setBool('settings.legalAccepted', true);
  await prefs.setBool('settings.batteryPromptShown', true);
  _log('INICIO');
  await _capture('inicio', waitMs: 3000);

  final sw = Stopwatch()..start();
  await repo.autoUpdate();
  _log('yt-dlp: ${repo.status.value.version} (${repo.status.value.lastResult}) en ${sw.elapsedMilliseconds} ms');

  // Búsqueda desde la interfaz (la pantalla también precarga el 1.er resultado).
  appRouter.go('/buscar?q=${Uri.encodeQueryComponent('Joe Arroyo')}');
  sw.reset();
  final results = await repo.search('Joe Arroyo');
  _log('búsqueda: ${results.length} resultados en ${sw.elapsedMilliseconds} ms');
  await _capture('buscar');

  // A) En frío: canción que nadie precargó (la 5.ª de la lista).
  repo.invalidate(results[4].id);
  var n = h.startTimings.value.length;
  unawaited(h.playTracks(results, 4));
  await _capture('preparando', waitMs: 4000);
  _log('A en frío (antes): ${_fmt(await _waitStart(h, n))}');
  await Future.delayed(const Duration(seconds: 25)); // mientras suena, se precargan las 2 siguientes

  // B) Siguiente de la cola (precargada mientras sonaba la anterior).
  n = h.startTimings.value.length;
  await h.skipToNext();
  _log('B siguiente precargada: ${_fmt(await _waitStart(h, n))}');
  await Future.delayed(const Duration(seconds: 25));

  n = h.startTimings.value.length;
  await h.skipToNext();
  _log('B2 segunda precargada: ${_fmt(await _waitStart(h, n))}');

  // C) Volver a una ya escuchada (enlace guardado).
  await Future.delayed(const Duration(seconds: 5));
  n = h.startTimings.value.length;
  await h.skipToQueueItem(4);
  _log('C ya escuchada: ${_fmt(await _waitStart(h, n))}');

  appRouter.push('/reproduciendo');
  await _capture('reproduciendo', waitMs: 3000);
  appRouter.pop();

  // D) Buscar, mirar la lista 8 s y tocar el primero (precarga especulativa activa).
  sw.reset();
  final r2 = await repo.search('Hector Lavoe');
  _log('búsqueda 2: ${sw.elapsedMilliseconds} ms');
  repo.prefetch(r2.first.id); // lo mismo que hace la pantalla Buscar
  await Future.delayed(const Duration(seconds: 8));
  n = h.startTimings.value.length;
  unawaited(h.playTracks(r2, 0));
  _log('D primer resultado tras 8 s mirando: ${_fmt(await _waitStart(h, n))}');

  // E) Lo mismo sin esperar (tocar apenas aparecen los resultados).
  final r3 = await repo.search('Juanes');
  repo.prefetch(r3.first.id);
  n = h.startTimings.value.length;
  unawaited(h.playTracks(r3, 0));
  _log('E primer resultado sin esperar: ${_fmt(await _waitStart(h, n))}');

  // F) Fin de canción automático en segundo plano: se salta casi al final.
  await Future.delayed(const Duration(seconds: 20));
  final d = h.mediaItem.value?.duration;
  if (d != null) {
    n = h.startTimings.value.length;
    await h.seek(d - const Duration(seconds: 6));
    _log('F salto al final; esperando paso automático a la siguiente…');
    _log('F paso automático: ${_fmt(await _waitStart(h, n))}');
  }

  appRouter.go('/ajustes');
  await _capture('ajustes');
  appRouter.push('/ajustes/bateria');
  await _capture('bateria');
  appRouter.pop();
  appRouter.go('/');
  await _capture('inicio_sonando');

  final s = h.playbackState.value;
  _log('estado final: sonando=${s.playing} ${s.processingState.name} '
      'cola=${h.tracks.length} índice=${h.index} repetir=${s.repeatMode == AudioServiceRepeatMode.none ? 'no' : 'sí'}');

  // Deja la app como recién instalada para que el usuario vea el aviso y la guía.
  await prefs.remove('settings.legalAccepted');
  await prefs.remove('settings.batteryPromptShown');
  await prefs.remove('search.recent');
  _log('FIN');
}
