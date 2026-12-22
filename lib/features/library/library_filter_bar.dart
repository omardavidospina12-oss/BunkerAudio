import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/title_parser.dart';
import '../../data/library/library_filter.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/track_tile.dart';
import 'collection_widgets.dart';

/// Nombre de cada orden, en el idioma de la app.
String sortLabel(BuildContext context, LibrarySort s) => switch (s) {
      LibrarySort.original => context.l10n.filtSortOriginal,
      LibrarySort.recent => context.l10n.filtSortRecent,
      LibrarySort.name => context.l10n.filtSortName,
      LibrarySort.artist => context.l10n.filtSortArtist,
      LibrarySort.mostPlayed => context.l10n.filtSortMostPlayed,
    };

/// Barra "Filtrar en tu biblioteca" (como en el escritorio): texto, género y orden.
class LibraryFilterBar extends ConsumerStatefulWidget {
  const LibraryFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
    required this.hint,
    this.source,
    this.sorts = const [LibrarySort.original, LibrarySort.recent, LibrarySort.name, LibrarySort.artist, LibrarySort.mostPlayed],
  });

  final LibraryFilter filter;
  final ValueChanged<LibraryFilter> onChanged;
  final String hint;

  /// Canciones de la lista (para contar cuántas hay de cada género en ella).
  final List<Track>? source;

  /// Órdenes que se ofrecen (la biblioteca no tiene "orden original").
  final List<LibrarySort> sorts;

  @override
  ConsumerState<LibraryFilterBar> createState() => _LibraryFilterBarState();
}

class _LibraryFilterBarState extends ConsumerState<LibraryFilterBar> {
  late final _text = TextEditingController(text: widget.filter.query);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickGenre() async {
    // Solo los que tienen canciones (y el elegido, aunque ya no tenga).
    final all = await ref.read(libraryProvider).genres();
    final src = widget.source;
    final counts = <String, int>{};
    if (src != null) {
      for (final t in src) {
        if (t.genre != null) counts[normalizeName(t.genre)] = (counts[normalizeName(t.genre)] ?? 0) + 1;
      }
    }
    int countOf(String name) => src == null
        ? all.firstWhere((g) => g.name == name).count
        : counts[normalizeName(name)] ?? 0;
    final genres = [
      for (final g in all)
        if (countOf(g.name) > 0 || g.name == widget.filter.genre) (name: g.name, count: countOf(g.name)),
    ];
    if (!mounted) return;
    final picked = await showAppSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetTitle(ctx.l10n.filtGenreTitle),
            _Choice(label: ctx.l10n.filtAllGenres, selected: widget.filter.genre == null, onTap: () => Navigator.pop(ctx, '')),
            for (final g in genres)
              _Choice(
                label: g.name,
                trailing: ctx.l10n.commonSongCount(g.count),
                selected: widget.filter.genre == g.name,
                onTap: () => Navigator.pop(ctx, g.name),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    widget.onChanged(picked.isEmpty ? widget.filter.copyWith(clearGenre: true) : widget.filter.copyWith(genre: picked));
  }

  Future<void> _pickSort() async {
    final picked = await showAppSheet<LibrarySort>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetTitle(ctx.l10n.filtSortTitle),
            for (final s in widget.sorts)
              _Choice(label: sortLabel(ctx, s), selected: widget.filter.sort == s, onTap: () => Navigator.pop(ctx, s)),
          ],
        ),
      ),
    );
    if (picked != null) widget.onChanged(widget.filter.copyWith(sort: picked));
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filter;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _text,
            textInputAction: TextInputAction.search,
            onChanged: (v) => widget.onChanged(f.copyWith(query: v)),
            decoration: InputDecoration(
              hintText: widget.hint,
              isDense: true,
              prefixIcon: const Icon(LucideIcons.listFilter, size: 20, color: AppColors.textDim),
              suffixIcon: ListenableBuilder(
                listenable: _text,
                builder: (_, _) => _text.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: context.l10n.filtClear,
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () {
                          _text.clear();
                          widget.onChanged(f.copyWith(query: ''));
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Si no caben en una fila (letra grande, otros idiomas), el segundo baja.
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PickerChip(
                  icon: LucideIcons.tag,
                  label: f.genre ?? context.l10n.filtAllGenres,
                  active: f.genre != null,
                  onTap: _pickGenre,
                ),
                _PickerChip(
                  icon: LucideIcons.arrowUpDown,
                  label: sortLabel(context, f.sort),
                  active: f.sort != widget.sorts.first,
                  onTap: _pickSort,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerChip extends StatelessWidget {
  const _PickerChip({required this.icon, required this.label, required this.active, required this.onTap});
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ActionChip(
        avatar: Icon(icon, size: 16, color: active ? AppColors.accent : AppColors.textDim),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(color: active ? AppColors.accent : AppColors.text)),
            const SizedBox(width: 2),
            const Icon(LucideIcons.chevronDown, size: 16, color: AppColors.textDim),
          ],
        ),
        onPressed: onTap,
      );
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, this.trailing});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(selected ? LucideIcons.circleCheck : LucideIcons.circle,
            color: selected ? AppColors.accent : AppColors.textFaint),
        title: Text(label),
        trailing: trailing == null ? null : Text(trailing!, style: const TextStyle(color: AppColors.textFaint)),
        onTap: onTap,
      );
}

