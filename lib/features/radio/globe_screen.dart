import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models/track.dart';
import '../../data/radio/globe_data.dart';
import '../../data/radio/radio_station.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import 'earth_mesh.dart';
import 'globe_painter.dart';
import 'globe_view.dart';
import 'radio_screen.dart';

final globeRepositoryProvider = Provider<GlobeRepository>((ref) => GlobeRepository(ref.watch(radioBrowserProvider)));
final globeWorldProvider = FutureProvider<List<WorldRing>>((ref) => ref.watch(globeRepositoryProvider).world());
final globePlacesProvider = FutureProvider<List<GlobePlace>>((ref) => ref.watch(globeRepositoryProvider).places());

/// Foto de la Tierra al ancho pedido. Se libera al salir: a tamaño completo ocupa unos 32 MB.
final earthTextureProvider = FutureProvider.autoDispose.family<EarthTexture, int>((ref, width) async {
  final earth = await EarthTexture.load(width);
  if (ref.mounted) {
    ref.onDispose(earth.dispose);
  } else {
    earth.dispose();
  }
  return earth;
});

/// Ancho de la foto en el globo grande y en el de la tarjeta de Radio.
const _fullEarth = 4096, _smallEarth = 1024;

const _deg = math.pi / 180;

/// Globo de radios: girar el mundo con el dedo, tocar un punto (una ciudad) y oír sus
/// emisoras. Lo que queda bajo la mira del centro muestra sus emisoras abajo.
class GlobeScreen extends ConsumerStatefulWidget {
  const GlobeScreen({super.key, this.focusLat, this.focusLon, this.focusZoom});

  /// Lugar donde empieza (si no, el país elegido en la radio).
  final double? focusLat, focusLon, focusZoom;

  @override
  ConsumerState<GlobeScreen> createState() => _GlobeScreenState();
}

