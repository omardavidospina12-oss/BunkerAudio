import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../models/track.dart';
import 'lyrics.dart';

/// Un resultado de LRCLIB para elegir a mano.
class LyricsCandidate {
  const LyricsCandidate(this.raw);
  final Map<String, dynamic> raw;

  String get title => (raw['trackName'] as String?) ?? '';
  String get artist => (raw['artistName'] as String?) ?? '';
  String? get album => raw['albumName'] as String?;
  Duration? get duration =>
      raw['duration'] is num ? Duration(milliseconds: ((raw['duration'] as num) * 1000).round()) : null;
  bool get synced => (raw['syncedLyrics'] as String?)?.isNotEmpty ?? false;
  bool get instrumental => raw['instrumental'] == true;

  /// Primeras líneas, para reconocer la letra antes de elegirla.
  String get preview => ((raw['plainLyrics'] as String?) ?? '')
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .take(2)
      .join(' / ');

  /// Diferencia en segundos con la duración de la canción (enorme si LRCLIB no la da).
  double durationDiff(double secs) {
    final d = (raw['duration'] as num?)?.toDouble();
    return d == null ? double.infinity : (d - secs).abs();
  }
}

/// Letras desde LRCLIB (lrclib.net: gratis, sin clave). Es la misma lógica de la
/// app de escritorio (backend/lyrics.py).
///
/// Cada letra encontrada (o la marca de que no hay) se guarda en la tabla
/// `lyrics` para verla sin internet. La clave es el id de la canción: una
/// canción en línea y su versión descargada comparten la letra.
///
/// Búsqueda, de más exacta a más amplia:
/// 1. /api/get con artista, título y duración (LRCLIB exige que la duración coincida ±2 s);
/// 2. lo mismo con el título limpio ("(Official Video)", "ft. ..." fuera);
/// 3. /api/search y se elige el resultado que coincide en artista, título y duración.
/// Una letra con la duración muy distinta casi siempre es de otra versión: no se usa.
class LyricsStore {
  LyricsStore(this._db);

  final Database _db;
  static const _host = 'lrclib.net';
  static const _noneTtl = Duration(days: 7); // "sin letra": se vuelve a buscar pasada una semana
  static const _maxDuration = Duration(minutes: 20); // mezclas y sesiones largas: no se buscan
  static const _tolerance = 4.0; // segundos

  final _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..userAgent = 'BunkerAudio Android/1.0 (https://lrclib.net)';
  final _inflight = <String, Future<Lyrics>>{};

  /// Avisa cuando cambia una letra guardada (p. ej. el ajuste de sincronía).
  final changes = StreamController<String>.broadcast();

  /// Letra de [t]. Con [fetch] en false solo se mira lo guardado.
  Future<Lyrics> get(Track t, {bool fetch = true}) {
    final key = t.id;
    final running = _inflight[key];
    if (running != null) return running;
    // Con llaves: si el callback devolviera el Future quitado, whenComplete lo esperaría
    // y la búsqueda se esperaría a sí misma para siempre.
    final f = _get(t, fetch).whenComplete(() {
      _inflight.remove(key);
    });
    return _inflight[key] = f;
  }

  Future<Lyrics> _get(Track t, bool fetch) async {
    final cached = await _cached(t.id);
    if (cached != null) return cached;
    if (!fetch) return const Lyrics(LyricsStatus.disabled);
    final Map<String, dynamic>? found;
    // Si el usuario corrigió el título o el artista para esta canción, se busca con eso.
    final q = await correction(t.id);
    try {
      found = await _lookup(q?.title ?? t.title, q == null ? t.artist : (q.artist.isEmpty ? null : q.artist), t.duration);
    } on SocketException catch (e) {
      debugPrint('DRLYRICS sin conexión: $e');
      return const Lyrics(LyricsStatus.offline);
    } catch (e) {
      debugPrint('DRLYRICS LRCLIB falló: $e');
      return const Lyrics(LyricsStatus.unavailable);
    }
    return _save(t.id, found);
  }

