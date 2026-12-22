import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart' show debugPrint;

import '../../core/title_parser.dart';
import '../../l10n/l10n.dart' show unknownArtist;
import '../covers/cover_finder.dart' show cleanSongTitle, matches;
import '../library/library_repository.dart';
import '../models/track.dart';
import 'genre_rules.dart';

/// Pone género a las canciones de tu biblioteca sin que tengas que hacerlo a mano.
///
/// Para cada canción sin género (ni a mano ni en las etiquetas del archivo):
/// 1. el título, el álbum o el nombre del archivo ("Mix Vallenato", "2023 House Mix");
/// 2. Deezer (busca la canción y mira el género de su álbum), sin claves;
/// 3. iTunes, si Deezer no la encuentra o dice algo muy general ("Latin Music", "Pop");
/// 4. si nada, el género que más tiene ese artista en tu biblioteca.
/// Va de a una canción, en segundo plano, y recuerda lo que encontró (y lo que no, para
/// no volver a buscarlo en 30 días).
class GenreFinder {
  LibraryRepository? _lib;
  bool Function() enabled = () => true;
  bool _running = false;
  Timer? _again;
  StreamSubscription<int>? _sub;

  /// Género de cada álbum de Deezer (varias canciones comparten álbum).
  final _deezerAlbums = <int, String?>{};

  /// Progreso (para la prueba y Ajustes): cuántas se revisaron en esta pasada.
  int checked = 0, found = 0;

  bool get running => _running;

  void start(LibraryRepository lib) {
    _lib = lib;
    // Cuando cambia la biblioteca (descargas, me gusta, música nueva) se revisa otra vez.
    _sub ??= lib.changes.listen((_) {
      _again?.cancel();
      _again = Timer(const Duration(seconds: 20), run);
    });
    unawaited(run());
  }

  Future<void> run() async {
    final lib = _lib;
    if (lib == null || _running || !enabled()) return;
    _running = true;
    try {
      final songs = await lib.searchableSongs();
      final todo = [
        for (final t in songs)
          if (!t.id.startsWith(Track.radioPrefix) && lib.needsAutoGenre(t)) t,
      ];
      if (todo.isEmpty) return;
      debugPrint('DRGENRE ${todo.length} canciones sin género');
      // Primero lo que no necesita internet (títulos y álbumes que dicen el género).
      final online = <Track>[];
      for (final t in todo) {
        final g = genreFromText('${t.title} ${t.album ?? ''}');
        if (g != null) {
          await lib.setAutoGenre(t.id, g, 'titulo', notify: false);
          checked++;
          found++;
        } else {
          online.add(t);
        }
      }
      lib.notifyChanged();
      var sinceNotify = 0, netErrors = 0;
      for (final t in online) {
        if (!enabled()) break;
        String? genre;
        String source = 'internet';
        try {
          (genre, source) = await _lookup(t);
          netErrors = 0;
        } on SocketException catch (e) {
          // Un corte suelto no detiene la pasada; varios seguidos: sin internet, se sigue luego.
          debugPrint('DRGENRE red: $e');
          if (++netErrors >= 3) {
            debugPrint('DRGENRE sin internet: se sigue más tarde');
            break;
          }
          await Future<void>.delayed(const Duration(seconds: 20));
          continue;
        } catch (e) {
          debugPrint('DRGENRE "${t.artist} - ${t.title}": $e');
          continue; // error pasajero: no se guarda, se reintenta en la próxima pasada
        }
        await lib.setAutoGenre(t.id, genre, source, notify: false);
        checked++;
        if (genre != null) {
          found++;
          sinceNotify++;
        }
        if (sinceNotify >= 15) {
          sinceNotify = 0;
          lib.notifyChanged();
        }
      }
      // Los que no se encontraron toman el género que más tiene su artista.
      await _byArtist(lib, online);
      lib.notifyChanged();
      debugPrint('DRGENRE listo: $found con género de $checked revisadas');
    } finally {
      _running = false;
    }
  }

  Future<(String?, String)> _lookup(Track t) async {
    final artist = t.artist == unknownArtist ? null : splitArtists(t.artist).firstOrNull ?? t.artist;
    final title = cleanSongTitle(t.title);
    final (deezer, deezerRaw) = await _deezer(title, artist);
    if (deezer != null && !vagueGenres.contains(deezer)) return (deezer, 'deezer');
    // Deezer no la tiene o dice algo general ("Latin Music", "Pop", "Dance"): iTunes separa
    // mejor la música latina ("Salsa y Tropical", "Urbano latino", "Regional mexicano").
    final itunes = await _itunes(title, artist);
    if (itunes != null && (deezer == null || !vagueGenres.contains(itunes))) return (itunes, 'itunes');
    if (deezer != null) return (deezer, 'deezer');
    // Encontrada pero con un género que no se reconoce: "Otros" (mejor que buscarla siempre).
    if (deezerRaw != null && !isVagueLatin(deezerRaw)) return ('Otros', 'deezer');
    return (null, 'ninguno');
  }

