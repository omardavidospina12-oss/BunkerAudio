import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';

import '../data/library/library_repository.dart';
import '../data/covers/cover_finder.dart';
import '../data/models/track.dart';
import '../data/radio/radio_browser.dart';
import '../data/radio/radio_repository.dart';
import '../data/radio/radio_station.dart';
import '../data/recommendations/recommender.dart';
import '../data/youtube/youtube_repository.dart';
import '../l10n/l10n.dart';
import 'queue_utils.dart';

/// Solo en las pruebas de diagnóstico (--dart-define=DIAG=…): activa los registros de rendimiento.
const _diag = String.fromEnvironment('DIAG') != '';

/// Canción que se está preparando (resolviendo su enlace con yt-dlp).
class Preparing {
  Preparing(this.track, this.since, {this.updatingEngine = false});
  final Track track;
  final DateTime since;

  /// Falló el motor de YouTube y se está actualizando yt-dlp para reintentar.
  final bool updatingEngine;
}

/// Temporizador para dormir: a una hora o al terminar la canción.
class SleepTimer {
  const SleepTimer({this.endsAt, this.endOfTrack = false});
  final DateTime? endsAt;
  final bool endOfTrack;
}

/// Tiempo desde que se pidió una canción hasta que sonó.
class StartTiming {
  StartTiming(this.track, this.elapsed, this.source, this.at);
  final Track track;
  final Duration elapsed;
  final StreamSource source;
  final DateTime at;
}

/// Reproductor de BunkerAudio.
///
/// Corre dentro de audio_service: la música sigue con la pantalla apagada y se
/// controla desde la notificación, la pantalla de bloqueo y los audífonos.
/// La cola funciona como en el escritorio: lista de origen, aleatorio con la
/// canción actual primero y repetir (no / todas / una).
class DrAudioHandler extends BaseAudioHandler with SeekHandler {
  DrAudioHandler(this._repo, this._library, this._radio, this._radioApi) {
    _init();
  }

  final YoutubeRepository _repo;
  final LibraryRepository _library;
  final RadioRepository _radio;
  final RadioBrowser _radioApi;

  // Radio: lista de emisoras de donde se eligió y la que suena.
  List<RadioStation> _stations = [];
  int _stationIndex = -1;
  DateTime? _radioPausedAt;

  /// Última reconexión automática de la emisora actual (null: ninguna).
  DateTime? _radioReconnectedAt;
  // "Sorpréndeme": si una emisora no suena se pasa sola a la siguiente.
  bool _skipBroken = false;
  int _skips = 0;
  int _skipDir = 1;
  bool _stationSounded = false;

  /// Emisora que suena (null si suenan canciones).
  RadioStation? get currentStation =>
      _stationIndex >= 0 && _stationIndex < _stations.length ? _stations[_stationIndex] : null;
  bool get isRadio => currentStation != null;

  // Historial: canción en curso y cuándo empezó.
  Track? _sessionTrack;
  DateTime? _sessionStart;
  Duration _sessionMax = Duration.zero;
  bool _sessionOffline = false;

  /// Solo para las pruebas automáticas (capturas): lo que suene no entra al historial.
  bool recordHistory = true;
  // Las peticiones de audio pasan por el proxy local de just_audio (cliente HTTP
  // de Dart). Medido en el Redmi: sin proxy, ~1 de cada 4 arranques se quedaba
  // ~8 s esperando una conexión reutilizada ya cerrada; con proxy, 10 de 10 en < 2,1 s.
  final _player = AudioPlayer(useProxyForRequestHeaders: true);

  // Reproducción automática y radio de canciones: al acercarse el final de la cola
  // se añaden canciones parecidas (Mix de YouTube) sin repetir lo escuchado hace poco.
  Recommender? recommender;

  /// Interruptor de Ajustes (encendido por defecto).
  bool Function() autoplayEnabled = () => true;

  /// "Iniciar radio": la cola se sigue llenando sola, aunque la reproducción automática esté apagada.
  bool _songRadio = false;

  /// Nombre de la radio en curso ("Radio de Pink Floyd"), para la pantalla Reproduciendo.
  String? radioName;
  Future<void>? _extending;
  int _extendFails = 0;

  /// Desde qué posición de la cola las canciones las puso la reproducción automática (-1: ninguna).
  int _autoFrom = -1;
  int _queueToken = 0;

  /// Índice de la primera canción añadida sola (para mostrar "Reproducción automática" en la cola).
  int get autoFrom => _autoFrom;

  List<Track> _tracks = []; // orden de reproducción actual
  List<Track> _original = []; // orden antes de mezclar
  int _index = -1;
  int _loadToken = 0;

  /// Carga (_loadToken) cuya fuente de audio ya empezó a sonar. Los errores de una carga que
  /// aún no empezó los resuelve _loadAndPlay o _playStation: aquí se ignoran para no atenderlos dos veces.
  int _startedToken = -1;

  /// Canción ya añadida al reproductor como "siguiente" (posición 1 de su lista): al terminar la
  /// actual, ExoPlayer pasa a ella sin volver a abrir la fuente (sin hueco entre canciones).
  Track? _prepared;
  bool _syncingPrepared = false;
  bool _syncAgain = false;

  /// El usuario pidió "siguiente" y se resolverá con la ya preparada.
  bool _userSkip = false;

  /// Código con el que just_audio avisa "Connection aborted" al reemplazar una fuente.
  static const _abortCode = 10000000;
  bool _wantPlay = false;
  bool _retried = false;

  /// Ya se actualizó yt-dlp y se reintentó esta canción (una sola vez por canción).
  bool _engineRetried = false;
  final _rng = Random();

