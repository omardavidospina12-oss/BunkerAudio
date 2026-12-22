import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../../data/radio/globe_data.dart';

/// Vista del globo: centro (longitud y latitud en radianes) y radio en píxeles.
class GlobeView {
  GlobeView(this.lon0, this.lat0, this.center, this.radius);
  final double lon0, lat0;
  final Offset center;
  final double radius;

  // Una sola vez por vista: project se llama miles de veces por fotograma.
  late final double _sinLat0 = math.sin(lat0), _cosLat0 = math.cos(lat0);
  late final double _sinLon0 = math.sin(lon0), _cosLon0 = math.cos(lon0);

  /// Proyección ortográfica de un punto (senos y cosenos ya calculados).
  /// Devuelve (x, y, cosc): x e y en unidades del radio; cosc > 0 si se ve.
  (double, double, double) project(double sinLat, double cosLat, double sinLon, double cosLon) {
    final cosDl = cosLon * _cosLon0 + sinLon * _sinLon0;
    final sinDl = sinLon * _cosLon0 - cosLon * _sinLon0;
    final cosc = _sinLat0 * sinLat + _cosLat0 * cosLat * cosDl;
    return (cosLat * sinDl, _cosLat0 * sinLat - _sinLat0 * cosLat * cosDl, cosc);
  }

  Offset toScreen(double x, double y) => Offset(center.dx + radius * x, center.dy - radius * y);

  /// Posición en pantalla de un lugar, o null si está del otro lado.
  Offset? placeOnScreen(GlobePlace p) {
    final (x, y, c) = project(p.sinLat, p.cosLat, p.sinLon, p.cosLon);
    return c <= 0.02 ? null : toScreen(x, y);
  }
}
