import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

MuscleFeedback fb(Muscle m, DateTime at, {Pump pump = Pump.moderate, Recovery rec = Recovery.onTime, Performance perf = Performance.same}) =>
    MuscleFeedback(sessionId: 's', muscle: m, pump: pump, recovery: rec, performance: perf, recordedAt: at);

void main() {
  final monday = DateTime(2026, 11, 2); // lunes

  group('paso de volumen por feedback', () {
    test('agujetas y peor rendimiento: −2', () {
      final r = volumeStep(fb(Muscle.chest, monday, rec: Recovery.stillSore, perf: Performance.worse));
      expect(r.value, -2);
      expect(r.why.ruleId, 'volume.feedback.overreached');
    });
    test('solo una señal de fatiga: −1', () {
      expect(volumeStep(fb(Muscle.chest, monday, rec: Recovery.stillSore)).value, -1);
      expect(volumeStep(fb(Muscle.chest, monday, perf: Performance.worse)).value, -1);
    });
    test('recuperación de sobra y poco bombeo: +2', () {
      expect(volumeStep(fb(Muscle.chest, monday, rec: Recovery.early, pump: Pump.low)).value, 2);
    });
    test('recuperación de sobra o mejor rendimiento: +1', () {
      expect(volumeStep(fb(Muscle.chest, monday, rec: Recovery.early, pump: Pump.high)).value, 1);
      expect(volumeStep(fb(Muscle.chest, monday, perf: Performance.better)).value, 1);
    });
    test('justo a tiempo e igual: se mantiene', () {
      expect(volumeStep(fb(Muscle.chest, monday)).value, 0);
    });
  });

  group('objetivo semanal', () {
    BlockWeek week(int w) => BlockWeek(week: w, length: 6, rirShift: 0, setFactor: w == 6 ? 0.5 : 1);

    test('semana 1: punto de partida del nivel; Mínimo = 0 y Mantener = 4', () {
      final t = weeklyTargets(
        priorities: defaultPriorities,
        level: TrainingLevel.intermediate,
        week: week(1),
        now: monday,
      );
      expect(t[Muscle.chest]!.sets, 12);
      expect(t[Muscle.frontDelts]!.sets, 0);
      expect(t[Muscle.calves]!.sets, maintainRange.start);
      expect(t[Muscle.calves]!.max, maintainRange.max);
    });

    test('sin feedback, +1 serie por semana dura completada', () {
      final now = DateTime(2026, 11, 2 + 21); // semana 4
      final t = weeklyTargets(priorities: defaultPriorities, level: TrainingLevel.intermediate, week: week(4), now: now);
      expect(t[Muscle.chest]!.sets, 15);
      expect(t[Muscle.chest]!.offset, 3);
    });

    test('el feedback de cada semana manda y nunca pasa del techo', () {
      final now = DateTime(2026, 11, 2 + 28); // semana 5
      final t = weeklyTargets(
        priorities: defaultPriorities,
        level: TrainingLevel.intermediate,
        week: week(5),
        now: now,
        feedback: [
          fb(Muscle.chest, DateTime(2026, 11, 3), rec: Recovery.stillSore, perf: Performance.worse), // −2
          fb(Muscle.chest, DateTime(2026, 11, 10)), // 0
          // semana 3 sin valorar: +1
          fb(Muscle.chest, DateTime(2026, 11, 24), rec: Recovery.early, pump: Pump.low), // +2
          fb(Muscle.lats, DateTime(2026, 11, 3), rec: Recovery.early, pump: Pump.low),
          fb(Muscle.lats, DateTime(2026, 11, 10), rec: Recovery.early, pump: Pump.low),
          fb(Muscle.lats, DateTime(2026, 11, 17), rec: Recovery.early, pump: Pump.low),
          fb(Muscle.lats, DateTime(2026, 11, 24), rec: Recovery.early, pump: Pump.low),
        ],
      );
      expect(t[Muscle.chest]!.sets, 12 - 2 + 0 + 1 + 2);
      expect(t[Muscle.lats]!.sets, 20); // 12 + 8 = techo
    });

    test('nunca baja más de 2 series del punto de partida', () {
      final now = DateTime(2026, 11, 2 + 21);
      final bad = [
        for (var w = 0; w < 3; w++)
          fb(Muscle.chest, DateTime(2026, 11, 3 + 7 * w), rec: Recovery.stillSore, perf: Performance.worse),
      ];
      final t = weeklyTargets(priorities: defaultPriorities, level: TrainingLevel.intermediate, week: week(4), now: now, feedback: bad);
      expect(t[Muscle.chest]!.sets, 10);
    });

    test('cada bloque empieza de cero', () {
      final t = weeklyTargets(priorities: defaultPriorities, level: TrainingLevel.novice, week: week(1), now: DateTime(2026, 12, 14));
      expect(t[Muscle.chest]!.offset, 0);
      expect(t[Muscle.chest]!.sets, growRanges[TrainingLevel.novice]!.start);
    });

    test('demasiados músculos en Crecer: aviso explicado', () {
      expect(focusWarning(defaultPriorities), isNotNull);
      expect(focusWarning({Muscle.chest: MusclePriority.grow}), isNull);
      expect(focusWarning(defaultPriorities, level: TrainingLevel.novice), isNull);
    });
  });

  group('rendimiento medido', () {
    final profiles = {'press': ExerciseProfile(id: 'press', primary: {Muscle.chest}, isCompound: true)};
    WorkSet set(String session, DateTime at, double kg, int reps) =>
        WorkSet(sessionId: session, exerciseId: 'press', loadKg: kg, reps: reps, rir: 2, performedAt: at);

    test('más peso con las mismas reps: mejor', () {
      final r = measuredPerformance(
        muscle: Muscle.chest,
        sessionId: 'b',
        history: [set('a', monday, 10, 8), set('b', monday.add(const Duration(days: 3)), 11, 8)],
        exercises: profiles,
      );
      expect(r!.value, Performance.better);
    });

    test('cambio dentro del ruido: igual; sin sesión anterior: null', () {
      final r = measuredPerformance(
        muscle: Muscle.chest,
        sessionId: 'b',
        history: [set('a', monday, 10, 8), set('b', monday.add(const Duration(days: 3)), 10, 8)],
        exercises: profiles,
      );
      expect(r!.value, Performance.same);
      expect(
        measuredPerformance(muscle: Muscle.chest, sessionId: 'a', history: [set('a', monday, 10, 8)], exercises: profiles),
        isNull,
      );
    });
  });

  test('duración: el unilateral cuenta los dos lados', () {
    final bilateral = sessionMinutes([(sets: 3, compound: false, unilateral: false)]);
    final unilateral = sessionMinutes([(sets: 3, compound: false, unilateral: true)]);
    expect(unilateral - bilateral, closeTo(3 * workSecondsPerSet / 60, 0.01));
  });

  group('volumen óptimo personal', () {
    test('perfil normal: el rango del nivel', () {
      final r = personalGrowRange(level: TrainingLevel.intermediate).value;
      expect(r.start, growRanges[TrainingLevel.intermediate]!.start);
      expect(r.max, growRanges[TrainingLevel.intermediate]!.max);
    });

    test('poco sueño, mucho estrés y recuperación lenta: techo más bajo, nunca bajo el mínimo', () {
      final r = personalGrowRange(
        level: TrainingLevel.novice,
        profile: const RecoveryProfile(sleepHours: 5.5, stress: 5, recovery: 1),
        age: 52,
      ).value;
      expect(r.max, lessThan(growRanges[TrainingLevel.novice]!.max));
      expect(r.start, greaterThanOrEqualTo(personalStartMin));
      expect(r.max, greaterThanOrEqualTo(r.start + 2));
    });

    test('duerme mucho, poco estrés y recupera rápido: más techo, sin pasar el límite', () {
      final r = personalGrowRange(
        level: TrainingLevel.advanced,
        profile: const RecoveryProfile(sleepHours: 8.5, stress: 1, recovery: 5),
      );
      expect(r.value.max, lessThanOrEqualTo(personalMaxCeiling));
      expect(r.value.max, greaterThan(growRanges[TrainingLevel.advanced]!.max));
      expect(r.why.summary, contains('cada serie aporta menos'));
    });

    test('el objetivo semanal usa el rango personal', () {
      final t = weeklyTargets(
        priorities: defaultPriorities,
        level: TrainingLevel.intermediate,
        week: const BlockWeek(week: 1, length: 6, rirShift: 0, setFactor: 1),
        now: DateTime(2026, 11, 2),
        growRange: const VolumeRange(9, 14),
      );
      expect(t[Muscle.chest]!.sets, 9);
      expect(t[Muscle.chest]!.max, 14);
    });
  });
}
