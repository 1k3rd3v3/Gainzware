import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

final now = DateTime(2026, 12, 11, 18);

WorkSet w(double kg, int reps, int rir, {int daysAgo = 1, String ex = 'db_curl'}) => WorkSet(
      sessionId: 's$daysAgo',
      exerciseId: ex,
      loadKg: kg,
      reps: reps,
      rir: rir,
      performedAt: now.subtract(Duration(days: daysAgo, minutes: rir)),
    );

void main() {
  // Al fallo: 10 kg × 8 → e1RM = 10 × (1 + 8/30). Con 10 kg tus reps al fallo son 8.
  final failure = w(10, 8, 0);

  test('sin series al fallo no hay calibración', () {
    expect(rirCalibration(history: [for (var i = 0; i < 6; i++) w(10, 6, 2)], now: now), isNull);
  });

  test('con menos de 5 pares no dice nada', () {
    expect(rirCalibration(history: [failure, for (var i = 0; i < 4; i++) w(10, 5, 3)], now: now), isNull);
  });

  test('si anotas 5 reps con RIR 3 a un peso donde tu fallo es 8, eres preciso', () {
    final r = rirCalibration(history: [failure, for (var i = 0; i < 5; i++) w(10, 5, 3)], now: now)!;
    expect(r.value.reps, closeTo(0, 1e-9));
    expect(r.value.isAccurate, isTrue);
    expect(r.why.ruleId, 'rir.accurate');
  });

  test('si anotas RIR 4 cuando te quedaban 2, el sesgo es +2', () {
    final r = rirCalibration(history: [failure, for (var i = 0; i < 5; i++) w(10, 6, 4)], now: now)!;
    expect(r.value.reps, closeTo(2, 1e-9));
    expect(r.why.ruleId, 'rir.overestimates');
    expect(r.why.summary, contains('más repeticiones de las reales'));
  });

  test('solo empareja el mismo ejercicio y a ≤7 días', () {
    final otherExercise = [for (var i = 0; i < 5; i++) w(10, 6, 4, ex: 'db_fly')];
    final tooOld = [for (var i = 0; i < 5; i++) w(10, 6, 4, daysAgo: 20)];
    expect(rirCalibration(history: [failure, ...otherExercise, ...tooOld], now: now), isNull);
  });
}
