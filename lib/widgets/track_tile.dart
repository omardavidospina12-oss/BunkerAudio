import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/format.dart';
import '../core/title_parser.dart';
import '../data/downloads/download_manager.dart';
import '../data/models/track.dart';
import '../features/search/search_screen.dart';
import '../l10n/l10n.dart';
import '../player/player_providers.dart';
import 'artwork.dart';
import 'playlist_picker.dart';
import 'radio_actions.dart';
import 'app_sheet.dart';

/// Fila de canción: carátula, título, artista · duración, estado y menú.
class TrackTile extends ConsumerWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.onRemove,
    this.removeLabel,
    this.trailing,
    this.subtitle,
  });

  final Track track;
  final VoidCallback onTap;

  /// "Quitar de esta lista" en el menú (listas de reproducción).
  final VoidCallback? onRemove;
  final String? removeLabel;

  /// Reemplaza el botón de menú (p. ej. el asa para reordenar).
  final Widget? trailing;

  /// Texto debajo del título (por defecto: artista · duración).
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final t = ref.read(libraryProvider).enrich(track);
    final isCurrent = ref.watch(mediaItemProvider.select((m) => m.value?.id == t.id));
    final dl = ref.watch(downloadManagerProvider.select((m) {
      final task = m.task(t.id);
      return task == null ? null : (task.status, task.progress.round());
    }));

    return InkWell(
      onTap: onTap,
      onLongPress: () => showTrackMenu(context, ref, t, onRemove: onRemove, removeLabel: removeLabel),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Artwork(track: t, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: isCurrent ? AppColors.accent : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (t.label != null) ...[_LabelChip(t.label!), const SizedBox(width: 6)],
                      if (t.isLocal) ...[
                        const Icon(LucideIcons.smartphone, size: 14, color: AppColors.accent),
                        const SizedBox(width: 4),
                      ] else if (t.isDownloaded) ...[
                        const Icon(LucideIcons.circleArrowDown, size: 14, color: AppColors.accent),
                        const SizedBox(width: 4),
                      ] else if (dl != null) ...[
                        _DownloadBadge(status: dl.$1, progress: dl.$2),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          subtitle ??
                              [artistLabel(t.artist), if (t.duration != null) formatDuration(t.duration)].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.textDim),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (t.liked)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Icons.favorite_rounded, size: 18, color: AppColors.like),
              ),
            trailing ??
                IconButton(
                  tooltip: context.l10n.trackMoreOptions,
                  icon: const Icon(LucideIcons.ellipsisVertical, size: 20, color: AppColors.textDim),
                  onPressed: () => showTrackMenu(context, ref, t, onRemove: onRemove, removeLabel: removeLabel),
                ),
          ],
        ),
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const _LabelChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: text == 'En vivo' ? const Color(0x33F0457A) : const Color(0x33F5B041),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          trackLabelText(text),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: text == 'En vivo' ? AppColors.like : AppColors.warn,
          ),
        ),
      );
}

