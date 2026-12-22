// Experimento de la Fase 3 (solo con --dart-define=DIAG=gapless): compara, con un reproductor
// aparte, el cambio de canción actual (cargar la siguiente al terminar) contra tener la siguiente
// ya añadida a la lista. No toca el reproductor de la app ni la base de datos.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/youtube/youtube_repository.dart';
import '../data/youtube/ytdlp.dart';

const gaplessTestEnabled = String.fromEnvironment('DIAG') == 'gapless';

void _log(String m) => debugPrint('DRGAP $m');

AudioSource _src(ResolvedStream s) => AudioSource.uri(Uri.parse(s.url), headers: s.headers);

Future<void> runGaplessTest(YoutubeRepository repo) async {
  _log('INICIO');
  await repo.autoUpdate();
  final results = await repo.search('Joe Arroyo exitos');
  // 8 enlaces (de dos en dos: resolver en paralelo cuesta lo mismo que uno).
  final links = <ResolvedStream>[];
  for (var i = 0; i < 8; i += 2) {
    final r = await Future.wait([repo.resolve(results[i].id), repo.resolve(results[i + 1].id)]);
    links.addAll(r.map((e) => e.$1));
  }
  _log('enlaces listos: ${links.length}');

  final player = AudioPlayer(useProxyForRequestHeaders: true);

  // ---- A) Como hoy: al terminar se carga la siguiente con setAudioSource.
  for (var k = 0; k < 3; k++) {
    await player.setAudioSource(_src(links[k * 2]));
    unawaited(player.play());
    await player.positionStream.firstWhere((p) => p > Duration.zero);
    final d = player.duration ?? const Duration(minutes: 3);
    await player.seek(d - const Duration(seconds: 8));
    await player.processingStateStream.firstWhere((s) => s == ProcessingState.completed);
    final sw = Stopwatch()..start();
    await player.setAudioSource(_src(links[k * 2 + 1]));
    final load = sw.elapsedMilliseconds;
    unawaited(player.play());
    await player.positionStream.firstWhere((p) => p > Duration.zero);
    _log('A actual #${k + 1}: cargar $load ms, hasta oírse ${sw.elapsedMilliseconds} ms');
    await player.pause();
  }

  // ---- B) Con la siguiente ya añadida a la lista.
  for (var k = 0; k < 3; k++) {
    await player.setAudioSources([_src(links[(k + 3) % 8])]);
    unawaited(player.play());
    await player.positionStream.firstWhere((p) => p > Duration.zero);
    await player.addAudioSource(_src(links[(k + 4) % 8]));
    final d = player.duration ?? const Duration(minutes: 3);
    await player.seek(d - const Duration(seconds: 12));
    // Se espera el cambio automático de elemento.
    final sw = Stopwatch();
    final states = <String>[];
    final sub = player.processingStateStream.listen((s) {
      if (sw.isRunning) states.add('${sw.elapsedMilliseconds}ms:${s.name}');
    });
    await player.currentIndexStream.firstWhere((i) => i == 1);
    sw.start();
    await player.positionStream.firstWhere((p) => p > Duration.zero);
    _log('B lista #${k + 1}: del cambio de elemento a oírse ${sw.elapsedMilliseconds} ms; estados=${states.join(' ')}');
    await sub.cancel();
    await player.pause();
  }
  await player.dispose();
  _log('FIN');
}
