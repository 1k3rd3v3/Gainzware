/// La biblioteca completa: valida que las fichas sean coherentes entre sí.
library;

import 'package:yaml/yaml.dart';

import '../engine/engine.dart' as engine;
import 'exercise.dart';

class ExerciseLibrary {
  ExerciseLibrary(Iterable<Exercise> exercises) : byId = _index(exercises);

  final Map<String, Exercise> byId;

  static Map<String, Exercise> _index(Iterable<Exercise> exercises) {
    final byId = <String, Exercise>{};
    for (final e in exercises) {
      if (byId.containsKey(e.id)) {
        throw LibraryFormatException('id repetido: ${e.id}');
      }
      byId[e.id] = e;
    }
    // Las variantes deben apuntar a ejercicios que existen.
    for (final e in byId.values) {
      for (final ref in [...e.harder, ...e.easier]) {
        if (ref == e.id) {
          throw LibraryFormatException('${e.id}: se referencia a sí mismo');
        }
        if (!byId.containsKey(ref)) {
          throw LibraryFormatException('${e.id}: la variante "$ref" no existe');
        }
      }
    }
    return Map.unmodifiable(byId);
  }

  static Exercise parseYaml(String text, {required String source}) {
    final Object? data;
    try {
      data = loadYaml(text, sourceUrl: Uri.file(source));
    } on YamlException catch (e) {
      throw LibraryFormatException('$source: YAML inválido: ${e.message}');
    }
    return Exercise.fromMap(data, source: source);
  }

  Iterable<Exercise> get all => byId.values;

  List<Exercise> availableWith(Set<Equipment> owned) =>
      [for (final e in all) if (e.availableWith(owned)) e];

  /// Ejercicios donde [muscle] es principal.
  List<Exercise> forMuscle(engine.Muscle muscle) =>
      [for (final e in all) if (e.primary.contains(muscle)) e];

  /// Perfiles para el motor (volumen semanal, e1RM...).
  Map<String, engine.ExerciseProfile> get profiles =>
      {for (final e in all) e.id: e.toProfile()};
}
