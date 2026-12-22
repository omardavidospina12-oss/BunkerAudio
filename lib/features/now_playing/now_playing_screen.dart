import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/safe_switcher.dart';
import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/models/track.dart';
import '../../player/player_providers.dart';
import '../../player/video_layer.dart';
import '../../data/downloads/download_manager.dart';
import '../../l10n/l10n.dart';
import '../../widgets/app_backdrop.dart';
import '../../widgets/artwork.dart';
import '../../widgets/playlist_picker.dart';
import '../../widgets/track_tile.dart';
import '../../widgets/preparing_label.dart';
import 'queue_sheet.dart';
import 'sleep_timer.dart';
import 'video_stage.dart';

/// Pantalla completa "Reproduciendo".
class NowPlayingScreen extends ConsumerWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(mediaItemProvider).value;
    ref.watch(libraryRevisionProvider);
    final track = item == null ? null : ref.read(libraryProvider).enrich(Track.fromMediaItem(item));
    final preparing = ref.watch(preparingProvider).value;
    final radio = track?.isRadio ?? false;
    // Solo las de YouTube tienen video: ni la música del celular ni la radio.
    final hasVideo = track != null && track.isYoutube;
    final videoOn = hasVideo && ref.watch(videoModeProvider);

    return Scaffold(
      backgroundColor: AppColors.bg, // opaca: tapa la pantalla de abajo al subir
      body: Stack(
        children: [
          // Halo radial: colores de la carátula o el fondo elegido en Ajustes.
          Positioned.fill(child: NowPlayingBackdrop(trackId: track?.id)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _TopBar(
                    radio: radio,
                    radioName: ref.read(audioHandlerProvider).radioName,
                    onQueue: () => showQueueSheet(context),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, box) {
                        Widget artwork(double size) => videoOn ? VideoStage(track: track, size: size) : Hero(
                              tag: 'artwork',
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x8C000000), blurRadius: 40, offset: Offset(0, 18)),
                                  ],
                                ),
                                child: Artwork(track: track, size: size, radius: AppRadius.lg, large: true),
                              ),
                            );
                        final landscape = box.maxWidth > box.maxHeight;
                        final details = [
                          if (landscape && hasVideo) const Padding(padding: EdgeInsets.only(bottom: 14), child: VideoModeSwitch()),
                          _Titles(track: track),
                          const SizedBox(height: 18),
                          preparing != null
                              ? SizedBox(
                                  height: 60,
                                  child: Center(child: PreparingLabel(
                                    since: preparing.since,
                                    fontSize: 14,
                                    center: true,
                                    updatingEngine: preparing.updatingEngine,
                                  )),
                                )
                              : radio
                              ? const _LiveBadge()
                              : NowPlayingSeekBar(duration: item?.duration),
                          const SizedBox(height: 8),
                          _Controls(radio: radio),
                          const SizedBox(height: 8),
                          if (track != null && !radio) _Actions(track: track),
                          if (radio) const _StationInfo(),
                          const SizedBox(height: 12),
                        ];
                        // Acostado: carátula a la izquierda y controles a la derecha (se desplazan
                        // si no caben, p. ej. con letra grande).
                        if (landscape) {
                          final size = (box.maxHeight - 24).clamp(0.0, box.maxWidth * .42);
                          return Row(
                            children: [
                              artwork(size),
                              const SizedBox(width: 28),
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(
                                    child: Column(mainAxisSize: MainAxisSize.min, children: details),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        // Vertical: los controles toman su alto (como máximo el que deje 120 para la
                        // carátula; si no caben se desplazan) y la carátula ocupa lo que quede.
                        return Column(
                          children: [
                            if (hasVideo) const Padding(padding: EdgeInsets.only(top: 4), child: VideoModeSwitch()),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (_, c) => Center(
                                  child: artwork((c.maxWidth < c.maxHeight - 32 ? c.maxWidth : c.maxHeight - 32)
                                      .clamp(0.0, double.infinity)),
                                ),
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: (box.maxHeight - (hasVideo ? 170 : 120)).clamp(0.0, double.infinity)),
                              child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: details)),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.radio, required this.onQueue, this.radioName});
  final bool radio;

  /// "Radio de Pink Floyd" (si se inició una radio de canciones).
  final String? radioName;
  final VoidCallback onQueue;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: context.l10n.commonClose,
          icon: const Icon(LucideIcons.chevronDown, size: 28),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Text(
            radio ? context.l10n.playLiveRadio : (radioName?.toUpperCase() ?? context.l10n.playNowPlayingUpper),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w700,
              color: AppColors.textDim,
            ),
          ),
        ),
        // Temporizador para dormir (con cuenta regresiva si está activo).
        const SleepTimerButton(),
        if (!radio)
            IconButton(
                tooltip: context.l10n.queueTitle,
                icon: const Icon(LucideIcons.listMusic, size: 24),
                onPressed: onQueue,
              ),
      ],
    );
  }
}

