import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models/track.dart';
import '../l10n/l10n.dart';
import '../player/player_providers.dart';
import 'app_sheet.dart';

/// Pide un nombre (crear o renombrar lista, nuevo género, tu nombre). Devuelve null si se cancela.
/// Es una hoja inferior y no un diálogo: con el celular acostado el teclado deja muy poco
/// espacio y un diálogo no cabe; la hoja sube con el teclado y se desplaza.
Future<String?> promptName(BuildContext context,
        {required String title,
        String initial = '',
        String? action,
        String? hint,
        int maxLength = 60,
        bool allowEmpty = false,
        TextCapitalization capitalization = TextCapitalization.sentences}) =>
    showAppSheet<String>(
      context: context,
      builder: (_) => _NameDialog(
        title: title,
        initial: initial,
        action: action,
        hint: hint,
        maxLength: maxLength,
        allowEmpty: allowEmpty,
        capitalization: capitalization,
      ),
    );

/// El diálogo es dueño de su controlador: lo libera cuando el diálogo se destruye
/// (después de la animación de cierre), no al devolver el resultado.
class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.action,
    required this.hint,
    required this.maxLength,
    required this.allowEmpty,
    required this.capitalization,
  });
  final String title;
  final String initial;
  final String? action;
  final String? hint;
  final int maxLength;
  final bool allowEmpty;
  final TextCapitalization capitalization;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = _controller.text.trim();
    if (v.isNotEmpty || widget.allowEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: widget.capitalization,
              maxLength: widget.maxLength,
              decoration: InputDecoration(hintText: widget.hint ?? context.l10n.playlistNameHint),
              onSubmitted: (_) => _submit(),
            ),
            SizedBox(
              width: double.infinity,
              child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel)),
                FilledButton(onPressed: _submit, child: Text(widget.action ?? context.l10n.commonSave)),
              ],
            ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confirmación simple (borrar). Devuelve true si se acepta.
Future<bool> confirm(BuildContext context, {required String title, required String text, String? action}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      // Se desplaza si no cabe (letra grande, celular acostado).
      scrollable: true,
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l10n.commonCancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(action ?? ctx.l10n.playlistDeleteAction),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// "Añadir a una lista": elige una lista o crea una nueva.
Future<void> showPlaylistPicker(BuildContext context, WidgetRef ref, List<Track> tracks) async {
  final library = ref.read(libraryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final lists = await library.playlists();
  if (!context.mounted) return;

  Future<void> addTo(int id, String name) async {
    var added = 0;
    for (final t in tracks) {
      if (await library.addToPlaylist(id, t)) added++;
    }
    final text = tracks.length == 1
        ? (added == 1 ? l10n.playlistAdded(name) : l10n.playlistAlreadyIn(name))
        : l10n.playlistAddedMany(added, name);
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  await showAppSheet<void>(
      scroll: false,
    context: context,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(ctx.l10n.playlistAddTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.accentSoft,
                child: Icon(LucideIcons.plus, color: AppColors.accent),
              ),
              title: Text(ctx.l10n.playlistNew),
              onTap: () async {
                Navigator.pop(ctx);
                final name = await promptName(context, title: l10n.playlistNew, action: l10n.commonCreate);
                if (name == null) return;
                final id = await library.createPlaylist(name);
                await addTo(id, name);
              },
            ),
            for (final p in lists)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surface3,
                  child: Icon(LucideIcons.listMusic, color: AppColors.textDim),
                ),
                title: Text(p.name),
                subtitle: Text(ctx.l10n.commonSongCount(p.count)),
                onTap: () {
                  Navigator.pop(ctx);
                  addTo(p.id, p.name);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Asignar género a una canción (o crear uno nuevo).
Future<void> showGenrePicker(BuildContext context, WidgetRef ref, Track t) async {
  final library = ref.read(libraryProvider);
  final genres = await library.genres();
  if (!context.mounted) return;
  await showAppSheet<void>(
      scroll: false,
    context: context,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(ctx.l10n.collGenre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            for (final g in genres)
              ListTile(
                leading: Icon(g.name == t.genre ? LucideIcons.circleCheck : LucideIcons.circle,
                    color: g.name == t.genre ? AppColors.accent : AppColors.textFaint),
                title: Text(g.name),
                onTap: () {
                  Navigator.pop(ctx);
                  library.setGenre(t, g.name);
                },
              ),
            if (t.genre != null)
              ListTile(
                leading: const Icon(LucideIcons.x),
                title: Text(ctx.l10n.playlistRemoveGenre),
                onTap: () {
                  Navigator.pop(ctx);
                  library.setGenre(t, null);
                },
              ),
            ListTile(
              leading: const Icon(LucideIcons.plus),
              title: Text(ctx.l10n.collNewGenre),
              onTap: () async {
                Navigator.pop(ctx);
                final name = await promptName(context, title: l10n.collNewGenre, action: l10n.commonCreate);
                if (name == null) return;
                await library.createGenre(name);
                await library.setGenre(t, name);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
