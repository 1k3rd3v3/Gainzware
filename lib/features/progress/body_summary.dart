import '../../app/format.dart';
import '../../app/services.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';

/// Peso, comida y objetivo calórico de un momento dado. Lo usan Hoy y
/// Progreso; se calcula a partir de la base, sin estado propio.
class BodySummary {
  const BodySummary({
    required this.profile,
    required this.weights,
    required this.intake,
    required this.trend,
    required this.rate,
    required this.kcalToday,
    required this.proteinToday,
    required this.todayIntake,
    required this.target,
    required this.adjustment,
  });

  final AthleteProfile? profile;
  final List<WeightEntry> weights;
  final List<IntakeDay> intake;
  final List<TrendPoint> trend;

  /// Cambio semanal de peso en %, o null si aún no hay datos suficientes.
  final Recommendation<double>? rate;
  final double kcalToday;
  final double proteinToday;
  final List<IntakeDay> todayIntake;
  final Recommendation<CalorieTarget>? target;

  /// Ajuste sugerido de kcal/día por tu ritmo real (null sin datos; valor
  /// 0 si el ritmo ya está en rango).
  final Recommendation<int>? adjustment;

  double? get trendKg => trend.isEmpty ? null : trend.last.trendKg;

  /// Últimos puntos de la tendencia, para la gráfica.
  List<double> recentTrend([int n = 30]) =>
      [for (final p in trend.skip(trend.length > n ? trend.length - n : 0)) p.trendKg];

  static Future<BodySummary> load(AppServices s, {DateTime? at}) async {
    final now = at ?? DateTime.now();
    final since = now.subtract(const Duration(days: 60));
    final weights = await s.body.weights(since: since);
    final intake = await s.body.intake(since: since);
    final profile = await s.profiles.load();
    final trend = weightTrend(weights);
    final rate = weeklyWeightChangePct(entries: weights, now: now);
    final today = startOfDay(now);
    final todayIntake = [for (final i in intake) if (!i.date.isBefore(today)) i];
    return BodySummary(
      profile: profile,
      weights: weights,
      intake: intake,
      trend: trend,
      rate: rate,
      kcalToday: todayIntake.fold(0, (a, i) => a + i.kcal),
      proteinToday: todayIntake.fold(0, (a, i) => a + i.proteinG),
      todayIntake: todayIntake,
      target: _calorieTarget(profile, trend, intake, weights, now),
      adjustment: rate == null || trend.isEmpty
          ? null
          : calorieAdjustment(
              weeklyPct: rate.value,
              targetPct: profile?.targetGainPct ?? defaultTargetGainPct,
              bodyweightKg: trend.last.trendKg,
            ),
    );
  }

  /// Usa el gasto medido con tus datos si ya hay suficientes; si no, el
  /// estimado por fórmula. La explicación dice cuál de los dos es.
  static Recommendation<CalorieTarget>? _calorieTarget(
    AthleteProfile? profile,
    List<TrendPoint> trend,
    List<IntakeDay> intake,
    List<WeightEntry> weights,
    DateTime now,
  ) {
    if (profile == null || trend.isEmpty) return null;
    final bodyweight = trend.last.trendKg;
    final measured = adaptiveTdee(intake: intake, weights: weights, now: now);
    final tdee = measured ??
        estimatedTdee(
          weightKg: bodyweight,
          heightCm: profile.heightCm,
          ageYears: profile.ageOn(now),
          sex: profile.sex,
        );
    final target = calorieTarget(
      tdee: tdee.value,
      bodyweightKg: bodyweight,
      weeklyGainPct: profile.targetGainPct,
    );
    return Recommendation(
      target.value,
      Explanation(
        ruleId: target.why.ruleId,
        summary: '${target.why.summary}\n\n${tdee.why.summary}',
        inputs: {...tdee.why.inputs, ...target.why.inputs},
        evidence: [...tdee.why.evidence, ...target.why.evidence],
      ),
    );
  }
}