  /// Guarda el resultado (o "sin letra") de [key] y lo devuelve como letra.
  Future<Lyrics> _save(String key, Map<String, dynamic>? found) async {
    final result = _result(found);
    await _db.insert(
      'lyrics',
      {
        'key': key,
        'status': result.$1.name,
        'synced': result.$2,
        'plain': result.$3,
        'lrclib_id': found?['id'],
        'fetched_at': DateTime.now().millisecondsSinceEpoch,
        'offset_ms': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return _build(result.$1, result.$2, result.$3, 0);
  }

  // ---------------------------------------------------------------- búsqueda a mano

  /// Título y artista corregidos por el usuario para [key] (null si no hay corrección).
  Future<({String title, String artist})?> correction(String key) async {
    final rows = await _db.query('lyrics_queries', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return (title: rows.first['title'] as String, artist: rows.first['artist'] as String);
  }

  /// Resultados de LRCLIB para lo que escribió el usuario, los más parecidos en duración primero.
  Future<List<LyricsCandidate>> searchManual(String title, String artist, {Duration? duration}) async {
    final q = artist.trim().isEmpty
        ? {'q': title.trim()}
        : {'track_name': title.trim(), 'artist_name': artist.trim()};
    var results = await _fetch('/api/search', q);
    // Si con artista no hay nada, se prueba con las dos cosas juntas.
    if ((results is! List || results.isEmpty) && artist.trim().isNotEmpty) {
      results = await _fetch('/api/search', {'q': '${title.trim()} ${artist.trim()}'});
    }
    final list = [
      for (final r in (results is List ? results : const []).whereType<Map<String, dynamic>>())
        if (_usable(r)) LyricsCandidate(r),
    ];
    final secs = duration == null ? null : duration.inMilliseconds / 1000;
    if (secs != null) {
      list.sort((a, b) {
        // Primero las sincronizadas con duración parecida (±4 s), luego por cercanía.
        int rank(LyricsCandidate c) => (c.durationDiff(secs) <= _tolerance ? 0 : 2) + (c.synced ? 0 : 1);
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : a.durationDiff(secs).compareTo(b.durationDiff(secs));
      });
    }
    return list.take(30).toList();
  }

  /// Usa [c] como letra de [t] y recuerda la corrección para las próximas búsquedas.
  Future<void> useCandidate(Track t, LyricsCandidate c, {required String title, required String artist}) async {
    await _db.insert('lyrics_queries', {'key': t.id, 'title': title.trim(), 'artist': artist.trim()},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await _save(t.id, c.raw);
    changes.add(t.id);
  }

  /// Corre la letra de una canción: positivo = la letra se adelanta.
  Future<void> setOffset(String key, Duration offset) async {
    await _db.update('lyrics', {'offset_ms': offset.inMilliseconds}, where: 'key = ?', whereArgs: [key]);
    changes.add(key);
  }

  /// Borra la guardada y vuelve a buscar.
  Future<Lyrics> refresh(Track t) async {
    await _db.delete('lyrics', where: 'key = ?', whereArgs: [t.id]);
    changes.add(t.id);
    return get(t);
  }

  Future<Lyrics?> _cached(String key) async {
    final rows = await _db.query('lyrics', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    final status = LyricsStatus.values.byName(r['status'] as String);
    final at = DateTime.fromMillisecondsSinceEpoch(r['fetched_at'] as int);
    // A lo mejor alguien la subió: se vuelve a intentar.
    if (status == LyricsStatus.none && DateTime.now().difference(at) > _noneTtl) return null;
    return _build(status, r['synced'] as String?, r['plain'] as String?, r['offset_ms'] as int? ?? 0);
  }

  static Lyrics _build(LyricsStatus status, String? synced, String? plain, int offsetMs) {
    final lines = status == LyricsStatus.synced ? parseLrc(synced) : const <LyricLine>[];
    final text = (plain?.trim().isNotEmpty ?? false) ? plain!.trim() : lines.map((l) => l.text).join('\n');
    return Lyrics(status, lines: lines, plain: text, offset: Duration(milliseconds: offsetMs));
  }

  /// (estado, LRC, texto) de un resultado de LRCLIB.
  static (LyricsStatus, String?, String?) _result(Map<String, dynamic>? found) {
    if (found == null) return (LyricsStatus.none, null, null);
    if (found['instrumental'] == true) return (LyricsStatus.instrumental, null, null);
    final synced = found['syncedLyrics'] as String?;
    final plain = (found['plainLyrics'] as String?)?.trim();
    if (parseLrc(synced).any((l) => l.text.isNotEmpty)) return (LyricsStatus.synced, synced, plain);
    if (plain != null && plain.isNotEmpty) return (LyricsStatus.plain, null, plain);
    return (LyricsStatus.none, null, null);
  }

  // ---------------------------------------------------------------- red

  /// JSON de LRCLIB; null si no existe (404).
  Future<Object?> _fetch(String path, Map<String, String> query) async {
    final req = await _http.getUrl(Uri.https(_host, path, query));
    final res = await req.close().timeout(const Duration(seconds: 12));
    final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw HttpException('LRCLIB respondió ${res.statusCode}');
    return jsonDecode(body);
  }

  Future<Map<String, dynamic>?> _lookup(String title, String? artist, Duration? duration) async {
    if (duration != null && duration > _maxDuration) return null;
    title = title.trim();
    if (title.isEmpty) return null;
    final clean = cleanLyricsTitle(title), bare = bareLyricsTitle(title);
    final main = mainArtist(artist);
    final artists = <String>{
      if (artist != null && artist.trim().isNotEmpty) artist.trim(),
      ?main,
    }.toList();
    final secs = duration == null ? null : duration.inMilliseconds / 1000;

    // 1-2. Coincidencia exacta (con duración): como mucho dos consultas.
    if (secs != null && artists.isNotEmpty) {
      final tries = <(String, String)>{(artists.first, title), (main ?? artists.first, bare)};
      for (final (a, t) in tries) {
        final hit = await _fetch('/api/get', {'artist_name': a, 'track_name': t, 'duration': '${secs.round()}'});
        if (hit is Map<String, dynamic> && _usable(hit)) return hit;
      }
    }

    // 3. Búsqueda amplia: la mejor que coincida en título, artista y duración.
    final Map<String, String> q;
    if (artists.isNotEmpty) {
      q = {'track_name': bare, 'artist_name': main ?? artists.first};
    } else if (secs != null) {
      q = {'q': bare}; // sin artista solo se acepta con título y duración casi iguales
    } else {
      return null;
    }
    final results = await _fetch('/api/search', q);
    return _pick(results is List ? results.cast<Map<String, dynamic>>() : const [], [clean, bare], artists, secs);
  }

  static bool _usable(Map<String, dynamic> hit) =>
      hit['instrumental'] == true ||
      ((hit['syncedLyrics'] as String?)?.isNotEmpty ?? false) ||
      ((hit['plainLyrics'] as String?)?.isNotEmpty ?? false);

  static Map<String, dynamic>? _pick(
      List<Map<String, dynamic>> results, List<String> titles, List<String> artists, double? duration) {
    final wantT = titles.map(normLyrics).where((s) => s.isNotEmpty).toSet();
    final wantA = artists.map(normLyrics).where((s) => s.isNotEmpty).toSet();
    // Palabra completa y de al menos 4 letras.
    bool contains(String a, String b) => b.length >= 4 && ' $a '.contains(' $b ');

    Map<String, dynamic>? best;
    var bestScore = -1.0;
    for (final r in results) {
      if (!_usable(r)) continue;
      final gotT = normLyrics(r['trackName'] as String? ?? '');
      final gotA = normLyrics(r['artistName'] as String? ?? '');
      final exact = wantT.contains(gotT);
      // Sin artista solo vale el título exacto; con artista, también uno que contenga al otro.
      if (gotT.isEmpty ||
          !(exact || (wantA.isNotEmpty && wantT.any((w) => contains(gotT, w) || contains(w, gotT))))) {
        continue;
      }
      if (wantA.isNotEmpty && !wantA.any((a) => a == gotA || contains(gotA, a) || contains(a, gotA))) continue;
      final diff = duration == null ? 0.0 : ((r['duration'] as num?)?.toDouble() ?? 0) - duration;
      if (duration != null && diff.abs() > _tolerance) continue;
      // Con artista y duración ya comprobados, una sincronizada vale más que el título exacto.
      final synced = (r['syncedLyrics'] as String?)?.isNotEmpty ?? false;
      final score = (synced ? 3 : 1) + (exact ? 1 : 0) - diff.abs() / 10;
      if (score > bestScore) {
        best = r;
        bestScore = score;
      }
    }
    return best;
  }
}

// ------------------------------------------------------------------ limpiar títulos y artistas

final _noise = RegExp(
  r'official|oficial|video|v[ií]deo|audio|lyric|letra|visuali[sz]er|visual\b|\bhd\b|\bhq\b|\b4k\b|'
  r'remaster|prod\.?|produced|slowed|reverb|sped ?up|bass ?boost|explicit|clean|en vivo|live|'
  r'\bsub\b|subtitulad|espa[ñn]ol|ingl[ée]s|english|\bmv\b|\bm/v\b|color coded|extended|original mix|radio edit|'
  r'\bedit\b|\d{4}',
  caseSensitive: false,
  unicode: true,
);
// "con" no: rompería títulos como "Bailando con la luna".
final _feat = RegExp(r'\s*[\(\[]?\s*\b(?:ft|feat|featuring)\.?\s+[^\)\]\-|]*[\)\]]?', caseSensitive: false);
final _brackets = RegExp(r'\s*[\(\[\{]([^\)\]\}]*)[\)\]\}]');
final _trailing = RegExp(
  r'(?:\s+(?:official|oficial|music|lyrics?|letra|video|v[ií]deo|audio|clip|visualizer|hd|hq|4k|mv))+\s*$',
  caseSensitive: false,
  unicode: true,
);
final _decor = RegExp(r"[^\p{L}\p{M}\p{N}_\s()\[\]{}'’&,.!?¿¡:/+\-]", unicode: true);
final _dashes = RegExp(r'\s+[-–—]\s+');

/// Sin acentos, en minúsculas y solo letras y números.
String normLyrics(String text) {
  const from = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const to = 'aaaaaeeeeiiiiooooouuuunc';
  final sb = StringBuffer();
  for (final ch in text.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    sb.write(i >= 0 ? to[i] : ch);
  }
  return sb.toString().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

/// "Tema (Official Video) [Prod. X] ft. Y #hashtag" → "Tema".
String cleanLyricsTitle(String title) {
  var t = title.replaceAll(RegExp(r'#\S+'), ' ').replaceAll(_decor, ' ');
  t = t.replaceAllMapped(_brackets, (m) {
    final inner = m.group(1)!;
    return _noise.hasMatch(inner) || _feat.matchAsPrefix('($inner') != null ? '' : m.group(0)!;
  });
  t = t.replaceAll(_feat, ' ');
  t = t.split(RegExp(r'\s+\|\s+|\s+//\s+')).first; // "Tema | Canal"
  // Tramos finales tras " - " que son ruido, de atrás hacia delante.
  final parts = t.split(_dashes);
  while (parts.length > 1 &&
      (parts.last.replaceAll(RegExp(r'[\s()\[\]]'), '').isEmpty || _noise.hasMatch(parts.last))) {
    parts.removeLast();
  }
  t = parts.join(' - ');
  t = t.replaceAll(RegExp(r'\b(?:prod\.?|produced by)\s.*$', caseSensitive: false), '');
  t = t.replaceAll(_trailing, '');
  t = t.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAll(RegExp(r'^[\s\-–—_.,]+|[\s\-–—_.,]+$'), '');
  return t.isEmpty ? title.trim() : t;
}

/// Sin nada entre paréntesis ni corchetes: "Tema (MTV Unplugged)" → "Tema".
String bareLyricsTitle(String title) {
  final clean = cleanLyricsTitle(title);
  final t = clean
      .replaceAll(_brackets, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'^[\s\-–—_.,]+|[\s\-–—_.,]+$'), '');
  return t.isEmpty ? clean : t;
}

/// "A, B" / "A & B" / "A x B" / "A ft. B" → "A".
String? mainArtist(String? artist) {
  if (artist == null || artist.trim().isEmpty) return null;
  final first = artist
      .split(RegExp(r'\s*(?:,|&|\+|/|;|\bx\b|\bfeat\.?|\bft\.?|\bfeaturing|\by\b|\band\b|\bvs\.?)\s*',
          caseSensitive: false))
      .first
      .replaceAll(RegExp(r'^[\s@\-]+|[\s@\-]+$'), '');
  return first.isEmpty ? artist.trim() : first;
}
