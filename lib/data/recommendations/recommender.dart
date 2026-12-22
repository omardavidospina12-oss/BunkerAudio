import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/title_parser.dart';
import '../library/library_repository.dart';
import '../models/track.dart';
import '../youtube/browse_models.dart';
import '../youtube/youtube_repository.dart';

/// Recomendaciones "Para ti" de Inicio.
class ForYou {
  const ForYou({required this.tracks, required this.basedOn, required this.day});

  final List<Track> tracks;

  /// Artistas y géneros en los que se basan ("Pink Floyd, Salsa").
  final List<String> basedOn;
  final String day;
}

/// Canciones parecidas (el Mix de YouTube, vía yt-dlp) para la reproducción
/// automática, "Iniciar radio" y "Para ti". Nunca repite lo escuchado hace poco.
class Recommender {
  Recommender(this._yt, this._library, this._prefs);

  final YoutubeRepository _yt;
  final LibraryRepository _library;
  final SharedPreferences _prefs;

  /// Lo escuchado en este tiempo no se recomienda.
  static const recentWindow = Duration(days: 7);
  static const _kForYou = 'foryou.v1';

  /// Canciones parecidas a [seed], sin las de [exclude] (p. ej. la cola actual) ni las
  /// escuchadas hace poco. Sin álbumes completos ni videos de menos de 1 minuto.
  Future<List<Track>> similarTo(Track seed, {Iterable<Track> exclude = const [], int max = 20}) async {
    final id = await _youtubeId(seed);
    if (id == null) return const [];
    final heard = await _library.heardSince(DateTime.now().subtract(recentWindow));
    final ids = {...heard.ids, seed.id, id, for (final t in exclude) t.id};
    final keys = {...heard.keys, songKey(seed.artist, seed.title), for (final t in exclude) songKey(t.artist, t.title)};
    final out = <Track>[];
    for (final t in await _yt.related(id)) {
      if (!_fits(t) || ids.contains(t.id) || !keys.add(songKey(t.artist, t.title))) continue;
      out.add(t);
      if (out.length >= max) break;
    }
    debugPrint('DRRECO parecidas a ${seed.id}: ${out.length}');
    return out;
  }

  static bool _fits(Track t) =>
      !t.isLongMix && (t.duration == null || t.duration! >= const Duration(minutes: 1));

  /// Id de YouTube para pedir el Mix: las del celular se buscan por artista y título.
  Future<String?> _youtubeId(Track t) async {
    if (t.isYoutube) return t.id;
    final q = [if (t.artist != 'Artista desconocido') t.artist, t.title].join(' ');
    final found = await _yt.searchPage(q, 0);
    return found.where(_fits).firstOrNull?.id;
  }

  /// Canción con la que arranca la radio de un artista: su más conocida en YouTube.
  Future<Track?> artistSeed(String name) async {
    final found = (await _yt.searchPage(name, 0)).where(_fits).toList();
    return found.where((t) => sameArtist(t.artist, name)).firstOrNull ?? found.firstOrNull;
  }

  // ---------------------------------------------------------------- Para ti

