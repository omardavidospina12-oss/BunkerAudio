import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../app/theme.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../player/video_layer.dart';
import '../../widgets/artwork.dart';
import 'now_playing_screen.dart';

/// Interruptor "Canción | Video" de Reproduciendo.
class VideoModeSwitch extends ConsumerWidget {
  const VideoModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = ref.watch(videoModeProvider);
    Widget side(String label, bool value) {
      final on = video == value;
      return Semantics(
        button: true,
        selected: on,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => ref.read(videoModeProvider.notifier).state = value,
          child: AnimatedContainer(
            duration: AppMotion.normal,
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: on ? const Color(0x33FFFFFF) : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: on ? AppColors.text : AppColors.textDim)),
          ),
        ),
      );
    }

    return Material(
      color: const Color(0x1FFFFFFF),
      borderRadius: BorderRadius.circular(99),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [side(context.l10n.playShowSong, false), side(context.l10n.playShowVideo, true)],
        ),
      ),
    );
  }
}

/// El video en el lugar de la carátula ([size] × [size]). Al tocarlo, pantalla completa.
class VideoStage extends ConsumerWidget {
  const VideoStage({super.key, required this.track, required this.size});
  final Track? track;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layer = ref.watch(videoLayerProvider);
    final c = layer.controller;
    if (c == null || layer.status != VideoStatus.ready) {
      return VideoWaiting(track: track, size: size);
    }
    void open() => Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const VideoScreen()));
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AspectRatio(
            aspectRatio: c.value.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(onTap: open, child: VideoPlayer(c)),
                Align(
                  alignment: Alignment.bottomRight,
                  child: IconButton(
                    tooltip: context.l10n.playVideoFullscreen,
                    icon: const Icon(Icons.fullscreen_rounded,
                        size: 30, color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 8)]),
                    onPressed: open,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mientras carga el video, o si no hay: la carátula oscurecida con el estado encima.
class VideoWaiting extends ConsumerWidget {
  const VideoWaiting({super.key, required this.track, required this.size});
  final Track? track;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layer = ref.watch(videoLayerProvider);
    final text = switch (layer.status) {
      VideoStatus.none => context.l10n.playVideoNone,
      VideoStatus.failed => context.l10n.playVideoFailed,
      _ => null,
    };
    return GestureDetector(
      onTap: layer.status == VideoStatus.failed ? layer.retry : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Artwork(track: track, size: size, radius: AppRadius.lg, large: true),
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: text == null
                ? const CircularProgressIndicator(strokeWidth: 3, color: Colors.white)
                : Text(text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

/// Video a pantalla completa: acostado (o vertical, si el video lo es), con controles que se
/// esconden solos. Al pasar de canción sigue con el video de la siguiente.
class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key});

  @override
  ConsumerState<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends ConsumerState<VideoScreen> {
  bool _controls = true;
  Timer? _hide;
  bool? _landscape;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hide?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controls = false);
    });
  }

  void _orient(double aspect) {
    final landscape = aspect >= 1;
    if (_landscape == landscape) return;
    _landscape = landscape;
    SystemChrome.setPreferredOrientations(landscape
        ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : const [DeviceOrientation.portraitUp]);
  }

  @override
  Widget build(BuildContext context) {
    final layer = ref.watch(videoLayerProvider);
    final c = layer.controller;
    if (c != null) _orient(c.value.aspectRatio);
    final item = ref.watch(mediaItemProvider).value;
    final track = item == null ? null : Track.fromMediaItem(item);
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _controls = !_controls);
          if (_controls) _scheduleHide();
        },
        // Tocar un control vuelve a contar los 4 segundos.
        child: Listener(
          onPointerUp: (_) {
            if (_controls) _scheduleHide();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: c != null
                    ? AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))
                    : LayoutBuilder(
                        builder: (_, box) => VideoWaiting(track: track, size: box.biggest.shortestSide * .8)),
              ),
              IgnorePointer(
                ignoring: !_controls,
                child: AnimatedOpacity(
                  opacity: _controls ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: _Overlay(track: track, duration: item?.duration),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Overlay extends ConsumerWidget {
  const _Overlay({required this.track, required this.duration});
  final Track? track;
  final Duration? duration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.read(audioHandlerProvider);
    final playing = ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, .3, .6, 1],
          colors: [Color(0xB3000000), Color(0x00000000), Color(0x00000000), Color(0xCC000000)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track?.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        Text(artistLabel(track?.artist ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: AppColors.textDim)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.playVideoExit,
                    icon: const Icon(Icons.fullscreen_exit_rounded, size: 32),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: context.l10n.playPrevious,
                    iconSize: 34,
                    icon: const Icon(LucideIcons.skipBack, fill: 1),
                    onPressed: h.skipToPrevious,
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    tooltip: playing ? context.l10n.playPause : context.l10n.commonPlay,
                    iconSize: 46,
                    icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, fill: 1),
                    onPressed: playing ? h.pause : h.play,
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    tooltip: context.l10n.playNext,
                    iconSize: 34,
                    icon: const Icon(LucideIcons.skipForward, fill: 1),
                    onPressed: h.skipToNext,
                  ),
                ],
              ),
              NowPlayingSeekBar(duration: duration),
            ],
          ),
        ),
      ),
    );
  }
}
