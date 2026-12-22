import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/title_parser.dart';
import '../../l10n/l10n.dart';
import '../models/track.dart';

/// Error de yt-dlp con un mensaje legible.
class YtDlpException implements Exception {
  YtDlpException(String raw) : message = _clean(raw);

  final String message;

  static String _clean(String raw) {
    // yt-dlp escribe "ERROR: ..." en stderr; nos quedamos con esa línea.
    final lines = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
    final error = lines.where((l) => l.startsWith('ERROR:')).firstOrNull;
    return (error ?? lines.lastOrNull ?? raw).replaceFirst('ERROR: ', '');
  }

  bool get isNetwork =>
      message.contains('Unable to download') ||
      message.contains('Failed to resolve') ||
      message.contains('No address associated') ||
      message.contains('Temporary failure in name resolution') ||
      message.contains('timed out') ||
      message.contains('Network is unreachable');

  bool get isUnavailable =>
      message.contains('Video unavailable') || message.contains('Private video') || message.contains('removed');

  /// Error del motor (extracción, 403, "confirma que no eres un bot"...): suele arreglarse
  /// actualizando yt-dlp. No lo son la falta de internet ni un video borrado o privado.
  bool get isEngine =>
      message.contains('403') || message.contains('Sign in') || (!isNetwork && !isUnavailable);

  /// Mensaje para mostrar en la app.
  @override
  String toString() {
    if (isNetwork) return l10n.ytErrorNetwork;
    if (isUnavailable) return l10n.ytErrorUnavailable;
    if (message.contains('Sign in') || message.contains('403')) {
      return l10n.ytErrorRejected;
    }
    return message;
  }
}

/// Enlace del video de una canción (se muestra sin sonido, al compás del audio).
class VideoStream {
  const VideoStream({required this.url, required this.headers, this.hls = false, this.height});

  final String url;
  final Map<String, String> headers;
  final bool hls;
  final int? height;

  /// Alto máximo: 720 se ve bien en un celular y no gasta datos de más.
  static const maxHeight = 720;

