import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Idiomas de la app. El español es el principal y el respaldo.
const supportedLanguages = ['es', 'en', 'pt'];

/// Idioma a usar: el elegido en Ajustes o, con "Idioma del celular", el del sistema si
/// está traducido (si no, español).
Locale resolveLocale(String setting, List<Locale>? system) {
  if (supportedLanguages.contains(setting)) return Locale(setting);
  for (final l in system ?? const <Locale>[]) {
    if (supportedLanguages.contains(l.languageCode)) return Locale(l.languageCode);
  }
  return const Locale('es');
}

/// Textos del idioma actual fuera de los widgets (notificaciones, errores, reproductor).
/// Lo actualiza la app al arrancar y al cambiar de idioma.
AppLocalizations l10n = lookupAppLocalizations(const Locale('es'));

extension L10nContext on BuildContext {
  /// Textos traducidos: `context.l10n.miTexto`.
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Valor interno de las canciones sin artista (se guarda así en la base; no se traduce).
const unknownArtist = 'Artista desconocido';

/// Artista para mostrar: "Artista desconocido" sale en el idioma de la app.
String artistLabel(String artist) => artist == unknownArtist ? l10n.commonUnknownArtist : artist;
