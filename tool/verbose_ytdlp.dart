// Diagnóstico: ejecuta yt-dlp -v para un video y registra cada línea con su hora (logcat DRVERBOSE).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const _ch = MethodChannel('drmusic/ytdlp');

void main() {
  runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Diagnóstico yt-dlp -v')))));
  () async {
    await _ch.invokeMethod('init');
    await _ch.invokeMethod('resolveVerbose', {'ids': ['oWBf9hfW_4Y']});
    debugPrint('DRVERBOSE_FIN');
  }();
}
