// Prueba de guardar carátulas en archivos (solo con --dart-define=DIAG=cover), Fase 5 de la 1.0.4.
// Trabaja SOLO con 4 copias en Music/DRTestCopias (copia_a..d); nunca toca la música real.
//   1) copia A: se guarda la carátula bien; copia B: falla simulada a mitad de la escritura (debe quedar igual).
//   2) copia C: la app se cierra a mitad de la escritura (simulado).
//   3) al volver a abrir, la copia C se restaura sola y la copia D se guarda bien.
// Android pide permiso para modificar los archivos: hay que tocar "Permitir". Resultados: "DRCOVER2 ...".
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../data/models/track.dart';
import '../player/dr_audio_handler.dart';
import '../system/files_channel.dart';

const coverTestEnabled = String.fromEnvironment('DIAG') == 'cover';

void _log(String m) => debugPrint('DRCOVER2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> runCoverTest(DrAudioHandler h, LibraryRepository lib, SharedPreferences prefs) async {
  h.recordHistory = false;
  _log('INICIO');
  await _wait(7000);
  if (!await localMusic.hasPermission()) {
    _log('FIN sin permiso de audio');
    return;
  }
  final songs = lib.localSongs;
  Track? pick(String text) => songs.where((t) => localMusic.folders[t.id] == 'Music/DRTestCopias' && t.title.toLowerCase().contains(text)).firstOrNull;
  final a = pick('lo que hay');
  final b = pick('invictus');
  final c = pick('sin ti');
  final d = pick('irreversible');
  // Tras el cierre simulado la copia C está cortada y Android ya no la reconoce como canción: solo hace falta D.
  final afterCrash = prefs.getBool('diag.cover.crashed') == true || const String.fromEnvironment('COVER_PART') == '3';
  if (d == null || (!afterCrash && (a == null || b == null || c == null))) {
    _log('FIN faltan las copias de prueba (a=$a b=$b c=$c d=$d)');
    return;
  }
  final source = songs.where((t) => !localMusic.folders[t.id]!.contains('DRTestCopias')).take(30);
  String? cover;
  for (final t in source) {
    cover = await localMusic.art(t.id);
    if (cover != null) break;
  }
  if (cover == null) {
    _log('FIN no hay una carátula para usar');
    return;
  }
  String uriOf(Track t) => t.localUri!;
  Map<String, String> item(Track t, [Map<String, String> extra = const {}]) => {'uri': uriOf(t), 'cover': cover!, ...extra};

  Future<bool> plays(Track t) async {
    unawaited(h.playTracks([t], 0));
    await _wait(3500);
    final p1 = h.position;
    await _wait(2500);
    final ok = h.playbackState.value.playing && h.position > p1;
    await h.pause();
    return ok;
  }

  if (afterCrash) {
    // Tercera parte: tras el cierre simulado.
    _log('PARTE 3 (después del cierre a mitad): se guarda la copia D; la copia C debe restaurarse sola');
    _log('MARCA permiso (tocar Permitir)');
    final r = await FilesChannel.embedCovers([item(d)]);
    _log('resultado D: $r');
    await prefs.remove('diag.cover.crashed');
    _log('FIN parte 3 (comparar con md5sum las copias C y D)');
    return;
  }

  _log('PARTE 1: copia A (normal) y copia B (falla simulada)');
  _log('MARCA permiso (tocar Permitir)');
  final r1 = await FilesChannel.embedCovers([item(a!), item(b!, {'debugFailAt': '300000'})]);
  _log('resultado: $r1');
  final failed = (r1['failed'] as List? ?? const []).length;
  _log('PARTE 1 ${(r1['ok'] == 1 && failed == 1) ? 'OK' : 'FALLO'}: ok=${r1['ok']} fallaron=$failed (se esperaba 1 y 1)');
  await _wait(2500);
  await localMusic.scan().then(lib.setLocalSongs);
  final a2 = lib.localSongs.where((t) => t.id == a.id).firstOrNull;
  _log('PARTE 1 la copia A suena: ${a2 != null && await plays(a2)}; tiene carátula: ${await localMusic.art(a.id) != null}');
  final b2 = lib.localSongs.where((t) => t.id == b.id).firstOrNull;
  _log('PARTE 1 la copia B (la que falló) suena: ${b2 != null && await plays(b2)}');

  _log('PARTE 2: copia C, la app se cierra a mitad de la escritura');
  await prefs.setBool('diag.cover.crashed', true);
  await _wait(1500);
  _log('MARCA permiso (tocar Permitir si lo pide)');
  await FilesChannel.embedCovers([item(c!, {'debugCrashAt': '300000'})]);
  _log('FALLO: la app debía haberse cerrado');
}
