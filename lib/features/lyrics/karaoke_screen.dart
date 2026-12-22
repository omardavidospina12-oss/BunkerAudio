import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/safe_switcher.dart';
import '../../app/theme.dart';
import '../../data/lyrics/lyrics.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../system/system_channel.dart';
import '../../widgets/artwork.dart';
import 'lyrics_common.dart';

/// Modo karaoke: pantalla completa, letra grande que se va llenando al ritmo
/// de la canción, la siguiente línea debajo y cuenta regresiva antes de cantar.
/// La pantalla no se apaga; los controles se esconden solos.
class KaraokeScreen extends ConsumerStatefulWidget {
  const KaraokeScreen({super.key});

  @override
  ConsumerState<KaraokeScreen> createState() => _KaraokeScreenState();
}

class _KaraokeScreenState extends ConsumerState<KaraokeScreen> {
  bool _controls = true;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    unawaited(SystemChannel.keepScreenOn(true).catchError((_) {}));
    _scheduleHide();
  }

  @override
  void dispose() {
    _hide?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    unawaited(SystemChannel.keepScreenOn(false).catchError((_) {}));
    super.dispose();
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controls = false);
    });
  }

  void _toggleControls() {
    setState(() => _controls = !_controls);
    if (_controls) _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final track = currentSong(ref);
    final lyrics = track == null ? null : ref.watch(lyricsProvider(lyricsQueryOf(track)));
    final data = lyrics?.value;

    Widget stage;
    if (data == null || !data.hasText) {
      stage = LyricsMessage(track: track, lyrics: lyrics, big: true);
    } else if (data.status == LyricsStatus.synced) {
      stage = _KaraokeLines(key: ValueKey(track!.id), lyrics: data);
    } else {
      stage = ListView(
        padding: const EdgeInsets.fromLTRB(28, 90, 28, 140),
        children: [
          Text(context.l10n.lyricsUnsynced,
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textFaint, fontSize: 14)),
          const SizedBox(height: 16),
          Text(data.plain,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, height: 1.5, fontWeight: FontWeight.w700)),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Backdrop(track: track),
            SafeArea(child: stage),
            // Arriba: canción y salir.
            _Fade(
              visible: _controls,
              alignment: Alignment.topCenter,
              child: _TopBar(track: track, lyrics: data),
            ),
            // Abajo: controles grandes.
            _Fade(
              visible: _controls,
              alignment: Alignment.bottomCenter,
              child: _Controls(onAction: _scheduleHide),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carátula muy difuminada y oscura de fondo.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.track});
  final Track? track;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          if (track != null)
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 40, sigmaY: 40, tileMode: TileMode.decal),
              child: Opacity(
                opacity: .55,
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: Artwork(track: track, size: 400, radius: 0, large: true),
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC000000), Color(0x99000000), Color(0xE6000000)],
              ),
            ),
          ),
        ],
      );
}

