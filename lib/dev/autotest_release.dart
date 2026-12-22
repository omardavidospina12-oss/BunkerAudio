// Prueba de humo de la versión release (solo con --dart-define=DIAG=release).
//
// R8 encoge y ofusca el código en release y puede romper lo que usa reflexión. En la v1.0.0 rompió
// la primera descompresión de yt-dlp (Apache Commons Compress) y en una instalación nueva no
// funcionaba nada de YouTube. Por eso esta prueba debe correr en una instalación NUEVA de la
// release: en el celular con una copia aparte (DRMUSIC_ID_SUFFIX=.prueba) y en GitHub Actions en
// un emulador (ver .github/workflows/apk.yml).
//
// Con --dart-define=RELEASE_CI=true (GitHub Actions) no se reproduce ni se descarga con el
// reproductor, pero sí se EXTRAE un audio real: yt-dlp da el enlace y se bajan sus primeros bytes.
//
// Nada entra al historial ni a la biblioteca: lo que suena queda en pausa antes de 3 s, la
// descarga se borra al terminar y no se toca la base de datos.
import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_info.dart';
import '../core/default_cover.dart';
import '../data/covers/cover_finder.dart';
import '../data/library/library_repository.dart';
import '../data/lyrics/lrclib.dart';
import '../data/models/track.dart';
import '../data/radio/radio_browser.dart';
import '../data/recommendations/recommender.dart';
import '../data/updates/update_checker.dart';
import '../data/youtube/youtube_repository.dart';
import '../data/youtube/ytdlp.dart';
import '../player/dr_audio_handler.dart';
import '../system/system_channel.dart';

const releaseTestEnabled = String.fromEnvironment('DIAG') == 'release';
const _ciOnly = bool.fromEnvironment('RELEASE_CI');

void _log(String m) => debugPrint('DRREL $m');

