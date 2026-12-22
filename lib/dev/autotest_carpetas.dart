// Prueba de la sección "Carpetas" (solo con --dart-define=DIAG=carpetas), Fase 4 de la 1.0.4.
// Cada paso escribe "DRCARP <nombre> OK" o "DRCARP <nombre> FALLO: motivo".
// Las líneas "MARCA <pantalla>" avisan cuándo sacar una captura de pantalla desde el PC.
// Solo reproduce música del celular: usar en la copia ".prueba".
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../app/router.dart';
import '../data/library/folder_utils.dart';
import '../data/library/library_repository.dart';
import '../data/local/local_music.dart';
import '../player/dr_audio_handler.dart';

const carpetasTestEnabled = String.fromEnvironment('DIAG') == 'carpetas';

void _log(String m) => debugPrint('DRCARP $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> runCarpetasTest(DrAudioHandler h, LibraryRepository lib) async {
  var failures = 0;
  void check(String name, bool ok, [String detail = '']) {
    if (!ok) failures++;
    _log('$name ${ok ? 'OK' : 'FALLO'}${detail.isEmpty ? '' : ': $detail'}');
  }

  _log('INICIO');
  h.recordHistory = false;
  h.autoplayEnabled = () => false;
  await _wait(7000); // que main termine de leer la música del celular
  if (!await localMusic.hasPermission()) {
    _log('FIN sin permiso de audio');
    return;
  }
  final folders = groupByFolder(lib.localSongs, localMusic.folders);
  final total = folders.fold<int>(0, (a, f) => a + f.tracks.length);
  check('C1 carpetas', folders.isNotEmpty && total == lib.localSongs.length,
      '${folders.length} carpetas, $total de ${lib.localSongs.length} canciones');
  final names = folders.map((f) => f.name).toList();
  final dup = names.length - names.toSet().length;
  _log('C1 nombres repetidos (carpetas distintas con el mismo nombre): $dup');
  for (final f in folders.take(8)) {
    _log('  carpeta "${f.name}" ruta="${f.path}" canciones=${f.tracks.length}');
  }
  if (folders.isEmpty) {
    _log('FIN fallos=$failures');
    return;
  }

  // Pantallas: se abren y se avisa para sacar una captura.
  appRouter.go('/biblioteca');
  await _wait(2500);
  _log('MARCA biblioteca');
  await _wait(4000);
  appRouter.go('/biblioteca/carpetas');
  await _wait(2500);
  _log('MARCA lista_carpetas');
  await _wait(4000);
  final folder = folders.where((f) => f.tracks.length >= 4).firstOrNull ?? folders.first;
  appRouter.go('/biblioteca/carpetas/ver?ruta=${Uri.encodeQueryComponent(folder.path)}');
  await _wait(2500);
  _log('MARCA carpeta ${folder.name}');
  await _wait(4000);

  final ids = folder.tracks.map((t) => t.id).toSet();
  // C2: reproducir la carpeta: la cola es solo esa carpeta.
  unawaited(h.playTracks(folder.tracks, 0));
  await _wait(3500);
  check('C2 reproducir carpeta', h.tracks.length == folder.tracks.length && h.tracks.every((t) => ids.contains(t.id)) && h.playbackState.value.playing,
      'cola=${h.tracks.length} de ${folder.tracks.length}');

  // C3: aleatorio dentro de la carpeta (como el botón de la cabecera).
  final shuffled = [...folder.tracks]..shuffle();
  unawaited(h.playTracks(shuffled, 0));
  await _wait(3000);
  await h.setShuffleMode(AudioServiceShuffleMode.all);
  await _wait(1500);
  var inside = true;
  for (var i = 0; i < 3; i++) {
    await h.skipToNext();
    await _wait(2500);
    if (!ids.contains(h.current?.id)) inside = false;
  }
  check('C3 aleatorio solo de la carpeta', inside && h.tracks.every((t) => ids.contains(t.id)) && h.tracks.length == folder.tracks.length,
      'cola=${h.tracks.length}');
  await h.setShuffleMode(AudioServiceShuffleMode.none);

  // C4: al terminar, pasa a la siguiente de la misma carpeta.
  unawaited(h.playTracks(folder.tracks, 0));
  await _wait(3500);
  final d = h.mediaItem.value?.duration;
  if (d != null) await h.seek(d - const Duration(seconds: 5));
  await _wait(9000);
  check('C4 sigue en la carpeta', ids.contains(h.current?.id) && h.index == (folder.tracks.length > 1 ? 1 : 0), 'indice=${h.index}');

  await h.pause();
  appRouter.go('/biblioteca');
  _log('FIN fallos=$failures');
}
