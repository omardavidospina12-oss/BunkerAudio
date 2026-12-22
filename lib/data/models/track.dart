import 'package:audio_service/audio_service.dart';

import '../../core/default_cover.dart';
import '../../core/title_parser.dart';
import '../../l10n/l10n.dart';

/// Una canción, de tres orígenes según su id:
/// - YouTube (id de 11 caracteres); las descargadas tienen además [localUri].
/// - Música del celular: `local:<id de MediaStore>`, con [localUri].
/// - Emisora de radio: `radio:<uuid de Radio Browser>` (solo para reproducir).
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    this.duration,
    this.album,
    this.genre,
    this.label,
    this.localUri,
    this.liked = false,
    this.artUri,
  });

  static const localPrefix = 'local:';
  static const radioPrefix = 'radio:';

  final String id;
  final String title;
  final String artist;
  final Duration? duration;
  final String? album;
  final String? genre;

  /// "Álbum completo" o "En vivo" para videos de más de 15 minutos.
  final String? label;

  /// content:// del archivo descargado (Música/BunkerAudio).
  final String? localUri;
  final bool liked;

  /// Carátula que no sale de YouTube: archivo (música local) o logo de la emisora.
  final String? artUri;

  bool get isLocal => id.startsWith(localPrefix);
  bool get isRadio => id.startsWith(radioPrefix);
  bool get isYoutube => !isLocal && !isRadio;

  /// Descargada desde YouTube (las locales también tienen [localUri], pero no son descargas).
  bool get isDownloaded => localUri != null && isYoutube;

  /// Suena sin internet (descargada o guardada en el celular).
  bool get isOffline => localUri != null;
  bool get isLong => label != null;

  /// Mezcla o sesión de 20 minutos o más (p. ej. Music/DR Music PC/Mezclas): no entra en
  /// los mixes automáticos ni en las recomendaciones.
  bool get isLongMix => isLong || (duration != null && duration! >= const Duration(minutes: 20));

  /// Miniatura 16:9 sin franjas negras (siempre existe).
  String get thumbnail => 'https://i.ytimg.com/vi/$id/mqdefault.jpg';

  /// Miniatura grande 1280x720 (casi siempre existe; si no, usar [thumbnail]).
  String get thumbnailLarge => 'https://i.ytimg.com/vi/$id/hq720.jpg';

  /// Desde un resultado de búsqueda de yt-dlp (--flat-playlist).
  factory Track.fromYtDlp(Map<String, dynamic> e) {
    final seconds = (e['duration'] as num?)?.round();
    final duration = seconds == null || seconds <= 0 ? null : Duration(seconds: seconds);
    final raw = (e['title'] ?? 'Sin título') as String;
    final parsed = parseYoutubeTitle(raw, (e['channel'] ?? e['uploader']) as String?);
    return Track(
      id: e['id'] as String,
      title: parsed.title,
      artist: parsed.artist,
      duration: duration,
      label: longLabel(raw, duration),
    );
  }

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    String? genre,
    Duration? duration,
    String? localUri,
    bool clearLocalUri = false,
    bool clearGenre = false,
    bool? liked,
    String? artUri,
  }) =>
      Track(
        id: id,
        title: title ?? this.title,
        artist: artist ?? this.artist,
        duration: duration ?? this.duration,
        album: album ?? this.album,
        genre: clearGenre ? null : (genre ?? this.genre),
        label: label,
        localUri: clearLocalUri ? null : (localUri ?? this.localUri),
        liked: liked ?? this.liked,
        artUri: artUri ?? this.artUri,
      );

  MediaItem toMediaItem() => MediaItem(
        id: id,
        title: title,
        artist: artist,
        album: album,
        genre: genre,
        duration: duration,
        artUri: artUri != null && artUri!.isNotEmpty
            ? (artUri!.startsWith('/') ? Uri.file(artUri!) : Uri.parse(artUri!))
            : isYoutube
            ? Uri.parse(thumbnail)
            // Sin carátula (todavía): el logo en la notificación y la pantalla de bloqueo.
            : (defaultCoverPath == null ? null : Uri.file(defaultCoverPath!)),
        extras: {
          'liked': liked,
          'label': ?label,
          'localUri': ?localUri,
        },
      );

  factory Track.fromMediaItem(MediaItem m) => Track(
        id: m.id,
        title: m.title,
        // La notificación muestra el artista traducido: se vuelve al valor interno.
        artist: m.artist == l10n.commonUnknownArtist ? unknownArtist : m.artist ?? '',
        album: m.album,
        genre: m.genre,
        duration: m.duration,
        label: m.extras?['label'] as String?,
        localUri: m.extras?['localUri'] as String?,
        liked: m.extras?['liked'] == true,
        artUri: _artPathOf(m.artUri),
      );

  /// La carátula por defecto solo es para la notificación: en la app sigue la búsqueda normal.
  static String? _artPathOf(Uri? uri) {
    if (uri == null) return null;
    if (!uri.isScheme('file')) return uri.toString();
    final path = uri.toFilePath();
    return path == defaultCoverPath ? null : path;
  }
}
