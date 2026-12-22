import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/downloads/download_manager.dart';
import '../data/library/library_repository.dart';
import '../data/lyrics/lrclib.dart';
import '../data/lyrics/lyrics.dart';
import '../data/models/track.dart';
import '../data/radio/radio_browser.dart';
import '../data/radio/radio_repository.dart';
import '../data/radio/radio_station.dart';
import '../data/recommendations/recommender.dart';
import '../data/updates/update_checker.dart';
import '../data/backup/backup_service.dart';

import '../data/youtube/youtube_repository.dart';
import '../core/app_settings.dart';
import 'dr_audio_handler.dart';

/// Se reemplazan en main() con las instancias reales.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());
final youtubeRepositoryProvider = Provider<YoutubeRepository>((ref) => throw UnimplementedError());
final audioHandlerProvider = Provider<DrAudioHandler>((ref) => throw UnimplementedError());

final mediaItemProvider = StreamProvider<MediaItem?>((ref) => ref.watch(audioHandlerProvider).mediaItem);
final playbackStateProvider =
    StreamProvider<PlaybackState>((ref) => ref.watch(audioHandlerProvider).playbackState);
final sleepTimerProvider = StreamProvider<SleepTimer?>((ref) => ref.watch(audioHandlerProvider).sleepTimer);
final queueProvider = StreamProvider<List<MediaItem>>((ref) => ref.watch(audioHandlerProvider).queue);
final preparingProvider = StreamProvider<Preparing?>((ref) => ref.watch(audioHandlerProvider).preparing);
final positionProvider = StreamProvider<Duration>((ref) => ref.watch(audioHandlerProvider).positionStream);
final startTimingsProvider =
    StreamProvider<List<StartTiming>>((ref) => ref.watch(audioHandlerProvider).startTimings);

// ------------------------------------------------------------------ biblioteca (F2)

final libraryProvider = Provider<LibraryRepository>((ref) => throw UnimplementedError());
final downloadManagerProvider = ChangeNotifierProvider<DownloadManager>((ref) => throw UnimplementedError());

/// Cambia cada vez que la biblioteca cambia: las pantallas lo miran para refrescarse.
final libraryRevisionProvider = StreamProvider<int>((ref) {
  final lib = ref.watch(libraryProvider);
  return lib.changes.startWith(lib.revision);
});

final playlistsProvider = FutureProvider<List<Playlist>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).playlists();
});

final genresProvider = FutureProvider<List<LibraryGroup>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).genres();
});

final mixesProvider = FutureProvider<List<Mix>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).mixes();
});

final recentlyPlayedProvider = FutureProvider<List<Track>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).recentlyPlayed();
});

final historyProvider = FutureProvider<List<PlayRecord>>((ref) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).history();
});

final playlistTracksProvider = FutureProvider.family<List<PlaylistEntry>, int>((ref, id) {
  ref.watch(libraryRevisionProvider);
  return ref.watch(libraryProvider).playlistTracks(id);
});

// ------------------------------------------------------------------ radio (F3)

final radioRepositoryProvider = Provider<RadioRepository>((ref) => throw UnimplementedError());
final radioBrowserProvider = Provider<RadioBrowser>((ref) => throw UnimplementedError());

final radioRevisionProvider = StreamProvider<int>((ref) {
  final r = ref.watch(radioRepositoryProvider);
  return r.changes.startWith(r.revision);
});

final radioFavoritesProvider = FutureProvider<List<RadioStation>>((ref) {
  ref.watch(radioRevisionProvider);
  return ref.watch(radioRepositoryProvider).favorites();
});

final radioRecentProvider = FutureProvider<List<RadioStation>>((ref) {
  ref.watch(radioRevisionProvider);
  return ref.watch(radioRepositoryProvider).recent();
});

/// País elegido en Radio (Colombia por defecto).
final radioCountryProvider = NotifierProvider<RadioCountryNotifier, String>(RadioCountryNotifier.new);

class RadioCountryNotifier extends Notifier<String> {
  static const _key = 'radio.country';

  @override
  String build() => ref.read(prefsProvider).getString(_key) ?? 'CO';

  void set(String code) {
    state = code;
    ref.read(prefsProvider).setString(_key, code);
  }
}

final radioTopProvider = FutureProvider.family<List<RadioStation>, String>(
    (ref, country) => ref.watch(radioBrowserProvider).top(country));

final radioCountriesProvider =
    FutureProvider<List<RadioCountry>>((ref) => ref.watch(radioBrowserProvider).countries());

// ------------------------------------------------------------------ actualizaciones

final backupProvider = Provider<BackupService>((ref) =>
    BackupService(ref.watch(libraryProvider), ref.watch(radioRepositoryProvider), ref.watch(prefsProvider)));

final updateCheckerProvider = Provider<UpdateChecker>((ref) => UpdateChecker(ref.watch(prefsProvider)));

// ------------------------------------------------------------------ recomendaciones

final recommenderProvider = Provider<Recommender>((ref) => throw UnimplementedError());

/// "Para ti" de Inicio: lo guardado del día al instante y, si es de otro día, se arma de nuevo.
final forYouProvider = StreamProvider<ForYou?>((ref) async* {
  final rec = ref.watch(recommenderProvider);
  final cached = rec.cachedForYou();
  if (cached != null) yield cached;
  try {
    yield await rec.forYou();
  } catch (_) {
    // Sin internet: se queda lo guardado.
    if (cached == null) yield null;
  }
});

// ------------------------------------------------------------------ letras (F4)

final lyricsStoreProvider = Provider<LyricsStore>((ref) => throw UnimplementedError());

/// Letra de una canción. Se pide por la canción entera (título, artista y
/// duración) pero se guarda por su id. Se vuelve a leer si cambia el ajuste de
/// sincronía o la búsqueda en internet.
final lyricsProvider = FutureProvider.family<Lyrics, LyricsQuery>((ref, q) async {
  final t = Track(id: q.id, title: q.title, artist: q.artist, duration: q.duration);
  final store = ref.watch(lyricsStoreProvider);
  final enabled = ref.watch(appSettingsProvider.select((s) => s.lyricsEnabled));
  final sub = store.changes.stream.where((k) => k == t.id).listen((_) => ref.invalidateSelf());
  ref.onDispose(sub.cancel);
  return store.get(t, fetch: enabled);
});

/// Lo que hace falta para buscar una letra (con igualdad por valor, para el family).
typedef LyricsQuery = ({String id, String title, String artist, Duration? duration});

LyricsQuery lyricsQueryOf(Track t) => (id: t.id, title: t.title, artist: t.artist, duration: t.duration);
