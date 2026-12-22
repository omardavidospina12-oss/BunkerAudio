// Prueba con capturas de la F5 (solo con --dart-define=DIAG=f5): bienvenida, saludo con
// nombre, globo de radios, fondos de "Reproduciendo" y Personalización.
// La base de datos y los ajustes del usuario los respalda y restaura el PC.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../core/app_settings.dart';
import '../data/radio/globe_data.dart';
import '../data/youtube/youtube_repository.dart';
import '../features/radio/globe_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/welcome/welcome_screen.dart';
import '../player/dr_audio_handler.dart';

const f5TestEnabled = String.fromEnvironment('DIAG') == 'f5';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<Duration?> _waitSound(DrAudioHandler h, int before, {int seconds = 60}) async {
  try {
    final l = await h.startTimings.firstWhere((l) => l.length > before).timeout(Duration(seconds: seconds));
    return l.first.elapsed;
  } on TimeoutException {
    return null;
  }
}

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(300);
  }
}

GlobePlace _near(List<GlobePlace> places, double lat, double lon) => places.reduce((a, b) {
      double d(GlobePlace p) => math.pow(p.lat - lat, 2) + math.pow(p.lon - lon, 2).toDouble();
      return d(a) <= d(b) ? a : b;
    });

Future<void> runF5Test(DrAudioHandler h, YoutubeRepository yt) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(6000);
  _log('INICIO');
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    debugPrint('DRERR ${d.exceptionAsString()} | ${d.stack.toString().split('\n').take(8).join(' / ')}');
    prevOnError?.call(d);
  };
  try {
    final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!);
    final settings = container.read(appSettingsProvider.notifier);

    // ------------------------------------------------------------ bienvenida y saludo
    unawaited(showWelcome(rootNavigatorKey.currentContext!));
    await _capture('bienvenida');
    await _popAll();
    settings.setUserName('Dan');
    appRouter.go('/');
    await _capture('inicio_nombre');

    // ------------------------------------------------------------ globo
    appRouter.go('/radio');
    await _capture('radio_tarjeta', waitMs: 4000);
    final sw = Stopwatch()..start();
    final places = await container.read(globePlacesProvider.future);
    final stations = places.fold<int>(0, (n, p) => n + p.stations.length);
    check(places.length > 500 && stations > 3000,
        'globo: $stations emisoras en ${places.length} lugares (${sw.elapsedMilliseconds} ms más)');
    final bogota = _near(places, 4.65, -74.08);
    _log('Bogotá: "${bogota.title}" con ${bogota.stations.length} emisoras: '
        '${bogota.stations.take(4).map((s) => s.shortName).join(' | ')}');
    Future<void> globe(String query, String name) async {
      appRouter.go('/radio');
      await _wait(700);
      appRouter.go('/radio/globo$query');
      await _wait(500);
      _log('ubicación: ${appRouter.routerDelegate.currentConfiguration.uri}');
      await _capture(name, waitMs: 3000);
    }

    await globe('', 'globo_pais');
    await globe('?lat=18&lon=-30&zoom=1', 'globo_mundo');
    await globe('?lat=48&lon=8&zoom=3.2', 'globo_europa');
    final tokyo = _near(places, 35.68, 139.69);
    _log('Tokio: "${tokyo.title}" con ${tokyo.stations.length} emisoras');
    appRouter.go('/radio');
    await _wait(700);
    appRouter.go('/radio/globo?lat=${tokyo.lat}&lon=${tokyo.lon}&zoom=5');
    await _wait(1500);
    final before = h.startTimings.value.length;
    unawaited(h.playRadio(tokyo.stations, 0, skipBroken: true));
    final t = await _waitSound(h, before, seconds: 45);
    check(t != null, 'suena una emisora de ${tokyo.title}: ${h.currentStation?.shortName} (${t?.inMilliseconds} ms)');
    await _capture('globo_tokio', waitMs: 2500);
    appRouter.go('/radio');
    await h.pause();

    // ------------------------------------------------------------ fondos de Reproduciendo
    final song = (await yt.searchPage('Juanes La Camisa Negra', 0)).where((t) => !t.isLong).first;
    final b2 = h.startTimings.value.length;
    await h.playTracks([song], 0);
    check(await _waitSound(h, b2) != null, 'suena "${song.title}"');
    settings.setBackground('cover');
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('fondo_caratula', waitMs: 3500);
    settings.setBackground('atardecer');
    await _capture('fondo_atardecer', waitMs: 1500);
    settings.setBackground('cover');
    await _popAll();
    await h.pause();
    appRouter.go('/ajustes');
    await _wait(1200);
    unawaited(showBackgroundPicker(rootNavigatorKey.currentContext!));
    await _capture('fondos_elegir');
    await _popAll();
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