  /// Elige el video entre los `formats` de yt-dlp, o null si no hay ninguno que sirva.
  /// Prefiere enlace directo, H.264 (lo decodifica cualquier celular) y el mayor hasta 720p.
  static VideoStream? pick(Object? formats) {
    if (formats is! List) return null;
    Map? best;
    List<int>? bestScore;
    for (final f in formats.whereType<Map>()) {
      final vcodec = f['vcodec'], url = f['url'], protocol = f['protocol'];
      if (url is! String || vcodec is! String || vcodec == 'none' || f['has_drm'] == true) continue;
      final direct = protocol == 'https';
      if (!direct && protocol != 'm3u8_native') continue;
      final h = _side(f);
      if (h == null) continue;
      final score = [
        direct ? 1 : 0,
        h <= maxHeight ? 1 : 0,
        vcodec.startsWith('avc1') ? 1 : 0,
        h <= maxHeight ? h : -h,
        // A igual tamaño, 30 cuadros por segundo antes que 60 (menos datos y batería).
        ((f['fps'] as num?) ?? 0) <= 31 ? 1 : 0,
        // Sin audio dentro: aquí no se usa.
        f['acodec'] == 'none' ? 1 : 0,
      ];
      if (bestScore == null || _greater(score, bestScore)) {
        best = f;
        bestScore = score;
      }
    }
    if (best == null) return null;
    return VideoStream(
      url: best['url'] as String,
      headers: {for (final e in ((best['http_headers'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'},
      hls: best['protocol'] != 'https',
      height: _side(best),
    );
  }

  /// "720p" es el lado corto: en un video vertical, el ancho.
  static int? _side(Map f) {
    final h = (f['height'] as num?)?.toInt(), w = (f['width'] as num?)?.toInt();
    if (h == null) return null;
    return w != null && w < h ? w : h;
  }

  static bool _greater(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  Map<String, dynamic> toJson() => {'url': url, 'headers': headers, 'hls': hls, 'height': height};

  factory VideoStream.fromJson(Map<String, dynamic> j) => VideoStream(
        url: j['url'] as String,
        headers: (j['headers'] as Map).map((k, v) => MapEntry('$k', '$v')),
        hls: j['hls'] == true,
        height: j['height'] as int?,
      );
}

/// Enlace de audio listo para reproducir.
class ResolvedStream {
  ResolvedStream({
    required this.url,
    required this.headers,
    required this.expiresAt,
    this.ext,
    this.codec,
    this.bitrateKbps,
    this.duration,
    this.track,
    this.artist,
    this.album,
    this.video,
    this.videoChecked = false,
  });

  final String url;
  final Map<String, String> headers;
  final DateTime expiresAt;

  /// Video de la canción (null si no tiene, o si [videoChecked] es false: aún no se sabe).
  final VideoStream? video;

  /// False en los enlaces guardados por versiones sin modo video.
  final bool videoChecked;
  final String? ext;
  final String? codec;
  final double? bitrateKbps;
  final Duration? duration;

  /// Datos de YouTube Music (solo en canciones oficiales): título, artista y álbum reales.
  final String? track;
  final String? artist;
  final String? album;

  /// Válido si le quedan al menos 10 minutos.
  bool get isFresh => expiresAt.isAfter(DateTime.now().add(const Duration(minutes: 10)));

  factory ResolvedStream.fromYtDlp(Map<String, dynamic> j) {
    final url = j['url'] as String;
    final expire = int.tryParse(Uri.parse(url).queryParameters['expire'] ?? '');
    return ResolvedStream(
      url: url,
      headers: {
        for (final e in ((j['http_headers'] as Map?) ?? {}).entries) '${e.key}': '${e.value}',
      },
      expiresAt: expire != null
          ? DateTime.fromMillisecondsSinceEpoch(expire * 1000)
          : DateTime.now().add(const Duration(hours: 5)),
      ext: j['ext'] as String?,
      codec: j['acodec'] as String?,
      bitrateKbps: (j['abr'] as num?)?.toDouble(),
      duration: (j['duration'] as num?) == null ? null : Duration(seconds: (j['duration'] as num).round()),
      track: j['track'] as String?,
      artist: (j['artist'] as String?)?.split(',').map((a) => a.trim()).join(', '),
      album: j['album'] as String?,
      video: VideoStream.pick(j['formats']),
      videoChecked: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'url': url,
        'headers': headers,
        'expiresAt': expiresAt.millisecondsSinceEpoch,
        'ext': ext,
        'codec': codec,
        'abr': bitrateKbps,
        'duration': duration?.inSeconds,
        'track': track,
        'artist': artist,
        'album': album,
        'video': video?.toJson(),
        'videoChecked': videoChecked,
      };

  factory ResolvedStream.fromJson(Map<String, dynamic> j) => ResolvedStream(
        url: j['url'] as String,
        headers: (j['headers'] as Map).map((k, v) => MapEntry('$k', '$v')),
        expiresAt: DateTime.fromMillisecondsSinceEpoch(j['expiresAt'] as int),
        ext: j['ext'] as String?,
        codec: j['codec'] as String?,
        bitrateKbps: (j['abr'] as num?)?.toDouble(),
        duration: j['duration'] == null ? null : Duration(seconds: j['duration'] as int),
        track: j['track'] as String?,
        artist: j['artist'] as String?,
        album: j['album'] as String?,
        video: j['video'] == null ? null : VideoStream.fromJson(j['video'] as Map<String, dynamic>),
        videoChecked: j['videoChecked'] == true,
      );
}

/// Resultado de una descarga.
class DownloadResult {
  DownloadResult(this.uri, this.size, this.ext, this.track, this.artist, this.album);
  final String uri;
  final int size;
  final String ext;
  final String? track;
  final String? artist;
  final String? album;
}

/// Progreso de una descarga (0–100) y etapa ("downloading" / "processing").
typedef DownloadProgress = ({String id, double progress, String stage});

/// Acceso a yt-dlp (youtubedl-android) a través del canal de Kotlin.
class YtDlp {
  static const _ch = MethodChannel('drmusic/ytdlp');

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw YtDlpException(e.message ?? e.code);
    }
  }

  Future<String?> version() => _call<String>('version');

  Future<List<Track>> search(String query, {int limit = 20}) async {
    final out = await _call<String>('search', {'query': query, 'limit': limit});
    final j = jsonDecode(out!) as Map<String, dynamic>;
    final tracks = [
      for (final e in (j['entries'] as List? ?? const []).cast<Map<String, dynamic>>())
        // Solo videos (se descartan canales y listas que a veces aparecen).
        if ((e['id'] as String?)?.length == 11) Track.fromYtDlp(e),
    ];
    return refineArtists(tracks);
  }

  /// Videos subidos por terceros ("En Barranquilla Me Quedo. Joe Arroyo" en el canal de un fan):
  /// si el título nombra a un artista que aparece en otros resultados, ese es el artista.
  static List<Track> refineArtists(List<Track> tracks) {
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final t in tracks) {
      final k = normalizeName(t.artist);
      if (k.isEmpty || t.artist == 'Artista desconocido') continue;
      counts[k] = (counts[k] ?? 0) + 1;
      names.putIfAbsent(k, () => t.artist);
    }
    final known = [for (final e in counts.entries) if (e.value >= 2) names[e.key]!];
    if (known.isEmpty) return tracks;
    return [
      for (final t in tracks)
        switch (splitKnownArtist(t.title, known.where((k) => normalizeName(k) != normalizeName(t.artist)))) {
          final r? => Track(id: t.id, title: r.title, artist: r.artist, duration: t.duration, label: t.label),
          null => t,
        },
    ];
  }

  /// Lista plana de yt-dlp (búsquedas, Mix, álbumes, listas, canales) sin resolver cada
  /// video. [items] es el rango de yt-dlp ("21:40"): así se pide solo una página.
  Future<Map<String, dynamic>> listing(String url, {String? items}) async {
    final out = await _call<String>('listing', {'url': url, 'items': ?items});
    return jsonDecode(out!) as Map<String, dynamic>;
  }

  /// Entradas de [listing].
  static List<Map<String, dynamic>> entriesOf(Map<String, dynamic> j) =>
      (j['entries'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();

  /// Solo los videos de una lista (fuera canales y listas que a veces aparecen).
  static List<Track> videosOf(Map<String, dynamic> j) => refineArtists([
        for (final e in entriesOf(j))
          if ((e['id'] as String?)?.length == 11 && e['title'] != null) Track.fromYtDlp(e),
      ]);

  Future<ResolvedStream> resolve(String id) async {
    final out = await _call<String>('resolve', {'id': id});
    return ResolvedStream.fromYtDlp(jsonDecode(out!) as Map<String, dynamic>);
  }

  /// Detiene la resolución en curso de [id] (precargas que ya no sirven).
  Future<void> cancel(String id) async {
    try {
      await _ch.invokeMethod('cancel', {'processId': 'resolve_$id'});
    } catch (_) {}
  }

  static const _progress = EventChannel('drmusic/ytdlp/progress');
  Stream<DownloadProgress>? _progressStream;

  Stream<DownloadProgress> get downloadProgress => _progressStream ??= _progress
      .receiveBroadcastStream()
      .map((e) => e as Map)
      .map((e) => (
            id: e['id'] as String,
            progress: (e['progress'] as num).toDouble(),
            stage: (e['stage'] as String?) ?? 'downloading',
          ))
      .asBroadcastStream();

  /// Descarga en M4A (u Opus si no hay M4A) con etiquetas y carátula a Música/BunkerAudio.
  Future<DownloadResult> download(String id, {required String title, required String artist}) async {
    final r = (await _call<Map>('download', {'id': id, 'title': title, 'artist': artist}))!;
    return DownloadResult(
      r['uri'] as String,
      (r['size'] as num).toInt(),
      r['ext'] as String,
      r['track'] as String?,
      r['artist'] as String?,
      r['album'] as String?,
    );
  }

  Future<void> cancelDownload(String id) async {
    try {
      await _ch.invokeMethod('cancel', {'processId': 'dl_$id'});
    } catch (_) {}
  }

  Future<bool> deleteFile(String uri) async => (await _call<bool>('deleteFile', {'uri': uri})) ?? false;
  Future<bool> fileExists(String uri) async => (await _call<bool>('fileExists', {'uri': uri})) ?? false;

  /// Notificación de descargas (servicio en primer plano).
  Future<void> notifyDownloads(String text, int progress) =>
      _call('downloadsNotify', {'text': text, 'progress': progress});
  Future<void> stopDownloadsNotification() => _call('downloadsStop');

  /// Actualiza yt-dlp al último estable. Devuelve (estado, versión).
  Future<({String status, String? version})> update() async {
    final r = await _call<Map>('update');
    return (status: '${r?['status']}', version: r?['version'] as String?);
  }
}
