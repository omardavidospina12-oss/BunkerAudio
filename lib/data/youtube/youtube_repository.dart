import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../system/system_channel.dart';
import '../../core/title_parser.dart';
import '../../l10n/l10n.dart';
import '../models/track.dart';
import 'browse_models.dart';
import 'ytdlp.dart';

/// De dónde salió el enlace de audio de una canción.
enum StreamSource {
  memory,
  prefetchDone,
  prefetchWaiting,
  ytdlp,
  local,
  phone,
  radio;

  /// Nombre para mostrar, en el idioma de la app.
  String get label => switch (this) {
        memory => l10n.ytSourceMemory,
        prefetchDone => l10n.ytSourcePrefetched,
        prefetchWaiting => l10n.ytSourcePrefetching,
        ytdlp => 'yt-dlp',
        local => l10n.ytSourceDownloaded,
        phone => l10n.ytSourcePhone,
        radio => l10n.ytSourceRadio,
      };
}

/// Estado de la actualización de yt-dlp.
class YtDlpStatus {
  const YtDlpStatus({this.version, this.updating = false, this.lastCheck, this.lastResult});

  final String? version;
  final bool updating;
  final DateTime? lastCheck;
  /// Último resultado como "estado|versión" (se traduce al mostrarlo con [YoutubeRepository.ytResultText]).
  final String? lastResult;
}

/// Búsqueda y enlaces de audio de YouTube.
///
/// Para que las canciones empiecen rápido:
/// - guarda los enlaces ya resueltos mientras YouTube los mantenga válidos (~6 h),
///   también entre reinicios de la app;
/// - precarga en segundo plano (máximo 2 a la vez) las siguientes de la cola;
/// - si una canción ya se está precargando, espera esa misma tarea en vez de empezar otra.
class YoutubeRepository {
  YoutubeRepository(this._yt, this._prefs);

  final YtDlp _yt;
  final SharedPreferences _prefs;

  final _cache = <String, ResolvedStream>{};
  final _inflight = <String, Future<ResolvedStream>>{};
  final _prefetched = <String>{};
  File? _cacheFile;

  static const _maxBackground = 2;
  int _backgroundRunning = 0;

  /// Estado de yt-dlp para Ajustes.
  final status = ValueNotifier(const YtDlpStatus());
  Future<String>? _updating;

  static const _kLastCheck = 'ytdlp.lastCheck';
  static const _kLastResult = 'ytdlp.lastResult';

  /// Último intento de actualizar (salga bien o no; para el máximo de 1 vez cada 24 h).
  static const _kLastAttempt = 'ytdlp.lastAttempt';

  /// Versión de la app con la que se actualizó yt-dlp por última vez. Al instalar o actualizar
  /// la app vuelve el yt-dlp que trae el APK, que suele estar viejo: se actualiza enseguida.
  static const _kUpdatedForApp = 'ytdlp.updatedForApp';

  /// Fin de la última actualización hecha para reintentar (no se repite enseguida).
  DateTime? _lastRetryUpdate;

  Future<void> init() async {
    final dir = await getApplicationCacheDirectory();
    _cacheFile = File('${dir.path}/streams.json');
    try {
      if (await _cacheFile!.exists()) {
        final j = jsonDecode(await _cacheFile!.readAsString()) as Map<String, dynamic>;
        for (final e in j.entries) {
          final s = ResolvedStream.fromJson(e.value as Map<String, dynamic>);
          if (s.isFresh) _cache[e.key] = s;
        }
      }
    } catch (_) {
      // Caché dañada: se ignora.
    }
    final last = _prefs.getInt(_kLastCheck);
    status.value = YtDlpStatus(
      lastCheck: last == null ? null : DateTime.fromMillisecondsSinceEpoch(last),
      lastResult: _prefs.getString(_kLastResult),
    );
    unawaited(_yt.version().then((v) => _setStatus(version: v)).catchError((_) {}));
  }

  void _setStatus({String? version, bool? updating, DateTime? lastCheck, String? lastResult}) {
    final s = status.value;
    status.value = YtDlpStatus(
      version: version ?? s.version,
      updating: updating ?? s.updating,
      lastCheck: lastCheck ?? s.lastCheck,
      lastResult: lastResult ?? s.lastResult,
    );
  }

