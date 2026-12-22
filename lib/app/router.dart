import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/home/home_screen.dart';
import '../features/library/collection_screens.dart';
import '../features/library/downloads_screen.dart';
import '../features/library/folders_screen.dart';
import '../features/library/history_screen.dart';
import '../features/library/library_screen.dart';
import '../data/library/library_filter.dart';
import '../features/library/phone_music_screen.dart';
import '../features/library/playlist_screen.dart';
import '../features/lyrics/karaoke_screen.dart';
import '../features/lyrics/lyrics_screen.dart';
import '../features/now_playing/now_playing_screen.dart';
import '../features/radio/radio_screen.dart';
import '../features/radio/world_screen.dart';
import '../data/youtube/browse_models.dart';
import '../features/search/search_screen.dart';
import '../features/search/youtube_screens.dart';
import '../features/settings/about_screen.dart';
import '../features/settings/battery_guide_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/radio/globe_screen.dart';
import 'shell.dart';
import 'theme.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const HomeScreen(),
            routes: [
              GoRoute(path: 'mix/:id', builder: (_, s) => MixScreen(id: s.pathParameters['id']!)),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/buscar',
            builder: (_, state) => SearchScreen(
              query: state.uri.queryParameters['q'],
              scope: SearchScope.values.asNameMap()[state.uri.queryParameters['en']],
            ),
            routes: [
              GoRoute(
                path: 'artista/:id',
                builder: (_, s) {
                  final q = s.uri.queryParameters;
                  return YtArtistScreen(
                    artist: YtArtist(
                      id: s.pathParameters['id']!,
                      name: q['nombre'] ?? 'Artista',
                      thumbnail: q['foto'],
                      followers: int.tryParse(q['seg'] ?? ''),
                    ),
                  );
                },
              ),
              GoRoute(
                path: 'lista/:id',
                builder: (_, s) {
                  final q = s.uri.queryParameters;
                  return YtPlaylistScreen(
                    playlist: YtPlaylist(
                      id: s.pathParameters['id']!,
                      title: q['titulo'] ?? 'Lista',
                      owner: q['autor'],
                      thumbnail: q['foto'],
                      isAlbum: q['album'] == '1',
                    ),
                  );
                },
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/radio',
            builder: (_, _) => const RadioScreen(),
            routes: [
              GoRoute(
                path: 'globo',
                builder: (_, s) => GlobeScreen(
                  focusLat: double.tryParse(s.uri.queryParameters['lat'] ?? ''),
                  focusLon: double.tryParse(s.uri.queryParameters['lon'] ?? ''),
                  focusZoom: double.tryParse(s.uri.queryParameters['zoom'] ?? ''),
                ),
              ),
              GoRoute(
                path: 'mundo',
                builder: (_, _) => const WorldScreen(),
                routes: [
                  GoRoute(path: ':code', builder: (_, s) => CountryStationsScreen(code: s.pathParameters['code']!)),
                ],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/biblioteca',
            builder: (_, s) => LibraryScreen(
              key: ValueKey(s.uri.query),
              initialFilter: LibraryFilter(
                query: s.uri.queryParameters['q'] ?? '',
                genre: s.uri.queryParameters['genero'],
                sort: LibrarySort.values.asNameMap()[s.uri.queryParameters['orden']] ?? LibrarySort.recent,
              ),
            ),
            routes: [
              GoRoute(path: 'megusta', builder: (_, _) => const LikedScreen()),
              GoRoute(path: 'descargas', builder: (_, _) => const DownloadsScreen()),
              GoRoute(path: 'celular', builder: (_, _) => const PhoneMusicScreen()),
              GoRoute(
                path: 'carpetas',
                builder: (_, _) => const FoldersScreen(),
                routes: [GoRoute(path: 'ver', builder: (_, s) => FolderScreen(path: s.uri.queryParameters['ruta'] ?? ''))],
              ),
              GoRoute(path: 'historial', builder: (_, _) => const HistoryScreen()),
              GoRoute(path: 'lista/:id', builder: (_, s) => PlaylistScreen(id: int.parse(s.pathParameters['id']!))),
              GoRoute(
                path: 'artistas',
                builder: (_, _) => const GroupsScreen(kind: 'artistas'),
                routes: [GoRoute(path: ':name', builder: (_, s) => ArtistScreen(name: s.pathParameters['name']!))],
              ),
              GoRoute(
                path: 'albumes',
                builder: (_, _) => const GroupsScreen(kind: 'albumes'),
                routes: [GoRoute(path: ':name', builder: (_, s) => AlbumScreen(name: s.pathParameters['name']!))],
              ),
              GoRoute(
                path: 'generos',
                builder: (_, _) => const GroupsScreen(kind: 'generos'),
                routes: [GoRoute(path: ':name', builder: (_, s) => GenreScreen(name: s.pathParameters['name']!))],
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/ajustes',
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(path: 'bateria', builder: (_, _) => const BatteryGuideScreen()),
              GoRoute(path: 'acerca', builder: (_, _) => const AboutScreen()),
            ],
          ),
        ]),
      ],
    ),
    GoRoute(
      path: '/letra',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const LyricsScreen(),
    ),
    GoRoute(
      path: '/karaoke',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const KaraokeScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      ),
    ),
    GoRoute(
      path: '/reproduciendo',
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const NowPlayingScreen(),
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: AppMotion.normal,
        transitionsBuilder: (_, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero)
              .animate(CurvedAnimation(parent: animation, curve: AppMotion.curve)),
          child: child,
        ),
      ),
    ),
  ],
);
