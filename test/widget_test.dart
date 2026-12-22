import 'package:dr_music_free/core/format.dart';
import 'package:dr_music_free/core/title_parser.dart';
import 'package:dr_music_free/data/models/track.dart';
import 'package:dr_music_free/data/youtube/ytdlp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('greeting (igual que el escritorio)', () {
    String at(int h, int m) => greeting(DateTime(2026, 1, 1, h, m));
    test('mañana 5:00–11:59', () {
      expect(at(5, 0), 'Buenos días');
      expect(at(11, 59), 'Buenos días');
    });
    test('tarde 12:00–18:29', () {
      expect(at(12, 0), 'Buenas tardes');
      expect(at(18, 29), 'Buenas tardes');
    });
    test('noche 18:30–4:59', () {
      expect(at(18, 30), 'Buenas noches');
      expect(at(4, 59), 'Buenas noches');
    });
  });

  test('formatDuration', () {
    expect(formatDuration(const Duration(seconds: 285)), '4:45');
    expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
    expect(formatDuration(null), '--:--');
  });

  test('Track.fromYtDlp quita " - Topic" y redondea la duración', () {
    final t = Track.fromYtDlp({'id': 'oWBf9hfW_4Y', 'title': 'Rebelión', 'channel': 'Joe Arroyo - Topic', 'duration': 284.6});
    expect(t.artist, 'Joe Arroyo');
    expect(t.duration, const Duration(seconds: 285));
  });

  test('ResolvedStream toma la caducidad del enlace', () {
    final s = ResolvedStream.fromYtDlp({
      'url': 'https://rr1.googlevideo.com/videoplayback?expire=1800000000&itag=140',
      'http_headers': {'User-Agent': 'x'},
      'ext': 'm4a',
    });
    expect(s.expiresAt, DateTime.fromMillisecondsSinceEpoch(1800000000 * 1000));
    expect(s.headers['User-Agent'], 'x');
  });

  test('YtDlpException deja solo la línea ERROR', () {
    final e = YtDlpException('WARNING: algo\nERROR: [youtube] abc: Video unavailable\n');
    expect(e.message, '[youtube] abc: Video unavailable');
  });

  group('Limpieza de títulos (F2)', () {
    void check(String raw, String? channel, String artist, String title) {
      final r = parseYoutubeTitle(raw, channel);
      expect((r.artist, r.title), (artist, title), reason: raw);
    }

    test('artista - canción con ruido', () {
      check('Linkin Park - In The End (Official HD Music Video)', 'Linkin Park', 'Linkin Park', 'In The End');
      check('🔥 Bad Bunny - Tití Me Preguntó [4K] 🔥 #trending', 'Bad Bunny', 'Bad Bunny', 'Tití Me Preguntó');
      check('Juanes - A Dios Le Pido HD', 'JuanesVEVO', 'Juanes', 'A Dios Le Pido');
      check('JOE ARROYO - LA REBELION | CON LETRA', 'x', 'Joe Arroyo', 'La Rebelion');
    });

    test('orden invertido "Canción - Artista"', () {
      check('La Rebelión - Joe Arroyo', 'Joe Arroyo', 'Joe Arroyo', 'La Rebelión');
      check('In The End [Official HD Music Video] - Linkin Park', null, 'Linkin Park', 'In The End');
    });

    test('canal automático "- Topic"', () {
      check('Rebelión', 'Joe Arroyo - Topic', 'Joe Arroyo', 'Rebelión');
    });

    test('artista conocido dentro del título', () {
      expect(splitKnownArtist('En Barranquilla Me Quedo. Joe Arroyo', ['Joe Arroyo']),
          (artist: 'Joe Arroyo', title: 'En Barranquilla Me Quedo'));
    });

    test('etiqueta de videos largos', () {
      expect(longLabel('Joe Arroyo Concierto en Londres', const Duration(minutes: 70)), 'En vivo');
      expect(longLabel('Joe Arroyo Éxitos', const Duration(minutes: 27)), 'Álbum completo');
      expect(longLabel('Tema', const Duration(minutes: 4)), isNull);
    });
  });
}
