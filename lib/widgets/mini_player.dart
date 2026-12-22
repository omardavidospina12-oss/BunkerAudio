import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models/track.dart';
import '../player/player_providers.dart';
import 'artwork.dart';
import 'preparing_label.dart';

/// Reproductor pequeño encima de la barra inferior.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(mediaItemProvider).value;
    if (item == null) return const SizedBox.shrink();
    final track = Track.fromMediaItem(item);
    final state = ref.watch(playbackStateProvider).value;
    final preparing = ref.watch(preparingProvider).value;
    final handler = ref.read(audioHandlerProvider);
    final playing = state?.playing ?? false;
    final busy = preparing != null ||
        state?.processingState == AudioProcessingState.loading ||
        state?.processingState == AudioProcessingState.buffering;

    return GestureDetector(
      onTap: () => context.push('/reproduciendo'),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -200) context.push('/reproduciendo');
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 18, offset: Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 4, 6),
              child: Row(
                children: [
                  Hero(tag: 'artwork', child: Artwork(track: track, size: 44)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 2),
                        preparing != null
                            ? PreparingLabel(since: preparing.since, fontSize: 12, updatingEngine: preparing.updatingEngine)
                            : Text(track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: busy && playing
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.accent),
                          )
                        : IconButton(
                            tooltip: playing ? 'Pausar' : 'Reproducir',
                            icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 24),
                            onPressed: playing ? handler.pause : handler.play,
                          ),
                  ),
                  IconButton(
                    tooltip: 'Siguiente',
                    icon: const Icon(LucideIcons.skipForward, size: 22),
                    onPressed: handler.skipToNext,
                  ),
                ],
              ),
            ),
            _MiniProgress(duration: item.duration, hidden: preparing != null || track.isRadio),
          ],
        ),
      ),
    );
  }
}

class _MiniProgress extends ConsumerWidget {
  const _MiniProgress({required this.duration, required this.hidden});

  final Duration? duration;
  final bool hidden;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pos = ref.watch(positionProvider).value ?? Duration.zero;
    final total = duration?.inMilliseconds ?? 0;
    final v = hidden || total <= 0 ? 0.0 : (pos.inMilliseconds / total).clamp(0.0, 1.0);
    return LinearProgressIndicator(
      value: v,
      minHeight: 2,
      backgroundColor: AppColors.surface3,
      color: AppColors.accent,
    );
  }
}
