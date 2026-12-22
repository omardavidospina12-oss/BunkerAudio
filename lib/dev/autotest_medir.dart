// Medición de velocidad (solo con --dart-define=DIAG=medir), Fase 0 de la 1.0.4.
// Reproduce una lista de YouTube y mide, por separado: el arranque en frío, los pasos
// automáticos al terminar una canción (los que tienen la siguiente precargada) y los
// saltos con "siguiente". También anota el formato y bitrate reales del audio.
// No toca la base de datos del usuario: usar en la copia ".prueba".
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/library/library_repository.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

const medirTestEnabled = String.fromEnvironment('DIAG') == 'medir';

void _log(String m) => debugPrint('DRMED $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<StartTiming?> _waitStart(DrAudioHandler h, int before) async {
  try {
    final list = await h.startTimings.firstWhere((l) => l.length > before).timeout(const Duration(seconds: 90));
    return list.first;
  } on TimeoutException {
    return null;
  }
}

String _fmt(StartTiming? t) =>
    t == null ? 'NO SONÓ en 90 s' : '${t.elapsed.inMilliseconds} ms (${t.source.label}) "${t.track.title}"';

Future<void> runMedirTest(DrAudioHandler h, YoutubeRepository repo, LibraryRepository lib) async {
  // Copia ".prueba": su base de datos es aparte. Se comprueba que cada cambio quede en el historial una sola vez.
  await lib.clearHistory();
  _log('INICIO');
  final sw = Stopwatch()..start();
  await repo.autoUpdate();
  _log('yt-dlp ${repo.status.value.version} (${repo.status.value.lastResult}) en ${sw.elapsedMilliseconds} ms');

  final results = await repo.search('Joe Arroyo exitos');
  _log('búsqueda: ${results.length} resultados');

  // Formato real del audio (el que usa hoy la reproducción).
  for (final t in results.take(3)) {
    final (s, _) = await repo.resolve(t.id);
    _log('FORMATO ${t.id}: ext=${s.ext} codec=${s.codec} bitrate=${s.bitrateKbps} kbps');
  }
  repo.clearStreams();

  // A) En frío: nadie precargó nada.
  var n = h.startTimings.value.length;
  unawaited(h.playTracks(results, 0));
  _log('A frío: ${_fmt(await _waitStart(h, n))}');

  // B) Pasos automáticos: se espera a que se precarguen las siguientes y se salta al final.
  for (var i = 1; i <= 5; i++) {
    await _wait(30000);
    final d = h.mediaItem.value?.duration;
    if (d == null) {
      _log('paso $i: sin duración, se omite');
      continue;
    }
    n = h.startTimings.value.length;
    await h.seek(d - const Duration(seconds: 8));
    _log('paso automático $i: ${_fmt(await _waitStart(h, n))}');
  }

  // C) Saltos con "siguiente" (la siguiente ya precargada).
  for (var i = 1; i <= 3; i++) {
    await _wait(30000);
    n = h.startTimings.value.length;
    await h.skipToNext();
    _log('siguiente $i: ${_fmt(await _waitStart(h, n))}');
  }
  await _wait(1500);
  final hist = await lib.history();
  _log('HISTORIAL ${hist.length} registros (se esperan 8: 1 arranque + 5 pasos + 2 saltos terminados): '
      '${hist.reversed.map((r) => '${r.listened.inSeconds}s${r.counted ? '*' : ''}').join(' ')}');
  final ids = hist.map((r) => r.track.id).toList();
  _log('HISTORIAL sin repetidos: ${ids.toSet().length == ids.length}');
  await lib.clearHistory();
  await h.pause();
  _log('FIN');
}
