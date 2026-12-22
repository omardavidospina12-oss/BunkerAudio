import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'globe_view.dart';

/// La Tierra vista desde satélite (Blue Marble de la NASA, dominio público), pegada a la esfera.
///
/// El mundo se divide en cuadros de 3°: en cada fotograma solo se proyectan sus esquinas y la
/// tarjeta gráfica estira la foto entre ellas.
class EarthTexture {
  EarthTexture._(this._image)
      : _paint = ui.Paint()
          ..shader = ui.ImageShader(
            _image,
            ui.TileMode.clamp,
            ui.TileMode.clamp,
            Float64List.fromList(const [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
            filterQuality: ui.FilterQuality.medium,
          ) {
    for (var r = 0; r <= rows; r++) {
      for (var c = 0; c <= cols; c++) {
        final i = r * (cols + 1) + c;
        _tex[i * 2] = _image.width * c / cols;
        _tex[i * 2 + 1] = _image.height * r / rows;
      }
    }
  }

  static const cols = 120, rows = 60;
  static const _count = (cols + 1) * (rows + 1);

  final ui.Image _image;
  final ui.Paint _paint;
  final _tex = Float32List(_count * 2);

  // Se reutilizan en cada fotograma (Vertices.raw copia los datos).
  final _pos = Float32List(_count * 2);
  final _visible = Uint8List(_count);
  final _indices = Uint16List(cols * rows * 6);

  /// [width]: ancho al que se carga la foto (la original mide 4096); menos ancho, menos memoria.
  static Future<EarthTexture> load(int width) async {
    final data = await rootBundle.load('assets/world/earth.jpg');
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      targetWidth: width,
      targetHeight: width ~/ 2,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return EarthTexture._(frame.image);
  }

  void paint(ui.Canvas canvas, GlobeView view) {
    var i = 0;
    for (var r = 0; r <= rows; r++) {
      final lat = math.pi / 2 - math.pi * r / rows;
      final sinLat = math.sin(lat), cosLat = math.cos(lat);
      for (var c = 0; c <= cols; c++, i++) {
        var (x, y, cosc) = view.project(sinLat, cosLat, _sinLon[c], _cosLon[c]);
        _visible[i] = cosc > 0 ? 1 : 0;
        if (cosc <= 0) {
          // Del otro lado: al borde, para que los cuadros del horizonte cierren bien.
          final n = math.sqrt(x * x + y * y);
          if (n > 0) {
            x /= n;
            y /= n;
          }
        }
        final p = view.toScreen(x, y);
        _pos[i * 2] = p.dx;
        _pos[i * 2 + 1] = p.dy;
      }
    }
    var n = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final a = r * (cols + 1) + c, b = a + 1, d = a + cols + 1, e = d + 1;
        if (_visible[a] + _visible[b] + _visible[d] + _visible[e] == 0) continue;
        _indices[n++] = a;
        _indices[n++] = b;
        _indices[n++] = d;
        _indices[n++] = b;
        _indices[n++] = e;
        _indices[n++] = d;
      }
    }
    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      _pos,
      textureCoordinates: _tex,
      indices: Uint16List.sublistView(_indices, 0, n),
    );
    canvas.drawVertices(vertices, ui.BlendMode.srcOver, _paint);
    vertices.dispose();
  }

  void dispose() {
    _paint.shader?.dispose();
    _image.dispose();
  }

  static final _sinLon = [for (var c = 0; c <= cols; c++) math.sin(-math.pi + 2 * math.pi * c / cols)];
  static final _cosLon = [for (var c = 0; c <= cols; c++) math.cos(-math.pi + 2 * math.pi * c / cols)];
}