class _Titles extends ConsumerWidget {
  const _Titles({required this.track});
  final Track? track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = track;
    ref.watch(radioRevisionProvider);
    final station = t != null && t.isRadio ? ref.read(audioHandlerProvider).currentStation : null;
    if (station != null) {
      final fav = ref.read(radioRepositoryProvider).isFavorite(station.uuid);
      return Row(
        children: [
          Expanded(child: _texts()),
          IconButton(
            tooltip: fav ? context.l10n.playUnfavoriteStation : context.l10n.playFavoriteStation,
            iconSize: 28,
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? AppColors.like : AppColors.textDim,
            ),
            onPressed: () => ref.read(radioRepositoryProvider).toggleFavorite(station),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: _texts()),
        if (t != null)
          IconButton(
            tooltip: t.liked ? context.l10n.trackUnlike : context.l10n.trackLike,
            iconSize: 28,
            icon: SafeSwitcher(
              duration: AppMotion.normal,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                t.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                key: ValueKey(t.liked),
                color: t.liked ? AppColors.like : AppColors.textDim,
              ),
            ),
            onPressed: () => ref.read(audioHandlerProvider).toggleLike(t),
          ),
      ],
    );
  }

  Widget _texts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          track?.title ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -.2),
        ),
        const SizedBox(height: 6),
        Text(
          artistLabel(track?.artist ?? ''),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, color: AppColors.textDim),
        ),
      ],
    );
  }
}

/// Barra de tiempo (también la usa el video a pantalla completa).
class NowPlayingSeekBar extends ConsumerStatefulWidget {
  const NowPlayingSeekBar({super.key, required this.duration});
  final Duration? duration;

  @override
  ConsumerState<NowPlayingSeekBar> createState() => _NowPlayingSeekBarState();
}

class _NowPlayingSeekBarState extends ConsumerState<NowPlayingSeekBar> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final pos = ref.watch(positionProvider).value ?? Duration.zero;
    final total = widget.duration ?? Duration.zero;
    final max = total.inMilliseconds.toDouble().clamp(1.0, double.infinity);
    final value = (_dragging ?? pos.inMilliseconds.toDouble()).clamp(0.0, max);
    return SizedBox(
      height: 60,
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(padding: EdgeInsets.zero),
            child: Slider(
              value: value,
              max: max,
              onChanged: total == Duration.zero ? null : (v) => setState(() => _dragging = v),
              onChangeEnd: (v) {
                ref.read(audioHandlerProvider).seek(Duration(milliseconds: v.round()));
                setState(() => _dragging = null);
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDuration(Duration(milliseconds: value.round())),
                style: const TextStyle(color: AppColors.textDim, fontSize: 12),
              ),
              Text(formatDuration(widget.duration), style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Controls extends ConsumerWidget {
  const _Controls({required this.radio});
  final bool radio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.read(audioHandlerProvider);
    final state = ref.watch(playbackStateProvider).value;
    final preparing = ref.watch(preparingProvider).value != null;
    final playing = state?.playing ?? false;
    final shuffle = state?.shuffleMode == AudioServiceShuffleMode.all;
    final repeat = state?.repeatMode ?? AudioServiceRepeatMode.none;
    final busy =
        preparing ||
        state?.processingState == AudioProcessingState.loading ||
        state?.processingState == AudioProcessingState.buffering;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (radio)
          const SizedBox(width: 48)
        else
          IconButton(
            tooltip: shuffle ? context.l10n.playShuffleOn : context.l10n.playShuffleOff,
            icon: Icon(LucideIcons.shuffle, size: 22, color: shuffle ? AppColors.accent : AppColors.textDim),
            onPressed: () => h.setShuffleMode(shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all),
          ),
        IconButton(
          tooltip: radio ? context.l10n.playPrevStation : context.l10n.playPrevious,
          iconSize: 34,
          icon: const Icon(LucideIcons.skipBack, fill: 1),
          onPressed: h.skipToPrevious,
        ),
        SizedBox(
          width: 76,
          height: 76,
          child: Material(
            color: AppColors.text,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: playing ? h.pause : h.play,
              child: Center(
                child: busy && playing
                    ? const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.bg),
                      )
                    : Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 34, color: AppColors.bg, fill: 1),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: radio ? context.l10n.playNextStation : context.l10n.playNext,
          iconSize: 34,
          icon: const Icon(LucideIcons.skipForward, fill: 1),
          onPressed: h.skipToNext,
        ),
        if (radio)
          const SizedBox(width: 48)
        else
          IconButton(
            tooltip: switch (repeat) {
              AudioServiceRepeatMode.one => context.l10n.playRepeatOne,
              AudioServiceRepeatMode.all => context.l10n.playRepeatAll,
              _ => context.l10n.playRepeatOff,
            },
            icon: Icon(
              repeat == AudioServiceRepeatMode.one ? LucideIcons.repeat1 : LucideIcons.repeat,
              size: 22,
              color: repeat == AudioServiceRepeatMode.none ? AppColors.textDim : AppColors.accent,
            ),
            onPressed: () => h.setRepeatMode(switch (repeat) {
              AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
              AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
              _ => AudioServiceRepeatMode.none,
            }),
          ),
      ],
    );
  }
}

