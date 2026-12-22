import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import '../../widgets/app_sheet.dart';

/// Elegir el temporizador para dormir.
Future<void> showSleepTimerSheet(BuildContext context, WidgetRef ref) {
  final h = ref.read(audioHandlerProvider);
  final active = h.sleepTimer.value != null;
  final s = context.l10n;
  void set({Duration? after, bool endOfTrack = false}) {
    h.setSleepTimer(after: after, endOfTrack: endOfTrack);
    final text = after != null
        ? s.sleepPausesIn(after.inMinutes)
        : endOfTrack
            ? s.sleepPausesAtEnd
            : s.sleepOff;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  return showAppSheet<void>(
    context: context,
    builder: (ctx) {
      Widget option(String label, {Duration? after, bool endOfTrack = false, IconData icon = LucideIcons.timer}) =>
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            onTap: () {
              Navigator.pop(ctx);
              set(after: after, endOfTrack: endOfTrack);
            },
          );
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.moon, color: AppColors.accent),
              title: Text(s.sleepTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.sleepSubtitle),
            ),
            const Divider(),
            for (final m in [15, 30, 45, 60]) option(s.sleepMinutes(m), after: Duration(minutes: m)),
            if (!h.isRadio) option(s.sleepEndOfTrack, endOfTrack: true, icon: LucideIcons.music),
            if (active)
              ListTile(
                leading: const Icon(LucideIcons.timerOff, color: AppColors.danger),
                title: Text(s.sleepTurnOff),
                onTap: () {
                  Navigator.pop(ctx);
                  set();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

/// Luna de la barra de arriba: con temporizador muestra la cuenta regresiva.
class SleepTimerButton extends ConsumerStatefulWidget {
  const SleepTimerButton({super.key});

  @override
  ConsumerState<SleepTimerButton> createState() => _SleepTimerButtonState();
}

class _SleepTimerButtonState extends ConsumerState<SleepTimerButton> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(audioHandlerProvider).sleepTimer.value != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(sleepTimerProvider).value;
    if (timer == null) {
      return IconButton(
        tooltip: context.l10n.sleepTitle,
        icon: const Icon(LucideIcons.moon, size: 22),
        onPressed: () => showSleepTimerSheet(context, ref),
      );
    }
    final left = ref.read(audioHandlerProvider).sleepRemaining();
    final text = left == null
        ? (timer.endOfTrack ? context.l10n.sleepEnd : '…')
        : formatCountdown(left);
    final fading = left != null && left.inSeconds < 30;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ActionChip(
        tooltip: timer.endOfTrack ? context.l10n.sleepTooltipEnd : context.l10n.sleepTooltipIn(text),
        avatar: Icon(LucideIcons.moon, size: 16, color: fading ? AppColors.warn : AppColors.accent),
        label: Text(text,
            style: TextStyle(
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w700,
                color: fading ? AppColors.warn : AppColors.accent)),
        onPressed: () => showSleepTimerSheet(context, ref),
      ),
    );
  }
}

/// "44:59" / "1:00:00"
String formatCountdown(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  final mm = h > 0 ? m.toString().padLeft(2, '0') : '$m';
  return '${h > 0 ? '$h:' : ''}$mm:${sec.toString().padLeft(2, '0')}';
}
