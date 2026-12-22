import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../../data/models/track.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import '../../widgets/playlist_picker.dart';

/// Portada de una colección: 1 carátula o mosaico de 4.
class CoverGrid extends StatelessWidget {
  const CoverGrid({super.key, required this.ids, this.size = 52, this.icon = LucideIcons.music, this.radius});

  final List<String> ids;
  final double size;
  final IconData icon;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final unique = ids.toSet().toList();
    Widget img(String id) => CoverImage(id: id, size: unique.length < 4 ? size : size / 2);
    final Widget child;
    if (unique.isEmpty) {
      child = DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.logoGradient),
        child: Icon(icon, color: Colors.white, size: size * .42),
      );
    } else if (unique.length < 4) {
      child = img(unique.first);
    } else {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var r = 0; r < 2; r++)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (var c = 0; c < 2; c++) Expanded(child: img(unique[r * 2 + c]))],
              ),
            ),
        ],
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? (size > 100 ? AppRadius.lg : AppRadius.sm)),
      child: SizedBox.square(dimension: size, child: child),
    );
  }
}

String countText(int n) => l10n.commonSongCount(n);

String totalDuration(List<Track> tracks) {
  final s = tracks.fold<int>(0, (a, t) => a + (t.duration?.inSeconds ?? 0));
  if (s == 0) return '';
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  return h > 0 ? l10n.collDurationHours(h, m) : l10n.collDurationMinutes(m);
}

/// Reproduce la colección (en orden o en aleatorio).
void playCollection(WidgetRef ref, List<Track> tracks, {bool shuffle = false, int start = 0}) {
  if (tracks.isEmpty) return;
  final h = ref.read(audioHandlerProvider);
  if (shuffle) {
    h.setShuffleMode(AudioServiceShuffleMode.all);
    h.playTracks(tracks, Random().nextInt(tracks.length));
  } else {
    if (h.playbackState.value.shuffleMode == AudioServiceShuffleMode.all && start == 0) {
      h.setShuffleMode(AudioServiceShuffleMode.none);
    }
    h.playTracks(tracks, start);
  }
}

/// Cabecera de una colección: portada, nombre, datos y botones.
class CollectionHeader extends ConsumerWidget {
  const CollectionHeader({
    super.key,
    required this.title,
    required this.tracks,
    this.coverIds,
    this.icon = LucideIcons.music,
    this.kind,
    this.extraInfo,
    this.coverColor,
  });

  final String title;
  final List<Track> tracks;
  final List<String>? coverIds;
  final IconData icon;

  /// "Lista", "Artista", "Mix"…
  final String? kind;
  final String? extraInfo;
  final Gradient? coverColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.read(downloadManagerProvider);
    // Solo se descargan las de YouTube (las del celular ya están en el celular).
    final missing = tracks.where((t) => t.isYoutube && !t.isOffline && downloads.task(t.id) == null).toList();
    final info = [countText(tracks.length), totalDuration(tracks), ?extraInfo].where((s) => s.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              coverColor != null
                  ? Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(gradient: coverColor, borderRadius: BorderRadius.circular(AppRadius.lg)),
                      child: Icon(icon, size: 48, color: Colors.white),
                    )
                  : CoverGrid(ids: coverIds ?? [for (final t in tracks.take(8)) t.id], size: 116, icon: icon),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kind != null)
                      Text(kind!.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: AppColors.textDim)),
                    const SizedBox(height: 4),
                    Text(title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
                    const SizedBox(height: 6),
                    Text(info, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: tracks.isEmpty ? null : () => playCollection(ref, tracks),
                  icon: const Icon(LucideIcons.play, size: 18, fill: 1),
                  label: Text(context.l10n.commonPlay),
                ),
              ),
              const SizedBox(width: 10),
              const SizedBox(width: 4),
              IconButton(
                tooltip: context.l10n.commonShuffle,
                onPressed: tracks.isEmpty ? null : () => playCollection(ref, tracks, shuffle: true),
                icon: const Icon(LucideIcons.shuffle),
              ),
              if (tracks.isNotEmpty) IconButton(
                tooltip: missing.isEmpty ? context.l10n.collAllDownloaded : context.l10n.collDownloadSongs(countText(missing.length)),
                onPressed: missing.isEmpty
                    ? null
                    : () {
                        final n = ref.read(downloadManagerProvider).enqueue(missing);
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.l10n.collDownloadingSnack(countText(n)))));
                      },
                icon: Icon(missing.isEmpty ? LucideIcons.circleCheck : LucideIcons.download,
                    color: missing.isEmpty ? AppColors.accent : null),
              ),
              IconButton(
                tooltip: context.l10n.collAddAllToList,
                onPressed: tracks.isEmpty ? null : () => showPlaylistPicker(context, ref, tracks),
                icon: const Icon(LucideIcons.listPlus),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mensaje para listas vacías.
class EmptyMessage extends StatelessWidget {
  const EmptyMessage({super.key, required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
        child: Column(
          children: [
            Icon(icon, size: 40, color: AppColors.textFaint),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
          ],
        ),
      );
}
