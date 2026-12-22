import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/library/library_filter.dart';
import '../../data/library/library_repository.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/playlist_picker.dart';
import '../../widgets/track_tile.dart';
import 'collection_widgets.dart';
import 'library_filter_bar.dart';

/// Una lista de reproducción: reproducir, renombrar, borrar, quitar y reordenar canciones.
class PlaylistScreen extends ConsumerStatefulWidget {
  const PlaylistScreen({super.key, required this.id});
  final int id;

  @override
  ConsumerState<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends ConsumerState<PlaylistScreen> {
  /// Orden local mientras se arrastra (para que no "salte" antes de guardar).
  List<PlaylistEntry>? _local;
  var _filter = const LibraryFilter();

  void _removeEntry(PlaylistEntry e, int i) {
    final lib = ref.read(libraryProvider);
    lib.removeFromPlaylist(e.itemId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.playlistRemoved(e.track.title)),
        action: SnackBarAction(
          label: context.l10n.playlistUndo,
          onPressed: () async {
            await lib.addToPlaylist(widget.id, e.track);
            final now = await lib.playlistTracks(widget.id);
            final ids = [for (final x in now) x.itemId];
            final moved = ids.removeLast();
            ids.insert(i.clamp(0, ids.length), moved);
            await lib.reorderPlaylist(widget.id, ids);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lists = ref.watch(playlistsProvider).value;
    final playlist = lists?.where((p) => p.id == widget.id).firstOrNull;
    final entries = _local ?? ref.watch(playlistTracksProvider(widget.id)).value;
    final lib = ref.read(libraryProvider);

    if (lists != null && playlist == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(context.l10n.playlistGone)));
    }
    final tracks = [for (final e in entries ?? const <PlaylistEntry>[]) e.track];
    // Con filtro u otro orden se muestra la lista filtrada (sin arrastrar para reordenar).
    final filtering = _filter.narrows || _filter.sort != LibrarySort.original;
    // Con su género (a mano, de la etiqueta o automático) para poder filtrar por él.
    final rich = lib.enrichAll(tracks);
    final byTrack = Map<Track, PlaylistEntry>.identity()
      ..addEntries([for (var i = 0; i < rich.length; i++) MapEntry(rich[i], entries![i])]);
    final shown = filtering ? applyLibraryFilter(lib, rich, _filter) : rich;
    final shownRich = shown;

    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<String>(
            useRootNavigator: true, // por encima del mini reproductor
            tooltip: context.l10n.playlistOptions,
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (v) async {
              if (v == 'rename') {
                final name = await promptName(context, title: context.l10n.playlistRenameTitle, initial: playlist?.name ?? '');
                if (name != null) await lib.renamePlaylist(widget.id, name);
              } else if (v == 'delete') {
                final ok = await confirm(context,
                    title: context.l10n.playlistDeleteTitle,
                    text: context.l10n.playlistDeleteText('${playlist?.name}'));
                if (!ok) return;
                await lib.deletePlaylist(widget.id);
                if (context.mounted) context.pop();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'rename', child: ListTile(leading: const Icon(LucideIcons.pencil), title: Text(context.l10n.playlistRename))),
              PopupMenuItem(value: 'delete', child: ListTile(leading: const Icon(LucideIcons.trash2), title: Text(context.l10n.playlistDeleteTitle))),
            ],
          ),
        ],
      ),
      body: entries == null
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: CollectionHeader(
                    title: playlist?.name ?? '',
                    tracks: lib.enrichAll(tracks),
                    kind: context.l10n.playlistKind,
                    icon: LucideIcons.listMusic,
                  ),
                ),
                if (entries.isNotEmpty)
                  SliverToBoxAdapter(
                    child: LibraryFilterBar(
                      filter: _filter,
                      source: rich,
                      hint: context.l10n.filtHintHere,
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                  ),
                if (entries.isEmpty)
                  SliverToBoxAdapter(
                    child: EmptyMessage(
                      icon: LucideIcons.listPlus,
                      title: context.l10n.playlistEmptyTitle,
                      text: context.l10n.playlistEmptyText,
                    ),
                  )
                else if (!filtering)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: Text(context.l10n.playlistReorderHint,
                          style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
                    ),
                  ),
                if (filtering) ...[
                  if (shown.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyMessage(
                          icon: LucideIcons.searchX,
                          title: context.l10n.filtNoResultsTitle,
                          text: context.l10n.filtNoResultsText),
                    ),
                  SliverFixedExtentList.builder(
                    itemExtent: trackRowExtent(context),
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final e = byTrack[shown[i]]!;
                      return filteredTrackTile(ref, shownRich, i,
                          onRemove: (_) => _removeEntry(e, entries.indexOf(e)));
                    },
                  ),
                ] else
                SliverReorderableList(
                  itemCount: entries.length,
                  onReorderItem: (from, to) {
                    final list = List.of(entries);
                    list.insert(to, list.removeAt(from));
                    setState(() => _local = list);
                    lib.reorderPlaylist(widget.id, [for (final e in list) e.itemId]).whenComplete(() {
                      if (mounted) setState(() => _local = null);
                    });
                  },
                  itemBuilder: (_, i) {
                    final e = entries[i];
                    void remove() => _removeEntry(e, i);

                    return Dismissible(
                      key: ValueKey(e.itemId),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: AppColors.danger,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(LucideIcons.trash2, color: Colors.white),
                      ),
                      onDismissed: (_) {
                        setState(() => _local = List.of(entries)..removeAt(i));
                        remove();
                        Future<void>.delayed(const Duration(milliseconds: 400), () {
                          if (mounted) setState(() => _local = null);
                        });
                      },
                      child: Material(
                        color: Colors.transparent,
                        child: TrackTile(
                          track: e.track,
                          onTap: () => playCollection(ref, lib.enrichAll(tracks), start: i),
                          onRemove: remove,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: context.l10n.collMoreOptions,
                                icon: const Icon(LucideIcons.ellipsisVertical, size: 20, color: AppColors.textDim),
                                onPressed: () => showTrackMenu(context, ref, e.track, onRemove: remove),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Padding(
                                  padding: EdgeInsets.fromLTRB(4, 12, 12, 12),
                                  child: Icon(LucideIcons.gripVertical, size: 20, color: AppColors.textFaint),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
    );
  }
}
