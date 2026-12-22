// Diagnóstico: ¿por qué tarda en sonar un enlace recién resuelto?
// Mide por etapas: resolver, setAudioSource (cargar) y primer sonido.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/youtube/ytdlp.dart';

void _log(String m) => debugPrint('DRAUTO $m');

Future<void> runColdDiagnostic() async {
  final yt = YtDlp();
  await yt.update();
  final results = await yt.search('Joe Arroyo exitos');
  final player = AudioPlayer(useProxyForRequestHeaders: const bool.fromEnvironment('PROXY'));
  final http = HttpClient();
  Future<void> measure(String label, String id) async {
    final s = await yt.resolve(id);
    final sw = Stopwatch()..start();
    final req = await http.getUrl(Uri.parse(s.url));
    final tConnect = sw.elapsedMilliseconds;
    s.headers.forEach(req.headers.set);
    req.headers.set('Range', 'bytes=0-65535');
    final resp = await req.close();
    await resp.drain<void>();
    final tGet = sw.elapsedMilliseconds;
    sw.reset();
    await player.setAudioSource(AudioSource.uri(Uri.parse(s.url), headers: s.headers));
    final tLoad = sw.elapsedMilliseconds;
    _log('$label: GET propio conexión ${tConnect}ms total ${tGet}ms (${resp.statusCode}) | ExoPlayer cargar ${tLoad}ms');
    await player.stop();
  }

  for (var i = 0; i < 10; i++) {
    await measure('#${i + 1}', results[i].id);
  }
  _log('FIN');
}
