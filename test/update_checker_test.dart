import 'package:dr_music_free/core/app_info.dart';
import 'package:dr_music_free/data/updates/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin repositorio propio no se ofrecen las versiones de la app original', () {
    expect(githubRepo, isNull);
    expect(repoUrl, isNull);
  });

  test('con la 1.0.0 instalada y la 1.0.0 publicada no hay aviso', () {
    final r = UpdateChecker.parseRelease({
      'tag_name': 'v1.0.0',
      'name': 'DR Music Free v1.0.0',
      'body': '## Novedades',
      'html_url': 'https://github.com/codigodan/dr-music-android/releases/tag/v1.0.0',
      'assets': [
        {'name': 'SHA256SUMS.txt', 'browser_download_url': 'https://x/SHA256SUMS.txt', 'size': 100},
        {'name': 'DR-Music-Free-v1.0.0.apk', 'browser_download_url': 'https://x/DR-Music-Free-v1.0.0.apk', 'size': 65000000},
      ],
    });
    expect(r.version, '1.0.0');
    expect(r.apkUrl, 'https://x/DR-Music-Free-v1.0.0.apk');
    expect(UpdateChecker.isNewer(r.version, '1.0.0'), isFalse);
  });

  test('versiones nuevas sí avisan', () {
    expect(UpdateChecker.isNewer('1.0.1', '1.0.0'), isTrue);
    expect(UpdateChecker.isNewer('1.1.0', '1.0.9'), isTrue);
    expect(UpdateChecker.isNewer('0.9.9', '1.0.0'), isFalse);
  });
}
