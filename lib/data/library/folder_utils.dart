import '../models/track.dart';

/// Carpeta con música del celular.
class LocalFolder {
  const LocalFolder(this.path, this.tracks);

  /// Ruta completa (sirve de identificador: dos carpetas pueden llamarse igual).
  final String path;
  final List<Track> tracks;

  /// Nombre que se muestra: la última parte de la ruta.
  String get name => folderName(path);
}

String folderName(String path) {
  final clean = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
  final i = clean.lastIndexOf('/');
  final n = i < 0 ? clean : clean.substring(i + 1);
  return n.isEmpty ? '/' : n;
}

/// Agrupa las canciones por carpeta. [folders] dice la carpeta de cada canción (por id);
/// las que no tienen carpeta conocida no aparecen. Orden: por nombre y luego por ruta.
List<LocalFolder> groupByFolder(Iterable<Track> tracks, Map<String, String> folders) {
  final byPath = <String, List<Track>>{};
  for (final t in tracks) {
    final p = folders[t.id];
    if (p != null) (byPath[p] ??= []).add(t);
  }
  final out = [for (final e in byPath.entries) LocalFolder(e.key, e.value)];
  out.sort((a, b) {
    final c = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return c != 0 ? c : a.path.compareTo(b.path);
  });
  return out;
}
