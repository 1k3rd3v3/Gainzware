/// Calorías y proteína: gasto estimado, gasto adaptativo y objetivo diario.
/// Fundamento: docs/science/motor-v1.md#nutricion
library;

import 'bodyweight.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'stats.dart';

/// Energía aproximada por kg de cambio de peso. Es una simplificación
/// (Hall 2008): el valor real depende de cuánto es músculo y cuánto grasa.
/// No importa que sea imperfecto: el TDEE adaptativo corrige el error.
const double kcalPerKgBodyMass = 7700;

/// Factor de actividad inicial (entrenar 3–5 días por semana). Es solo el
/// punto de partida; tus datos reales lo reemplazan.
const double defaultActivityFactor = 1.55;

/// Proteína: ~1.6 g/kg es donde el beneficio se estabiliza en promedio;
/// hasta 2.2 g/kg cubre a quienes responden mejor (Morton 2018).
const double proteinMinGPerKg = 1.6;
const double proteinMaxGPerKg = 2.2;

const int tdeeWindowDays = 21;

/// Fracción mínima de días con comida registrada para confiar en el promedio.
const double minIntakeCoverage = 0.8;

/// Ritmo de ganancia por defecto, en medio del rango recomendado.
const double defaultTargetGainPct = 0.35;

enum Sex { male, female }

/// Metabolismo basal (Mifflin-St Jeor, 1990).
double mifflinStJeorBmr({
  required double weightKg,
  required double heightCm,
  required int ageYears,
  required Sex sex,
}) {
  if (weightKg <= 0 || heightCm <= 0 || ageYears <= 0) {
    throw ArgumentError('Peso, altura y edad deben ser positivos');
  }
  final base = 10 * weightKg + 6.25 * heightCm - 5 * ageYears;
  return sex == Sex.male ? base + 5 : base - 161;
}

/// Gasto diario estimado por fórmula: el punto de partida antes de tener
/// datos propios.
Recommendation<double> estimatedTdee({
  required double weightKg,
  required double heightCm,
  required int ageYears,
  required Sex sex,
  double activityFactor = defaultActivityFactor,
}) {
  final bmr = mifflinStJeorBmr(
    weightKg: weightKg,
    heightCm: heightCm,
    ageYears: ageYears,
    sex: sex,
  );
  final tdee = bmr * activityFactor;
  return Recommendation(
    tdee,
    Explanation(
      ruleId: 'nutrition.estimated_tdee',
      summary: 'Gasto estimado por fórmula: ${tdee.round()} kcal/día '
          '(basal ${bmr.round()} × actividad $activityFactor). Es solo un punto '
          'de partida: tras $tdeeWindowDays días registrando comida y peso, se '
          'reemplaza por tu gasto real medido.',
      inputs: {'bmr': bmr, 'factor_actividad': activityFactor},
      evidence: const [Sources.mifflin1990, Sources.engine],
    ),
  );
}

class IntakeDay {
  IntakeDay({required this.date, required this.kcal, required this.proteinG}) {
    if (kcal < 0) throw ArgumentError.value(kcal, 'kcal');
    if (proteinG < 0) throw ArgumentError.value(proteinG, 'proteinG');
  }

  final DateTime date;
  final double kcal;
  final double proteinG;
}

/// TDEE adaptativo: el "algoritmo que aprende".
///
/// Si comiste en promedio X kcal y tu peso subió Y kg al día, entonces tu
/// gasto real es X − Y × 7700. Cada semana nueva de datos corrige la
/// estimación anterior.
///
/// `null` si faltan días con comida registrada o pesajes.
Recommendation<double>? adaptiveTdee({
  required Iterable<IntakeDay> intake,
  required Iterable<WeightEntry> weights,
  required DateTime now,
  int windowDays = tdeeWindowDays,
}) {
  final from = now.subtract(Duration(days: windowDays));
  final logged = <DateTime, double>{};
  for (final day in intake) {
    if (day.date.isBefore(from) || day.date.isAfter(now)) continue;
    final key = DateTime(day.date.year, day.date.month, day.date.day);
    logged[key] = (logged[key] ?? 0) + day.kcal;
  }
  final coverage = logged.length / windowDays;
  if (coverage < minIntakeCoverage) return null;

  final slope = weightSlope(weights, from: from, to: now);
  if (slope == null) return null;

  final meanKcal = mean(logged.values);
  final storedKcalPerDay = slope.kgPerDay * kcalPerKgBodyMass;
  final tdee = meanKcal - storedKcalPerDay;

  return Recommendation(
    tdee,
    Explanation(
      ruleId: 'nutrition.adaptive_tdee',
      summary: 'Tu gasto real ≈ ${tdee.round()} kcal/día: comiste en promedio '
          '${meanKcal.round()} kcal y tu peso cambió '
          '${(slope.kgPerDay * 7 * 1000).round()} g/semana en los últimos '
          '$windowDays días.',
      inputs: {
        'kcal_promedio': meanKcal,
        'dias_registrados': logged.length,
        'pesajes': slope.weighIns,
        'kg_por_dia': slope.kgPerDay,
      },
      evidence: const [Sources.hall2008, Sources.engine],
    ),
  );
}

