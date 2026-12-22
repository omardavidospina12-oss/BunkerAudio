/// Limpieza de títulos y artistas de YouTube.
///
/// Es la misma lógica de la app de escritorio (backend/library.py: parse_title,
/// clean_channel, split_artists, y backend/lyrics.py: clean_title), más la
/// limpieza de emojis y de "HD", "4K", etc. sueltos.
library;


// Palabras que, dentro de () o [], son "ruido" de YouTube y no parte del título.
const _noiseWords = r'official|oficial|video|v[íi]deo|audio|lyrics?|letra|visuali[sz]er|mv|m/v|hd|hq|4k|8k|'
    r'1080p|720p|clip|videoclip|en vivo|live session|music video|full album|álbum completo|album completo|'
    r'remaster(?:ed|izado)?|explicit|sub(?:titulado)?|espa[ñn]ol|english|color coded|visual';

final _noiseBrackets = RegExp(r'\s*[\(\[\{][^\)\]\}]*\b(?:' + _noiseWords + r')\b[^\)\]\}]*[\)\]\}]',
    caseSensitive: false, unicode: true);
final _trackNo = RegExp(r'^\s*\d{1,2}\s*[.)\-]\s+');
final _separator = RegExp(r'\s+[-–—]\s*|\s*[-–—]\s+');
final _pipe = RegExp(r'\s+[|｜]\s+|\s+//\s+');
final _hashtag = RegExp(r'#\S+');
// Emojis y adornos: todo lo que no sea letra, número, espacio o puntuación común.
final _decor = RegExp(r"[^\p{L}\p{M}\p{N}\s()\[\]{}'’&,.!?¿¡:/+\-–—|｜$@*°]", unicode: true);
// Ruido suelto al final: "Tema Official Video", "Tema HD", "Tema (Letra)".
final _trailing = RegExp(
    r'(?:[\s,]+(?:official|oficial|music|lyrics?|letra|video|v[íi]deo|audio|clip|visualizer|hd|hq|4k|mv))+\s*$',
    caseSensitive: false,
    unicode: true);
// Firma del que subió el video al final: "Tema - /Jconver/".
final _uploaderTag = RegExp(r'\s*[-–—]?\s*/[^/\s]+/\s*$');
final _emptyBrackets = RegExp(r'\s*[\(\[\{]\s*[\)\]\}]');

final _channelSuffix = RegExp(
    r'\s*(?:-\s*topic|vevo|tv|official|oficial|music|musica|música|channel|records?)\s*$',
    caseSensitive: false,
    unicode: true);
final _autoChannel = RegExp(r'(-\s*topic|vevo)\s*$', caseSensitive: false);

final _artistSplit = RegExp(r'\s*(?:,|;|\s/\s|\s+(?:feat\.?|ft\.?|featuring|x|vs\.?)\s+)\s*', caseSensitive: false);

final _liveWords = RegExp(r'\ben vivo\b|\blive\b|\bconcierto\b|\bconcert\b|\bunplugged\b|\bdesde\b.*\bestadio\b',
    caseSensitive: false, unicode: true);

/// Minúsculas, sin tildes ni signos: para comparar nombres.
String normalizeName(String? text) {
  const from = 'áàäâãåéèëêíìïîóòöôõúùüûñçÁÀÄÂÃÅÉÈËÊÍÌÏÎÓÒÖÔÕÚÙÜÛÑÇ';
  const to = 'aaaaaaeeeeiiiiooooouuuuncAAAAAAEEEEIIIIOOOOOUUUUNC';
  final buf = StringBuffer();
  for (final ch in (text ?? '').split('')) {
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch);
  }
  return buf.toString().toLowerCase().replaceAll(RegExp(r'[^0-9a-z]+'), ' ').trim();
}

/// "De La Ghetto - Topic" → ("De La Ghetto", canal automático del artista).
({String? name, bool auto}) cleanChannel(String? channel) {
  if (channel == null || channel.trim().isEmpty) return (name: null, auto: false);
  var name = channel.trim();
  final auto = _autoChannel.hasMatch(name);
  for (var i = 0; i < 2; i++) {
    name = name.replaceAll(_channelSuffix, '').trim();
    name = name.replaceAll(RegExp(r'^[\s-]+|[\s-]+$'), '');
  }
  return (name: name.isEmpty ? null : name, auto: auto);
}

/// "Feid, El Americano" → ["Feid", "El Americano"]. No separa "&" ni "y".
List<String> splitArtists(String? artist) {
  if (artist == null || artist.trim().isEmpty) return const [];
  return artist.split(_artistSplit).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
}

