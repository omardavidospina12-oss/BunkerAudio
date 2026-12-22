/// Artistas, listas y álbumes de YouTube (resultados planos de yt-dlp).
library;

import '../../core/title_parser.dart';

/// Miniatura más grande de una entrada de yt-dlp ("//yt3..." → "https://yt3...").
String? bestThumbnail(Object? thumbnails) {
  if (thumbnails is! List || thumbnails.isEmpty) return null;
  final list = thumbnails.whereType<Map>().where((t) => t['url'] is String).toList();
  if (list.isEmpty) return null;
  list.sort((a, b) => ((a['width'] as num?) ?? 0).compareTo((b['width'] as num?) ?? 0));
  final url = list.last['url'] as String;
  return url.startsWith('//') ? 'https:$url' : url;
}

/// Canal de un artista.
class YtArtist {
  const YtArtist({required this.id, required this.name, this.thumbnail, this.followers, this.verified = false});

  final String id;
  final String name;
  final String? thumbnail;
  final int? followers;
  final bool verified;

  /// Desde un canal de la búsqueda de YouTube. Los canales automáticos ("X - Topic")
  /// se muestran con el nombre del artista.
  factory YtArtist.fromYtDlp(Map<String, dynamic> e) {
    final raw = ((e['title'] ?? e['channel'] ?? '') as String).trim();
    return YtArtist(
      id: (e['channel_id'] ?? e['id']) as String,
      name: cleanChannel(raw).name ?? raw,
      thumbnail: bestThumbnail(e['thumbnails']),
      followers: (e['channel_follower_count'] as num?)?.toInt(),
      verified: e['channel_is_verified'] == true,
    );
  }

  /// "5,2 M suscriptores"
  String get followersText {
    final n = followers;
    if (n == null || n <= 0) return 'Artista';
    final String v;
    if (n >= 1000000) {
      v = '${(n / 1000000).toStringAsFixed(n >= 10000000 ? 0 : 1).replaceAll('.', ',').replaceAll(',0', '')} M';
    } else if (n >= 1000) {
      v = '${(n / 1000).round()} mil';
    } else {
      v = '$n';
    }
    return '$v ${n == 1 ? 'suscriptor' : 'suscriptores'}';
  }

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'thumbnail': thumbnail, 'followers': followers, 'verified': verified};

  factory YtArtist.fromJson(Map<String, dynamic> j) => YtArtist(
        id: j['id'] as String,
        name: j['name'] as String,
        thumbnail: j['thumbnail'] as String?,
        followers: (j['followers'] as num?)?.toInt(),
        verified: j['verified'] == true,
      );
}

/// Lista de reproducción o álbum de YouTube.
class YtPlaylist {
  const YtPlaylist({required this.id, required this.title, this.owner, this.thumbnail, this.isAlbum = false});

  final String id;
  final String title;
  final String? owner;
  final String? thumbnail;

  /// Álbum oficial (lanzamientos del artista: listas OLAK5uy_…).
  final bool isAlbum;

  factory YtPlaylist.fromYtDlp(Map<String, dynamic> e, {bool isAlbum = false}) {
    final owner = (e['channel'] ?? e['uploader']) as String?;
    return YtPlaylist(
      id: e['id'] as String,
      title: ((e['title'] ?? 'Sin título') as String).trim(),
      owner: owner == null ? null : splitTopic(owner),
      thumbnail: bestThumbnail(e['thumbnails']),
      isAlbum: isAlbum || (e['id'] as String).startsWith('OLAK5uy_'),
    );
  }
}

/// "Pink Floyd - Topic" → "Pink Floyd" (también "VEVO", "Official"…).
String splitTopic(String channel) => cleanChannel(channel).name ?? channel;

/// ¿El canal [name] es del artista buscado [query]? (sin tildes ni mayúsculas).
bool sameArtist(String name, String query) {
  final a = normalizeName(splitTopic(name)), b = normalizeName(query);
  return a.isNotEmpty && b.isNotEmpty && (a == b || a.startsWith('$b ') || b.startsWith('$a '));
}
