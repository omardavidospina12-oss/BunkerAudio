import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../l10n/l10n.dart';
import 'radio_browser.dart';
import 'radio_station.dart';

const _deg = math.pi / 180;

/// Un anillo (contorno) de un país, con senos y cosenos ya calculados para proyectar rápido.
class WorldRing {
  WorldRing(this.code, List<double> lonLat) : length = lonLat.length ~/ 2 {
    sinLat = Float64List(length);
    cosLat = Float64List(length);
    sinLon = Float64List(length);
    cosLon = Float64List(length);
    for (var i = 0; i < length; i++) {
      final lon = lonLat[i * 2] * _deg, lat = lonLat[i * 2 + 1] * _deg;
      sinLat[i] = math.sin(lat);
      cosLat[i] = math.cos(lat);
      sinLon[i] = math.sin(lon);
      cosLon[i] = math.cos(lon);
    }
  }

  final String code;
  final int length;
  late final Float64List sinLat, cosLat, sinLon, cosLon;
}

/// Un lugar del globo (una ciudad o zona de ~20 km) con sus emisoras, la más escuchada primero.
class GlobePlace {
  GlobePlace(this.lat, this.lon, this.city, this.countryCode, this.stations)
      : sinLat = math.sin(lat * _deg),
        cosLat = math.cos(lat * _deg),
        sinLon = math.sin(lon * _deg),
        cosLon = math.cos(lon * _deg);

  final double lat, lon;

  /// Ciudad o región (null si las emisoras no lo dicen).
  final String? city;

  /// Ciudad, o el país en español (se calcula al mostrarlo: los nombres que da Android
  /// no están en el isolate donde se agrupan las emisoras).
  String get name => city ?? (countryCode == null ? l10n.globeNoName : countryName(countryCode, countryCode!));
  final String? countryCode;
  final List<RadioStation> stations;
  final double sinLat, cosLat, sinLon, cosLon;

  /// "Bogotá · 🇨🇴 Colombia"
  String get title {
    final code = countryCode;
    if (code == null) return name;
    final country = countryName(code, code);
    return name == country ? '${flagOf(code)} $country' : '$name · ${flagOf(code)} $country';
  }
}

/// Contornos del mundo (Natural Earth, en el APK) y emisoras con ubicación (Radio Browser,
/// guardadas una semana en el celular).
class GlobeRepository {
  GlobeRepository(this._api);

  final RadioBrowser _api;
  static const _maxAge = Duration(days: 7);

  Future<List<WorldRing>>? _world;
  Future<List<GlobePlace>>? _places;

  Future<List<WorldRing>> world() => _world ??= rootBundle.loadString('assets/world/countries.txt').then(_parseWorld);

  static List<WorldRing> _parseWorld(String text) => [
        for (final line in const LineSplitter().convert(text))
          if (line.length > 3)
            WorldRing(line.substring(0, 2), [
              for (final p in line.substring(3).split(' '))
                for (final v in p.split(',')) double.parse(v),
            ]),
      ];

  /// Lugares con emisoras. Sin [refresh] usa lo guardado si tiene menos de una semana.
  Future<List<GlobePlace>> places({bool refresh = false}) {
    if (refresh) _places = null;
    return _places ??= _loadPlaces(refresh).catchError((Object e) {
      _places = null;
      throw e;
    });
  }

  Future<File> _cacheFile() async => File('${(await getApplicationSupportDirectory()).path}/radio_globe.json');

  Future<List<GlobePlace>> _loadPlaces(bool refresh) async {
    final file = await _cacheFile();
    String? text;
    if (!refresh && await file.exists()) {
      final age = DateTime.now().difference(await file.lastModified());
      if (age < _maxAge) text = await file.readAsString();
    }
    if (text == null) {
      final sw = Stopwatch()..start();
      try {
        text = jsonEncode(await _api.withGeo());
        await file.writeAsString(text);
        debugPrint('DRGLOBE emisoras descargadas en ${sw.elapsedMilliseconds} ms');
      } catch (e) {
        // Sin internet: mejor lo viejo que nada.
        if (await file.exists()) {
          text = await file.readAsString();
        } else {
          rethrow;
        }
      }
    }
    final sw = Stopwatch()..start();
    final places = await compute(_cluster, text);
    debugPrint('DRGLOBE ${places.length} lugares agrupados en ${sw.elapsedMilliseconds} ms');
    return places;
  }
}

/// Agrupa las emisoras en lugares: cada una se une al lugar existente a menos de ~20 km
/// (las más escuchadas fundan los lugares) y si no, abre uno nuevo.
List<GlobePlace> _cluster(String text) {
  final stations = [
    for (final j in (jsonDecode(text) as List).cast<Map<String, dynamic>>()) RadioStation.fromApi(j),
  ].where((s) => s.lat != null && s.lon != null && (s.lat!.abs() > .01 || s.lon!.abs() > .01)).toList()
    ..sort((a, b) => b.clicks.compareTo(a.clicks));
  const cell = .2; // grados (~20 km)
  final groups = <List<RadioStation>>[];
  final centers = <(double, double)>[];
  final grid = <(int, int), List<int>>{};
  for (final s in stations) {
    final gx = (s.lon! / cell).floor(), gy = (s.lat! / cell).floor();
    int? found;
    var best = double.infinity;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        for (final i in grid[(gx + dx, gy + dy)] ?? const <int>[]) {
          final (lat, lon) = centers[i];
          final d = math.pow(lat - s.lat!, 2) + math.pow((lon - s.lon!) * math.cos(lat * _deg), 2);
          if (d < cell * cell && d < best) {
            best = d.toDouble();
            found = i;
          }
        }
      }
    }
    if (found == null) {
      centers.add((s.lat!, s.lon!));
      groups.add([s]);
      grid.putIfAbsent((gx, gy), () => []).add(groups.length - 1);
    } else {
      groups[found].add(s);
    }
  }
  return [
    for (var i = 0; i < groups.length; i++) _place(centers[i].$1, centers[i].$2, groups[i]),
  ];
}

GlobePlace _place(double lat, double lon, List<RadioStation> list) {
  String? most(Iterable<String?> values) {
    final count = <String, int>{};
    for (final v in values) {
      if (v != null && v.isNotEmpty) count[v] = (count[v] ?? 0) + 1;
    }
    if (count.isEmpty) return null;
    return (count.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  final code = most(list.map((s) => s.countryCode?.toUpperCase()));
  // "Medellín, Antioquia" → "Medellín"; "BOGOTA D.C." → "Bogota D.C."
  final city = most(list.map((s) {
    final st = s.state?.split(',').first.trim();
    // Sin códigos ("CV", "NSW") ni números.
    if (st == null || st.length < 2 || RegExp(r'^\d').hasMatch(st)) return null;
    if (st.length <= 3 && st == st.toUpperCase()) return null;
    return st == st.toUpperCase() ? st[0] + st.substring(1).toLowerCase() : st;
  }));
  return GlobePlace(lat, lon, city, code, list);
}
