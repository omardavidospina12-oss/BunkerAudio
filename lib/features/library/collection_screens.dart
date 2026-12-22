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
import '../../widgets/radio_actions.dart';
import 'collection_widgets.dart';
import 'library_filter_bar.dart';

/// Pantalla de una colección de canciones (me gusta, artista, álbum, género, mix), con la barra
/// "Filtrar en esta lista" (texto, género y orden) bajo la cabecera.
class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({
    super.key,
    required this.title,
    required this.tracks,
    this.kind,
    this.icon = LucideIcons.music,
    this.coverColor,
    this.empty,
    this.onRemove,
    this.removeLabel,
    this.banner,
    this.actions,
  });

  final String title;
  final List<Track> tracks;
  final String? kind;
  final IconData icon;
  final Gradient? coverColor;
  final EmptyMessage? empty;
  final void Function(Track)? onRemove;
  final String? removeLabel;

  /// Aviso bajo la cabecera (p. ej. pedir permiso de audio).
  final Widget? banner;
  final List<Widget>? actions;

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  var _filter = const LibraryFilter();

  @override
  Widget build(BuildContext context) {
    final all = widget.tracks;
    final tracks = applyLibraryFilter(ref.read(libraryProvider), all, _filter);
    return Scaffold(
      appBar: AppBar(actions: widget.actions),
      body: TrackScrollView(
        tracks: tracks,
        sort: _filter.sort,
        header: [
          SliverToBoxAdapter(
            child: CollectionHeader(
                title: widget.title, tracks: all, kind: widget.kind, icon: widget.icon, coverColor: widget.coverColor),
          ),
          if (widget.banner != null) SliverToBoxAdapter(child: widget.banner),
          if (all.isNotEmpty)
            SliverToBoxAdapter(
              child: LibraryFilterBar(
                filter: _filter,
                source: all,
                hint: context.l10n.filtHintHere,
                onChanged: (f) => setState(() => _filter = f),
              ),
            ),
          if (all.isEmpty && widget.empty != null) SliverToBoxAdapter(child: widget.empty),
          if (all.isNotEmpty && tracks.isEmpty)
            SliverToBoxAdapter(
              child: EmptyMessage(
                  icon: LucideIcons.searchX, title: context.l10n.filtNoResultsTitle, text: context.l10n.filtNoResultsText),
            ),
        ],
        itemBuilder: (_, i) => filteredTrackTile(ref, tracks, i, onRemove: widget.onRemove, removeLabel: widget.removeLabel),
      ),
    );
  }
}

const likedGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF5B4CF0), AppColors.like],
);

class LikedScreen extends ConsumerWidget {
  const LikedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final lib = ref.read(libraryProvider);
    return CollectionScreen(
      title: context.l10n.collLiked,
      kind: context.l10n.collAutoList,
      icon: Icons.favorite_rounded,
      coverColor: likedGradient,
      tracks: lib.likedSongs,
      onRemove: lib.toggleLike,
      removeLabel: context.l10n.collLikedRemove,
      empty: EmptyMessage(
        icon: LucideIcons.heart,
        title: context.l10n.collLikedEmptyTitle,
        text: context.l10n.collLikedEmptyText,
      ),
    );
  }
}

class ArtistScreen extends ConsumerWidget {
  const ArtistScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    return CollectionScreen(
      title: name,
      kind: context.l10n.collArtist,
      icon: LucideIcons.mic,
      tracks: ref.read(libraryProvider).songsByArtist(name),
      actions: [
        IconButton(
          tooltip: context.l10n.collStartRadio,
          icon: const Icon(LucideIcons.radio),
          onPressed: () => startArtistRadio(context, ref, name),
        ),
        IconButton(
          tooltip: context.l10n.collMoreOptions,
          icon: const Icon(LucideIcons.ellipsisVertical),
          onPressed: () => showArtistMenu(context, ref, name),
        ),
      ],
    );
  }
}

class AlbumScreen extends ConsumerWidget {
  const AlbumScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    return CollectionScreen(
      title: name,
      kind: context.l10n.collAlbum,
      icon: LucideIcons.disc3,
      tracks: ref.read(libraryProvider).songsByAlbum(name),
    );
  }
}

class GenreScreen extends ConsumerWidget {
  const GenreScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final lib = ref.read(libraryProvider);
    return CollectionScreen(
      title: name,
      kind: context.l10n.collGenre,
      icon: LucideIcons.tag,
      tracks: lib.songsByGenre(name),
      onRemove: (t) => lib.setGenre(t, null),
      removeLabel: context.l10n.collGenreRemove,
      empty: EmptyMessage(
        icon: LucideIcons.tag,
        title: context.l10n.collGenreEmptyTitle,
        text: context.l10n.collGenreEmptyText,
      ),
    );
  }
}

class MixScreen extends ConsumerWidget {
  const MixScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mixes = ref.watch(mixesProvider).value;
    final mix = mixes?.where((m) => m.id == id).firstOrNull;
    if (mix == null) return Scaffold(appBar: AppBar());
    return CollectionScreen(
      title: mix.title,
      kind: context.l10n.collMixKind(mix.subtitle),
      icon: LucideIcons.sparkles,
      tracks: ref.read(libraryProvider).enrichAll(mix.tracks),
    );
  }
}

/// Lista de artistas, álbumes o géneros.
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key, required this.kind});

  /// 'artistas', 'albumes' o 'generos'.
  final String kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final lib = ref.read(libraryProvider);
    final (title, icon, emptyText) = switch (kind) {
      'artistas' => (context.l10n.collArtists, LucideIcons.mic, context.l10n.collArtistsEmpty),
      'albumes' => (
          context.l10n.collAlbums,
          LucideIcons.disc3,
          context.l10n.collAlbumsEmpty
        ),
      _ => (context.l10n.collGenres, LucideIcons.tag, ''),
    };
    final AsyncValue<List<LibraryGroup>> groups = switch (kind) {
      'artistas' => AsyncData(lib.artists),
      'albumes' => AsyncData(lib.albums),
      _ => ref.watch(genresProvider),
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (kind == 'generos')
            IconButton(
              tooltip: context.l10n.collNewGenre,
              icon: const Icon(LucideIcons.plus),
              onPressed: () async {
                final name = await promptName(context, title: context.l10n.collNewGenre, action: context.l10n.commonCreate);
                if (name != null && name.isNotEmpty) await lib.createGenre(name);
              },
            ),
        ],
      ),
      body: switch (groups) {
        AsyncData(:final value) when value.isEmpty =>
          EmptyMessage(icon: icon, title: context.l10n.collEmptyTitle, text: emptyText),
        AsyncData(:final value) => ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: value.length,
            itemBuilder: (_, i) {
              final g = value[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                leading: CoverGrid(
                  ids: g.coverIds,
                  icon: icon,
                  radius: kind == 'artistas' ? 26 : null,
                ),
                title: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(countText(g.count)),
                onTap: () => context.push('/biblioteca/$kind/${Uri.encodeComponent(g.name)}'),
              );
            },
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
