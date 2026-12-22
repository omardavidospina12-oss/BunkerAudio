import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_settings.dart';
import '../../core/format.dart';
import '../../data/library/library_repository.dart';
import '../../data/models/track.dart';
import '../../player/player_providers.dart';
import '../../l10n/l10n.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/artwork.dart';
import '../library/collection_widgets.dart';

/// Géneros iniciales del escritorio, con sus degradados.
const _genres = <(String, List<Color>)>[
  ('Salsa', [Color(0xFF6D5DFC), Color(0xFFF0457A)]),
  ('Reguetón', [Color(0xFF1B6FB5), AppColors.accent]),
  ('Vallenato', [Color(0xFF0F766E), AppColors.accent]),
  ('Electrónica', [Color(0xFF7C3AED), Color(0xFF22A6F2)]),
  ('Popular', [Color(0xFF2B5876), Color(0xFF4E4376)]),
  ('Pop', [Color(0xFF0F4C81), Color(0xFF22A6F2), Color(0xFF7DD3FC)]),
  ('Rap', [Color(0xFF2B3340), Color(0xFF4A5568)]),
  ('Rock en español', [Color(0xFF5B4CF0), AppColors.like]),
];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bg = ref.watch(backgroundStatusProvider).value;
    final recent = ref.watch(appSettingsProvider.select((s) => s.recentSearches));
    final mixes = ref.watch(mixesProvider).value ?? const <Mix>[];
    final played = ref.watch(recentlyPlayedProvider).value ?? const <Track>[];
    final name = ref.watch(appSettingsProvider.select((s) => s.userName));
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverSafeArea(
            bottom: false,
            sliver: SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                child: Row(
                  children: [
                    const _Logo(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name.isEmpty ? greeting() : context.l10n.homeGreetingName(greeting(), name),
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (bg != null && bg.device.isXiaomi && !bg.allOk)
            SliverToBoxAdapter(child: _BatteryCard(onTap: () => context.push('/ajustes/bateria'))),
          if (played.isNotEmpty) const SliverToBoxAdapter(child: _ForYouSection()),
          if (played.isNotEmpty) ...[
            SliverToBoxAdapter(child: _SectionTitle(context.l10n.homeRecentlyPlayed)),
            SliverToBoxAdapter(child: _RecentRow(tracks: played)),
          ],
          if (mixes.isNotEmpty) ...[
            SliverToBoxAdapter(child: _SectionTitle(context.l10n.homeYourMixes)),
            SliverToBoxAdapter(child: _MixRow(mixes: mixes)),
          ] else
            SliverToBoxAdapter(
              child: _MixesHint(
                missing: LibraryRepository.mixMinSongs - ref.read(libraryProvider).songCount,
              ),
            ),
          SliverToBoxAdapter(child: _SectionTitle(context.l10n.homeExplore)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.3,
              children: [
                for (final (name, colors) in _genres)
                  _GenreTile(name: _genreLabel(context.l10n, name), colors: colors, onTap: () => _search(context, name)),
              ],
            ),
          ),
          if (recent.isNotEmpty) ...[
            SliverToBoxAdapter(child: _SectionTitle(context.l10n.homeRecentSearches)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final q in recent.take(8))
                      ActionChip(
                        avatar: const Icon(LucideIcons.history, size: 16, color: AppColors.textDim),
                        label: Text(q),
                        onPressed: () => _search(context, q),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  void _search(BuildContext context, String q) => context.go('/buscar?q=${Uri.encodeQueryComponent(q)}');
}

/// Nombre del género en pantalla (la búsqueda usa el nombre en español).
String _genreLabel(AppLocalizations t, String genre) => switch (genre) {
      'Reguetón' => t.radioGenreReggaeton,
      'Electrónica' => t.radioGenreElectronic,
      'Popular' => t.radioGenrePopular,
      'Rock en español' => t.homeGenreSpanishRock,
      _ => genre,
    };

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return const AppLogo(size: 40);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Text(text, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      );
}

class _GenreTile extends StatelessWidget {
  const _GenreTile({required this.name, required this.colors, required this.onTap});

  final String name;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}

class _BatteryCard extends StatelessWidget {
  const _BatteryCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Material(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(LucideIcons.batteryCharging, color: AppColors.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n.homeBatteryTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(context.l10n.homeBatteryBody,
                          style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, color: AppColors.textDim),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Para ti": parecidas a lo que más escuchas, sin lo escuchado en los últimos 7 días.
class _ForYouSection extends ConsumerStatefulWidget {
  const _ForYouSection();

  @override
  ConsumerState<_ForYouSection> createState() => _ForYouSectionState();
}

class _ForYouSectionState extends ConsumerState<_ForYouSection> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = context.l10n;
    try {
      await ref.read(recommenderProvider).forYou(force: true);
      ref.invalidate(forYouProvider);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.homeForYouError)));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(forYouProvider);
    final data = async.value;
    final loading = _refreshing || (async.isLoading && data == null);
    if (!loading && (data == null || data.tracks.isEmpty)) return const SizedBox.shrink();
    final based = data?.basedOn ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.homeForYou, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    if (data != null)
                      Text(
                          based.isEmpty
                              ? context.l10n.homeForYouTopPlayed
                              : context.l10n.homeForYouBecause(_joinList(context.l10n, based)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                  ],
                ),
              ),
              if (data != null && data.tracks.isNotEmpty)
                IconButton(
                  tooltip: context.l10n.homePlayAll,
                  icon: const Icon(LucideIcons.play, color: AppColors.accent),
                  onPressed: () => playCollection(ref, data.tracks),
                ),
              IconButton(
                tooltip: context.l10n.homeOtherRecommendations,
                onPressed: _refreshing ? null : _refresh,
                icon: _refreshing
                    ? const SizedBox.square(
                        dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                    : const Icon(LucideIcons.refreshCw, size: 20),
              ),
            ],
          ),
        ),
        if (data == null || data.tracks.isEmpty)
          SizedBox(
            height: 120,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox.square(
                      dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
                  const SizedBox(width: 12),
                  Text(context.l10n.homeForYouLoading, style: const TextStyle(color: AppColors.textDim)),
                ],
              ),
            ),
          )
        else
          _RecentRow(tracks: data.tracks),
      ],
    );
  }
}

