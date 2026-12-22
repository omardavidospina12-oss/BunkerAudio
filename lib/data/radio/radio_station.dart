import '../../l10n/l10n.dart';
import '../models/track.dart';
import 'world.dart';

/// Emisora de Radio Browser (radio-browser.info).
class RadioStation {
  const RadioStation({
    required this.uuid,
    required this.name,
    required this.url,
    this.favicon,
    this.country,
    this.countryCode,
    this.state,
    this.tags = const [],
    this.codec,
    this.bitrate,
    this.clicks = 0,
    this.lat,
    this.lon,
  });

  final String uuid;
  final String name;
  final String url;
  final String? favicon;
  final String? country;
  final String? countryCode;

  /// Región o ciudad (solo al venir de internet): sirve para limpiar las etiquetas.
  final String? state;
  final List<String> tags;
  final String? codec;
  final int? bitrate;

  /// Popularidad en Radio Browser (solo para ordenar; no se guarda).
  final int clicks;

  /// Ubicación en grados (solo al venir de internet; para el globo).
  final double? lat;
  final double? lon;

  /// Nombre corto: muchas emisoras traen frecuencias, siglas y ciudades en el nombre.
  String get shortName {
    var n = name.trim();
    for (final sep in [' - ', ' | ', ' – ', ' / ']) {
      final i = n.indexOf(sep);
      if (i >= 4) n = n.substring(0, i);
    }
    if (n.length > 40) {
      final i = n.indexOf(' (');
      if (i >= 4) n = n.substring(0, i);
    }
    return n.trim();
  }

  /// "🇨🇴 Colombia" (país en el idioma de la app, con bandera), o null si no se sabe.
  String? get place {
    final code = countryCode?.toUpperCase();
    if (code == null || code.length != 2) return country == null ? null : countryName(null, country!);
    return '${flagOf(code)} ${countryName(code, country ?? code)}';
  }

  /// Géneros: las etiquetas sin lugares (Radio Browser mezcla países, códigos,
  /// continentes y ciudades con los géneros: "chile, cl, south-america").
  List<String> get genres {
    final own = {
      if (country != null) placeKey(country!),
      if (countryCode != null) placeKey(countryName(countryCode, countryCode!)),
      if (state != null && state!.trim().isNotEmpty) placeKey(state!),
    };
    final seen = <String>{};
    return [
      for (final t in tags)
        if (_isGenre(placeKey(t), own) && seen.add(placeKey(t))) t,
    ];
  }

  static bool _isGenre(String k, Set<String> own) {
    if (k.length < 2 || placeWords.contains(k)) return false;
    // Códigos sueltos ("cl", "co") y la propia ciudad o región ("bogota", "bogota d.c.").
    if (RegExp(r'^[a-z]{2}$').hasMatch(k)) return false;
    for (final o in own) {
      if (o.isNotEmpty && (k == o || o.startsWith('$k ') || k.startsWith('$o '))) return false;
    }
    return true;
  }

