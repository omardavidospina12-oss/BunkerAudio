import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme.dart';
import '../../core/app_settings.dart';
import '../../l10n/l10n.dart';
import '../../system/system_channel.dart';

/// Guía para que Android (y sobre todo HyperOS) no cierre la música.
class BatteryGuideScreen extends ConsumerStatefulWidget {
  const BatteryGuideScreen({super.key});

  @override
  ConsumerState<BatteryGuideScreen> createState() => _BatteryGuideScreenState();
}

class _BatteryGuideScreenState extends ConsumerState<BatteryGuideScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Al volver de los ajustes del sistema, se vuelve a comprobar.
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(backgroundStatusProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _notifications() async {
    final s = await Permission.notification.request();
    if (s.isPermanentlyDenied) await SystemChannel.openNotificationSettings();
    ref.invalidate(backgroundStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(backgroundStatusProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.batteryTitle)),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (s) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(
              s.device.isXiaomi
                  ? context.l10n.batteryIntroXiaomi(s.device.manufacturer, s.device.model)
                  : context.l10n.batteryIntro,
              style: const TextStyle(color: AppColors.textDim, height: 1.45),
            ),
            const SizedBox(height: 16),
            _Step(
              n: 1,
              done: s.notifications,
              title: context.l10n.batteryNotifTitle,
              text: context.l10n.batteryNotifText,
              action: context.l10n.batteryAllow,
              onAction: _notifications,
            ),
            _Step(
              n: 2,
              done: s.batteryOk,
              title: context.l10n.batteryRestrictTitle,
              text: s.device.isXiaomi
                  ? context.l10n.batteryRestrictTextXiaomi
                  : context.l10n.batteryRestrictText,
              action: context.l10n.batteryRemoveRestriction,
              onAction: () async {
                await SystemChannel.requestIgnoreBatteryOptimizations();
              },
              secondary: s.device.isXiaomi ? context.l10n.batterySettings : null,
              onSecondary: SystemChannel.openAppBatterySettings,
            ),
            if (s.device.isXiaomi)
              _Step(
                n: 3,
                done: s.autostartDone,
                title: context.l10n.batteryAutostartTitle,
                text: context.l10n.batteryAutostartText,
                action: context.l10n.batteryOpenAutostart,
                onAction: SystemChannel.openAutostart,
                footer: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(context.l10n.batteryAutostartDone),
                  value: s.autostartDone,
                  onChanged: (v) => ref.read(appSettingsProvider.notifier).setAutostartDone(v ?? false),
                ),
              ),
            if (s.device.isXiaomi)
              _Tip(
                text: context.l10n.batteryTip,
              ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.n,
    required this.done,
    required this.title,
    required this.text,
    required this.action,
    required this.onAction,
    this.secondary,
    this.onSecondary,
    this.footer,
  });

  final int n;
  final bool done;
  final String title;
  final String text;
  final String action;
  final Future<void> Function() onAction;
  final String? secondary;
  final Future<void> Function()? onSecondary;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: done ? AppColors.accent.withValues(alpha: .5) : AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: done ? AppColors.accent : AppColors.surface3,
                  child: done
                      ? const Icon(LucideIcons.check, size: 16, color: AppColors.accentInk)
                      : Text('$n', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                if (done) Text(context.l10n.batteryDone, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Text(text, style: const TextStyle(color: AppColors.textDim, height: 1.4)),
            if (!done || footer != null) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!done) FilledButton(onPressed: onAction, child: Text(action)),
                  if (secondary != null && !done)
                    OutlinedButton(onPressed: onSecondary, child: Text(secondary!)),
                ],
              ),
            ],
            ?footer,
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(LucideIcons.lightbulb, size: 18, color: AppColors.warn),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.textDim, height: 1.4))),
          ],
        ),
      );
}
