/// Pequeñas funciones estadísticas que usan varias reglas.
library;

/// Días (con decimales) entre dos instantes.
double daysBetween(DateTime from, DateTime to) =>
    to.difference(from).inMinutes / (60 * 24);

double mean(Iterable<double> values) {
  if (values.isEmpty) throw ArgumentError('mean() de una lista vacía');
  return values.reduce((a, b) => a + b) / values.length;
}

/// Pendiente de la recta de mínimos cuadrados que mejor ajusta los puntos
/// (x, y). Usar la pendiente de muchos puntos, y no la resta entre el primero
/// y el último, hace que un dato raro (p. ej. un día con mucha retención de
/// agua) pese poco.
///
/// Devuelve `null` si hay menos de 2 puntos o todas las x son iguales.
double? leastSquaresSlope(List<double> xs, List<double> ys) {
  if (xs.length != ys.length) {
    throw ArgumentError('xs e ys deben tener la misma longitud');
  }
  if (xs.length < 2) return null;
  final meanX = mean(xs);
  final meanY = mean(ys);
  var covariance = 0.0;
  var varianceX = 0.0;
  for (var i = 0; i < xs.length; i++) {
    final dx = xs[i] - meanX;
    covariance += dx * (ys[i] - meanY);
    varianceX += dx * dx;
  }
  if (varianceX == 0) return null;
  return covariance / varianceX;
}
