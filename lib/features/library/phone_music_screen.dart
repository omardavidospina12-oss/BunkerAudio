import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/local/local_music.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import 'collection_screens.dart';
import 'collection_widgets.dart';

/// "En tu celular": música del celular y descargas de la app, todo junto.
class PhoneMusicScreen extends ConsumerStatefulWidget {
  const PhoneMusicScreen({super.key});

  @override
  ConsumerState<PhoneMusicScreen> createState() => _PhoneMusicScreenState();
}

class _PhoneMusicScreenState extends ConsumerState<PhoneMusicScreen> {
  bool? _granted; // null mientras se revisa
  bool _blocked = false; // Android ya no deja preguntar: hay que ir a Ajustes
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final ok = await localMusic.hasPermission();
    if (!mounted) return;
    setState(() => _granted = ok);
    if (ok) await _scan();
  }

  Future<void> _scan() async {
    setState(() => _scanning = true);
    try {
      ref.read(libraryProvider).setLocalSongs(await localMusic.scan());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.libPhoneReadError('$e'))));
      }
    }
    if (mounted) setState(() => _scanning = false);
  }

  Future<void> _ask() async {
    if (_blocked) {
      await localMusic.openSettings();
      return;
    }
    final r = await localMusic.requestPermission();
    if (!mounted) return;
    setState(() {
      _granted = r == true;
      _blocked = r == null;
    });
    if (r == true) await _scan();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(libraryRevisionProvider);
    final lib = ref.read(libraryProvider);
    final songs = lib.offlineSongs;
    final local = lib.localCount;
    final downloaded = songs.length - local;
    return CollectionScreen(
      title: context.l10n.libOnPhone,
      kind: context.l10n.dlOffline,
      icon: LucideIcons.smartphone,
      coverColor: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0F9D8A), AppColors.accent],
      ),
      tracks: songs,
      actions: [
        if (_granted == true)
          IconButton(
            tooltip: context.l10n.libRescan,
            onPressed: _scanning ? null : _scan,
            icon: _scanning
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(LucideIcons.refreshCw),
          ),
      ],
      banner: _granted == false
          ? _PermissionCard(blocked: _blocked, onAsk: _ask)
          : (_granted == true && songs.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: Text(
                    context.l10n.libPhoneSummary(countText(local), countText(downloaded)),
                    style: const TextStyle(color: AppColors.textFaint, fontSize: 12),
                  ),
                )
              : null),
      empty: _granted == true && !_scanning
          ? EmptyMessage(
              icon: LucideIcons.smartphone,
              title: context.l10n.libPhoneEmptyTitle,
              text: context.l10n.libPhoneEmptyText,
            )
          : null,
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.blocked, required this.onAsk});
  final bool blocked;
  final VoidCallback onAsk;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(LucideIcons.folderOpen, color: AppColors.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.l10n.libPermTitle,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              blocked
                  ? context.l10n.libPermBlocked
                  : context.l10n.libPermText,
              style: const TextStyle(color: AppColors.textDim, height: 1.4),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onAsk, child: Text(blocked ? context.l10n.libOpenSettings : context.l10n.libAllowAccess)),
          ],
        ),
      );
}
