import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/plan_repository.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;

void main() {
  late Directory tmp;
  final key = generateDatabaseKey();
  final code = encodeRecoveryCode(List.filled(15, 7));

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => tmp = Directory.systemTemp.createTempSync('gainzware_plan'));
  tearDown(() => tmp.deleteSync(recursive: true));

  AppDatabase open(String name) => AppDatabase(NativeDatabase(
        File('${tmp.path}/$name.db'),
        setup: (raw) => configureConnection(raw, key),
      ));

  final plan = PlanSettings(
    splitId: 'full_body_3',
    level: engine.TrainingLevel.novice,
    weekdays: {1, 3, 5},
    blockStart: DateTime(2026, 12, 7),
  );

  test('el plan se guarda y se lee igual', () async {
    final db = open('a');
    final repo = PlanRepository(db);
    expect(await repo.load(), isNull);
    await repo.save(plan);
    final loaded = (await repo.load())!;
    expect(loaded.splitId, 'full_body_3');
    expect(loaded.level, engine.TrainingLevel.novice);
    expect(loaded.weekdays, {1, 3, 5});
    expect(loaded.blockStart, DateTime(2026, 12, 7));
    await repo.save(loaded.copyWith(weekdays: {2, 4}));
    expect((await repo.load())!.weekdays, {2, 4});
    await db.close();
  });

  test('días fuera de 1–7 se rechazan antes de escribir', () {
    expect(() => plan.copyWith(weekdays: {0, 8}), throwsArgumentError);
    expect(() => plan.copyWith(weekdays: {}), throwsArgumentError);
  });

  test('disposición diaria: una por día, se puede corregir', () async {
    final db = open('b');
    final repo = PlanRepository(db);
    final today = DateTime(2026, 12, 10, 8);
    expect(await repo.checkinFor(today), isNull);
    await repo.saveCheckin(today, engine.Checkin(sleep: 2, energy: 3, soreness: 3, joints: 4));
    await repo.saveCheckin(today, engine.Checkin(sleep: 4, energy: 3, soreness: 3, joints: 4));
    expect((await repo.checkinFor(DateTime(2026, 12, 10, 21)))!.sleep, 4);
    expect(await repo.checkinFor(DateTime(2026, 12, 11)), isNull);
    await db.close();
  });

  test('la base rechaza valores fuera de 1–5 aunque se salte el motor', () async {
    final db = open('c');
    await expectLater(
      db.customStatement(
        "INSERT INTO checkins (day, sleep, energy, soreness, joints, recorded_at) "
        "VALUES ('2026-12-10', 9, 3, 3, 3, '2026-12-10T08:00:00.000Z')",
      ),
      throwsA(anything),
    );
    await db.close();
  });

  test('migración 2 → 3: una base con perfil y series gana el plan sin perder nada', () async {
    final old = open('old');
    final training = TrainingRepository(old);
    final session = await training.startSession();
    await training.logSet(sessionId: session, exerciseId: 'db_curl', loadKg: 8, reps: 10);
    await old.customStatement('DROP TABLE training_plan');
    await old.customStatement('DROP TABLE checkins');
    // Columnas del esquema 4, que una base de esquema 2 no tenía.
    await old.customStatement('ALTER TABLE user_profile DROP COLUMN gym_equipment');
    await old.customStatement('ALTER TABLE user_profile DROP COLUMN location');
    await old.customStatement('DROP TABLE body_measurements');
    await old.customStatement('DROP TABLE progress_photos');
    await old.customStatement('PRAGMA user_version = 2');
    await old.close();

    final upgraded = open('old');
    expect((await TrainingRepository(upgraded).activeSets()).single.reps, 10);
    await PlanRepository(upgraded).save(plan);
    expect(await PlanRepository(upgraded).load(), isNotNull);
    await upgraded.close();
  });

  test('la exportación lleva plan y disposición; restaurar no pisa lo local', () async {
    final a = open('a');
    await PlanRepository(a).save(plan);
    await PlanRepository(a).saveCheckin(DateTime(2026, 12, 10), engine.Checkin(sleep: 5, energy: 5, soreness: 5, joints: 5));
    final file = await BackupService(a).export(code);

    final fresh = open('fresh');
    await BackupService(fresh).restore(file, code);
    expect((await PlanRepository(fresh).load())!.splitId, 'full_body_3');
    expect((await PlanRepository(fresh).checkinFor(DateTime(2026, 12, 10)))!.sleep, 5);

    final other = open('other');
    await PlanRepository(other).save(plan.copyWith(splitId: 'upper_lower_4'));
    await BackupService(other).restore(file, code);
    expect((await PlanRepository(other).load())!.splitId, 'upper_lower_4');

    for (final db in [a, fresh, other]) {
      await db.close();
    }
  });
}
