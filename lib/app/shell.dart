import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_settings.dart';
import '../player/player_providers.dart';
import '../features/settings/update_dialog.dart';
import '../features/welcome/welcome_screen.dart';
import '../l10n/l10n.dart';
import '../widgets/legal_notice.dart';
import '../widgets/mini_player.dart';
import 'theme.dart';
import '../widgets/app_sheet.dart';

/// Estructura principal: contenido + mini reproductor + barra inferior.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StreamSubscription<String>? _errors;
  StreamSubscription<String>? _downloads;

  @override
  void initState() {
    super.initState();
    _errors = ref.read(audioHandlerProvider).errors.listen((m) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    });
    // Avisos de descargas (terminada / error), salvo cuando se ve la pantalla de Descargas.
    _downloads = ref.read(downloadManagerProvider).messages.stream.listen((m) {
      if (!mounted) return;
      final here = GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
      if (here == '/biblioteca/descargas' && m.startsWith(l10n.dlDoneMessage(''))) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Primera vez: bienvenida, luego el aviso legal; después, una vez al día, actualizaciones.
      if (!ref.read(appSettingsProvider).welcomeDone) await showWelcome(context);
      if (!mounted) return;
      if (!ref.read(appSettingsProvider).legalAccepted) {
        showLegalDialog(context, ref.read(appSettingsProvider.notifier).acceptLegal);
      } else {
        _checkUpdates();
      }
    });
  }

  /// Al abrir la app (máximo una vez al día): ¿hay una versión nueva en GitHub?
  Future<void> _checkUpdates() async {
    try {
      final u = await ref.read(updateCheckerProvider).checkDaily();
      if (u != null && mounted) await showUpdateDialog(context, u);
    } catch (_) {
      // Sin internet o GitHub no responde: se intentará otro día.
    }
  }

  @override
  void dispose() {
    _errors?.cancel();
    _downloads?.cancel();
    super.dispose();
  }

  /// Android 13+: sin este permiso no se ve la notificación de reproducción (controles en la
  /// barra y en la pantalla de bloqueo). Se pide la primera vez que suena algo.
  Future<void> _onFirstPlay() async {
    if (await Permission.notification.isDenied) await Permission.notification.request();
    await _maybeOfferBatteryGuide();
  }

  /// La primera vez que suena algo en un Xiaomi sin ajustar, se ofrece la guía.
  Future<void> _maybeOfferBatteryGuide() async {
    final settings = ref.read(appSettingsProvider);
    if (settings.batteryPromptShown) return;
    final status = await ref.read(backgroundStatusProvider.future);
    if (!mounted || !status.device.isXiaomi || status.allOk) return;
    ref.read(appSettingsProvider.notifier).markBatteryPromptShown();
    await showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.batteryCharging, color: AppColors.accent, size: 32),
              const SizedBox(height: 12),
              Text(ctx.l10n.shellBatteryTitle,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                ctx.l10n.shellBatteryText,
                style: const TextStyle(color: AppColors.textDim, height: 1.45),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.l10n.shellNotNow)),
                  const Spacer(),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/ajustes/bateria');
                    },
                    child: Text(ctx.l10n.shellAdjust),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(mediaItemProvider, (prev, next) {
      if (prev?.value == null && next.value != null) _onFirstPlay();
    });
    final shell = widget.shell;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              NavigationDestination(icon: const Icon(LucideIcons.house), label: context.l10n.shellHome),
              NavigationDestination(icon: const Icon(LucideIcons.search), label: context.l10n.shellSearch),
              NavigationDestination(icon: const Icon(LucideIcons.radio), label: context.l10n.shellRadio),
              NavigationDestination(icon: const Icon(LucideIcons.library), label: context.l10n.shellLibrary),
              NavigationDestination(icon: const Icon(LucideIcons.settings), label: context.l10n.shellSettings),
            ],
          ),
        ],
      ),
    );
  }
}
