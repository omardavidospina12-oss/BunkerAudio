// Prueba de estrés (solo con --dart-define=DIAG=rapido): cambia de canción muy rápido en cada
// pantalla donde se escucha música, abre y cierra pantallas a mitad de la animación y anota
// cualquier error de Flutter con su traza (busca la pantalla roja "_dependents.isEmpty").
// No toca la base de datos: solo reproduce canciones del celular.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../core/app_settings.dart';
import '../data/library/library_repository.dart';
import '../features/now_playing/queue_sheet.dart';
import '../player/dr_audio_handler.dart';

const rapidoTestEnabled = String.fromEnvironment('DIAG') == 'rapido';

void _log(String m) => debugPrint('DRRAP $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(350);
  }
}

Future<void> runRapidoTest(DrAudioHandler h, LibraryRepository lib) async {
  var errors = 0;
  final seen = <String>{};
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    errors++;
    final first = d.exceptionAsString().split('\n').first;
    _log('ERROR #$errors: $first');
    if (seen.add(first)) {
      // Traza completa solo la primera vez de cada error (la primera es la que importa).
      for (final l in d.toString().split('\n').take(60)) {
        _log('  $l');
      }
      for (final l in (d.stack?.toString() ?? '').split('\n').take(40)) {
        _log('  st $l');
      }
    }
    prevOnError?.call(d);
  };

  await _wait(7000);
  _log('INICIO');
  final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!, listen: false);
  final settings = container.read(appSettingsProvider.notifier);
  final bgBefore = container.read(appSettingsProvider).background;
  final songs = lib.localSongs.where((t) => !t.isLongMix).take(40).toList();
  _log('canciones del celular: ${songs.length}');

  Future<void> burst(String where, {int n = 8, int ms = 450}) async {
    final before = errors;
    for (var i = 0; i < n; i++) {
      unawaited(h.playTracks(songs, (i * 3) % songs.length));
      await _wait(ms);
    }
    // En pausa enseguida: así ninguna suena 3 s y nada entra al historial del usuario.
    unawaited(h.pause());
    await _wait(1500);
    _log('${errors == before ? 'OK ' : 'FALLA'} cambios rápidos en $where (${errors - before} errores)');
  }

  try {
    for (final bg in ['cover', 'azul']) {
      settings.setBackground(bg);
      _log('--- fondo $bg');
      appRouter.go('/biblioteca/celular');
      await _wait(1500);
      await burst('Celular');
      appRouter.go('/');
      await _wait(1200);
      await burst('Inicio (mini reproductor)');

      unawaited(appRouter.push('/reproduciendo'));
      await _wait(800);
      await burst('Reproduciendo');
      await _popAll();

      unawaited(appRouter.push('/letra'));
      await _wait(800);
      await burst('Letra');
      await _popAll();

      unawaited(appRouter.push('/karaoke'));
      await _wait(800);
      await burst('Karaoke');
      await _popAll();

      // Abrir y cerrar Reproduciendo a mitad de la animación mientras cambia la canción.
      final before = errors;
      for (var i = 0; i < 6; i++) {
        unawaited(h.playTracks(songs, (i * 5) % songs.length));
        unawaited(appRouter.push('/reproduciendo'));
        await _wait(120 + 30 * i);
        unawaited(h.skipToNext());
        rootNavigatorKey.currentState?.maybePop();
        await _wait(150);
      }
      unawaited(h.pause());
      await _popAll();
      await _wait(1500);
      _log('${errors == before ? 'OK ' : 'FALLA'} abrir/cerrar Reproduciendo a mitad ($before→$errors)');

      // Cola abierta mientras cambia.
      unawaited(appRouter.push('/reproduciendo'));
      await _wait(800);
      final ctx = rootNavigatorKey.currentContext!;
      // ignore: use_build_context_synchronously
      unawaited(showQueueSheet(ctx));
      await _wait(900);
      await burst('Cola');
      await _popAll();
    }
  } catch (e, st) {
    _log('EXCEPCION $e\n$st');
  } finally {
    settings.setBackground(bgBefore);
    await h.pause();
    FlutterError.onError = prevOnError;
    _log('FIN errores=$errors');
  }
}