/// "A, B y C"
String _joinList(AppLocalizations t, List<String> l) =>
    l.length <= 1 ? l.join() : t.homeListAnd(l.sublist(0, l.length - 1).join(', '), l.last);

class _RecentRow extends ConsumerWidget {
  const _RecentRow({required this.tracks});
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.read(libraryProvider).enrichAll(tracks);
    return SizedBox(
      height: 176,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final t = list[i];
          return SizedBox(
            width: 124,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => playCollection(ref, list, start: i),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Artwork(track: t, size: 124, radius: AppRadius.md),
                  const SizedBox(height: 6),
                  Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(artistLabel(t.artist), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MixRow extends StatelessWidget {
  const _MixRow({required this.mixes});
  final List<Mix> mixes;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: mixes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final m = mixes[i];
          return SizedBox(
            width: 144,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => context.push('/mix/${Uri.encodeComponent(m.id)}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CoverGrid(ids: [for (final t in m.tracks.take(8)) t.id], size: 144, radius: AppRadius.md),
                  const SizedBox(height: 6),
                  Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text(m.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MixesHint extends StatelessWidget {
  const _MixesHint({required this.missing});
  final int missing;

  @override
  Widget build(BuildContext context) {
    final n = missing < 1 ? 1 : missing;
    final text = context.l10n.homeMixesHint(n);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          const Icon(LucideIcons.sparkles, color: AppColors.textFaint, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.textDim, fontSize: 13))),
        ],
      ),
    );
  }
}
