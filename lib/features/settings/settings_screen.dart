import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/backup/backup_service.dart';
import '../../data/covers/cover_finder.dart';
import '../../l10n/l10n.dart';
import '../../system/files_channel.dart';
import '../../core/app_settings.dart';
import '../../core/backgrounds.dart';
import '../../data/youtube/youtube_repository.dart';
import '../../player/player_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/playlist_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final bg = ref.watch(backgroundStatusProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.setTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _Header('YouTube'),
          const _YtDlpTile(),
          _Header(context.l10n.setHeaderBackground),
          ListTile(
            leading: const Icon(LucideIcons.batteryCharging),
            title: Text(context.l10n.setNoCutsTitle),
            subtitle: Text(bg == null
                ? context.l10n.setChecking
                : bg.allOk
                    ? context.l10n.setAllReady
                    : bg.device.isXiaomi
                        ? context.l10n.setBatteryAutostartPending
                        : context.l10n.setBatteryPending),
            trailing: Icon(
              bg?.allOk == true ? LucideIcons.circleCheck : LucideIcons.circleAlert,
              color: bg?.allOk == true ? AppColors.accent : AppColors.warn,
            ),
            onTap: () => context.push('/ajustes/bateria'),
          ),
          _Header(context.l10n.setHeaderPlayback),
          SwitchListTile(
            secondary: const Icon(LucideIcons.infinity),
            title: Text(context.l10n.setAutoplayTitle),
            subtitle: Text(context.l10n.setAutoplaySubtitle),
            value: settings.autoplay,
            onChanged: ref.read(appSettingsProvider.notifier).setAutoplay,
          ),
          _Header(context.l10n.setHeaderPerformance),
          SwitchListTile(
            secondary: const Icon(LucideIcons.zap),
            title: Text(context.l10n.setPrefetchTitle),
            subtitle: Text(context.l10n.setPrefetchSubtitle),
            value: settings.prefetchSearch,
            onChanged: ref.read(appSettingsProvider.notifier).setPrefetchSearch,
          ),
          const _StartTimings(),
          _Header(context.l10n.setHeaderLyrics),
          SwitchListTile(
            secondary: const Icon(LucideIcons.micVocal),
            title: Text(context.l10n.setLyricsTitle),
            subtitle: Text(context.l10n.setLyricsSubtitle),
            value: settings.lyricsEnabled,
            onChanged: ref.read(appSettingsProvider.notifier).setLyricsEnabled,
          ),
          _Header(context.l10n.setHeaderPersonal),
          const _PersonalTiles(),
          _Header(context.l10n.setHeaderCovers),
          const _CoverTiles(),
          _Header(context.l10n.setHeaderBackup),
          const _BackupTiles(),
          _Header(context.l10n.setHeaderInfo),
          ListTile(
            leading: const Icon(LucideIcons.info),
            title: Text(context.l10n.setAboutTitle),
            subtitle: Text(context.l10n.setAboutSubtitle),
            onTap: () => context.push('/ajustes/acerca'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 6),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: AppColors.accent)),
      );
}

