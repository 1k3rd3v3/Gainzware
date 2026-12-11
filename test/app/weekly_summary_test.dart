import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';
import 'package:gainzware/features/progress/weekly_summary.dart';

void main() {
  final monday = DateTime(2026, 12, 7);
  final exercises = {
    'db_curl': ExerciseProfile(id: 'db_curl', primary: {Muscle.biceps}, isCompound: false),
  };

  WorkSet w(DateTime at, double kg, int reps) => WorkSet(
        sessionId: '${at.day}',
        exerciseId: 'db_curl',
        loadKg: kg,
        reps: reps,
        performedAt: at,
      );

  test('cuenta días, series y récords de la semana, no de otras', () {
    final history = [
      w(DateTime(2026, 12, 1, 18), 8, 10), // semana anterior: marca de partida
      w(DateTime(2026, 12, 7, 18), 8, 11), // récord
      w(DateTime(2026, 12, 7, 18, 5), 8, 9), // no
      w(DateTime(2026, 12, 9, 18), 9, 10), // récord
      w(DateTime(2026, 12, 14, 18), 10, 10), // semana siguiente
    ];
    final s = buildWeeklySummary(
      monday: monday,
      history: history,
      exercises: exercises,
      weekdays: {1, 3, 5},
      trend: const [],
    );
    expect(s.plannedDays, 3);
    expect(s.doneDays, 2);
    expect(s.hardSets, 3);
    expect(s.records, 2);
    expect(s.weightChangeKg, isNull);
    expect(s.label, '7 dic – 13 dic');
  });

  test('el cambio de peso compara la tendencia antes del lunes con el final de la semana', () {
    final trend = [
      TrendPoint(day: DateTime(2026, 12, 6), rawKg: 60, trendKg: 60),
      TrendPoint(day: DateTime(2026, 12, 9), rawKg: 60.5, trendKg: 60.1),
      TrendPoint(day: DateTime(2026, 12, 13), rawKg: 60.6, trendKg: 60.25),
    ];
    final s = buildWeeklySummary(monday: monday, history: const [], exercises: exercises, weekdays: const {}, trend: trend);
    expect(s.weightChangeKg, closeTo(0.25, 1e-9));
    expect(s.plannedDays, 0);
  });
}