  // ---------------------------------------------------------------- temporizador para dormir

  /// Temporizador activo (null si no hay).
  final sleepTimer = BehaviorSubject<SleepTimer?>.seeded(null);
  Timer? _sleepTick;
  double _volume = 1;

  /// El volumen baja poco a poco durante este tiempo antes de pausar.
  static const sleepFade = Duration(seconds: 30);

  /// Pone el temporizador: [after] minutos, o [endOfTrack] (al terminar la canción). Sin nada, lo apaga.
  void setSleepTimer({Duration? after, bool endOfTrack = false}) {
    _sleepTick?.cancel();
    _setVolume(1);
    if (after == null && !endOfTrack) {
      sleepTimer.add(null);
      unawaited(_syncPrepared());
      return;
    }
    sleepTimer.add(SleepTimer(endsAt: after == null ? null : DateTime.now().add(after), endOfTrack: endOfTrack));
    _sleepTick = Timer.periodic(const Duration(milliseconds: 400), (_) => _sleepStep());
    // "Al terminar la canción": no debe pasar sola a la siguiente.
    unawaited(_syncPrepared());
  }

  /// Cuánto falta para que se pause (null si aún no se sabe, p. ej. preparando la canción).
  Duration? sleepRemaining() {
    final s = sleepTimer.value;
    if (s == null) return null;
    if (s.endsAt != null) return s.endsAt!.difference(DateTime.now());
    if (isRadio || preparing.value != null) return null;
    final d = _player.duration ?? mediaItem.value?.duration;
    return d == null ? null : d - _player.position;
  }

  /// Volumen actual del temporizador (1 = normal).
  double get sleepVolume => _volume;

  void _setVolume(double v) {
    if ((v - _volume).abs() < .01) return;
    _volume = v;
    unawaited(_player.setVolume(v));
  }

  void _sleepStep() {
    final left = sleepRemaining();
    if (left == null) return;
    if (left <= Duration.zero) {
      // "Al terminar la canción" lo resuelve _onCompleted (si no, pasaría a la siguiente).
      if (sleepTimer.value?.endsAt != null) unawaited(_sleepNow());
    } else if (left < sleepFade && _player.playing) {
      // Baja de 100 % a 0 % en los últimos 30 s.
      _setVolume((left.inMilliseconds / sleepFade.inMilliseconds).clamp(0.0, 1.0));
    } else {
      _setVolume(1);
    }
  }

  /// Se acabó el tiempo: pausa y deja el volumen como estaba para la próxima vez.
  Future<void> _sleepNow() async {
    _sleepTick?.cancel();
    sleepTimer.add(null);
    debugPrint('DRSLEEP pausa por el temporizador');
    await pause();
    _volume = 1;
    await _player.setVolume(1);
  }

  /// Canción en preparación (null si no hay ninguna).
  final preparing = BehaviorSubject<Preparing?>.seeded(null);

  /// Mensajes de error para mostrar en la app.
  final errors = PublishSubject<String>();

  /// Últimos tiempos de inicio (para Ajustes > Diagnóstico).
  final startTimings = BehaviorSubject<List<StartTiming>>.seeded(const []);

  Stream<Duration> get positionStream => _player.positionStream;
  Duration get position => _player.position;
  List<Track> get tracks => List.unmodifiable(_tracks);
  int get index => _index;
  Track? get current => _index >= 0 && _index < _tracks.length ? _tracks[_index] : null;