String _tidy(String t) => t
    .replaceAll(_emptyBrackets, '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'^[\s\-–—_.,|]+|[\s\-–—_.,|]+$'), '')
    .trim();

/// Quita el ruido de un texto: hashtags, emojis, "(Official Video)", "[4K]", "HD"…
String cleanNoise(String raw) {
  var t = raw.replaceAll(_hashtag, ' ').replaceAll(_uploaderTag, '').replaceAll(_decor, ' ');
  t = t.replaceAll(_noiseBrackets, '');
  t = _tidy(t);
  // Puede quedar ruido encadenado al final ("Tema - Video Oficial HD").
  for (var i = 0; i < 3; i++) {
    final before = t;
    t = _tidy(t.replaceAll(_trailing, ''));
    if (t == before) break;
  }
  return t;
}

/// Título y artista a partir de un título de YouTube y su canal.
///
/// "Linkin Park - In The End (Official HD Music Video)" → (Linkin Park, In The End).
/// Si el canal coincide con la parte derecha ("La Rebelión - Joe Arroyo" en el
/// canal de Joe Arroyo), se entiende que el orden está invertido.
({String artist, String title}) parseYoutubeTitle(String raw, String? channel) {
  var text = raw.trim();
  text = text.split(_pipe).first; // lo de después de " | " suele ser el álbum o el canal
  // "In The End [Official Video] - Linkin Park": el ruido va pegado a la canción, así que si
  // solo aparece a la izquierda del guion, el orden es "Canción - Artista".
  final rawSep = _separator.firstMatch(text);
  final noiseLeftOnly = rawSep != null &&
      _noiseBrackets.hasMatch(text.substring(0, rawSep.start)) &&
      !_noiseBrackets.hasMatch(text.substring(rawSep.end));
  text = cleanNoise(text).replaceFirst(_trackNo, '');

  final ch = cleanChannel(channel).name;
  String? artist;
  final m = _separator.firstMatch(text);
  if (m != null) {
    final left = cleanNoise(text.substring(0, m.start));
    final right = cleanNoise(text.substring(m.end));
    // "Diomedes Díaz- Audio": si a la derecha solo había ruido, no se separa.
    if (left.isNotEmpty && right.isNotEmpty) {
      artist = left;
      text = right;
      final chKey = normalizeName(ch);
      final byChannel = ch != null && chKey == normalizeName(text) && chKey != normalizeName(artist);
      final channelIsLeft = ch != null && chKey == normalizeName(artist);
      if (byChannel || (noiseLeftOnly && !channelIsLeft)) {
        (artist, text) = (text, artist); // "Canción - Artista"
      }
    } else {
      text = left.isNotEmpty ? left : right;
    }
  }
  artist ??= ch;
  final title = _tidy(text).isEmpty ? raw.trim() : _tidy(text);
  return (
    artist: (artist == null || artist.isEmpty) ? 'Artista desconocido' : _fixCaps(artist),
    title: _fixCaps(title),
  );
}

/// "JOE ARROYO" → "Joe Arroyo" (solo si todo el texto está en mayúsculas).
String _fixCaps(String s) {
  final letters = s.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  if (letters.length < 4 || letters != letters.toUpperCase()) return s;
  return s.toLowerCase().replaceAllMapped(
        RegExp(r"(^|[\s(\[\-/&,.¿¡'])(\p{L})", unicode: true),
        (m) => '${m[1]}${m[2]!.toUpperCase()}',
      );
}

/// Más de 15 minutos: álbum completo, concierto, mezcla…
const longThreshold = Duration(minutes: 15);

/// Etiqueta para videos largos: "En vivo" o "Álbum completo". Null si es una canción normal.
String? longLabel(String rawTitle, Duration? duration) {
  if (duration == null || duration < longThreshold) return null;
  return _liveWords.hasMatch(rawTitle) ? 'En vivo' : 'Álbum completo';
}

/// Si el título contiene al principio o al final un artista conocido (que aparece en otros
/// resultados de la misma búsqueda), lo separa: "En Barranquilla Me Quedo. Joe Arroyo"
/// subido por "Cuto Sosa" → (Joe Arroyo, En Barranquilla Me Quedo).
({String artist, String title})? splitKnownArtist(String title, Iterable<String> known) {
  final names = known.toList()..sort((a, b) => b.length.compareTo(a.length));
  for (final name in names) {
    final n = RegExp.escape(name);
    final end = RegExp(r'^(.+?)\s*[.\-–—:,|]\s*' + n + r'\s*$', caseSensitive: false, unicode: true)
        .firstMatch(title);
    final start = RegExp('^$n' r'\s*[.\-–—:,|]\s*(.+)$', caseSensitive: false, unicode: true)
        .firstMatch(title);
    final rest = (end ?? start)?.group(1);
    if (rest != null && _tidy(rest).isNotEmpty) return (artist: name, title: _tidy(rest));
  }
  return null;
}
