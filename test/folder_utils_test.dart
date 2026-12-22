import 'package:dr_music_free/data/library/folder_utils.dart';
import 'package:dr_music_free/data/models/track.dart';
import 'package:flutter_test/flutter_test.dart';

Track t(String id) => Track(id: id, title: id, artist: 'a');

void main() {
  test('el nombre es la última parte de la ruta', () {
    expect(folderName('Music/Salsa'), 'Salsa');
    expect(folderName('Music/Salsa/'), 'Salsa');
    expect(folderName('Download'), 'Download');
    expect(folderName(''), '/');
  });

  test('dos carpetas con el mismo nombre no se mezclan', () {
    final tracks = [t('a'), t('b'), t('c'), t('d')];
    final folders = {'a': 'Music/Salsa', 'b': 'Music/Salsa', 'c': 'Download/Salsa', 'd': 'Music/Rock'};
    final g = groupByFolder(tracks, folders);
    expect(g.map((f) => f.path), ['Music/Rock', 'Download/Salsa', 'Music/Salsa']);
    expect(g[1].tracks.map((x) => x.id), ['c']);
    expect(g[2].tracks.map((x) => x.id), ['a', 'b']);
  });

  test('las canciones sin carpeta conocida no aparecen', () {
    expect(groupByFolder([t('x')], {}), isEmpty);
  });
}