  /// Guardado del día (sin internet): null si no hay o es de otro día.
  ForYou? cachedForYou() {
    final raw = _prefs.getString(_kForYou);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return ForYou(
        tracks: [for (final t in (j['tracks'] as List).cast<Map<String, dynamic>>()) _fromJson(t)],
        basedOn: (j['basedOn'] as List).cast<String>(),
        day: j['day'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// "Para ti": parecidas a lo que más escuchas (tus artistas y tu género favorito de los
  /// últimos 60 días). Se arma una vez al día; [force] la vuelve a armar.
  /// Null si todavía no hay historial suficiente.
  Future<ForYou?> forYou({bool force = false}) async {
    final cached = cachedForYou();
    final heard = await _library.heardSince(DateTime.now().subtract(recentWindow));
    if (!force && cached != null && cached.day == _today()) {
      // Lo escuchado desde que se armó se quita.
      final left = cached.tracks.where((t) => !heard.ids.contains(t.id)).toList();
      return ForYou(tracks: left, basedOn: cached.basedOn, day: cached.day);
    }

    final counts = await _library.playCounts(DateTime.now().subtract(const Duration(days: 60)));
    if (counts.isEmpty) return null;
    // Artistas que más escuchas, cada uno con su canción más escuchada como semilla.
    final byArtist = <String, ({String name, Track seed, int plays})>{};
    final genres = <String, int>{};
    for (final c in counts) {
      if (c.track.isLongMix) continue; // una mezcla larga no es buena semilla
      final name = splitArtists(c.track.artist).firstOrNull;
      if (c.track.genre != null) genres[c.track.genre!] = (genres[c.track.genre!] ?? 0) + c.plays;
      if (name == null || name == 'Artista desconocido') continue;
      final k = normalizeName(name);
      final prev = byArtist[k];
      byArtist[k] = prev == null
          ? (name: name, seed: c.track, plays: c.plays)
          // La semilla es la más escuchada; mejor si es de YouTube (no hay que buscarla).
          : (name: prev.name, seed: prev.seed.isYoutube || !c.track.isYoutube ? prev.seed : c.track, plays: prev.plays + c.plays);
    }
    final artists = byArtist.values.toList()..sort((a, b) => b.plays.compareTo(a.plays));
    final topGenre = (genres.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull?.key;

    final seeds = artists.take(3).toList();
    final sources = await Future.wait([
      for (final a in seeds) similarTo(a.seed, max: 25).catchError((Object _) => <Track>[]),
      if (topGenre != null)
        _yt.searchPage('$topGenre éxitos', 0).catchError((Object _) => <Track>[]),
    ]);
    // Intercaladas: una de cada fuente.
    final ids = <String>{...heard.ids};
    final keys = <String>{...heard.keys};
    final mixed = <Track>[];
    for (var i = 0; mixed.length < 30; i++) {
      var any = false;
      for (final s in sources) {
        if (i >= s.length) continue;
        any = true;
        final t = s[i];
        if (!_fits(t) || !ids.add(t.id) || !keys.add(songKey(t.artist, t.title))) continue;
        mixed.add(t);
      }
      if (!any) break;
    }
    if (mixed.isEmpty) return cached;
    final result = ForYou(
      tracks: mixed,
      basedOn: [for (final a in seeds) if (_looksLikeArtist(a.name)) a.name, ?topGenre],
      day: _today(),
    );
    await _prefs.setString(
        _kForYou,
        jsonEncode({
          'day': result.day,
          'basedOn': result.basedOn,
          'tracks': [for (final t in mixed) _toJson(t)],
        }));
    debugPrint('DRRECO para ti: ${mixed.length} canciones (${result.basedOn.length} fuentes)');
    return result;
  }

  /// Para el texto "Porque escuchas…": fuera los canales de recopilaciones
  /// ("Salsa Para Bailar and SALSA & BACHATA HITS"), que no son artistas.
  static bool _looksLikeArtist(String name) =>
      name.length <= 24 &&
      !RegExp(r'\b(?:hits|mix|music|m[uú]sica|lyrics?|letras?|records|tv|radio|playlists?|[eé]xitos|top|best|grandes|para bailar)\b|&|\band\b',
              caseSensitive: false)
          .hasMatch(name);

  static Map<String, Object?> _toJson(Track t) =>
      {'id': t.id, 'title': t.title, 'artist': t.artist, 'ms': t.duration?.inMilliseconds, 'album': t.album};

  static Track _fromJson(Map<String, dynamic> j) => Track(
        id: j['id'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String,
        duration: j['ms'] == null ? null : Duration(milliseconds: j['ms'] as int),
        album: j['album'] as String?,
      );
}
