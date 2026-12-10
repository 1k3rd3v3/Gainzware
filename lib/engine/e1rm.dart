/// 1RM estimado (e1RM): cuánto podrías levantar a una repetición, calculado
/// sin tener que probarlo (probarlo es lento, cansado y arriesgado).
/// Fundamento: docs/science/motor-v1.md#e1rm
library;

import 'dart:math' as math;

import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';
import 'stats.dart';

/// Por encima de ~10 repeticiones al fallo, las fórmulas de 1RM pierden
/// precisión rápidamente (Reynolds 2006), así que esas series no se usan.
const int maxRepsToFailureForE1rm = 10;

/// Una sesión de hace 14 días pesa la mitad que una de hoy.
const double e1rmHalfLifeDays = 14;

/// Solo se miran las últimas 6 semanas: la fuerza cambia.
const int e1rmWindowDays = 42;

class E1rmEstimate {
  const E1rmEstimate({required this.kg, required this.isLowerBound});

  final double kg;

  /// `true` si alguna serie usada no tenía RIR registrado. En ese caso se
  /// asumió RIR 0 (fallo), así que tu 1RM real puede ser mayor.
  final bool isLowerBound;
}

/// Fórmula de Epley: 1RM = carga × (1 + repsAlFallo / 30).
/// Con 1 repetición al fallo, el 1RM es la propia carga.
double epley(double loadKg, num repsToFailure) {
  if (loadKg <= 0) throw ArgumentError.value(loadKg, 'loadKg');
  if (repsToFailure < 1) throw ArgumentError.value(repsToFailure, 'repsToFailure');
  if (repsToFailure == 1) return loadKg;
  return loadKg * (1 + repsToFailure / 30);
}

/// Epley al revés: cuántas repeticiones hasta el fallo podrías hacer con
/// [loadKg] si tu 1RM es [e1rmKg].
double repsToFailureAt({required double e1rmKg, required double loadKg}) {
  if (e1rmKg <= 0) throw ArgumentError.value(e1rmKg, 'e1rmKg');
  if (loadKg <= 0) throw ArgumentError.value(loadKg, 'loadKg');
  return math.max(0, 30 * (e1rmKg / loadKg - 1));
}

/// e1RM de una sola serie, o `null` si la serie no sirve para estimarlo.
/// Repeticiones al fallo = reps hechas + RIR.
E1rmEstimate? estimateFromSet(WorkSet set) {
  if (set.isWarmup || set.reps == 0 || set.loadKg <= 0) return null;
  final repsToFailure = set.reps + (set.rir ?? 0);
  if (repsToFailure > maxRepsToFailureForE1rm) return null;
  return E1rmEstimate(
    kg: epley(set.loadKg, repsToFailure),
    isLowerBound: set.rir == null,
  );
}

/// e1RM actual de un ejercicio multiarticular: promedio de la mejor serie de
/// cada sesión reciente, donde las sesiones nuevas pesan más.
///
/// Devuelve `null` si el ejercicio es de aislamiento o no hay series válidas.
Recommendation<E1rmEstimate>? currentE1rm({
  required ExerciseProfile exercise,
  required Iterable<WorkSet> history,
  required DateTime now,
}) {
  if (!exercise.isCompound) return null;

  final windowStart = now.subtract(const Duration(days: e1rmWindowDays));
  final relevant = history.where((s) =>
      s.exerciseId == exercise.id &&
      !s.isWarmup &&
      !s.performedAt.isBefore(windowStart) &&
      !s.performedAt.isAfter(now));

  var weightedSum = 0.0;
  var weightTotal = 0.0;
  var sessionsUsed = 0;
  var excludedSets = 0;
  var anyLowerBound = false;

  for (final session in groupBySession(relevant)) {
    E1rmEstimate? best;
    DateTime? bestAt;
    for (final s in session) {
      final estimate = estimateFromSet(s);
      if (estimate == null) {
        excludedSets++;
      } else if (best == null || estimate.kg > best.kg) {
        best = estimate;
        bestAt = s.performedAt;
      }
    }
    if (best == null || bestAt == null) continue;

    final ageDays = daysBetween(bestAt, now);
    final weight = math.pow(0.5, ageDays / e1rmHalfLifeDays).toDouble();
    weightedSum += best.kg * weight;
    weightTotal += weight;
    sessionsUsed++;
    anyLowerBound |= best.isLowerBound;
  }

  if (sessionsUsed == 0) return null;
  final kg = weightedSum / weightTotal;

  final summary = StringBuffer(
    'e1RM ≈ ${kg.toStringAsFixed(1)} kg: promedio de la mejor serie de '
    '$sessionsUsed sesión(es) de los últimos $e1rmWindowDays días; las '
    'recientes pesan más.',
  );
  if (excludedSets > 0) {
    summary.write(
      ' Se descartaron $excludedSets serie(s) con más de '
      '$maxRepsToFailureForE1rm reps al fallo: ahí la fórmula pierde precisión.',
    );
  }
  if (anyLowerBound) {
    summary.write(
      ' Algunas series no tienen RIR: se asumió fallo, así que tu 1RM real '
      'puede ser mayor.',
    );
  }

  return Recommendation(
    E1rmEstimate(kg: kg, isLowerBound: anyLowerBound),
    Explanation(
      ruleId: 'e1rm.weighted_recent_sessions',
      summary: summary.toString(),
      inputs: {
        'sesiones_usadas': sessionsUsed,
        'series_descartadas': excludedSets,
        'ventana_dias': e1rmWindowDays,
        'vida_media_dias': e1rmHalfLifeDays,
      },
      evidence: const [Sources.epley1985, Sources.reynolds2006, Sources.zourdos2016],
    ),
  );
}
