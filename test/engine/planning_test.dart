import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  group('bloque (mesociclo)', () {
    // Lunes 7 de diciembre de 2026.
    final start = DateTime(2026, 12, 7);
    DateTime weekN(int n) => DateTime(2026, 12, 7 + 7 * (n - 1) + 2, 18); // miércoles

    test('intermedio: 5 semanas duras + 1 de descarga, y vuelve a empezar', () {
      final weeks = [
        for (var n = 1; n <= 7; n++)
          blockWeek(blockStart: start, now: weekN(n), level: TrainingLevel.intermediate).value,
      ];
      expect(weeks.map((w) => w.week), [1, 2, 3, 4, 5, 6, 1]);
      expect(weeks[5].isDeload, isTrue);
      expect(weeks[5].setFactor, deloadSetFactor);
      expect(weeks[5].rirShift, deloadRirShift);
    });

    test('la primera semana deja margen y la última dura aprieta', () {
      final first = blockWeek(blockStart: start, now: weekN(1), level: TrainingLevel.intermediate);
      final lastHard = blockWeek(blockStart: start, now: weekN(5), level: TrainingLevel.intermediate);
      final middle = blockWeek(blockStart: start, now: weekN(3), level: TrainingLevel.intermediate);
      expect(first.value.rirShift, firstWeekRirShift);
      expect(lastHard.value.rirShift, lastHardWeekRirShift);
      expect(middle.value.rirShift, 0);
      expect(first.why.ruleId, 'block.first_week');
    });

    test('el nivel cambia la duración del bloque', () {
      for (final level in TrainingLevel.values) {
        final b = blockWeek(blockStart: start, now: start, level: level).value;
        expect(b.length, levelPolicies[level]!.blockWeeks);
      }
    });

    test('el domingo sigue siendo la misma semana que el lunes', () {
      final sunday = DateTime(2026, 12, 13, 23, 59);
      expect(blockWeek(blockStart: start, now: sunday, level: TrainingLevel.novice).value.week, 1);
    });

    test('cruzar el cambio de horario no adelanta ni atrasa la semana', () {
      // En muchos países el horario cambia en marzo: 4 semanas exactas.
      final b = blockWeek(
        blockStart: DateTime(2027, 3, 1),
        now: DateTime(2027, 3, 29, 9),
        level: TrainingLevel.novice,
      ).value;
      expect(b.week, 5);
    });

    test('adelantar la descarga: el nuevo inicio pone esta semana como descarga', () {
      final now = DateTime(2027, 2, 17, 10);
      for (final level in TrainingLevel.values) {
        final s = blockStartForDeloadNow(now: now, level: level);
        expect(blockWeek(blockStart: s, now: now, level: level).value.isDeload, isTrue);
      }
    });
  });

  group('señal de descarga anticipada', () {
    final now = DateTime(2026, 12, 10, 18);
    ExerciseProfile compound(String id) =>
        ExerciseProfile(id: id, primary: {Muscle.chest}, isCompound: true);
    final exercises = {
      'press': compound('press'),
      'row': compound('row'),
      'curl': ExerciseProfile(id: 'curl', primary: {Muscle.biceps}, isCompound: false),
    };

    List<WorkSet> falling(String id) => [
          for (final d in [35, 28, 24])
            WorkSet(sessionId: '$id$d', exerciseId: id, loadKg: 10, reps: 8, rir: 2,
                performedAt: now.subtract(Duration(days: d))),
          for (final d in [14, 7, 2])
            WorkSet(sessionId: '$id$d', exerciseId: id, loadKg: 8, reps: 8, rir: 2,
                performedAt: now.subtract(Duration(days: d))),
        ];

    List<WorkSet> steady(String id) => [
          for (final d in [35, 28, 24, 14, 7, 2])
            WorkSet(sessionId: '$id$d', exerciseId: id, loadKg: 10, reps: 8, rir: 2,
                performedAt: now.subtract(Duration(days: d))),
        ];

    test('dos multiarticulares perdiendo fuerza → adelantar descarga', () {
      final r = deloadSignal(history: [...falling('press'), ...falling('row')], exercises: exercises, now: now);
      expect(r.value, isTrue);
      expect(r.why.ruleId, 'block.early_deload');
      expect(r.why.inputs['ejercicios_perdiendo_fuerza'], 2);
    });

    test('uno solo puede ser un mal día: no se adelanta', () {
      final r = deloadSignal(history: [...falling('press'), ...steady('row')], exercises: exercises, now: now);
      expect(r.value, isFalse);
    });

    test('sin datos suficientes lo dice', () {
      final r = deloadSignal(history: const [], exercises: exercises, now: now);
      expect(r.value, isFalse);
      expect(r.why.summary, contains('3 semanas'));
    });
  });

  group('disposición del día', () {
    test('sin registro: no cambia nada y pide anotarlo', () {
      final r = readiness(null);
      expect(r.value.rirDelta, 0);
      expect(r.why.ruleId, 'readiness.unknown');
    });

    test('día bajo: +1 RIR, mismo peso', () {
      final r = readiness(Checkin(sleep: 2, energy: 2, soreness: 3, joints: 4));
      expect(r.value.rirDelta, 1);
      expect(r.why.ruleId, 'readiness.low');
    });

    test('día alto: sin cambios en la prescripción', () {
      final r = readiness(Checkin(sleep: 5, energy: 4, soreness: 4, joints: 5));
      expect(r.value.rirDelta, 0);
      expect(r.why.ruleId, 'readiness.high');
    });

    test('molestias articulares: aviso aunque el día sea normal', () {
      final r = readiness(Checkin(sleep: 3, energy: 3, soreness: 3, joints: 2));
      expect(r.value.jointWarning, isTrue);
      expect(r.why.summary, contains('articulares'));
    });

    test('valores fuera de 1–5 se rechazan', () {
      expect(() => Checkin(sleep: 0, energy: 3, soreness: 3, joints: 3), throwsArgumentError);
    });
  });

  group('calentamiento', () {
    final ladder = LoadLadder.fromAdjustableDumbbells(
      handleKg: 2,
      plates: {2.0: 4, 1.0: 8, 0.5: 4},
      dumbbells: 2,
    );

    test('10 kg × 8: dos aproximaciones redondeadas a tus pesos', () {
      final w = warmups(workKg: 10, targetReps: 8, ladder: ladder, compound: true);
      expect(w.map((s) => s.loadKg), [5, 7]); // pasos de 1 kg con el par: 7.5 no existe
      expect(w.map((s) => s.reps), [8, 3]);
    });

    test('pocas reps de trabajo: más escalones', () {
      final w = warmups(workKg: 10, targetReps: 5, ladder: ladder, compound: true);
      expect(w.length, greaterThan(2));
      expect(w.every((s) => s.loadKg < 10), isTrue);
    });

    test('aislamiento o peso corporal: sin aproximaciones', () {
      expect(warmups(workKg: 10, targetReps: 8, ladder: ladder, compound: false), isEmpty);
      expect(warmups(workKg: 0, targetReps: 8, ladder: LoadLadder([0]), compound: true), isEmpty);
    });

    test('pesos muy bajos: no repite ni iguala el peso de trabajo', () {
      final w = warmups(workKg: 3, targetReps: 8, ladder: ladder, compound: true);
      expect(w.every((s) => s.loadKg < 3), isTrue);
      expect(w.map((s) => s.loadKg).toSet().length, w.length);
    });
  });

  group('rotación y volumen planificado', () {
    test('la rotación sigue a tus sesiones, no al calendario', () {
      expect([for (var s = 0; s < 5; s++) routineIndex(sessionsDone: s, routineCount: 2)],
          [0, 1, 0, 1, 0]);
      expect(routineIndex(sessionsDone: 4, routineCount: 3, offset: 1), 2);
    });

    test('sesiones hechas: cuenta sesiones distintas, sin calentamientos', () {
      final t0 = DateTime(2026, 12, 7);
      WorkSet s(String session, int day, {bool warmup = false}) => WorkSet(
          sessionId: session, exerciseId: 'x', loadKg: 5, reps: 8,
          performedAt: t0.add(Duration(days: day)), isWarmup: warmup);
      final sets = [s('vieja', -3), s('a', 0), s('a', 0), s('b', 2), s('solo_calentar', 4, warmup: true)];
      expect(sessionsDone(sets, since: t0), 2);
    });

    test('series semanales: principal 1, secundario 0.5, repartidas por sesiones', () {
      final exercises = {
        'press': ExerciseProfile(id: 'press', primary: {Muscle.chest}, secondary: {Muscle.triceps}, isCompound: true),
        'curl': ExerciseProfile(id: 'curl', primary: {Muscle.biceps}, isCompound: false),
      };
      final sets = plannedWeeklySets(
        routines: [
          [PlannedExercise(exerciseId: 'press', sets: 3)],
          [PlannedExercise(exerciseId: 'curl', sets: 2)],
        ],
        sessionsPerWeek: 4, // cada rutina 2 veces por semana
        exercises: exercises,
      );
      expect(sets[Muscle.chest], 6);
      expect(sets[Muscle.triceps], 3);
      expect(sets[Muscle.biceps], 4);
    });
  });
}
