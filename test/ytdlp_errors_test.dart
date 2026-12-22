import 'package:dr_music_free/data/youtube/youtube_repository.dart';
import 'package:dr_music_free/data/youtube/ytdlp.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('errores del motor de YouTube: se actualiza yt-dlp y se reintenta', () {
    for (final raw in [
      'ERROR: [youtube] abc: Sign in to confirm you’re not a bot',
      'ERROR: unable to download video data: HTTP Error 403: Forbidden',
      'ERROR: [youtube] abc: Unable to extract nsig function code',
      'ERROR: [youtube] abc: Requested format is not available',
      'ERROR: [youtube] abc: Unable to download webpage: HTTP Error 403: Forbidden',
    ]) {
      expect(YoutubeRepository.isEngineError(YtDlpException(raw)), isTrue, reason: raw);
    }
    // Errores del reproductor con el enlace de YouTube.
    expect(YoutubeRepository.isEngineError(Exception('(0) Source error')), isTrue);
    expect(YoutubeRepository.isEngineError(Exception('Response code: 403')), isTrue);
  });

  test('sin internet o video borrado: no se actualiza yt-dlp', () {
    for (final raw in [
      'ERROR: [youtube] abc: Unable to download API page: <urlopen error [Errno 7] No address associated with hostname>',
      'ERROR: [youtube] abc: Failed to resolve www.youtube.com',
      'ERROR: [youtube] abc: Video unavailable',
      'ERROR: [youtube] abc: Private video',
    ]) {
      expect(YoutubeRepository.isEngineError(YtDlpException(raw)), isFalse, reason: raw);
    }
  });
}
