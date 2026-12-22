// Diagnóstico (solo con --dart-define=DIAG=listas): qué devuelve yt-dlp para búsquedas
// por secciones de YouTube Music, páginas siguientes y Mix, y cuánto tarda.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _ch = MethodChannel('drmusic/ytdlp');

void _log(String m) => debugPrint('DRLIST $m');

Future<Map<String, dynamic>?> _listing(String label, String url, {String? items}) async {
  final sw = Stopwatch()..start();
  try {
    final out = await _ch.invokeMethod<String>('listing', {'url': url, 'items': ?items});
    final j = jsonDecode(out!) as Map<String, dynamic>;
    final entries = (j['entries'] as List? ?? const []).cast<Map<String, dynamic>>();
    final keys = <String>{for (final e in entries) ...e.keys};
    _log('== $label: ${entries.length} en ${sw.elapsedMilliseconds} ms | lista: ${j['title']} '
        '(${j['extractor_key']}) | claves: ${keys.join(',')}');
    for (final e in entries.take(4)) {
      _log('   id=${e['id']} ie=${e['ie_key']} t="${e['title']}" canal="${e['channel']}" '
          'cid=${e['channel_id']} dur=${e['duration']} url=${e['url']}');
    }
    final ids = entries.map((e) => e['id'] as String?).whereType<String>();
    _log('   ids de 11: ${ids.where((i) => i.length == 11).length}, otros: '
        '${ids.where((i) => i.length != 11).take(5).join(' ')}');
    return j;
  } catch (e) {
    _log('== $label FALLÓ en ${sw.elapsedMilliseconds} ms: $e');
    return null;
  }
}

Future<void> runListingDiagnostic() async {
  await Future<void>.delayed(const Duration(seconds: 8));
  _log('INICIO');
  const q = 'pink floyd';
  final enc = Uri.encodeQueryComponent(q);
  final ch = await _listing('YT canales', 'https://www.youtube.com/results?search_query=$enc&sp=EgIQAg%253D%253D',
      items: '1:10');
  await _listing('YT listas', 'https://www.youtube.com/results?search_query=$enc&sp=EgIQAw%253D%253D', items: '1:10');
  await _listing('YT canción mía', 'https://www.youtube.com/results?search_query=$enc&sp=EgIQAQ%253D%253D',
      items: '1:10');
  await _listing('releases oficial', 'https://www.youtube.com/channel/UCY2qt3dw2TQJxvBrDiYGHdQ/releases', items: '1:10');
  await _listing('releases topic YTM', 'https://www.youtube.com/channel/UCO6LS_5W7vqG9mALDNzSFug/releases',
      items: '1:10');
  final first = (ch?['entries'] as List?)?.cast<Map<String, dynamic>>().firstOrNull;
  if (first != null) {
    _log('canal 1: ${jsonEncode(first..remove('thumbnails'))}');
  }
  await _listing('YTM busqueda general', 'https://music.youtube.com/search?q=$enc', items: '1:15');
  _log('FIN');
}
