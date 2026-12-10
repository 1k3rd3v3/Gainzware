import 'dart:math' as math;

/// Filtro "1€" (Casiez, Roussel y Vogel, CHI 2012): suaviza mucho cuando la
/// señal está quieta (quita el temblor del modelo de pose) y poco cuando se
/// mueve rápido (no agrega retraso en plena repetición).
///
/// Parámetros iniciales provisionales para ángulos en grados; se ajustan con
/// los videos anotados.
class OneEuroFilter {
  OneEuroFilter({this.minCutoffHz = 1.0, this.beta = 0.007, this.derivativeCutoffHz = 1.0});

  /// Suavizado en reposo: más bajo = más suave, pero más retraso.
  final double minCutoffHz;

  /// Cuánto se relaja el suavizado con la velocidad.
  final double beta;
  final double derivativeCutoffHz;

  double? _value;
  double _derivative = 0;
  double? _lastSeconds;

  double filter(double value, double seconds) {
    final last = _lastSeconds;
    final previous = _value;
    if (last == null || previous == null) {
      _value = value;
      _lastSeconds = seconds;
      return value;
    }
    final dt = seconds - last;
    if (dt <= 0) return previous;

    final rawDerivative = (value - previous) / dt;
    final aD = _alpha(dt, derivativeCutoffHz);
    _derivative = aD * rawDerivative + (1 - aD) * _derivative;

    final cutoff = minCutoffHz + beta * _derivative.abs();
    final a = _alpha(dt, cutoff);
    final filtered = a * value + (1 - a) * previous;
    _value = filtered;
    _lastSeconds = seconds;
    return filtered;
  }

  static double _alpha(double dt, double cutoffHz) {
    final tau = 1 / (2 * math.pi * cutoffHz);
    return 1 / (1 + tau / dt);
  }
}
