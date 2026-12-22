import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/covers/cover_finder.dart';
import '../data/local/local_music.dart';
import '../data/models/track.dart';
import '../l10n/l10n.dart';

/// Fondos de la app (Ajustes → Fondo). Los degradados van de arriba (halo) hacia el fondo de la app.
class NowPlayingBackground {
  const NowPlayingBackground(this.id, this.colors);
  final String id;

  /// Nombre para mostrar, en el idioma de la app.
  String get label => switch (id) {
        'azul' => l10n.bgBlue,
        'aurora' => l10n.bgAurora,
        'atardecer' => l10n.bgSunset,
        'noche' => l10n.bgNight,
        'negro' => l10n.bgBlack,
        _ => l10n.bgCover,
      };

  /// Halo, transición y fondo (null en "cover": salen de la carátula).
  final List<Color>? colors;

  static const all = [
    NowPlayingBackground('cover', null),
    NowPlayingBackground('azul', [Color(0x4722A6F2), Color(0x147C3AED), AppColors.bg]),
    NowPlayingBackground('aurora', [Color(0x5510B981), Color(0x2206B6D4), AppColors.bg]),
    NowPlayingBackground('atardecer', [Color(0x55F97316), Color(0x22DB2777), AppColors.bg]),
    NowPlayingBackground('noche', [Color(0x557C3AED), Color(0x224F46E5), AppColors.bg]),
    NowPlayingBackground('negro', [Color(0xFF000000), Color(0xFF000000), Color(0xFF000000)]),
  ];

  static NowPlayingBackground byId(String id) => all.firstWhere((b) => b.id == id, orElse: () => all.first);
  static const fallback = [Color(0x4722A6F2), Color(0x147C3AED), AppColors.bg];
}


/// Carátula pequeña de una canción (para el fondo).
Future<ImageProvider?> coverImageOf(String id) async {
  if (id.startsWith(Track.radioPrefix)) return null;
  if (id.startsWith(Track.localPrefix)) {
    final path = await localMusic.art(id) ?? await coverFinder.onlineCover(id);
    return path == null ? null : ResizeImage(FileImage(File(path)), width: 112);
  }
  // Miniatura pequeña de YouTube: basta para sacar colores y es rápida.
  return ResizeImage(CachedNetworkImageProvider('https://i.ytimg.com/vi/$id/mqdefault.jpg'), width: 112);
}
