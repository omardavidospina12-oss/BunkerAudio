// Capturas para el README (solo con --dart-define=DIAG=capturas): pantallas con contenido
// público (una canción conocida de YouTube, su letra, el karaoke, la búsqueda y el globo de radios),
// nunca la biblioteca del usuario. Lo que suena no entra al historial.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../core/app_settings.dart';
import '../data/youtube/youtube_repository.dart';
import '../player/dr_audio_handler.dart';
import '../player/player_providers.dart';

const capturasTestEnabled = String.fromEnvironment('DIAG') == 'capturas';
const _query = String.fromEnvironment('CAP_Q', defaultValue: 'Joe Arroyo Rebelión No le pegue a la negra');

void _log(String m) => debugPrint('DRCAP $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(400);
  }
}

/// Solo Inicio (--dart-define=CAP_ONLY=inicio): el saludo con el nombre público "Dan"
/// (no el guardado en el celular); se restaura al final.
const _only = String.fromEnvironment('CAP_ONLY');

Future<void> _inicio(ProviderContainer container) async {
  final settings = container.read(appSettingsProvider.notifier);
  final nameBefore = container.read(appSettingsProvider).userName;
  try {
    settings.setUserName('Dan');
    appRouter.go('/');
    await _wait(4000);
    _log('CAPTURA inicio');
    await _wait(2500);
  } finally {
    settings.setUserName(nameBefore);
  }
}

Future<void> runCapturasTest(DrAudioHandler h, YoutubeRepository repo) async {
  h.recordHistory = false;
  // Capturas en vertical aunque el celular esté acostado.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await _wait(6000);
  final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!, listen: false);
  final settings = container.read(appSettingsProvider.notifier);
  final bgBefore = container.read(appSettingsProvider).background;
  if (_only == 'inicio') {
    await _inicio(container);
    await SystemChrome.setPreferredOrientations(const []);
    h.recordHistory = true;
    _log('FIN');
    return;
  }
  // Radio y globo en otro país (no el del usuario); se restaura al final.
  final countryBefore = container.read(radioCountryProvider);
  container.read(radioCountryProvider.notifier).set('MX');
  try {
    settings.setBackground('cover');
    final results = await repo.search(_query);
    _log('resultados: ${results.length}; primero: ${results.firstOrNull?.title}');
    if (results.isEmpty) return;
    // La versión con letra sincronizada en LRCLIB (el título largo).
    final song = results.firstWhere((t) => t.title.toLowerCase().contains('negra'), orElse: () => results.first);
    _log('canción: ${song.title}');
    unawaited(h.playTracks([song], 0));
    final end = DateTime.now().add(const Duration(seconds: 90));
    while (DateTime.now().isBefore(end) && h.playbackState.value.processingState != AudioProcessingState.ready) {
      await _wait(200);
    }
    await h.seek(const Duration(seconds: 62));
    await _wait(1500);

    Future<void> shot(String name, {String? push, String? go, int wait = 3500}) async {
      if (push != null) unawaited(appRouter.push(push));
      if (go != null) appRouter.go(go);
      await _wait(wait);
      _log('CAPTURA $name');
      await _wait(2500); // el PC toma la captura
    }

    await shot('reproduciendo', push: '/reproduciendo');
    await _popAll();
    await shot('letra', push: '/letra', wait: 5000);
    await _popAll();
    await shot('karaoke', push: '/karaoke', wait: 4000);
    await _popAll();
    await shot('buscar', go: '/buscar?q=${Uri.encodeQueryComponent('Joe Arroyo')}&en=youtube', wait: 9000);
    // La pantalla Radio no: muestra las emisoras que escuchó el usuario.
    appRouter.go('/radio');
    await _wait(1500);
    await shot('globo', push: '/radio/globo', wait: 9000);
    await _popAll();
  } catch (e, st) {
    _log('EXCEPCION $e\n$st');
  } finally {
    // stop() cierra la sesión mientras recordHistory es false: así no se guarda después.
    await h.stop();
    settings.setBackground(bgBefore);
    container.read(radioCountryProvider.notifier).set(countryBefore);
    appRouter.go('/');
    h.recordHistory = true;
    await SystemChrome.setPreferredOrientations(const []);
    _log('FIN');
  }
}
