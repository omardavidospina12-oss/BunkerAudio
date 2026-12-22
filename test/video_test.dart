import 'package:dr_music_free/data/youtube/ytdlp.dart';
import 'package:dr_music_free/player/video_sync.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _f(String id, int h, {String v = 'avc1.4d401f', String a = 'none', String p = 'https', num fps = 25, int? w}) =>
    {'url': 'https://x/$id', 'height': h, 'width': w ?? h * 16 ~/ 9, 'vcodec': v, 'acodec': a, 'protocol': p, 'fps': fps};

void main() {
  group('Elegir el video', () {
    test('H.264 directo, el mayor hasta 720p', () {
      final v = VideoStream.pick([
        _f('sb', 90, v: 'none', p: 'mhtml'),
        _f('360mixto', 360, a: 'mp4a.40.2'),
        _f('480', 480),
        _f('720', 720),
        _f('720vp9', 720, v: 'vp9'),
        _f('720hls', 720, p: 'm3u8_native'),
        _f('1080', 1080),
      ]);
      expect(v?.url, 'https://x/720');
      expect(v?.hls, isFalse);
    });

    test('un video vertical se mide por su ancho', () {
      expect(VideoStream.pick([_f('v720', 1280, w: 720), _f('v360', 640, w: 360)])?.url, 'https://x/v720');
    });

    test('si solo hay más grandes, el menor; si solo hay HLS, ese; si no hay, null', () {
      expect(VideoStream.pick([_f('2160', 2160), _f('1080', 1080)])?.url, 'https://x/1080');
      expect(VideoStream.pick([_f('hls', 480, p: 'm3u8_native')])?.hls, isTrue);
      expect(VideoStream.pick([_f('audio', 0, v: 'none')]), isNull);
      expect(VideoStream.pick(null), isNull);
    });

    test('se guarda con el enlace, y los guardados antes no cuentan como "sin video"', () {
      final s = ResolvedStream.fromYtDlp({'url': 'https://x/a?expire=1800000000', 'formats': [_f('720', 720)]});
      final back = ResolvedStream.fromJson(s.toJson());
      expect(back.video?.url, 'https://x/720');
      expect(back.videoChecked, isTrue);
      final old = s.toJson()..remove('video')..remove('videoChecked');
      expect(ResolvedStream.fromJson(old).videoChecked, isFalse);
    });
  });

  group('Sincronía', () {
    VideoCorrection fix(int video, int audio, {bool playing = true}) => correctVideo(
        video: Duration(milliseconds: video), audio: Duration(milliseconds: audio), playing: playing);

    test('a tiempo no se toca', () {
      expect(fix(10020, 10000).seekTo, isNull);
      expect(fix(10020, 10000).speed, 1);
    });

    test('desfase pequeño: cambia la velocidad hacia el lado correcto', () {
      expect(fix(10300, 10000).speed, lessThan(1));
      expect(fix(9700, 10000).speed, greaterThan(1));
      expect(fix(9700, 10000).seekTo, isNull);
    });

    test('desfase grande o en pausa: salta', () {
      expect(fix(1000, 60000).seekTo, const Duration(milliseconds: 60250));
      expect(fix(1000, 60000, playing: false).seekTo, const Duration(seconds: 60));
      expect(fix(60000, 60100, playing: false).seekTo, isNull);
    });
  });
}
