import 'dart:async';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../core/title_parser.dart';
import '../../l10n/l10n.dart';
import '../local/local_music.dart';
import '../models/track.dart';
import 'app_database.dart';

/// "Pink Floyd|wish you were here": la misma canción aunque sea otro video
/// (sin lo que va entre paréntesis: "(2011 Remaster)", "[Live]"…).
String songKey(String artist, String title) => '${normalizeName(splitArtists(artist).firstOrNull ?? artist)}|'
    '${normalizeName(title.replaceAll(RegExp(r'\([^)]*\)|\[[^\]]*\]'), ' '))}';

/// Lista de reproducción con su resumen.
class Playlist {
  const Playlist({required this.id, required this.name, required this.count, required this.coverIds});
  final int id;
  final String name;
  final int count;
  final List<String> coverIds;
}

/// Elemento de una lista (el mismo video puede estar dos veces).
class PlaylistEntry {
  const PlaylistEntry(this.itemId, this.track);
  final int itemId;
  final Track track;
}

/// Una escucha del historial.
class PlayRecord {
  const PlayRecord(this.track, this.startedAt, this.listened, this.counted);
  final Track track;
  final DateTime startedAt;
  final Duration listened;
  final bool counted;
}

/// Agrupación de la biblioteca (artista, álbum o género).
class LibraryGroup {
  const LibraryGroup(this.name, this.count, this.coverIds);
  final String name;
  final int count;
  final List<String> coverIds;
}

/// Mix automático (como en el escritorio: backend/mixes.py).
class Mix {
  const Mix({required this.id, required this.title, required this.subtitle, required this.tracks});
  final String id;
  final String title;
  final String subtitle;
  final List<Track> tracks;
}

/// Biblioteca: favoritas, descargas, listas, historial, géneros y mixes.
///
/// Mantiene en memoria todas las canciones guardadas (son pocas miles como mucho)
/// para que el corazón y "descargada" se sepan al instante en cualquier lista.
class LibraryRepository {
  LibraryRepository(this._db);

  final Database _db;

  /// Base de datos compartida (la radio guarda ahí sus emisoras).
  Database get database => _db;

  final _songs = <String, Track>{};

  /// Música del celular (no se guarda en la base: se vuelve a leer de Android).
  /// Solo entra a la base cuando recibe Me gusta, se escucha o se añade a una lista.
  var _local = <String, Track>{};
  final _stats = <String, ({int playCount, DateTime? lastPlayed, DateTime created, DateTime? likedAt, DateTime? downloadedAt})>{};

  /// Géneros que la app encontró sola (id → género; null si se buscó y no hubo).
  final _auto = <String, ({String? genre, DateTime checked})>{};

  /// Canciones a las que el usuario les quitó el género a mano (no se les pone uno solo).
  final _noGenre = <String>{};

  final _changes = StreamController<int>.broadcast();
  int _revision = 0;

  /// Cambia cada vez que algo de la biblioteca cambia (para refrescar la interfaz).
  Stream<int> get changes => _changes.stream;
  int get revision => _revision;

  static Future<LibraryRepository> open() async {
    final repo = LibraryRepository(await openAppDatabase());
    await repo._load();
    return repo;
  }

  Future<void> _load() async {
    for (final r in await _db.query('songs')) {
      _put(r);
    }
    for (final r in await _db.query('auto_genres')) {
      _auto[r['id'] as String] =
          (genre: r['genre'] as String?, checked: DateTime.fromMillisecondsSinceEpoch(r['checked_at'] as int));
    }
  }

