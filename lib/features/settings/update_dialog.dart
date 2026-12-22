import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../data/updates/update_checker.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';

/// "Hay una nueva versión": novedades y botón para descargar el APK.
Future<void> showUpdateDialog(BuildContext context, UpdateAvailable u) {
  final r = u.release;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      // Se desplaza si no cabe (letra grande, celular acostado).
      scrollable: true,
      icon: const Icon(LucideIcons.circleArrowUp, color: AppColors.accent, size: 36),
      title: Text(ctx.l10n.updateTitle),
      content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ctx.l10n.updateVersionLine(r.version, u.current),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              if (r.title != r.version && r.title != 'v${r.version}') ...[
                const SizedBox(height: 4),
                Text(r.title, style: const TextStyle(color: AppColors.textDim)),
              ],
              const SizedBox(height: 14),
              Text(ctx.l10n.updateNews, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(r.notes.isEmpty ? ctx.l10n.updateNoNotes : r.notes,
                  style: const TextStyle(color: AppColors.textDim, height: 1.4)),
              const SizedBox(height: 14),
              Text(
                ctx.l10n.updateInstallHint,
                style: const TextStyle(color: AppColors.textFaint, fontSize: 12, height: 1.35),
              ),
            ],
          ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.updateLater)),
        if (r.apkUrl == null)
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              launchUrl(Uri.parse(r.pageUrl), mode: LaunchMode.externalApplication);
            },
            child: Text(ctx.l10n.updateViewGithub),
          )
        else
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              // El navegador descarga el APK; Android pide permiso para instalarlo.
              launchUrl(Uri.parse(r.apkUrl!), mode: LaunchMode.externalApplication);
            },
            icon: const Icon(LucideIcons.download, size: 18),
            label: Text(r.apkSize == null
                ? ctx.l10n.updateDownloadApk
                : ctx.l10n.updateDownloadApkSize((r.apkSize! / 1024 / 1024).round())),
          ),
      ],
    ),
  );
}

/// Botón "Buscar actualizaciones" (Ajustes → Acerca de).
class CheckUpdatesButton extends ConsumerStatefulWidget {
  const CheckUpdatesButton({super.key});

  @override
  ConsumerState<CheckUpdatesButton> createState() => _CheckUpdatesButtonState();
}

class _CheckUpdatesButtonState extends ConsumerState<CheckUpdatesButton> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = context.l10n;
    final r = await ref.read(updateCheckerProvider).check();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case UpdateAvailable():
        await showUpdateDialog(context, r);
      case UpToDate(:final current):
        messenger.showSnackBar(SnackBar(content: Text(t.updateUpToDate(current))));
      case NoRepository():
        messenger.showSnackBar(SnackBar(content: Text(t.updateNoRepo)));
      case UpdateFailed(:final message):
        messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: _busy ? null : _check,
        icon: _busy
            ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(LucideIcons.refreshCw, size: 18),
        label: Text(_busy ? context.l10n.updateChecking : context.l10n.updateCheck),
      );
}
