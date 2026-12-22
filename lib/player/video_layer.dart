import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:video_player/video_player.dart';

import '../data/models/track.dart';
import '../data/youtube/youtube_repository.dart';
import '../system/system_channel.dart';
import 'dr_audio_handler.dart';
import 'player_providers.dart';
import 'video_sync.dart';

/// "Canción | Video" en Reproduciendo. Se conserva de una canción a otra hasta cerrar la app.
final videoModeProvider = StateProvider<bool>((ref) => false);

/// Existe solo mientras se ve el video: al volver a la carátula o salir de la pantalla se
/// libera, y deja de gastar datos.
final videoLayerProvider = ChangeNotifierProvider.autoDispose<VideoLayer>(
    (ref) => VideoLayer(ref.watch(audioHandlerProvider), ref.watch(youtubeRepositoryProvider)));

enum VideoStatus { loading, ready, none, failed }

/// El video de la canción que suena, sin sonido y al compás del audio.
///
/// El audio lo sigue poniendo [DrAudioHandler]: cambiar entre carátula y video no corta la
/// música, y la notificación, la cola y la pantalla apagada funcionan igual que siempre.
class VideoLayer extends ChangeNotifier {
  VideoLayer(this._handler, this._repo) {
    _sub = _handler.mediaItem.map((m) => m?.id).distinct().listen((id) => unawaited(_open(id)));
    _tick = Timer.periodic(const Duration(milliseconds: 400), (_) => unawaited(_sync()));
  }

  final DrAudioHandler _handler;
  final YoutubeRepository _repo;
  late final StreamSubscription<String?> _sub;
  late final Timer _tick;

  VideoStatus _status = VideoStatus.loading;
  VideoStatus get status => _status;

  VideoPlayerController? _controller;

  /// Listo para mostrar (null si no hay).
  VideoPlayerController? get controller => _controller;

  String? _id;
  int _token = 0;
  bool _autoRetried = false;
  bool _syncing = false;
  bool _screenOn = false;
  bool _closed = false;
  DateTime? _lastSeek;

  /// Botón "reintentar": pide un enlace nuevo.
  void retry() {
    final id = _id;
    if (id == null || _status != VideoStatus.failed) return;
    _repo.invalidate(id);
    unawaited(_open(id));
  }

  Future<void> _open(String? id, {bool autoRetry = false}) async {
    final token = ++_token;
    _id = id;
    _autoRetried = autoRetry;
    _lastSeek = null;
    _drop();
    if (id == null || id.startsWith(Track.localPrefix) || id.startsWith(Track.radioPrefix)) {
      _set(VideoStatus.none);
      return;
    }
    _set(VideoStatus.loading);
    VideoPlayerController? c;
    try {
      final v = await _repo.video(id);
      if (token != _token) return;
      if (v == null) {
        _set(VideoStatus.none);
        return;
      }
      c = VideoPlayerController.networkUrl(
        Uri.parse(v.url),
        httpHeaders: v.headers,
        formatHint: v.hls ? VideoFormat.hls : null,
        // Sin esto el video le quitaría el sonido a la canción.
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await c.initialize().timeout(const Duration(seconds: 25));
      await c.setVolume(0);
      if (token != _token) {
        unawaited(c.dispose());
        return;
      }
      _controller = c;
      debugPrint('DRVIDEO $id listo (${v.height}p)');
      _set(VideoStatus.ready);
      unawaited(_sync());
    } catch (e) {
      if (!identical(c, _controller)) unawaited(c?.dispose());
      if (token != _token) return;
      debugPrint('DRVIDEO $id falló: $e');
      _set(VideoStatus.failed);
    }
  }

  /// Pone el video donde va el audio: pausa, salta o corrige la velocidad.
  Future<void> _sync() async {
    if (_syncing || _closed) return;
    _syncing = true;
    try {
      final c = _controller;
      if (c == null) {
        _keepScreenOn(false);
        // Falló junto con el audio (enlace rechazado) y el audio ya se recuperó: se prueba una vez más.
        final id = _id;
        if (_status == VideoStatus.failed && !_autoRetried && id != null && _repo.cachedStream(id)?.video != null) {
          unawaited(_open(id, autoRetry: true));
        }
        return;
      }
      if (c.value.hasError) {
        debugPrint('DRVIDEO se cortó: ${c.value.errorDescription}');
        _drop();
        _set(VideoStatus.failed);
        return;
      }
      final audio = _handler.position;
      final s = _handler.playbackState.value;
      final life = WidgetsBinding.instance.lifecycleState;
      final visible = life == null || life == AppLifecycleState.resumed || life == AppLifecycleState.inactive;
      // El video suele durar un poco menos que la canción: al llegar al final se queda quieto
      // (play() ahí lo devolvería al principio).
      final over = audio >= c.value.duration - const Duration(milliseconds: 600);
      final playing = visible &&
          !over &&
          s.playing &&
          s.processingState == AudioProcessingState.ready &&
          _handler.preparing.value == null;
      _keepScreenOn(playing);
      if (!playing && c.value.isPlaying) await c.pause();
      if (!visible || over) return;

      final at = await c.position;
      if (at == null || !identical(c, _controller)) return;
      final fix = correctVideo(video: at, audio: _handler.position, playing: playing);
      final last = _lastSeek;
      final canSeek = last == null || DateTime.now().difference(last) > const Duration(seconds: 3);
      if (fix.seekTo != null && canSeek) {
        _lastSeek = DateTime.now();
        await c.seekTo(fix.seekTo!);
      }
      if ((c.value.playbackSpeed - fix.speed).abs() > .02 || (fix.speed == 1 && c.value.playbackSpeed != 1)) {
        await c.setPlaybackSpeed(fix.speed);
      }
      if (playing && !c.value.isPlaying && identical(c, _controller)) await c.play();
    } catch (e) {
      debugPrint('DRVIDEO sincronía: $e');
    } finally {
      _syncing = false;
    }
  }

  void _keepScreenOn(bool on) {
    if (on == _screenOn) return;
    _screenOn = on;
    unawaited(SystemChannel.keepScreenOn(on).catchError((_) {}));
  }

  /// Suelta el video actual. Se libera un momento después: la pantalla aún puede estar mostrándolo.
  void _drop() {
    final old = _controller;
    _controller = null;
    if (old == null) return;
    unawaited(old.pause().catchError((_) {}));
    Timer(const Duration(milliseconds: 500), () => unawaited(old.dispose()));
  }

  void _set(VideoStatus s) {
    _status = s;
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _token++;
    _tick.cancel();
    unawaited(_sub.cancel());
    _drop();
    _keepScreenOn(false);
    super.dispose();
  }
}
