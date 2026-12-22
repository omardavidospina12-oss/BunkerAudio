// Medición de tiempos de yt-dlp en el celular.
// Uso: flutter build apk --debug -t tool/benchmark_ytdlp.dart && adb install ...
// Los resultados salen en logcat con el prefijo DRBENCH.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

const _ch = MethodChannel('drmusic/ytdlp');
final _lines = ValueNotifier<List<String>>([]);

void log(String m) {
  debugPrint('DRBENCH $m');
  _lines.value = [..._lines.value, m];
}

Future<T> timed<T>(String label, Future<T> Function() f) async {
  final sw = Stopwatch()..start();
  final r = await f();
  log('$label: ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)} s');
  return r;
}

Future<List<String>> ids(String q, int n) async {
  final out = await _ch.invokeMethod<String>('search', {'query': q, 'limit': n});
  return [for (final e in (jsonDecode(out!)['entries'] as List)) e['id'] as String];
}

Future<Map<String, dynamic>> resolve(String id, {bool cache = true, List<String>? extra}) async {
  final out = await _ch.invokeMethod<String>('resolve', {'id': id, 'cache': cache, 'extra': ?extra});
  return jsonDecode(out!) as Map<String, dynamic>;
}

Future<void> run() async {
  await timed('init', () => _ch.invokeMethod('init'));
  final up = await timed('actualizar yt-dlp', () => _ch.invokeMethod<Map>('update'));
  log('versión: ${up?['version']} (${up?['status']}) — caché vacía');

  for (var i = 1; i <= 3; i++) {
    await timed('arranque Python+yt-dlp (--version) #$i', () => _ch.invokeMethod('pythonStartup'));
  }

  final a = await timed('búsqueda (15 resultados)', () => ids('salsa clasica', 15));
  final b = await ids('vallenato', 10);
  final c = await ids('rock en español', 10);
  final pool = {...a, ...b, ...c}.toList();

  log('--- A: sin caché (como la prueba anterior) ---');
  for (var i = 0; i < 3; i++) {
    await timed('A sin caché #${i + 1}', () => resolve(pool[i], cache: false));
  }

  log('--- B: con --cache-dir ---');
  await timed('B caché fría (primera vez)', () => resolve(pool[3]));
  for (var i = 4; i < 7; i++) {
    await timed('B caché caliente #${i - 3}', () => resolve(pool[i]));
  }

  log('--- C: caché + --extractor-args youtube:skip=hls,dash ---');
  for (var i = 7; i < 10; i++) {
    await timed('C #${i - 6}', () => resolve(pool[i], extra: ['--extractor-args', 'youtube:skip=hls,dash']));
  }

  log('--- D: dos resoluciones en paralelo (precarga mientras suena otra) ---');
  await timed('D 2 en paralelo', () => Future.wait([resolve(pool[10]), resolve(pool[11])]));

  log('--- E: del enlace al primer sonido (just_audio) ---');
  final info = await resolve(pool[12]);
  final player = AudioPlayer(useProxyForRequestHeaders: false);
  final headers = (info['http_headers'] as Map?)?.map((k, v) => MapEntry('$k', '$v'));
  await timed('E setAudioSource + play hasta sonar', () async {
    await player.setAudioSource(AudioSource.uri(Uri.parse(info['url']), headers: headers));
    player.play();
    await player.positionStream.firstWhere((p) => p > Duration.zero);
  });
  await player.stop();
  log('FIN BENCH');
}

void main() {
  runApp(MaterialApp(
    theme: ThemeData(brightness: Brightness.dark),
    home: Scaffold(
      appBar: AppBar(title: const Text('DR Music Free · medición yt-dlp')),
      body: ValueListenableBuilder(
        valueListenable: _lines,
        builder: (_, l, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [for (final s in l) Text(s, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))],
        ),
      ),
    ),
  ));
  run().catchError((e) => log('ERROR: $e'));
}