  /// Al abrir la app, en segundo plano y sin avisar: actualiza yt-dlp como mucho una vez cada
  /// 24 h, y siempre en el primer arranque después de instalar o actualizar la app.
  /// Nunca lanza errores (sin internet se intenta en el próximo arranque).
  Future<void> autoUpdate() async {
    try {
      final app = await SystemChannel.appVersion();
      final newApp = _prefs.getString(_kUpdatedForApp) != app;
      final last = _prefs.getInt(_kLastAttempt);
      final recent = last != null &&
          DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)) < const Duration(hours: 24);
      if (!newApp && recent) return;
      debugPrint('DRYT actualización automática de yt-dlp (${newApp ? 'app $app nueva' : 'pasaron 24 h'})');
      await updateYtDlp();
      if (_prefs.getString(_kLastResult)?.startsWith('ERROR') ?? false) return;
      await _prefs.setString(_kUpdatedForApp, app);
    } catch (e) {
      debugPrint('DRYT actualización automática falló: $e');
    }
  }

  /// [e] viene del motor de YouTube y suele arreglarse actualizando yt-dlp: error de extracción
  /// o 403 de yt-dlp, o "Source error"/403 del reproductor con un enlace de YouTube.
  static bool isEngineError(Object e) {
    if (e is YtDlpException) return e.isEngine;
    final s = '$e';
    return s.contains('403') || s.contains('Source error') || s.contains('Response code');
  }

  /// Para el reintento automático tras un error del motor: actualiza yt-dlp (o espera la
  /// actualización que ya esté en curso) y olvida los enlaces guardados. Si se acaba de
  /// actualizar por lo mismo (hace menos de 5 min) no se repite. Nunca lanza errores.
  Future<void> updateForRetry() async {
    final last = _lastRetryUpdate;
    if (_updating == null && last != null && DateTime.now().difference(last) < const Duration(minutes: 5)) {
      clearStreams();
      return;
    }
    try {
      debugPrint('DRYT error del motor: se actualiza yt-dlp para reintentar');
      await updateYtDlp();
    } catch (e) {
      debugPrint('DRYT no se pudo actualizar para reintentar: $e');
    }
    _lastRetryUpdate = DateTime.now();
    clearStreams();
  }

  /// Texto del último resultado guardado ("DONE|2026.12.06"). Los guardados como texto por
  /// versiones anteriores no se muestran (estaban en un solo idioma).
  static String? ytResultText(String? raw) {
    final parts = raw?.split('|');
    if (parts == null || parts.length != 2) return null;
    return switch (parts[0]) {
      'DONE' => l10n.ytUpdatedTo(parts[1]),
      'ALREADY_UP_TO_DATE' => l10n.ytAlreadyLatest,
      _ => l10n.ytUpdateFailed,
    };
  }

  /// Botón "Actualizar YouTube (yt-dlp)".
  Future<String> updateYtDlp() {
    // Una sola actualización a la vez: quien llegue mientras corre espera la misma.
    return _updating ??= () async {
      _setStatus(updating: true);
      await _prefs.setInt(_kLastAttempt, DateTime.now().millisecondsSinceEpoch);
      try {
        final r = await _yt.update();
        final now = DateTime.now();
        // Se guarda el estado y la versión (no el texto): así se muestra en el idioma actual.
        final raw = '${r.status}|${r.version}';
        final result = ytResultText(raw)!;
        await _prefs.setInt(_kLastCheck, now.millisecondsSinceEpoch);
        await _prefs.setString(_kLastResult, raw);
        _setStatus(version: r.version, lastCheck: now, lastResult: raw);
        if (r.status == 'DONE') clearStreams(); // otra versión, otros enlaces
        return result;
      } finally {
        _setStatus(updating: false);
        _updating = null;
      }
    }();
  }

  /// yt-dlp (para las descargas).
  YtDlp get ytdlp => _yt;

  /// Se llama cada vez que yt-dlp resuelve un video (la biblioteca guarda los datos
  /// oficiales de YouTube Music: título, artista y álbum).
  void Function(String id, ResolvedStream stream)? onResolved;

  Future<List<Track>> search(String query) async {
    await _updating;
    return _yt.search(query);
  }

  // ---------------------------------------------------------------- explorar

  /// Canciones por páginas: la búsqueda de YouTube (20 por página) desde la página [page]
  /// (0 = la primera). yt-dlp solo pide a YouTube hasta la página necesaria.
  static const pageSize = 20;

  Future<List<Track>> searchPage(String query, int page) async {
    await _updating;
    if (page == 0) return _yt.search(query, limit: pageSize);
    final end = (page + 1) * pageSize;
    final j = await _yt.listing('ytsearch$end:$query', items: '${page * pageSize + 1}:$end');
    return YtDlp.videosOf(j);
  }

  static String _results(String query, String filter) =>
      'https://www.youtube.com/results?search_query=${Uri.encodeQueryComponent(query)}&sp=$filter';

  /// Canales de artistas (filtro "Canales" de YouTube), sin repetir el mismo artista.
  Future<List<YtArtist>> searchArtists(String query) async {
    await _updating;
    final j = await _yt.listing(_results(query, 'EgIQAg%253D%253D'), items: '1:12');
    final out = <YtArtist>[];
    for (final e in YtDlp.entriesOf(j)) {
      if ((e['id'] as String?)?.startsWith('UC') != true) continue;
      final a = YtArtist.fromYtDlp(e);
      final i = out.indexWhere((x) => normalizeName(x.name) == normalizeName(a.name));
      if (i < 0) {
        out.add(a);
      } else if ((a.followers ?? 0) > (out[i].followers ?? 0)) {
        out[i] = a; // el canal con más suscriptores (el oficial, no el automático)
      }
    }
    return out;
  }

  /// Listas de reproducción (filtro "Listas" de YouTube).
  Future<List<YtPlaylist>> searchPlaylists(String query) async {
    await _updating;
    final j = await _yt.listing(_results(query, 'EgIQAw%253D%253D'), items: '1:20');
    return [
      for (final e in YtDlp.entriesOf(j))
        if (e['title'] != null && e['id'] is String && (e['id'] as String).length > 11) YtPlaylist.fromYtDlp(e),
    ];
  }

  /// Álbumes oficiales del canal (pestaña "Lanzamientos"). Vacío si el canal no tiene.
  Future<List<YtPlaylist>> artistAlbums(String channelId) async {
    await _updating;
    try {
      final j = await _yt.listing('https://www.youtube.com/channel/$channelId/releases', items: '1:40');
      return [
        for (final e in YtDlp.entriesOf(j))
          if (e['title'] != null && e['id'] is String) YtPlaylist.fromYtDlp(e, isAlbum: true),
      ];
    } on YtDlpException catch (e) {
      if (e.message.contains('does not have a releases tab')) return const [];
      rethrow;
    }
  }

  /// Canciones de una lista o álbum. En los álbumes, el nombre del álbum va en cada canción.
  Future<List<Track>> playlistTracks(YtPlaylist p) async {
    await _updating;
    final j = await _yt.listing('https://www.youtube.com/playlist?list=${p.id}', items: '1:200');
    final tracks = YtDlp.videosOf(j);
    if (!p.isAlbum) return tracks;
    final album = (j['title'] as String?)?.replaceFirst(RegExp(r'^Album - '), '') ?? p.title;
    return [for (final t in tracks) t.copyWith(album: album)];
  }

  /// Canciones parecidas a [id]: el "Mix" de YouTube de esa canción (~25, la primera es ella).
  Future<List<Track>> related(String id) async {
    await _updating;
    final j = await _yt.listing('https://www.youtube.com/watch?v=$id&list=RDAMVM$id', items: '1:40');
    return YtDlp.videosOf(j).where((t) => t.id != id).toList();
  }

  /// Enlace de audio de [id], indicando de dónde salió.
  Future<(ResolvedStream, StreamSource)> resolve(String id) async {
    final cached = _cache[id];
    if (cached != null && cached.isFresh) {
      return (cached, _prefetched.contains(id) ? StreamSource.prefetchDone : StreamSource.memory);
    }
    // Prioridad para la canción pedida: mientras se prepara se detienen las demás
    // precargas y no arrancan precargas ni descargas nuevas (medido en el Redmi:
    // sola ~19 s; con 2 precargas y 2 descargas en paralelo ~30 s).
    _beginForeground(id);
    try {
      final running = _inflight[id];
      if (running != null) {
        _promote(id);
        try {
          return (await running, StreamSource.prefetchWaiting);
        } catch (_) {
          // La precarga falló o se canceló: se resuelve de nuevo.
        }
      }
      return (await _start(id, background: false), StreamSource.ytdlp);
    } finally {
      _endForeground();
    }
  }

  /// Video de [id], o null si no tiene. Sale de la misma consulta que el audio: si la canción
  /// ya se resolvió no se pide nada más, y si se está resolviendo se espera esa misma tarea.
  Future<VideoStream?> video(String id) async {
    final cached = _cache[id];
    if (cached != null && cached.isFresh && cached.videoChecked) return cached.video;
    final running = _inflight[id];
    if (running != null) {
      _promote(id);
      return (await running).video;
    }
    return (await _start(id, background: false)).video;
  }

  /// Cuántas canciones pedidas por el usuario se están preparando (las descargas esperan).
  final foreground = ValueNotifier<int>(0);

  void _beginForeground(String id) {
    foreground.value++;
    for (final other in _runningBackground.where((x) => x != id && !_promoted.contains(x)).toList()) {
      debugPrint('DRTIME precarga pausada por prioridad $other');
      unawaited(_yt.cancel(other));
    }
  }

  void _endForeground() {
    foreground.value--;
    if (foreground.value > 0) return;
    // Se reanudan las precargas en fila.
    while (_waiting.isNotEmpty && _backgroundRunning < _maxBackground) {
      _backgroundRunning++;
      final id = _waiting.keys.first;
      _waiting.remove(id)!.complete(true);
    }
  }

  /// Precarga [id] en segundo plano (sin errores visibles). El futuro termina cuando acaba
  /// la precarga (o ya estaba lista), salga bien o no.
  Future<void> prefetch(String id) {
    final cached = _cache[id];
    if (cached != null && cached.isFresh) return Future.value();
    final running = _inflight[id];
    if (running != null) return running.then<void>((_) {}, onError: (Object _) {});
    return _start(id, background: true).then<void>(
      (_) => _prefetched.add(id),
      onError: (Object _) {}, // falló o se canceló: no importa, es solo una precarga
    );
  }

  /// El enlace guardado de [id] si todavía sirve (sin pedir nada a yt-dlp).
  ResolvedStream? cachedStream(String id) {
    final s = _cache[id];
    return s != null && s.isFresh ? s : null;
  }

  /// Olvida el enlace de [id] (por ejemplo, si YouTube respondió 403).
  void invalidate(String id) {
    _cache.remove(id);
    _prefetched.remove(id);
    _save();
  }

  void clearStreams() {
    _cache.clear();
    _prefetched.clear();
    _save();
  }

  Future<ResolvedStream> _start(String id, {required bool background}) {
    final f = () async {
      await _updating;
      // Una precarga espera cupo; si el usuario la pide, se adelanta sin cupo.
      final holdsSlot = background ? await _acquireBackgroundSlot(id) : false;
      if (background && holdsSlot) _runningBackground.add(id);
      final sw = Stopwatch()..start();
      try {
        final s = await _yt.resolve(id);
        debugPrint('DRTIME resolver $id: ${sw.elapsedMilliseconds} ms (${background ? 'precarga' : 'al tocar'})');
        _cache[id] = s;
        _save();
        onResolved?.call(id, s);
        return s;
      } finally {
        _runningBackground.remove(id);
        if (holdsSlot) _releaseBackgroundSlot();
      }
    }();
    _inflight[id] = f;
    f.whenComplete(() => _inflight.remove(id)).ignore();
    return f;
  }

  /// Precargas que esperan cupo (id → completer). Completar con `true` = usa cupo.
  final _waiting = <String, Completer<bool>>{};
  final _runningBackground = <String>{};
  final _promoted = <String>{};

  Future<bool> _acquireBackgroundSlot(String id) {
    if (_backgroundRunning < _maxBackground && foreground.value == 0) {
      _backgroundRunning++;
      return Future.value(true);
    }
    final c = Completer<bool>();
    _waiting[id] = c;
    return c.future;
  }

  void _releaseBackgroundSlot() {
    if (_waiting.isNotEmpty && foreground.value == 0) {
      final id = _waiting.keys.first;
      _waiting.remove(id)!.complete(true); // el cupo pasa a la siguiente
    } else {
      _backgroundRunning--;
    }
  }

  /// El usuario pidió [id]: si estaba en la fila de precargas, arranca ya.
  void _promote(String id) {
    _promoted.add(id); // si ya estaba corriendo, que no se cancele
    _waiting.remove(id)?.complete(false);
  }

  /// Nueva cola: cancela las precargas que ya no sirven (en fila o corriendo),
  /// para que no le quiten procesador a la canción pedida.
  void retainPrefetches(Set<String> keep) {
    for (final id in _waiting.keys.where((id) => !keep.contains(id)).toList()) {
      _waiting.remove(id)!.completeError(const _Cancelled());
    }
    for (final id in _runningBackground.where((id) => !keep.contains(id) && !_promoted.contains(id)).toList()) {
      debugPrint('DRTIME precarga cancelada $id');
      unawaited(_yt.cancel(id));
    }
    _promoted.retainAll(keep);
  }

  Timer? _saveTimer;
  void _save() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () async {
      _cache.removeWhere((_, s) => !s.isFresh);
      try {
        await _cacheFile?.writeAsString(jsonEncode({for (final e in _cache.entries) e.key: e.value.toJson()}));
      } catch (_) {}
    });
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}
