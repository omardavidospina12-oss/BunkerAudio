import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_settings.dart';
import '../../l10n/l10n.dart';
import '../../widgets/app_logo.dart';

/// Bienvenida (una sola vez): qué es la app y cómo quiere el usuario que lo saludemos.
Future<void> showWelcome(BuildContext context) => Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const WelcomeScreen(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  late final _name = TextEditingController(text: ref.read(appSettingsProvider).userName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _start() {
    ref.read(appSettingsProvider.notifier).finishWelcome(_name.text);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    Widget feature(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: AppColors.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(text, style: const TextStyle(color: AppColors.textDim, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        );

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -.8),
              radius: 1.2,
              colors: [Color(0x4022A6F2), Color(0x107C3AED), AppColors.bg],
              stops: [0, .45, 1],
            ),
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
              children: [
                const Center(child: AppLogo(size: 88)),
                const SizedBox(height: 22),
                Text(
                  context.l10n.welcomeTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.welcomeSubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textDim, fontSize: 16),
                ),
                const SizedBox(height: 30),
                feature(LucideIcons.music, context.l10n.welcomeYtTitle, context.l10n.welcomeYtText),
                feature(LucideIcons.radio, context.l10n.welcomeRadioTitle, context.l10n.welcomeRadioText),
                feature(LucideIcons.micVocal, context.l10n.welcomeLyricsTitle, context.l10n.welcomeLyricsText),
                const SizedBox(height: 16),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  maxLength: 24,
                  onSubmitted: (_) => _start(),
                  decoration: InputDecoration(
                    labelText: context.l10n.welcomeNameLabel,
                    hintText: context.l10n.welcomeNameHint,
                    prefixIcon: const Icon(LucideIcons.userRound, size: 20),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _start,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(context.l10n.welcomeStart, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 10),
                Text(
                  context.l10n.welcomeNamePrivacy,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
