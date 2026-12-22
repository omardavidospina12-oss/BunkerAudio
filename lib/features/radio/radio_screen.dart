import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models/track.dart';
import '../../data/radio/radio_station.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import 'globe_screen.dart';
import 'world_screen.dart';
import '../../widgets/app_sheet.dart';

/// Género rápido: texto en pantalla y etiquetas de Radio Browser.
class _Genre {
  const _Genre(this.label, this.tags, {this.world = false});
  final String label;
  final List<String> tags;

  /// Texto en pantalla en el idioma de la app ([label] queda en español como id).
  String text(AppLocalizations t) => switch (label) {
        'Reguetón' => t.radioGenreReggaeton,
        'Baladas' => t.radioGenreBallads,
        'Popular' => t.radioGenrePopular,
        'Rancheras' => t.radioGenreRancheras,
        'Cristiana' => t.radioGenreChristian,
        'Noticias' => t.radioGenreNews,
        'Clásica' => t.radioGenreClassical,
        'Rock clásico' => t.radioGenreClassicRock,
        'Soul y R&B' => t.radioGenreSoulRnb,
        'Electrónica' => t.radioGenreElectronic,
        'Años 80' => t.radioGenre80s,
        'Años 90' => t.radioGenre90s,
        'Noticias del mundo' => t.radioGenreWorldNews,
        _ => label,
      };

  /// Los del mundo se buscan en todos los países (k-pop casi no hay en Colombia).
  final bool world;
}

const _latinGenres = [
  _Genre('Salsa', ['salsa']),
  _Genre('Vallenato', ['vallenato']),
  _Genre('Reguetón', ['reggaeton']),
  _Genre('Tropical', ['tropical']),
  _Genre('Pop', ['pop']),
  _Genre('Baladas', ['romantic', 'baladas']),
  _Genre('Cumbia', ['cumbia']),
  _Genre('Merengue', ['merengue']),
  _Genre('Bachata', ['bachata']),
  _Genre('Popular', ['popular']),
  _Genre('Champeta', ['champeta']),
  _Genre('Rancheras', ['ranchera', 'regional mexicana']),
  _Genre('Cristiana', ['christian', 'cristiana']),
  _Genre('Noticias', ['news', 'noticias']),
];

const _worldGenres = [
  _Genre('Jazz', ['jazz'], world: true),
  _Genre('Clásica', ['classical'], world: true),
  _Genre('Lo-fi', ['lofi', 'lo-fi'], world: true),
  _Genre('K-pop', ['kpop', 'k-pop'], world: true),
  _Genre('J-pop', ['jpop', 'j-pop', 'anime'], world: true),
  _Genre('Reggae', ['reggae'], world: true),
  _Genre('Rock', ['rock'], world: true),
  _Genre('Rock clásico', ['classic rock'], world: true),
  _Genre('Metal', ['metal'], world: true),
  _Genre('Blues', ['blues'], world: true),
  _Genre('Soul y R&B', ['soul', 'rnb'], world: true),
  _Genre('Hip hop', ['hip hop', 'hiphop'], world: true),
  _Genre('Electrónica', ['electronic'], world: true),
  _Genre('House', ['house'], world: true),
  _Genre('Chill', ['chillout', 'chill'], world: true),
  _Genre('Ambient', ['ambient'], world: true),
  _Genre('Country', ['country'], world: true),
  _Genre('Bossa nova', ['bossa nova'], world: true),
  _Genre('Tango', ['tango'], world: true),
  _Genre('Flamenco', ['flamenco'], world: true),
  _Genre('Años 80', ['80s'], world: true),
  _Genre('Años 90', ['90s'], world: true),
  _Genre('Afrobeats', ['afrobeats', 'afrobeat'], world: true),
  _Genre('Bollywood', ['bollywood'], world: true),
  _Genre('Noticias del mundo', ['news'], world: true),
];

/// Radio en vivo (Radio Browser): país, búsqueda, géneros, favoritas y recientes.
class RadioScreen extends ConsumerStatefulWidget {
  const RadioScreen({super.key});

