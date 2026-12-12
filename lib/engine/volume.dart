/// Volumen semanal: cuántas series "duras" recibe cada músculo.
/// Fundamento: docs/science/motor-v1.md#volumen
library;

import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';

/// Una serie cuenta como dura si terminó a 4 o menos repeticiones del fallo.
/// Más lejos del fallo, el estímulo de hipertrofia cae (Refalo 2023).
const int hardSetMaxRir = 4;

/// Un músculo secundario (p. ej. el tríceps en el press) recibe media serie.
const double secondaryMuscleWeight = 0.5;

/// Rango semanal de series duras por músculo con mejor respaldo para
/// hipertrofia (Schoenfeld 2017; Baz-Valle 2022).
const double weeklySetsMin = 10;
const double weeklySetsMax = 20;

/// Series duras por músculo entre [from] (incluido) y [to] (excluido).
/// Las series sin RIR registrado se cuentan como duras.
Map<Muscle, double> hardSetsPerMuscle({
  required Iterable<WorkSet> sets,
  required Map<String, ExerciseProfile> exercises,
  required DateTime from,
  required DateTime to,
}) {
  final result = <Muscle, double>{};
  for (final s in sets) {
    if (s.isWarmup || s.reps == 0) continue;
    if (s.performedAt.isBefore(from) || !s.performedAt.isBefore(to)) continue;
    if ((s.rir ?? 0) > hardSetMaxRir) continue;

    final exercise = exercises[s.exerciseId];
    if (exercise == null) {
      throw ArgumentError('Ejercicio sin perfil: ${s.exerciseId}');
    }
    for (final m in exercise.primary) {
      result[m] = (result[m] ?? 0) + 1;
    }
    for (final m in exercise.secondary) {
      result[m] = (result[m] ?? 0) + secondaryMuscleWeight;
    }
  }
  return result;
}

enum VolumeStatus { belowRange, inRange, aboveRange }

/// Compara las series de [muscle] con su rango: por defecto el general
/// (10–20); con prioridades, el de su prioridad ([min]–[max]).
Recommendation<VolumeStatus> assessWeeklyVolume(
  Muscle muscle,
  double hardSets, {
  double min = weeklySetsMin,
  double max = weeklySetsMax,
}) {
  final sets = hardSets.toStringAsFixed(hardSets % 1 == 0 ? 0 : 1);
  final range = max.isInfinite ? '≥${min.toInt()}' : '${min.toInt()}–${max.toInt()}';
  final inputs = <String, Object>{'series_duras': hardSets, 'rango': range};
  const evidence = [
    Sources.schoenfeld2017Volume,
    Sources.bazValle2022,
    Sources.pelland2024,
  ];

  if (hardSets < min) {
    return Recommendation(
      VolumeStatus.belowRange,
      Explanation(
        ruleId: 'volume.below_range',
        summary: '${muscle.label}: $sets series duras esta semana, por debajo '
            'de $range. Agregar series aquí probablemente acelere tu progreso.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  if (hardSets > max) {
    return Recommendation(
      VolumeStatus.aboveRange,
      Explanation(
        ruleId: 'volume.above_range',
        summary: '${muscle.label}: $sets series duras, por encima de $range. '
            'Más volumen da cada vez menos beneficio y cuesta más recuperarse; '
            'vigila que tu rendimiento no caiga.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  return Recommendation(
    VolumeStatus.inRange,
    Explanation(
      ruleId: 'volume.in_range',
      summary: '${muscle.label}: $sets series duras, dentro de $range.',
      inputs: inputs,
      evidence: evidence,
    ),
  );
}
