import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/training_repository.dart';

class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}

void main() {
  late Directory tmp;
  final opened = <AppDatabase>[];
  final t0 = DateTime(2026, 12, 10, 18);
  final code = encodeRecoveryCode(List.generate(15, (i) => i * 17 % 256));

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => tmp = Directory.systemTemp.createTempSync('gainzware_backup'));
  tearDown(() async {
    for (final db in opened) {
      await db.close();
    }
    opened.clear();
    tmp.deleteSync(recursive: true);
  });

  /// Una base cifrada nueva: como un teléfono distinto (o uno reinstalado).
  AppDatabase newPhone(String name) {
    final key = generateDatabaseKey();
    final db = AppDatabase(NativeDatabase(
      File('${tmp.path}/$name.db'),
      setup: (raw) => configureConnection(raw, key),
    ));
    opened.add(db);
    return db;
  }

  Future<String> seed(AppDatabase db) async {
    final training = TrainingRepository(db);
    final session = await training.startSession(at: t0);
    final setId = await training.logSet(
      sessionId: session,
      exerciseId: 'db_bench',
      loadKg: 8,
      reps: 12,
      rir: 2,
      performedAt: t0,
    );
    final body = BodyRepository(db);
    await body.addWeight(
        kg: 60.4, measuredAt: t0, source: WeightSource.healthConnect, externalId: 'hc-1');
    await body.addIntake(label: 'Avena', kcal: 380, proteinG: 13, eatenAt: t0);
    return setId;
  }

  group('código de recuperación', () {
    test('formato legible: 6 grupos de 4', () {
      expect(code, matches(RegExp(r'^([0-9A-Z]{4}-){5}[0-9A-Z]{4}$')));
    });

    test('ida y vuelta, tolerando errores típicos al copiarlo', () {
      final bytes = List.generate(15, (i) => (i * 37 + 11) % 256);
      final encoded = encodeRecoveryCode(bytes);
      expect(parseRecoveryCode(encoded), bytes);
      final sloppy = encoded.toLowerCase().replaceAll('-', ' ').replaceAll('0', 'o');
      expect(parseRecoveryCode(sloppy), bytes);
    });

    test('caracteres o longitud inválidos se rechazan', () {
      expect(() => parseRecoveryCode('ABCD-EFGH'), throwsFormatException);
      expect(() => parseRecoveryCode('UUUU-UUUU-UUUU-UUUU-UUUU-UUUU'),
          throwsFormatException);
    });

    test('se crea una vez y luego se reutiliza', () async {
      final store = MemorySecretStore();
      final first = await obtainRecoveryCode(store, Random(1));
      final second = await obtainRecoveryCode(store);
      expect(first.created, isTrue);
      expect(second.created, isFalse);
      expect(second.code, first.code);
    });
  });

  group('exportar y restaurar', () {
    test('un teléfono nuevo recupera todo', () async {
      final oldPhone = newPhone('old');
      await seed(oldPhone);
      final file = await BackupService(oldPhone).export(code);

      final phone = newPhone('new');
      final report = await BackupService(phone).restore(file, code);
      expect(report.inserted, 4); // sesión, serie, pesaje, comida
      expect(report.conflictingSetEvents, isEmpty);

      final sets = await TrainingRepository(phone).activeSets(since: t0);
      expect(sets.single.reps, 12);
      expect(sets.single.performedAt, t0);
      expect((await BodyRepository(phone).weights()).single.kg, 60.4);
      expect((await BodyRepository(phone).intake()).single.kcal, 380);
    });

    test('el archivo no revela nada y cada exportación es distinta', () async {
      final db = newPhone('a');
      await seed(db);
      final a = await BackupService(db).export(code);
      final b = await BackupService(db).export(code);
      expect(String.fromCharCodes(a.take(4)), 'GZWB');
      expect(String.fromCharCodes(a).contains('db_bench'), isFalse);
      expect(String.fromCharCodes(a).contains('Avena'), isFalse);
      // Sal y nonce aleatorios: mismos datos, bytes diferentes.
      expect(a, isNot(equals(b)));
    });

    test('restaurar dos veces no duplica nada', () async {
      final source = newPhone('src');
      await seed(source);
      final file = await BackupService(source).export(code);
      final phone = newPhone('dst');
      await BackupService(phone).restore(file, code);
      final again = await BackupService(phone).restore(file, code);
      expect(again.inserted, 0);
      expect(again.alreadyPresent, 4);
      expect((await TrainingRepository(phone).activeSets()).length, 1);
    });

    test('código incorrecto → error de autenticación, sin tocar la base', () async {
      final db = newPhone('a');
      await seed(db);
      final file = await BackupService(db).export(code);
      final other = encodeRecoveryCode(List.filled(15, 7));
      final phone = newPhone('b');
      await expectLater(
        BackupService(phone).restore(file, other),
        throwsA(isA<BackupAuthenticationException>()),
      );
      expect(await TrainingRepository(phone).activeSets(), isEmpty);
    });

    test('alterar un solo byte (datos o cabecera) se detecta', () async {
      final db = newPhone('a');
      await seed(db);
      final file = await BackupService(db).export(code);
      for (final position in [10, file.length ~/ 2, file.length - 1]) {
        final tampered = Uint8List.fromList(file)..[position] ^= 0x01;
        await expectLater(
          BackupService(db).restore(tampered, code),
          throwsA(isA<BackupAuthenticationException>()),
          reason: 'byte $position',
        );
      }
    });

    test('un archivo que no es de Gainzware se rechaza', () async {
      final db = newPhone('a');
      await expectLater(
        BackupService(db).restore(Uint8List.fromList(List.filled(100, 1)), code),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('dos teléfonos corrigen la misma serie: gana la local y se reporta', () async {
      // Ambos teléfonos parten de la misma copia.
      final phoneA = newPhone('a');
      final original = await seed(phoneA);
      final base = await BackupService(phoneA).export(code);
      final phoneB = newPhone('b');
      await BackupService(phoneB).restore(base, code);

      // Cada uno corrige la misma serie de forma distinta.
      await TrainingRepository(phoneA).correctSet(original, loadKg: 8, reps: 11, rir: 2);
      final inB = await TrainingRepository(phoneB)
          .correctSet(original, loadKg: 8, reps: 10, rir: 2);
      // Y B corrige su propia corrección: depende de la versión en conflicto.
      await TrainingRepository(phoneB).correctSet(inB, loadKg: 8, reps: 9, rir: 2);

      final fromB = await BackupService(phoneB).export(code);
      final report = await BackupService(phoneA).restore(fromB, code);
      expect(report.conflictingSetEvents.length, 2);
      expect((await TrainingRepository(phoneA).activeSets()).single.reps, 11);
    });
  });
}
