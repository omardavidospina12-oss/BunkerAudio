import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/lyrics/lyrics.dart';
import '../../data/models/track.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/artwork.dart';
import 'lyrics_common.dart';
import 'manual_lyrics.dart';

/// Letra de la canción que suena: resalta la línea, se desplaza sola y al
/// tocar una línea la música salta a ese momento.
class LyricsScreen extends ConsumerWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = currentSong(ref);
    final lyrics = track == null ? null : ref.watch(lyricsProvider(lyricsQueryOf(track)));
    final data = lyrics?.value;
    final hasText = data?.hasText ?? false;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: track == null
            ? Text(context.l10n.lyricsTitle)
            : Row(
                children: [
                  Artwork(track: track, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        Text(artistLabel(track.artist),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: AppColors.textDim)),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          if (track != null)
            IconButton(
              tooltip: context.l10n.karaokeMode,
              icon: const Icon(LucideIcons.micVocal),
              onPressed: () => context.push('/karaoke'),
            ),
          if (track != null && hasText)
            PopupMenuButton<String>(
              useRootNavigator: true, // por encima del mini reproductor
              tooltip: context.l10n.trackMoreOptions,
              icon: const Icon(LucideIcons.ellipsisVertical),
              onSelected: (v) {
                if (v == 'sync') showSyncSheet(context, ref, track);
                if (v == 'again') ref.read(lyricsStoreProvider).refresh(track);
                if (v == 'manual') showManualLyricsSearch(context, ref, track);
              },
              itemBuilder: (_) => [
                if (data!.status == LyricsStatus.synced)
                  PopupMenuItem(value: 'sync', child: Text(context.l10n.lyricsAdjustSync)),
                PopupMenuItem(value: 'manual', child: Text(context.l10n.lyricsWrong)),
                PopupMenuItem(value: 'again', child: Text(context.l10n.lyricsFetchAgain)),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: !hasText
                ? LyricsMessage(track: track, lyrics: lyrics)
                : data!.status == LyricsStatus.synced
                ? _SyncedLyrics(key: ValueKey(track!.id), lyrics: data)
                : _PlainLyrics(text: data.plain),
          ),
          if (hasText)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(context.l10n.lyricsSource, style: const TextStyle(color: AppColors.textFaint, fontSize: 11)),
            ),
          if (track != null) _MiniControls(track: track),
        ],
      ),
    );
  }
}

class _PlainLyrics extends StatelessWidget {
  const _PlainLyrics({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        children: [
          Text(context.l10n.lyricsUnsynced, style: const TextStyle(color: AppColors.textFaint, fontSize: 13)),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(fontSize: 20, height: 1.6, fontWeight: FontWeight.w600)),
        ],
      );
}

class _SyncedLyrics extends ConsumerStatefulWidget {
  const _SyncedLyrics({super.key, required this.lyrics});
  final Lyrics lyrics;

  @override
  ConsumerState<_SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends ConsumerState<_SyncedLyrics>
    with SingleTickerProviderStateMixin, PlaybackClock {
  final _scroll = ScrollController();
  late List<GlobalKey> _keys = _makeKeys();
  int _index = -1;
  DateTime _userScrolled = DateTime(2000); // si la persona movió la letra, se espera antes de seguir

  List<GlobalKey> _makeKeys() => List.generate(widget.lyrics.lines.length, (_) => GlobalKey());

  @override
  void didUpdateWidget(covariant _SyncedLyrics old) {
    super.didUpdateWidget(old);
    if (old.lyrics.lines.length != widget.lyrics.lines.length) _keys = _makeKeys();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void onTick(Duration position) {
    final i = activeLineIndex(widget.lyrics.lines, position + widget.lyrics.offset);
    if (i == _index) return;
    setState(() => _index = i);
    _follow();
  }

  void _follow({bool force = false}) {
    if (!force && DateTime.now().difference(_userScrolled) < const Duration(seconds: 4)) return;
    final ctx = _keys[_index < 0 ? 0 : _index].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx, alignment: .38, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
  }

  void _seekTo(LyricLine line) {
    final h = ref.read(audioHandlerProvider);
    var to = line.time - widget.lyrics.offset;
    if (to.isNegative) to = Duration.zero;
    h.seek(to);
    if (!h.playbackState.value.playing) h.play();
    _userScrolled = DateTime(2000);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lyrics.lines;
    return NotificationListener<UserScrollNotification>(
      onNotification: (_) {
        _userScrolled = DateTime.now();
        return false;
      },
      child: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(16, 24, 16, MediaQuery.sizeOf(context).height * .4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < lines.length; i++)
              InkWell(
                key: _keys[i],
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => _seekTo(lines[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 220),
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: i == _index
                          ? (lines[i].text.isEmpty ? AppColors.accent : AppColors.text)
                          : i < _index
                          ? AppColors.textFaint
                          : AppColors.textDim.withValues(alpha: .55),
                    ),
                    child: Text(lines[i].text.isEmpty ? '♪' : lines[i].text),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Progreso, pausa y siguiente debajo de la letra.
class _MiniControls extends ConsumerWidget {
  const _MiniControls({required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.read(audioHandlerProvider);
    final playing = ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    final pos = ref.watch(positionProvider).value ?? Duration.zero;
    final total = track.duration ?? Duration.zero;
    final progress = total == Duration.zero ? 0.0 : (pos.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(
            value: progress,
            minHeight: 2,
            color: AppColors.accent,
            backgroundColor: AppColors.surface3,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: context.l10n.playPrevious,
                  iconSize: 28,
                  icon: const Icon(LucideIcons.skipBack, fill: 1),
                  onPressed: h.skipToPrevious,
                ),
                const SizedBox(width: 16),
                IconButton.filled(
                  tooltip: playing ? context.l10n.playPause : context.l10n.commonPlay,
                  iconSize: 30,
                  style: IconButton.styleFrom(backgroundColor: AppColors.text, foregroundColor: AppColors.bg),
                  icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, fill: 1),
                  onPressed: playing ? h.pause : h.play,
                ),
                const SizedBox(width: 16),
                IconButton(
                  tooltip: context.l10n.playNext,
                  iconSize: 28,
                  icon: const Icon(LucideIcons.skipForward, fill: 1),
                  onPressed: h.skipToNext,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
