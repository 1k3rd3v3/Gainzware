import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;

class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}

void main() {
  final key = generateDatabaseKey();
  late Directory tmp;
  late AppDatabase db;
  late TrainingRepository training;
  late BodyRepository body;
  final t0 = DateTime(2026, 12, 10, 18);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  // Archivo temporal real (no en memoria): las bases en memoria no se pueden
  // cifrar, y así los tests usan el mismo motor que el teléfono.
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('gainzware_test');
    db = AppDatabase(
      NativeDatabase(
        File('${tmp.path}/test.db'),
        setup: (raw) => configureConnection(raw, key),
      ),
    );
    training = TrainingRepository(db, clock: () => t0);
    body = BodyRepository(db);
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  group('series', () {
    test('se guardan y vuelven como modelos del motor', () async {
      final session = await training.startSession();
      await training.logSet(
        sessionId: session,
        exerciseId: 'db_bench',
        loadKg: 8,
        reps: 12,
        rir: 2,
        performedAt: t0,
      );
      final sets = await training.activeSets();
      expect(sets.single.loadKg, 8);
      expect(sets.single.rir, 2);
      expect(sets.single.performedAt, t0);
    });

    test('una corrección reemplaza la serie pero conserva el historial', () async {
      final session = await training.startSession();
      final original = await training.logSet(
        sessionId: session, exerciseId: 'db_bench', loadKg: 8, reps: 12, rir: 2);
      final fixed = await training.correctSet(original, loadKg: 8, reps: 11, rir: 2);

      final sets = await training.activeSets();
      expect(sets.single.reps, 11);
      expect(await training.setEventCount(), 2);

      // La versión vieja ya no se puede corregir: hay que usar la nueva.
      expect(
        () => training.correctSet(original, loadKg: 8, reps: 10),
        throwsStateError,
      );
      await training.correctSet(fixed, loadKg: 8, reps: 10, rir: 1);
      expect((await training.activeSets()).single.reps, 10);
    });

    test('borrar deja de mostrarla, pero el evento original sigue', () async {
      final session = await training.startSession();
      final id = await training.logSet(
        sessionId: session, exerciseId: 'db_bench', loadKg: 8, reps: 12);
      await training.deleteSet(id);
      expect(await training.activeSets(), isEmpty);
      expect(await training.setEventCount(), 2);
      expect(() => training.deleteSet(id), throwsStateError);
    });

    test('dos correcciones de la misma versión: la segunda es un conflicto', () async {
      final session = await training.startSession();
      final id = await training.logSet(
        sessionId: session, exerciseId: 'db_bench', loadKg: 8, reps: 12);
      // Saltamos el repositorio para simular dos dispositivos escribiendo a la vez.
      SetEventsCompanion correction(String newId) => SetEventsCompanion.insert(
            id: newId,
            sessionId: session,
            exerciseId: 'db_bench',
            loadKg: 8,
            reps: 11,
            performedAt: t0.toUtc(),
            recordedAt: t0.toUtc(),
            supersedes: Value(id),
          );
      await db.into(db.setEvents).insert(correction('a'));
      expect(
        () => db.into(db.setEvents).insert(correction('b')),
        throwsA(isA<SqliteException>()),
      );
    });

    test('datos inválidos se rechazan antes de llegar al disco', () async {
      final session = await training.startSession();
      expect(
        () => training.logSet(
            sessionId: session, exerciseId: 'db_bench', loadKg: 8, reps: -1),
        throwsArgumentError,
      );
      expect(await training.setEventCount(), 0);
    });

    test('la base también se defiende sola (CHECK y llaves foráneas)', () async {
      SetEventsCompanion bad({String session = 's', int reps = 5}) =>
          SetEventsCompanion.insert(
            id: 'x$reps$session',
            sessionId: session,
            exerciseId: 'db_bench',
            loadKg: 8,
            reps: reps,
            performedAt: t0,
            recordedAt: t0,
          );
      final session = await training.startSession();
      expect(
        () => db.into(db.setEvents).insert(bad(session: session, reps: -1)),
        throwsA(isA<SqliteException>()),
      );
      expect(
        () => db.into(db.setEvents).insert(bad(session: 'no-existe')),
        throwsA(isA<SqliteException>()),
      );
    });

    test('de la base al motor: el historial guardado decide la progresión', () async {
      final session = await training.startSession();
      for (var i = 0; i < 3; i++) {
        await training.logSet(
          sessionId: session,
          exerciseId: 'db_bench',
          loadKg: 8,
          reps: 13,
          rir: 2,
          performedAt: t0.add(Duration(minutes: i * 3)),
        );
      }
      final r = engine.nextTarget(
        prescription: engine.Prescription(
            exerciseId: 'db_bench', repMin: 8, repMax: 12, targetRir: 2, sets: 3),
        history: await training.activeSets(exerciseId: 'db_bench'),
        ladder: engine.LoadLadder.fromAdjustableDumbbells(
            handleKg: 2, plates: {2.0: 4, 1.0: 8, 0.5: 4}),
      );
      expect(r.value.action, engine.ProgressionAction.increaseLoad);
      expect(r.value.loadKg, 9);
    });
  });

  group('peso y comida', () {
    test('sincronizar dos veces el mismo pesaje no lo duplica', () async {
      for (var i = 0; i < 2; i++) {
        await body.addWeight(
          kg: 60.4,
          measuredAt: t0,
          source: WeightSource.healthConnect,
          externalId: 'hc-123',
        );
      }
      expect((await body.weights()).length, 1);
    });

    test('la comida vuelve como entradas para el motor', () async {
      await body.addIntake(label: 'Avena', kcal: 380, proteinG: 13, eatenAt: t0);
      final intake = await body.intake();
      expect(intake.single.kcal, 380);
    });
  });

  group('llave de cifrado', () {
    test('se crea una vez y luego se reutiliza', () async {
      final store = MemorySecretStore();
      final first = await obtainDatabaseKey(store, databaseFileExists: false);
      final second = await obtainDatabaseKey(store, databaseFileExists: true);
      expect(first, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(second, first);
    });

    test('si la base existe pero la llave no, se detiene en vez de sobrescribir',
        () async {
      expect(
        () => obtainDatabaseKey(MemorySecretStore(), databaseFileExists: true),
        throwsA(isA<DatabaseKeyLostException>()),
      );
    });
  });

  group('archivo en disco', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('gainzware_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    AppDatabase openFile(File file, String withKey) => AppDatabase(
          NativeDatabase(file, setup: (raw) => configureConnection(raw, withKey)),
        );

    test('cifrado real, llave incorrecta rechazada y nada se pierde al cerrar',
        () async {
      final file = File('${dir.path}/gainzware.db');
      final first = openFile(file, key);
      final repo = TrainingRepository(first);
      final session = await repo.startSession();
      await repo.logSet(
          sessionId: session, exerciseId: 'db_bench', loadKg: 8, reps: 12, rir: 2);
      await first.close(); // como si la app se cerrara justo después

      // Un SQLite normal empieza con "SQLite format 3"; uno cifrado, no.
      final header = String.fromCharCodes(file.readAsBytesSync().take(15));
      expect(header, isNot('SQLite format 3'));
      // Ni el nombre del ejercicio aparece en claro en el archivo.
      expect(
        String.fromCharCodes(file.readAsBytesSync()).contains('db_bench'),
        isFalse,
      );

      final wrong = openFile(file, generateDatabaseKey());
      await expectLater(TrainingRepository(wrong).activeSets(), throwsA(anything));
      await wrong.close();

      final reopened = openFile(file, key);
      final sets = await TrainingRepository(reopened).activeSets();
      expect(sets.single.reps, 12);
      await reopened.close();
    });
  });
}
