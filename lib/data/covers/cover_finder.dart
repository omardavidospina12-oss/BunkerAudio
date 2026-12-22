import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../local/local_music.dart';
import '../models/track.dart';
import '../youtube/youtube_repository.dart';

/// Carátulas de la música del celular: la del archivo si la trae; si no, se busca en
/// internet por título y artista (Deezer, luego iTunes, al final la miniatura de YouTube),
/// se guarda en el celular para verla sin internet y se recuerda en la tabla `covers`.
class CoverFinder {
  Database? _db;
  YoutubeRepository? _yt;
  Directory? _dir;

  /// Buscar en internet (Ajustes). Si está apagado solo se usan las ya guardadas.
  bool Function() enabled = () => true;

  final _mem = <String, Future<String?>>{};
  final _changes = StreamController<String>.broadcast();

  /// Id de la canción cuya carátula acaba de cambiar.
  Stream<String> get changes => _changes.stream;

  static const _retryAfter = Duration(days: 14);
  static const _ua = 'BunkerAudio/1.0 (Android)';

  Future<void> init(Database db, YoutubeRepository yt) async {
    _db = db;
    _yt = yt;
    _dir = Directory('${(await getApplicationSupportDirectory()).path}/covers')..createSync(recursive: true);
  }

  /// Ruta de la imagen de [t] (música del celular), o null si no hay.
  Future<String?> coverFor(Track t) {
    if (!t.isLocal) return Future.value();
    return _mem[t.id] ??= _find(t).catchError((Object e) {
      debugPrint('DRCOVER ${t.id}: $e');
      return null;
    });
  }

  /// Carátula encontrada en internet (no la del archivo), para guardarla dentro del archivo.
  Future<String?> onlineCover(String id) async {
    final rows = await _db?.query('covers', where: 'key = ? AND path IS NOT NULL', whereArgs: [id]);
    final path = rows == null || rows.isEmpty ? null : rows.first['path'] as String;
    return path != null && File(path).existsSync() ? path : null;
  }

  /// Después de guardar la carátula dentro del archivo, se vuelve a leer del archivo.
  void forget(String id) {
    _mem.remove(id);
    _changes.add(id);
  }

  /// Carátulas encontradas en internet que todavía no están dentro de su archivo.
  Future<List<Map<String, String>>> pendingEmbeds() async {
    final rows = await _db!.query('covers', where: 'path IS NOT NULL AND embedded_at IS NULL');
    return [
      for (final r in rows)
        if ((r['key'] as String).startsWith(Track.localPrefix) && File(r['path'] as String).existsSync())
          {
            'id': r['key'] as String,
            'uri': 'content://media/external/audio/media/${(r['key'] as String).substring(Track.localPrefix.length)}',
            'cover': r['path'] as String,
          },
    ];
  }

