import '../data/models/track.dart';

/// Posición de [t] en [list] comparando por id. `Track` no define `==`, y la biblioteca
/// reemplaza los objetos por copias (enrich): comparar por identidad daba -1.
int indexOfTrack(List<Track> list, Track t) => list.indexWhere((x) => x.id == t.id);

/// Quita la primera aparición de [t] (por id) de [list]. Devuelve si quitó algo.
bool removeTrack(List<Track> list, Track t) {
  final i = indexOfTrack(list, t);
  if (i < 0) return false;
  list.removeAt(i);
  return true;
}
