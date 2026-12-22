import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'app_logo.dart';

import '../app/theme.dart';
import '../data/covers/cover_finder.dart';
import '../data/local/local_music.dart';
import '../data/models/track.dart';

/// Carátula cuadrada de una canción o emisora.
class Artwork extends StatelessWidget {
  const Artwork({super.key, required this.track, this.size = 48, this.radius = AppRadius.sm, this.large = false});

  final Track? track;
  final double size;
  final double radius;

  /// Usa la miniatura grande (pantalla "Reproduciendo").
  final bool large;

  @override
  Widget build(BuildContext context) {
    final t = track;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: t == null
            ? CoverPlaceholder(size: size)
            : CoverImage(id: t.id, artUri: t.artUri, large: large, size: size, track: t),
      ),
    );
  }
}

/// Sin carátula: el logo de BunkerAudio, o un ícono sobre un degradado (p. ej. la radio).
class CoverPlaceholder extends StatelessWidget {
  const CoverPlaceholder({super.key, required this.size, this.icon});
  final double size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => icon == null
      ? SizedBox.expand(child: Image.asset(logoAsset, fit: BoxFit.cover))
      : DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.logoGradient),
          child: Center(child: Icon(icon, color: Colors.white70, size: size * .4)),
        );
}

/// Imagen según el origen: YouTube (miniatura), celular (carátula del archivo) o radio (logo).
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.id, this.artUri, this.large = false, this.size = 48, this.track});

  /// La canción (con título y artista, para buscar la carátula en internet si el archivo no la trae).
  final Track? track;

  final String id;
  final String? artUri;
  final bool large;
  final double size;

  @override
  Widget build(BuildContext context) {
    final art = artUri;
    if (id.startsWith(Track.radioPrefix)) return _RadioLogo(url: art, size: size);
    if (art != null && art.startsWith('/')) return _file(art);
    if (id.startsWith(Track.localPrefix)) {
      final t = track;
      return FutureBuilder<String?>(
        future: t == null ? localMusic.art(id) : coverFinder.coverFor(t),
        builder: (_, snap) => snap.data == null ? CoverPlaceholder(size: size) : _file(snap.data!),
      );
    }
    final small = 'https://i.ytimg.com/vi/$id/mqdefault.jpg';
    return CachedNetworkImage(
      imageUrl: large ? 'https://i.ytimg.com/vi/$id/hq720.jpg' : small,
      fit: BoxFit.cover,
      fadeInDuration: AppMotion.normal,
      placeholder: (_, _) => CoverPlaceholder(size: size),
      errorWidget: (_, _, _) =>
          large ? CachedNetworkImage(imageUrl: small, fit: BoxFit.cover) : CoverPlaceholder(size: size),
    );
  }

  Widget _file(String path) => Image.file(
        File(path),
        fit: BoxFit.cover,
        cacheWidth: large ? null : 256,
        errorBuilder: (_, _, _) => CoverPlaceholder(size: size),
      );
}

/// Logo de la emisora sobre un fondo suave (los logos suelen ser pequeños o con transparencia).
class _RadioLogo extends StatelessWidget {
  const _RadioLogo({required this.url, required this.size});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = CoverPlaceholder(size: size, icon: LucideIcons.radio);
    if (url == null || url!.isEmpty) return fallback;
    return ColoredBox(
      color: AppColors.surface3,
      child: Padding(
        padding: EdgeInsets.all(size * .1),
        child: CachedNetworkImage(
          imageUrl: url!,
          fit: BoxFit.contain,
          placeholder: (_, _) => const SizedBox.shrink(),
          errorWidget: (_, _, _) => fallback,
        ),
      ),
    );
  }
}