class _Fade extends StatelessWidget {
  const _Fade({required this.visible, required this.alignment, required this.child});
  final bool visible;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: alignment,
        child: IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 350),
            child: SafeArea(child: child),
          ),
        ),
      );
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.track, required this.lyrics});
  final Track? track;
  final Lyrics? lyrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = track;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: context.l10n.karaokeExit,
            iconSize: 28,
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 4),
          if (t != null) Artwork(track: t, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              // Sin esto la columna ocupa toda la pantalla y la fila centra la X y la carátula.
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t?.title ?? context.l10n.karaokeNothingPlaying,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                if (t != null)
                  Text(artistLabel(t.artist),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: AppColors.textDim)),
              ],
            ),
          ),
          if (t != null && lyrics?.status == LyricsStatus.synced)
            IconButton(
              tooltip: context.l10n.lyricsAdjustSync,
              icon: const Icon(LucideIcons.timer),
              onPressed: () => showSyncSheet(context, ref, t),
            ),
        ],
      ),
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({required this.onAction});
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.read(audioHandlerProvider);
    final playing = ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    Widget btn(IconData icon, String tip, VoidCallback onTap, {bool main = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Material(
            color: main ? AppColors.text : const Color(0x26FFFFFF),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                onTap();
                onAction();
              },
              child: SizedBox.square(
                dimension: main ? 76 : 60,
                child: Tooltip(
                  message: tip,
                  child: Icon(icon, size: main ? 34 : 26, fill: 1, color: main ? AppColors.bg : AppColors.text),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(LucideIcons.skipBack, context.l10n.playPrevious, h.skipToPrevious),
          btn(playing ? LucideIcons.pause : LucideIcons.play, playing ? context.l10n.playPause : context.l10n.commonPlay,
              playing ? h.pause : h.play,
              main: true),
          btn(LucideIcons.skipForward, context.l10n.playNext, h.skipToNext),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ letra

/// Hueco largo sin canto: se muestra la cuenta regresiva.
const _countdown = Duration(seconds: 3);

class _KaraokeLines extends ConsumerStatefulWidget {
  const _KaraokeLines({super.key, required this.lyrics});
  final Lyrics lyrics;

  @override
  ConsumerState<_KaraokeLines> createState() => _KaraokeLinesState();
}

class _KaraokeLinesState extends ConsumerState<_KaraokeLines>
    with SingleTickerProviderStateMixin, PlaybackClock {
  Duration _t = Duration.zero;

  @override
  void onTick(Duration position) {
    final t = position + widget.lyrics.offset;
    if (t != _t) setState(() => _t = t);
  }

  /// Hasta dónde se ha "cantado" la línea [i] (0 a 1). Las letras de LRCLIB solo
  /// tienen el inicio de cada línea: se estima que se canta a ~11 letras por
  /// segundo, sin pasar del inicio de la siguiente.
  double _progress(List<LyricLine> lines, int i) {
    final start = lines[i].time - lyricsLead;
    final next = i + 1 < lines.length ? lines[i + 1].time - lyricsLead : start + const Duration(seconds: 6);
    final sung = Duration(milliseconds: 500 + lines[i].text.length * 90);
    final span = next - start < sung ? next - start : sung;
    if (span <= Duration.zero) return 1;
    return ((_t - start).inMilliseconds / span.inMilliseconds).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lyrics.lines;
    final i = activeLineIndex(lines, _t);
    final cur = i >= 0 ? lines[i] : null;
    final nextIdx = nextTextLine(lines, i);
    final next = nextIdx >= 0 ? lines[nextIdx] : null;
    final singing = cur != null && cur.text.isNotEmpty;

    // Cuenta regresiva: antes de la primera línea o en un hueco, si falta poco.
    int? dots;
    if (!singing && next != null) {
      final left = next.time - lyricsLead - _t;
      if (left <= _countdown && left > Duration.zero) dots = (left.inMilliseconds / 1000).ceil().clamp(1, 3);
    }

    return LayoutBuilder(builder: (_, c) {
      final landscape = c.maxWidth > c.maxHeight;
      final big = (landscape ? c.maxHeight * .12 : c.maxWidth * .095).clamp(26.0, 64.0);
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: landscape ? 48 : 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 40,
              child: dots == null ? null : _Dots(left: dots),
            ),
            const SizedBox(height: 12),
            SafeSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(i),
                child: singing
                    ? _FillText(text: cur.text, progress: _progress(lines, i), fontSize: big)
                    : Text('♪', style: TextStyle(fontSize: big, color: AppColors.accent, fontWeight: FontWeight.w800)),
              ),
            ),
            SizedBox(height: big * .6),
            SafeSwitcher(
              duration: const Duration(milliseconds: 260),
              child: Text(
                next?.text ?? '',
                key: ValueKey(nextIdx),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: big * .6,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: .38),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Puntos de la cuenta regresiva (3, 2, 1).
class _Dots extends StatelessWidget {
  const _Dots({required this.left});
  final int left;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var k = 0; k < 3; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 7),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k < left ? AppColors.accent : AppColors.accent.withValues(alpha: .15),
              ),
            ),
        ],
      );
}

/// Línea grande que se va pintando de izquierda a derecha, renglón por renglón.
class _FillText extends StatelessWidget {
  const _FillText({required this.text, required this.progress, required this.fontSize});
  final String text;
  final double progress;
  final double fontSize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final style = TextStyle(fontSize: fontSize, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -.3);
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          maxLines: 4,
          ellipsis: '…',
        )..layout(maxWidth: c.maxWidth);
        return CustomPaint(
          size: Size(c.maxWidth, painter.height),
          painter: _FillPainter(painter, text, style, progress),
        );
      });
}

class _FillPainter extends CustomPainter {
  _FillPainter(this.layout, this.text, this.style, this.progress);
  final TextPainter layout;
  final String text;
  final TextStyle style;
  final double progress;

  TextPainter _colored(Color color, List<Shadow>? shadows) => TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: color, shadows: shadows)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 4,
        ellipsis: '…',
      )..layout(maxWidth: layout.width);

  @override
  void paint(Canvas canvas, Size size) {
    final dx = (size.width - layout.width) / 2;
    _colored(Colors.white.withValues(alpha: .45), null).paint(canvas, Offset(dx, 0));

    // El relleno avanza por el ancho total de todos los renglones, en orden.
    final metrics = layout.computeLineMetrics();
    final total = metrics.fold<double>(0, (a, m) => a + m.width);
    var remaining = total * progress;
    final bright = _colored(AppColors.accentHover, const [Shadow(color: Color(0x8822A6F2), blurRadius: 24)]);
    for (final m in metrics) {
      if (remaining <= 0) break;
      final w = math.min(remaining, m.width);
      remaining -= w;
      final top = m.baseline - m.ascent;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(dx + m.left - 2, top - 8, w + 2, m.ascent + m.descent + 16));
      bright.paint(canvas, Offset(dx, 0));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FillPainter old) => old.progress != progress || old.text != text || old.style != style;
}
