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
import 'collection_screens.dart';
import 'collection_widgets.dart';
import 'folders_screen.dart';
import 'library_filter_bar.dart';

/// Biblioteca: Tus me gusta, Descargas, En tu celular, Historial, listas, artistas, álbumes y géneros.
/// Arriba, la barra "Filtrar en tu biblioteca" (como en el escritorio): al escribir, elegir un
/// género o un orden, la pantalla muestra tus canciones filtradas en vez del resumen.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.initialFilter = const LibraryFilter(sort: LibrarySort.recent)});

  /// Para pruebas: filtro con el que se abre.
  final LibraryFilter initialFilter;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  static const _sorts = [LibrarySort.recent, LibrarySort.name, LibrarySort.artist, LibrarySort.mostPlayed];
  late var _filter = widget.initialFilter;
  List<Track>? _all;
  int _revision = -1;

  Future<void> _load() async {
    final songs = await ref.read(libraryProvider).searchableSongs();
    if (mounted) setState(() => _all = songs);
  }

  @override
  Widget build(BuildContext context) {
    final rev = ref.watch(libraryRevisionProvider).value ?? 0;
    if (rev != _revision) {
      _revision = rev;
      _load();
    }
    final lib = ref.read(libraryProvider);
    final pending = ref.watch(downloadManagerProvider.select((m) => m.pending));
    final playlists = ref.watch(playlistsProvider).value ?? const [];
    final genres = ref.watch(genresProvider).value ?? const [];
    final liked = lib.likedSongs;
    final downloaded = lib.downloadedSongs;

    Future<void> newPlaylist() async {
      final name = await promptName(context, title: context.l10n.playlistNew, action: context.l10n.commonCreate);
      if (name == null) return;
      final id = await lib.createPlaylist(name);
      if (context.mounted) context.push('/biblioteca/lista/$id');
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.libTitle),
        actions: [
          IconButton(tooltip: context.l10n.playlistNew, icon: const Icon(LucideIcons.plus), onPressed: newPlaylist),
        ],
      ),
      body: Column(
        children: [
          LibraryFilterBar(
            filter: _filter,
            source: _all,
            sorts: _sorts,
            hint: context.l10n.filtHintLibrary,
            onChanged: (f) => setState(() => _filter = f),
          ),
          Expanded(child: _filter.narrows || _filter.sort != _sorts.first ? _filtered() : _hub(context, lib, liked, downloaded, pending, playlists, genres, newPlaylist)),
        ],
      ),
    );
  }

  /// Tus canciones filtradas (celular, descargas, me gusta y listas).
  Widget _filtered() {
    final all = _all;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final tracks = applyLibraryFilter(ref.read(libraryProvider), all, _filter);
    if (tracks.isEmpty) {
      return ListView(children: [
        EmptyMessage(icon: LucideIcons.searchX, title: context.l10n.filtNoResultsTitle, text: context.l10n.filtNoResultsText),
      ]);
    }
    return TrackScrollView(
      tracks: tracks,
      sort: _filter.sort,
      header: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(countText(tracks.length), style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
          ),
        ),
      ],
      itemBuilder: (_, i) => filteredTrackTile(ref, tracks, i),
    );
  }

  Widget _hub(BuildContext context, LibraryRepository lib, List<Track> liked, List<Track> downloaded, int pending,
      List<Playlist> playlists, List<LibraryGroup> genres, Future<void> Function() newPlaylist) {
    return ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            // Las dos tarjetas con el mismo alto aunque una tenga más texto.
            child: IntrinsicHeight(
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _BigTile(
                    title: context.l10n.collLiked,
                    subtitle: countText(liked.length),
                    icon: Icons.favorite_rounded,
                    gradient: likedGradient,
                    onTap: () => context.push('/biblioteca/megusta'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BigTile(
                    title: context.l10n.dlTitle,
                    subtitle: pending > 0 ? context.l10n.libDownloadingCount(pending) : countText(downloaded.length),
                    icon: pending > 0 ? LucideIcons.loaderCircle : LucideIcons.circleArrowDown,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1B6FB5), AppColors.accent],
                    ),
                    onTap: () => context.push('/biblioteca/descargas'),
                  ),
                ),
              ],
            ),
            ),
          ),
          _Row(
            icon: LucideIcons.smartphone,
            title: context.l10n.libOnPhone,
            trailing: '${lib.offlineSongs.length}',
            onTap: () => context.push('/biblioteca/celular'),
          ),
          _Row(
            icon: LucideIcons.folder,
            title: context.l10n.libFolders,
            trailing: '${folderCount(ref)}',
            onTap: () => context.push('/biblioteca/carpetas'),
          ),
          _Row(icon: LucideIcons.history, title: context.l10n.histTitle, onTap: () => context.push('/biblioteca/historial')),
          _Row(
            icon: LucideIcons.mic,
            title: context.l10n.collArtists,
            trailing: '${lib.artists.length}',
            onTap: () => context.push('/biblioteca/artistas'),
          ),
          _Row(
            icon: LucideIcons.disc3,
            title: context.l10n.collAlbums,
            trailing: '${lib.albums.length}',
            onTap: () => context.push('/biblioteca/albumes'),
          ),
          _Row(
            icon: LucideIcons.tag,
            title: context.l10n.collGenres,
            trailing: '${genres.length}',
            onTap: () => context.push('/biblioteca/generos'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(context.l10n.libYourLists, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(onPressed: newPlaylist, icon: const Icon(LucideIcons.plus, size: 18), label: Text(context.l10n.libNew)),
              ],
            ),
          ),
          if (playlists.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(context.l10n.libListsEmpty,
                  style: const TextStyle(color: AppColors.textDim)),
            ),
          for (final p in playlists)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              leading: CoverGrid(ids: p.coverIds, icon: LucideIcons.listMusic),
              title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(context.l10n.libListSubtitle(countText(p.count))),
              onTap: () => context.push('/biblioteca/lista/${p.id}'),
            ),
        ],
    );
  }
}

class _BigTile extends StatelessWidget {
  const _BigTile({required this.title, required this.subtitle, required this.icon, required this.gradient, required this.onTap});
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: gradient),
          child: InkWell(
            onTap: onTap,
            // Alto mínimo 104; crece con la letra grande en vez de desbordarse.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 104),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: Colors.white, size: 26),
                    const SizedBox(height: 16),
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading: Icon(icon, color: AppColors.textDim),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailing != null) Text(trailing!, style: const TextStyle(color: AppColors.textFaint)),
            const SizedBox(width: 6),
            const Icon(LucideIcons.chevronRight, color: AppColors.textFaint, size: 20),
          ],
        ),
        onTap: onTap,
      );
}
