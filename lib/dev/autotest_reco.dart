// Prueba automática con capturas (solo con --dart-define=DIAG=reco): búsqueda por pestañas
// y por páginas, artista, álbum, "Iniciar radio", reproducción automática, "Para ti" y la
// ubicación limpia de las emisoras. Señales "DRF2 CAPTURA" / "DRF2 FIN" para el PC.
// La base de datos del usuario la respalda y restaura el PC.
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../data/library/library_repository.dart';
import '../data/radio/radio_browser.dart';
import '../data/recommendations/recommender.dart';
import '../data/youtube/youtube_repository.dart';
import '../features/now_playing/queue_sheet.dart';
import '../features/search/search_screen.dart';
import '../player/dr_audio_handler.dart';

const recoTestEnabled = String.fromEnvironment('DIAG') == 'reco';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<Duration?> _waitSound(DrAudioHandler h, int before, {int seconds = 60}) async {
  try {
    final l = await h.startTimings.firstWhere((l) => l.length > before).timeout(Duration(seconds: seconds));
    return l.first.elapsed;
  } on TimeoutException {
    return null;
  }
}

Future<void> runRecoTest(DrAudioHandler h, YoutubeRepository yt, LibraryRepository lib, Recommender rec,
    RadioBrowser radio) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(5000);
  _log('INICIO');
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    debugPrint('DRERR ${d.exceptionAsString()} | ${d.stack.toString().split('\n').take(8).join(' / ')}');
    prevOnError?.call(d);
  };
  try {
    // ------------------------------------------------------------ búsqueda por páginas
    var sw = Stopwatch()..start();
    final p0 = await yt.searchPage('Pink Floyd', 0);
    final p1 = await yt.searchPage('Pink Floyd', 1);
    final p2 = await yt.searchPage('Pink Floyd', 2);
    final ids = {...p0, ...p1, ...p2}.map((t) => t.id).toSet();
    final songs = [...p0, ...p1, ...p2].where((t) => !t.isLong).map((t) => t.id).toSet();
    check(ids.length >= 55, '3 páginas: ${ids.length} distintos, ${songs.length} canciones en ${sw.elapsedMilliseconds} ms');
    sw = Stopwatch()..start();
    final artists = await yt.searchArtists('Pink Floyd');
    check(artists.isNotEmpty && artists.first.name == 'Pink Floyd',
        'artistas: ${artists.length} en ${sw.elapsedMilliseconds} ms, 1º "${artists.firstOrNull?.name}" '
        '${artists.firstOrNull?.followersText}');
    sw = Stopwatch()..start();
    final lists = await yt.searchPlaylists('Pink Floyd');
    check(lists.length >= 5, 'listas: ${lists.length} en ${sw.elapsedMilliseconds} ms');
    sw = Stopwatch()..start();
    final albums = await yt.artistAlbums(artists.first.id);
    check(albums.length >= 5, 'álbumes: ${albums.length} en ${sw.elapsedMilliseconds} ms (${albums.take(3).map((a) => a.title).join(' | ')})');
    final dsotm = albums.where((a) => a.title.contains('Dark Side')).firstOrNull ?? albums.first;
    sw = Stopwatch()..start();
    final albumTracks = await yt.playlistTracks(dsotm);
    check(albumTracks.isNotEmpty && albumTracks.every((t) => t.album != null),
        'álbum "${dsotm.title}": ${albumTracks.length} canciones en ${sw.elapsedMilliseconds} ms, álbum="${albumTracks.firstOrNull?.album}"');

    // Pantalla de búsqueda: canciones, scroll infinito y pestañas (las capturas las toma el PC).
    appRouter.go('/buscar?q=${Uri.encodeQueryComponent('Pink Floyd')}');
    await _capture('buscar_canciones', waitMs: 14000);
    // El PC no puede deslizar (HyperOS bloquea los toques por adb): se desplaza desde aquí.
    await _scrollSearch();
    await _capture('buscar_mas', waitMs: 9000);
    await _tab(1);
    await _capture('buscar_artistas', waitMs: 9000);
    await _tab(2);
    await _capture('buscar_listas', waitMs: 9000);
    await _tab(3);
    await _capture('buscar_albumes', waitMs: 12000);
    unawaited(appRouter.push(Uri(path: '/buscar/artista/${artists.first.id}', queryParameters: {
      'nombre': artists.first.name,
      'foto': ?artists.first.thumbnail,
      'seg': '${artists.first.followers}',
    }).toString()));
    await _capture('artista', waitMs: 12000);
    if (appRouter.canPop()) appRouter.pop();
    unawaited(appRouter.push(Uri(path: '/buscar/lista/${dsotm.id}', queryParameters: {'titulo': dsotm.title, 'album': '1'})
        .toString()));
    await _capture('album', waitMs: 9000);
    if (appRouter.canPop()) appRouter.pop();

    // ------------------------------------------------------------ parecidas
    final seed = p0.where((t) => !t.isLong).first;
    sw = Stopwatch()..start();
    final similar = await rec.similarTo(seed);
    final heard = await lib.heardSince(DateTime.now().subtract(Recommender.recentWindow));
    check(similar.length >= 10, 'parecidas a "${seed.title}": ${similar.length} en ${sw.elapsedMilliseconds} ms');
    check(similar.every((t) => !heard.ids.contains(t.id) && !t.isLong), 'sin escuchadas hace poco ni videos largos');
    _log('ejemplos: ${similar.take(5).map((t) => '${t.artist} - ${t.title}').join(' | ')}');

    // ------------------------------------------------------------ Iniciar radio (canción)
    var before = h.startTimings.value.length;
    await h.setRepeatMode(AudioServiceRepeatMode.none);
    unawaited(h.startRadio(seed, name: 'Radio de ${seed.title}'));
    check(await _waitSound(h, before) != null, 'radio: suena la primera');
    for (var i = 0; i < 30 && h.tracks.length < 6; i++) {
      await _wait(1000);
    }
    check(h.tracks.length >= 6, 'radio: la cola se llenó sola con ${h.tracks.length - 1} parecidas');
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('radio_cancion');
    if (appRouter.canPop()) appRouter.pop();

    // ------------------------------------------------------------ reproducción automática
    // Una sola canción: al acercarse al final deben añadirse parecidas y seguir sola.
    final single = p0.where((t) => !t.isLong).skip(1).first;
    before = h.startTimings.value.length;
    await h.playTracks([single], 0);
    check(await _waitSound(h, before) != null, 'automática: suena la canción sola');
    for (var i = 0; i < 30 && h.tracks.length < 2; i++) {
      await _wait(1000);
    }
    check(h.tracks.length > 1 && h.autoFrom == 1,
        'automática: ${h.tracks.length - 1} parecidas añadidas al llegar a la última');
    // Saltar al final de la canción: debe pasar sola a la siguiente parecida.
    final d = h.mediaItem.value?.duration;
    if (d != null) {
      before = h.startTimings.value.length;
      await h.seek(d - const Duration(seconds: 3));
      final t = await _waitSound(h, before);
      check(t != null && h.index == 1, 'automática: pasó sola a "${h.current?.title}" (${t?.inMilliseconds} ms)');
    }
    _log('NOTIFICACION');
    await _wait(4000);
    unawaited(appRouter.push('/reproduciendo'));
    await _wait(1500);
    unawaited(showQueueSheet(rootNavigatorKey.currentContext!));
    await _capture('cola_automatica', waitMs: 3000);
    while (appRouter.canPop()) {
      appRouter.pop();
      await _wait(300);
    }
    await h.pause();

    // ------------------------------------------------------------ Para ti
    sw = Stopwatch()..start();
    final fy = await rec.forYou(force: true);
    check(fy != null && fy.tracks.length >= 10,
        'Para ti: ${fy?.tracks.length} canciones en ${sw.elapsedMilliseconds} ms, según ${fy?.basedOn.join(', ')}');
    check(fy == null || fy.tracks.every((t) => !heard.ids.contains(t.id)), 'Para ti sin escuchadas hace poco');
    appRouter.go('/');
    await _capture('inicio_para_ti', waitMs: 4000);

    // ------------------------------------------------------------ ubicación de emisoras
    final r = await radio.random(count: 40);
    final withPlace = r.where((s) => s.place != null).toList();
    _log('emisoras: ${r.take(6).map((s) => '${s.shortName}: ${s.details(withPlace: true)}').join(' || ')}');
    final dirty = r.where((s) => s.genres.any((g) => RegExp(r'^[a-z]{2}$', caseSensitive: false).hasMatch(g.trim()))).length;
    check(withPlace.isNotEmpty && dirty == 0, 'ubicación: ${withPlace.length} con país, $dirty con códigos en géneros');
    before = h.startTimings.value.length;
    await h.playRadio(r, 0, skipBroken: true);
    await _waitSound(h, before, seconds: 40);
    await _wait(3000);
    unawaited(appRouter.push('/reproduciendo'));
    await _capture('emisora_ubicacion');
    if (appRouter.canPop()) appRouter.pop();
    appRouter.go('/radio');
    await _capture('radio');
    await h.pause();
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}