class _YtDlpTile extends ConsumerWidget {
  const _YtDlpTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(youtubeRepositoryProvider);
    return ValueListenableBuilder<YtDlpStatus>(
      valueListenable: repo.status,
      builder: (context, s, _) {
        final last = s.lastCheck;
        final when = last == null
            ? context.l10n.setYtNever
            : DateFormat.yMd(context.l10n.localeName).add_Hm().format(last);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            color: AppColors.surface2,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.version ?? 'yt-dlp', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                    '${context.l10n.setYtInfo(when)}${YoutubeRepository.ytResultText(s.lastResult) == null ? '' : ' · ${YoutubeRepository.ytResultText(s.lastResult)}'}',
                    style: const TextStyle(color: AppColors.textDim, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: s.updating
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final t = context.l10n;
                              try {
                                final r = await repo.updateYtDlp();
                                messenger.showSnackBar(SnackBar(content: Text(r)));
                              } catch (e) {
                                messenger.showSnackBar(SnackBar(content: Text(t.setYtUpdateFailed('$e'))));
                              }
                            },
                      icon: s.updating
                          ? const SizedBox(
                              width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(LucideIcons.refreshCw, size: 18),
                      label: Text(s.updating ? context.l10n.setYtUpdating : context.l10n.setYtUpdate),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StartTimings extends ConsumerWidget {
  const _StartTimings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timings = ref.watch(startTimingsProvider).value ?? const [];
    return ExpansionTile(
      leading: const Icon(LucideIcons.timer),
      title: Text(context.l10n.setStartTimes),
      subtitle: Text(timings.isEmpty
          ? context.l10n.setNoDataYet
          : context.l10n.setLastTiming((timings.first.elapsed.inMilliseconds / 1000).toStringAsFixed(1))),
      children: [
        for (final t in timings)
          ListTile(
            dense: true,
            title: Text(t.track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(t.source.label),
            trailing: Text('${(t.elapsed.inMilliseconds / 1000).toStringAsFixed(1)} s',
                style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
          ),
      ],
    );
  }
}

/// Exportar e importar me gusta, listas, historial, emisoras favoritas y ajustes.
class _BackupTiles extends ConsumerStatefulWidget {
  const _BackupTiles();

  @override
  ConsumerState<_BackupTiles> createState() => _BackupTilesState();
}

class _BackupTilesState extends ConsumerState<_BackupTiles> {
  bool _busy = false;

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final t = context.l10n;
      final backup = ref.read(backupProvider);
      final json = await backup.exportJson();
      final summary = BackupService.summary(BackupService.parse(json));
      final d = DateTime.now();
      final name = t.backupFileName('${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}');
      final saved = await FilesChannel.saveText(name, json);
      if (saved != null) _snack(t.backupSaved('$summary'));
    } catch (e) {
      _snack(l10n.backupSaveFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final text = await FilesChannel.openText();
      if (text == null || !mounted) return;
      final data = BackupService.parse(text);
      final s = BackupService.summary(data);
      final t = context.l10n;
      final body = s.exportedAt == null
          ? t.backupImportBody('$s')
          : t.backupImportBodyDated(DateFormat.yMd(t.localeName).format(s.exportedAt!), '$s');
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          // Se desplaza si no cabe (letra grande, celular acostado).
          scrollable: true,
          title: Text(t.backupImportTitle),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.commonCancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.backupImport)),
          ],
        ),
      );
      if (ok != true) return;
      await ref.read(backupProvider).import(data);
      ref.invalidate(appSettingsProvider);
      ref.invalidate(radioCountryProvider);
      ref.invalidate(forYouProvider);
      unawaited(ref.read(downloadManagerProvider).verifyFiles());
      _snack(t.backupImported('$s'));
    } on BackupException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack(l10n.backupImportFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          ListTile(
            leading: const Icon(LucideIcons.hardDriveUpload),
            title: Text(context.l10n.backupExportTitle),
            subtitle: Text(context.l10n.backupExportSubtitle),
            trailing: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : null,
            onTap: _busy ? null : _export,
          ),
          ListTile(
            leading: const Icon(LucideIcons.hardDriveDownload),
            title: Text(context.l10n.backupImportTileTitle),
            subtitle: Text(context.l10n.backupImportSubtitle),
            onTap: _busy ? null : _import,
          ),
        ],
      );
}

/// Nombre para el saludo y fondo de "Reproduciendo".
class _PersonalTiles extends ConsumerWidget {
  const _PersonalTiles();

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    final name = await promptName(
      context,
      title: context.l10n.setNameTitle,
      initial: ref.read(appSettingsProvider).userName,
      hint: context.l10n.setNameHint,
      maxLength: 24,
      allowEmpty: true, // vacío = sin nombre en el saludo
      capitalization: TextCapitalization.words,
    );
    if (name != null) ref.read(appSettingsProvider.notifier).setUserName(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appSettingsProvider);
    final bg = NowPlayingBackground.byId(s.background);
    return Column(
      children: [
        ListTile(
          leading: const Icon(LucideIcons.userRound),
          title: Text(context.l10n.setNameTitle),
          subtitle: Text(s.userName.isEmpty ? context.l10n.setNameEmpty : s.userName),
          onTap: () => _editName(context, ref),
        ),
        ListTile(
          leading: const Icon(LucideIcons.palette),
          title: Text(context.l10n.setBackgroundTitle),
          subtitle: Text(bg.label),
          onTap: () => showBackgroundPicker(context),
        ),
        ListTile(
          leading: const Icon(LucideIcons.languages),
          title: Text(context.l10n.languageTitle),
          subtitle: Text(languageName(context, s.language)),
          trailing: const Icon(LucideIcons.chevronRight),
          onTap: () => showLanguagePicker(context, ref),
        ),
      ],
    );
  }
}

/// Nombre del idioma en su propio idioma (así lo encuentra quien no entiende el actual).
String languageName(BuildContext context, String code) => switch (code) {
      'es' => 'Español',
      'en' => 'English',
      'pt' => 'Português',
      _ => context.l10n.languageSystem,
    };

Future<void> showLanguagePicker(BuildContext context, WidgetRef ref) => showAppSheet<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final current = ref.watch(appSettingsProvider.select((s) => s.language));
          return SafeArea(
            child: RadioGroup<String>(
              groupValue: current,
              onChanged: (v) {
                if (v == null) return;
                ref.read(appSettingsProvider.notifier).setLanguage(v);
                Navigator.pop(ctx);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(ctx.l10n.languageTitle,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  for (final code in ['system', 'es', 'en', 'pt'])
                    RadioListTile<String>(value: code, title: Text(languageName(ctx, code))),
                ],
              ),
            ),
          );
        },
      ),
    );