  /// (género agrupado, nombre tal cual) del álbum de la canción en Deezer.
  Future<(String?, String?)> _deezer(String title, String? artist) async {
    final q = artist == null ? title : 'artist:"$artist" track:"$title"';
    final data = await _getJson(Uri.https('api.deezer.com', '/search', {'q': q, 'limit': '8'}));
    for (final r in ((data as Map)['data'] as List? ?? const []).cast<Map>()) {
      if (!matches(title, artist, r['title'] as String? ?? '', (r['artist'] as Map?)?['name'] as String? ?? '')) continue;
      final albumId = (r['album'] as Map?)?['id'] as int?;
      if (albumId == null) return (null, null);
      final String? raw;
      if (_deezerAlbums.containsKey(albumId)) {
        raw = _deezerAlbums[albumId];
      } else {
        final album = await _getJson(Uri.https('api.deezer.com', '/album/$albumId')) as Map;
        final names = [for (final g in ((album['genres'] as Map?)?['data'] as List? ?? const []).cast<Map>()) g['name'] as String];
        // Un álbum puede tener varios ("Latin Music", "Pop"): el primero que sea concreto.
        raw = names.where((n) => canonicalGenre(n) != null).firstOrNull ?? names.firstOrNull;
        _deezerAlbums[albumId] = raw;
      }
      return (canonicalGenre(raw, title: title), raw);
    }
    return (null, null);
  }

  Future<String?> _itunes(String title, String? artist) async {
    final data = await _getJson(Uri.https('itunes.apple.com', '/search', {
      'term': [?artist, title].join(' '),
      'media': 'music',
      'entity': 'song',
      'limit': '8',
      'country': 'CO', // nombres de géneros de la tienda de Colombia ("Salsa y Tropical")
    }));
    for (final r in ((data as Map)['results'] as List? ?? const []).cast<Map>()) {
      if (matches(title, artist, r['trackName'] as String? ?? '', r['artistName'] as String? ?? '')) {
        return canonicalGenre(r['primaryGenreName'] as String?, title: title);
      }
    }
    return null;
  }

  /// Las que no se encontraron: si su artista tiene otras con género, el que más se repite.
  Future<void> _byArtist(LibraryRepository lib, List<Track> tracks) async {
    final all = await lib.searchableSongs();
    final count = <String, Map<String, int>>{};
    for (final t in all) {
      final g = t.genre;
      // Solo los de la lista: un nombre raro de una etiqueta no se contagia a otras canciones.
      if (g == null || g == 'Otros' || !appGenres.contains(g)) continue;
      for (final a in splitArtists(t.artist)) {
        final k = normalizeName(a);
        if (k.isEmpty || a == unknownArtist) continue;
        final m = count[k] ??= {};
        m[g] = (m[g] ?? 0) + 1;
      }
    }
    for (final t in tracks) {
      final now = lib.byId(t.id) ?? t;
      if (now.genre != null || !lib.needsAutoGenre(now, retry: Duration.zero)) continue;
      final m = count[normalizeName(splitArtists(t.artist).firstOrNull ?? '')];
      if (m == null || m.isEmpty) continue;
      final best = m.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
      await lib.setAutoGenre(t.id, best, 'artista', notify: false);
      found++;
    }
  }

  // Ritmo de cada servicio (son gratis y sin claves: no hay que abusar). iTunes deja unas
  // 20 consultas por minuto; Deezer, muchas más.
  final _last = <String, DateTime>{};
  static const _gap = {'api.deezer.com': Duration(milliseconds: 300), 'itunes.apple.com': Duration(milliseconds: 3300)};

  Future<Object?> _getJson(Uri uri) async {
    for (var attempt = 0;; attempt++) {
      final gap = _gap[uri.host] ?? const Duration(seconds: 1);
      final last = _last[uri.host];
      if (last != null) {
        final wait = gap - DateTime.now().difference(last);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }
      _last[uri.host] = DateTime.now();
      try {
        return await _fetchJson(uri);
      } on HttpException catch (e) {
        // "Demasiadas consultas": se espera un minuto y se reintenta (una vez).
        if (!e.message.contains('429') || attempt > 0) rethrow;
        debugPrint('DRGENRE ${uri.host} pide esperar: 1 min');
        await Future<void>.delayed(const Duration(minutes: 1));
      }
    }
  }

  Future<Object?> _fetchJson(Uri uri) async {
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..userAgent = 'BunkerAudio/1.0 (Android)';
    try {
      final res = await (await http.getUrl(uri)).close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      return jsonDecode(await res.transform(utf8.decoder).join());
    } finally {
      http.close();
    }
  }
}

/// Instancia única.
final genreFinder = GenreFinder();
