import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/downloads/download_manager.dart';
import '../data/library/library_repository.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';

/// DIAG=descarga: busca 2 canciones, las descarga y reproduce la primera desde el archivo.
Future<void> runDownloadDiagnostic(
    YoutubeRepository repo, LibraryRepository lib, DownloadManager dl, DrAudioHandler h) async {
  await Future<void>.delayed(const Duration(seconds: 3));
  final a = (await repo.search('Linkin Park In The End')).first;
  final b = (await repo.search('Joe Arroyo La Rebelion')).first;
  debugPrint('DRDIAG buscar: "${a.artist}" | "${a.title}"  y  "${b.artist}" | "${b.title}"');
  final sw = Stopwatch()..start();
  dl.enqueue([a, b]);
  while (dl.pending > 0) {
    await Future<void>.delayed(const Duration(seconds: 1));
    final t = dl.tasks.firstOrNull;
    if (t != null && sw.elapsed.inSeconds % 5 == 0) {
      debugPrint('DRDIAG ${t.track.id} ${t.status.name} ${t.progress.toStringAsFixed(0)}%');
    }
  }
  debugPrint('DRDIAG cola vacía en ${sw.elapsed.inSeconds} s; fallidas: '
      '${dl.tasks.map((t) => '${t.track.id}: ${t.error}').join(' / ')}');
  for (final t in lib.downloadedSongs) {
    debugPrint('DRDIAG guardada: "${t.artist}" | "${t.title}" | álbum ${t.album} | ${t.localUri}');
  }
  final sw2 = Stopwatch()..start();
  await h.playTracks(lib.downloadedSongs, 0);
  await h.positionStream.firstWhere((p) => p > Duration.zero).timeout(const Duration(seconds: 30));
  debugPrint('DRDIAG sonó desde el archivo en ${sw2.elapsedMilliseconds} ms');
  await Future<void>.delayed(const Duration(seconds: 6));
  await h.pause();
  debugPrint('DRDIAG FIN');
}