  void _init() {
    // just_audio no pasa los errores por este flujo (los traga el canal nativo): los avisa
    // dentro del evento y salen por errorStream.
    _player.playbackEventStream.listen((_) => _broadcast(), onError: (Object e, StackTrace st) {});
    _player.errorStream.listen(_onPlaybackError);
    // La siguiente ya estaba en la lista del reproductor y la actual terminó (o se pidió "siguiente").
    _player.currentIndexStream.listen((i) {
      if (i == 1) _onAdvanced();
    });
    _player.playingStream.listen((_) => _broadcast());
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) _onCompleted();
    });
    _player.durationStream.listen((d) {
      final m = mediaItem.value;
      if (d != null && m != null && m.duration != d) mediaItem.add(m.copyWith(duration: d));
    });
    _player.positionStream.listen((p) {
      if (_sessionTrack != null && p > _sessionMax) _sessionMax = p;
    });
    // Corazón y descargas cambian desde cualquier pantalla: se refleja en la cola y la notificación.
    _library.changes.listen((_) => _refreshFromLibrary());
    _radio.changes.listen((_) {
      if (isRadio) _broadcast();
    });
    // Lo que está sonando en la emisora (si la emisora lo envía): "Artista - Canción".
    _player.icyMetadataStream.listen((m) {
      final s = currentStation;
      final title = m?.info?.title?.trim();
      final item = mediaItem.value;
      if (s == null || item == null || item.id != '${Track.radioPrefix}${s.uuid}') return;
      // Solo se muestra si parece "Artista - Canción": muchas emisoras envían códigos internos
      // ("ET TOPEX 3") o publicidad que no le dicen nada a quien escucha.
      final playing = title != null && RegExp(r'\S.*\s[-–]\s.*\S').hasMatch(title) ? title : null;
      mediaItem.add(item.copyWith(
        title: playing ?? s.shortName,
        artist: playing == null ? s.toTrack().artist : s.shortName,
      ));
    });
    playbackState.add(PlaybackState(
      repeatMode: AudioServiceRepeatMode.none,
      shuffleMode: AudioServiceShuffleMode.none,
    ));
  }

  // ---------------------------------------------------------------- estado

  void _broadcast() {
    final isPreparing = preparing.value != null;
    final playing = isPreparing ? _wantPlay : _player.playing;
    final station = currentStation;
    final fav = station != null && _radio.isFavorite(station.uuid);
    playbackState.add(playbackState.value.copyWith(
      controls: station != null
          ? [
              MediaControl.skipToPrevious,
              if (playing) MediaControl.pause else MediaControl.play,
              MediaControl.skipToNext,
              MediaControl.custom(
                androidIcon: fav ? 'drawable/ic_heart_filled' : 'drawable/ic_heart',
                label: fav ? l10n.playerUnfavoriteStation : l10n.playerFavoriteStation,
                name: 'like',
              ),
            ]
          : [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        if (current != null)
          MediaControl.custom(
            androidIcon: current!.liked ? 'drawable/ic_heart_filled' : 'drawable/ic_heart',
            label: current!.liked ? l10n.playerUnlike : l10n.playerLike,
            name: 'like',
          ),
      ],
      // La radio es en vivo: no se puede adelantar ni retroceder.
      systemActions: station != null
          ? const {}
          : const {
              MediaAction.seek,
              MediaAction.seekForward,
              MediaAction.seekBackward,
              MediaAction.skipToQueueItem,
            },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: isPreparing
          ? AudioProcessingState.loading
          : const {
              ProcessingState.idle: AudioProcessingState.idle,
              ProcessingState.loading: AudioProcessingState.loading,
              ProcessingState.buffering: AudioProcessingState.buffering,
              ProcessingState.ready: AudioProcessingState.ready,
              ProcessingState.completed: AudioProcessingState.completed,
            }[_player.processingState]!,
      // Mientras se prepara una canción se informa "sonando" para que Android
      // mantenga vivo el servicio (si no, HyperOS puede cerrarlo con la pantalla apagada).
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: station == null && _index >= 0 ? _index : null,
    ));
  }

  /// Canción para la notificación: "Artista desconocido" sale en el idioma de la app.
  MediaItem _mediaItemOf(Track t) {
    final item = t.toMediaItem();
    return item.artist == null ? item : item.copyWith(artist: artistLabel(item.artist!));
  }

  void _publishQueue() => queue.add([for (final t in _tracks) t.toMediaItem()]);

  // ---------------------------------------------------------------- cola

  /// Reproduce [list] empezando en [start] (la lista pasa a ser la cola).
  Future<void> playTracks(List<Track> list, int start, {String? radio}) async {
    if (list.isEmpty) return;
    _queueToken++;
    _songRadio = radio != null;
    radioName = radio;
    _autoFrom = -1;
    _extending = null;
    _extendFails = 0;
    list = _library.enrichAll(list);
    _original = List.of(list);
    final first = list[start];
    if (playbackState.value.shuffleMode == AudioServiceShuffleMode.all) {
      _tracks = [first, ...(List.of(list)..removeAt(start))..shuffle(_rng)];
      _index = 0;
    } else {
      _tracks = List.of(list);
      _index = start;
    }
    _publishQueue();
    // Las precargas de la lista anterior ya no sirven.
    _repo.retainPrefetches({for (var k = 0; k <= 2 && _index + k < _tracks.length; k++) _tracks[_index + k].id});
    // La radio empieza a buscar parecidas mientras se prepara la primera.
    if (_songRadio) _maybeExtend();
    await _playIndex(_index);
  }

  /// "Iniciar radio": suena [seed] y la cola se llena con canciones parecidas.
  Future<void> startRadio(Track seed, {required String name}) => playTracks([seed], 0, radio: name);

  /// Añade canciones parecidas cuando quedan pocas en la cola. Con la reproducción
  /// automática, al llegar a la última; en una radio, cuando quedan menos de 5.
  void _maybeExtend() {
    final rec = recommender;
    if (_extending != null || rec == null || isRadio || _index < 0 || _tracks.isEmpty) return;
    if (playbackState.value.repeatMode != AudioServiceRepeatMode.none) return;
    if (!_songRadio && !autoplayEnabled()) return;
    if (_extendFails >= 3) return; // sin internet o sin resultados: no insistir
    final remaining = _tracks.length - 1 - _index;
    if (remaining >= (_songRadio ? 5 : 1)) return;
    final token = _queueToken;
    // En la radio se sigue desde la última de la cola: así va variando, como en YouTube.
    final seed = _songRadio ? _tracks.last : _tracks[_index];
    final f = () async {
      try {
        final more = await rec.similarTo(seed, exclude: _tracks, max: _songRadio ? 20 : 15);
        if (token != _queueToken) return;
        if (more.isEmpty) {
          _extendFails++;
          return;
        }
        _extendFails = 0;
        if (_autoFrom < 0 && !_songRadio) _autoFrom = _tracks.length;
        final enriched = _library.enrichAll(more);
        _tracks.addAll(enriched);
        _original.addAll(enriched);
        _publishQueue();
        _broadcast();
        _prefetchUpcoming();
      } catch (e) {
        _extendFails++;
        debugPrint('DRRECO no se pudieron añadir parecidas: $e');
      }
    }();
    _extending = f;
    unawaited(f.whenComplete(() {
      if (identical(_extending, f)) _extending = null;
    }));
  }

  /// "Reproducir después": justo después de la actual.
  void playNext(Track t) {
    t = _library.enrich(t);
    if (_index < 0) {
      unawaited(playTracks([t], 0));
      return;
    }
    _tracks.insert(_index + 1, t);
    if (_autoFrom > _index) _autoFrom++;
    _original.add(t);
    _publishQueue();
    _prefetchUpcoming();
  }

  /// "Añadir a la cola": al final.
  void addToQueue(Track t) {
    t = _library.enrich(t);
    if (_index < 0) {
      unawaited(playTracks([t], 0));
      return;
    }
    // Lo que pide el usuario va antes de lo que añadió la reproducción automática.
    if (_autoFrom > _index && _autoFrom < _tracks.length) {
      _tracks.insert(_autoFrom++, t);
    } else {
      _tracks.add(t);
    }
    _original.add(t);
    _publishQueue();
    _prefetchUpcoming();
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    if (index == _index || index < 0 || index >= _tracks.length) return;
    final t = _tracks.removeAt(index);
    removeTrack(_original, t);
    if (index < _index) _index--;
    if (index < _autoFrom) _autoFrom--;
    _publishQueue();
    _broadcast();
    _prefetchUpcoming();
  }

  @override
  Future<void> skipToQueueItem(int index) => _playIndex(index);

  int? _nextIndex({bool userSkip = false}) {
    if (_tracks.isEmpty) return null;
    if (_index + 1 < _tracks.length) return _index + 1;
    final repeat = playbackState.value.repeatMode;
    if (repeat == AudioServiceRepeatMode.all || (userSkip && repeat == AudioServiceRepeatMode.one)) return 0;
    return null;
  }

  @override
  Future<void> skipToNext() async {
    if (isRadio) {
      _skips = 0;
      _skipDir = 1;
      return _playStation((_stationIndex + 1) % _stations.length);
    }
    final next = _nextIndex(userSkip: true);
    if (next == null) return;
    final p = _prepared;
    if (p != null && next < _tracks.length && _tracks[next].id == p.id && _player.hasNext) {
      // Ya está en la lista del reproductor: se pasa a ella sin volver a abrir la fuente.
      _userSkip = true;
      // La carga de la siguiente ocurre dentro de seekToNext: esa espera es lo que tarda en sonar.
      final sw = Stopwatch()..start();
      await _player.seekToNext();
      final now = current;
      if (now != null && _wantPlay && now.id == p.id) {
        startTimings.add([StartTiming(now, sw.elapsed, StreamSource.prefetchDone, DateTime.now()), ...startTimings.value].take(12).toList());
      }
      return;
    }
    await _playIndex(next);
  }

  @override
  Future<void> skipToPrevious() async {
    if (isRadio) {
      _skips = 0;
      _skipDir = -1;
      return _playStation((_stationIndex - 1 + _stations.length) % _stations.length);
    }
    if (_player.position > const Duration(seconds: 3) || _index <= 0) {
      await _player.seek(Duration.zero);
      return;
    }
    await _playIndex(_index - 1);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final cur = current;
    if (shuffleMode == AudioServiceShuffleMode.all) {
      // Fisher-Yates con la canción actual primero (como en el escritorio).
      final rest = List.of(_tracks);
      if (cur != null) removeTrack(rest, cur);
      rest.shuffle(_rng);
      _tracks = [?cur, ...rest];
      _index = cur == null ? -1 : 0;
    } else {
      _tracks = List.of(_original);
      _index = cur == null ? -1 : indexOfTrack(_tracks, cur);
    }
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
    _publishQueue();
    _broadcast();
    _prefetchUpcoming();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
    _prefetchUpcoming();
    _maybeExtend();
  }

  // ---------------------------------------------------------------- reproducción

  Future<void> _playIndex(int i) async {
    if (i < 0 || i >= _tracks.length) return;
    _endSession(_player.processingState == ProcessingState.completed ? 'ended' : 'skipped');
    final token = ++_loadToken;
    _stationIndex = -1;
    _index = i;
    _retried = false;
    _engineRetried = false;
    _prepared = null; // la fuente nueva reemplaza la lista del reproductor
    _userSkip = false;
    final t = _tracks[i] = _library.enrich(_tracks[i]);
    _loadLocalCover(t, i, token);
    final sw = Stopwatch()..start();
    _wantPlay = true;
    mediaItem.add(_mediaItemOf(t));
    preparing.add(Preparing(t, DateTime.now()));
    _broadcast();
    unawaited(_player.pause());
    await _loadAndPlay(t, token, sw);
  }

  /// Carátula del archivo (música del celular) para la notificación y la pantalla de bloqueo.
  void _loadLocalCover(Track t, int i, int token) {
    if (!t.isLocal || t.artUri != null) return;
    unawaited(coverFinder.coverFor(t).then((art) {
      if (art == null || token != _loadToken || _index != i || _tracks[i].id != t.id) return;
      _tracks[i] = _tracks[i].copyWith(artUri: art);
      mediaItem.add(_mediaItemOf(_tracks[i]).copyWith(duration: mediaItem.value?.duration));
    }));
  }

  Future<void> _loadAndPlay(Track t, int token, Stopwatch sw, {Duration? startAt}) async {
    final local = _library.localUri(t.id);
    if (local != null) {
      // Descargada: suena al instante y sin internet.
      try {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(local)), initialPosition: startAt);
        if (token != _loadToken) return;
        _startedOk(t, token, sw, t.isLocal ? StreamSource.phone : StreamSource.local, offline: true);
        return;
      } catch (e) {
        if (token != _loadToken) return;
        debugPrint('DRTIME archivo local no disponible ${t.id}: $e');
        if (!t.isYoutube) return _failLocal(t);
        // La descarga se borró desde otra app: se olvida y suena por internet.
        await _library.clearDownload(t.id);
      }
    }
    if (!t.isYoutube) return _failLocal(t);
    try {
      final (stream, source) = await _repo.resolve(t.id);
      if (token != _loadToken) return;
      final resolvedAt = sw.elapsedMilliseconds;
      await _player.setAudioSource(
        AudioSource.uri(Uri.parse(stream.url), headers: stream.headers),
        initialPosition: startAt,
      );
      if (token != _loadToken) return;
      if (_diag) debugPrint('DRTIME enlace $resolvedAt ms, cargar ${sw.elapsedMilliseconds - resolvedAt} ms (${source.name})');
      _startedOk(t, token, sw, source, offline: false);
    } catch (e) {
      if (token != _loadToken) return;
      // El motor de YouTube (yt-dlp) quedó viejo: se actualiza y se reintenta una vez.
      if (!_engineRetried && YoutubeRepository.isEngineError(e)) {
        debugPrint('DRTIME error del motor ${t.id}: $e');
        return _retryAfterEngineUpdate(t, token, sw, startAt: startAt);
      }
      // Un enlace guardado puede haber caducado: se pide uno nuevo una vez.
      if (!_retried) {
        _retried = true;
        _repo.invalidate(t.id);
        return _loadAndPlay(t, token, sw, startAt: startAt);
      }
      preparing.add(null);
      _wantPlay = false;
      // Un fallo en plena reproducción deja _player.playing en true: se pausa para que el botón diga "reproducir".
      unawaited(_player.pause());
      _broadcast();
      errors.add(l10n.playerPlayError(t.title, '$e'));
      debugPrint('DRTIME error ${t.id}: $e');
    }
  }

  /// Muestra "Actualizando motor de YouTube…", actualiza yt-dlp (o espera la actualización en
  /// curso) y vuelve a pedir el audio. Si vuelve a fallar se muestra el error de siempre.
  Future<void> _retryAfterEngineUpdate(Track t, int token, Stopwatch sw, {Duration? startAt}) async {
    _engineRetried = true;
    _retried = true; // el enlace se pide de nuevo de todas formas
    preparing.add(Preparing(t, DateTime.now(), updatingEngine: true));
    _broadcast();
    await _repo.updateForRetry();
    if (token != _loadToken) return;
    preparing.add(Preparing(t, DateTime.now()));
    _broadcast();
    return _loadAndPlay(t, token, sw, startAt: startAt);
  }

  /// Una canción del celular que ya no está (se borró o se movió).
  void _failLocal(Track t) {
    preparing.add(null);
    _wantPlay = false;
    _broadcast();
    errors.add(l10n.playerLocalMissing(t.title));
  }

  void _startedOk(Track t, int token, Stopwatch sw, StreamSource source, {required bool offline}) {
    _startedToken = token;
    preparing.add(null);
    if (_sessionTrack?.id != t.id) {
      _sessionTrack = t;
      _sessionStart = DateTime.now();
      _sessionMax = Duration.zero;
    }
    _sessionOffline = offline;
    if (_wantPlay) {
      unawaited(_player.play());
      unawaited(_measureStart(t, token, sw, source));
    }
    _broadcast();
    _prefetchUpcoming();
    _maybeExtend();
  }

  /// Tiempo hasta que el reproductor está "listo" tras pasar a la siguiente preparada: casi 0 si ya
  /// estaba cargada (paso automático); lo que tarde en cargar si se pidió "siguiente" a media canción.
  Future<void> _measureAdvance(Track t, int token, Stopwatch sw) async {
    try {
      await _player.processingStateStream.firstWhere((s) => s == ProcessingState.ready).timeout(const Duration(seconds: 60));
    } catch (_) {
      return;
    }
    if (token != _loadToken) return;
    startTimings.add([StartTiming(t, sw.elapsed, StreamSource.prefetchDone, DateTime.now()), ...startTimings.value].take(12).toList());
  }

  /// Guarda en el historial la canción que estaba sonando.
  void _endSession(String reason) {
    final t = _sessionTrack;
    final start = _sessionStart;
    _sessionTrack = null;
    _sessionStart = null;
    if (t == null || start == null || !recordHistory) return;
    final listened = reason == 'ended' && t.duration != null ? t.duration! : _sessionMax;
    unawaited(_library
        .recordPlay(t, startedAt: start, listened: listened, endReason: reason, offline: _sessionOffline)
        .catchError((Object e) => debugPrint('historial: $e')));
  }

  // ---------------------------------------------------------------- radio

  /// Pone una emisora; siguiente/anterior recorren [list]. Con [skipBroken]
  /// (Sorpréndeme) la que no conecte o no suene se cambia sola por la siguiente.
  Future<void> playRadio(List<RadioStation> list, int start, {bool skipBroken = false}) async {
    if (list.isEmpty) return;
    _stations = List.of(list);
    _skipBroken = skipBroken;
    _skips = 0;
    _skipDir = 1;
    await _playStation(start);
  }

  /// En Sorpréndeme, pasa a otra emisora si la actual falló. Hasta 8 intentos.
  bool _trySkipBroken() {
    if (!_skipBroken || _stationSounded || _skips >= 8 || _stations.length < 2) return false;
    _skips++;
    final n = _stations.length;
    debugPrint('DRRADIO sorpréndeme: no suena, se prueba otra ($_skips)');
    unawaited(_playStation((_stationIndex + _skipDir + n) % n));
    return true;
  }

  Future<void> _playStation(int i) async {
    if (i < 0 || i >= _stations.length) return;
    _endSession('skipped');
    final token = ++_loadToken;
    _prepared = null;
    // Las canciones salen de la cola: la radio no tiene "a continuación".
    _tracks = [];
    _original = [];
    _index = -1;
    _publishQueue();
    _stationIndex = i;
    _retried = false;
    _radioPausedAt = null;
    _radioReconnectedAt = null;
    _stationSounded = false;
    final s = _stations[i];
    final t = s.toTrack();
    final sw = Stopwatch()..start();
    _wantPlay = true;
    mediaItem.add(t.toMediaItem());
    preparing.add(Preparing(t, DateTime.now()));
    _broadcast();
    unawaited(_player.pause());
    unawaited(_radio.markPlayed(s).catchError((Object e) => debugPrint('radio: $e')));
    _radioApi.click(s.uuid);
    try {
      // Android solo deja salir tráfico cifrado; las emisoras http pasan por el
      // proxy local de just_audio (se activa al poner cabeceras).
      final uri = Uri.parse(s.url);
      final source = uri.scheme == 'http'
          ? AudioSource.uri(uri, headers: const {'User-Agent': 'BunkerAudio/1.0 (Android)'})
          : AudioSource.uri(uri);
      await _player.setAudioSource(source).timeout(const Duration(seconds: 15));
      if (token != _loadToken) return;
      _startedToken = token;
      preparing.add(null);
      if (_wantPlay) {
        unawaited(_player.play());
        unawaited(_measureStart(t, token, sw, StreamSource.radio));
        if (_skipBroken) {
          // Conectó pero no suena: se prueba otra.
          unawaited(Future<void>.delayed(const Duration(seconds: 12), () {
            if (token == _loadToken && _wantPlay && !_stationSounded) _trySkipBroken();
          }));
        }
      }
      _broadcast();
    } catch (e) {
      if (token != _loadToken) return;
      debugPrint('DRRADIO no conecta ${s.name}: $e');
      if (_trySkipBroken()) return;
      preparing.add(null);
      _wantPlay = false;
      _broadcast();
      errors.add(l10n.playerStationError(s.shortName));
    }
  }

  void _reconnectRadio() {
    if (_trySkipBroken()) return;
    // Una reconexión por corte: si vuelve a caerse antes de 1 minuto se avisa; si aguantó, se intenta de nuevo.
    final last = _radioReconnectedAt;
    final justTried = last != null && DateTime.now().difference(last) < const Duration(minutes: 1);
    if (justTried || !_wantPlay) {
      if (_wantPlay) errors.add(l10n.playerRadioCut);
      _wantPlay = false;
      unawaited(_player.pause()); // si no, el botón seguiría diciendo "pausa" sin sonar nada
      _broadcast();
      return;
    }
    unawaited(_playStation(_stationIndex));
    _radioReconnectedAt = DateTime.now(); // después: _playStation la borra al empezar
  }

  // ---------------------------------------------------------------- biblioteca

  /// Me gusta / quitar de Tus me gusta.
  Future<bool> toggleLike(Track t) => _library.toggleLike(t);

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name != 'like') return;
    final s = currentStation;
    if (s != null) {
      await _radio.toggleFavorite(s);
    } else if (current != null) {
      await toggleLike(current!);
    }
  }

  void _refreshFromLibrary() {
    if (_tracks.isEmpty) return;
    _tracks = _library.enrichAll(_tracks);
    _original = _library.enrichAll(_original);
    final cur = current;
    if (cur != null) {
      final m = mediaItem.value;
      final updated = _mediaItemOf(cur);
      mediaItem.add(m?.duration != null && updated.duration == null ? updated.copyWith(duration: m!.duration) : updated);
    }
    _publishQueue();
    _broadcast();
  }

  Future<void> _measureStart(Track t, int token, Stopwatch sw, StreamSource source) async {
    try {
      await _player.positionStream
          .firstWhere((p) => p > Duration.zero)
          .timeout(const Duration(seconds: 60));
    } catch (_) {
      return;
    }
    if (token != _loadToken) return;
    if (source == StreamSource.radio) {
      _stationSounded = true;
      _skips = 0;
    }
    final timing = StartTiming(t, sw.elapsed, source, DateTime.now());
    debugPrint('DRTIME toque→sonido "${t.title}": ${sw.elapsedMilliseconds} ms (${source.label})');
    startTimings.add([timing, ...startTimings.value].take(12).toList());
  }

  /// Precarga las 2 siguientes de la cola (según aleatorio y repetir).
  void _prefetchUpcoming() {
    if (_tracks.isEmpty || _index < 0) return;
    final repeatAll = playbackState.value.repeatMode == AudioServiceRepeatMode.all;
    for (var k = 1; k <= 2; k++) {
      var j = _index + k;
      if (j >= _tracks.length) {
        if (!repeatAll) break;
        j %= _tracks.length;
      }
      // Las descargadas y las del celular no necesitan yt-dlp.
      if (j != _index && _tracks[j].isYoutube && _library.localUri(_tracks[j].id) == null) {
        unawaited(_repo.prefetch(_tracks[j].id).whenComplete(_syncPrepared));
      }
    }
    unawaited(_syncPrepared());
  }

  // ---------------------------------------------------------------- siguiente preparada

  /// Fuente de audio de [t] si se puede añadir ya (descargada, del celular o con enlace guardado).
  AudioSource? _sourceFor(Track t) {
    final local = _library.localUri(t.id);
    if (local != null) return AudioSource.uri(Uri.parse(local));
    if (!t.isYoutube) return null;
    final s = _repo.cachedStream(t.id);
    return s == null ? null : AudioSource.uri(Uri.parse(s.url), headers: s.headers);
  }

  /// La canción que debe estar preparada ahora, o null si no corresponde (radio, repetir una,
  /// "al terminar la canción", sin siguiente o sin enlace listo).
  Track? _wantedPrepared() {
    if (isRadio || _index < 0 || _index >= _tracks.length) return null;
    if (_startedToken != _loadToken || preparing.value != null) return null;
    final ps = _player.processingState;
    if (ps == ProcessingState.idle || ps == ProcessingState.completed) return null;
    if (playbackState.value.repeatMode == AudioServiceRepeatMode.one) return null;
    if (sleepTimer.value?.endOfTrack == true) return null;
    final n = _nextIndex();
    if (n == null || n == _index) return null;
    final t = _tracks[n];
    return _sourceFor(t) == null ? null : t;
  }

  /// Deja en la lista del reproductor exactamente [actual, siguiente]: quita las ya tocadas, y
  /// añade, cambia o quita la siguiente según la cola. Una sola a la vez.
  Future<void> _syncPrepared() async {
    if (_syncingPrepared) {
      _syncAgain = true;
      return;
    }
    _syncingPrepared = true;
    try {
      do {
        _syncAgain = false;
        final token = _loadToken;
        while ((_player.currentIndex ?? 0) > 0 && _player.sequence.length > 1) {
          await _player.removeAudioSourceAt(0);
        }
        final want = _wantedPrepared();
        final inPlayer = _player.sequence.length > 1;
        if (inPlayer && want != null && _prepared?.id == want.id) continue;
        if (inPlayer) await _player.removeAudioSourceAt(1);
        _prepared = null;
        if (want == null || token != _loadToken) continue;
        final src = _sourceFor(want);
        if (src == null) continue;
        await _player.addAudioSource(src);
        // Si mientras tanto se cargó otra canción, esa lista ya no es la de ahora.
        if (token == _loadToken) _prepared = want;
      } while (_syncAgain);
    } catch (e) {
      _prepared = null;
      debugPrint('DRTIME no se pudo preparar la siguiente: $e');
    } finally {
      _syncingPrepared = false;
    }
  }

  /// El reproductor pasó solo a la siguiente (terminó la actual) o por "siguiente": se actualiza
  /// todo lo que hace _playIndex, sin volver a cargar nada.
  void _onAdvanced() {
    final p = _prepared;
    if (p == null || isRadio) return;
    _prepared = null;
    final userSkip = _userSkip;
    _userSkip = false;
    var j = _nextIndex(userSkip: userSkip) ?? -1;
    if (j < 0 || j >= _tracks.length || _tracks[j].id != p.id) j = _tracks.indexWhere((x) => x.id == p.id);
    if (j < 0) {
      // La quitaron de la cola justo antes de sonar: se vuelve a poner para que la cola coincida con lo que suena.
      j = _index + 1;
      _tracks.insert(j, p);
      _original.add(p);
      if (_autoFrom > _index) _autoFrom++;
      _publishQueue();
    }
    _endSession(userSkip ? 'skipped' : 'ended');
    final token = ++_loadToken;
    _startedToken = token;
    _index = j;
    _retried = false;
    _engineRetried = false;
    final t = _tracks[j] = _library.enrich(_tracks[j]);
    _loadLocalCover(t, j, token);
    if (userSkip) {
      _wantPlay = true;
      unawaited(_player.play());
    }
    mediaItem.add(_mediaItemOf(t).copyWith(duration: _player.duration ?? t.duration));
    _sessionTrack = t;
    _sessionStart = DateTime.now();
    _sessionMax = Duration.zero;
    _sessionOffline = _library.localUri(t.id) != null;
    // El paso automático ya estaba cargado (~0 ms); el de "siguiente" lo cronometra skipToNext.
    if (_wantPlay && !userSkip) unawaited(_measureAdvance(t, token, Stopwatch()..start()));
    if (_diag) debugPrint('DRTIME cambio con la siguiente ya preparada');
    _broadcast();
    _prefetchUpcoming(); // también quita de la lista la que acaba de terminar y prepara la próxima
    _maybeExtend();
  }

  void _onCompleted() {
    _prepared = null;
    if (isRadio) {
      // Una emisora no "termina": se cortó la transmisión. Se reconecta una vez.
      _reconnectRadio();
      return;
    }
    // "Al terminar la canción": no sigue con la próxima.
    if (sleepTimer.value?.endOfTrack == true) {
      _endSession('ended');
      _wantPlay = false;
      unawaited(_sleepNow());
      return;
    }
    if (playbackState.value.repeatMode == AudioServiceRepeatMode.one) {
      _endSession('ended');
      final t = current;
      if (t != null) {
        _sessionTrack = t;
        _sessionStart = DateTime.now();
        _sessionMax = Duration.zero;
      }
      _player.seek(Duration.zero).then((_) => _player.play());
      return;
    }
    final next = _nextIndex();
    if (next != null) {
      unawaited(_playIndex(next));
      return;
    }
    // Se acabó la cola: si se están buscando parecidas, se espera mostrando "Preparando audio…".
    _maybeExtend();
    final extending = _extending;
    final cur = current;
    if (extending != null && cur != null) {
      _endSession('ended');
      final token = _queueToken, index = _index;
      preparing.add(Preparing(cur, DateTime.now()));
      _broadcast();
      unawaited(extending.then((_) {
        if (token != _queueToken || _index != index || preparing.value?.track.id != cur.id) return;
        final n = _nextIndex();
        if (n != null && !_wantPlay) {
          // Pausó mientras se buscaban: no arranca sola; play() seguirá con la siguiente.
          preparing.add(null);
          _broadcast();
        } else if (n != null) {
          unawaited(_playIndex(n));
        } else {
          preparing.add(null);
          _wantPlay = false;
          _broadcast();
          unawaited(_player.pause().then((_) => _player.seek(Duration.zero)));
        }
      }));
    } else {
      _wantPlay = false;
      _endSession('ended');
      _player.pause().then((_) => _player.seek(Duration.zero));
    }
  }

  /// Solo para las pruebas de diagnóstico: simula un error de reproducción.
  void debugPlaybackError(Object e) => _onPlaybackError(e);

  /// Error en plena reproducción (p. ej. el enlace caducó): se recupera una vez
  /// desde la misma posición con un enlace nuevo.
  void _onPlaybackError(Object e) {
    // Al reemplazar una fuente just_audio avisa "Connection aborted": no es un fallo.
    if (e is PlayerException && e.code == _abortCode) return;
    // Solo errores de una fuente que ya sonó (los de una carga en curso los resuelve quien la carga).
    if (_startedToken != _loadToken) return;
    final pending = _prepared;
    _prepared = null; // tras un error la lista se vuelve a armar
    if (pending != null && !isRadio) {
      final d = _player.duration;
      if (d != null && _player.position >= d - const Duration(seconds: 10)) {
        // Casi al final: falló la siguiente (enlace caducado o sin red). Se pasa a ella como siempre,
        // con un enlace nuevo, en vez de repetir la actual.
        _repo.invalidate(pending.id);
        final n = _nextIndex();
        if (n != null && n != _index) {
          unawaited(_playIndex(n));
          return;
        }
      }
    }
    if (isRadio) {
      debugPrint('DRRADIO error durante la reproducción: $e');
      _reconnectRadio();
      return;
    }
    final t = current;
    if (t == null || preparing.value != null) return;
    debugPrint('DRTIME error durante la reproducción ${t.id}: $e');
    // El enlace caducó o YouTube lo rechazó (403): suele arreglarse actualizando yt-dlp. Un corte de
    // red ("Source error" a secas) solo pide un enlace nuevo.
    final rejected = '$e'.contains('403') || '$e'.contains('Response code');
    if (t.isYoutube && _library.localUri(t.id) == null && !_engineRetried && rejected) {
      final pos = _player.position;
      final token = ++_loadToken;
      unawaited(_retryAfterEngineUpdate(t, token, Stopwatch()..start(), startAt: pos));
      return;
    }
    if (_retried) {
      // Si la reproducción se cortó de verdad (idle), el botón debe decir "reproducir".
      if (_player.processingState == ProcessingState.idle) {
        _wantPlay = false;
        unawaited(_player.pause());
        _broadcast();
      }
      errors.add(l10n.playerInterrupted(t.title));
      return;
    }
    _retried = true;
    final pos = _player.position;
    _repo.invalidate(t.id);
    final token = ++_loadToken;
    preparing.add(Preparing(t, DateTime.now()));
    _broadcast();
    unawaited(_loadAndPlay(t, token, Stopwatch()..start(), startAt: pos));
  }

  @override
  Future<void> play() async {
    _wantPlay = true;
    if (preparing.value != null) {
      _broadcast();
      return;
    }
    if (isRadio) {
      // Tras una pausa larga se vuelve a conectar para oír la radio en vivo, no lo guardado.
      final paused = _radioPausedAt;
      _radioPausedAt = null;
      // También si la transmisión se cortó: play() sobre una fuente terminada o con error no suena.
      final ps = _player.processingState;
      if (_player.audioSource == null ||
          ps == ProcessingState.idle ||
          ps == ProcessingState.completed ||
          (paused != null && DateTime.now().difference(paused) > const Duration(seconds: 30))) {
        return _playStation(_stationIndex);
      }
      await _player.play();
      return;
    }
    if (_player.audioSource == null && current != null) return _playIndex(_index);
    final cur = current;
    if (cur != null && _player.processingState == ProcessingState.idle) {
      // La reproducción se cortó por un error (p. ej. sin internet): se vuelve a cargar desde donde iba.
      final pos = _player.position;
      final token = ++_loadToken;
      _retried = false;
      _engineRetried = false;
      preparing.add(Preparing(cur, DateTime.now()));
      _broadcast();
      return _loadAndPlay(cur, token, Stopwatch()..start(), startAt: pos);
    }
    if (cur != null && _player.processingState == ProcessingState.completed) {
      // La canción ya terminó (temporizador "al terminar la canción"): en ese estado el reproductor
      // ignora play(). Sigue con la próxima o, si no hay, vuelve a empezar esta.
      final next = playbackState.value.repeatMode == AudioServiceRepeatMode.one ? null : _nextIndex();
      if (next != null) return _playIndex(next);
      await _player.seek(Duration.zero);
      if (!_wantPlay) return; // pausó mientras tanto
    }
    if (cur != null && _sessionTrack == null) {
      // Se vuelve a oír una canción que ya había terminado: es otra escucha para el historial.
      _sessionTrack = cur;
      _sessionStart = DateTime.now();
      _sessionMax = Duration.zero;
      _sessionOffline = _library.localUri(cur.id) != null;
    }
    await _player.play();
  }

  @override
  Future<void> pause() async {
    _wantPlay = false;
    if (isRadio) _radioPausedAt = DateTime.now();
    _broadcast();
    await _player.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    if (!isRadio) await _player.seek(position);
  }

  @override
  Future<void> stop() async {
    _prepared = null;
    _endSession('closed');
    _wantPlay = false;
    _loadToken++;
    preparing.add(null);
    await _player.stop();
    await super.stop();
  }

  /// Si el usuario cierra la app desde recientes y la música está en pausa,
  /// se detiene el servicio. Si está sonando, sigue sonando.
  @override
  Future<void> onTaskRemoved() async {
    if (!_wantPlay) await stop();
  }
}
