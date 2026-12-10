// Corre DENTRO de Android (emulador o teléfono), con el Keystore y el motor
// cifrado reales: `flutter test integration_test -d <dispositivo>`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('la base cifrada abre, guarda y sobrevive a un cierre', (_) async {
    final db = await openAppDatabase();
    final repo = TrainingRepository(db);
    final session = await repo.startSession();
    await repo.logSet(
      sessionId: session,
      exerciseId: 'device_check',
      loadKg: 8,
      reps: 12,
      rir: 2,
    );
    await db.close();

    final file =
        File('${(await getApplicationSupportDirectory()).path}/$databaseFileName');
    final header = String.fromCharCodes(file.readAsBytesSync().take(15));
    expect(header, isNot('SQLite format 3'));

    final reopened = await openAppDatabase();
    final sets =
        await TrainingRepository(reopened).activeSets(exerciseId: 'device_check');
    expect(sets, isNotEmpty);

    // Exportación cifrada con el código guardado en el Keystore real.
    final recovery = await obtainRecoveryCode(const SecureStorageSecretStore());
    final service = BackupService(reopened);
    final exported = await service.export(recovery.code);
    expect(String.fromCharCodes(exported.take(4)), 'GZWB');
    final report = await service.restore(exported, recovery.code);
    expect(report.inserted, 0); // todo ya estaba: fusionar no duplica
    await reopened.close();
  });
}
