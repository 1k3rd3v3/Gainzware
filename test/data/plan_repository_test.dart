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
import 'package:gainzware/library/plan_preferences.dart';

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
    await old.customStatement('DROP TABLE muscle_feedback_entries');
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

  test('personalización: prioridades, minutos, molestias, favoritos y vetados se guardan igual', () async {
    final db = open('prefs');
    final repo = PlanRepository(db);
    final prefs = PlanPreferences(
      priorities: {...engine.defaultPriorities, engine.Muscle.biceps: engine.MusclePriority.maintain},
      sessionMinutes: 50,
      joints: {JointArea.shoulder, JointArea.knee},
      favorites: {'db_curl'},
      banned: {'db_skull_crusher'},
      recovery: const engine.RecoveryProfile(sleepHours: 6.5, stress: 4, recovery: 2),
    );
    await repo.save(plan.copyWith(preferences: prefs));
    final p = (await repo.load())!.preferences;
    expect(p.priorityOf(engine.Muscle.biceps), engine.MusclePriority.maintain);
    expect(p.priorityOf(engine.Muscle.chest), engine.MusclePriority.grow);
    expect(p.sessionMinutes, 50);
    expect(p.joints, {JointArea.shoulder, JointArea.knee});
    expect(p.favorites, {'db_curl'});
    expect(p.banned, {'db_skull_crusher'});
    expect(p.recovery!.sleepHours, 6.5);
    expect(p.recovery!.stress, 4);
    expect(p.recovery!.recovery, 2);
    await repo.save(plan.copyWith(preferences: p.copyWith(sessionMinutes: () => null)));
    expect((await repo.load())!.preferences.sessionMinutes, isNull);
    await db.close();
  });

  test('la base rechaza minutos fuera de 20–180', () async {
    final db = open('mins');
    await expectLater(
      PlanRepository(db).save(plan.copyWith(preferences: const PlanPreferences(sessionMinutes: 5))),
      throwsA(anything),
    );
    await db.close();
  });

  test('feedback por músculo: se guarda, se corrige y viaja en la exportación', () async {
    final a = open('fb');
    final training = TrainingRepository(a);
    final session = await training.startSession();
    final repo = PlanRepository(a);
    engine.MuscleFeedback f(engine.Pump pump) => engine.MuscleFeedback(
          sessionId: session,
          muscle: engine.Muscle.chest,
          pump: pump,
          recovery: engine.Recovery.early,
          performance: engine.Performance.better,
          recordedAt: DateTime(2026, 12, 10, 19),
        );
    await repo.saveFeedback([f(engine.Pump.low)]);
    await repo.saveFeedback([f(engine.Pump.high)]); // corrección
    final saved = await repo.feedback(sessionId: session);
    expect(saved.single.pump, engine.Pump.high);
    expect(saved.single.recordedAt, DateTime(2026, 12, 10, 19));

    final file = await BackupService(a).export(code);
    final fresh = open('fb_fresh');
    await BackupService(fresh).restore(file, code);
    expect((await PlanRepository(fresh).feedback()).single.performance, engine.Performance.better);
    await a.close();
    await fresh.close();
  });

  test('migración 5 → 6: el plan existente conserva todo y gana valores por defecto', () async {
    final old = open('v5');
    await PlanRepository(old).save(plan);
    for (final c in ['priorities', 'session_minutes', 'joints', 'favorites', 'banned', 'recovery_profile']) {
      await old.customStatement('ALTER TABLE training_plan DROP COLUMN $c');
    }
    await old.customStatement('DROP TABLE muscle_feedback_entries');
    await old.customStatement('PRAGMA user_version = 5');
    await old.close();

    final upgraded = open('v5');
    final p = (await PlanRepository(upgraded).load())!;
    expect(p.splitId, 'full_body_3');
    expect(p.preferences.priorities, engine.defaultPriorities);
    expect(p.preferences.sessionMinutes, defaultSessionMinutes); // límite por defecto al migrar
    expect(await PlanRepository(upgraded).feedback(), isEmpty);
    await upgraded.close();
  });

  test('migración 6 → 7: el plan gana el perfil de recuperación vacío', () async {
    final old = open('v6');
    await PlanRepository(old).save(plan);
    await old.customStatement('ALTER TABLE training_plan DROP COLUMN recovery_profile');
    await old.customStatement('PRAGMA user_version = 6');
    await old.close();

    final upgraded = open('v6');
    final p = (await PlanRepository(upgraded).load())!;
    expect(p.splitId, 'full_body_3');
    expect(p.preferences.recovery, isNull);
    await upgraded.close();
  });
}
