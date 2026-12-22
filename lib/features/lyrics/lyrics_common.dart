import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/lyrics/lyrics.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import 'manual_lyrics.dart';
import '../../widgets/app_sheet.dart';

/// Canción que suena (null si no hay nada o es la radio).
Track? currentSong(WidgetRef ref) {
  final item = ref.watch(mediaItemProvider).value;
  if (item == null) return null;
  final t = Track.fromMediaItem(item);
  return t.isRadio ? null : t;
}

/// Lee la posición del reproductor en cada fotograma (just_audio la interpola),
/// para que la letra vaya pegada a la música.
mixin PlaybackClock<T extends ConsumerStatefulWidget> on ConsumerState<T>, SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker;

  /// Se llama en cada fotograma con la posición actual.
  void onTick(Duration position);

  @override
  void initState() {
    super.initState();
    final h = ref.read(audioHandlerProvider);
    _ticker = createTicker((_) => onTick(h.position))..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

Map<LyricsStatus, String> _messages(AppLocalizations s) => {
  LyricsStatus.none: s.lyricsNone,
  LyricsStatus.instrumental: s.lyricsInstrumental,
  LyricsStatus.disabled: s.lyricsDisabled,
  LyricsStatus.offline: s.lyricsOffline,
  LyricsStatus.unavailable: s.lyricsUnavailable,
};

/// Mensaje cuando no hay letra que mostrar (o mientras se busca).
class LyricsMessage extends ConsumerWidget {
  const LyricsMessage({super.key, required this.track, required this.lyrics, this.big = false});
  final Track? track;
  final AsyncValue<Lyrics>? lyrics;
  final bool big;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = big ? 22.0 : 16.0;
    final style = TextStyle(color: AppColors.textDim, fontSize: size, height: 1.4);
    final t = track;
    if (t == null) {
      return Center(child: Text(context.l10n.lyricsNoSong, style: style, textAlign: TextAlign.center));
    }
    final l = lyrics;
    if (l == null || l.isLoading) {
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: const CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
            ),
            const SizedBox(width: 12),
            Text(context.l10n.lyricsSearching, style: style),
          ],
        ),
      );
    }
    final status = l.value?.status;
    final text = _messages(context.l10n)[status] ?? context.l10n.lyricsFailed;
    final canRetry = status == null || status == LyricsStatus.offline || status == LyricsStatus.unavailable ||
        status == LyricsStatus.none;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.micVocal, size: big ? 48 : 36, color: AppColors.textFaint),
            const SizedBox(height: 14),
            Text(text, style: style, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            if (canRetry)
              TextButton.icon(
                onPressed: () => ref.read(lyricsStoreProvider).refresh(t),
                icon: const Icon(LucideIcons.rotateCw, size: 18),
                label: Text(status == LyricsStatus.none ? context.l10n.lyricsSearchAgain : context.l10n.commonRetry),
              ),
            // No la encontró (o no es la versión correcta): buscar a mano corrigiendo título y artista.
            if (status == LyricsStatus.none || status == LyricsStatus.instrumental)
              FilledButton.icon(
                onPressed: () => showManualLyricsSearch(context, ref, t),
                icon: const Icon(LucideIcons.search, size: 18),
                label: Text(context.l10n.lyricsSearchManual),
              ),
            if (status == LyricsStatus.disabled)
              TextButton(
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  context.go('/ajustes');
                },
                child: Text(context.l10n.lyricsGoSettings),
              ),
          ],
        ),
      ),
    );
  }
}

String offsetLabel(Duration o) {
  if (o == Duration.zero) return l10n.lyricsSyncOriginal;
  final s = (o.inMilliseconds.abs() / 1000).toStringAsFixed(1).replaceAll('.', l10n.lyricsDecimalSeparator);
  return o.isNegative ? l10n.lyricsDelayed(s) : l10n.lyricsAdvanced(s);
}

/// Ajustar la sincronía de la letra de [track] (se guarda para esa canción).
Future<void> showSyncSheet(BuildContext context, WidgetRef ref, Track track) => showAppSheet<void>(
      context: context,
      builder: (_) => _SyncSheet(track: track),
    );

class _SyncSheet extends ConsumerWidget {
  const _SyncSheet({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lyrics = ref.watch(lyricsProvider(lyricsQueryOf(track))).value;
    final offset = lyrics?.offset ?? Duration.zero;
    void shift(int ms) => ref
        .read(lyricsStoreProvider)
        .setOffset(track.id, ms == 0 ? Duration.zero : offset + Duration(milliseconds: ms));
    Widget btn(String label, int ms) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: OutlinedButton(onPressed: () => shift(ms), child: Text(label)),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.lyricsAdjustSync, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              context.l10n.lyricsSyncHelp,
              style: const TextStyle(color: AppColors.textDim),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(offsetLabel(offset), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
            Row(children: [btn(context.l10n.lyricsDelayButton, -500), btn(context.l10n.lyricsAdvanceButton, 500)]),
            const SizedBox(height: 4),
            Row(children: [
              btn(context.l10n.lyricsMinusTenth, -100),
              btn(context.l10n.lyricsOriginal, 0),
              btn(context.l10n.lyricsPlusTenth, 100),
            ]),
          ],
        ),
      ),
    );
  }
}
