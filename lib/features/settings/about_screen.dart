import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../l10n/l10n.dart';
import '../../system/system_channel.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/legal_notice.dart';
import 'update_dialog.dart';
import '../../widgets/app_sheet.dart';

/// Versión instalada (la de pubspec.yaml, leída de Android).
final _version = SystemChannel.appVersion();

/// Donación voluntaria: Ko-fi y llave Bre-B. La app es y seguirá siendo gratis.
void _showDonate(BuildContext context) => showAppSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ctx.l10n.aboutDonateTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                ctx.l10n.aboutDonateBody,
                style: const TextStyle(color: AppColors.textDim, height: 1.4),
              ),
              const SizedBox(height: 16),
              if (koFiUrl != null)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(LucideIcons.coffee, size: 18),
                    label: Text(ctx.l10n.aboutKofi),
                    onPressed: () => launchUrl(Uri.parse(koFiUrl!), mode: LaunchMode.externalApplication),
                  ),
                ),
              if (breBKey != null) ...[
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.key),
                  title: Text(ctx.l10n.aboutBreBKey),
                  subtitle: SelectableText(breBKey!,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.accent)),
                  trailing: IconButton(
                    tooltip: ctx.l10n.aboutCopyKey,
                    icon: const Icon(LucideIcons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: breBKey!));
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(ctx.l10n.aboutKeyCopied)));
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static Future<void> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.aboutTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(
            children: [
              const AppLogo(),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(appName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  FutureBuilder<String>(
                    future: _version,
                    builder: (_, s) =>
                        Text(context.l10n.aboutVersion(s.data ?? '…'), style: const TextStyle(color: AppColors.textDim)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.aboutMadeBy,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (githubRepo != null) const CheckUpdatesButton(),
              if (donationsEnabled)
                OutlinedButton.icon(
                  icon: const Text('☕'),
                  label: Text(context.l10n.aboutDonateButton),
                  onPressed: () => _showDonate(context),
                ),
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.code, size: 18),
                label: Text(repoUrl == null ? context.l10n.aboutCodeSoon : context.l10n.aboutCode),
                onPressed: repoUrl == null ? null : () => _open(repoUrl!),
              ),
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.externalLink, size: 18),
                label: const Text('$originalName (original)'),
                onPressed: () => _open(originalRepoUrl),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(context.l10n.aboutLegal, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const LegalNotice(),
          const SizedBox(height: 16),
          Text(context.l10n.aboutLicense, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            context.l10n.aboutLicenseText(appAuthor),
            style: const TextStyle(color: AppColors.textDim, height: 1.45),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              icon: const Icon(LucideIcons.scrollText, size: 18),
              label: Text(context.l10n.aboutLibraries),
              onPressed: () async {
                final v = await _version;
                if (!context.mounted) return;
                showLicensePage(
                context: context,
                applicationName: appName,
                applicationVersion: v,
                applicationLegalese: '$appName, basada en $originalName\n© 2026 $appAuthor · GPL-3.0',
              );
              },
            ),
          ),
        ],
      ),
    );
  }
}
