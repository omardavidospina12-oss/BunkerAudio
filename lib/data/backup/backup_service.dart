import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../l10n/l10n.dart';
import '../library/library_repository.dart';
import '../models/track.dart';
import '../radio/radio_repository.dart';

/// Resumen de una copia (para mostrar antes de importar y después de exportar).
class BackupSummary {
  const BackupSummary({
    required this.liked,
    required this.playlists,
    required this.plays,
    required this.stations,
    this.exportedAt,
  });

  final int liked;
  final int playlists;
  final int plays;
  final int stations;
  final DateTime? exportedAt;

  @override
  String toString() => [
        l10n.backupSumLiked(liked),
        l10n.backupSumPlaylists(playlists),
        l10n.backupSumPlays(plays),
        l10n.backupSumStations(stations),
      ].join(' · ');
}

class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Copia de seguridad en un archivo JSON: me gusta, listas, historial, emisoras, letras
/// guardadas (con correcciones y sincronía) y ajustes. No incluye archivos de música.
class BackupService {
  BackupService(this._library, this._radio, this._prefs);

  final LibraryRepository _library;
  final RadioRepository _radio;
  final SharedPreferences _prefs;

  static const format = 'dr-music-free-backup';
  static const version = 1;

  /// En orden: primero lo que otras tablas referencian.
  static const _tables = ['songs', 'genres', 'playlists', 'playlist_items', 'plays', 'radio_stations', 'lyrics', 'lyrics_queries'];

  /// Ajustes que viajan en la copia (no los internos: yt-dlp, actualizaciones, caché de "Para ti").
  static bool _isUserPref(String k) =>
      k.startsWith('settings.') || k == 'search.recent' || k == 'radio.country';

  Database get _db => _library.database;

  Future<String> exportJson() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final t in _tables) {
      tables[t] = await _db.query(t);
    }
    final prefs = <String, Object?>{
      for (final k in _prefs.getKeys().where(_isUserPref)) k: _prefs.get(k),
    };
    return const JsonEncoder.withIndent(' ').convert({
      'format': format,
      'version': version,
      'dbVersion': await _db.getVersion(),
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': tables,
      'settings': prefs,
    });
  }

  /// Lee y comprueba una copia sin aplicarla.
  static Map<String, dynamic> parse(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } catch (_) {
      throw BackupException(l10n.backupNotBackup);
    }
    if (j is! Map<String, dynamic> || j['format'] != format || j['tables'] is! Map) {
      throw BackupException(l10n.backupNotBackup);
    }
    if ((j['version'] as num? ?? 0) > version) {
      throw BackupException(l10n.backupTooNew);
    }
    return j;
  }

  static BackupSummary summary(Map<String, dynamic> j) {
    List<Map> rows(String t) => ((j['tables'] as Map)[t] as List? ?? const []).whereType<Map>().toList();
    return BackupSummary(
      liked: rows('songs').where((r) => r['liked'] == 1).length,
      playlists: rows('playlists').length,
      plays: rows('plays').length,
      stations: rows('radio_stations').where((r) => r['favorite'] == 1).length,
      exportedAt: DateTime.tryParse('${j['exportedAt']}'),
    );
  }

  Future<BackupSummary> currentSummary() async => summary(parse(await exportJson()));

  /// ¿El archivo que anota la copia ([row] de `songs`) es de verdad esa canción en este celular?
  ///
  /// La copia guarda direcciones como content://media/…/123, y ese número solo vale en el celular
  /// donde se hizo: en otro, el 123 puede ser cualquier otra canción (sonaría esa, y "borrar
  /// descarga" la borraría). Solo se acepta si ese archivo existe aquí y dura lo mismo (±3 s),
  /// como al reinstalar la app en el mismo celular.
  static bool sameFileOnPhone(Map<String, Object?> row, Map<String, Duration?> onPhone) {
    final uri = Uri.tryParse(row['file_uri'] as String? ?? '');
    final ms = row['duration_ms'];
    if (uri == null || uri.scheme != 'content' || uri.pathSegments.isEmpty || ms is! int) return false;
    final here = onPhone[uri.pathSegments.last];
    return here != null && (here.inMilliseconds - ms).abs() <= 3000;
  }

  /// Reemplaza la biblioteca por la de la copia. Las canciones descargadas en este
  /// celular se conservan (aunque no estén en la copia) y sus archivos no se tocan.
  Future<void> import(Map<String, dynamic> j) async {
    final data = (j['tables'] as Map).cast<String, dynamic>();
    // Descargas de este celular: se conservan con su archivo.
    final localFiles = {
      for (final r in await _db.query('songs', where: 'file_uri IS NOT NULL')) r['id'] as String: r,
    };
    // Música que Android ve ahora mismo (id de MediaStore → duración), para comprobar los archivos de la copia.
    final onPhone = <String, Duration?>{
      for (final t in _library.localSongs) t.id.substring(Track.localPrefix.length): t.duration,
    };
    await _db.transaction((txn) async {
      for (final t in _tables.reversed) {
        await txn.delete(t);
      }
      for (final t in _tables) {
        final columns = {
          for (final c in await txn.rawQuery('PRAGMA table_info($t)')) c['name'] as String,
        };
        if (columns.isEmpty) continue;
        final imported = <String>{};
        for (final raw in (data[t] as List? ?? const []).whereType<Map>()) {
          final row = {
            for (final e in raw.entries)
              if (columns.contains(e.key)) e.key as String: e.value,
          };
          if (t == 'songs') {
            final id = row['id'] as String?;
            if (id == null) continue;
            imported.add(id);
            final here = localFiles[id];
            if (here != null || !sameFileOnPhone(row, onPhone)) {
              for (final k in ['file_uri', 'file_size', 'file_ext', 'downloaded_at']) {
                row[k] = here?[k];
              }
            }
          }
          await txn.insert(t, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        if (t == 'songs') {
          for (final e in localFiles.entries) {
            if (!imported.contains(e.key)) await txn.insert('songs', e.value);
          }
        }
      }
    });
    final settings = (j['settings'] as Map? ?? const {}).cast<String, dynamic>();
    for (final e in settings.entries) {
      if (!_isUserPref(e.key)) continue;
      final v = e.value;
      if (v is bool) {
        await _prefs.setBool(e.key, v);
      } else if (v is int) {
        await _prefs.setInt(e.key, v);
      } else if (v is double) {
        await _prefs.setDouble(e.key, v);
      } else if (v is String) {
        await _prefs.setString(e.key, v);
      } else if (v is List) {
        await _prefs.setStringList(e.key, v.map((x) => '$x').toList());
      }
    }
    await _prefs.remove('foryou.v1'); // "Para ti" se vuelve a armar con el historial importado
    await _library.reloadAll();
    await _radio.load();
  }
}
