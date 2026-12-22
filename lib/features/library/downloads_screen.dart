import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/downloads/download_manager.dart';
import '../../data/library/library_filter.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import '../../widgets/playlist_picker.dart';
import 'collection_widgets.dart';
import 'library_filter_bar.dart';

/// Descargas: la cola con su progreso y las canciones ya descargadas.
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  var _filter = const LibraryFilter();

  @override
  Widget build(BuildContext context) {
    ref.watch(libraryRevisionProvider);
    final manager = ref.watch(downloadManagerProvider);
    final lib = ref.read(libraryProvider);
    final all = lib.downloadedSongs;
    final done = applyLibraryFilter(lib, all, _filter);
    final tasks = manager.tasks;
    final failed = tasks.where((t) => t.status == DownloadStatus.failed).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.dlTitle),
        actions: [
          if (tasks.isNotEmpty)
            PopupMenuButton<String>(
              useRootNavigator: true, // por encima del mini reproductor
              icon: const Icon(LucideIcons.ellipsisVertical),
              onSelected: (v) async {
                if (v == 'cancel' &&
                    await confirm(context,
                        title: context.l10n.dlCancelTitle, text: context.l10n.dlCancelText, action: context.l10n.dlCancelAll)) {
                  await manager.cancelAll();
                }
                if (v == 'clear') manager.clearFailed();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'cancel', child: Text(context.l10n.dlCancelAll)),
                if (failed > 0) PopupMenuItem(value: 'clear', child: Text(context.l10n.dlClearFailed)),
              ],
            ),
        ],
      ),
      body: TrackScrollView(
        tracks: done,
        sort: _filter.sort,
        itemBuilder: (_, i) => filteredTrackTile(ref, done, i),
        header: [
          if (tasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Text(
                  manager.pending > 0 ? context.l10n.dlQueueHeader(countText(manager.pending)) : context.l10n.dlWithErrors,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            SliverList.builder(
              itemCount: tasks.length,
              itemBuilder: (_, i) => _TaskTile(task: tasks[i], manager: manager),
            ),
            const SliverToBoxAdapter(child: Divider(height: 24)),
          ],
          SliverToBoxAdapter(
            child: CollectionHeader(
              title: context.l10n.dlDownloaded,
              tracks: all,
              kind: context.l10n.dlOffline,
              icon: LucideIcons.circleArrowDown,
              extraInfo: context.l10n.dlFolder,
            ),
          ),
          if (all.isNotEmpty)
            SliverToBoxAdapter(
              child: LibraryFilterBar(
                filter: _filter,
                source: all,
                hint: context.l10n.filtHintHere,
                onChanged: (f) => setState(() => _filter = f),
              ),
            ),
          if (all.isEmpty)
            SliverToBoxAdapter(
              child: EmptyMessage(
                icon: LucideIcons.download,
                title: context.l10n.dlEmptyTitle,
                text: context.l10n.dlEmptyText,
              ),
            )
          else if (done.isEmpty)
            SliverToBoxAdapter(
              child: EmptyMessage(
                  icon: LucideIcons.searchX, title: context.l10n.filtNoResultsTitle, text: context.l10n.filtNoResultsText),
            ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.manager});
  final DownloadTask task;
  final DownloadManager manager;

  @override
  Widget build(BuildContext context) {
    final t = task.track;
    final failed = task.status == DownloadStatus.failed;
    final text = switch (task.status) {
      DownloadStatus.queued => context.l10n.dlQueued,
      DownloadStatus.downloading =>
        task.progress > 0 ? context.l10n.dlProgress(task.progress.round()) : context.l10n.dlPreparing,
      DownloadStatus.processing => context.l10n.dlSaving,
      DownloadStatus.updatingEngine => context.l10n.trackUpdatingEngine,
      DownloadStatus.failed => task.error ?? context.l10n.dlError,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
      child: Row(
        children: [
          Artwork(track: t, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: failed ? AppColors.danger : AppColors.textDim)),
                if (!failed) ...[
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: switch (task.status) {
                      DownloadStatus.queued => 0,
                      DownloadStatus.downloading => task.progress > 0 ? task.progress / 100 : null,
                      _ => null,
                    },
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ],
              ],
            ),
          ),
          if (failed)
            IconButton(tooltip: context.l10n.commonRetry, icon: const Icon(LucideIcons.rotateCw), onPressed: () => manager.retry(t.id)),
          IconButton(
            tooltip: failed ? context.l10n.dlRemove : context.l10n.commonCancel,
            icon: const Icon(LucideIcons.x),
            onPressed: () => manager.cancel(t.id),
          ),
        ],
      ),
    );
  }
}
