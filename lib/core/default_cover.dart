import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../widgets/app_logo.dart';

/// Carátula por defecto (el logo) para la notificación y la pantalla de bloqueo cuando la canción
/// no trae la suya. Android necesita un archivo, así que se copia una vez. Null hasta que esté lista.
String? defaultCoverPath;

/// Copia el logo si aún no existe (cambiar el nombre del archivo si cambia el logo).
Future<void> prepareDefaultCover() async {
  final dir = await getApplicationSupportDirectory();
  final file = File('${dir.path}/default_cover_bunker1.png');
  if (!file.existsSync()) {
    final png = await rootBundle.load(logoAsset);
    await file.writeAsBytes(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes), flush: true);
  }
  defaultCoverPath = file.path;
}
