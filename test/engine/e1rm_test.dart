import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  final now = DateTime(2026, 12, 10, 18);
  final bench = ExerciseProfile(
    id: 'db_bench',
    primary: {Muscle.chest},
    secondary: {Muscle.triceps},
    isCompound: true,
  );

  WorkSet set(String session, double load, int reps, int? rir, int daysAgo,
          {bool warmup = false}) =>
      WorkSet(
        sessionId: session,
        exerciseId: 'db_bench',
        loadKg: load,
        reps: reps,
        rir: rir,
        performedAt: now.subtract(Duration(days: daysAgo)),
        isWarmup: warmup,
      );

  group('epley', () {
    test('100 kg a 10 reps al fallo → 133.3 kg', () {
      expect(epley(100, 10), closeTo(133.333, 1e-3));
    });
    test('1 rep al fallo → la propia carga', () {
      expect(epley(100, 1), 100);
    });
    test('inversa: con 1RM 120, 100 kg dan 6 reps al fallo', () {
      expect(repsToFailureAt(e1rmKg: 120, loadKg: 100), closeTo(6, 1e-9));
    });
  });

  group('estimateFromSet', () {
    test('8 reps con RIR 2 = 10 reps al fallo', () {
      final e = estimateFromSet(set('a', 100, 8, 2, 0))!;
      expect(e.kg, closeTo(133.333, 1e-3));
      expect(e.isLowerBound, isFalse);
    });
    test('más de 10 reps al fallo se descarta', () {
      expect(estimateFromSet(set('a', 100, 10, 1, 0)), isNull);
    });
    test('sin RIR se asume fallo y se marca como cota inferior', () {
      final e = estimateFromSet(set('a', 100, 5, null, 0))!;
      expect(e.kg, closeTo(116.667, 1e-3));
      expect(e.isLowerBound, isTrue);
    });
    test('los calentamientos no cuentan', () {
      expect(estimateFromSet(set('a', 100, 5, 2, 0, warmup: true)), isNull);
    });
  });

  group('currentE1rm', () {
    test('promedia sesiones dando más peso a las recientes', () {
      final history = [
        set('a', 100, 4, 2, 7), // e1RM 120, hace 7 días
        set('b', 100, 7, 2, 0), // e1RM 130, hoy
        set('b', 100, 12, 0, 0), // 12 reps al fallo: se descarta
        set('old', 200, 1, 0, 50), // fuera de la ventana de 42 días
      ];
      final result =
          currentE1rm(exercise: bench, history: history, now: now)!;
      final w = math.pow(0.5, 7 / e1rmHalfLifeDays);
      expect(result.value.kg, closeTo((120 * w + 130) / (w + 1), 1e-6));
      expect(result.why.inputs['sesiones_usadas'], 2);
      expect(result.why.inputs['series_descartadas'], 1);
    });

    test('ejercicios de aislamiento no tienen e1RM', () {
      final curl = ExerciseProfile(
        id: 'db_curl',
        primary: {Muscle.biceps},
        isCompound: false,
      );
      expect(currentE1rm(exercise: curl, history: const [], now: now), isNull);
    });

    test('sin series válidas devuelve null', () {
      expect(
        currentE1rm(exercise: bench, history: [set('a', 20, 15, 2, 1)], now: now),
        isNull,
      );
    });
  });
}