  @override
  ConsumerState<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends ConsumerState<RadioScreen> {
  final _controller = TextEditingController();
  String? _query; // texto buscado
  _Genre? _genre; // género elegido
  bool _worldwide = false;
  Future<List<RadioStation>>? _results;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run() {
    final api = ref.read(radioBrowserProvider);
    final country = _worldwide ? null : ref.read(radioCountryProvider);
    setState(() {
      if (_genre != null) {
        _results = api.byTag(_genre!.tags, countryCode: country);
      } else if (_query != null) {
        _results = api.search(_query!, countryCode: country);
      } else {
        _results = null;
      }
    });
  }

  void _search(String text) {
    final q = text.trim();
    _query = q.isEmpty ? null : q;
    _genre = null;
    _run();
  }

  void _pickGenre(_Genre g) {
    _genre = _genre == g ? null : g;
    if (_genre != null) _worldwide = g.world;
    _query = null;
    _controller.clear();
    _run();
  }

  void _clear() {
    _controller.clear();
    _query = null;
    _genre = null;
    _run();
  }

  @override
  Widget build(BuildContext context) {
    final country = ref.watch(radioCountryProvider);
    ref.listen(radioCountryProvider, (_, _) => _run());
    final searching = _results != null;
    final countryLabel = countryName(country, country);
    final t = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.radioLive),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: Text(flagOf(country), style: const TextStyle(fontSize: 16)),
              label: Text(countryLabel),
              onPressed: () => showCountryPicker(context, ref),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: t.radioSearchHint,
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: searching
                      ? IconButton(tooltip: t.radioClear, icon: const Icon(LucideIcons.x, size: 20), onPressed: _clear)
                      : null,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: _genreRow(_latinGenres)),
          SliverToBoxAdapter(child: _genreRow(_worldGenres, icon: LucideIcons.globe)),
          if (!searching)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: GlobeBanner(onTap: () => context.push('/radio/globo')),
              ),
            ),
          if (!searching)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                // Misma altura aunque un título ocupe dos líneas (letra grande).
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: ExploreButton()),
                      SizedBox(width: 10),
                      Expanded(child: SurpriseButton()),
                    ],
                  ),
                ),
              ),
            ),
          if (searching) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _genre != null ? _genre!.text(t) : '"$_query"',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilterChip(
                      label: Text(_worldwide ? t.radioWorldwide : t.radioOnlyIn(countryLabel)),
                      avatar: Icon(_worldwide ? LucideIcons.globe : LucideIcons.mapPin, size: 16),
                      selected: _worldwide,
                      onSelected: (v) {
                        _worldwide = v;
                        _run();
                      },
                    ),
                  ],
                ),
              ),
            ),
            _StationsFuture(future: _results!, empty: t.radioNoResults),
          ] else ...[
            const _SavedSection(),
            SliverToBoxAdapter(child: _Header(t.radioPopularIn(countryLabel))),
            _TopStations(country: country),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

extension on _RadioScreenState {
  Widget _genreRow(List<_Genre> genres, {IconData? icon}) => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final g in genres)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  avatar: icon == null || _genre == g ? null : Icon(icon, size: 14),
                  label: Text(g.text(context.l10n)),
                  selected: _genre == g,
                  onSelected: (_) => _pickGenre(g),
                ),
              ),
          ],
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      );
}

/// Favoritas y escuchadas hace poco.
class _SavedSection extends ConsumerWidget {
  const _SavedSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favs = ref.watch(radioFavoritesProvider).value ?? const [];
    final recent = ref.watch(radioRecentProvider).value ?? const [];
    return SliverList.list(
      children: [
        if (favs.isNotEmpty) ...[
          _Header(context.l10n.radioFavorites),
          for (var i = 0; i < favs.length; i++) StationTile(stations: favs, index: i),
        ],
        if (recent.isNotEmpty) ...[
          _Header(context.l10n.radioRecent),
          SizedBox(
            // Carátula de 100 + dos líneas de nombre: el alto crece con la letra grande.
            height: 100 + 6 + 12 + 4 + MediaQuery.textScalerOf(context).scale(13) * 1.2 * 2,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: recent.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _RecentCard(stations: recent, index: i),
            ),
          ),
        ],
        if (favs.isEmpty && recent.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text(
              context.l10n.radioEmptyHint,
              style: const TextStyle(color: AppColors.textDim),
            ),
          ),
      ],
    );
  }
}

class _RecentCard extends ConsumerWidget {
  const _RecentCard({required this.stations, required this.index});
  final List<RadioStation> stations;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = stations[index];
    return SizedBox(
      width: 100,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => ref.read(audioHandlerProvider).playRadio(stations, index),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Artwork(track: s.toTrack(), size: 100, radius: AppRadius.md),
            const SizedBox(height: 6),
            Text(s.shortName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.2)),
          ],
        ),
      ),
    );
  }
}

