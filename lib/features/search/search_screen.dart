import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_settings.dart';
import '../../data/library/library_filter.dart';
import '../../data/models/track.dart';
import '../../data/youtube/browse_models.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import '../../widgets/radio_actions.dart';
import '../../widgets/track_tile.dart';

/// Dónde se busca: en todo (primero lo tuyo, luego YouTube), solo en tu música o solo en YouTube.
enum SearchScope { all, mine, youtube }

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.query, this.scope});

  /// Búsqueda pedida desde otra pantalla (/buscar?q=...).
  final String? query;

  /// Para pruebas: dónde buscar (/buscar?en=mine).
  final SearchScope? scope;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

/// Álbumes de la búsqueda: los oficiales del artista que más coincide.
typedef _Albums = ({YtArtist? artist, List<YtPlaylist> albums});

class _SearchScreenState extends ConsumerState<SearchScreen> with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final TabController _tabs = TabController(length: 4, vsync: this)..addListener(_onTab);
  String? _query;
  int _token = 0;
  late var _scope = widget.scope ?? SearchScope.all;
  String? _ytQuery; // lo último que se buscó en YouTube

  // Tu música (celular, descargas, me gusta y listas): se busca al instante, sin internet.
  List<Track>? _mine;
  int _mineRevision = -1;

  // Canciones, por páginas (scroll infinito).
  final _songs = <Track>[];
  final _long = <Track>[]; // álbumes completos y conciertos: van a la pestaña Álbumes
  final _seen = <String>{};
  int _page = 0;
  bool _loadingSongs = false;
  bool _songsDone = false;
  String? _songsError;

  // Las otras pestañas se buscan al abrirlas.
  Future<List<YtArtist>>? _artists;
  Future<List<YtPlaylist>>? _playlists;
  Future<_Albums>? _albums;

  static const _maxPages = 10; // 200 resultados

  @override
  void initState() {
    super.initState();
    _runFromRoute();
  }

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    if (widget.query != old.query || widget.scope != old.scope) _runFromRoute();
  }

  void _runFromRoute() {
    if (widget.scope != null) _scope = widget.scope!;
    final q = widget.query?.trim();
    if (q != null && q.isNotEmpty && q != _query) {
      _controller.text = q;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(q));
    }
  }

  Future<void> _loadMine() async {
    final songs = await ref.read(libraryProvider).searchableSongs();
    if (mounted) setState(() => _mine = songs);
  }

  /// Tus canciones que coinciden con [q] (las más recientes primero).
  List<Track> _mineMatches(String q) {
    if (searchWords(q).isEmpty) return const [];
    return applyLibraryFilter(
        ref.read(libraryProvider), _mine ?? const [], LibraryFilter(query: q, sort: LibrarySort.recent));
  }

  void _setScope(SearchScope scope) {
    if (scope == _scope) return;
    setState(() => _scope = scope);
    final text = _controller.text.trim();
    // Al pasar a YouTube (o a Todo) se busca lo escrito si aún no se había buscado.
    if (scope != SearchScope.mine && text.isNotEmpty && (text != _query || _ytQuery != text)) _search(text);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _tabs.dispose();
    super.dispose();
  }

  void _search(String raw) {
    final q = raw.trim();
    if (q.isEmpty) return;
    _focus.unfocus();
    ref.read(appSettingsProvider.notifier).addRecentSearch(q);
    if (_scope == SearchScope.mine) {
      setState(() => _query = q); // en tu música no se busca en YouTube
      return;
    }
    setState(() {
      _query = q;
      _ytQuery = q;
      _token++;
      _songs.clear();
      _long.clear();
      _seen.clear();
      _page = 0;
      _songsDone = false;
      _songsError = null;
      _loadingSongs = false;
      _artists = null;
      _playlists = null;
      _albums = null;
    });
    _tabs.index = 0;
    _loadMore();
  }

  /// Siguiente página de canciones.
  Future<void> _loadMore() async {
    final q = _query;
    if (q == null || _loadingSongs || _songsDone) return;
    final token = _token;
    final page = _page;
    setState(() {
      _loadingSongs = true;
      _songsError = null;
    });
    try {
      final found = await ref.read(youtubeRepositoryProvider).searchPage(q, page);
      if (token != _token || !mounted) return;
      final fresh = found.where((t) => _seen.add(t.id)).toList();
      setState(() {
        _page++;
        _songs.addAll(fresh.where((t) => !t.isLong));
        _long.addAll(fresh.where((t) => t.isLong));
        _songsDone = fresh.isEmpty || _page >= _maxPages;
        _loadingSongs = false;
      });
      // Precarga especulativa: el primer resultado suele ser el que se toca.
      if (page == 0 && _songs.isNotEmpty && ref.read(appSettingsProvider).prefetchSearch) {
        ref.read(youtubeRepositoryProvider).prefetch(_songs.first.id);
      }
      // Pocas canciones en la primera página (muchos álbumes completos): se pide otra ya.
      if (_songs.length < 15 && !_songsDone) _loadMore();
    } catch (e) {
      if (token != _token || !mounted) return;
      setState(() {
        _songsError = '$e';
        _loadingSongs = false;
      });
    }
  }

  void _onTab() {
    final q = _query;
    if (q == null) return;
    final yt = ref.read(youtubeRepositoryProvider);
    switch (_tabs.index) {
      case 1:
        _artists ??= yt.searchArtists(q);
      case 2:
        _playlists ??= yt.searchPlaylists(q);
      case 3:
        _albums ??= () async {
          final artists = await (_artists ??= yt.searchArtists(q));
          // El artista buscado; si la búsqueda no es un artista, el primero verificado.
          final a = artists.where((a) => sameArtist(a.name, q)).firstOrNull ??
              artists.where((a) => a.verified).firstOrNull;
          if (a == null) return (artist: null, albums: const <YtPlaylist>[]);
          return (artist: a, albums: await yt.artistAlbums(a.id));
        }();
    }
    setState(() {});
  }

  void _retryTab(int i) {
    setState(() {
      if (i == 1) _artists = null;
      if (i == 2) _playlists = null;
      if (i == 3) _albums = null;
    });
    _onTab();
  }

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(appSettingsProvider.select((s) => s.recentSearches));
    final rev = ref.watch(libraryRevisionProvider).value ?? 0;
    if (rev != _mineRevision) {
      _mineRevision = rev;
      _loadMine();
    }
    final mine = _scope == SearchScope.mine;
    final searching = !mine && _ytQuery != null;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: 16,
        title: TextField(
          controller: _controller,
          focusNode: _focus,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          // En "Mi música" los resultados salen mientras escribes.
          onChanged: (_) {
            if (mine) setState(() {});
          },
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            hintText: mine ? context.l10n.searchMineHint : context.l10n.searchHint,
            prefixIcon: const Icon(LucideIcons.search, size: 20, color: AppColors.textDim),
            suffixIcon: ListenableBuilder(
              listenable: _controller,
              builder: (_, _) => _controller.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: context.l10n.searchClear,
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () {
                        _controller.clear();
                        _focus.requestFocus();
                        if (mine) setState(() {});
                      },
                    ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _ScopeBar(scope: _scope, onChanged: _setScope),
          if (searching)
            Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.accent,
                labelColor: AppColors.accent,
                unselectedLabelColor: AppColors.textDim,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                tabs: [
                  Tab(text: context.l10n.searchTabSongs),
                  Tab(text: context.l10n.searchTabArtists),
                  Tab(text: context.l10n.searchTabPlaylists),
                  Tab(text: context.l10n.searchTabAlbums),
                ],
              ),
            ),
          Expanded(
            child: mine
                ? _mineResults()
                : !searching
                    ? _Recent(
                        recent: recent,
                        onPick: (q) {
                          _controller.text = q;
                          _search(q);
                        },
                      )
                    : TabBarView(
                        controller: _tabs,
                        children: [
                          _songsTab(),
                          _futureTab<List<YtArtist>>(_artists, 1, _artistsList),
                          _futureTab<List<YtPlaylist>>(_playlists, 2, _playlistsList),
                          _futureTab<_Albums>(_albums, 3, _albumsList),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- canciones

  void _play(int i) => ref.read(audioHandlerProvider).playTracks(List.of(_songs), i);

  /// En "Todo": primero "En tu música" (hasta 5) y debajo lo de YouTube.
  Widget _songsTab() {
    final local = _scope == SearchScope.all ? _mineMatches(_ytQuery ?? '') : const <Track>[];
    final shown = local.take(5).toList();
    final head = <Widget>[
      if (local.isNotEmpty) ...[
        _SectionLabel(context.l10n.searchInYourMusic),
        for (var i = 0; i < shown.length; i++)
          TrackTile(track: shown[i], onTap: () => ref.read(audioHandlerProvider).playTracks(local, i)),
        if (local.length > shown.length)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _setScope(SearchScope.mine),
                icon: const Icon(LucideIcons.chevronRight, size: 18),
                label: Text(context.l10n.searchSeeAllMine(local.length)),
              ),
            ),
          ),
        _SectionLabel(context.l10n.searchFromYoutube),
      ],
    ];
    Widget? state;
    if (_songs.isEmpty) {
      if (_songsError != null) {
        state = _Message(
          icon: LucideIcons.circleAlert,
          title: context.l10n.searchFailed,
          text: _songsError!,
          action: FilledButton(onPressed: _loadMore, child: Text(context.l10n.commonRetry)),
        );
      } else if (_loadingSongs || !_songsDone) {
        state = _Message(icon: LucideIcons.search, title: context.l10n.searchSearching, text: '', loading: true);
      } else {
        state = _Message(icon: LucideIcons.searchX, title: context.l10n.searchNoResults, text: context.l10n.searchTryOtherWords);
      }
      if (head.isEmpty) return state;
      return ListView(padding: const EdgeInsets.only(top: 4, bottom: 16), children: [...head, state]);
    }
    return NotificationListener<ScrollNotification>(
      // Scroll infinito: cerca del final se pide la siguiente página.
      onNotification: (n) {
        if (n.metrics.extentAfter < 900) _loadMore();
        return false;
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        itemCount: head.length + _songs.length + 1,
        itemBuilder: (_, i) {
          if (i < head.length) return head[i];
          i -= head.length;
          if (i < _songs.length) return TrackTile(track: _songs[i], onTap: () => _play(i));
          return _Footer(
            loading: _loadingSongs,
            done: _songsDone,
            error: _songsError,
            onRetry: _loadMore,
            count: _songs.length,
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- mi música

  /// "Mi música": solo lo tuyo, mientras escribes y sin internet.
  Widget _mineResults() {
    final q = _controller.text.trim();
    if (_mine == null) return _Message(icon: LucideIcons.search, title: context.l10n.searchSearching, text: '', loading: true);
    if (q.isEmpty) {
      return _Message(
        icon: LucideIcons.library,
        title: context.l10n.searchMineStartTitle,
        text: context.l10n.searchMineStartText,
      );
    }
    final list = _mineMatches(q);
    if (list.isEmpty) {
      return _Message(
        icon: LucideIcons.searchX,
        title: context.l10n.searchMineNoneTitle,
        text: context.l10n.searchMineNoneText,
        action: FilledButton.icon(
          onPressed: () => _setScope(SearchScope.youtube),
          icon: const Icon(LucideIcons.search, size: 18),
          label: Text(context.l10n.searchMineOnYoutube),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      itemCount: list.length + 1,
      itemBuilder: (_, i) => i == 0
          ? _SectionLabel(context.l10n.searchInYourMusic)
          : TrackTile(track: list[i - 1], onTap: () => ref.read(audioHandlerProvider).playTracks(list, i - 1)),
    );
  }

  // ---------------------------------------------------------------- otras pestañas

  Widget _futureTab<T>(Future<T>? future, int tab, Widget Function(T) builder) {
    if (future == null) {
      return _Message(icon: LucideIcons.search, title: context.l10n.searchSearching, text: '', loading: true);
    }
    return FutureBuilder<T>(
      future: future,
      builder: (_, snap) {
        if (snap.hasError) {
          return _Message(
            icon: LucideIcons.circleAlert,
            title: context.l10n.searchFailed,
            text: '${snap.error}',
            action: FilledButton(onPressed: () => _retryTab(tab), child: Text(context.l10n.commonRetry)),
          );
        }
        if (!snap.hasData) {
          return _Message(icon: LucideIcons.search, title: context.l10n.searchSearching, text: '', loading: true);
        }
        return builder(snap.data as T);
      },
    );
  }

  Widget _artistsList(List<YtArtist> artists) {
    if (artists.isEmpty) {
      return _Message(icon: LucideIcons.userX, title: context.l10n.searchNoArtists, text: context.l10n.searchTryOtherWords);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: artists.length,
      itemBuilder: (_, i) {
        final a = artists[i];
        return ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          leading: _RoundImage(url: a.thumbnail, size: 56, icon: LucideIcons.mic),
          title: Row(
            children: [
              Flexible(
                child: Text(a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              ),
              if (a.verified) ...[
                const SizedBox(width: 6),
                const Icon(LucideIcons.badgeCheck, size: 16, color: AppColors.accent),
              ],
            ],
          ),
          subtitle: Text(a.followersText, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
          trailing: IconButton(
            tooltip: context.l10n.searchMoreOptions,
            icon: const Icon(LucideIcons.ellipsisVertical, size: 20, color: AppColors.textDim),
            onPressed: () => showArtistMenu(context, ref, a.name, channel: a),
          ),
          onTap: () => openYtArtist(context, a),
          onLongPress: () => showArtistMenu(context, ref, a.name, channel: a),
        );
      },
    );
  }

  Widget _playlistsList(List<YtPlaylist> lists) {
    if (lists.isEmpty) {
      return _Message(icon: LucideIcons.listX, title: context.l10n.searchNoPlaylists, text: context.l10n.searchTryOtherWords);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: lists.length,
      itemBuilder: (_, i) => PlaylistTile(playlist: lists[i]),
    );
  }

  Widget _albumsList(_Albums data) {
    final albums = data.albums;
    if (albums.isEmpty && _long.isEmpty) {
      return _Message(
        icon: LucideIcons.discAlbum,
        title: context.l10n.searchNoAlbums,
        text: context.l10n.searchNoAlbumsText,
      );
    }
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 16),
      children: [
        if (albums.isNotEmpty) ...[
          _SectionLabel(context.l10n.searchAlbumsOf(data.artist!.name)),
          for (final a in albums) PlaylistTile(playlist: a),
        ],
        if (_long.isNotEmpty) ...[
          _SectionLabel(context.l10n.searchLongVideos),
          for (final t in _long)
            TrackTile(track: t, onTap: () => ref.read(audioHandlerProvider).playTracks([t], 0)),
        ],
      ],
    );
  }
}

/// Lista o álbum de YouTube.
class PlaylistTile extends StatelessWidget {
  const PlaylistTile({super.key, required this.playlist});
  final YtPlaylist playlist;

  @override
  Widget build(BuildContext context) {
    final p = playlist;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      // Tamaño fijo: el degradado sin carátula no tiene tamaño propio y ocuparía toda la fila.
      leading: SizedBox.square(
        dimension: 56,
        child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: p.thumbnail == null
            ? CoverPlaceholder(size: 56, icon: p.isAlbum ? LucideIcons.discAlbum : LucideIcons.listMusic)
            : CachedNetworkImage(
                imageUrl: p.thumbnail!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => const CoverPlaceholder(size: 56, icon: LucideIcons.listMusic),
              ),
        ),
      ),
      title: Text(p.title,
          maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        [p.isAlbum ? context.l10n.searchAlbum : context.l10n.searchPlaylist, ?p.owner].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textDim, fontSize: 13),
      ),
      trailing: const Icon(LucideIcons.chevronRight, color: AppColors.textDim),
      onTap: () => openYtPlaylist(context, p),
    );
  }
}

/// Foto redonda de un artista.
class _RoundImage extends StatelessWidget {
  const _RoundImage({required this.url, required this.size, required this.icon});
  final String? url;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: ClipOval(
        child: url == null
            ? CoverPlaceholder(size: size, icon: icon)
            : CachedNetworkImage(
                imageUrl: url!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => CoverPlaceholder(size: size, icon: icon),
              ),
        ),
      );
}

/// Botones [Todo] [Mi música] [YouTube].
class _ScopeBar extends StatelessWidget {
  const _ScopeBar({required this.scope, required this.onChanged});
  final SearchScope scope;
  final ValueChanged<SearchScope> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
        child: Row(
          children: [
            for (final (s, label, icon) in [
              (SearchScope.all, context.l10n.searchScopeAll, LucideIcons.layers),
              (SearchScope.mine, context.l10n.searchScopeMine, LucideIcons.library),
              (SearchScope.youtube, context.l10n.searchScopeYoutube, LucideIcons.globe),
            ]) ...[
              ChoiceChip(
                avatar: Icon(icon, size: 16, color: scope == s ? AppColors.accentInk : AppColors.textDim),
                showCheckmark: false,
                label: Text(label),
                selected: scope == s,
                selectedColor: AppColors.accent,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scope == s ? AppColors.accentInk : AppColors.text,
                ),
                onSelected: (_) => onChanged(s),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textDim)),
      );
}

/// Pie de la lista de canciones: cargando más, error o fin.
class _Footer extends StatelessWidget {
  const _Footer({required this.loading, required this.done, required this.error, required this.onRetry, required this.count});
  final bool loading;
  final bool done;
  final String? error;
  final VoidCallback onRetry;
  final int count;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (error != null) {
      child = TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(LucideIcons.refreshCw, size: 18),
        label: Text(context.l10n.searchLoadMoreFailed),
      );
    } else if (done) {
      child = Text(context.l10n.searchEndCount(count),
          style: const TextStyle(color: AppColors.textFaint, fontSize: 13));
    } else {
      child = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
          const SizedBox(width: 12),
          Text(loading ? context.l10n.searchLoadingMore : context.l10n.searchSwipeForMore,
              style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
        ],
      );
    }
    return Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Center(child: child));
  }
}

class _Recent extends ConsumerWidget {
  const _Recent({required this.recent, required this.onPick});
  final List<String> recent;
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (recent.isEmpty) {
      return _Message(
        icon: LucideIcons.music,
        title: context.l10n.searchEmptyTitle,
        text: context.l10n.searchEmptyText,
      );
    }
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Text(context.l10n.searchRecent, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        for (final q in recent)
          ListTile(
            leading: const Icon(LucideIcons.history, size: 20),
            title: Text(q),
            trailing: IconButton(
              tooltip: context.l10n.searchRemove,
              icon: const Icon(LucideIcons.x, size: 18),
              onPressed: () => ref.read(appSettingsProvider.notifier).removeRecentSearch(q),
            ),
            onTap: () => onPick(q),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.text, this.action, this.loading = false});

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox.square(dimension: 36, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.accent))
            else
              Icon(icon, size: 40, color: AppColors.textFaint),
            const SizedBox(height: 14),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Para enlazar desde otras pantallas.
void goSearch(BuildContext context, String q) => context.go('/buscar?q=${Uri.encodeQueryComponent(q)}');

