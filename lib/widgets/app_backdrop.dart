import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/app_settings.dart';
import '../core/backgrounds.dart';
import '../player/player_providers.dart';
import 'safe_switcher.dart';

/// Fondo de toda la app (Ajustes → Fondo), pintado detrás de todas las pantallas:
/// - "Colores de la carátula": la carátula de la canción que suena, difuminada y oscura,
///   cambiando suave con cada canción (como en el escritorio).
/// - Azul DR, Aurora, Atardecer, Noche violeta: un halo de color arriba sobre el fondo oscuro.
/// - Negro: todo negro (ahorra batería en pantallas OLED).
class AppBackdrop extends ConsumerStatefulWidget {
  const AppBackdrop({super.key});

  @override
  ConsumerState<AppBackdrop> createState() => _AppBackdropState();
}

class _AppBackdropState extends ConsumerState<AppBackdrop> {
  /// La última carátula mostrada: sigue en pantalla mientras se prepara la de la canción nueva
  /// (sin parpadeo del halo al pasar de una canción a otra).
  ui.Image? _shown;

  @override
  Widget build(BuildContext context) {
    final choice = NowPlayingBackground.byId(ref.watch(appSettingsProvider.select((s) => s.background)));
    if (choice.id == 'negro') return const ColoredBox(color: Colors.black);
    final colors = choice.colors;
    if (colors != null) return _Halo(colors: colors);

    final id = ref.watch(mediaItemProvider.select((m) => m.value?.id));
    if (id == null) {
      _shown = null;
    } else {
      final cover = ref.watch(blurredCoverProvider(id));
      if (!cover.isLoading) _shown = cover.value;
    }
    final image = _shown;
    return RepaintBoundary(
      // SafeSwitcher: al cambiar rápido de canción, una carátula puede volver mientras aún se
      // desvanece; con AnimatedSwitcher se repetía la clave y el árbol quedaba roto.
      child: SafeSwitcher(
        duration: const Duration(milliseconds: 900),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        // Las dos imágenes ocupan toda la pantalla mientras se funden.
        layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: image == null
            ? const _Halo(key: ValueKey('halo'), colors: NowPlayingBackground.fallback)
            : _BlurredCover(key: ValueKey(image), image: image),
      ),
    );
  }
}

/// Halo radial arriba que se funde con el fondo oscuro.
class _Halo extends StatelessWidget {
  const _Halo({super.key, required this.colors});
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.bg,
          gradient: RadialGradient(
            center: const Alignment(0, -1.05),
            radius: 1.35,
            colors: colors,
            stops: const [0, .45, 1],
          ),
        ),
      );
}

/// Carátula difuminada con un velo oscuro encima: los textos claros se leen con cualquier carátula.
class _BlurredCover extends StatelessWidget {
  const _BlurredCover({super.key, required this.image});
  final ui.Image image;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.bg),
          RawImage(image: image, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x8C000000), Color(0xB3000000), Color(0xD9000000)],
                stops: [0, .45, 1],
              ),
            ),
          ),
        ],
      );
}

/// Carátula ya difuminada, en una imagen pequeña (se calcula una vez por canción y se
/// estira a la pantalla: así no hay que difuminar en cada cuadro al desplazarse).
final blurredCoverProvider = FutureProvider.family<ui.Image?, String>((ref, id) async {
  final cached = _cache.remove(id);
  if (cached != null) return _cache[id] = cached; // al final: la más reciente
  final provider = await coverImageOf(id);
  if (provider == null) return null;
  try {
    final src = await _load(provider).timeout(const Duration(seconds: 8));
    final out = await _blur(src);
    src.dispose();
    _cache[id] = out;
    // Solo se guardan las últimas (no se liberan: alguna puede estar en pantalla todavía).
    while (_cache.length > 24) {
      _cache.remove(_cache.keys.first);
    }
    return out;
  } catch (e) {
    debugPrint('DRBG sin carátula para el fondo: $e');
    return null;
  }
});

final _cache = <String, ui.Image>{};

Future<ui.Image> _load(ImageProvider provider) {
  final done = Completer<ui.Image>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete(info.image.clone());
      info.dispose();
    },
    onError: (e, st) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.completeError(e, st);
    },
  );
  stream.addListener(listener);
  return done.future;
}

/// Dibuja la carátula recortada a lo alto de un celular y difuminada, en 90×190 px.
Future<ui.Image> _blur(ui.Image src) async {
  const w = 90.0, h = 190.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, w, h));
  // Recorte "cover": la parte central de la carátula llena el rectángulo vertical.
  final sw = src.width.toDouble(), sh = src.height.toDouble();
  final scale = (w / sw) > (h / sh) ? w / sw : h / sh;
  final cw = w / scale, ch = h / scale;
  final from = Rect.fromLTWH((sw - cw) / 2, (sh - ch) / 2, cw, ch);
  final paint = Paint()
    ..filterQuality = FilterQuality.medium
    ..imageFilter = ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9, tileMode: TileMode.mirror);
  canvas.drawImageRect(src, from, const Rect.fromLTWH(0, 0, w, h), paint);
  final picture = recorder.endRecording();
  final out = await picture.toImage(w.toInt(), h.toInt());
  picture.dispose();
  return out;
}
