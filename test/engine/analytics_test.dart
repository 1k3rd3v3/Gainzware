import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  group('regresión lineal', () {
    test('puntos sobre una recta: pendiente exacta, R² = 1 y sin error', () {
      final f = linearFit([0, 1, 2, 3], [1, 3, 5, 7])!;
      expect(f.slope, closeTo(2, 1e-9));
      expect(f.intercept, closeTo(1, 1e-9));
      expect(f.r2, closeTo(1, 1e-9));
      expect(f.residualSe, closeTo(0, 1e-9));
    });

    test('con ruido el intervalo crece al alejarse de los datos', () {
      final f = linearFit([0, 1, 2, 3, 4, 5], [1, 3.4, 4.6, 7.3, 8.8, 11.2])!;
      expect(f.predictionHalfWidth(10), greaterThan(f.predictionHalfWidth(2.5)));
    });

    test('t de Student: más ancha con pocos datos', () {
      expect(tCritical95(1), greaterThan(tCritical95(5)));
      expect(tCritical95(100), 1.96);
    });
  });

  group('previsión', () {
    final now = DateTime(2026, 12, 11);
    final series = [
      for (var w = 0; w < 6; w++) (DateTime(2026, 11, 1 + 7 * w), 50.0 + w),
    ];

    test('fuerza que sube 1 kg por semana: ~+2 %/sem y 4 kg más en 4 semanas', () {
      final r = trendForecast(series: series, now: now, what: 'Press', unit: 'kg')!;
      final f = r.value;
      expect(f.fit.slope * 7, closeTo(1, 1e-6));
      expect(f.weeklyChangePct, closeTo(100 / (50 + f.fit.predict(daysBetween(f.origin, now)) - 50), 0.5));
      expect(f.value - f.fit.predict(daysBetween(f.origin, now)), closeTo(4, 0.01));
      expect(f.low, lessThanOrEqualTo(f.value));
      expect(f.high, greaterThanOrEqualTo(f.value));
      expect(r.why.summary, contains('extrapolación'));
    });

    test('pocos datos o poco tiempo: no hay previsión', () {
      expect(trendForecast(series: series.take(3).toList(), now: now, what: 'x', unit: 'kg'), isNull);
      final close = [for (var d = 0; d < 5; d++) (DateTime(2026, 12, 1 + d), 50.0)];
      expect(trendForecast(series: close, now: now, what: 'x', unit: 'kg'), isNull);
    });
  });

  group('forma y fatiga', () {
    WorkSet hard(DateTime at, {int rir = 1}) =>
        WorkSet(sessionId: '$at', exerciseId: 'press', loadKg: 10, reps: 8, rir: rir, performedAt: at);
    final start = DateTime(2026, 9, 1);

    test('un bloque constante y luego una semana muy dura: la forma cae a cargado o muy cargado', () {
      final history = [
        for (var d = 0; d < 70; d += 2)
          for (var s = 0; s < 10; s++) hard(DateTime(2026, 9, 1 + d, 18)),
        for (var d = 70; d < 77; d++)
          for (var s = 0; s < 25; s++) hard(DateTime(2026, 9, 1 + d, 18), rir: 0),
      ];
      final days = loadHistory(history: history, from: start, now: DateTime(2026, 9, 1 + 76));
      final state = formToday(days)!.value;
      expect(state, anyOf(TrainingForm.loaded, TrainingForm.overloaded));
      expect(days.last.fatigue, greaterThan(days.last.fitness));
    });

    test('3 sesiones por semana constantes durante 8 semanas: productivo cualquier día', () {
      final history = [
        for (var d = 0; d < 56; d++)
          if (d % 7 == 0 || d % 7 == 2 || d % 7 == 4)
            for (var s = 0; s < 13; s++) hard(DateTime(2026, 9, 1 + d, 18), rir: 2),
      ];
      for (var end = 50; end < 57; end++) {
        final days = loadHistory(history: history, from: start, now: DateTime(2026, 9, 1 + end, 20));
        expect(formToday(days)!.value, TrainingForm.productive, reason: 'día $end');
      }
    });

    test('tras dos semanas sin entrenar: fresco', () {
      final history = [
        for (var d = 0; d < 56; d += 2)
          for (var s = 0; s < 10; s++) hard(DateTime(2026, 9, 1 + d, 18)),
      ];
      final days = loadHistory(history: history, from: start, now: DateTime(2026, 9, 1 + 70));
      expect(formToday(days)!.value, TrainingForm.fresh);
    });

    test('sin entrenamientos no hay estado de forma', () {
      expect(formToday(loadHistory(history: const [], from: start, now: DateTime(2026, 10, 1))), isNull);
    });

    test('más cerca del fallo carga más', () {
      expect(setLoad(hard(start, rir: 0)), greaterThan(setLoad(hard(start, rir: 3))));
    });
  });

  group('fatiga por músculo', () {
    final profiles = {
      'press': ExerciseProfile(id: 'press', primary: {Muscle.chest}, secondary: {Muscle.triceps}, isCompound: true),
    };
    final now = DateTime(2026, 12, 11, 18);
    WorkSet set(Duration ago) => WorkSet(sessionId: 's', exerciseId: 'press', loadKg: 20, reps: 8, rir: 0, performedAt: now.subtract(ago));

    test('recién entrenado: cargado; el secundario, la mitad', () {
      final f = muscleFatigue(history: [for (var i = 0; i < 3; i++) set(const Duration(hours: 1))], exercises: profiles, now: now);
      expect(f[Muscle.chest], greaterThan(0.4));
      expect(f[Muscle.triceps], closeTo(f[Muscle.chest]! / 2, 0.01));
      expect(f[Muscle.quads], 0);
    });

    test('a las 72 h queda menos del 15 % de la fatiga', () {
      final fresh = muscleFatigue(history: [set(Duration.zero)], exercises: profiles, now: now)[Muscle.chest]!;
      final later = muscleFatigue(history: [set(const Duration(hours: 72))], exercises: profiles, now: now)[Muscle.chest]!;
      expect(later / fresh, closeTo(math.pow(0.5, 3), 0.01));
    });
  });

  test('historial de volumen: 8 semanas, la última es la actual', () {
    final profiles = {'curl': ExerciseProfile(id: 'curl', primary: {Muscle.biceps}, isCompound: false)};
    final now = DateTime(2026, 12, 11); // viernes
    final h = weeklyVolumeHistory(
      history: [
        WorkSet(sessionId: 'a', exerciseId: 'curl', loadKg: 8, reps: 10, rir: 2, performedAt: DateTime(2026, 12, 9)),
        WorkSet(sessionId: 'b', exerciseId: 'curl', loadKg: 8, reps: 10, rir: 2, performedAt: DateTime(2026, 12, 1)),
      ],
      exercises: profiles,
      now: now,
    );
    expect(h, hasLength(8));
    expect(h.last[Muscle.biceps], 1);
    expect(h[6][Muscle.biceps], 1);
  });

  test('récords recientes: la primera serie no cuenta, superar el peso sí', () {
    WorkSet s(int day, double kg, int reps) =>
        WorkSet(sessionId: '$day', exerciseId: 'curl', loadKg: kg, reps: reps, performedAt: DateTime(2026, 12, day));
    final history = [s(1, 8, 10), s(4, 9, 10), s(8, 9, 8)];
    expect(recordsSince(history, DateTime(2026, 11, 1)), 1);
  });

  group('constancia', () {
    WorkSet on(DateTime d) => WorkSet(sessionId: '$d', exerciseId: 'curl', loadKg: 8, reps: 10, rir: 2, performedAt: d);
    final now = DateTime(2026, 12, 9); // miércoles

    test('series duras por día', () {
      final m = hardSetsByDay([on(DateTime(2026, 12, 7, 18)), on(DateTime(2026, 12, 7, 19))]);
      expect(m['2026-12-07'], 2);
    });

    test('racha: semanas seguidas con los días del plan; la actual solo si ya se cumplió', () {
      final history = [
        for (var w = 1; w <= 3; w++)
          for (final d in [0, 2, 4]) on(DateTime(2026, 12, 7 - 7 * w + d, 18)),
        on(DateTime(2026, 12, 7, 18)), // esta semana, 1 de 3
      ];
      expect(weekStreak(history: history, now: now, perWeek: 3), 3);
      final more = [...history, on(DateTime(2026, 12, 8, 18)), on(DateTime(2026, 12, 9, 18))];
      expect(weekStreak(history: more, now: now, perWeek: 3), 4);
      expect(weekStreak(history: const [], now: now, perWeek: 3), 0);
    });
  });
}
