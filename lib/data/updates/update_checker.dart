import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_info.dart';
import '../../l10n/l10n.dart';
import '../../system/system_channel.dart';

/// Una versión publicada en GitHub Releases.
class AppRelease {
  const AppRelease({
    required this.version,
    required this.title,
    required this.notes,
    required this.pageUrl,
    this.apkUrl,
    this.apkSize,
    this.publishedAt,
  });

  final String version;
  final String title;

  /// Novedades (texto de la publicación, sin formato Markdown).
  final String notes;
  final String pageUrl;
  final String? apkUrl;
  final int? apkSize;
  final DateTime? publishedAt;
}

/// Resultado de buscar actualizaciones.
sealed class UpdateResult {
  const UpdateResult();
}

class UpdateAvailable extends UpdateResult {
  const UpdateAvailable(this.release, this.current);
  final AppRelease release;
  final String current;
}

class UpToDate extends UpdateResult {
  const UpToDate(this.current);
  final String current;
}

/// Todavía no hay repositorio (llega en la F5).
class NoRepository extends UpdateResult {
  const NoRepository();
}

class UpdateFailed extends UpdateResult {
  const UpdateFailed(this.message);
  final String message;
}

/// Busca la última versión en GitHub Releases (api.github.com, sin cuenta ni datos del usuario).
class UpdateChecker {
  UpdateChecker(this._prefs);

  final SharedPreferences _prefs;
  static const _kLastCheck = 'update.lastCheck';

  /// Al abrir la app: como mucho una vez al día. Null si no toca o no hay nada nuevo.
  Future<UpdateAvailable?> checkDaily() async {
    if (githubRepo == null) return null;
    final last = _prefs.getInt(_kLastCheck);
    if (last != null &&
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)) < const Duration(hours: 24)) {
      return null;
    }
    final r = await check();
    return r is UpdateAvailable ? r : null;
  }

  /// Botón "Buscar actualizaciones".
  Future<UpdateResult> check() async {
    final repo = githubRepo;
    if (repo == null) return const NoRepository();
    final current = await SystemChannel.appVersion();
    final http = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..userAgent = 'BunkerAudio-Android';
    try {
      final req = await http.getUrl(Uri.https('api.github.com', '/repos/$repo/releases/latest'));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 15));
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      if (res.statusCode == 404) return UpdateFailed(l10n.updateNoReleases);
      if (res.statusCode != 200) return UpdateFailed(l10n.updateHttpError(res.statusCode));
      await _prefs.setInt(_kLastCheck, DateTime.now().millisecondsSinceEpoch);
      final release = parseRelease(jsonDecode(body) as Map<String, dynamic>);
      debugPrint('DRUPDATE instalada $current, publicada ${release.version}');
      return isNewer(release.version, current) ? UpdateAvailable(release, current) : UpToDate(current);
    } on SocketException {
      return UpdateFailed(l10n.updateOffline);
    } on TimeoutException {
      return UpdateFailed(l10n.updateTimeout);
    } catch (e) {
      return UpdateFailed(l10n.updateCheckFailed('$e'));
    } finally {
      http.close();
    }
  }

  static AppRelease parseRelease(Map<String, dynamic> j) {
    final tag = (j['tag_name'] as String? ?? '').trim();
    final assets = (j['assets'] as List? ?? const []).whereType<Map>();
    final apk = assets.where((a) => '${a['name']}'.toLowerCase().endsWith('.apk')).firstOrNull;
    return AppRelease(
      version: tag.replaceFirst(RegExp('^[vV]'), ''),
      title: ((j['name'] as String?)?.trim().isNotEmpty ?? false) ? j['name'] as String : tag,
      notes: plainNotes(j['body'] as String? ?? ''),
      pageUrl: j['html_url'] as String? ?? 'https://github.com/$githubRepo/releases',
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: (apk?['size'] as num?)?.toInt(),
      publishedAt: DateTime.tryParse(j['published_at'] as String? ?? ''),
    );
  }

  /// Markdown de GitHub → texto: sin #, **, enlaces [texto](url) ni comentarios.
  static String plainNotes(String md) => md
      .replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '')
      .replaceAll(RegExp(r'\r'), '')
      .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m.group(1)!)
      .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .replaceAll(RegExp(r'\*\*|__|`'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();

  /// "1.2.0" > "1.1.9"; también "v1.2" y sufijos ("1.2.0-beta" cuenta como 1.2.0).
  static bool isNewer(String latest, String current) {
    List<int> parts(String v) => RegExp(r'\d+').allMatches(v.split(RegExp('[-+ ]')).first).map((m) => int.parse(m.group(0)!)).toList();
    final a = parts(latest), b = parts(current);
    for (var i = 0; i < 4; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }
}
