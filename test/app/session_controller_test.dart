import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/format.dart';
import 'package:gainzware/app/services.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/plan_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/features/progress/body_log.dart';
import 'package:gainzware/features/session/session_controller.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/library/split.dart';
import 'package:gainzware/vision/vision.dart';

/// La lógica de la sesión y del registro rápido, sin pantalla (ADR 0007).
void main() {
  late Directory dir;
  late AppServices s;
  final now = DateTime(2026, 12, 9, 18); // miércoles

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('gainzware_session');
    final key = generateDatabaseKey();
    final db = AppDatabase(NativeDatabase(File('${dir.path}/a.db'), setup: (raw) => configureConnection(raw, key)));
    final library = ExerciseLibrary([
      for (final f in Directory('assets/exercises').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) ExerciseLibrary.parseYaml(f.readAsStringSync(), source: f.path),
    ]);
    final splits = SplitCatalog([
      for (final f in Directory('assets/splits').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) TrainingSplit.parseYaml(f.readAsStringSync(), source: f.path),
    ], library);
    s = AppServices(db: db, library: library, splits: splits);
  });

  tearDown(() => s.db.close());

  Future<void> createPlan() => s.plans.save(PlanSettings(
        splitId: 'full_body_3',
        level: engine.TrainingLevel.novice,
        weekdays: {1, 3, 5},
        blockStart: DateTime(2026, 12, 7),
      ));

  group('SessionController', () {
    test('con plan, la sesión trae la rutina de hoy en su orden', () async {
      await createPlan();
      final c = SessionController(s, clock: () => now);
      await c.load();
      final plan = c.plan!;
      expect(c.routine!.name, 'Cuerpo completo A');
      expect(c.exerciseIds, [for (final slot in plan.sessionRoutine.slots) slot.exercise.id]);
      expect(c.index, 0);
      expect(c.isPlanned(c.exercise.id), isTrue);
    });

    test('el borrador sale del motor y los pesos solo son los que tienes', () async {
      await createPlan();
      final c = SessionController(s, clock: () => now);
      await c.load();
      final ladder = c.ladderFor(c.exercise).loadsKg;
      expect(ladder, contains(c.draftLoad));
      expect(c.draftRir, c.prescriptionFor(c.exercise.id).targetRir);
      c.draftLoad = ladder.first;
      c.stepLoad(-1); // no baja de lo mínimo
      expect(c.draftLoad, ladder.first);
      c.stepLoad(1);
      expect(c.draftLoad, ladder[1]);
    });

    test('guardar una serie la escribe en la base y cuenta para hoy', () async {
      await createPlan();
      final c = SessionController(s, clock: () => now);
      await c.load();
      final id = c.exercise.id;
      c.setReps(10);
      expect(await c.logSet(), isNull);
      final saved = await s.training.activeSets();
      expect(saved.single.exerciseId, id);
      expect(saved.single.reps, 10);
      expect(c.setsToday(id), hasLength(1));
      expect(c.lastSetAt, now);
    });

    test('el ejercicio se completa con las series del plan', () async {
      await createPlan();
      // Hora real: retomar la sesión usa "la última de las últimas 4 horas".
      final now = DateTime.now();
      final c = SessionController(s, clock: () => now);
      await c.load();
      final id = c.exercise.id;
      final sets = c.prescriptionFor(id).sets;
      for (var i = 0; i < sets; i++) {
        expect(c.isComplete(id), isFalse);
        await c.logSet();
      }
      expect(c.isComplete(id), isTrue);

      // Al volver a abrir la sesión, empieza por el primero sin terminar.
      final again = SessionController(s, clock: () => now.add(const Duration(minutes: 5)));
      await again.load();
      expect(again.index, 1);
    });

    test('corregir, borrar y deshacer series sin perder el historial', () async {
      await createPlan();
      var t = now;
      final c = SessionController(s, clock: () => t);
      await c.load();
      final id = c.exercise.id;
      c.setReps(8);
      await c.logSet();
      t = t.add(const Duration(minutes: 2));
      c.setReps(9);
      await c.logSet();
      expect(c.setsToday(id).map((w) => w.reps), [8, 9]);

      // Corregir la primera: 8 → 10 reps, en su mismo lugar.
      expect(await c.correctSet(c.setsToday(id).first, loadKg: 6, reps: 10, rir: 1), isNull);
      expect(c.setsToday(id).map((w) => w.reps), [10, 9]);

      // Deshacer borra la última guardada (la de 9).
      expect(await c.undoLast(), isNull);
      expect(c.setsToday(id).map((w) => w.reps), [10]);
      expect(c.lastSavedId, isNull);

      // Borrar la que queda.
      expect(await c.deleteSet(c.setsToday(id).single), isNull);
      expect(c.setsToday(id), isEmpty);
      expect(await s.training.activeSets(), isEmpty);
      // Append-only: las 4 versiones siguen en la base.
      expect(await s.db.select(s.db.setEvents).get(), hasLength(5));
    });

    test('avisa de un récord, pero no en la primera serie de un ejercicio', () async {
      await createPlan();
      var t = now;
      final c = SessionController(s, clock: () => t);
      await c.load();
      c.setReps(8);
      await c.logSet();
      expect(c.lastRecord, isNull); // marca de partida, no récord
      t = t.add(const Duration(minutes: 3));
      c.setReps(9);
      await c.logSet();
      expect(c.lastRecord?.value, isTrue);
      t = t.add(const Duration(minutes: 3));
      c.setReps(7);
      await c.logSet();
      expect(c.lastRecord, isNull);
    });

    test('el análisis de la cámara se guarda con su serie y pasa a la siguiente', () async {
      final c = SessionController(s, clock: () => now);
      await c.load();
      final curl = s.library.byId['db_curl']!;
      c.addExercise(curl);
      expect(c.coachContext().setNumber, 1);
      expect(c.coachContext().previous, isNull);

      final coach = SetCoach(curl, c.coachContext());
      final reps = [
        for (var i = 1; i <= 6; i++)
          RepMetrics(
            index: i,
            restDeg: 160,
            extremeDeg: 55,
            toTurn: const Duration(seconds: 1),
            toRest: const Duration(milliseconds: 400),
            concentric: const Duration(seconds: 1),
            concentricDegPerSec: 100,
            faults: const [],
            lowConfidence: false,
          ),
      ];
      c.pendingReport = coach.report(reps);
      c.setReps(6);
      expect(await c.logSet(), isNull);
      expect(c.lastReport, isNotNull);
      expect(c.pendingReport, isNull);
      expect(c.lastReportFor(curl.id)!.focus.say, 'Baja en unos 2 segundos.');
      final next = c.coachContext();
      expect(next.setNumber, 2);
      expect(next.previous, same(c.lastReport));

      // Una serie sin cámara no arrastra el análisis anterior como suyo.
      expect(await c.logSet(), isNull);
      expect(c.lastReport, isNull);
      expect(c.reportFor(c.setsToday(curl.id).last), isNull);
      expect(c.lastReportFor(curl.id), isNotNull);

      // Deshacer la primera no aplica; deshacer la última sí borra su análisis.
      await c.undoLast();
      expect(c.lastReportFor(curl.id), isNotNull);
    });

    test('cambiar un ejercicio hoy conserva la prescripción del plan', () async {
      await createPlan();
      final c = SessionController(s, clock: () => now);
      await c.load();
      final original = c.exercise;
      final rx = c.prescriptionFor(original.id);
      final options = c.substitutesForCurrent();
      expect(options, isNotEmpty);
      expect(options.first.primary.intersection(original.primary), isNotEmpty);
      c.swapCurrent(options.first);
      expect(c.exercise.id, options.first.id);
      expect(c.replacedBy(c.exercise.id)!.id, original.id);
      expect(c.prescriptionFor(c.exercise.id).sets, rx.sets);
      expect(c.isPlanned(c.exercise.id), isTrue);
    });

    test('sesión libre: empieza vacía y se agregan ejercicios', () async {
      final c = SessionController(s, followPlan: false, clock: () => now);
      await c.load();
      expect(c.isEmpty, isTrue);
      c.addExercise(s.library.byId['db_curl']!);
      expect(c.exercise.id, 'db_curl');
      expect(c.isPlanned('db_curl'), isFalse);
      expect(c.prescriptionFor('db_curl').repMin, s.library.byId['db_curl']!.repMin);
    });
  });

  group('BodyLog', () {
    test('valida el peso antes de guardarlo y acepta coma decimal', () async {
      final log = BodyLog(s);
      expect(await log.addWeight('abc'), isNotNull);
      expect(await log.addWeight('5'), isNotNull); // fuera de rango
      expect(await s.body.weights(), isEmpty);
      expect(await log.addWeight('60,4'), isNull);
      expect((await s.body.weights()).single.kg, 60.4);
    });

    test('la comida necesita nombre y calorías; la proteína es opcional', () async {
      final log = BodyLog(s);
      expect(await log.addFood(label: '', kcal: '500'), isNotNull);
      expect(await log.addFood(label: 'Arroz', kcal: ''), isNotNull);
      expect(await log.addFood(label: 'Arroz', kcal: '500', protein: 'x'), isNotNull);
      expect(await log.addFood(label: 'Arroz', kcal: '500'), isNull);
      expect((await s.body.intake()).single.kcal, 500);
    });
  });

  group('formatos', () {
    test('números y fechas en español', () {
      expect(decimal(61.25, digits: 1), '61,3');
      expect(decimal(61.0), '61');
      expect(kg(7.5), '7,5 kg');
      expect(thousands(2140), '2.140');
      expect(thousands(999), '999');
      expect(clock(const Duration(minutes: 1, seconds: 5)), '1:05');
      expect(clock(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
      expect(longDate(DateTime(2026, 12, 10)), 'Jueves 10 de diciembre');
    });
  });
}
