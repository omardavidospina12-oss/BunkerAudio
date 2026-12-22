// Prueba de hojas y diálogos (solo con --dart-define=DIAG=hojas): abre cada uno desde dentro
// de una pestaña (como lo hace el usuario), con letra al 130 % y con el celular acostado, y
// revisa que no haya "overflow", que se abran en el navegador raíz y que el mini reproductor
// no los tape (un toque en la parte de abajo de la hoja le llega a la hoja).
// La base de datos y los ajustes del usuario los respalda y restaura el PC.
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../app/test_hooks.dart';
import '../core/app_settings.dart';
import '../core/backgrounds.dart';
import '../data/library/library_repository.dart';
import '../data/models/track.dart';
import '../data/updates/update_checker.dart';
import '../features/lyrics/lyrics_common.dart';
import '../features/lyrics/manual_lyrics.dart';
import '../features/now_playing/queue_sheet.dart';
import '../features/now_playing/sleep_timer.dart';
import '../features/radio/radio_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/update_dialog.dart';
import '../player/dr_audio_handler.dart';
import '../player/player_providers.dart';
import '../widgets/legal_notice.dart';
import '../widgets/playlist_picker.dart';
import '../widgets/radio_actions.dart';
import '../widgets/track_tile.dart';

const sheetsTestEnabled = String.fromEnvironment('DIAG') == 'hojas';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(350);
  }
}

/// Recorre el árbol de widgets.
void _visit(void Function(Element) f) {
  void walk(Element e) {
    f(e);
    e.visitChildren(walk);
  }

  (rootNavigatorKey.currentContext as Element?)?.visitChildren(walk);
}

/// Un contexto DENTRO de la pestaña actual (no el raíz): ahí es donde fallaba.
BuildContext? _tabContext() {
  BuildContext? found;
  final root = rootNavigatorKey.currentState;
  _visit((e) {
    if (e.widget is Scaffold && Navigator.maybeOf(e) != null && Navigator.maybeOf(e) != root) found = e;
  });
  return found;
}

WidgetRef? _anyRef() {
  WidgetRef? found;
  _visit((e) {
    if (found == null && e is WidgetRef) found = e as WidgetRef;
  });
  return found;
}

/// La hoja o la tarjeta del diálogo abierto encima de todo (en un diálogo, la caja del
/// widget Dialog ocupa toda la pantalla: lo que se ve y se toca es su Material).
Element? _modal() {
  Element? found;
  _visit((e) {
    if (e.widget is BottomSheet || e.widget is Dialog) found = e;
  });
  if (found?.widget is Dialog) {
    Element? card;
    void inner(Element e) {
      if (card != null) return;
      if (e.widget is Material) {
        card = e;
        return;
      }
      e.visitChildren(inner);
    }

    found!.visitChildren(inner);
    return card ?? found;
  }
  return found;
}

bool _hits(RenderObject target, Offset p) {
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  final r = HitTestResult();
  GestureBinding.instance.hitTestInView(r, p, view.viewId);
  return r.path.any((entry) => entry.target == target);
}

