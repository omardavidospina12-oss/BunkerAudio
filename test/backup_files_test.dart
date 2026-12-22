import 'package:dr_music_free/data/backup/backup_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object?> row(String? uri, {Object? ms = 200000}) => {'id': 'abc12345678', 'file_uri': uri, 'duration_ms': ms};
  const uri = 'content://media/external_primary/audio/media/123';

  test('se acepta el archivo si existe en este celular y dura lo mismo', () {
    expect(BackupService.sameFileOnPhone(row(uri), {'123': const Duration(milliseconds: 201500)}), isTrue);
  });

  test('en otro celular el mismo número es otra canción: no se acepta', () {
    expect(BackupService.sameFileOnPhone(row(uri), {'123': const Duration(seconds: 260)}), isFalse);
    expect(BackupService.sameFileOnPhone(row(uri), {'999': const Duration(seconds: 200)}), isFalse);
    expect(BackupService.sameFileOnPhone(row(uri), const {}), isFalse);
  });

  test('sin archivo, sin duración o con una ruta file:// no se acepta', () {
    const here = {'123': Duration(seconds: 200)};
    expect(BackupService.sameFileOnPhone(row(null), here), isFalse);
    expect(BackupService.sameFileOnPhone(row(uri, ms: null), here), isFalse);
    expect(BackupService.sameFileOnPhone(row('file:///storage/emulated/0/Music/123'), here), isFalse);
  });
}