class _GlobeScreenState extends ConsumerState<GlobeScreen> with SingleTickerProviderStateMixin {
  double _lon0 = -74 * _deg, _lat0 = 8 * _deg, _zoom = 1.6;
  double _startZoom = 1;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Offset _velocity = Offset.zero; // píxeles por segundo (inercia al soltar)
  // Viaje animado hacia un lugar.
  (double, double, double, double)? _fly; // desde lon, lat → hasta lon, lat
  Duration _flyStart = Duration.zero;
  GlobePlace? _selected;
  bool _positioned = false;
  bool _pickedOnce = false;
  GlobeView? _view;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (widget.focusLat != null && widget.focusLon != null) {
      _lat0 = widget.focusLat! * _deg;
      _lon0 = widget.focusLon! * _deg;
      _zoom = widget.focusZoom ?? 4;
      _positioned = true;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ movimiento

  void _rotateBy(Offset delta, double radius) {
    _lon0 -= delta.dx / radius;
    _lat0 = (_lat0 + delta.dy / radius).clamp(-80 * _deg, 80 * _deg);
    if (_lon0 > math.pi) _lon0 -= 2 * math.pi;
    if (_lon0 < -math.pi) _lon0 += 2 * math.pi;
  }

  void _startTicker() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _stopMotion() {
    _velocity = Offset.zero;
    _fly = null;
    if (_ticker.isActive) _ticker.stop();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final view = _view;
    if (view == null) return;
    final fly = _fly;
    if (fly != null) {
      if (_flyStart == Duration.zero) _flyStart = elapsed;
      final t = ((elapsed - _flyStart).inMilliseconds / 700).clamp(0.0, 1.0);
      final e = Curves.easeInOutCubic.transform(t);
      var dLon = fly.$3 - fly.$1;
      if (dLon > math.pi) dLon -= 2 * math.pi;
      if (dLon < -math.pi) dLon += 2 * math.pi;
      setState(() {
        _lon0 = fly.$1 + dLon * e;
        _lat0 = fly.$2 + (fly.$4 - fly.$2) * e;
      });
      if (t >= 1) {
        _fly = null;
        _ticker.stop();
      }
      return;
    }
    if (dt <= 0) return;
    setState(() => _rotateBy(_velocity * dt, view.radius));
    _velocity *= math.exp(-3.2 * dt);
    _pickCenter();
    if (_velocity.distance < 15) _stopMotion();
  }

  void _flyTo(double lat, double lon) {
    _stopMotion();
    _fly = (_lon0, _lat0, lon * _deg, lat * _deg);
    _flyStart = Duration.zero;
    _startTicker();
  }

  /// El lugar bajo la mira del centro (si hay uno cerca).
  void _pickCenter() {
    final view = _view;
    final places = ref.read(globePlacesProvider).value;
    if (view == null || places == null) return;
    GlobePlace? best;
    var bestD = 30.0 * 30.0;
    for (final p in places) {
      final o = view.placeOnScreen(p);
      if (o == null) continue;
      final d = (o - view.center).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    if (best != null && best != _selected) setState(() => _selected = best);
  }

  GlobePlace? _placeAt(Offset pos) {
    final view = _view;
    final places = ref.read(globePlacesProvider).value;
    if (view == null || places == null) return null;
    GlobePlace? best;
    var bestD = 34.0 * 34.0;
    for (final p in places) {
      final o = view.placeOnScreen(p);
      if (o == null) continue;
      final d = (o - pos).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  /// Tocar un punto: va hasta él y empieza a sonar su emisora más escuchada.
  void _tap(Offset pos) {
    final p = _placeAt(pos);
    if (p == null) return;
    setState(() => _selected = p);
    _flyTo(p.lat, p.lon);
    unawaited(ref.read(audioHandlerProvider).playRadio(p.stations, 0, skipBroken: true));
  }

  void _zoomBy(double f) => setState(() => _zoom = (_zoom * f).clamp(1.0, 14.0));

  /// Al abrir: el país elegido en la radio (el centro de sus emisoras).
  void _positionOnce(List<GlobePlace> places) {
    if (_positioned) return;
    _positioned = true;
    final code = ref.read(radioCountryProvider).toUpperCase();
    final mine = places.where((p) => p.countryCode == code).toList();
    if (mine.isEmpty) return;
    final top = mine.reduce((a, b) => a.stations.length >= b.stations.length ? a : b);
    _lat0 = top.lat * _deg;
    _lon0 = top.lon * _deg;
    _zoom = 2.6;
    _selected = top;
  }

  // ------------------------------------------------------------------ interfaz

  @override
  Widget build(BuildContext context) {
    final world = ref.watch(globeWorldProvider);
    final places = ref.watch(globePlacesProvider);
    // Mientras se abre la foto grande se ve la pequeña (la de la tarjeta de Radio, ya cargada).
    final earth = ref.watch(earthTextureProvider(_fullEarth)).value ?? ref.watch(earthTextureProvider(_smallEarth)).value;
    final playingId = ref.watch(mediaItemProvider.select((m) => m.value?.id));
    final list = places.value ?? const <GlobePlace>[];
    if (places.hasValue) {
      _positionOnce(list);
      // Al abrir: lo que quede bajo la mira.
      if (!_pickedOnce) {
        _pickedOnce = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selected == null) _pickCenter();
        });
      }
    }
    GlobePlace? playing;
    if (playingId != null && playingId.startsWith(Track.radioPrefix)) {
      final uuid = playingId.substring(Track.radioPrefix.length);
      for (final p in list) {
        if (p.stations.any((s) => s.uuid == uuid)) {
          playing = p;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF04060A), // el espacio, igual con cualquier fondo de la app
      appBar: AppBar(
        title: Text(context.l10n.globeTitle),
        actions: [
          IconButton(
            tooltip: context.l10n.globeGoToMyCountry,
            icon: const Icon(LucideIcons.locateFixed),
            onPressed: () {
              final code = ref.read(radioCountryProvider).toUpperCase();
              final mine = list.where((p) => p.countryCode == code).toList();
              if (mine.isEmpty) return;
              final top = mine.reduce((a, b) => a.stations.length >= b.stations.length ? a : b);
              setState(() => _selected = top);
              _flyTo(top.lat, top.lon);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final radius = math.min(c.maxWidth, c.maxHeight) * .44 * _zoom;
                final view = GlobeView(_lon0, _lat0, Offset(c.maxWidth / 2, c.maxHeight / 2), radius);
                _view = view;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (_) {
                    _stopMotion();
                    _startZoom = _zoom;
                  },
                  onScaleUpdate: (d) => setState(() {
                    if (d.pointerCount > 1) _zoom = (_startZoom * d.scale).clamp(1.0, 14.0);
                    _rotateBy(d.focalPointDelta, view.radius);
                    _pickCenter();
                  }),
                  onScaleEnd: (d) {
                    final v = d.velocity.pixelsPerSecond;
                    if (v.distance > 120) {
                      _velocity = v;
                      _startTicker();
                    }
                    _pickCenter();
                  },
                  onTapUp: (d) => _tap(d.localPosition),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (world.hasValue)
                        CustomPaint(
                          painter: GlobePainter(
                            view: view,
                            world: world.value!,
                            places: list,
                            selected: _selected,
                            playing: playing,
                            zoom: _zoom,
                            earth: earth,
                            stars: true,
                          ),
                        ),
                      // Mira del centro.
                      IgnorePointer(
                        child: Center(
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withAlpha(120), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                      if (places.isLoading)
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 12,
                          child: Center(child: _Pill(text: context.l10n.globeLoading, busy: true)),
                        ),
                      Positioned(
                        right: 10,
                        bottom: 12,
                        child: Column(
                          children: [
                            _RoundButton(icon: LucideIcons.plus, tooltip: context.l10n.globeZoomIn, onTap: () => _zoomBy(1.6)),
                            const SizedBox(height: 8),
                            _RoundButton(icon: LucideIcons.minus, tooltip: context.l10n.globeZoomOut, onTap: () => _zoomBy(1 / 1.6)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          _PlacePanel(
            place: _selected,
            places: places,
            onRetry: () {
              ref.read(globeRepositoryProvider).places(refresh: true);
              ref.invalidate(globePlacesProvider);
            },
          ),
        ],
      ),
    );
  }
}

/// Abajo: el lugar elegido y sus emisoras.
class _PlacePanel extends ConsumerWidget {
  const _PlacePanel({required this.place, required this.places, required this.onRetry});
  final GlobePlace? place;
  final AsyncValue<List<GlobePlace>> places;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final height = MediaQuery.sizeOf(context).height * .3;
    Widget body;
    if (places.hasError && !places.hasValue) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(context.l10n.globeLoadError,
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
            TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(LucideIcons.rotateCw, size: 18),
                label: Text(context.l10n.commonRetry)),
          ],
        ),
      );
    } else if (place == null) {
      body = Center(
        child: Text(
          places.hasValue
              ? context.l10n.globeHint(_count(places.value!), places.value!.length)
              : context.l10n.globePreparing,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textDim, height: 1.4),
        ),
      );
    } else {
      final p = place!;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 2),
            child: Row(
              children: [
                const Icon(LucideIcons.mapPin, size: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(
                        context.l10n.radioStationCount(p.stations.length),
                        style: const TextStyle(color: AppColors.textDim, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: context.l10n.globeListen,
                  icon: const Icon(LucideIcons.play, size: 20),
                  onPressed: () => ref.read(audioHandlerProvider).playRadio(p.stations, 0, skipBroken: true),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: p.stations.length,
              itemBuilder: (_, i) => StationTile(stations: p.stations, index: i, showCountry: false),
            ),
          ),
        ],
      );
    }
    return SizedBox(
      height: height,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: body,
      ),
    );
  }

  static int _count(List<GlobePlace> list) => list.fold(0, (n, p) => n + p.stations.length);
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.busy = false});
  final String text;
  final bool busy;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: AppColors.surface2.withAlpha(230), borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy) ...[
              const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 10),
            ],
            Text(text, style: const TextStyle(fontSize: 13)),
          ],
        ),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface2.withAlpha(220),
        shape: const CircleBorder(),
        child: IconButton(tooltip: tooltip, icon: Icon(icon, size: 20), onPressed: onTap),
      );
}