class CalorieTarget {
  const CalorieTarget({
    required this.kcal,
    required this.proteinMinG,
    required this.proteinMaxG,
  });

  final int kcal;
  final int proteinMinG;
  final int proteinMaxG;
}

Recommendation<CalorieTarget> calorieTarget({
  required double tdee,
  required double bodyweightKg,
  double weeklyGainPct = defaultTargetGainPct,
}) {
  final gainKgPerWeek = bodyweightKg * weeklyGainPct / 100;
  final surplus = gainKgPerWeek * kcalPerKgBodyMass / 7;
  final kcal = ((tdee + surplus) / 10).round() * 10;
  final proteinMin = (bodyweightKg * proteinMinGPerKg).round();
  final proteinMax = (bodyweightKg * proteinMaxGPerKg).round();

  return Recommendation(
    CalorieTarget(kcal: kcal, proteinMinG: proteinMin, proteinMaxG: proteinMax),
    Explanation(
      ruleId: 'nutrition.calorie_target',
      summary: 'Come ≈ $kcal kcal/día (gasto ${tdee.round()} + superávit '
          '${surplus.round()}) para subir ≈ ${(gainKgPerWeek * 1000).round()} '
          'g/semana, y $proteinMin–$proteinMax g de proteína.',
      inputs: {
        'tdee': tdee,
        'superavit_kcal': surplus,
        'objetivo_pct_semanal': weeklyGainPct,
      },
      evidence: const [Sources.iraki2019, Sources.morton2018, Sources.hall2008],
    ),
  );
}

/// Un ajuste se redondea a 50 kcal: más fino es ruido para quien cuenta a ojo.
const int calorieStepKcal = 50;

/// Tope por ajuste: cambios pequeños y revisados cada 2 semanas, en vez de un
/// salto grande que se pasa de largo (suposición del motor).
const int maxCalorieAdjustmentKcal = 300;

/// Cuántas kcal/día más (o menos) comer para pasar del ritmo real
/// [weeklyPct] al objetivo [targetPct]. Solo cuando el ritmo está fuera del
/// rango (0,25–0,5 %/sem); dentro del rango devuelve 0.
///
/// Diferencia de ritmo (kg/sem) × 7700 kcal/kg ÷ 7 días (Hall 2008).
Recommendation<int> calorieAdjustment({
  required double weeklyPct,
  required double targetPct,
  required double bodyweightKg,
}) {
  final status = assessGainRate(weeklyPct).value;
  final inputs = {'pct_real': weeklyPct, 'pct_objetivo': targetPct, 'peso_kg': bodyweightKg};
  if (status == GainRateStatus.onTarget) {
    return Recommendation(
      0,
      Explanation(
        ruleId: 'nutrition.adjust_none',
        summary: 'Tu ritmo de subida está en rango: no cambies las calorías.',
        inputs: inputs,
        evidence: const [Sources.iraki2019],
      ),
    );
  }
  final gapKgPerWeek = (targetPct - weeklyPct) / 100 * bodyweightKg;
  final raw = gapKgPerWeek * kcalPerKgBodyMass / 7;
  final stepped = (raw / calorieStepKcal).round() * calorieStepKcal;
  final kcal = stepped.clamp(-maxCalorieAdjustmentKcal, maxCalorieAdjustmentKcal);
  final more = kcal > 0;
  return Recommendation(
    kcal,
    Explanation(
      ruleId: more ? 'nutrition.adjust_up' : 'nutrition.adjust_down',
      summary: more
          ? 'Subes ${weeklyPct.toStringAsFixed(2)} %/sem y buscas ${targetPct.toStringAsFixed(2)} %. '
              'Come unas $kcal kcal más al día durante 2 semanas y vuelve a mirar el ritmo.'
          : 'Subes ${weeklyPct.toStringAsFixed(2)} %/sem, más rápido que ${targetPct.toStringAsFixed(2)} %. '
              'Come unas ${-kcal} kcal menos al día durante 2 semanas: así ganas menos grasa.',
      inputs: {...inputs, 'kcal_sin_tope': raw},
      evidence: const [Sources.hall2008, Sources.iraki2019, Sources.engine],
    ),
  );
}
