/// Consejos durante la serie a partir de las métricas de cada repetición.
/// Dart puro, como el resto de `lib/vision/`.
library;

import '../library/exercise.dart';
import 'rep_analyzer.dart';

/// Bajada mínima para considerarla controlada (1 s). Práctica habitual de
/// entrenadores: una excéntrica controlada de ~2 s; por debajo de 1 s suele
/// ser dejarse caer. SUPOSICIÓN DEL MOTOR.
const minEccentric = Duration(milliseconds: 1000);

/// Aviso si la fase excéntrica (la de ceder) fue demasiado rápida.
String? tempoAdvice(RepMetrics rep, ConcentricPhase concentric) {
  final eccentric = concentric == ConcentricPhase.toTurn ? rep.toRest : rep.toTurn;
  if (eccentric >= minEccentric) return null;
  final s = (eccentric.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',');
  return 'Bajaste en $s s: controla la bajada (unos 2 s).';
}

/// Fracción del recorrido objetivo que alcanzó la repetición (1 = completo).
double romFraction(RepMetrics rep, RepSignal signal) =>
    rep.romDeg / (signal.restDeg - signal.turnDeg).abs();
