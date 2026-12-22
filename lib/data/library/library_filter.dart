import '../../core/title_parser.dart';
import '../models/track.dart';
import 'library_repository.dart';

/// Orden de una lista filtrada. [original]: el de la colección (lista, me gusta…).
enum LibrarySort { original, recent, name, artist, mostPlayed }

/// Filtro de la biblioteca: texto (título, artista, álbum y género), género y orden.
class LibraryFilter {
  const LibraryFilter({this.query = '', this.genre, this.sort = LibrarySort.original});
  final String query;
  final String? genre;
  final LibrarySort sort;

  /// Hay algo que reduce la lista (el orden solo la reordena).
  bool get narrows => query.trim().isNotEmpty || genre != null;

  LibraryFilter copyWith({String? query, String? genre, bool clearGenre = false, LibrarySort? sort}) => LibraryFilter(
        query: query ?? this.query,
        genre: clearGenre ? null : (genre ?? this.genre),
        sort: sort ?? this.sort,
      );
}

/// Palabras de la búsqueda, sin tildes ni signos.
List<String> searchWords(String query) => normalizeName(query).split(' ').where((w) => w.isNotEmpty).toList();

/// ¿La canción contiene todas las palabras (en título, artista, álbum o género)?
bool trackMatches(Track t, List<String> words) {
  if (words.isEmpty) return true;
  final text = normalizeName('${t.title} ${t.artist} ${t.album ?? ''} ${t.genre ?? ''}');
  return words.every(text.contains);
}

/// Aplica [f] a [tracks] (no cambia la lista original).
List<Track> applyLibraryFilter(LibraryRepository lib, List<Track> tracks, LibraryFilter f) {
  final words = searchWords(f.query);
  final genre = f.genre == null ? null : normalizeName(f.genre);
  final out = [
    for (final t in tracks)
      if (trackMatches(t, words) && (genre == null || normalizeName(t.genre) == genre)) t,
  ];
  int byName(Track a, Track b) => normalizeName(a.title).compareTo(normalizeName(b.title));
  switch (f.sort) {
    case LibrarySort.original:
      break;
    case LibrarySort.name:
      out.sort(byName);
    case LibrarySort.artist:
      out.sort((a, b) {
        final c = normalizeName(a.artist).compareTo(normalizeName(b.artist));
        return c != 0 ? c : byName(a, b);
      });
    case LibrarySort.recent:
      out.sort((a, b) => lib.addedAt(b).compareTo(lib.addedAt(a)));
    case LibrarySort.mostPlayed:
      out.sort((a, b) {
        final c = lib.playCountOf(b).compareTo(lib.playCountOf(a));
        return c != 0 ? c : byName(a, b);
      });
  }
  return out;
}

/// Letra con la que se agrupa una canción para saltar por letra ("#" si no empieza con letra).
String? letterOf(Track t, LibrarySort sort) {
  if (sort != LibrarySort.name && sort != LibrarySort.artist) return null;
  final s = normalizeName(sort == LibrarySort.artist ? t.artist : t.title);
  final c = s.isEmpty ? '#' : s[0].toUpperCase();
  return RegExp('[A-Z]').hasMatch(c) ? c : '#';
}
