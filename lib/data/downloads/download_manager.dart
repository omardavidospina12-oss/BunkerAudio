import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n.dart';
import '../library/library_repository.dart';
import '../models/track.dart';
import '../youtube/ytdlp.dart';

/// [updatingEngine]: yt-dlp falló y se está actualizando para reintentar la descarga una vez.
enum DownloadStatus { queued, downloading, processing, updatingEngine, failed }

class DownloadTask {
  DownloadTask(this.track);
  final Track track;
  DownloadStatus status = DownloadStatus.queued;
  double progress = 0; // 0–100
  String? error;
}

/// Cola de descargas: 2 a la vez, con progreso, reintento y cancelación.
///
/// La cola se guarda: si Android cierra la app, al abrirla sigue donde iba.
/// Mientras hay descargas se muestra una notificación (servicio en primer plano)
/// para que HyperOS no corte la descarga con la app en segundo plano.
class DownloadManager extends ChangeNotifier {
  /// [updateEngine]: actualiza yt-dlp tras un error del motor (YoutubeRepository.updateForRetry).
  DownloadManager(this._yt, this._library, this._prefs, [this._priority, this._updateEngine]) {
    _sub = _yt.downloadProgress.listen(_onProgress);
    // Mientras se prepara una canción pedida, no arrancan descargas nuevas.
    _priority?.addListener(() {
      if (_priority.value == 0) {
        _pump();
      } else {
        _yieldToPlayback();
      }
    });
    _restore();
  }

  static const _maxParallel = 2;
  static const _prefsKey = 'downloads.queue';

  final YtDlp _yt;
  final ValueListenable<int>? _priority;
  final Future<void> Function()? _updateEngine;
  final LibraryRepository _library;
  final SharedPreferences _prefs;
  late final StreamSubscription<DownloadProgress> _sub;

  final _tasks = <String, DownloadTask>{};
  final _cancelled = <String>{};

  /// Descargas detenidas para dar prioridad a una canción pedida: vuelven a la cola.
  final _requeued = <String>{};

  /// Descargas cuyo proceso sigue vivo (también las recién canceladas, hasta que terminan de cerrarse).
  final _active = <String>{};
  int _running = 0;
  int _doneInSession = 0;
  Timer? _notifyTimer;

  /// Mensajes para la interfaz ("Descargada: …", errores).
  final messages = StreamController<String>.broadcast();

  List<DownloadTask> get tasks => _tasks.values.toList();
  DownloadTask? task(String id) => _tasks[id];
  int get pending => _tasks.values.where((t) => t.status != DownloadStatus.failed).length;

  bool isDownloaded(String id) => _library.localUri(id) != null;

  /// Añade canciones a la cola (ignora las ya descargadas o en cola). Devuelve cuántas entraron.
  int enqueue(Iterable<Track> tracks) {
    var added = 0;
    for (final t in tracks) {
      if (isDownloaded(t.id)) continue;
      final existing = _tasks[t.id];
      if (existing != null) {
        if (existing.status == DownloadStatus.failed) retry(t.id);
        continue;
      }
      _tasks[t.id] = DownloadTask(t);
      added++;
    }
    if (added > 0) {
      _persist();
      notifyListeners();
      _pump();
    }
    return added;
  }

  void retry(String id) {
    final t = _tasks[id];
    if (t == null) return;
    t
      ..status = DownloadStatus.queued
      ..progress = 0
      ..error = null;
    notifyListeners();
    _pump();
  }

  Future<void> cancel(String id) async {
    final t = _tasks.remove(id);
    if (t == null) return;
    if (t.status == DownloadStatus.downloading ||
        t.status == DownloadStatus.processing ||
        t.status == DownloadStatus.updatingEngine) {
      _cancelled.add(id);
      await _yt.cancelDownload(id);
    }
    _persist();
    _refreshNotification();
    notifyListeners();
  }

  Future<void> cancelAll() async {
    for (final id in _tasks.keys.toList()) {
      await cancel(id);
    }
  }

  void clearFailed() {
    _tasks.removeWhere((_, t) => t.status == DownloadStatus.failed);
    _persist();
    notifyListeners();
  }

  /// Borra el archivo descargado (la canción sigue en favoritas/listas y suena por internet).
  Future<void> deleteDownload(Track t) async {
    final uri = _library.localUri(t.id);
    if (uri == null) return;
    await _yt.deleteFile(uri);
    await _library.clearDownload(t.id);
  }

  /// Revisa que los archivos descargados sigan existiendo (pudieron borrarse desde otra app).
  Future<int> verifyFiles() async {
    var missing = 0;
    for (final t in _library.downloadedSongs) {
      if (!await _yt.fileExists(t.localUri!)) {
        await _library.clearDownload(t.id);
        missing++;
      }
    }
    return missing;
  }

  // ------------------------------------------------------------------ cola

  /// Una canción pedida se está preparando: las descargas que aún están resolviendo el
  /// video con yt-dlp (0 %) se detienen y vuelven a la cola; las que ya bajan el audio siguen.
  void _yieldToPlayback() {
    for (final t in _tasks.values) {
      if (t.status == DownloadStatus.downloading && t.progress == 0) {
        debugPrint('DRDL en pausa por prioridad ${t.track.id}');
        _requeued.add(t.track.id);
        unawaited(_yt.cancelDownload(t.track.id));
      }
    }
  }