  void _put(Map<String, Object?> r) {
    final id = r['id'] as String;
    r['genre'] == '' ? _noGenre.add(id) : _noGenre.remove(id);
    _songs[id] = Track(
      id: id,
      title: r['title'] as String,
      artist: r['artist'] as String,
      album: r['album'] as String?,
      genre: (r['genre'] as String?)?.isEmpty ?? true ? null : r['genre'] as String,
      duration: r['duration_ms'] == null ? null : Duration(milliseconds: r['duration_ms'] as int),
      label: r['label'] as String?,
      localUri: r['file_uri'] as String?,
      liked: r['liked'] == 1,
    );
    DateTime? ms(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
    _stats[id] = (
      playCount: r['play_count'] as int,
      lastPlayed: ms(r['last_played_at']),
      created: ms(r['created_at'])!,
      likedAt: ms(r['liked_at']),
      downloadedAt: ms(r['downloaded_at']),
    );
  }

  Future<void> _reload(String id) async {
    final rows = await _db.query('songs', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) {
      _songs.remove(id);
      _stats.remove(id);
    } else {
      _put(rows.first);
    }
  }

  void _notify() => _changes.add(++_revision);

  /// Vuelve a leer todo de la base (después de importar una copia de seguridad).
  Future<void> reloadAll() async {
    _songs.clear();
    _stats.clear();
    _auto.clear();
    _noGenre.clear();
    await _load();
    _notify();
  }

  // ------------------------------------------------------------ canciones

  /// La versión guardada de [t] (con corazón, descarga y metadatos corregidos).
  Track enrich(Track t) {
    final s = _songs[t.id];
    final local = _local[t.id];
    if (s == null) {
      if (local == null || t.localUri == local.localUri) return _withGenre(t);
      return _withGenre(t.copyWith(localUri: local.localUri, genre: local.genre));
    }
    final uri = s.localUri ?? local?.localUri;
    return _withGenre(t.copyWith(
      title: s.title,
      artist: s.artist,
      album: s.album,
      // A mano, luego la etiqueta del archivo; el automático lo pone _withGenre.
      genre: s.genre ?? local?.genre ?? t.genre,
      duration: s.duration ?? t.duration,
      localUri: uri,
      clearLocalUri: uri == null,
      liked: s.liked,
    ));
  }

  /// Le pone el género automático si no tiene otro (ni se lo quitaron a mano).
  Track _withGenre(Track t) {
    if (_noGenre.contains(t.id)) return t.genre == null ? t : t.copyWith(clearGenre: true);
    if (t.genre != null) return t;
    final auto = _auto[t.id]?.genre;
    return auto == null ? t : t.copyWith(genre: auto);
  }

  List<Track> enrichAll(List<Track> list) => [for (final t in list) enrich(t)];

  Track? byId(String id) {
    final s = _songs[id];
    if (s == null) {
      final l = _local[id];
      return l == null ? null : _withGenre(l);
    }
    return enrich(s);
  }

  bool isLiked(String id) => _songs[id]?.liked ?? false;
  String? localUri(String id) => _songs[id]?.localUri ?? _local[id]?.localUri;

  // ------------------------------------------------------------ música del celular

  /// Reemplaza la lista de música del celular (tras leerla de Android).
  /// Se quitan solo los archivos que la app tiene registrados como descargas (si se
  /// reinstala la app, sus descargas viejas aparecen como música del celular).
  void setLocalSongs(List<Track> songs) {
    final downloaded = {
      for (final t in _songs.values)
        if (t.localUri != null) Uri.tryParse(t.localUri!)?.pathSegments.lastOrNull,
    };
    _local = {
      for (final t in songs)
        if (!downloaded.contains(Uri.tryParse(t.localUri ?? '')?.pathSegments.lastOrNull)) t.id: t,
    };
    _notify();
  }

  int get localCount => _local.length;

  /// Todas las canciones conocidas: las de la base y las del celular.
  Iterable<Track> get _all sync* {
    for (final t in _songs.values) {
      yield enrich(t);
    }
    for (final t in _local.values) {
      if (!_songs.containsKey(t.id)) yield _withGenre(t);
    }
  }

  /// Canciones que suenan sin internet: descargadas y del celular, por artista y título.
  List<Track> get offlineSongs => _all.where((t) => t.isOffline).toList()..sort(_byArtistTitle);

  /// Solo la música del celular.
  List<Track> get localSongs => _all.where((t) => t.isLocal && t.isOffline).toList()..sort(_byArtistTitle);

  /// Guarda la canción si no existe (no pisa lo que ya estaba).
  Future<void> ensureSong(Track t) async {
    if (_songs.containsKey(t.id)) return;
    await _db.insert(
      'songs',
      {
        'id': t.id,
        'title': t.title,
        'artist': t.artist,
        'album': t.album,
        'genre': t.genre,
        'duration_ms': t.duration?.inMilliseconds,
        'label': t.label,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await _reload(t.id);
  }

  /// Metadatos de música que da YouTube (canciones oficiales): título, artista y álbum reales.
  Future<void> applyMusicMetadata(String id, {String? title, String? artist, String? album}) async {
    if (!_songs.containsKey(id)) return;
    final values = <String, Object?>{
      if (title != null && title.isNotEmpty) 'title': title,
      if (artist != null && artist.isNotEmpty) 'artist': artist,
      if (album != null && album.isNotEmpty) 'album': album,
    };
    if (values.isEmpty) return;
    await _db.update('songs', values, where: 'id = ?', whereArgs: [id]);
    await _reload(id);
    _notify();
  }

  Future<bool> toggleLike(Track t) async {
    await ensureSong(t);
    final liked = !isLiked(t.id);
    await _db.update(
      'songs',
      {'liked': liked ? 1 : 0, 'liked_at': liked ? DateTime.now().millisecondsSinceEpoch : null},
      where: 'id = ?',
      whereArgs: [t.id],
    );
    await _reload(t.id);
    _notify();
    return liked;
  }

  /// Género elegido a mano (gana a la etiqueta y al automático). null: sin género.
  Future<void> setGenre(Track t, String? genre) async {
    await ensureSong(t);
    await _db.update('songs', {'genre': genre ?? ''}, where: 'id = ?', whereArgs: [t.id]);
    await _reload(t.id);
    _notify();
  }

  Future<void> setDownloaded(Track t, {required String uri, required int size, required String ext,
      String? title, String? artist, String? album}) async {
    await ensureSong(t);
    await _db.update(
      'songs',
      {
        'file_uri': uri,
        'file_size': size,
        'file_ext': ext,
        'downloaded_at': DateTime.now().millisecondsSinceEpoch,
        if (title != null && title.isNotEmpty) 'title': title,
        if (artist != null && artist.isNotEmpty) 'artist': artist,
        if (album != null && album.isNotEmpty) 'album': album,
      },
      where: 'id = ?',
      whereArgs: [t.id],
    );
    await _reload(t.id);
    _notify();
  }

  Future<void> clearDownload(String id) async {
    await _db.update('songs', {'file_uri': null, 'file_size': null, 'file_ext': null, 'downloaded_at': null},
        where: 'id = ?', whereArgs: [id]);
    await _reload(id);
    _notify();
  }

  /// Canciones de la biblioteca: descargadas, del celular o con "me gusta".
  List<Track> get librarySongs =>
      _all.where((t) => t.isOffline || t.liked).toList()..sort(_byArtistTitle);

  List<Track> get likedSongs => _all.where((t) => t.liked).toList()
    ..sort((a, b) => (_stats[b.id]!.likedAt ?? DateTime(0)).compareTo(_stats[a.id]!.likedAt ?? DateTime(0)));

  List<Track> get downloadedSongs => _all.where((t) => t.isDownloaded).toList()
    ..sort((a, b) =>
        (_stats[b.id]!.downloadedAt ?? DateTime(0)).compareTo(_stats[a.id]!.downloadedAt ?? DateTime(0)));

  /// Toda tu música para buscar: del celular, descargadas, me gusta y las de tus listas.
  Future<List<Track>> searchableSongs() async {
    final out = {for (final t in librarySongs) t.id: t};
    final rows = await _db.rawQuery('SELECT DISTINCT song_id FROM playlist_items');
    for (final r in rows) {
      final id = r['song_id'] as String;
      final t = _songs[id] ?? _local[id];
      if (t != null) out.putIfAbsent(id, () => enrich(t));
    }
    return out.values.toList();
  }

  /// Veces que se escuchó la canción.
  int playCountOf(Track t) => _stats[t.id]?.playCount ?? 0;

  /// Cuándo entró la canción a tu biblioteca (o al celular).
  DateTime addedAt(Track t) {
    final s = _stats[t.id];
    final dates = [s?.created, s?.likedAt, s?.downloadedAt, localMusic.addedAt[t.id]].whereType<DateTime>();
    return dates.isEmpty ? DateTime(0) : dates.reduce((a, b) => a.isAfter(b) ? a : b);
  }

  int _byArtistTitle(Track a, Track b) {
    final c = normalizeName(a.artist).compareTo(normalizeName(b.artist));
    return c != 0 ? c : normalizeName(a.title).compareTo(normalizeName(b.title));
  }

  List<LibraryGroup> _group(Iterable<Track> songs, Iterable<String> Function(Track) keys) {
    final names = <String, String>{};
    final members = <String, List<Track>>{};
    for (final t in songs) {
      for (final k in keys(t)) {
        final n = normalizeName(k);
        if (n.isEmpty) continue;
        names.putIfAbsent(n, () => k);
        (members[n] ??= []).add(t);
      }
    }
    final groups = [
      for (final e in members.entries)
        LibraryGroup(names[e.key]!, e.value.length, [for (final t in e.value.take(4)) t.id]),
    ];
    groups.sort((a, b) => normalizeName(a.name).compareTo(normalizeName(b.name)));
    return groups;
  }

  /// Artistas (las colaboraciones cuentan para cada artista, como en el escritorio).
  List<LibraryGroup> get artists =>
      _group(librarySongs.where((t) => t.artist != 'Artista desconocido'), (t) => splitArtists(t.artist));
  List<LibraryGroup> get albums => _group(librarySongs.where((t) => t.album != null), (t) => [t.album!]);

  List<Track> songsByArtist(String name) {
    final n = normalizeName(name);
    return librarySongs.where((t) => splitArtists(t.artist).any((a) => normalizeName(a) == n)).toList();
  }

  List<Track> songsByAlbum(String name) =>
      librarySongs.where((t) => t.album != null && normalizeName(t.album) == normalizeName(name)).toList();

  List<Track> songsByGenre(String name) =>
      _all.where((t) => t.genre != null && normalizeName(t.genre) == normalizeName(name)).toList()
        ..sort(_byArtistTitle);

  // ------------------------------------------------------------ géneros

  /// ¿Hay que buscarle género? (no tiene ninguno y no se buscó hace poco).
  bool needsAutoGenre(Track t, {Duration retry = const Duration(days: 30)}) {
    if (_noGenre.contains(t.id) || t.genre != null) return false;
    final a = _auto[t.id];
    return a == null || (a.genre == null && DateTime.now().difference(a.checked) > retry);
  }

  /// Guarda el género que se encontró solo ([genre] null: se buscó y no hubo).
  Future<void> setAutoGenre(String id, String? genre, String source, {bool notify = true}) async {
    final now = DateTime.now();
    _auto[id] = (genre: genre, checked: now);
    await _db.insert(
      'auto_genres',
      {'id': id, 'genre': genre, 'source': source, 'checked_at': now.millisecondsSinceEpoch},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (notify && genre != null) _notify();
  }

  /// Avisa a la interfaz (tras guardar varios géneros seguidos sin avisar).
  void notifyChanged() => _notify();

  /// Cuántas canciones tienen género automático (para Ajustes y la prueba).
  int get autoGenreCount => _auto.values.where((a) => a.genre != null).length;

  /// Olvida los géneros automáticos (Ajustes → volver a buscar).
  Future<void> clearAutoGenres() async {
    await _db.delete('auto_genres');
    _auto.clear();
    _notify();
  }

  /// Los géneros de la lista (en su orden) y, al final, los que traen las etiquetas de
  /// los archivos y no están en la lista.
  Future<List<LibraryGroup>> genres() async {
    final rows = await _db.query('genres', orderBy: 'position');
    final names = [for (final r in rows) r['name'] as String];
    final known = {for (final n in names) normalizeName(n)};
    final byGenre = <String, List<Track>>{};
    final shown = <String, String>{};
    for (final t in _all) {
      final g = t.genre;
      if (g == null) continue;
      final k = normalizeName(g);
      (byGenre[k] ??= []).add(t);
      shown.putIfAbsent(k, () => g);
    }
    final extra = [for (final e in shown.entries) if (!known.contains(e.key)) e.value]..sort();
    return [
      for (final name in [...names, ...extra])
        () {
          final songs = List.of(byGenre[normalizeName(name)] ?? const <Track>[])..sort(_byArtistTitle);
          return LibraryGroup(name, songs.length, [for (final t in songs.take(4)) t.id]);
        }(),
    ];
  }

  Future<void> createGenre(String name) async {
    final pos = Sqflite.firstIntValue(await _db.rawQuery('SELECT COALESCE(MAX(position), -1) + 1 FROM genres'))!;
    await _db.insert('genres', {'name': name.trim(), 'position': pos}, conflictAlgorithm: ConflictAlgorithm.ignore);
    _notify();
  }

  // ------------------------------------------------------------ listas

  Future<List<Playlist>> playlists() async {
    final rows = await _db.rawQuery('''
      SELECT p.id, p.name, COUNT(i.id) AS n
      FROM playlists p LEFT JOIN playlist_items i ON i.playlist_id = p.id
      GROUP BY p.id ORDER BY p.updated_at DESC''');
    final out = <Playlist>[];
    for (final r in rows) {
      final id = r['id'] as int;
      final covers = await _db.query('playlist_items',
          columns: ['song_id'], where: 'playlist_id = ?', whereArgs: [id], orderBy: 'position', limit: 4);
      out.add(Playlist(
        id: id,
        name: r['name'] as String,
        count: r['n'] as int,
        coverIds: [for (final c in covers) c['song_id'] as String],
      ));
    }
    return out;
  }

  Future<String?> playlistName(int id) async {
    final r = await _db.query('playlists', columns: ['name'], where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : r.first['name'] as String;
  }

  Future<int> createPlaylist(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.insert('playlists', {'name': name.trim(), 'created_at': now, 'updated_at': now});
    _notify();
    return id;
  }

  Future<void> renamePlaylist(int id, String name) async {
    await _db.update('playlists', {'name': name.trim(), 'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?', whereArgs: [id]);
    _notify();
  }

  Future<void> deletePlaylist(int id) async {
    await _db.delete('playlists', where: 'id = ?', whereArgs: [id]);
    _notify();
  }

  /// Devuelve false si la canción ya estaba en la lista.
  Future<bool> addToPlaylist(int playlistId, Track t) async {
    await ensureSong(t);
    final exists = await _db.query('playlist_items',
        where: 'playlist_id = ? AND song_id = ?', whereArgs: [playlistId, t.id], limit: 1);
    if (exists.isNotEmpty) return false;
    final pos = Sqflite.firstIntValue(await _db.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 FROM playlist_items WHERE playlist_id = ?', [playlistId]))!;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.insert('playlist_items', {'playlist_id': playlistId, 'song_id': t.id, 'position': pos, 'added_at': now});
    await _db.update('playlists', {'updated_at': now}, where: 'id = ?', whereArgs: [playlistId]);
    _notify();
    return true;
  }

  Future<List<PlaylistEntry>> playlistTracks(int playlistId) async {
    final rows = await _db.query('playlist_items',
        where: 'playlist_id = ?', whereArgs: [playlistId], orderBy: 'position');
    return [
      for (final r in rows)
        if (byId(r['song_id'] as String) != null) PlaylistEntry(r['id'] as int, byId(r['song_id'] as String)!),
    ];
  }

  Future<void> removeFromPlaylist(int itemId) async {
    await _db.delete('playlist_items', where: 'id = ?', whereArgs: [itemId]);
    _notify();
  }

  /// Guarda el nuevo orden (lista completa de itemIds).
  Future<void> reorderPlaylist(int playlistId, List<int> itemIds) async {
    final b = _db.batch();
    for (var i = 0; i < itemIds.length; i++) {
      b.update('playlist_items', {'position': i}, where: 'id = ?', whereArgs: [itemIds[i]]);
    }
    b.update('playlists', {'updated_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?', whereArgs: [playlistId]);
    await b.commit(noResult: true);
    _notify();
  }

  // ------------------------------------------------------------ historial

  /// Registra una escucha. Cuenta si se oyó al menos 30 s o la mitad (regla del escritorio).
  Future<void> recordPlay(Track t, {required DateTime startedAt, required Duration listened,
      required String endReason, required bool offline}) async {
    if (listened < const Duration(seconds: 3)) return; // saltos inmediatos: no ensucian el historial
    final dur = t.duration;
    final counted = listened >= const Duration(seconds: 30) ||
        (dur != null && listened.inMilliseconds >= dur.inMilliseconds / 2);
    await ensureSong(t);
    await _db.insert('plays', {
      'song_id': t.id,
      'title': t.title,
      'artist': t.artist,
      'started_at': startedAt.millisecondsSinceEpoch,
      'listened_ms': listened.inMilliseconds,
      'duration_ms': dur?.inMilliseconds,
      'end_reason': endReason,
      'counted': counted ? 1 : 0,
      'offline': offline ? 1 : 0,
    });
    if (counted) {
      await _db.rawUpdate('UPDATE songs SET play_count = play_count + 1, last_played_at = ? WHERE id = ?',
          [startedAt.millisecondsSinceEpoch, t.id]);
      await _reload(t.id);
    }
    _notify();
  }

  Future<List<PlayRecord>> history({int limit = 200}) async {
    final rows = await _db.query('plays', orderBy: 'started_at DESC', limit: limit);
    return [
      for (final r in rows)
        PlayRecord(
          byId((r['song_id'] ?? '') as String) ??
              Track(id: (r['song_id'] ?? '') as String, title: r['title'] as String, artist: r['artist'] as String),
          DateTime.fromMillisecondsSinceEpoch(r['started_at'] as int),
          Duration(milliseconds: r['listened_ms'] as int),
          r['counted'] == 1,
        ),
    ];
  }

  Future<void> clearHistory() async {
    await _db.delete('plays');
    await _db.update('songs', {'play_count': 0, 'last_played_at': null});
    await _load();
    _notify();
  }

  /// Escuchadas hace poco (sin repetir), para Inicio.
  Future<List<Track>> recentlyPlayed({int limit = 12}) async {
    final rows = await _db.rawQuery(
        'SELECT song_id, MAX(started_at) AS t FROM plays WHERE song_id IS NOT NULL '
        'GROUP BY song_id ORDER BY t DESC LIMIT ?',
        [limit]);
    return [for (final r in rows) ?byId(r['song_id'] as String)];
  }

  /// Escuchadas desde [since] (aunque fuera poco): las recomendaciones no las repiten.
  /// Devuelve ids y "artista|título" normalizados (la misma canción en otro video).
  Future<({Set<String> ids, Set<String> keys})> heardSince(DateTime since) async {
    final rows = await _db.rawQuery(
        'SELECT DISTINCT song_id, title, artist FROM plays WHERE started_at >= ?', [since.millisecondsSinceEpoch]);
    return (
      ids: {for (final r in rows) ?(r['song_id'] as String?)},
      keys: {for (final r in rows) songKey(r['artist'] as String, r['title'] as String)},
    );
  }

  /// Escuchas que cuentan (>= 30 s) por canción desde [since], de más a menos.
  Future<List<({Track track, int plays})>> playCounts(DateTime since) async {
    final rows = await _db.rawQuery(
        'SELECT song_id, COUNT(*) AS n FROM plays WHERE counted = 1 AND song_id IS NOT NULL AND started_at >= ? '
        'GROUP BY song_id ORDER BY n DESC',
        [since.millisecondsSinceEpoch]);
    return [
      for (final r in rows)
        if (byId(r['song_id'] as String) case final t?) (track: t, plays: r['n'] as int),
    ];
  }

  /// Solo para pruebas: deja la biblioteca vacía (los archivos se borran aparte).
  Future<void> resetAll() async {
    await _db.delete('playlist_items');
    await _db.delete('playlists');
    await _db.delete('plays');
    await _db.delete('songs');
    _songs.clear();
    _stats.clear();
    _notify();
  }

  // ------------------------------------------------------------ mixes

  /// Canciones mínimas para un mix (el Mix diario sale con estas; los demás también).
  static const mixMinSongs = 3;

  /// Canciones que la app conoce (escuchadas, con Me gusta, descargadas o del celular).
  int get songCount => _songs.length + _local.keys.where((id) => !_songs.containsKey(id)).length;

  /// Mixes automáticos a partir del historial (misma idea que backend/mixes.py).
  Future<List<Mix>> mixes({DateTime? today}) async {
    const minSongs = mixMinSongs, maxSongs = 50;
    final now = today ?? DateTime.now();
    final day = '${now.year}-${now.month}-${now.day}';
    // Las mezclas largas no entran: un mix es de canciones.
    final songs = _all.where((t) => !t.isLongMix).toList();
    if (songs.length < minSongs) return const [];
    final monthAgo = now.subtract(const Duration(days: 30)).millisecondsSinceEpoch;

    final monthRows = await _db.rawQuery(
        'SELECT song_id, COUNT(*) AS n FROM plays WHERE counted = 1 AND song_id IS NOT NULL AND started_at >= ? '
        'GROUP BY song_id ORDER BY n DESC',
        [monthAgo]);
    final month = {for (final r in monthRows) r['song_id'] as String: r['n'] as int};
    DateTime recent(Track t) => _stats[t.id]?.lastPlayed ?? DateTime(0);
    final mixes = <Mix>[];

    // Más escuchadas
    final top = songs.where((t) => (_stats[t.id]?.playCount ?? 0) > 0).toList()
      ..sort((a, b) {
        final c = _stats[b.id]!.playCount.compareTo(_stats[a.id]!.playCount);
        return c != 0 ? c : recent(b).compareTo(recent(a));
      });
    final topMonth = [for (final id in month.keys) ?byId(id)];

    // Por artista: los que más escuchas (o, con poco historial, los que más canciones tienen)
    final byArtist = <String, List<Track>>{};
    final artistName = <String, String>{};
    for (final t in songs) {
      for (final a in splitArtists(t.artist)) {
        final k = normalizeName(a);
        if (k.isEmpty || a == 'Artista desconocido') continue;
        (byArtist[k] ??= []).add(t);
        artistName.putIfAbsent(k, () => a);
      }
    }
    int score(List<Track> l) =>
        l.fold(0, (s, t) => s + (month[t.id] ?? 0) * 3 + (_stats[t.id]?.playCount ?? 0)) +
        (l.any((t) => t.liked) ? 1 : 0);
    final candidates = byArtist.entries.where((e) => e.value.length >= minSongs).toList()
      ..sort((a, b) {
        final c = score(b.value).compareTo(score(a.value));
        return c != 0 ? c : b.value.length.compareTo(a.value.length);
      });

    // Mix diario: favoritas + olvidadas + el resto, cambia cada día
    final rng = Random(day.hashCode);
    final favs = songs.where((t) => (_stats[t.id]?.playCount ?? 0) > 0 || t.liked || month.containsKey(t.id)).toList()
      ..shuffle(rng);
    final favIds = {for (final t in favs) t.id};
    final forgotten = songs
        .where((t) => !favIds.contains(t.id) && recent(t).millisecondsSinceEpoch < monthAgo)
        .toList()
      ..shuffle(rng);
    final rest = songs.where((t) => !favIds.contains(t.id)).toList()..shuffle(rng);
    final daily = <Track>[...favs.take(12), ...forgotten.take(8)];
    for (final t in rest) {
      if (daily.length >= 30) break;
      if (!daily.contains(t)) daily.add(t);
    }
    daily.shuffle(rng);
    mixes.add(Mix(
      id: 'daily',
      title: l10n.mixDailyTitle,
      subtitle: l10n.mixDailySubtitle(now.day.toString().padLeft(2, '0'), now.month.toString().padLeft(2, '0')),
      tracks: daily.take(maxSongs).toList(),
    ));

    if (top.length >= minSongs) {
      mixes.add(Mix(
          id: 'top', title: l10n.mixTopTitle, subtitle: l10n.mixTopSubtitle, tracks: top.take(maxSongs).toList()));
    }
    if (topMonth.length >= minSongs) {
      mixes.add(Mix(
          id: 'month', title: l10n.mixMonthTitle, subtitle: l10n.mixMonthSubtitle, tracks: topMonth.take(maxSongs).toList()));
    }
    final artistRng = Random('$day-artists'.hashCode);
    for (final e in candidates.take(4)) {
      final name = artistName[e.key]!;
      final list = List.of(e.value)..shuffle(artistRng);
      mixes.add(Mix(id: 'artist:${e.key}', title: l10n.mixArtistTitle(name), subtitle: l10n.mixArtistSubtitle(name), tracks: list.take(maxSongs).toList()));
    }

    // Por género ("Mix de Salsa"): los que más escuchas, con al menos 8 canciones.
    final byGenre = <String, List<Track>>{};
    for (final t in songs) {
      final g = t.genre;
      if (g != null && g != 'Otros') (byGenre[g] ??= []).add(t);
    }
    final genreList = byGenre.entries.where((e) => e.value.length >= 8).toList()
      ..sort((a, b) {
        final c = score(b.value).compareTo(score(a.value));
        return c != 0 ? c : b.value.length.compareTo(a.value.length);
      });
    final genreRng = Random('$day-genres'.hashCode);
    for (final e in genreList.take(4)) {
      final list = List.of(e.value)..shuffle(genreRng);
      mixes.add(Mix(
        // Sin "/" ni espacios: el id va en la ruta (/mix/genre-hip-hop-rap).
        id: 'genre-${normalizeName(e.key).replaceAll(RegExp('[^a-z0-9]+'), '-')}',
        title: l10n.mixGenreTitle(e.key),
        subtitle: l10n.mixGenreSubtitle(e.key),
        tracks: list.take(maxSongs).toList(),
      ));
    }
    return mixes;
  }
}
