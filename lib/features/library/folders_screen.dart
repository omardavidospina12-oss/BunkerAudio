import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/library/folder_utils.dart';
import '../../data/local/local_music.dart';
import '../../l10n/l10n.dart';
import '../../player/player_providers.dart';
import 'collection_screens.dart';
import 'collection_widgets.dart';

List<LocalFolder> _folders(WidgetRef ref) => groupByFolder(ref.read(libraryProvider).localSongs, localMusic.folders);

/// Cuántas carpetas con música hay (para el número de la Biblioteca).
int folderCount(WidgetRef ref) => _folders(ref).length;

/// "Carpetas": las carpetas del celular que tienen música.
class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final folders = _folders(ref);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.libFolders)),
      body: folders.isEmpty
          ? EmptyMessage(icon: LucideIcons.folder, title: context.l10n.libPhoneEmptyTitle, text: context.l10n.libPhoneEmptyText)
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: folders.length,
              itemBuilder: (_, i) {
                final f = folders[i];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: CoverGrid(ids: [for (final t in f.tracks.take(4)) t.id], icon: LucideIcons.folder),
                  title: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  // La ruta completa: así se distinguen dos carpetas con el mismo nombre.
                  subtitle: Text(f.path == f.name ? countText(f.tracks.length) : '${countText(f.tracks.length)} · ${f.path}',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => context.push('/biblioteca/carpetas/ver?ruta=${Uri.encodeQueryComponent(f.path)}'),
                );
              },
            ),
    );
  }
}

/// Las canciones de una carpeta: reproducir y aleatorio suenan solo esa carpeta.
class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(libraryRevisionProvider);
    final tracks = _folders(ref).where((f) => f.path == path).expand((f) => f.tracks).toList();
    return CollectionScreen(
      title: folderName(path),
      kind: context.l10n.collFolder,
      icon: LucideIcons.folder,
      tracks: tracks,
      empty: EmptyMessage(icon: LucideIcons.folder, title: context.l10n.libPhoneEmptyTitle, text: context.l10n.libPhoneEmptyText),
    );
  }
}