class _TopStations extends ConsumerWidget {
  const _TopStations({required this.country});
  final String country;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(radioTopProvider(country));
    return top.when(
      data: (list) => _list(list, context.l10n.radioNoCountryStations),
      loading: () => const _Loading(),
      error: (e, _) => _ErrorBox(onRetry: () => ref.invalidate(radioTopProvider(country))),
    );
  }
}

class _StationsFuture extends StatelessWidget {
  const _StationsFuture({required this.future, required this.empty});
  final Future<List<RadioStation>> future;
  final String empty;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<RadioStation>>(
        future: future,
        builder: (_, snap) {
          if (snap.hasError) return const _ErrorBox();
          if (!snap.hasData) return const _Loading();
          return _list(snap.data!, empty);
        },
      );
}

Widget _list(List<RadioStation> list, String empty) => list.isEmpty
    ? SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(empty, style: const TextStyle(color: AppColors.textDim)),
        ),
      )
    : SliverList.builder(itemCount: list.length, itemBuilder: (_, i) => StationTile(stations: list, index: i));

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

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(LucideIcons.wifiOff, color: AppColors.textFaint, size: 32),
              const SizedBox(height: 8),
              Text(context.l10n.radioLoadError,
                  textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
              if (onRetry != null) TextButton(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
            ],
          ),
        ),
      );
}

/// Fila de una emisora: logo, nombre, géneros/calidad y corazón.
class StationTile extends ConsumerWidget {
  const StationTile({super.key, required this.stations, required this.index, this.showCountry});
  final List<RadioStation> stations;
  final int index;

  /// Mostrar "🇨🇴 Colombia" en la línea de detalle; null = solo si no es el país elegido.
  final bool? showCountry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = stations[index];
    ref.watch(radioRevisionProvider);
    final fav = ref.read(radioRepositoryProvider).isFavorite(s.uuid);
    final playing = ref.watch(mediaItemProvider.select((m) => m.value?.id == '${Track.radioPrefix}${s.uuid}'));
    // El país solo si no es el elegido (en "Populares en Colombia" sobraría).
    final withPlace =
        showCountry ?? s.countryCode?.toUpperCase() != ref.watch(radioCountryProvider).toUpperCase();
    final details = s.details(withPlace: withPlace);
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 2, 4, 2),
      leading: Artwork(track: s.toTrack(), size: 52),
      title: Text(
        s.shortName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.w600, color: playing ? AppColors.accent : null),
      ),
      subtitle: Text(
        [if (playing) context.l10n.radioPlaying, if (details.isNotEmpty) details].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textDim, fontSize: 13),
      ),
      trailing: IconButton(
        tooltip: fav ? context.l10n.radioRemoveFavorite : context.l10n.radioAddFavorite,
        icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: fav ? AppColors.like : AppColors.textDim),
        onPressed: () => ref.read(radioRepositoryProvider).toggleFavorite(s),
      ),
      onTap: () => ref.read(audioHandlerProvider).playRadio(stations, index),
    );
  }
}

/// Elegir país (lista de Radio Browser con buscador).
Future<void> showCountryPicker(BuildContext context, WidgetRef ref) => showAppSheet<void>(
      scroll: false,
      context: context,
      builder: (_) => const _CountryPicker(),
    );

class _CountryPicker extends ConsumerStatefulWidget {
  const _CountryPicker();

  @override
  ConsumerState<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends ConsumerState<_CountryPicker> {
  String _filter = '';

  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(radioCountryProvider);
    final countries = ref.watch(radioCountriesProvider);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .8,
      maxChildSize: .95,
      builder: (_, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(context.l10n.radioCountry, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                  hintText: context.l10n.radioSearchCountry, prefixIcon: const Icon(LucideIcons.search, size: 20)),
              onChanged: (v) => setState(() => _filter = _plain(v.trim())),
            ),
          ),
          Expanded(
            child: countries.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(radioCountriesProvider),
                  child: Text(context.l10n.radioLoadErrorRetry),
                ),
              ),
              data: (list) {
                final shown = list.where((c) => _filter.isEmpty || _plain(c.name).contains(_filter)).toList();
                return ListView.builder(
                  controller: scroll,
                  itemCount: shown.length,
                  itemBuilder: (_, i) {
                    final c = shown[i];
                    return ListTile(
                      leading: Text(flagOf(c.code), style: const TextStyle(fontSize: 24)),
                      title: Text(c.name),
                      subtitle: Text(context.l10n.radioStationCount(c.stations)),
                      trailing: c.code == current ? const Icon(LucideIcons.check, color: AppColors.accent) : null,
                      onTap: () {
                        ref.read(radioCountryProvider.notifier).set(c.code);
                        Navigator.pop(context);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