Future<void> runSheetsTest(DrAudioHandler h, LibraryRepository lib) async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  final overflows = <String>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (d) {
    final msg = d.exceptionAsString();
    if (msg.contains('overflowed')) overflows.add(msg.split('\n').first);
    prevOnError?.call(d);
  };

  await _wait(7000);
  _log('INICIO');
  final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!, listen: false);
  final bgBefore = container.read(appSettingsProvider).background;
  try {
    // Una canción del celular (sin internet) para que se vea el mini reproductor.
    final song = lib.localSongs.firstOrNull;
    if (song != null) {
      await h.playTracks([song], 0);
      await _wait(2500);
      await h.pause();
    }
    final t = song ?? const Track(id: 'drtest:hoja', title: 'Prueba', artist: 'Prueba');
    final update = UpdateAvailable(
      AppRelease(
        version: '9.9.9',
        title: 'v9.9.9',
        notes: List.filled(12, 'Novedad de prueba con un texto largo para ver si cabe.').join('\n'),
        pageUrl: 'https://example.org',
        apkUrl: 'https://example.org/app.apk',
      ),
      '1.0.0',
    );

    final cases = <(String, String, Future<void> Function(BuildContext, WidgetRef))>[
      ('/ajustes', 'fondo', (c, r) => showBackgroundPicker(c)),
      ('/ajustes', 'idioma', (c, r) => showLanguagePicker(c, r)),
      ('/biblioteca', 'temporizador', (c, r) => showSleepTimerSheet(c, r)),
      ('/biblioteca', 'menu_cancion', (c, r) => showTrackMenu(c, r, t)),
      ('/biblioteca', 'anadir_a_lista', (c, r) => showPlaylistPicker(c, r, [t])),
      ('/biblioteca', 'genero', (c, r) => showGenrePicker(c, r, t)),
      ('/biblioteca', 'crear_lista', (c, r) => promptName(c, title: 'Nueva lista')),
      ('/biblioteca', 'confirmar', (c, r) => confirm(c, title: 'Borrar', text: 'Texto de prueba')),
      ('/biblioteca', 'cola', (c, r) => showQueueSheet(c)),
      ('/biblioteca', 'sincronia_letra', (c, r) => showSyncSheet(c, r, t)),
      ('/biblioteca', 'buscar_letra', (c, r) => showManualLyricsSearch(c, r, t)),
      ('/buscar', 'menu_artista', (c, r) => showArtistMenu(c, r, 'Juanes')),
      ('/radio', 'paises', (c, r) => showCountryPicker(c, r)),
      ('/ajustes', 'actualizacion', (c, r) => showUpdateDialog(c, update)),
      ('/ajustes', 'aviso_legal', (c, r) => showLegalDialog(c, () {})),
    ];

    for (final (orientation, scale) in [('vertical', 1.3), ('acostado', 1.0), ('acostado', 1.3)]) {
      await SystemChrome.setPreferredOrientations(orientation == 'acostado'
          ? [DeviceOrientation.landscapeLeft]
          : [DeviceOrientation.portraitUp]);
      debugTextScale.value = scale;
      await _wait(2500);
      final tag = '$orientation ${(scale * 100).round()} %';
      // Las pantallas, sin hojas: que nada se desborde.
      for (final route in ['/', '/buscar', '/radio', '/radio/mundo', '/biblioteca', '/biblioteca/celular', '/ajustes']) {
        appRouter.go(route);
        overflows.clear();
        await _wait(2200);
        check(overflows.isEmpty, '$tag pantalla $route${overflows.isEmpty ? '' : ': OVERFLOW ${overflows.toSet().join(' / ')}'}');
        if (overflows.isNotEmpty) {
          _log('CAPTURA ${tag.replaceAll(' ', '_').replaceAll('%', '')}_pantalla${route.replaceAll('/', '_')}');
          await _wait(2500);
        }
        await _wait(300);
      }
      overflows.clear();
      unawaited(appRouter.push('/reproduciendo'));
      await _wait(2500);
      check(overflows.isEmpty, '$tag pantalla Reproduciendo${overflows.isEmpty ? '' : ': OVERFLOW ${overflows.toSet().join(' / ')}'}');
      if (overflows.isNotEmpty || orientation == 'acostado') {
        _log('CAPTURA ${tag.replaceAll(' ', '_').replaceAll('%', '')}_pantalla_reproduciendo');
        await _wait(2500);
      }
      await _popAll();
      for (final (route, name, open) in cases) {
        appRouter.go(route);
        await _wait(1200);
        overflows.clear();
        final ctx = _tabContext(), ref = _anyRef();
        if (ctx == null || ref == null) {
          check(false, '$tag $name: no hay contexto de pestaña');
          continue;
        }
        // ignore: use_build_context_synchronously
        unawaited(open(ctx, ref).catchError((Object e) => _log('error al abrir $name: $e')));
        await _wait(1600);
        final m = _modal();
        if (m == null) {
          check(false, '$tag $name: no se abrió');
          continue;
        }
        final onRoot = Navigator.of(m) == rootNavigatorKey.currentState;
        final box = m.findRenderObject()! as RenderBox;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        final screen = MediaQuery.sizeOf(rootNavigatorKey.currentContext!); // ignore: use_build_context_synchronously
        final bottom = Offset(rect.center.dx, (rect.bottom - 12).clamp(0, screen.height - 12));
        final reachable = _hits(box, bottom) && _hits(box, rect.center);
        final inside = rect.top >= -1 && rect.bottom <= screen.height + 1;
        check(onRoot && reachable && inside && overflows.isEmpty,
            '$tag $name: raíz=$onRoot, toque abajo llega=$reachable, dentro de pantalla=$inside'
            '${overflows.isEmpty ? '' : ', OVERFLOW: ${overflows.toSet().join(' / ')}'}');
        if (name == 'fondo' && orientation == 'vertical') _log('CAPTURA vertical_130_fondo_ok');
        if (!onRoot || !reachable || overflows.isNotEmpty) _log('CAPTURA ${tag.replaceAll(' ', '_').replaceAll('%', '')}_$name');
        await _wait(1500);

        // Tocar "Negro" en la hoja de fondos: se aplica y queda guardado.
        if (name == 'fondo') {
          final label = NowPlayingBackground.all.firstWhere((b) => b.id == 'negro').label;
          Element? text;
          _visit((e) {
            final w = e.widget;
            if (w is Text && w.data == label) text = e;
          });
          if (text == null) {
            check(false, '$tag fondo: no aparece "$label"');
          } else {
            await Scrollable.ensureVisible(text!, alignment: .5);
            await _wait(500);
            final tb = text!.findRenderObject()! as RenderBox;
            final p = tb.localToGlobal(tb.size.center(Offset.zero));
            GestureDetector? tap;
            text!.visitAncestorElements((a) {
              if (a.widget is GestureDetector) {
                tap = a.widget as GestureDetector;
                return false;
              }
              return true;
            });
            final reachableTile = _hits(tb, p);
            tap?.onTap?.call();
            await _wait(600);
            final saved = container.read(prefsProvider).getString('settings.background');
            check(reachableTile && container.read(appSettingsProvider).background == 'negro' && saved == 'negro',
                '$tag fondo "Negro": se puede tocar=$reachableTile, aplicado y guardado=$saved');
            container.read(appSettingsProvider.notifier).setBackground(bgBefore);
          }
        }
        await _popAll();
        await _wait(400);
      }
    }
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  debugTextScale.value = null;
  await SystemChrome.setPreferredOrientations([]);
  container.read(appSettingsProvider.notifier).setBackground(bgBefore);
  FlutterError.onError = prevOnError;
  await _popAll();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas (${failures.length}): ${failures.join(' | ')}');
}
