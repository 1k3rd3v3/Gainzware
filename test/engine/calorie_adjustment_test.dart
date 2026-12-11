import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  test('en rango, no se ajusta nada', () {
    final r = calorieAdjustment(weeklyPct: 0.35, targetPct: 0.35, bodyweightKg: 60);
    expect(r.value, 0);
    expect(r.why.ruleId, 'nutrition.adjust_none');
  });

  test('si no subes, propone más kcal según la diferencia de ritmo', () {
    // 0,35 % de 60 kg = 0,21 kg/sem → 0,21 × 7700 / 7 = 231 → 250 kcal.
    final r = calorieAdjustment(weeklyPct: 0, targetPct: 0.35, bodyweightKg: 60);
    expect(r.value, 250);
    expect(r.why.ruleId, 'nutrition.adjust_up');
    expect(r.why.summary, contains('250 kcal más'));
  });

  test('el ajuste nunca pasa de ±300 kcal', () {
    expect(calorieAdjustment(weeklyPct: -1, targetPct: 0.35, bodyweightKg: 60).value, 300);
    expect(calorieAdjustment(weeklyPct: 2, targetPct: 0.35, bodyweightKg: 60).value, -300);
  });

  test('si subes demasiado rápido, propone comer menos', () {
    final r = calorieAdjustment(weeklyPct: 0.7, targetPct: 0.35, bodyweightKg: 60);
    expect(r.value, lessThan(0));
    expect(r.why.ruleId, 'nutrition.adjust_down');
  });
}
