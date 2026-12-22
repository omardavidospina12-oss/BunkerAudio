import 'dart:async';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../covers/cover_finder.dart';
import '../genres/genre_rules.dart';
import '../models/track.dart';

/// Música guardada en el celular (MediaStore de Android, vía LocalMusicBridge.kt).
class LocalMusic {
  static const _channel = MethodChannel('drmusic/local');
  final _art = <String, Future<String?>>{};

  /// Cuándo llegó cada archivo al celular (para ordenar por "recién agregadas").
  final addedAt = <String, DateTime>{};

  /// Carpeta de cada archivo (ruta completa, p. ej. "Music/Salsa"); se llena al leer la música.
  final folders = <String, String>{};

  /// Permiso para leer audio: READ_MEDIA_AUDIO en Android 13+, almacenamiento antes.
  Future<Permission> _permission() async {
    final audio = await Permission.audio.status;
    // En Android 12 o anterior Permission.audio no aplica (queda "denegado" para siempre).
    return audio.isGranted || await _isAndroid13() ? Permission.audio : Permission.storage;
  }

  Future<bool> _isAndroid13() async {
    final v = await _channel.invokeMethod<int>('sdkInt').catchError((_) => 33);
    return (v ?? 33) >= 33;
  }

  Future<bool> hasPermission() async => (await _permission()).isGranted;

  /// Pide el permiso. Devuelve null si Android ya no deja preguntar (hay que ir a Ajustes).
  Future<bool?> requestPermission() async {
    final p = await _permission();
    final s = await p.request();
    if (s.isGranted) return true;
    if (s.isPermanentlyDenied) return null;
    return false;
  }

  Future<void> openSettings() => openAppSettings();

  /// Lista las canciones del celular (sin las descargas de la app).
  Future<List<Track>> scan() async {
    final rows = await _channel.invokeListMethod<Map>('scan') ?? const [];
    folders.clear();
    return [for (final r in rows) _toTrack(r.cast<String, Object?>())];
  }

  Track _toTrack(Map<String, Object?> r) {
    final fileName = (r['fileName'] as String?) ?? '';
    final stem = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');
    var title = (r['title'] as String?)?.trim() ?? '';
    var artist = (r['artist'] as String?)?.trim() ?? '';
    final noArtist = artist.isEmpty || artist == '<unknown>';
    // Sin etiquetas, Android pone el nombre del archivo como título: se saca de ahí
    // ("Juanes - La Camisa Negra (Official Video).mp3" → título y artista).
    if (title.isEmpty || title == stem || noArtist) {
      final g = guessFromFileName(fileName.isEmpty ? title : fileName);
      if (title.isEmpty || title == stem) title = g.title;
      if (noArtist && g.artist != null) artist = g.artist!;
    }
    if (artist.isEmpty || artist == '<unknown>') artist = 'Artista desconocido';
    var album = (r['album'] as String?)?.trim();
    // Sin etiquetas, Android usa el nombre de la carpeta como álbum: eso no es un álbum.
    final folder = (r['folder'] as String?)?.trim();
    if (album == null || album.isEmpty || album == '<unknown>' || album == folder) album = null;
    final ms = (r['durationMs'] as num?)?.toInt();
    final added = (r['addedAt'] as num?)?.toInt();
    if (added != null) addedAt['${Track.localPrefix}${r['id']}'] = DateTime.fromMillisecondsSinceEpoch(added);
    final path = (r['folderPath'] as String?)?.trim();
    if (path != null && path.isNotEmpty) folders['${Track.localPrefix}${r['id']}'] = path;
    return Track(
      id: '${Track.localPrefix}${r['id']}',
      title: title,
      artist: artist,
      album: album,
      duration: ms == null || ms <= 0 ? null : Duration(milliseconds: ms),
      localUri: r['uri'] as String,
      genre: tagGenre(r['genre'] as String?, title),
    );
  }

  /// Género de la etiqueta del archivo: se respeta. Si es uno conocido se agrupa
  /// ("Salsa y Tropical" → Salsa); si no dice nada ("Other", "(12)") se ignora.
  static String? tagGenre(String? raw, String title) {
    final g = raw?.trim();
    if (g == null || g.isEmpty) return null;
    // "Latin" no dice cuál (salsa, reguetón, vallenato…): mejor buscarlo.
    if (isVagueLatin(g) || isYoutubeCategory(g)) return null;
    final canon = canonicalGenre(g, title: title);
    if (canon != null) return canon;
    if (RegExp(r'^(\(?\d+\)?|other|others|otro|otros|unknown|<unknown>|genre|none|misc|music|musica|-)$', caseSensitive: false)
        .hasMatch(g)) {
      return null;
    }
    return g;
  }

  /// Olvida la carátula recordada (el archivo cambió).
  void forgetArt(String trackId) => _art.remove(trackId);

  /// Ruta del JPG con la carátula del archivo (null si no tiene).
  Future<String?> art(String trackId) {
    if (!trackId.startsWith(Track.localPrefix)) return Future.value();
    return _art[trackId] ??= _channel
        .invokeMethod<String>('art', {'id': int.parse(trackId.substring(Track.localPrefix.length))})
        .catchError((_) => null);
  }
}

/// Instancia única (la usan las carátulas y el reproductor).
final localMusic = LocalMusic();
