import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/backup.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/profile_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;

/// Esquema 4: equipo del gimnasio y lugar actual (ADR 0008).
void main() {
  late Directory tmp;
  final key = generateDatabaseKey();

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() => tmp = Directory.systemTemp.createTempSync('gainzware_gym'));
  tearDown(() => tmp.deleteSync(recursive: true));

  AppDatabase open(String name) =>
      AppDatabase(NativeDatabase(File('${tmp.path}/$name.db'), setup: (raw) => configureConnection(raw, key)));

  final home = AthleteProfile(sex: engine.Sex.male, birthYear: 2007, heightCm: 175);

  test('el perfil guarda el gimnasio y el lugar, y el equipo activo cambia', () async {
    final db = open('a');
    final repo = ProfileRepository(db);
    await repo.save(home.copyWith(gymEquipment: AthleteProfile.typicalGymEquipment, location: TrainingLocation.gym));
    final p = (await repo.load())!;
    expect(p.atGym, isTrue);
    expect(p.activeEquipment, AthleteProfile.typicalGymEquipment);
    expect(p.equipment, AthleteProfile.homeEquipment);
    await repo.save(p.copyWith(location: TrainingLocation.home));
    expect((await repo.load())!.activeEquipment, AthleteProfile.homeEquipment);
    await db.close();
  });

  test('migración 3 → 4: el perfil existente queda en casa y sin gimnasio', () async {
    final old = open('old');
    await ProfileRepository(old).save(home);
    await old.customStatement('ALTER TABLE user_profile DROP COLUMN gym_equipment');
    await old.customStatement('ALTER TABLE user_profile DROP COLUMN location');
    await old.customStatement('DROP TABLE body_measurements');
    await old.customStatement('DROP TABLE progress_photos');
    await old.customStatement('DROP TABLE muscle_feedback_entries');
    for (final c in ['priorities', 'session_minutes', 'joints', 'favorites', 'banned', 'recovery_profile']) {
      await old.customStatement('ALTER TABLE training_plan DROP COLUMN $c');
    }
    await old.customStatement('PRAGMA user_version = 3');
    await old.close();

    final upgraded = open('old');
    final p = (await ProfileRepository(upgraded).load())!;
    expect(p.heightCm, 175);
    expect(p.location, TrainingLocation.home);
    expect(p.gymEquipment, isEmpty);
    await upgraded.close();
  });

  test('un perfil exportado antes del esquema 4 se lee en casa y sin gimnasio', () async {
    final db = open('a');
    await ProfileRepository(db).save(home);
    final json = profileRowToJson((await db.select(db.userProfile).getSingle()))
      ..remove('gymEquipment')
      ..remove('location');
    final row = profileRowFromJson(json);
    final p = ProfileRepository.fromRow(row);
    expect(p.location, TrainingLocation.home);
    expect(p.gymEquipment, isEmpty);
    expect(p.heightCm, 175);
    await db.close();
  });

  test('pesos del gimnasio: mancuernas de 2 en 2 y barra de 2,5 en 2,5', () {
    final dumbbells = engine.LoadLadder.range(
        minKg: engine.gymDumbbellMinKg, maxKg: engine.gymDumbbellMaxKg, stepKg: engine.gymDumbbellStepKg);
    expect(dumbbells.loadsKg.first, 2);
    expect(dumbbells.loadsKg.last, 50);
    final bar = engine.LoadLadder.range(
        minKg: engine.gymBarbellMinKg, maxKg: engine.gymBarbellMaxKg, stepKg: engine.gymBarbellStepKg);
    expect(bar.loadsKg.take(3), [20, 22.5, 25]);
  });
}
