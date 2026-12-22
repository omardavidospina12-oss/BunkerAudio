import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/router.dart';
import 'app/splash.dart';
import 'app/test_hooks.dart';
import 'app/theme.dart';
import 'widgets/app_backdrop.dart';
import 'core/app_settings.dart';
import 'core/default_cover.dart';
import 'data/covers/cover_finder.dart';
import 'data/genres/genre_finder.dart';
import 'data/downloads/download_manager.dart';
import 'data/library/library_repository.dart';
import 'data/local/local_music.dart';
import 'data/radio/radio_browser.dart';
import 'data/radio/radio_repository.dart';
import 'data/radio/world.dart';
import 'data/recommendations/recommender.dart';
import 'data/lyrics/lrclib.dart';
import 'data/lyrics/lyrics.dart';
import 'data/youtube/youtube_repository.dart';
import 'data/youtube/ytdlp.dart';
import 'dev/autotest.dart';
import 'l10n/l10n.dart';
import 'dev/autotest_cold.dart';
import 'dev/autotest_f2.dart';
import 'dev/autotest_f3.dart';
import 'dev/autotest_f4.dart';
import 'dev/autotest_extras.dart';
import 'dev/autotest_cd.dart';
import 'dev/autotest_fondo.dart';
import 'dev/autotest_generos.dart';
import 'dev/autotest_hojas.dart';
import 'dev/autotest_lang.dart';
import 'dev/autotest_f5.dart';
import 'dev/autotest_capturas.dart';
import 'dev/autotest_carpetas.dart';
import 'dev/autotest_cola.dart';
import 'dev/autotest_cover.dart';
import 'dev/autotest_errores.dart';
import 'dev/autotest_gapless.dart';
import 'dev/autotest_local.dart';
import 'dev/autotest_pantalla.dart';
import 'dev/autotest_logo.dart';
import 'dev/autotest_medir.dart';
import 'dev/autotest_rapido.dart';
import 'dev/autotest_release.dart';
import 'dev/autotest_reco.dart';
import 'dev/diag_download.dart';
import 'dev/diag_listing.dart';
import 'dev/diag_load.dart';
import 'player/dr_audio_handler.dart';
import 'player/player_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: AppColors.surface,
  ));

  // Pantalla de inicio de Flutter desde el primer instante (sigue a la nativa de Android)
  // mientras se abren la base de datos, yt-dlp y el reproductor.
  runApp(const SplashApp());

  final prefs = await SharedPreferences.getInstance();
  // Prueba F2: guarda los ajustes del usuario para restaurarlos al final.
  final savedPrefs = <String, bool>{
    for (final k in ['settings.legalAccepted', 'settings.batteryPromptShown']) k: prefs.getBool(k) ?? false,
  };
  final savedRecent = prefs.getStringList('search.recent');
  if (autotestEnabled || f2TestEnabled || f3TestEnabled || f4TestEnabled || recoTestEnabled || extrasTestEnabled || f5TestEnabled || cdTestEnabled || langTestEnabled || sheetsTestEnabled || fondoTestEnabled || generosTestEnabled || medirTestEnabled || erroresTestEnabled || gaplessTestEnabled || colaTestEnabled || localTestEnabled || carpetasTestEnabled || pantallaTestEnabled || coverTestEnabled) {
    // La prueba automática no debe abrir los diálogos de primera vez.
    await prefs.setBool('settings.legalAccepted', true);
    await prefs.setBool('settings.batteryPromptShown', true);
    await prefs.setBool('settings.welcomeDone', true);
  }
  final repo = YoutubeRepository(YtDlp(), prefs);
  await repo.init();
  // El yt-dlp incluido en el APK envejece: se actualiza en segundo plano al arrancar (máx. 1 vez
  // cada 24 h, y siempre en el primer arranque después de instalar o actualizar la app).
  // NO_AUTO_UPDATE solo para la prueba del reintento con el yt-dlp viejo del APK (DIAG=release).
  if (!autotestEnabled && !const bool.fromEnvironment('NO_AUTO_UPDATE')) unawaited(repo.autoUpdate());

  final library = await LibraryRepository.open();
  // El logo como carátula de la notificación cuando la canción no trae la suya.
  await prepareDefaultCover().catchError((Object e) => debugPrint('carátula por defecto: $e'));
  // Carátulas de la música del celular (las que no traen la suya se buscan en internet).
  await coverFinder.init(library.database, repo);
  coverFinder.enabled = () => prefs.getBool('settings.onlineCovers') ?? true;
  // Canciones oficiales: yt-dlp trae título, artista y álbum de YouTube Music.
  repo.onResolved = (id, s) {
    if (s.track != null || s.album != null) {
      unawaited(library.applyMusicMetadata(id, title: s.track, artist: s.artist, album: s.album));
    }
  };
  final downloads = DownloadManager(repo.ytdlp, library, prefs, repo.foreground, repo.updateForRetry);
  unawaited(downloads.verifyFiles());
  // Música del celular: se lee al arrancar si ya hay permiso (si no, se pide en la Biblioteca).
  unawaited(() async {
    if (await localMusic.hasPermission()) library.setLocalSongs(await localMusic.scan());
    // Géneros automáticos: después de leer la música del celular, en segundo plano.
    if (!autotestEnabled && !fondoTestEnabled && !generosTestEnabled && !medirTestEnabled && !erroresTestEnabled && !gaplessTestEnabled && !colaTestEnabled && !localTestEnabled && !carpetasTestEnabled && !pantallaTestEnabled && !coverTestEnabled) genreFinder.start(library);
  }().catchError((Object e) => debugPrint('música local: $e')));
  genreFinder.enabled = () => prefs.getBool(AppSettingsNotifier.kAutoGenres) ?? true;
  final radio = RadioRepository(library.database);
  await radio.load();
  final radioApi = RadioBrowser();
  unawaited(loadCountryNames());
  final lyrics = LyricsStore(library.database);

  // Textos de la notificación y de los errores en el idioma elegido (la app lo vuelve a
  // poner al construirse y al cambiar de idioma).
  l10n = lookupAppLocalizations(
      resolveLocale(prefs.getString('settings.language') ?? 'system', WidgetsBinding.instance.platformDispatcher.locales));

  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.music());

  final handler = await AudioService.init(
    builder: () => DrAudioHandler(repo, library, radio, radioApi),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'com.drmusic.free.playback',
      androidNotificationChannelName: l10n.coreNotificationChannel,
      androidNotificationChannelDescription: l10n.coreNotificationChannelDescription,
      androidNotificationIcon: 'drawable/ic_stat_music',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      fastForwardInterval: const Duration(seconds: 10),
      rewindInterval: const Duration(seconds: 10),
    ),
  );

  final recommender = Recommender(repo, library, prefs);
  handler
    ..recommender = recommender
    ..autoplayEnabled = (() => prefs.getBool(AppSettingsNotifier.kAutoplay) ?? true);

  // La letra de cada canción se busca al empezar a sonar: al abrirla ya está
  // lista, y queda guardada para verla sin internet.
  handler.mediaItem.map((m) => m?.id).distinct().listen((_) {
    final t = handler.current;
    if (t == null || t.isRadio || !(prefs.getBool('settings.lyricsEnabled') ?? true)) return;
    unawaited(lyrics.get(t).catchError((Object e) => const Lyrics(LyricsStatus.unavailable)));
  });

  runApp(ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(prefs),
      youtubeRepositoryProvider.overrideWithValue(repo),
      audioHandlerProvider.overrideWithValue(handler),
      libraryProvider.overrideWithValue(library),
      downloadManagerProvider.overrideWith((ref) => downloads),
      radioRepositoryProvider.overrideWithValue(radio),
      radioBrowserProvider.overrideWithValue(radioApi),
      lyricsStoreProvider.overrideWithValue(lyrics),
      recommenderProvider.overrideWithValue(recommender),
    ],
    child: const DrMusicApp(),
  ));
  if (const String.fromEnvironment('DIAG') == 'listas') {
    unawaited(runListingDiagnostic());
  } else if (const String.fromEnvironment('DIAG') == 'carga') {
    unawaited(runLoadDiagnostic(repo.ytdlp));
  } else if (f2TestEnabled) {
    unawaited(runF2Test(handler, repo, library, downloads, prefs, savedPrefs).whenComplete(() async {
      if (savedRecent == null) {
        await prefs.remove('search.recent');
      } else {
        await prefs.setStringList('search.recent', savedRecent);
      }
    }));
  } else if (f3TestEnabled) {
    unawaited(runF3Test(handler, library, radio, radioApi, prefs).whenComplete(() async {
      for (final e in savedPrefs.entries) {
        await prefs.setBool(e.key, e.value);
      }
    }));
  } else if (f5TestEnabled) {
    unawaited(runF5Test(handler, repo));
  } else if (cdTestEnabled) {
    unawaited(runCdTest(handler, library));
  } else if (langTestEnabled) {
    unawaited(runLangTest());
  } else if (generosTestEnabled) {
    unawaited(runGenerosTest(library));
  } else if (capturasTestEnabled) {
    unawaited(runCapturasTest(handler, repo));
  } else if (releaseTestEnabled) {
    unawaited(runReleaseTest(handler, repo, library, recommender, radioApi, lyrics));
  } else if (coverTestEnabled) {
    unawaited(runCoverTest(handler, library, prefs));
  } else if (pantallaTestEnabled) {
    unawaited(runPantallaTest(handler));
  } else if (carpetasTestEnabled) {
    unawaited(runCarpetasTest(handler, library));
  } else if (localTestEnabled) {
    unawaited(runLocalTest(handler, library));
  } else if (colaTestEnabled) {
    unawaited(runColaTest(handler, repo, radioApi));
  } else if (gaplessTestEnabled) {
    unawaited(runGaplessTest(repo));
  } else if (erroresTestEnabled) {
    unawaited(runErroresTest(handler, repo, radioApi));
  } else if (medirTestEnabled) {
    unawaited(runMedirTest(handler, repo, library));
  } else if (logoTestEnabled) {
    unawaited(runLogoTest(handler, library));
  } else if (rapidoTestEnabled) {
    unawaited(runRapidoTest(handler, library));
  } else if (fondoTestEnabled) {
    unawaited(runFondoTest(handler, library));
  } else if (sheetsTestEnabled) {
    unawaited(runSheetsTest(handler, library));
  } else if (extrasTestEnabled) {
    unawaited(runExtrasTest(handler, repo, library, radio, lyrics, prefs));
  } else if (recoTestEnabled) {
    unawaited(runRecoTest(handler, repo, library, recommender, radioApi));
  } else if (f4TestEnabled) {
    unawaited(runF4Test(handler, repo, radioApi, lyrics));
  } else if (const String.fromEnvironment('DIAG') == 'descarga') {
    unawaited(runDownloadDiagnostic(repo, library, downloads, handler));
  } else if (const String.fromEnvironment('DIAG') == 'frio') {
    unawaited(runColdDiagnostic());
  } else if (autotestEnabled) {
    unawaited(runAutotest(handler, repo, prefs));
  }
}

final _theme = buildTheme();
final _blackTheme = buildTheme(black: true);

class DrMusicApp extends ConsumerWidget {
  const DrMusicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appSettingsProvider.select((s) => s.language));
    final locale = resolveLocale(language, WidgetsBinding.instance.platformDispatcher.locales);
    // Textos fuera de los widgets (notificación, errores) en el mismo idioma.
    l10n = lookupAppLocalizations(locale);
    final black = ref.watch(appSettingsProvider.select((s) => s.background == 'negro'));
    final theme = black ? _blackTheme : _theme;
    return MaterialApp.router(
      title: 'BunkerAudio',
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
      // El fondo elegido en Ajustes va detrás de todas las pantallas.
      builder: (context, child) => applyDebugTextScale(
        context,
        Stack(fit: StackFit.expand, children: [const AppBackdrop(), ?child]),
      ),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
    );
  }
}
