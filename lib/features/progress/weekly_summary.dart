import '../../app/format.dart';
import '../../data/plan_repository.dart' show dayKey;
import '../../engine/engine.dart';

/// Resumen de una semana (lunes a domingo): lo que hiciste y lo que viene.
/// Es una función pura sobre datos ya cargados, así se prueba sin base.
class WeeklySummary {
  const WeeklySummary({
    required this.monday,
    required this.plannedDays,
    required this.doneDays,
    required this.hardSets,
    required this.records,
    required this.weightChangeKg,
  });

  final DateTime monday;

  /// Días de entrenamiento previstos (0 sin plan) y días entrenados.
  final int plannedDays;
  final int doneDays;
  final double hardSets;

  /// Series récord de la semana (sin contar primeras series de un ejercicio).
  final int records;

  /// Cambio de la tendencia de peso en la semana, o null sin datos.
  final double? weightChangeKg;

  DateTime get sunday => DateTime(monday.year, monday.month, monday.day + 6);
  String get label => '${shortDate(monday)} – ${shortDate(sunday)}';
}

WeeklySummary buildWeeklySummary({
  required DateTime monday,
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  required Set<int> weekdays,
  required List<TrendPoint> trend,
}) {
  final next = DateTime(monday.year, monday.month, monday.day + 7);
  bool inWeek(DateTime d) => !d.isBefore(monday) && d.isBefore(next);

  final sets = [for (final s in history) if (!s.isWarmup) s];
  final week = [for (final s in sets) if (inWeek(s.performedAt)) s];

  var records = 0;
  for (final s in week) {
    final earlier = [for (final e in sets) if (e.exerciseId == s.exerciseId && e.performedAt.isBefore(s.performedAt)) e];
    if (earlier.isNotEmpty && isPersonalRecord(s, earlier).value) records++;
  }

  final volume = hardSetsPerMuscle(
    sets: [for (final s in week) if (exercises.containsKey(s.exerciseId)) s],
    exercises: exercises,
    from: monday,
    to: next,
  );

  // Tendencia: último punto antes del lunes frente al último de la semana.
  TrendPoint? before, end;
  for (final p in trend) {
    if (p.day.isBefore(monday)) before = p;
    if (inWeek(p.day)) end = p;
  }

  return WeeklySummary(
    monday: monday,
    plannedDays: weekdays.length,
    doneDays: {for (final s in week) dayKey(s.performedAt)}.length,
    hardSets: volume.values.fold(0.0, (a, v) => a + v),
    records: records,
    weightChangeKg: before == null || end == null ? null : end.trendKg - before.trendKg,
  );
}
