import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/track.dart';
import '../data/youtube/browse_models.dart';
import '../l10n/l10n.dart';
import '../player/player_providers.dart';
import 'app_sheet.dart';

/// "Iniciar radio" de una canción: suena ella y la cola se llena con parecidas.
void startTrackRadio(BuildContext context, WidgetRef ref, Track t) {
  final messenger = ScaffoldMessenger.of(context);
  ref.read(audioHandlerProvider).startRadio(t, name: context.l10n.radioOfName(t.title));
  messenger.showSnackBar(SnackBar(content: Text(context.l10n.radioTrackStarted(t.title))));
}

/// "Iniciar radio" de un artista: empieza con su canción más conocida y sigue con parecidas.
Future<void> startArtistRadio(BuildContext context, WidgetRef ref, String name) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  messenger.showSnackBar(SnackBar(content: Text(l.radioPreparingArtist(name))));
  try {
    final seed = await ref.read(recommenderProvider).artistSeed(name);
    if (seed == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.radioArtistNoSongs(name))));
      return;
    }
    await ref.read(audioHandlerProvider).startRadio(seed, name: l.radioOfName(name));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(l.radioStartError('$e'))));
  }
}

/// Menú ⋮ de un artista.
Future<void> showArtistMenu(BuildContext context, WidgetRef ref, String name, {YtArtist? channel}) {
  return showAppSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(LucideIcons.mic),
            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: channel == null ? null : Text(channel.followersText),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(LucideIcons.radio),
            title: Text(context.l10n.radioStart),
            subtitle: Text(context.l10n.radioStartArtistSubtitle),
            onTap: () {
              Navigator.pop(ctx);
              startArtistRadio(context, ref, name);
            },
          ),
          if (channel != null)
            ListTile(
              leading: const Icon(LucideIcons.user),
              title: Text(context.l10n.radioViewArtist),
              onTap: () {
                Navigator.pop(ctx);
                openYtArtist(context, channel);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Pantalla de un artista de YouTube.
void openYtArtist(BuildContext context, YtArtist a) => context.push(Uri(
      path: '/buscar/artista/${a.id}',
      queryParameters: {'nombre': a.name, 'foto': ?a.thumbnail, 'seg': ?a.followers?.toString()},
    ).toString());

/// Pantalla de una lista o álbum de YouTube.
void openYtPlaylist(BuildContext context, YtPlaylist p) => context.push(Uri(
      path: '/buscar/lista/${p.id}',
      queryParameters: {'titulo': p.title, 'autor': ?p.owner, 'foto': ?p.thumbnail, if (p.isAlbum) 'album': '1'},
    ).toString());
