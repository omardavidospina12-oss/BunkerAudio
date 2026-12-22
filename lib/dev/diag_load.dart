import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/youtube/ytdlp.dart';

/// DIAG=carga: ¿cuánto tarda yt-dlp en resolver una canción sola, siendo larga,
/// o con otras resoluciones/descargas en paralelo? (sin caché: llama a yt-dlp directo)
Future<void> runLoadDiagnostic(YtDlp yt) async {
  void log(String m) => debugPrint('DRLOAD $m');
  await Future<void>.delayed(const Duration(seconds: 3));
  final long = (await yt.search('Guns N Roses November Rain', limit: 5)).first;
  final others = (await yt.search('Joe Arroyo', limit: 8)).where((t) => !t.isLong).toList();
  log('larga: ${long.title} (${long.duration}) · cortas: ${others.take(6).map((t) => t.duration).join(', ')}');

  Future<int> timed(String id) async {
    final sw = Stopwatch()..start();
    await yt.resolve(id);
    return sw.elapsedMilliseconds;
  }

  log('A sola corta: ${await timed(others[0].id)} ms');
  log('B sola larga (November Rain): ${await timed(long.id)} ms');
  log('C sola corta otra vez: ${await timed(others[1].id)} ms');

  // D: la pedida + 2 precargas en paralelo
  final bg = [yt.resolve(others[2].id), yt.resolve(others[3].id)];
  await Future<void>.delayed(const Duration(milliseconds: 500));
  log('D larga con 2 resoluciones en paralelo: ${await timed(long.id)} ms');
  await Future.wait(bg.map((f) => f.catchError((_) => ResolvedStream(url: '', headers: {}, expiresAt: DateTime.now()))));

  // E: la pedida + 2 precargas + 2 descargas
  final bg2 = [
    yt.resolve(others[4].id),
    yt.resolve(others[5].id),
    yt.download(others[0].id, title: 'prueba', artist: 'prueba'),
    yt.download(others[1].id, title: 'prueba', artist: 'prueba'),
  ];
  await Future<void>.delayed(const Duration(milliseconds: 500));
  log('E larga con 2 resoluciones + 2 descargas: ${await timed(long.id)} ms');
  for (final f in bg2) {
    try {
      final r = await f;
      if (r is DownloadResult) await yt.deleteFile(r.uri);
    } catch (_) {}
  }
  log('FIN');
}
