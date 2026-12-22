// Prueba con capturas de los idiomas (solo con --dart-define=DIAG=lang): recorre las pantallas
// principales en inglés y en portugués y vuelve al idioma del celular.
// La base de datos y los ajustes del usuario los respalda y restaura el PC.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/router.dart';
import '../core/app_settings.dart';
import '../l10n/l10n.dart';

const langTestEnabled = String.fromEnvironment('DIAG') == 'lang';

void _log(String m) => debugPrint('DRF2 $m');

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Future<void> _capture(String name, {int waitMs = 2500}) async {
  await _wait(waitMs);
  _log('CAPTURA $name');
  await _wait(1800);
}

Future<void> _popAll() async {
  final nav = rootNavigatorKey.currentState;
  while (nav != null && nav.canPop()) {
    nav.pop();
    await _wait(300);
  }
}

Future<void> runLangTest() async {
  final failures = <String>[];
  void check(bool ok, String what) {
    _log('${ok ? 'OK ' : 'FALLA'} $what');
    if (!ok) failures.add(what);
  }

  await _wait(6000);
  _log('INICIO');
  final container = ProviderScope.containerOf(rootNavigatorKey.currentContext!, listen: false);
  final settings = container.read(appSettingsProvider.notifier);
  final before = container.read(appSettingsProvider).language;
  try {
    check(resolveLocale('system', const [Locale('fr', 'FR')]).languageCode == 'es', 'francés → español de respaldo');
    check(resolveLocale('system', const [Locale('pt', 'BR')]).languageCode == 'pt', 'portugués del celular → portugués');
    check(resolveLocale('en', const [Locale('es', 'CO')]).languageCode == 'en', 'elegido a mano gana al del celular');
    for (final lang in ['en', 'pt']) {
      settings.setLanguage(lang);
      await _wait(1500);
      check(l10n.localeName == lang, 'idioma $lang: ${l10n.commonSongCount(3)} · ${l10n.languageTitle}');
      for (final (route, name) in [
        ('/', 'inicio'),
        ('/buscar', 'buscar'),
        ('/radio', 'radio'),
        ('/biblioteca', 'biblioteca'),
        ('/biblioteca?orden=artist', 'biblioteca_buscar'),
        ('/ajustes', 'ajustes'),
      ]) {
        appRouter.go(route);
        await _capture('${lang}_$name', waitMs: 3000);
      }
      unawaited(appRouter.push('/radio/mundo'));
      await _capture('${lang}_mundo', waitMs: 3500);
      await _popAll();
    }
  } catch (e, st) {
    _log('EXCEPCION $e $st');
    failures.add('$e');
  }
  settings.setLanguage(before);
  await _popAll();
  appRouter.go('/');
  _log(failures.isEmpty ? 'FIN: todo OK' : 'FIN con fallas: ${failures.join(' | ')}');
}