class _DownloadBadge extends StatelessWidget {
  const _DownloadBadge({required this.status, required this.progress});
  final DownloadStatus status;
  final int progress;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (status) {
      DownloadStatus.queued => (context.l10n.trackQueued, AppColors.textFaint),
      DownloadStatus.downloading => (progress > 0 ? '$progress %' : context.l10n.trackPreparing, AppColors.accent),
      DownloadStatus.processing => (context.l10n.trackSaving, AppColors.accent),
      DownloadStatus.updatingEngine => (context.l10n.trackUpdatingEngine, AppColors.accent),
      DownloadStatus.failed => (context.l10n.trackDownloadError, AppColors.danger),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(status == DownloadStatus.failed ? LucideIcons.circleAlert : LucideIcons.download, size: 13, color: color),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

/// Etiqueta de video largo para mostrar (el valor interno 'En vivo' / 'Álbum completo' no se traduce).
String trackLabelText(String label) => label == 'En vivo' ? l10n.trackLabelLive : l10n.trackLabelFullAlbum;

/// Menú de una canción (también se abre con pulsación larga).
Future<void> showTrackMenu(BuildContext context, WidgetRef ref, Track track,
    {VoidCallback? onRemove, String? removeLabel}) {
  final handler = ref.read(audioHandlerProvider);
  final library = ref.read(libraryProvider);
  final downloads = ref.read(downloadManagerProvider);
  final messenger = ScaffoldMessenger.of(context);
  final t = library.enrich(track);
  final task = downloads.task(t.id);
  final s = context.l10n;
  void snack(String text) => messenger.showSnackBar(SnackBar(content: Text(text)));

  return showAppSheet<void>(
      scroll: false,
    context: context,
    builder: (ctx) {
      void close() => Navigator.pop(ctx);
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Artwork(track: t, size: 44),
                title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [artistLabel(t.artist), ?t.album].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(t.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: t.liked ? AppColors.like : null),
                title: Text(t.liked ? s.trackUnlike : s.trackLike),
                onTap: () async {
                  close();
                  final liked = await handler.toggleLike(t);
                  snack(liked ? s.trackLiked : s.trackUnliked);
                },
              ),
              if (t.isLocal)
                const SizedBox.shrink() // del celular: no se descarga ni se borra desde aquí
              else if (t.isDownloaded)
                ListTile(
                  leading: const Icon(LucideIcons.trash2),
                  title: Text(s.trackDeleteDownload),
                  subtitle: Text(s.trackDeleteDownloadHint),
                  onTap: () async {
                    close();
                    await downloads.deleteDownload(t);
                    snack(s.trackDownloadDeleted);
                  },
                )
              else if (task != null && task.status != DownloadStatus.failed)
                ListTile(
                  leading: const Icon(LucideIcons.circleX),
                  title: Text(s.trackCancelDownload),
                  onTap: () {
                    close();
                    downloads.cancel(t.id);
                  },
                )
              else
                ListTile(
                  leading: const Icon(LucideIcons.download),
                  title: Text(task == null ? s.trackDownload : s.trackRetryDownload),
                  subtitle: t.isLong ? Text('${trackLabelText(t.label!)} · ${formatDuration(t.duration)}') : null,
                  onTap: () {
                    close();
                    downloads.enqueue([t]);
                    snack(s.trackDownloading(t.title));
                  },
                ),
              ListTile(
                leading: const Icon(LucideIcons.listPlus),
                title: Text(s.trackAddToPlaylist),
                onTap: () {
                  close();
                  showPlaylistPicker(context, ref, [t]);
                },
              ),
              if (onRemove != null)
                ListTile(
                  leading: const Icon(LucideIcons.listMinus),
                  title: Text(removeLabel ?? s.trackRemoveFromPlaylist),
                  onTap: () {
                    close();
                    onRemove();
                  },
                ),
              ListTile(
                leading: const Icon(LucideIcons.listStart),
                title: Text(s.trackPlayNext),
                onTap: () {
                  close();
                  handler.playNext(t);
                  snack(s.trackPlayNextDone);
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.listEnd),
                title: Text(s.trackAddToQueue),
                onTap: () {
                  close();
                  handler.addToQueue(t);
                  snack(s.trackAddToQueueDone);
                },
              ),
              if (!t.isRadio)
                ListTile(
                  leading: const Icon(LucideIcons.radio),
                  title: Text(s.trackStartRadio),
                  subtitle: Text(s.trackStartRadioHint),
                  onTap: () {
                    close();
                    startTrackRadio(context, ref, t);
                  },
                ),
              ListTile(
                leading: const Icon(LucideIcons.tag),
                title: Text(s.trackGenre),
                subtitle: Text(t.genre ?? s.trackNoGenre),
                onTap: () {
                  close();
                  showGenrePicker(context, ref, t);
                },
              ),
              if (t.artist != 'Artista desconocido') ...[
                ListTile(
                  leading: const Icon(LucideIcons.mic),
                  title: Text(s.trackMoreFrom(t.artist)),
                  onTap: () {
                    close();
                    goSearch(context, t.artist);
                  },
                ),
                ListTile(
                  leading: const Icon(LucideIcons.radioTower),
                  title: Text(s.trackArtistRadio(splitArtists(t.artist).firstOrNull ?? t.artist)),
                  onTap: () {
                    close();
                    startArtistRadio(context, ref, splitArtists(t.artist).firstOrNull ?? t.artist);
                  },
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