/// Elegir el fondo de "Reproduciendo".
Future<void> showBackgroundPicker(BuildContext context) =>
    showAppSheet<void>(context: context, builder: (_) => const _BackgroundSheet());

class _BackgroundSheet extends ConsumerWidget {
  const _BackgroundSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appSettingsProvider.select((s) => s.background));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.setBackgroundTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(context.l10n.bgPickerHint, style: const TextStyle(color: AppColors.textDim)),
                ],
              ),
            ),
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final b in NowPlayingBackground.all)
                  _BackgroundChoice(
                    background: b,
                    selected: b.id == current,
                    onTap: () => ref.read(appSettingsProvider.notifier).setBackground(b.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundChoice extends StatelessWidget {
  const _BackgroundChoice({required this.background, required this.selected, required this.onTap});
  final NowPlayingBackground background;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = background.colors;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 100,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: selected ? AppColors.accent : AppColors.border, width: selected ? 2.5 : 1),
                gradient: colors == null
                    // "Colores de la carátula": una muestra con varios tonos.
                    ? const SweepGradient(colors: [Color(0xFF7C3AED), Color(0xFFF97316), Color(0xFF10B981), Color(0xFF22A6F2), Color(0xFF7C3AED)])
                    : RadialGradient(center: const Alignment(0, -.6), radius: 1.2, colors: colors, stops: const [0, .45, 1]),
              ),
              child: colors == null
                  ? const Center(child: Icon(LucideIcons.image, color: Colors.white, size: 28))
                  : null,
            ),
            const SizedBox(height: 6),
            Text(background.label,
                textAlign: TextAlign.center,
                maxLines: 3,
                style: TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

/// Carátulas para la música del celular: buscarlas en internet y guardarlas en los archivos.
class _CoverTiles extends ConsumerStatefulWidget {
  const _CoverTiles();

  @override
  ConsumerState<_CoverTiles> createState() => _CoverTilesState();
}

class _CoverTilesState extends ConsumerState<_CoverTiles> {
  bool _busy = false;
  int? _pending;

  @override
  void initState() {
    super.initState();
    _count();
  }

  Future<void> _count() async {
    final n = (await coverFinder.pendingEmbeds()).length;
    if (mounted) setState(() => _pending = n);
  }

  Future<void> _toggleEmbed(bool on) async {
    if (!on) {
      ref.read(appSettingsProvider.notifier).setEmbedCovers(false);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        // Se desplaza si no cabe (letra grande, celular acostado).
        scrollable: true,
        title: Text(ctx.l10n.setCoversEmbedDialogTitle),
        content: Text(ctx.l10n.setCoversEmbedDialogBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.l10n.setCoversEnable)),
        ],
      ),
    );
    if (ok != true) return;
    ref.read(appSettingsProvider.notifier).setEmbedCovers(true);
    await _embedNow();
  }

  Future<void> _embedNow() async {
    final items = await coverFinder.pendingEmbeds();
    if (items.isEmpty) {
      _snack(l10n.setCoversNonePending);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await FilesChannel.embedCovers([
        for (final i in items) {'uri': i['uri']!, 'cover': i['cover']!},
      ]);
      if (r['cancelled'] == true) {
        _snack(l10n.setCoversNoneChanged);
        return;
      }
      final failed = {for (final f in (r['failed'] as List? ?? const [])) (f as Map)['uri'] as String};
      await coverFinder.markEmbedded([for (final i in items) if (!failed.contains(i['uri'])) i['id']!]);
      final ok = (r['ok'] as num?)?.toInt() ?? 0;
      _snack(failed.isEmpty ? l10n.setCoversSaved(ok) : l10n.setCoversSavedSomeFailed(ok, failed.length));
    } catch (e) {
      _snack(l10n.setCoversSaveFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
      await _count();
    }
  }

  void _snack(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider);
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(LucideIcons.imageDown),
          title: Text(context.l10n.setOnlineCoversTitle),
          subtitle: Text(context.l10n.setOnlineCoversSubtitle),
          value: s.onlineCovers,
          onChanged: ref.read(appSettingsProvider.notifier).setOnlineCovers,
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.fileImage),
          title: Text(context.l10n.setEmbedCoversTitle),
          subtitle: Text(context.l10n.setEmbedCoversSubtitle),
          value: s.embedCovers,
          onChanged: _busy ? null : _toggleEmbed,
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.tags),
          title: Text(context.l10n.setAutoGenresTitle),
          subtitle: Text(context.l10n.setAutoGenresSubtitle),
          value: s.autoGenres,
          onChanged: ref.read(appSettingsProvider.notifier).setAutoGenres,
        ),
        if (s.embedCovers && (_pending ?? 0) > 0)
          ListTile(
            leading: _busy
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(LucideIcons.save),
            title: Text(_busy ? context.l10n.setCoversSaving : context.l10n.setCoversSaveNow(_pending ?? 0)),
            onTap: _busy ? null : _embedNow,
          ),
      ],
    );
  }
}