  /// Marca como guardadas dentro del archivo (y vuelve a leer la carátula del archivo).
  Future<void> markEmbedded(Iterable<String> ids) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final id in ids) {
      await _db!.update('covers', {'embedded_at': now}, where: 'key = ?', whereArgs: [id]);
      localMusic.forgetArt(id);
      forget(id);
    }
  }

  Future<String?> _find(Track t) async {
    final embedded = await localMusic.art(t.id);
    if (embedded != null) return embedded;
    final db = _db;
    if (db == null) return null;
    final rows = await db.query('covers', where: 'key = ?', whereArgs: [t.id]);
    if (rows.isNotEmpty) {
      final path = rows.first['path'] as String?;
      if (path != null && File(path).existsSync()) return path;
      final at = DateTime.fromMillisecondsSinceEpoch(rows.first['fetched_at'] as int);
      if (path == null && DateTime.now().difference(at) < _retryAfter) return null;
    }
    if (!enabled()) return null;
    return _limit(() => _fetch(t));
  }

  // Pocas búsquedas a la vez: al pasar por una lista larga no se satura la red ni los servicios.
  int _running = 0;
  final _waiting = <Completer<void>>[];

  Future<T> _limit<T>(Future<T> Function() job) async {
    if (_running >= 2) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _running++;
    try {
      return await job();
    } finally {
      _running--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }

  /// Solo pruebas (DIAG=release): URL de la carátula en Deezer o iTunes, sin guardar nada.
  Future<String?> searchOnlineForTest(String title, String artist) async =>
      await _deezer(title, artist) ?? await _itunes(title, artist);

  Future<String?> _fetch(Track t) async {
    final artist = t.artist == 'Artista desconocido' ? null : t.artist;
    final title = cleanSongTitle(t.title);
    String? url, source;
    var failed = false;
    for (final (name, search) in [('deezer', _deezer), ('itunes', _itunes), ('youtube', _youtube)]) {
      try {
        url = await search(title, artist);
      } catch (e) {
        failed = true;
        debugPrint('DRCOVER $name falló: $e');
      }
      if (url != null) {
        source = name;
        break;
      }
    }
    String? path;
    if (url != null) {
      final bytes = await _download(url);
      if (bytes != null) {
        final f = File('${_dir!.path}/${t.id.replaceAll(RegExp(r'[^\w]'), '_')}.jpg');
        await f.writeAsBytes(bytes);
        path = f.path;
      } else {
        failed = true;
      }
    }
    // Sin internet o con un servicio caído no se sabe si hay carátula: no se anota "sin carátula"
    // (eso la dejaría 14 días sin buscar) y se intenta otra vez al volver a abrir la app.
    if (path == null && failed) return null;
    debugPrint('DRCOVER "${t.artist} - ${t.title}" → ${path == null ? 'sin carátula' : source}');
    await _db!.insert(
      'covers',
      {'key': t.id, 'path': path, 'source': source, 'fetched_at': DateTime.now().millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (path != null) _changes.add(t.id);
    return path;
  }

  // ---------------------------------------------------------------- servicios (sin claves)

  Future<Object?> _getJson(Uri uri) async {
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = _ua;
    try {
      final res = await (await http.getUrl(uri)).close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      return jsonDecode(await res.transform(utf8.decoder).join());
    } finally {
      http.close();
    }
  }

  Future<String?> _deezer(String title, String? artist) async {
    final q = artist == null ? title : 'artist:"$artist" track:"$title"';
    final data = await _getJson(Uri.https('api.deezer.com', '/search', {'q': q, 'limit': '8'}));
    for (final r in ((data as Map)['data'] as List? ?? const []).cast<Map>()) {
      if (matches(title, artist, r['title'] as String? ?? '', (r['artist'] as Map?)?['name'] as String? ?? '')) {
        return (r['album'] as Map?)?['cover_big'] as String?;
      }
    }
    return null;
  }

  Future<String?> _itunes(String title, String? artist) async {
    final data = await _getJson(Uri.https('itunes.apple.com', '/search',
        {'term': [?artist, title].join(' '), 'media': 'music', 'entity': 'song', 'limit': '8'}));
    for (final r in ((data as Map)['results'] as List? ?? const []).cast<Map>()) {
      if (matches(title, artist, r['trackName'] as String? ?? '', r['artistName'] as String? ?? '')) {
        return (r['artworkUrl100'] as String?)?.replaceAll('100x100bb', '600x600bb');
      }
    }
    return null;
  }

  Future<String?> _youtube(String title, String? artist) async {
    final yt = _yt;
    if (yt == null) return null;
    final results = await yt.searchPage([?artist, title].join(' '), 0);
    for (final r in results.take(5)) {
      if (!r.isLong && matches(title, artist, r.title, r.artist)) return 'https://i.ytimg.com/vi/${r.id}/hq720.jpg';
    }
    return null;
  }

  Future<Uint8List?> _download(String url) async {
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = _ua;
    try {
      var res = await (await http.getUrl(Uri.parse(url))).close().timeout(const Duration(seconds: 15));
      // hq720 no existe en videos viejos: la de 320×180 siempre está.
      if (res.statusCode == 404 && url.contains('/hq720.jpg')) {
        await res.drain<void>();
        res = await (await http.getUrl(Uri.parse(url.replaceFirst('hq720', 'mqdefault')))).close();
      }
      if (res.statusCode != 200) return null;
      final b = BytesBuilder();
      await res.forEach(b.add);
      return b.length < 1024 ? null : b.takeBytes();
    } catch (_) {
      return null;
    } finally {
      http.close();
    }
  }
}

/// Instancia única (la usan las carátulas, el reproductor y Ajustes).
final coverFinder = CoverFinder();

// ------------------------------------------------------------------ comparar nombres

String _plain(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .replaceAll('ñ', 'n');

Set<String> _words(String s) =>
    _plain(cleanSongTitle(s)).split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 1 || RegExp(r'\d').hasMatch(w)).toSet();

/// ¿El resultado [rTitle] de [rArtist] es la canción buscada? (no basta con que se parezca:
/// una carátula equivocada es peor que ninguna).
bool matches(String title, String? artist, String rTitle, String rArtist) {
  final want = _words(title), got = _words(rTitle);
  if (want.isEmpty || got.isEmpty) return false;
  // Sin artista solo vale el mismo título (con artista basta con que se parezca).
  if (artist == null) return want.length == got.length && want.containsAll(got);
  final common = want.intersection(got).length;
  if (common / want.length < .6 || common / got.length < .4) return false;
  final a = _words(artist), ra = _words(rArtist);
  return a.isEmpty || a.intersection(ra).isNotEmpty;
}

/// Quita del título lo que no es parte del nombre: "(Official Video)", "[dQw4w9WgXcQ]",
/// "| LETRA", "(feat. X)" se conserva solo si no es una etiqueta de video.
String cleanSongTitle(String s) => s
    .replaceAll(RegExp(r'\[[\w-]{11}\]'), '')
    .replaceAll(
        RegExp(
            r'[\(\[][^\)\]]*(official|oficial|video|audio|lyric|letra|visuali[sz]er|hd|4k|remaster|live session|en vivo)[^\)\]]*[\)\]]',
            caseSensitive: false),
        '')
    .replaceAll(RegExp(r'\s*[｜|].*$'), '')
    .replaceAll('⧸', '/')
    .replaceAll(RegExp(r'\s{2,}'), ' ')
    .trim();

/// Título y artista sacados del nombre del archivo ("Juanes - La Camisa Negra (Official Video).mp3").
({String title, String? artist}) guessFromFileName(String fileName) {
  final stem = fileName.replaceAll(RegExp(r'\.[A-Za-z0-9]{2,4}$'), '').replaceAll('_', ' ');
  final clean = cleanSongTitle(stem);
  final m = RegExp(r'^(.+?)\s+[-–—]\s+(.+)$').firstMatch(clean);
  if (m == null) return (title: clean.isEmpty ? stem : clean, artist: null);
  return (title: m.group(2)!.trim(), artist: m.group(1)!.trim());
}
