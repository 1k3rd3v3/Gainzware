/// Generador de rutinas: convierte una división (plantilla) en tus rutinas
/// reales, con tu equipo y tu nivel. Fundamento: docs/science/planificacion.md
///
/// Dart puro y determinista: los mismos datos dan siempre el mismo plan.
library;

import 'dart:math' as math;

import '../engine/engine.dart' as engine;
import 'exercise.dart';
import 'exercise_library.dart';
import 'split.dart';

class PlannedSlot {
  const PlannedSlot({
    required this.exercise,
    required this.sets,
    required this.targetRir,
    this.replaces,
    this.absorbs = const [],
  });

  final Exercise exercise;
  final int sets;
  final int targetRir;

  /// Ejercicio de la plantilla que no tienes con tu equipo y que este reemplaza.
  final Exercise? replaces;

  /// Ejercicios de la plantilla sin sustituto cuyas series se sumaron aquí.
  final List<Exercise> absorbs;

  engine.Prescription prescription({int rirShift = 0, double setFactor = 1}) =>
      engine.Prescription(
        exerciseId: exercise.id,
        repMin: exercise.repMin,
        repMax: exercise.repMax,
        targetRir: (targetRir + rirShift).clamp(0, 5),
        sets: math.max(1, (sets * setFactor).round()),
      );

  engine.PlannedExercise get planned =>
      engine.PlannedExercise(exerciseId: exercise.id, sets: sets);
}

class PlannedRoutine {
  const PlannedRoutine({required this.name, required this.slots, required this.skipped});

  final String name;
  final List<PlannedSlot> slots;

  /// Huecos de la plantilla sin ningún ejercicio posible con tu equipo.
  final List<Exercise> skipped;
}

/// Genera las rutinas de [split] para tu [owned] equipo y tu [level].
///
/// Reglas (en orden):
/// 1. Primero se colocan los ejercicios de la plantilla que puedes hacer.
/// 2. Después, cada ejercicio que no puedes hacer se cambia por el sustituto
///    con más en común: comparte músculo principal y, además, el patrón de
///    movimiento o el tipo (multiarticular o aislamiento). Nunca se repite
///    un ejercicio en el mismo día y se evita repetirlo en otro día.
/// 3. Si no hay sustituto digno, sus series se suman al ejercicio del mismo
///    patrón de ese día (sin pasar del máximo por ejercicio).
/// 4. Series = series de la plantilla × factor del nivel, entre 2 y 5.
/// 5. RIR = el del nivel según sea multiarticular o de aislamiento.
///
/// Hacerlo en dos pasadas evita el "efecto dominó": si un sustituto ocupara
/// el lugar de un ejercicio que sí tienes, ese tendría que sustituirse a su
/// vez, y así sucesivamente.
List<PlannedRoutine> generateRoutines({
  required TrainingSplit split,
  required ExerciseLibrary library,
  required Set<Equipment> owned,
  required engine.TrainingLevel level,
}) {
  final policy = engine.levelPolicies[level]!;
  final usedInPlan = <String>{};
  final routines = <PlannedRoutine>[];
  final candidates = library.availableWith(owned)..sort((a, b) => a.id.compareTo(b.id));

  int scaled(int templateSets) => (templateSets * policy.setFactor)
      .round()
      .clamp(engine.minSetsPerExercise, engine.maxSetsPerExercise);

  for (final day in split.days) {
    final originals = [for (final slot in day.slots) library.byId[slot.exerciseId]!];
    final chosen = List<Exercise?>.filled(originals.length, null);
    final sets = [for (final slot in day.slots) scaled(slot.sets)];
    final absorbs = List.generate(originals.length, (_) => <Exercise>[]);
    final usedInDay = <String>{};
    final skipped = <Exercise>[];

    // Pasada 1: lo que puedes hacer tal cual.
    for (final (i, e) in originals.indexed) {
      if (e.availableWith(owned)) {
        chosen[i] = e;
        usedInDay.add(e.id);
      }
    }
    // Pasada 2: sustitutos para lo que no puedes hacer.
    for (final (i, e) in originals.indexed) {
      if (chosen[i] != null) continue;
      final sub = _bestSubstitute(e, candidates, usedInDay, usedInPlan);
      if (sub != null) {
        chosen[i] = sub;
        usedInDay.add(sub.id);
        continue;
      }
      // Sin sustituto: sumar sus series al ejercicio del mismo patrón.
      final host = [
        for (final (j, c) in chosen.indexed)
          if (c != null && c.pattern == e.pattern && originals[j].availableWith(owned)) j,
      ].firstOrNull;
      if (host != null) {
        sets[host] = math.min(engine.maxSetsPerExercise, sets[host] + scaled(day.slots[i].sets));
        absorbs[host].add(e);
      } else {
        skipped.add(e);
      }
    }

    final slots = <PlannedSlot>[];
    for (final (i, c) in chosen.indexed) {
      if (c == null) continue;
      usedInPlan.add(c.id);
      slots.add(PlannedSlot(
        exercise: c,
        sets: sets[i],
        targetRir: c.compound ? policy.rirCompound : policy.rirIsolation,
        replaces: c.id == originals[i].id ? null : originals[i],
        absorbs: List.unmodifiable(absorbs[i]),
      ));
    }
    routines.add(PlannedRoutine(name: day.name, slots: slots, skipped: skipped));
  }
  return routines;
}

/// Puntos de parecido entre [original] y [candidate], o null si el
/// candidato no es digno: debe compartir un músculo principal y además el
/// patrón o el tipo. Cambiar un remo por unos encogimientos no es un sustituto.
double? substituteScore(Exercise original, Exercise candidate, {bool usedElsewhere = false}) {
  if (candidate.id == original.id) return null;
  final shared = candidate.primary.intersection(original.primary).length;
  final samePattern = candidate.pattern == original.pattern;
  final sameType = candidate.compound == original.compound;
  if (shared == 0 || !(samePattern || sameType)) return null;
  return (samePattern ? 4 : 0) + shared * 2 + (sameType ? 1 : 0) + (usedElsewhere ? -1.5 : 0);
}

/// Sustitutos dignos de [original] entre [candidates], del más parecido al
/// menos (p. ej. para cambiar un ejercicio a mitad de la sesión).
List<Exercise> rankedSubstitutes(Exercise original, Iterable<Exercise> candidates, {Set<String> exclude = const {}}) {
  final scored = [
    for (final c in candidates)
      if (!exclude.contains(c.id))
        if (substituteScore(original, c) case final score?) (c, score),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final (c, _) in scored) c];
}

/// El sustituto con más puntos de parecido, o `null` si ninguno es digno.
Exercise? _bestSubstitute(
  Exercise original,
  List<Exercise> candidates,
  Set<String> usedInDay,
  Set<String> usedInPlan,
) {
  Exercise? best;
  var bestScore = double.negativeInfinity;
  for (final c in candidates) {
    if (usedInDay.contains(c.id)) continue;
    final score = substituteScore(original, c, usedElsewhere: usedInPlan.contains(c.id));
    if (score != null && score > bestScore) {
      best = c;
      bestScore = score;
    }
  }
  return best;
}

/// Volumen semanal que da el plan, para compararlo con el rango óptimo.
Map<engine.Muscle, double> plannedVolume({
  required List<PlannedRoutine> routines,
  required int sessionsPerWeek,
  required ExerciseLibrary library,
}) =>
    engine.plannedWeeklySets(
      routines: [for (final r in routines) [for (final s in r.slots) s.planned]],
      sessionsPerWeek: sessionsPerWeek.toDouble(),
      exercises: library.profiles,
    );