Future<void> runReleaseTest(
  DrAudioHandler h,
  YoutubeRepository repo,
  LibraryRepository lib,
  Recommender recommender,
  RadioBrowser radioApi,
  LyricsStore lyrics,
) async {
  var fails = 0;
  final sw = Stopwatch();
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what (${sw.elapsedMilliseconds} ms)');
    if (!ok) fails++;
  }

  /// Corre [body]; si lanza una excepción cuenta como falla con su mensaje.
  Future<void> step(String name, Future<void> Function() body) async {
    sw
      ..reset()
      ..start();
    try {
      await body();
    } catch (e) {
      // El mensaje original de yt-dlp (no el traducido para la app), para saber qué pasó.
      check(false, '$name: ${e is YtDlpException ? e.message : e}');
    }
  }

  /// Bloqueo de YouTube a la IP del servidor (GitHub Actions es un centro de datos): no es un
  /// fallo de la app. Cualquier otro error (p. ej. el "jv" de R8) sigue siendo una falla.
  bool isIpBlock(Object e) {
    final m = e is YtDlpException ? e.message : '$e';
    return m.contains('Sign in to confirm') ||
        m.contains('not a bot') ||
        m.contains('HTTP Error 429') ||
        m.contains('Too Many Requests') ||
        m.contains("This content isn't available, try again later");
  }

  Future<bool> sounds(Duration max) async {
    final end = DateTime.now().add(max);
    while (DateTime.now().isBefore(end)) {
      final s = h.playbackState.value;
      if (s.playing && s.processingState == AudioProcessingState.ready && s.updatePosition > Duration.zero) return true;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return false;
  }

  h.recordHistory = false;
  await Future<void>.delayed(const Duration(seconds: 6));
  _log('INICIO${_ciOnly ? ' (CI)' : ''}');

  if (!_ciOnly) {
    await step('carátula por defecto', () async => check(defaultCoverPath != null, 'carátula por defecto'));
    await step('aviso de actualizaciones', () async {
      final version = await SystemChannel.appVersion();
      final r = await UpdateChecker(await SharedPreferences.getInstance()).check();
      _log('actualizaciones: repo=$githubRepo instalada=$version resultado=${r.runtimeType}'
          '${r is UpdateFailed ? ' (${r.message})' : ''}');
      check((githubRepo == null ? r is NoRepository : r is! UpdateAvailable), 'sin aviso con la $version instalada');
    });
    if (const String.fromEnvironment('CAP_ONLY') == 'update') {
      _log('FIN fallas=$fails');
      return;
    }
  }

  // --- Con NO_AUTO_UPDATE: reproducir con el yt-dlp viejo que trae el APK. Si falla, la app
  // debe mostrar "Actualizando motor de YouTube…", actualizar yt-dlp y reintentar sola.
  if (const bool.fromEnvironment('NO_AUTO_UPDATE')) {
    await step('motor viejo', () async {
      _log('yt-dlp del APK: ${await repo.ytdlp.version()}');
      final song = (await repo.search('nirvana come as you are')).first;
      var updating = false;
      final sub = h.preparing.listen((p) {
        if (p?.updatingEngine ?? false) {
          updating = true;
          _log('se muestra "Actualizando motor de YouTube…"');
        }
      });
      sw.reset();
      unawaited(h.playTracks([song], 0));
      final ok = await sounds(const Duration(seconds: 150));
      await h.pause();
      await sub.cancel();
      check(ok, 'con el yt-dlp del APK suena "${song.title}" '
          '(${updating ? 'actualizó yt-dlp y reintentó' : 'sin necesidad de actualizar'}; ahora ${await repo.ytdlp.version()})');
    });
    _log('FIN fallas=$fails');
    await h.stop();
    return;
  }

  // --- Actualización automática de yt-dlp en el primer arranque tras instalar (main.dart).
  await step('actualización automática', () async {
    final prefs = await SharedPreferences.getInstance();
    final app = await SystemChannel.appVersion();
    final end = DateTime.now().add(const Duration(seconds: 120));
    while (prefs.getString('ytdlp.updatedForApp') != app && DateTime.now().isBefore(end)) {
      await Future<void>.delayed(const Duration(seconds: 1));
      await prefs.reload();
    }
    check(prefs.getInt('ytdlp.lastAttempt') != null && prefs.getString('ytdlp.updatedForApp') == app,
        'yt-dlp se actualizó solo al abrir la app $app por primera vez (${repo.status.value.version})');
  });
  await step('una sola actualización a la vez', () async {
    final a = repo.updateYtDlp(), b = repo.updateYtDlp();
    check(identical(a, b), 'dos pedidos de actualizar comparten la misma actualización');
    await a;
  });

  // --- yt-dlp: la primera llamada descomprime Python y yt-dlp (lo que se rompió en la 1.0.0).
  await step('yt-dlp', () async {
    final v = await repo.ytdlp.version();
    check(v != null && v.isNotEmpty, 'yt-dlp responde (versión $v)');
  });

  final results = <Track>[];
  await step('buscar', () async {
    results.addAll(await repo.search('nirvana'));
    check(results.isNotEmpty, 'buscar "nirvana" en YouTube: ${results.length} resultados');
  });
  await step('buscar 2', () async {
    final r = await repo.search('vallenato');
    check(r.isNotEmpty, 'buscar "vallenato" en YouTube: ${r.length} resultados');
  });
  await step('más resultados', () async {
    final r = await repo.searchPage('nirvana', 2);
    check(r.isNotEmpty, 'segunda página de resultados: ${r.length}');
  });

  await step('artistas y álbumes', () async {
    final artists = await repo.searchArtists('Nirvana');
    check(artists.isNotEmpty, 'buscar artistas: ${artists.length} (${artists.firstOrNull?.name})');
    if (artists.isEmpty) return;
    sw.reset();
    final albums = await repo.artistAlbums(artists.first.id);
    check(albums.isNotEmpty, 'álbumes de ${artists.first.name}: ${albums.length}');
    if (albums.isEmpty) return;
    sw.reset();
    final songs = await repo.playlistTracks(albums.first);
    check(songs.isNotEmpty, 'canciones del álbum "${albums.first.title}": ${songs.length}');
  });
  await step('listas', () async {
    final lists = await repo.searchPlaylists('vallenato clásico');
    check(lists.isNotEmpty, 'buscar listas: ${lists.length}');
  });

  if (results.isNotEmpty) {
    final first = results.first;
    await step('relacionados', () async {
      final r = await repo.related(first.id);
      check(r.isNotEmpty, 'relacionados de "${first.title}" (Iniciar radio): ${r.length}');
    });
    await step('reproducción automática', () async {
      final r = await recommender.similarTo(first, max: 10);
      check(r.isNotEmpty, 'música parecida para la reproducción automática: ${r.length}');
    });
  }

  if (results.isNotEmpty) {
    await step('extraer audio', () async {
      // Lo que hace el reproductor: yt-dlp da el enlace del audio y se piden sus primeros bytes.
      final ResolvedStream stream;
      try {
        (stream, _) = await repo.resolve(results.first.id);
      } catch (e) {
        if (!isIpBlock(e)) rethrow;
        _log('AVISO extraer audio: YouTube bloqueó la IP de este servidor (${e is YtDlpException ? e.message : e}). No es un fallo de la app.');
        return;
      }
      final http = HttpClient();
      try {
        final req = await http.getUrl(Uri.parse(stream.url));
        stream.headers.forEach(req.headers.set);
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-65535');
        final res = await req.close().timeout(const Duration(seconds: 30));
        var bytes = 0;
        await for (final chunk in res.timeout(const Duration(seconds: 30))) {
          bytes += chunk.length;
          if (bytes >= 65536) break;
        }
        check((res.statusCode == 200 || res.statusCode == 206) && bytes > 10000,
            'extraer audio de "${results.first.title}": ${stream.ext}/${stream.codec}, HTTP ${res.statusCode}, $bytes bytes');
      } finally {
        http.close(force: true);
      }
    });
  }

  await step('actualizar yt-dlp', () async {
    final r = await repo.updateYtDlp();
    check(true, 'actualizar yt-dlp: "$r"');
  });
  await step('yt-dlp después de actualizar', () async {
    final r = await repo.search('audioslave like a stone');
    check(r.isNotEmpty, 'buscar después de actualizar yt-dlp: ${r.length} resultados');
  });

  if (!_ciOnly && results.isNotEmpty) {
    final first = results.first;
    await step('reproducir', () async {
      unawaited(h.playTracks([first], 0));
      final ok = await sounds(const Duration(seconds: 90));
      await h.pause();
      check(ok, 'suena un video de YouTube');
    });

    await step('Iniciar radio', () async {
      unawaited(h.startRadio(first, name: first.title));
      final ok = await sounds(const Duration(seconds: 90));
      await h.pause();
      // La radio llena la cola con relacionados poco después de empezar a sonar.
      final end = DateTime.now().add(const Duration(seconds: 60));
      while (h.tracks.length < 2 && DateTime.now().isBefore(end)) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      await h.pause();
      check(ok && h.tracks.length > 1, 'Iniciar radio: suena y la cola tiene ${h.tracks.length} canciones');
    });

    await step('descargar', () async {
      // Descarga real a Música/BunkerAudio (FFmpeg, etiquetas y carátula) y se borra enseguida.
      final short = (await repo.search('nirvana about a girl')).firstOrNull ?? first;
      final d = await repo.ytdlp.download(short.id, title: 'Prueba BunkerAudio', artist: 'Prueba');
      final exists = await repo.ytdlp.fileExists(d.uri);
      check(exists && d.size > 100000, 'descargar: ${d.ext}, ${(d.size / 1048576).toStringAsFixed(1)} MB');
      final deleted = await repo.ytdlp.deleteFile(d.uri);
      _log('descarga de prueba borrada: $deleted');
    });

    await step('letra', () async {
      final song = (await repo.search('Audioslave Like a Stone')).first;
      sw.reset();
      final l = await lyrics.get(song);
      check(l.hasText, 'letra de "${song.title}": ${l.status.name}, ${l.lines.length} líneas');
    });

    await step('carátulas', () async {
      final url = await coverFinder.searchOnlineForTest('Smells Like Teen Spirit', 'Nirvana');
      check(url != null, 'carátula en internet (Deezer/iTunes): ${url != null}');
    });

    await step('radio', () async {
      final stations = await radioApi.top('MX');
      check(stations.isNotEmpty, 'emisoras de radio: ${stations.length}');
      if (stations.isEmpty) return;
      sw.reset();
      unawaited(h.playRadio(stations, 0, skipBroken: true));
      final ok = await sounds(const Duration(seconds: 45));
      await h.pause();
      check(ok, 'suena una emisora de radio');
    });

    final local = lib.localSongs.where((t) => !t.isLongMix).toList();
    if (local.isNotEmpty) {
      await step('música del celular', () async {
        unawaited(h.playTracks(local, 3 % local.length));
        final ok = await sounds(const Duration(seconds: 15));
        await h.pause();
        check(ok, 'suena una canción del celular');
      });
    } else {
      _log('(sin permiso o sin música del celular: no se prueba)');
    }
    await h.stop();
  }

  _log('FIN fallas=$fails');
  // En CI el flujo lee esta línea; además se cierra para no dejar procesos.
  if (_ciOnly) exit(fails == 0 ? 0 : 1);
}
