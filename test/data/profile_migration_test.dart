import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/profile_repository.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/library/exercise.dart' show Equipment;

void main() {
  late Directory tmp;
  final key = generateDatabaseKey();
  final code = encodeRecoveryCode(List.filled(15, 3));

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => tmp = Directory.systemTemp.createTempSync('gainzware_profile'));
  tearDown(() => tmp.deleteSync(recursive: true));

  AppDatabase open(String name) => AppDatabase(NativeDatabase(
        File('${tmp.path}/$name.db'),
        setup: (raw) => configureConnection(raw, key),
      ));

  final profile = AthleteProfile(
    sex: engine.Sex.male,
    birthYear: 2007,
    heightCm: 178,
    equipment: {Equipment.dumbbells, Equipment.flatBench},
    plates: {2.0: 4, 1.0: 8, 0.5: 4},
  );

  test('el perfil se guarda y se lee igual', () async {
    final db = open('a');
    final repo = ProfileRepository(db);
    expect(await repo.load(), isNull);
    await repo.save(profile);
    final loaded = (await repo.load())!;
    expect(loaded.sex, engine.Sex.male);
    expect(loaded.heightCm, 178);
    expect(loaded.equipment, {Equipment.dumbbells, Equipment.flatBench});
    expect(loaded.plates, {2.0: 4, 1.0: 8, 0.5: 4});
    expect(loaded.ageOn(DateTime(2026, 12, 10)), 19);
    await db.close();
  });

  test('migración 1 → 2: una base vieja con datos gana la tabla de perfil sin perder nada',
      () async {
    // Crear una base con datos y regresarla al esquema 1, como estaría en
    // un teléfono que tenía la versión anterior de la app.
    final old = open('old');
    final training = TrainingRepository(old);
    final session = await training.startSession();
    await training.logSet(sessionId: session, exerciseId: 'db_curl', loadKg: 8, reps: 10);
    // El esquema 1 no tenía ninguna de las tablas que llegaron después.
    for (final table in ['user_profile', 'training_plan', 'checkins', 'body_measurements', 'progress_photos', 'muscle_feedback_entries']) {
      await old.customStatement('DROP TABLE $table');
    }
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final upgraded = open('old');
    expect((await TrainingRepository(upgraded).activeSets()).single.reps, 10);
    await ProfileRepository(upgraded).save(profile); // la tabla existe otra vez
    expect(await ProfileRepository(upgraded).load(), isNotNull);
    await upgraded.close();
  });

  test('la exportación lleva el perfil; restaurar no pisa un perfil local', () async {
    final a = open('a');
    await ProfileRepository(a).save(profile);
    final file = await BackupService(a).export(code);

    final fresh = open('fresh');
    await BackupService(fresh).restore(file, code);
    expect((await ProfileRepository(fresh).load())!.birthYear, 2007);

    final other = open('other');
    final local = AthleteProfile(sex: engine.Sex.male, birthYear: 2000, heightCm: 170);
    await ProfileRepository(other).save(local);
    await BackupService(other).restore(file, code);
    expect((await ProfileRepository(other).load())!.birthYear, 2000);

    for (final db in [a, fresh, other]) {
      await db.close();
    }
  });
}
