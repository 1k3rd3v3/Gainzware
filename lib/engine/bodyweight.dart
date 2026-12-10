/// Peso corporal: tendencia suavizada y ritmo de cambio semanal.
/// Fundamento: docs/science/motor-v1.md#peso
library;

import 'dart:collection';

import 'evidence.dart';
import 'explanation.dart';
import 'stats.dart';

/// Cuánto se mueve la tendencia con cada pesaje nuevo (10 %). El peso diario
/// varía ±1 kg por agua y comida; la tendencia filtra ese ruido.
const double weightTrendAlpha = 0.1;

const int rateWindowDays = 14;
const int minWeighInsForRate = 8;

/// Ritmo de ganancia recomendado en volumen: 0.25–0.5 % del peso por semana
/// (Iraki 2019). Más rápido, una parte creciente de lo ganado es grasa.
const double targetGainRateMinPct = 0.25;
const double targetGainRateMaxPct = 0.5;

class WeightEntry {
  WeightEntry({required this.date, required this.kg}) {
    if (kg <= 0 || kg > 400) throw ArgumentError.value(kg, 'kg');
  }

  final DateTime date;
  final double kg;
}

class TrendPoint {
  const TrendPoint({required this.day, required this.rawKg, required this.trendKg});

  final DateTime day;
  final double rawKg;
  final double trendKg;
}

/// Media móvil exponencial por día (si te pesas varias veces el mismo día,
/// se promedia). Es lo que la UI dibuja como "tu peso real".
List<TrendPoint> weightTrend(
  Iterable<WeightEntry> entries, {
  double alpha = weightTrendAlpha,
}) {
  final byDay = SplayTreeMap<DateTime, List<double>>();
  for (final e in entries) {
    final day = DateTime(e.date.year, e.date.month, e.date.day);
    (byDay[day] ??= []).add(e.kg);
  }
  final points = <TrendPoint>[];
  double? trend;
  for (final MapEntry(key: day, value: kgs) in byDay.entries) {
    final raw = mean(kgs);
    final t = trend == null ? raw : trend + alpha * (raw - trend);
    trend = t;
    points.add(TrendPoint(day: day, rawKg: raw, trendKg: t));
  }
  return points;
}

/// Pendiente del peso (kg/día) en una ventana, por mínimos cuadrados.
/// `null` si hay menos de [minWeighInsForRate] pesajes.
({double kgPerDay, int weighIns, double meanKg})? weightSlope(
  Iterable<WeightEntry> entries, {
  required DateTime from,
  required DateTime to,
}) {
  final inWindow = entries
      .where((e) => !e.date.isBefore(from) && !e.date.isAfter(to))
      .toList();
  if (inWindow.length < minWeighInsForRate) return null;
  final xs = inWindow.map((e) => daysBetween(from, e.date)).toList();
  final ys = inWindow.map((e) => e.kg).toList();
  final slope = leastSquaresSlope(xs, ys);
  if (slope == null) return null;
  return (kgPerDay: slope, weighIns: inWindow.length, meanKg: mean(ys));
}

/// Cambio de peso semanal en % del peso corporal.
Recommendation<double>? weeklyWeightChangePct({
  required Iterable<WeightEntry> entries,
  required DateTime now,
  int windowDays = rateWindowDays,
}) {
  final slope = weightSlope(
    entries,
    from: now.subtract(Duration(days: windowDays)),
    to: now,
  );
  if (slope == null) return null;
  final pct = slope.kgPerDay * 7 / slope.meanKg * 100;
  final gramsPerWeek = (slope.kgPerDay * 7 * 1000).round();
  return Recommendation(
    pct,
    Explanation(
      ruleId: 'bodyweight.weekly_rate',
      summary: 'Tu peso cambia ${pct.toStringAsFixed(2)} % por semana '
          '(≈ $gramsPerWeek g/semana), calculado con ${slope.weighIns} pesajes '
          'de los últimos $windowDays días.',
      inputs: {
        'pesajes': slope.weighIns,
        'ventana_dias': windowDays,
        'kg_por_dia': slope.kgPerDay,
      },
      evidence: const [Sources.weightTrendSmoothing],
    ),
  );
}

enum GainRateStatus { tooSlow, onTarget, tooFast }

Recommendation<GainRateStatus> assessGainRate(double weeklyPct) {
  final pct = weeklyPct.toStringAsFixed(2);
  const range = '$targetGainRateMinPct–$targetGainRateMaxPct %';
  final inputs = <String, Object>{'pct_semanal': weeklyPct, 'objetivo': range};
  if (weeklyPct < targetGainRateMinPct) {
    return Recommendation(
      GainRateStatus.tooSlow,
      Explanation(
        ruleId: 'bodyweight.gain_too_slow',
        summary: 'Subes $pct % por semana, por debajo de $range. Sin superávit '
            'calórico casi no se gana músculo: probablemente necesitas comer más.',
        inputs: inputs,
        evidence: const [Sources.iraki2019],
      ),
    );
  }
  if (weeklyPct > targetGainRateMaxPct) {
    return Recommendation(
      GainRateStatus.tooFast,
      Explanation(
        ruleId: 'bodyweight.gain_too_fast',
        summary: 'Subes $pct % por semana, por encima de $range. Una parte '
            'creciente de lo que ganas será grasa; reduce un poco las calorías.',
        inputs: inputs,
        evidence: const [Sources.iraki2019],
      ),
    );
  }
  return Recommendation(
    GainRateStatus.onTarget,
    Explanation(
      ruleId: 'bodyweight.gain_on_target',
      summary: 'Subes $pct % por semana: dentro del ritmo ideal ($range).',
      inputs: inputs,
      evidence: const [Sources.iraki2019],
    ),
  );
}
