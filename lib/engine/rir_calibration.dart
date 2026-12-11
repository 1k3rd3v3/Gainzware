/// Calibración personal del RIR. Fundamento: docs/science/motor-v1.md,
/// "Calibración del RIR".
///
/// Idea: una serie hasta el fallo (RIR 0) dice la verdad sobre tu fuerza de
/// esos días. Con ella se predice cuántas repeticiones al fallo tenías en
/// tus otras series y se compara con lo que anotaste (reps + RIR). La
/// diferencia media es tu sesgo: positivo = crees que te quedan más
/// repeticiones de las que te quedan.
library;

import 'e1rm.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';

/// Pares necesarios antes de decir nada: con menos, el ruido domina.
const int rirCalibrationMinPairs = 5;

/// Solo series recientes: tu percepción mejora con la práctica.
const int rirCalibrationWindowDays = 42;

/// La serie al fallo debe estar a ≤7 días: la fuerza cambia poco en una semana.
const int rirCalibrationPairDays = 7;

/// Por debajo de ±0,5 repeticiones se considera preciso (la escala es entera).
const double rirAccurateWithin = 0.5;

class RirBias {
  const RirBias({required this.reps, required this.pairs});

  /// Media de (reps + RIR anotado) − (reps al fallo predichas).
  final double reps;
  final int pairs;

  bool get isAccurate => reps.abs() < rirAccurateWithin;
}

/// Sesgo de tu RIR, o null si aún no hay suficientes pares.
Recommendation<RirBias>? rirCalibration({required Iterable<WorkSet> history, required DateTime now}) {
  final from = now.subtract(const Duration(days: rirCalibrationWindowDays));
  final sets = [
    for (final s in history)
      if (!s.isWarmup && s.loadKg > 0 && s.rir != null && !s.performedAt.isBefore(from)) s,
  ];
  final failures = [
    for (final s in sets)
      if (s.rir == 0 && s.reps > 0 && s.reps <= maxRepsToFailureForE1rm) s,
  ];
  final errors = <double>[];
  for (final s in sets) {
    if (s.rir == 0) continue;
    WorkSet? anchor;
    for (final f in failures) {
      if (f.exerciseId != s.exerciseId) continue;
      final gap = f.performedAt.difference(s.performedAt).inHours.abs();
      if (gap > rirCalibrationPairDays * 24) continue;
      final best = anchor;
      if (best == null || gap < best.performedAt.difference(s.performedAt).inHours.abs()) anchor = f;
    }
    if (anchor == null) continue;
    final predicted = repsToFailureAt(e1rmKg: epley(anchor.loadKg, anchor.reps), loadKg: s.loadKg);
    // Fuera de 1–15 la fórmula de Epley ya no es fiable.
    if (predicted < 1 || predicted > 15) continue;
    errors.add(s.reps + s.rir! - predicted);
  }
  if (errors.length < rirCalibrationMinPairs) return null;
  final bias = errors.reduce((a, b) => a + b) / errors.length;
  final result = RirBias(reps: bias, pairs: errors.length);
  final amount = bias.abs().toStringAsFixed(1).replaceAll('.', ',');
  return Recommendation(
    result,
    Explanation(
      ruleId: result.isAccurate
          ? 'rir.accurate'
          : bias > 0
              ? 'rir.overestimates'
              : 'rir.underestimates',
      summary: result.isAccurate
          ? 'Tu RIR es preciso: te equivocas menos de media repetición.'
          : bias > 0
              ? 'Sueles creer que te quedan más repeticiones de las reales: unas $amount de más. '
                  'Si anotas RIR 2, probablemente era RIR ${(2 - bias).clamp(0, 2).round()}.'
              : 'Te quedan más repeticiones de las que crees: unas $amount. '
                  'Puedes apretar un poco más cerca del fallo.',
      inputs: {'sesgo_reps': bias, 'pares': errors.length, 'ventana_dias': rirCalibrationWindowDays},
      evidence: const [Sources.zourdos2016, Sources.helms2016, Sources.engine],
    ),
  );
}


/// Cortes de pérdida de velocidad (%) → RIR estimado: <10 % = 4+, <20 % = 3,
/// <30 % = 2, <40 % = 1, más = 0. Margen ±1. SUPOSICIÓN DEL MOTOR sin
/// validar: el estudio de referencia usa velocidad lineal de la barra y aquí
/// se mide la velocidad angular de una articulación.
const velocityLossCutsPct = [10.0, 20.0, 30.0, 40.0];
const int velocityRirMargin = 1;

/// RIR estimado por la pérdida de velocidad de la serie. Nunca sustituye al
/// RIR que anotas: se muestra como estimación (CLAUDE.md, "El RPE es
/// subjetivo").
Recommendation<int> velocityRirEstimate(double lossPct) {
  var rir = 4;
  for (final cut in velocityLossCutsPct) {
    if (lossPct >= cut) rir--;
  }
  final shown = rir >= 4 ? '4 o más' : '$rir';
  return Recommendation(
    rir,
    Explanation(
      ruleId: 'vision.velocity_rir',
      summary: 'Tu última repetición fue un ${lossPct.round()} % más lenta que las primeras: '
          'RIR estimado $shown (±$velocityRirMargin). Es una estimación sin validar; '
          'anota el RIR que sientes.',
      inputs: {'perdida_velocidad_pct': lossPct},
      evidence: const [Sources.sanchezMedina2011, Sources.engine],
    ),
  );
}