  void _pump() {
    while (_running < _maxParallel && (_priority?.value ?? 0) == 0) {
      // Si se canceló y se volvió a pedir, espera a que se cierre la anterior: comparten carpeta y proceso.
      final next = _tasks.values
          .where((t) => t.status == DownloadStatus.queued && !_active.contains(t.track.id))
          .firstOrNull;
      if (next == null) break;
      _running++;
      _active.add(next.track.id);
      unawaited(_run(next));
    }
    _refreshNotification();
  }

  Future<void> _run(DownloadTask task) async {
    final t = task.track;
    task.status = DownloadStatus.downloading;
    notifyListeners();
    final sw = Stopwatch()..start();
    try {
      DownloadResult r;
      try {
        r = await _yt.download(t.id, title: t.title, artist: t.artist);
      } on YtDlpException catch (e) {
        // "YouTube rechazó la solicitud" y otros errores del motor: se actualiza yt-dlp y se
        // reintenta una vez. Si vuelve a fallar se muestra el error de siempre.
        final update = _updateEngine;
        if (update == null || !e.isEngine || _cancelled.contains(t.id) || _requeued.contains(t.id)) rethrow;
        debugPrint('DRDL error del motor ${t.id}: ${e.message}; se actualiza yt-dlp y se reintenta');
        task
          ..status = DownloadStatus.updatingEngine
          ..progress = 0;
        notifyListeners();
        await update();
        if (_cancelled.contains(t.id)) rethrow;
        task.status = DownloadStatus.downloading;
        notifyListeners();
        r = await _yt.download(t.id, title: t.title, artist: t.artist);
      }
      if (_cancelled.remove(t.id)) {
        await _yt.deleteFile(r.uri);
        return;
      }
      await _library.setDownloaded(
        t,
        uri: r.uri,
        size: r.size,
        ext: r.ext,
        title: r.track,
        artist: r.artist,
        album: r.album,
      );
      if (_cancelled.contains(t.id)) {
        // Se canceló justo mientras se guardaba en la biblioteca.
        await _yt.deleteFile(r.uri);
        await _library.clearDownload(t.id);
        return;
      }
      _tasks.remove(t.id);
      _doneInSession++;
      debugPrint('DRDL listo ${t.id} en ${sw.elapsedMilliseconds} ms: ${r.ext} ${r.size} bytes ${r.uri}');
      messages.add(l10n.dlDoneMessage(r.track ?? t.title));
    } catch (e) {
      if (_cancelled.remove(t.id)) return;
      if (_requeued.remove(t.id)) {
        task
          ..status = DownloadStatus.queued
          ..progress = 0;
        return;
      }
      debugPrint('DRDL error ${t.id}: $e');
      task
        ..status = DownloadStatus.failed
        ..error = '$e';
      messages.add(l10n.dlFailedMessage(t.title, '$e'));
    } finally {
      _running--;
      // Las marcas son de esta descarga: si quedaran, la próxima de la misma canción se borraría al terminar.
      _active.remove(t.id);
      _cancelled.remove(t.id);
      _requeued.remove(t.id);
      _persist();
      notifyListeners();
      _pump();
    }
  }

  void _onProgress(DownloadProgress p) {
    final t = _tasks[p.id];
    // En cola: el aviso es de la descarga anterior de la misma canción, que se está cerrando.
    if (t == null || t.status == DownloadStatus.queued) return;
    t.progress = p.progress.clamp(0, 100);
    t.status = p.stage == 'processing' ? DownloadStatus.processing : DownloadStatus.downloading;
    notifyListeners();
    // La notificación se actualiza como mucho 1 vez por segundo.
    _notifyTimer ??= Timer(const Duration(seconds: 1), () {
      _notifyTimer = null;
      _refreshNotification();
    });
  }

  void _refreshNotification() {
    final active = _tasks.values.where((t) => t.status != DownloadStatus.failed).toList();
    if (active.isEmpty) {
      _doneInSession = 0;
      unawaited(_yt.stopDownloadsNotification().catchError((_) {}));
      return;
    }
    final current = active.where((t) => t.status != DownloadStatus.queued).firstOrNull ?? active.first;
    final total = active.length + _doneInSession;
    final text = l10n.dlNotification(_doneInSession + 1, total, current.track.title);
    final progress = current.status == DownloadStatus.downloading ? current.progress.round() : -1;
    unawaited(_yt.notifyDownloads(text, progress).catchError((_) {}));
  }

  // ------------------------------------------------------------------ guardar

  void _persist() {
    final list = [
      for (final t in _tasks.values)
        {
          'id': t.track.id,
          'title': t.track.title,
          'artist': t.track.artist,
          'duration': t.track.duration?.inSeconds,
          'label': t.track.label,
        },
    ];
    unawaited(_prefs.setString(_prefsKey, jsonEncode(list)));
  }

  void _restore() {
    final raw = _prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      enqueue([
        for (final j in list)
          Track(
            id: j['id'] as String,
            title: j['title'] as String,
            artist: j['artist'] as String,
            duration: j['duration'] == null ? null : Duration(seconds: j['duration'] as int),
            label: j['label'] as String?,
          ),
      ]);
    } catch (_) {}
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