/// Alto de una fila de canción: crece con la letra grande (título de dos líneas + artista).
double trackRowExtent(BuildContext context) {
  final s = MediaQuery.textScalerOf(context).scale(1);
  final h = 21 + 56 * s;
  return h < 68 ? 68 : h;
}

/// Lista de canciones dentro de un CustomScrollView, con cabecera ([header]) y, si está
/// ordenada por nombre o artista y es larga, una barra de letras para saltar.
class TrackScrollView extends StatefulWidget {
  const TrackScrollView({
    super.key,
    required this.tracks,
    required this.sort,
    required this.itemBuilder,
    this.header = const [],
    this.footer = const [],
  });

  final List<Track> tracks;
  final LibrarySort sort;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final List<Widget> header;
  final List<Widget> footer;

  @override
  State<TrackScrollView> createState() => _TrackScrollViewState();
}

class _TrackScrollViewState extends State<TrackScrollView> {
  final _scroll = ScrollController();
  final _listStart = GlobalKey();
  String? _letter;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jump(String letter, double extent) {
    final i = widget.tracks.indexWhere((t) => letterOf(t, widget.sort) == letter);
    final marker = _listStart.currentContext?.findRenderObject();
    if (i < 0 || marker is! RenderSliver || !_scroll.hasClients) return;
    final offset = marker.constraints.precedingScrollExtent + i * extent;
    _scroll.jumpTo(offset.clamp(0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final extent = trackRowExtent(context);
    final letters = widget.tracks.length < 30
        ? const <String>[]
        : {for (final t in widget.tracks) ?letterOf(t, widget.sort)}.toList();
    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          slivers: [
            ...widget.header,
            SliverToBoxAdapter(key: _listStart, child: const SizedBox.shrink()),
            SliverPadding(
              padding: EdgeInsets.only(right: letters.isEmpty ? 0 : 20),
              sliver: SliverFixedExtentList.builder(
                itemExtent: extent,
                itemCount: widget.tracks.length,
                itemBuilder: widget.itemBuilder,
              ),
            ),
            ...widget.footer,
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
        if (letters.isNotEmpty)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: _LetterBar(
              letters: letters,
              onLetter: (l) {
                if (l != _letter) setState(() => _letter = l);
                _jump(l, extent);
              },
              onEnd: () => setState(() => _letter = null),
            ),
          ),
        if (_letter != null)
          IgnorePointer(
            child: Center(
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(AppRadius.lg)),
                child: Text(_letter!, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ),
      ],
    );
  }
}

/// Barra de letras a la derecha: tocar o arrastrar salta a esa letra.
class _LetterBar extends StatelessWidget {
  const _LetterBar({required this.letters, required this.onLetter, required this.onEnd});
  final List<String> letters;
  final ValueChanged<String> onLetter;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight / letters.length;
          void pick(double y) => onLetter(letters[(y / h).floor().clamp(0, letters.length - 1)]);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (d) => pick(d.localPosition.dy),
            onVerticalDragUpdate: (d) => pick(d.localPosition.dy),
            onVerticalDragEnd: (_) => onEnd(),
            onTapDown: (d) => pick(d.localPosition.dy),
            onTapUp: (_) => onEnd(),
            child: SizedBox(
              width: 22,
              child: Column(
                children: [
                  for (final l in letters)
                    SizedBox(
                      height: h,
                      child: Center(
                        child: Text(l,
                            // Tamaño fijo: con letra grande no cabrían todas.
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                                fontSize: h.clamp(8.0, 12.0), fontWeight: FontWeight.w700, color: AppColors.textDim)),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}

/// Fila de canción para listas filtradas (reproduce la lista filtrada desde [index]).
Widget filteredTrackTile(WidgetRef ref, List<Track> tracks, int index,
        {void Function(Track)? onRemove, String? removeLabel}) =>
    TrackTile(
      track: tracks[index],
      onTap: () => playCollection(ref, tracks, start: index),
      onRemove: onRemove == null ? null : () => onRemove(tracks[index]),
      removeLabel: removeLabel,
    );