/// Desliza la lista de canciones hasta el final (como haría el dedo).
/// Elemento de la pantalla de búsqueda (las otras pestañas de abajo siguen en el árbol).
Element? _searchElement() {
  final ctx = rootNavigatorKey.currentContext;
  if (ctx == null) return null;
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    if (e.widget is SearchScreen) {
      found = e;
      return;
    }
    e.visitChildren(visit);
  }

  (ctx as Element).visitChildren(visit);
  return found;
}

Future<void> _scrollSearch() async {
  for (var i = 0; i < 6; i++) {
    final root = _searchElement();
    if (root == null) return;
    ScrollableState? found;
    void visit(Element e) {
      if (found != null) return;
      if (e is StatefulElement && e.state is ScrollableState) {
        final s = e.state as ScrollableState;
        if (s.axisDirection == AxisDirection.down && s.position.maxScrollExtent > 0) {
          found = s;
          return;
        }
      }
      e.visitChildren(visit);
    }

    root.visitChildren(visit);
    final s = found;
    if (s == null) return;
    await s.position.animateTo(s.position.maxScrollExtent, duration: const Duration(milliseconds: 600), curve: Curves.easeOut);
    await _wait(2500);
  }
}

/// Cambia de pestaña en la búsqueda.
Future<void> _tab(int i) async {
  final root = _searchElement();
  if (root == null) return;
  TabController? c;
  void visit(Element e) {
    if (c != null) return;
    final w = e.widget;
    if (w is TabBar && w.controller != null) {
      c = w.controller;
      return;
    }
    e.visitChildren(visit);
  }

  root.visitChildren(visit);
  c?.animateTo(i);
  await _wait(400);
}
