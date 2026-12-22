import 'package:dr_music_free/data/models/track.dart';
import 'package:dr_music_free/player/queue_utils.dart';
import 'package:flutter_test/flutter_test.dart';

Track _t(String id, {bool liked = false}) => Track(id: id, title: id, artist: 'a', liked: liked);

void main() {
  test('indexOfTrack encuentra la canción aunque sea otra copia del mismo objeto', () {
    final original = [_t('a'), _t('b'), _t('c')];
    // La biblioteca devuelve copias (enrich): distinta identidad, mismo id.
    final cur = original[1].copyWith(liked: true);
    expect(original.indexOf(cur), -1, reason: 'así fallaba antes (identidad)');
    expect(indexOfTrack(original, cur), 1);
  });

  test('indexOfTrack devuelve -1 si la canción no está', () {
    expect(indexOfTrack([_t('a')], _t('z')), -1);
  });

  test('removeTrack quita solo la primera aparición, por id', () {
    final list = [_t('a'), _t('b'), _t('a')];
    expect(removeTrack(list, _t('a', liked: true)), isTrue);
    expect(list.map((t) => t.id), ['b', 'a']);
    expect(removeTrack(list, _t('z')), isFalse);
    expect(list.length, 2);
  });
}
