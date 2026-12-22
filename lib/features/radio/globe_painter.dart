import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/radio/globe_data.dart';
import 'earth_mesh.dart';
import 'globe_view.dart';

/// Dibuja el globo: estrellas, atmósfera, la Tierra desde satélite, fronteras, emisoras y sombra.
/// Mientras carga la foto ([earth] null) se ve el mapa dibujado.
class GlobePainter extends CustomPainter {
  GlobePainter({
    required this.view,
    required this.world,
    required this.places,
    this.selected,
    this.playing,
    this.zoom = 1,
    this.earth,
    this.stars = false,
  });

  final GlobeView view;
  final List<WorldRing> world;
  final List<GlobePlace> places;
  final GlobePlace? selected;
  final GlobePlace? playing;
  final double zoom;
  final EarthTexture? earth;

  /// Cielo estrellado detrás (en el globo pequeño no).
  final bool stars;

  /// Verde claro: se distingue sobre el mar, la selva, el desierto y la nieve.
  static const _dot = Color(0xFF5CFF9D);

  static const _land = Color(0xFF1B2735);
  static const _landSelected = Color(0xFF1F3B55);
  static const _border = Color(0xFF34495F);

  @override
  void paint(Canvas canvas, Size size) {
    final c = view.center, r = view.radius;
    final globe = Rect.fromCircle(center: c, radius: r);

    if (stars) _stars(canvas, size);
    // Atmósfera: un halo azul alrededor.
    canvas.drawCircle(
      c,
      r * 1.12,
      Paint()
        ..shader = RadialGradient(
          colors: [_sky.withAlpha(0), _sky.withAlpha(120), _sky.withAlpha(36), _sky.withAlpha(0)],
          stops: const [.87, .895, .94, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.12)),
    );
    // Océano.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.35, -.4),
          radius: 1.1,
          colors: [Color(0xFF15334F), Color(0xFF0B1A2A), Color(0xFF060A10)],
          stops: [0, .55, 1],
        ).createShader(globe),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(globe));
    final e = earth;
    if (e == null) {
      _graticule(canvas);
    } else {
      e.paint(canvas, view);
    }
    _countries(canvas);
    _dots(canvas);
    canvas.restore();

    // Sombra en el borde: le da volumen de esfera.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.35),
          radius: 1.05,
          colors: [Color(0x00000000), Color(0x00000000), Color(0x8C000000)],
          stops: [0, .6, 1],
        ).createShader(globe),
    );
    // Aire iluminado en el horizonte.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [_sky.withAlpha(0), _sky.withAlpha(0), _sky.withAlpha(90)],
          stops: const [0, .88, 1],
        ).createShader(globe),
    );
  }

  static const _sky = Color(0xFF6DB8FF);

  /// Estrellas fijas (siempre las mismas), en proporción del tamaño de la pantalla.
  static final _starField = () {
    final rng = math.Random(7);
    return [for (var i = 0; i < 170; i++) (rng.nextDouble(), rng.nextDouble(), .4 + rng.nextDouble() * .8, 50 + rng.nextInt(150))];
  }();

  void _stars(Canvas canvas, Size size) {
    final paint = Paint();
    final hidden = view.radius * view.radius;
    for (final (x, y, r, alpha) in _starField) {
      final o = Offset(x * size.width, y * size.height);
      if ((o - view.center).distanceSquared < hidden) continue; // detrás de la Tierra
      canvas.drawCircle(o, r, paint..color = Colors.white.withAlpha(alpha));
    }
  }

  void _graticule(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0x0FFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7;
    final path = Path();
    void line(Iterable<(double, double)> pts) {
      var drawing = false;
      for (final (lon, lat) in pts) {
        final la = lat * math.pi / 180, lo = lon * math.pi / 180;
        final (x, y, cosc) = view.project(math.sin(la), math.cos(la), math.sin(lo), math.cos(lo));
        final p = view.toScreen(x, y);
        if (cosc <= 0) {
          drawing = false;
        } else if (!drawing) {
          path.moveTo(p.dx, p.dy);
          drawing = true;
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
    }

    for (var lat = -60; lat <= 60; lat += 30) {
      line([for (var lon = -180; lon <= 180; lon += 4) (lon.toDouble(), lat.toDouble())]);
    }
    for (var lon = -180; lon < 180; lon += 30) {
      line([for (var lat = -80; lat <= 80; lat += 4) (lon.toDouble(), lat.toDouble())]);
    }
    canvas.drawPath(path, paint);
  }

  void _countries(Canvas canvas) {
    final selectedCode = selected?.countryCode;
    final land = Path(), highlight = Path(), borders = Path();
    for (final ring in world) {
      final fill = Path();
      var anyVisible = false, drawing = false;
      for (var i = 0; i < ring.length; i++) {
        var (x, y, cosc) = view.project(ring.sinLat[i], ring.cosLat[i], ring.sinLon[i], ring.cosLon[i]);
        final visible = cosc > 0;
        if (!visible) {
          // Del otro lado: se lleva al borde del globo para que el relleno cierre bien.
          final n = math.sqrt(x * x + y * y);
          if (n > 0) {
            x /= n;
            y /= n;
          }
        }
        final p = view.toScreen(x, y);
        i == 0 ? fill.moveTo(p.dx, p.dy) : fill.lineTo(p.dx, p.dy);
        if (visible) {
          anyVisible = true;
          drawing ? borders.lineTo(p.dx, p.dy) : borders.moveTo(p.dx, p.dy);
          drawing = true;
        } else {
          drawing = false;
        }
      }
      if (!anyVisible) continue;
      fill.close();
      (ring.code == selectedCode ? highlight : land).addPath(fill, Offset.zero);
    }
    final photo = earth != null;
    if (!photo) canvas.drawPath(land, Paint()..color = _land);
    canvas.drawPath(highlight, Paint()..color = photo ? const Color(0x26FFFFFF) : _landSelected);
    canvas.drawPath(
      borders,
      Paint()
        ..color = photo ? const Color(0x73FFFFFF) : _border
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  void _dots(Canvas canvas) {
    // Puntos del mismo tamaño en pantalla a cualquier zoom: al acercarse se separan.
    const grow = 1.0;
    final halo = Paint();
    final core = Paint();
    for (final p in places) {
      final (x, y, cosc) = view.project(p.sinLat, p.cosLat, p.sinLon, p.cosLon);
      if (cosc <= 0.02) continue;
      final o = view.toScreen(x, y);
      final fade = cosc.clamp(0.0, .35) / .35; // se desvanecen hacia el borde
      final size = (1.1 + .55 * math.log(p.stations.length + 1)) * grow;
      halo.color = _dot.withAlpha((60 * fade).round());
      canvas.drawCircle(o, size * 2.1, halo);
      core.color = _dot.withAlpha((240 * fade).round());
      canvas.drawCircle(o, size, core);
    }
    for (final (p, color) in [(selected, _dot), (playing, Colors.white)]) {
      if (p == null) continue;
      final o = view.placeOnScreen(p);
      if (o == null) continue;
      final size = (1.1 + .55 * math.log(p.stations.length + 1)) * grow;
      canvas.drawCircle(o, size + 1.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        o,
        size + 6,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(GlobePainter old) =>
      old.view.lon0 != view.lon0 ||
      old.view.lat0 != view.lat0 ||
      old.view.radius != view.radius ||
      old.view.center != view.center ||
      old.places != places ||
      old.world != world ||
      old.earth != earth ||
      old.selected != selected ||
      old.playing != playing;
}
