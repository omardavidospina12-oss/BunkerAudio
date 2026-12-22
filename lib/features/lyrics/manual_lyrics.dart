import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/format.dart';
import '../../data/lyrics/lrclib.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/app_sheet.dart';

/// "Buscar letra" a mano: corregir título y artista, buscar en LRCLIB y elegir.
/// La corrección se recuerda para esta canción.
Future<void> showManualLyricsSearch(BuildContext context, WidgetRef ref, Track track) =>
    showAppSheet<void>(context: context, builder: (_) => _ManualSearch(track: track));

class _ManualSearch extends ConsumerStatefulWidget {
  const _ManualSearch({required this.track});
  final Track track;

  @override
  ConsumerState<_ManualSearch> createState() => _ManualSearchState();
}

class _ManualSearchState extends ConsumerState<_ManualSearch> {
  final _title = TextEditingController();
  final _artist = TextEditingController();
  List<LyricsCandidate>? _results;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final t = widget.track;
    _title.text = cleanLyricsTitle(t.title);
    _artist.text = t.artist == 'Artista desconocido' ? '' : (mainArtist(t.artist) ?? '');
    // Si ya se corrigió antes, se parte de esa corrección.
    ref.read(lyricsStoreProvider).correction(t.id).then((c) {
      if (c == null || !mounted) return;
      _title.text = c.title;
      _artist.text = c.artist;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_title.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(lyricsStoreProvider)
          .searchManual(_title.text, _artist.text, duration: widget.track.duration);
      if (mounted) setState(() => _results = r);
    } catch (e) {
      if (mounted) setState(() => _error = context.l10n.lyricsManualError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _use(LyricsCandidate c) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final saved = context.l10n.lyricsSaved;
    await ref.read(lyricsStoreProvider).useCandidate(widget.track, c, title: _title.text, artist: _artist.text);
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(saved)));
  }

  @override
  Widget build(BuildContext context) {
    final secs = widget.track.duration == null ? null : widget.track.duration!.inMilliseconds / 1000;
    // Todo se desplaza junto (showAppSheet): con letra grande, acostado o con el teclado abierto
    // el formulario y los resultados siempre se alcanzan.
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.lyricsSearchManual, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.lyricsManualHelp,
                    style: const TextStyle(color: AppColors.textDim),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _title,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: context.l10n.lyricsFieldTitle, prefixIcon: const Icon(LucideIcons.music, size: 18)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _artist,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                        labelText: context.l10n.lyricsFieldArtist, prefixIcon: const Icon(LucideIcons.mic, size: 18)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _search,
                      icon: _busy
                          ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(LucideIcons.search, size: 18),
                      label: Text(_busy ? context.l10n.lyricsSearchingShort : context.l10n.lyricsSearchLrclib),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _list(secs),
          ],
        ),
      ),
    );
  }

  Widget _list(double? secs) {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(_error!, style: const TextStyle(color: AppColors.textDim))),
      );
    }
    final r = _results;
    if (r == null) return const SizedBox.shrink();
    if (r.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.lyricsNoResults,
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textDim)),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: r.length,
      itemBuilder: (_, i) {
        final c = r[i];
        final close = secs != null && c.durationDiff(secs) <= 4;
        final kind = c.instrumental
            ? context.l10n.lyricsKindInstrumental
            : (c.synced ? context.l10n.lyricsKindSynced : context.l10n.lyricsKindPlain);
        return ListTile(
          leading: Icon(
            c.synced ? LucideIcons.micVocal : LucideIcons.fileText,
            color: c.synced ? AppColors.accent : AppColors.textDim,
          ),
          title: Text('${c.title} · ${c.artist}', maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [
              [kind, if (c.duration != null) formatDuration(c.duration), if (close) context.l10n.lyricsSameDuration].join(' · '),
              if (c.preview.isNotEmpty) '“${c.preview}”',
            ].join('\n'),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          isThreeLine: c.preview.isNotEmpty,
          onTap: () => _use(c),
        );
      },
    );
  }
}
