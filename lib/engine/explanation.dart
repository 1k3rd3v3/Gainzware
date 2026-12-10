import 'evidence.dart';

/// Por qué el motor tomó una decisión. La UI muestra esto tal cual: es lo que
/// convierte al motor en algo que puedes entender y cuestionar, no una caja
/// negra.
class Explanation {
  const Explanation({
    required this.ruleId,
    required this.summary,
    this.inputs = const {},
    this.evidence = const [],
  });

  /// Identificador estable de la regla, p. ej. `progression.increase_load`.
  /// Sirve para tests y para documentar la regla en `docs/science/`.
  final String ruleId;

  /// Frase en español, lista para mostrar al usuario.
  final String summary;

  /// Los datos concretos que usó la regla (para que puedas comprobarla).
  final Map<String, Object> inputs;

  final List<Evidence> evidence;
}

/// Un valor decidido por el motor junto con su explicación.
class Recommendation<T> {
  const Recommendation(this.value, this.why);

  final T value;
  final Explanation why;
}
