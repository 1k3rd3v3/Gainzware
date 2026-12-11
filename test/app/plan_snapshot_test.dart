import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/services.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/plan_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/features/plan/plan_snapshot.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/library/split.dart';

/// "Qué toca hoy" y "qué sigue": la rotación avanza con tus sesiones reales.
void main() {
  late Directory tmp;
  late AppServices s;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('gainzware_snapshot');
    final key = generateDatabaseKey();
    final db = AppDatabase(NativeDatabase(File('${tmp.path}/a.db'),
        setup: (raw) => configureConnection(raw, key)));
    final library = ExerciseLibrary([
      for (final f in Directory('assets/exercises').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) ExerciseLibrary.parseYaml(f.readAsStringSync(), source: f.path),
    ]);
    final splits = SplitCatalog([
      for (final f in Directory('assets/splits').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) TrainingSplit.parseYaml(f.readAsStringSync(), source: f.path),
    ], library);
    s = AppServices(db: db, library: library, splits: splits);
    // Plan creado el miércoles 9 de diciembre de 2026 a las 10:00: L, X y V.
    await s.plans.save(PlanSettings(
      splitId: 'full_body_3',
      level: engine.TrainingLevel.novice,
      weekdays: {1, 3, 5},
      blockStart: DateTime(2026, 12, 9, 10),
    ));
  });

  tearDown(() async {
    await s.db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> train(DateTime at) async {
    final id = await s.training.startSession(at: at);
    await s.training.logSet(sessionId: id, exerciseId: 'db_flat_press', loadKg: 8, reps: 10, performedAt: at);
  }

  test('sin sesiones: hoy toca A y los días previos al plan no cuentan como faltas', () async {
    final p = (await loadPlanSnapshot(s, at: DateTime(2026, 12, 9, 18)))!;
    expect(p.todayRoutine.name, 'Cuerpo completo A');
    expect(p.nextRoutine.name, 'Cuerpo completo A');
    expect(p.week[0].status, DayStatus.rest); // lunes, antes del plan
    expect(p.week[2].status, DayStatus.today);
    expect(p.week[4].routine?.name, 'Cuerpo completo B'); // viernes
  });

  test('a mitad de la sesión de hoy, hoy sigue siendo A y lo siguiente es B', () async {
    final now = DateTime(2026, 12, 9, 18);
    await train(now.subtract(const Duration(minutes: 20)));
    final p = (await loadPlanSnapshot(s, at: now))!;
    expect(p.trainedToday, isTrue);
    expect(p.todayRoutine.name, 'Cuerpo completo A');
    expect(p.nextRoutine.name, 'Cuerpo completo B');
    expect(p.week[2].status, DayStatus.done);
    expect(p.week[4].routine?.name, 'Cuerpo completo B');
  });

  test('faltar el viernes no salta la rutina: el lunes toca B', () async {
    await train(DateTime(2026, 12, 9, 18)); // miércoles: A
    final monday = (await loadPlanSnapshot(s, at: DateTime(2026, 12, 14, 9)))!;
    expect(monday.todayRoutine.name, 'Cuerpo completo B');
  });

  test('un día de entrenamiento pasado sin sesión, después de crear el plan, es una falta', () async {
    final p = (await loadPlanSnapshot(s, at: DateTime(2026, 12, 12, 9)))!; // sábado
    expect(p.week[2].status, DayStatus.missed); // miércoles
    expect(p.week[4].status, DayStatus.missed); // viernes
  });
}
