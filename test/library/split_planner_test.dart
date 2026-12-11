import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/library/planner.dart';
import 'package:gainzware/library/split.dart';

ExerciseLibrary loadLibrary() => ExerciseLibrary([
      for (final f in Directory('assets/exercises').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) ExerciseLibrary.parseYaml(f.readAsStringSync(), source: f.path),
    ]);

SplitCatalog loadSplits(ExerciseLibrary library) => SplitCatalog([
      for (final f in Directory('assets/splits').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) TrainingSplit.parseYaml(f.readAsStringSync(), source: f.path),
    ], library);

void main() {
  final library = loadLibrary();
  final catalog = loadSplits(library);
  const home = {Equipment.dumbbells, Equipment.flatBench, Equipment.step};

  group('catálogo de divisiones', () {
    test('todas las divisiones son válidas y apuntan a ejercicios reales', () {
      expect(catalog.all.length, greaterThanOrEqualTo(6));
    });

    test('hay opciones para 2 a 6 días por semana', () {
      for (var days = 2; days <= 6; days++) {
        expect(catalog.fitting(days), isNotEmpty, reason: '$days días');
      }
    });

    test('el id coincide con el nombre del archivo', () {
      for (final f in Directory('assets/splits').listSync().whereType<File>()) {
        final s = TrainingSplit.parseYaml(f.readAsStringSync(), source: f.path);
        expect(f.uri.pathSegments.last, '${s.id}.yaml');
      }
    });
  });

  group('lector estricto', () {
    const valid = '''
id: test_split
name: Prueba
summary: Prueba.
sessions_per_week: {min: 2, max: 3}
session_minutes: 60–70
best_for: Tests.
pros: [a]
cons: [b]
days:
  - name: A
    slots:
      - {exercise: db_curl, sets: 3}
evidence_note: Ninguna.
''';
    TrainingSplit parse(String text) => TrainingSplit.parseYaml(text, source: 'test.yaml');

    test('una división mínima se lee bien', () {
      final s = parse(valid);
      expect(s.days.single.slots.single.exerciseId, 'db_curl');
      expect(s.fits(3), isTrue);
      expect(s.fits(4), isFalse);
    });

    test('una clave mal escrita indica dónde está', () {
      expect(
        () => parse(valid.replaceFirst('best_for', 'bestfor')),
        throwsA(isA<LibraryFormatException>().having((e) => e.message, 'mensaje', contains('test.yaml'))),
      );
    });

    test('un ejercicio inexistente se rechaza al armar el catálogo', () {
      final s = parse(valid.replaceFirst('db_curl', 'curl_magico'));
      expect(() => SplitCatalog([s], library), throwsA(isA<LibraryFormatException>()));
    });

    test('el mismo ejercicio dos veces en un día se rechaza', () {
      // Añade un segundo curl justo después del primero.
      final s = parse(valid.replaceFirst(
        '      - {exercise: db_curl, sets: 3}\n',
        '      - {exercise: db_curl, sets: 3}\n      - {exercise: db_curl, sets: 2}\n',
      ));
      expect(() => SplitCatalog([s], library), throwsA(isA<LibraryFormatException>()));
    });
  });

  group('generador con tu equipo de casa', () {
    for (final split in catalog.all) {
      for (final level in engine.TrainingLevel.values) {
        test('${split.id} · ${level.label}: sin banco inclinable, sin huecos ni repetidos', () {
          final routines = generateRoutines(split: split, library: library, owned: home, level: level);
          expect(routines.length, split.days.length);
          for (final r in routines) {
            expect(r.skipped, isEmpty, reason: r.name);
            final ids = r.slots.map((s) => s.exercise.id).toList();
            expect(ids.toSet().length, ids.length, reason: '${r.name}: repetidos');
            for (final s in r.slots) {
              expect(s.exercise.availableWith(home), isTrue, reason: s.exercise.id);
              expect(s.sets, inInclusiveRange(engine.minSetsPerExercise, engine.maxSetsPerExercise));
              final replaced = s.replaces;
              if (replaced != null) {
                expect(s.exercise.primary.intersection(replaced.primary), isNotEmpty,
                    reason: '${s.exercise.id} no trabaja lo mismo que ${replaced.id}');
              }
            }
          }
        });
      }
    }

    test('el press inclinado se sustituye por otro empuje horizontal', () {
      final split = catalog.byId['upper_lower_4']!;
      final torsoB = generateRoutines(
              split: split, library: library, owned: home, level: engine.TrainingLevel.intermediate)
          .firstWhere((r) => r.name == 'Torso B');
      final sub = torsoB.slots.firstWhere((s) => s.replaces?.id == 'db_incline_press');
      expect(sub.exercise.pattern, MovementPattern.horizontalPush);
    });

    test('con banco inclinable se usa el ejercicio original', () {
      final routines = generateRoutines(
        split: catalog.byId['upper_lower_4']!,
        library: library,
        owned: {...home, Equipment.inclineBench},
        level: engine.TrainingLevel.intermediate,
      );
      expect(routines.expand((r) => r.slots).where((s) => s.replaces != null), isEmpty);
    });

    test('novato: menos series y más RIR que avanzado', () {
      final split = catalog.byId['full_body_3']!;
      int totalSets(engine.TrainingLevel l) => generateRoutines(split: split, library: library, owned: home, level: l)
          .expand((r) => r.slots)
          .fold(0, (a, s) => a + s.sets);
      expect(totalSets(engine.TrainingLevel.novice), lessThan(totalSets(engine.TrainingLevel.advanced)));
      final novice = generateRoutines(split: split, library: library, owned: home, level: engine.TrainingLevel.novice);
      final press = novice.first.slots.first;
      expect(press.exercise.compound, isTrue);
      expect(press.targetRir, engine.levelPolicies[engine.TrainingLevel.novice]!.rirCompound);
    });

    test('es determinista: mismos datos, mismo plan', () {
      List<String> ids() => generateRoutines(
              split: catalog.byId['push_pull_legs_3']!,
              library: library,
              owned: home,
              level: engine.TrainingLevel.intermediate)
          .expand((r) => r.slots)
          .map((s) => s.exercise.id)
          .toList();
      expect(ids(), ids());
    });

    test('volumen planificado: torso/pierna 4 días da 2 sesiones por rutina', () {
      final routines = generateRoutines(
        split: catalog.byId['upper_lower_4']!,
        library: library,
        owned: home,
        level: engine.TrainingLevel.intermediate,
      );
      final volume = plannedVolume(routines: routines, sessionsPerWeek: 4, library: library);
      // Pecho: press plano 4 + sustituto del inclinado (Torso A) 3 + Torso B…
      expect(volume[engine.Muscle.chest], greaterThan(6));
      expect(volume[engine.Muscle.quads], greaterThan(0));
    });
  });
}
