import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models/track.dart';
import '../../data/youtube/browse_models.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import '../../widgets/radio_actions.dart';
import '../../widgets/track_tile.dart';
import '../library/collection_widgets.dart';
import 'search_screen.dart';

/// Artista de YouTube: sus canciones más conocidas, sus álbumes y su radio.
class YtArtistScreen extends ConsumerStatefulWidget {
  const YtArtistScreen({super.key, required this.artist});
  final YtArtist artist;

  @override
  ConsumerState<YtArtistScreen> createState() => _YtArtistScreenState();
}

class _YtArtistScreenState extends ConsumerState<YtArtistScreen> {
  late Future<List<Track>> _songs;
  late Future<List<YtPlaylist>> _albums;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final yt = ref.read(youtubeRepositoryProvider);
    final name = widget.artist.name;
    _songs = yt.searchPage(name, 0).then((found) {
      final songs = found.where((t) => !t.isLong).toList();
      final own = songs.where((t) => sameArtist(t.artist, name)).toList();
      // Si casi nada coincide con el nombre (nombres raros), se muestran todas.
      return own.length >= 5 ? own : songs;
    });
    _albums = yt.artistAlbums(widget.artist.id);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.artist;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: context.l10n.searchMoreOptions,
            icon: const Icon(LucideIcons.ellipsisVertical),
            onPressed: () => showArtistMenu(context, ref, a.name),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                children: [
                  SizedBox.square(
                    dimension: 132,
                    child: ClipOval(
                      child: a.thumbnail == null
                          ? const CoverPlaceholder(size: 132, icon: LucideIcons.mic)
                          : CachedNetworkImage(imageUrl: a.thumbnail!, width: 132, height: 132, fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(a.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                  const SizedBox(height: 4),
                  Text(a.followersText, style: const TextStyle(color: AppColors.textDim)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => startArtistRadio(context, ref, a.name),
                          icon: const Icon(LucideIcons.radio, size: 18),
                          label: Text(context.l10n.ytStartRadio),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FutureBuilder<List<Track>>(
                          future: _songs,
                          builder: (_, snap) => OutlinedButton.icon(
                            onPressed: (snap.data?.isEmpty ?? true) ? null : () => playCollection(ref, snap.data!),
                            icon: const Icon(LucideIcons.play, size: 18),
                            label: Text(context.l10n.commonPlay),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _Title(context.l10n.ytSongs),
          FutureBuilder<List<Track>>(
            future: _songs,
            builder: (_, snap) {
              if (snap.hasError) return _Error(text: '${snap.error}', onRetry: () => setState(_load));
              final songs = snap.data;
              if (songs == null) return const _Loading();
              return SliverList.builder(
                itemCount: songs.length,
                itemBuilder: (_, i) => TrackTile(track: songs[i], onTap: () => playCollection(ref, songs, start: i)),
              );
            },
          ),
          FutureBuilder<List<YtPlaylist>>(
            future: _albums,
            builder: (_, snap) {
              final albums = snap.data;
              if (snap.hasError || (albums != null && albums.isEmpty)) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverMainAxisGroup(
                slivers: [
                  _Title(context.l10n.ytAlbumsAndSingles),
                  if (albums == null)
                    const _Loading()
                  else
                    SliverList.builder(itemCount: albums.length, itemBuilder: (_, i) => PlaylistTile(playlist: albums[i])),
                ],
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

/// Lista o álbum de YouTube.
class YtPlaylistScreen extends ConsumerStatefulWidget {
  const YtPlaylistScreen({super.key, required this.playlist});
  final YtPlaylist playlist;

  @override
  ConsumerState<YtPlaylistScreen> createState() => _YtPlaylistScreenState();
}

class _YtPlaylistScreenState extends ConsumerState<YtPlaylistScreen> {
  late Future<List<Track>> _tracks = ref.read(youtubeRepositoryProvider).playlistTracks(widget.playlist);

  @override
  Widget build(BuildContext context) {
    final p = widget.playlist;
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<List<Track>>(
        future: _tracks,
        builder: (_, snap) {
          final tracks = snap.data ?? const <Track>[];
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: CollectionHeader(
                  title: p.title,
                  tracks: tracks,
                  kind: p.isAlbum ? context.l10n.searchAlbum : context.l10n.ytPlaylistKind,
                  icon: p.isAlbum ? LucideIcons.discAlbum : LucideIcons.listMusic,
                  extraInfo: p.owner,
                ),
              ),
              if (snap.hasError)
                _Error(
                  text: '${snap.error}',
                  onRetry: () => setState(() => _tracks = ref.read(youtubeRepositoryProvider).playlistTracks(p)),
                )
              else if (!snap.hasData)
                const _Loading()
              else if (tracks.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyMessage(
                    icon: LucideIcons.listX,
                    title: context.l10n.ytEmptyPlaylist,
                    text: context.l10n.ytEmptyPlaylistText,
                  ),
                )
              else
                SliverList.builder(
                  itemCount: tracks.length,
                  itemBuilder: (_, i) => TrackTile(track: tracks[i], onTap: () => playCollection(ref, tracks, start: i)),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
          child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
        ),
      );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
        ),
      );
}

class _Error extends StatelessWidget {
  const _Error({required this.text, required this.onRetry});
  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
            ],
          ),
        ),
      );
}
