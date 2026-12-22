import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';
import '../../system/system_channel.dart';

/// Continentes para "Explorar el mundo", en el orden en que se muestran.
/// Radio Browser no dice el continente: se deduce del código ISO del país.
const continents = [
  'Sudamérica',
  'Centroamérica y el Caribe',
  'Norteamérica',
  'Europa',
  'África',
  'Asia',
  'Oceanía',
];

const _byContinent = {
  'Sudamérica': 'AR BO BR CL CO EC FK GF GY PE PY SR UY VE',
  'Centroamérica y el Caribe': 'AG AI AW BB BL BQ BS BZ CR CU CW DM DO GD GP GT HN HT JM KN KY LC MF MQ MS NI '
      'PA PR SV SX TC TT VC VG VI',
  'Norteamérica': 'BM CA GL MX PM US',
  'Europa': 'AD AL AT AX BA BE BG BY CH CY CZ DE DK EE ES FI FO FR GB GG GI GR HR HU IE IM IS IT JE LI LT LU LV '
      'MC MD ME MK MT NL NO PL PT RO RS RU SE SI SJ SK SM UA VA XK',
  'África': 'AO BF BI BJ BW CD CF CG CI CM CV DJ DZ EG EH ER ET GA GH GM GN GQ GW KE KM LR LS LY MA MG ML MR '
      'MU MW MZ NA NE NG RE RW SC SD SH SL SN SO SS ST SZ TD TG TN TZ UG YT ZA ZM ZW',
  'Asia': 'AE AF AM AZ BD BH BN BT CN GE HK ID IL IN IQ IR JO JP KG KH KP KR KW KZ LA LB LK MM MN MO MV MY NP '
      'OM PH PK PS QA SA SG SY TH TJ TL TM TR TW UZ VN YE',
  'Oceanía': 'AS AU CK FJ FM GU KI MH MP NC NF NR NU NZ PF PG PN PW SB TK TO TV VU WF WS',
};

final Map<String, String> _continentOf = {
  for (final e in _byContinent.entries)
    for (final code in e.value.split(' ')) code: e.key,
};

/// Continente de un país ("CO" → "Sudamérica"); "Otros" si no se conoce.
String continentOf(String code) => _continentOf[code.toUpperCase()] ?? 'Otros';

/// Nombre del continente en el idioma de la app (el valor de [continents] es el id).
String continentLabel(String continent) => switch (continent) {
      'Sudamérica' => l10n.worldContinentSouthAmerica,
      'Centroamérica y el Caribe' => l10n.worldContinentCentralAmerica,
      'Norteamérica' => l10n.worldContinentNorthAmerica,
      'Europa' => l10n.worldContinentEurope,
      'África' => l10n.worldContinentAfrica,
      'Asia' => l10n.worldContinentAsia,
      'Oceanía' => l10n.worldContinentOceania,
      'Otros' => l10n.worldContinentOther,
      _ => continent,
    };

/// Nombres que da Android para todos los países conocidos, por idioma de la app ("es" → "CO" → "Colombia").
final Map<String, Map<String, String>> androidCountryNames = {};

/// Nombres de países en minúsculas y sin tildes (español e inglés): para quitar
/// de las etiquetas de las emisoras los que son lugares y no géneros.
final Set<String> placeWords = {
  // Continentes y regiones, como los escriben en Radio Browser.
  'america', 'americas', 'south america', 'north america', 'central america', 'latin america',
  'latinoamerica', 'sudamerica', 'suramerica', 'norteamerica', 'centroamerica', 'europe', 'europa',
  'africa', 'asia', 'oceania', 'middle east', 'world', 'international', 'internacional', 'worldwide',
  'usa', 'uk', 'u.s.a.', 'united states of america',
};

/// Minúsculas, sin tildes y con guiones como espacios ("South-America" → "south america").
String placeKey(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[_-]'), ' ')
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Se llama una vez al arrancar: así toda la app muestra los países en su idioma
/// (se cargan todos los idiomas de la app, por si se cambia en Ajustes).
Future<void> loadCountryNames() async {
  final codes = _continentOf.keys.toList();
  for (final c in codes) {
    placeWords.add(c.toLowerCase());
  }
  try {
    for (final lang in supportedLanguages) {
      final names = await SystemChannel.countryNames(codes, lang: lang);
      androidCountryNames[lang] = names;
      placeWords.addAll(names.values.map(placeKey));
    }
  } catch (e) {
    debugPrint('DRRADIO nombres de países: $e');
  }
}
