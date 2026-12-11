import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup_reminder.dart';
import 'package:gainzware/data/connection.dart';

void main() {
  final now = DateTime(2026, 12, 11, 9);

  test('sin datos no hay nada que respaldar', () {
    expect(BackupReminder.isDue(last: null, now: now, hasData: false), isFalse);
  });

  test('con datos y sin exportación previa, avisa', () {
    expect(BackupReminder.isDue(last: null, now: now, hasData: true), isTrue);
  });

  test('avisa a partir de 7 días, no antes', () {
    final sixDays = now.subtract(const Duration(days: 6));
    final sevenDays = now.subtract(const Duration(days: 7));
    expect(BackupReminder.isDue(last: sixDays, now: now, hasData: true), isFalse);
    expect(BackupReminder.isDue(last: sevenDays, now: now, hasData: true), isTrue);
  });

  test('guarda y lee la fecha de la última exportación', () async {
    final r = BackupReminder(MemorySecretStore());
    expect(await r.lastExport(), isNull);
    await r.markExported(now);
    expect(await r.lastExport(), now);
  });

  test('si el almacén falla, no rompe la pantalla', () async {
    expect(await BackupReminder(_Broken()).lastExport(), isNull);
  });
}

class _Broken implements SecretStore {
  @override
  Future<String?> read(String name) => Future.error(StateError('sin Keystore'));

  @override
  Future<void> write(String name, String value) => Future.error(StateError('sin Keystore'));
}
