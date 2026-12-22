// Géneros agrupados en español: los nombres que traen Deezer, iTunes o las etiquetas de los
// archivos ("Latin Urban", "Salsa y Tropical", "Rap/Hip Hop"…) se llevan a una lista corta.

/// Géneros de la app, en el orden en que se muestran.
const appGenres = [
  'Salsa',
  'Reguetón',
  'Vallenato',
  'Bachata',
  'Merengue',
  'Cumbia',
  'Champeta',
  'Popular/Rancheras',
  'Baladas',
  'Pop',
  'Rock',
  'Rock en español',
  'Metal',
  'Electrónica',
  'Hip hop/Rap',
  'Reggae',
  'R&B/Soul',
  'Jazz/Blues',
  'Clásica',
  'Otros',
];

/// Géneros "anchos": si Deezer dice esto, se pregunta también a iTunes por uno más preciso.
const vagueGenres = {'Pop', 'Electrónica', 'Otros'};

String _plain(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .replaceAll('ñ', 'n');

/// Reglas en orden: la primera que coincide gana (lo específico antes que lo general).
const _rules = <(String, List<String>)>[
  ('Champeta', ['champeta']),
  ('Vallenato', ['vallenat']),
  ('Bachata', ['bachata']),
  ('Merengue', ['merengue']),
  ('Cumbia', ['cumbia']),
  ('Salsa', ['salsa', 'tropical', 'son cubano', 'timba', 'boogaloo', 'guaracha']),
  ('Reguetón', ['reggaeton', 'regueton', 'reggaeton', 'urbano latino', 'latin urban', 'urbano', 'dembow', 'perreo', 'trap latino']),
  ('Popular/Rancheras', [
    'ranchera', 'regional mexican', 'mexicana', 'mexicano', 'mariachi', 'corrido', 'norten', 'banda', 'grupero',
    'musica popular', 'popular', 'despecho', 'carrilera', 'guasca',
  ]),
  ('Metal', ['metal']),
  ('Rock en español', ['rock en espanol', 'rock latino', 'latin rock', 'rock y alternativo latino', 'alternativo latino']),
  ('Hip hop/Rap', ['hip hop', 'hip-hop', 'hiphop', 'rap', 'trap', 'drill']),
  ('Electrónica', [
    'electro', 'electronic', 'electronica', 'dance', 'house', 'techno', 'edm', 'trance', 'dubstep', 'drum',
    'deep', 'lofi', 'lo-fi', 'chill', 'ambient', 'club',
  ]),
  ('Rock', ['rock', 'alternative', 'alternativ', 'indie', 'punk', 'grunge', 'new wave']),
  ('Reggae', ['reggae', 'dancehall', 'ska']),
  ('R&B/Soul', ['r&b', 'rnb', 'r & b', 'soul', 'funk']),
  ('Jazz/Blues', ['jazz', 'blues', 'swing']),
  ('Clásica', ['classical', 'clasica', 'opera', 'orchestra', 'orquesta sinfonica']),
  ('Baladas', ['balada', 'ballad', 'bolero', 'romantic', 'romantica', 'cantautor', 'singer/songwriter', 'trova']),
  ('Pop', ['pop', 'k-pop']),
  ('Otros', [
    'soundtrack', 'banda sonora', 'films', 'games', 'kids', 'infantil', 'children', 'folk', 'world', 'country',
    'christian', 'cristian', 'gospel', 'religio', 'african', 'brazil', 'brasil', 'samba', 'bossa', 'tango', 'flamenco',
    'comedy', 'spoken', 'instrumental', 'christmas', 'navidad', 'new age', 'easy listening', 'vocal', 'asian', 'indian',
  ]),
];

/// Nombres que no dicen nada del género (vienen en muchas etiquetas).
final _junk = RegExp(r'^(\(?\d+\)?|other|others|otro|otros|unknown|desconocido|genre|genero|misc|none|default|music|musica|blank|-|\?)$');

/// Categorías de YouTube: algunos programas de descarga las guardan como género del
/// archivo ("Entertainment", "People & Blogs"). No son géneros musicales.
const _youtubeCategories = {
  'entertainment', 'people & blogs', 'people and blogs', 'travel & events', 'film & animation', 'gaming',
  'comedy', 'education', 'news & politics', 'howto & style', 'science & technology', 'sports',
  'autos & vehicles', 'pets & animals', 'nonprofits & activism', 'shows', 'trailers', 'entretenimiento',
  'personas y blogs', 'viajes y eventos', 'cine y animacion', 'videojuegos', 'comedia', 'educacion',
  'noticias y politica', 'consejos practicos y estilo', 'ciencia y tecnologia', 'deportes', 'motor',
  'mascotas y animales', 'ong y activismo',
};

/// ¿Es una categoría de YouTube y no un género?
bool isYoutubeCategory(String raw) => _youtubeCategories.contains(_plain(raw).trim());

/// "Latin Music" y similares: no sirven solos (salsa, reguetón y vallenato son todos "latin").
bool isVagueLatin(String raw) {
  final s = _plain(raw).trim();
  return s.contains('latin') || s == 'latino' || s == 'musica latina' || s == 'world/latin';
}

/// Lleva un nombre de género cualquiera a uno de [appGenres] (null si no se reconoce).
String? canonicalGenre(String? raw, {String? title}) {
  if (raw == null) return null;
  final s = _plain(raw).trim();
  if (s.isEmpty || _junk.hasMatch(s)) return null;
  for (final (genre, keys) in _rules) {
    if (keys.any((k) => _hasKey(s, k))) {
      if (genre == 'Rock' && title != null && looksSpanish(title)) return 'Rock en español';
      return genre;
    }
  }
  return null;
}

/// La palabra clave aparece como palabra (o inicio de palabra): "rap" no debe saltar en "trapo".
bool _hasKey(String s, String key) {
  if (key.contains(' ') || key.contains('/') || key.contains('&') || key.contains('-')) return s.contains(key);
  return RegExp('(^|[^a-z])${RegExp.escape(key)}').hasMatch(s);
}

/// Palabras que, en un título, un álbum o el nombre de un archivo, sí dicen el género
/// ("Mix Vallenato 2024", "Salsa Brava y Dura", "2023 House Mix"). Más estrictas que [_rules]:
/// "pop", "rock" o "house" en un título suelen ser otra cosa ("House of the Rising Sun").
const _titleRules = <(String, List<String>)>[
  ('Champeta', ['champeta']),
  ('Vallenato', ['vallenat']),
  ('Bachata', ['bachata']),
  ('Merengue', ['merengue']),
  ('Cumbia', ['cumbia']),
  ('Salsa', ['salsa', 'son cubano', 'timba', 'boogaloo']),
  ('Reguetón', ['reggaeton', 'regueton', 'perreo', 'dembow']),
  ('Popular/Rancheras', ['ranchera', 'mariachi', 'corrido', 'norteno', 'despecho', 'carrilera']),
  ('Electrónica', ['house mix', 'deep house', 'tech house', 'techno', 'edm', 'lofi', 'lo-fi', 'electronica', 'trance', 'dubstep']),
  ('Baladas', ['bolero', 'baladas']),
];

/// Género a partir del título, el álbum o el nombre del archivo. Sin internet.
String? genreFromText(String text) {
  final s = _plain(text);
  for (final (genre, keys) in _titleRules) {
    if (keys.any((k) => _hasKey(s, k))) return genre;
  }
  return null;
}

/// ¿El título parece estar en español? (para separar "Rock en español" de "Rock").
bool looksSpanish(String title) {
  final raw = title.toLowerCase();
  if (RegExp('[áéíóúñ¿¡]').hasMatch(raw)) return true;
  const words = {
    'de', 'la', 'el', 'los', 'las', 'que', 'mi', 'tu', 'te', 'me', 'amor', 'corazon', 'en', 'y', 'no', 'por',
    'para', 'con', 'una', 'un', 'sin', 'yo', 'vida', 'noche', 'quiero', 'eres', 'como', 'cuando', 'donde',
  };
  final ws = _plain(title).split(RegExp('[^a-z]+')).where((w) => w.isNotEmpty).toList();
  return ws.where(words.contains).length >= (ws.length <= 3 ? 1 : 2);
}