/// Descargar, añadir a lista y más opciones de la canción actual.
class _Actions extends ConsumerWidget {
  const _Actions({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La canción que suena puede venir de una búsqueda sin saber si ya está descargada.
    ref.watch(libraryRevisionProvider);
    final track = ref.read(libraryProvider).enrich(this.track);
    final task = ref.watch(
      downloadManagerProvider.select((m) {
        final x = m.task(track.id);
        return x == null ? null : (x.status, x.progress.round());
      }),
    );
    final (IconData icon, String label, Color color) = track.isDownloaded
        ? (LucideIcons.circleCheck, context.l10n.trackDownloaded, AppColors.accent)
        : switch (task?.$1) {
            null => (LucideIcons.download, context.l10n.trackDownload, AppColors.textDim),
            DownloadStatus.queued => (LucideIcons.clock, context.l10n.trackQueued, AppColors.textDim),
            DownloadStatus.downloading => (
              LucideIcons.download,
              task!.$2 > 0 ? '${task.$2} %' : context.l10n.trackPreparing,
              AppColors.accent,
            ),
            DownloadStatus.processing => (LucideIcons.download, context.l10n.trackSaving, AppColors.accent),
            DownloadStatus.updatingEngine => (LucideIcons.refreshCw, context.l10n.trackUpdatingEngine, AppColors.accent),
            DownloadStatus.failed => (LucideIcons.rotateCw, context.l10n.commonRetry, AppColors.danger),
          };
    Widget action(IconData icon, String label, Color color, VoidCallback onTap) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(fontSize: 12, color: color)),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        // "Descargar" solo para canciones de YouTube (las del celular ya están guardadas).
        if (track.isYoutube) action(icon, label, color, () {
          if (track.isDownloaded || (task != null && task.$1 != DownloadStatus.failed)) {
            context.go('/biblioteca/descargas');
            Navigator.of(context).maybePop();
          } else {
            ref.read(downloadManagerProvider).enqueue([track]);
          }
        }),
        action(
          LucideIcons.listPlus,
          context.l10n.playAddToPlaylist,
          AppColors.textDim,
          () => showPlaylistPicker(context, ref, [track]),
        ),
        action(LucideIcons.micVocal, context.l10n.lyricsTitle, AppColors.textDim, () => context.push('/letra')),
        action(LucideIcons.ellipsis, context.l10n.playMore, AppColors.textDim, () => showTrackMenu(context, ref, track)),
      ],
    );
  }
}

/// En lugar de la barra de tiempo: la radio es en vivo.
class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 60,
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, size: 9, color: AppColors.danger),
            const SizedBox(width: 7),
            Text(
              context.l10n.playLive,
              style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w800, color: AppColors.danger),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Datos de la emisora que suena.
class _StationInfo extends ConsumerWidget {
  const _StationInfo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(mediaItemProvider);
    final s = ref.read(audioHandlerProvider).currentStation;
    if (s == null) return const SizedBox(height: 56);
    return SizedBox(
      height: 56,
      child: Center(
        child: Text(
          [s.name, if (s.details(withPlace: true).isNotEmpty) s.details(withPlace: true)].join('\n'),
          maxLines: 3,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textFaint, fontSize: 12, height: 1.4),
        ),
      ),
    );
  }
}

/// Fondo de "Reproduciendo": cambia suave de una canción a otra.
/// Fondo de Reproduciendo: el mismo de toda la app (Ajustes → Fondo). La pantalla lleva el
/// suyo propio porque sube por encima de las demás y debe taparlas mientras se desliza.
class NowPlayingBackdrop extends StatelessWidget {
  const NowPlayingBackdrop({super.key, required this.trackId});
  final String? trackId;

  @override
  Widget build(BuildContext context) => const AppBackdrop();
}
