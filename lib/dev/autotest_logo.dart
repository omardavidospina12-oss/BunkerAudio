// Prueba de la carátula por defecto (solo con --dart-define=DIAG=logo): pone una canción del
// celular sin carátula ("Prod. Tru Comers") para capturar la notificación, el mini reproductor
// y la pantalla Reproduciendo. No guarda nada: queda en pausa antes de 3 s.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../core/default_cover.dart';
import '../data/library/library_repository.dart';
import '../player/dr_audio_handler.dart';

const logoTestEnabled = String.fromEnvironment('DIAG') == 'logo';

void _log(String m) => debugPrint('DRLOGO $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> runLogoTest(DrAudioHandler h, LibraryRepository lib) async {
  await _wait(6000);
  _log('carátula por defecto: $defaultCoverPath');
  final songs = lib.localSongs;
  final i = songs.indexWhere((t) => t.title.contains('Comers'));
  _log('canción: ${i < 0 ? 'no está' : songs[i].title}');
  if (i < 0) return;
  appRouter.go('/biblioteca/celular');
  unawaited(h.playTracks(songs, i));
  await _wait(1800);
  await h.pause();
  _log('artUri notificación: ${h.mediaItem.value?.artUri}');
  _log('CAPTURA mini');
  await _wait(6000);
  unawaited(appRouter.push('/reproduciendo'));
  await _wait(1500);
  _log('CAPTURA reproduciendo');
  await _wait(6000);
  rootNavigatorKey.currentState?.maybePop();
  _log('FIN');
}