/// Tarjeta grande de la pantalla Radio que abre el globo (con un globo pequeño que gira).
class GlobeBanner extends ConsumerStatefulWidget {
  const GlobeBanner({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  ConsumerState<GlobeBanner> createState() => _GlobeBannerState();
}

class _GlobeBannerState extends ConsumerState<GlobeBanner> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _lon = -74 * _deg;

  @override
  void initState() {
    super.initState();
    // Gira despacio (una vuelta por minuto).
    _ticker = createTicker((e) => setState(() => _lon = -74 * _deg + e.inMilliseconds / 60000 * 2 * math.pi))
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final world = ref.watch(globeWorldProvider).value;
    final places = ref.watch(globePlacesProvider).value ?? const <GlobePlace>[];
    final earth = ref.watch(earthTextureProvider(_smallEarth)).value;
    return Material(
      color: AppColors.surface2,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        // Alto mínimo 132; crece con la letra grande en vez de desbordarse.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 132),
          child: Stack(
            children: [
              Positioned(
                right: -36,
                top: -30,
                bottom: -30,
                width: 190,
                child: world == null
                    ? const SizedBox.shrink()
                    : CustomPaint(
                        painter: GlobePainter(
                          view: GlobeView(_lon, 10 * _deg, const Offset(95, 96), 82),
                          world: world,
                          places: places,
                          earth: earth,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 150, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.globeTitle,
                        maxLines: 1, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      places.isEmpty
                          ? context.l10n.globeBannerEmpty
                          : context.l10n.globeBannerCount(_PlacePanel._count(places), places.length),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textDim, fontSize: 13, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ubicación de una emisora en el globo, si está entre las que tienen ubicación.
GlobePlace? placeOfStation(List<GlobePlace> places, RadioStation s) {
  for (final p in places) {
    if (p.stations.any((x) => x.uuid == s.uuid)) return p;
  }
  return null;
}