  /// "Salsa, Vallenato · AAC+ 64 kbps"; con [withPlace], primero "🇨🇴 Colombia".
  String details({bool withPlace = false}) {
    final g = genres;
    final parts = <String>[
      if (withPlace && place != null) place!,
      if (g.isNotEmpty) g.take(3).map(_cap).join(', '),
      if (codec != null && codec!.isNotEmpty && codec != 'UNKNOWN')
        [codec!, if (bitrate != null && bitrate! > 0) '$bitrate kbps'].join(' '),
    ];
    return parts.join(' · ');
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  factory RadioStation.fromApi(Map<String, dynamic> j) => RadioStation(
        uuid: j['stationuuid'] as String,
        name: ((j['name'] as String?) ?? '').trim(),
        url: ((j['url_resolved'] as String?)?.isNotEmpty ?? false) ? j['url_resolved'] as String : j['url'] as String,
        favicon: (j['favicon'] as String?)?.isEmpty ?? true ? null : j['favicon'] as String,
        country: (j['country'] as String?)?.isEmpty ?? true ? null : j['country'] as String,
        countryCode: (j['countrycode'] as String?)?.isEmpty ?? true ? null : j['countrycode'] as String,
        state: (j['state'] as String?)?.isEmpty ?? true ? null : j['state'] as String,
        tags: ((j['tags'] as String?) ?? '').split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList(),
        codec: j['codec'] as String?,
        bitrate: (j['bitrate'] as num?)?.toInt(),
        clicks: (j['clickcount'] as num?)?.toInt() ?? 0,
        lat: _deg(j['geo_lat']),
        lon: _deg(j['geo_long']),
      );

  static double? _deg(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);

  Map<String, Object?> toRow() => {
        'uuid': uuid,
        'name': name,
        'url': url,
        'favicon': favicon,
        'country': country,
        'country_code': countryCode,
        'tags': tags.join(','),
        'codec': codec,
        'bitrate': bitrate,
      };

  factory RadioStation.fromRow(Map<String, Object?> r) => RadioStation(
        uuid: r['uuid'] as String,
        name: r['name'] as String,
        url: r['url'] as String,
        favicon: r['favicon'] as String?,
        country: r['country'] as String?,
        countryCode: r['country_code'] as String?,
        tags: ((r['tags'] as String?) ?? '').split(',').where((t) => t.isNotEmpty).toList(),
        codec: r['codec'] as String?,
        bitrate: r['bitrate'] as int?,
      );

  /// Como "canción" para el reproductor y la notificación.
  Track toTrack() => Track(
        id: '${Track.radioPrefix}$uuid',
        title: shortName,
        artist: [l10n.radioLive, ?(country == null ? null : countryName(countryCode, country!))].join(' · '),
        artUri: favicon,
      );

  @override
  bool operator ==(Object other) => other is RadioStation && other.uuid == uuid;

  @override
  int get hashCode => uuid.hashCode;
}

/// País de Radio Browser.
class RadioCountry {
  const RadioCountry(this.code, this.apiName, this.stations);
  final String code;

  /// Nombre que manda Radio Browser (en inglés); se usa si Android no conoce el país.
  final String apiName;

  /// Nombre en el idioma actual de la app (se calcula al mostrarlo: cambia con el idioma).
  String get name => countryName(code, apiName);
  final int stations;

  String get continent => continentOf(code);
}

/// Bandera a partir del código ISO ("CO" → 🇨🇴).
String flagOf(String code) => code.length != 2
    ? '🌐'
    : String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));

/// Nombre del país en el idioma de la app (Radio Browser los da en inglés).
String countryName(String? code, String fallback) {
  final c = code?.toUpperCase();
  final lang = l10n.localeName;
  return (lang == 'es' ? _es[c] : null) ?? androidCountryNames[lang]?[c] ?? fallback;
}

const _es = {
  'CO': 'Colombia', 'MX': 'México', 'AR': 'Argentina', 'CL': 'Chile', 'PE': 'Perú', 'EC': 'Ecuador',
  'VE': 'Venezuela', 'BO': 'Bolivia', 'PY': 'Paraguay', 'UY': 'Uruguay', 'BR': 'Brasil', 'PA': 'Panamá',
  'CR': 'Costa Rica', 'NI': 'Nicaragua', 'HN': 'Honduras', 'SV': 'El Salvador', 'GT': 'Guatemala',
  'CU': 'Cuba', 'DO': 'República Dominicana', 'PR': 'Puerto Rico', 'ES': 'España', 'US': 'Estados Unidos',
  'CA': 'Canadá', 'GB': 'Reino Unido', 'IE': 'Irlanda', 'FR': 'Francia', 'DE': 'Alemania', 'IT': 'Italia',
  'PT': 'Portugal', 'NL': 'Países Bajos', 'BE': 'Bélgica', 'CH': 'Suiza', 'AT': 'Austria', 'SE': 'Suecia',
  'NO': 'Noruega', 'DK': 'Dinamarca', 'FI': 'Finlandia', 'PL': 'Polonia', 'GR': 'Grecia', 'TR': 'Turquía',
  'RU': 'Rusia', 'UA': 'Ucrania', 'JP': 'Japón', 'CN': 'China', 'KR': 'Corea del Sur', 'IN': 'India',
  'AU': 'Australia', 'NZ': 'Nueva Zelanda', 'ZA': 'Sudáfrica', 'EG': 'Egipto', 'MA': 'Marruecos',
  'NG': 'Nigeria', 'JM': 'Jamaica', 'HT': 'Haití', 'TT': 'Trinidad y Tobago', 'CZ': 'Chequia',
  'HU': 'Hungría', 'RO': 'Rumania', 'IL': 'Israel', 'SA': 'Arabia Saudita', 'AE': 'Emiratos Árabes Unidos',
  'PH': 'Filipinas', 'ID': 'Indonesia', 'TH': 'Tailandia', 'VN': 'Vietnam', 'MY': 'Malasia',
};
