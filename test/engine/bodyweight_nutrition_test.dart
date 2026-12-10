import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  final now = DateTime(2026, 12, 10, 8);

  /// Un pesaje diario durante [days] + 1 días, subiendo [kgPerDay].
  List<WeightEntry> dailyWeights(int days, double kgPerDay) => [
        for (var i = 0; i <= days; i++)
          WeightEntry(
            date: now.subtract(Duration(days: days - i)),
            kg: 60 + kgPerDay * i,
          ),
      ];

  group('tendencia de peso', () {
    test('media móvil exponencial con suavizado 10 %', () {
      final t = weightTrend([
        WeightEntry(date: DateTime(2026, 12, 1, 8), kg: 60),
        WeightEntry(date: DateTime(2026, 12, 2, 8), kg: 61),
      ]);
      expect(t.map((p) => p.trendKg), [60, closeTo(60.1, 1e-9)]);
    });

    test('varios pesajes el mismo día se promedian', () {
      final t = weightTrend([
        WeightEntry(date: DateTime(2026, 12, 1, 8), kg: 60),
        WeightEntry(date: DateTime(2026, 12, 1, 21), kg: 61),
      ]);
      expect(t.single.rawKg, 60.5);
    });

    test('ritmo semanal en % del peso corporal', () {
      final r = weeklyWeightChangePct(entries: dailyWeights(14, 0.03), now: now)!;
      // 0.21 kg/semana sobre un peso medio de 60.21 kg
      expect(r.value, closeTo(0.21 / 60.21 * 100, 1e-6));
      expect(assessGainRate(r.value).value, GainRateStatus.onTarget);
    });

    test('con menos de 8 pesajes no hay ritmo', () {
      expect(weeklyWeightChangePct(entries: dailyWeights(5, 0.03), now: now), isNull);
    });

    test('ritmo lento y rápido', () {
      expect(assessGainRate(0.1).value, GainRateStatus.tooSlow);
      expect(assessGainRate(0.7).value, GainRateStatus.tooFast);
    });
  });

  group('nutrición', () {
    test('Mifflin-St Jeor', () {
      // 10×70 + 6.25×178 − 5×19 + 5 = 1722.5
      expect(
        mifflinStJeorBmr(weightKg: 70, heightCm: 178, ageYears: 19, sex: Sex.male),
        1722.5,
      );
      expect(
        mifflinStJeorBmr(weightKg: 70, heightCm: 178, ageYears: 19, sex: Sex.female),
        1556.5,
      );
    });

    test('TDEE adaptativo: comida promedio − energía guardada como peso', () {
      final intake = [
        for (var i = 0; i < 21; i++)
          IntakeDay(
            date: now.subtract(Duration(days: i)),
            kcal: 2800,
            proteinG: 120,
          ),
      ];
      final r = adaptiveTdee(
        intake: intake,
        weights: dailyWeights(20, 0.02),
        now: now,
      )!;
      // 2800 − 0.02 kg/día × 7700 = 2646
      expect(r.value, closeTo(2646, 1e-6));
    });

    test('sin suficientes días registrados no adivina', () {
      final intake = [
        for (var i = 0; i < 10; i++)
          IntakeDay(date: now.subtract(Duration(days: i)), kcal: 2800, proteinG: 120),
      ];
      expect(
        adaptiveTdee(intake: intake, weights: dailyWeights(20, 0.02), now: now),
        isNull,
      );
    });

    test('objetivo diario: gasto + superávit y rango de proteína', () {
      // 60 kg × 0.35 % = 0.21 kg/semana × 7700 / 7 = 231 kcal de superávit
      final r = calorieTarget(tdee: 2600, bodyweightKg: 60);
      expect(r.value.kcal, 2830);
      expect(r.value.proteinMinG, 96);
      expect(r.value.proteinMaxG, 132);
    });
  });
}
