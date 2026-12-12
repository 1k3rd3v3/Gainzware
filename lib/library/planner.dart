/// Generador de rutinas: convierte una división (plantilla) en tus rutinas
/// reales, con tu equipo y tu nivel. Fundamento: docs/science/planificacion.md
///
/// Dart puro y determinista: los mismos datos dan siempre el mismo plan.
library;

import 'dart:math' as math;

import '../engine/engine.dart' as engine;
import 'exercise.dart';
import 'exercise_library.dart';
import 'plan_preferences.dart';
import 'split.dart';

class PlannedSlot {
  const PlannedSlot({
    required this.exercise,
    required this.sets,
    required this.targetRir,
    this.replaces,
    this.absorbs = const [],
    this.notes = const [],
    this.caution = const {},
    this.added = false,
  });

  final Exercise exercise;
  final int sets;
  final int targetRir;

  /// Ejercicio de la plantilla que no tienes con tu equipo y que este reemplaza.
  final Exercise? replaces;

  /// Ejercicios de la plantilla sin sustituto cuyas series se sumaron aquí.
  final List<Exercise> absorbs;

  /// Por qué el generador cambió este hueco (favorito, molestia, prioridad).
  final List<String> notes;

  /// Zonas con molestias que este ejercicio carga: se hace con RIR +1.
  final Set<JointArea> caution;

  /// No estaba en la plantilla: se añadió para dar volumen a un músculo
  /// en Crecer.
  final bool added;

  /// Margen extra si el ejercicio carga una zona con molestias.
  static const int cautionRirBonus = 1;

  engine.Prescription prescription({int rirShift = 0, double setFactor = 1}) =>
      engine.Prescription(
        exerciseId: exercise.id,
        repMin: exercise.repMin,
        repMax: exercise.repMax,
        targetRir: (targetRir + rirShift + (caution.isEmpty ? 0 : cautionRirBonus)).clamp(0, 5),
        sets: math.max(1, (sets * setFactor).round()),
      );

  engine.PlannedExercise get planned =>
      engine.PlannedExercise(exerciseId: exercise.id, sets: sets);

  engine.TimedExercise get timed =>
      (sets: sets, compound: exercise.compound, unilateral: exercise.unilateral);

  PlannedSlot copyWith({int? sets, List<String>? notes}) => PlannedSlot(
        exercise: exercise,
        sets: sets ?? this.sets,
        targetRir: targetRir,
        replaces: replaces,
        absorbs: absorbs,
        notes: notes ?? this.notes,
        caution: caution,
        added: added,
      );
}

class PlannedRoutine {
  const PlannedRoutine({required this.name, required this.slots, required this.skipped});

  final String name;
  final List<PlannedSlot> slots;

  /// Huecos de la plantilla sin ningún ejercicio posible con tu equipo.
  final List<Exercise> skipped;

  /// Minutos estimados (engine.sessionMinutes).
  double get minutes => engine.sessionMinutes([for (final s in slots) s.timed]);
}

/// Genera las rutinas de [split] para tu [owned] equipo y tu [level].
///
/// Reglas (en orden):
/// 1. Primero se colocan los ejercicios de la plantilla que puedes hacer,
///    salvo los vetados y los que cargan una zona con molestias. Si tienes
///    un favorito del mismo patrón y músculo, ocupa su lugar.
/// 2. Después, cada ejercicio que no puedes hacer se cambia por el sustituto
///    con más en común: comparte músculo principal y, además, el patrón de
///    movimiento o el tipo (multiarticular o aislamiento). Nunca se repite
///    un ejercicio en el mismo día y se evita repetirlo en otro día. Se
///    prefieren sustitutos que no carguen tus zonas con molestias; si no
///    hay, se deja el ejercicio con RIR +1.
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
  PlanPreferences preferences = PlanPreferences.none,
}) {
  final policy = engine.levelPolicies[level]!;
  final prefs = preferences;
  final usedInPlan = <String>{};
  final routines = <PlannedRoutine>[];
  final candidates = [
    for (final e in library.availableWith(owned))
      if (!prefs.banned.contains(e.id)) e,
  ]..sort((a, b) => a.id.compareTo(b.id));
  final safe = [for (final e in candidates) if (e.stressedOf(prefs.joints).isEmpty) e];
  final favorites = [for (final e in safe) if (prefs.favorites.contains(e.id)) e];

  int scaled(int templateSets) => (templateSets * policy.setFactor)
      .round()
      .clamp(engine.minSetsPerExercise, engine.maxSetsPerExercise);
  bool usable(Exercise e) => e.availableWith(owned) && !prefs.banned.contains(e.id);

  for (final day in split.days) {
    final originals = [for (final slot in day.slots) library.byId[slot.exerciseId]!];
    final chosen = List<Exercise?>.filled(originals.length, null);
    final notes = List.generate(originals.length, (_) => <String>[]);
    final sets = [for (final slot in day.slots) scaled(slot.sets)];
    final absorbs = List.generate(originals.length, (_) => <Exercise>[]);
    final usedInDay = <String>{};
    final skipped = <Exercise>[];

    // Pasada 1: lo que puedes hacer tal cual (o tu favorito equivalente).
    for (final (i, e) in originals.indexed) {
      final fav = _bestSubstitute(e, favorites, usedInDay, usedInPlan, minScore: _samePatternScore);
      if (fav != null && !prefs.favorites.contains(e.id)) {
        chosen[i] = fav;
        notes[i].add('Tu favorito, en lugar de ${e.name}');
      } else if (usable(e) && e.stressedOf(prefs.joints).isEmpty) {
        chosen[i] = e;
      }
      if (chosen[i] case final c?) usedInDay.add(c.id);
    }
    // Pasada 2: sustitutos para lo que no puedes (o no quieres) hacer.
    for (final (i, e) in originals.indexed) {
      if (chosen[i] != null) continue;
      final sore = e.stressedOf(prefs.joints);
      final sub = _bestSubstitute(e, safe, usedInDay, usedInPlan) ??
          (usable(e) ? e : _bestSubstitute(e, candidates, usedInDay, usedInPlan));
      if (sub != null) {
        chosen[i] = sub;
        usedInDay.add(sub.id);
        if (sore.isNotEmpty && sub.stressedOf(prefs.joints).isEmpty) {
          notes[i].add('Cuida tu ${_areas(sore)}: en lugar de ${e.name}');
        } else if (prefs.banned.contains(e.id)) {
          notes[i].add('Vetaste ${e.name}');
        }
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
      final caution = c.stressedOf(prefs.joints);
      slots.add(PlannedSlot(
        exercise: c,
        sets: sets[i],
        targetRir: c.compound ? policy.rirCompound : policy.rirIsolation,
        replaces: c.id == originals[i].id ? null : originals[i],
        absorbs: List.unmodifiable(absorbs[i]),
        notes: [
          ...notes[i],
          if (caution.isNotEmpty) 'Carga tu ${_areas(caution)}: RIR +1 y para si duele',
        ],
        caution: caution,
      ));
    }
    routines.add(PlannedRoutine(name: day.name, slots: slots, skipped: skipped));
  }
  return routines;
}

String _areas(Set<JointArea> a) => [for (final x in a) x.label.toLowerCase()].join(' y ');

// ── Plan completo: plantilla + prioridades + tiempo ─────────────────────────

/// El plan de la semana y por qué es así.
class PlanBuild {
  const PlanBuild({
    required this.routines,
    required this.volume,
    required this.targets,
    required this.notes,
  });

  final List<PlannedRoutine> routines;

  /// Series semanales por músculo que da el plan.
  final Map<engine.Muscle, double> volume;
  final Map<engine.Muscle, engine.MuscleTarget> targets;

  /// Cambios y avisos del equilibrado, explicados.
  final List<engine.Explanation> notes;
}

/// Margen para dar por cumplido un objetivo (media serie).
const double volumeTolerance = 0.5;

/// Series de un ejercicio añadido para dar volumen.
const int addedExerciseSets = 3;

/// Genera las rutinas ([generateRoutines]) y las equilibra hacia el objetivo
/// de cada músculo ([targets], de engine.weeklyTargets):
///
/// A. Mínimo: se quitan los ejercicios cuyos músculos principales están
///    todos en Mínimo (su trabajo indirecto basta).
/// B. Mantener por encima del techo: se quitan series de los ejercicios
///    que no aportan a ningún músculo en Crecer.
/// C. Crecer (y Mantener por debajo del mínimo): se suman series a los
///    ejercicios que ya lo trabajan como principal (el más específico y con
///    menos series primero) y, si no caben, se añade un ejercicio en la
///    rutina que menos lo trabaja (más frecuencia) priorizando favoritos.
/// D. Tiempo: si una sesión no cabe en tus minutos, se recorta primero lo
///    menos prioritario y se avisa de qué objetivo queda corto.
PlanBuild buildPlan({
  required TrainingSplit split,
  required ExerciseLibrary library,
  required Set<Equipment> owned,
  required engine.TrainingLevel level,
  required PlanPreferences preferences,
  required Map<engine.Muscle, engine.MuscleTarget> targets,
  required int sessionsPerWeek,
}) {
  final prefs = preferences;
  final policy = engine.levelPolicies[level]!;
  final base = generateRoutines(
    split: split,
    library: library,
    owned: owned,
    level: level,
    preferences: prefs,
  );
  final rs = [for (final r in base) [...r.slots]];
  final notes = <engine.Explanation>[];
  final perRoutine = rs.isEmpty ? 0.0 : sessionsPerWeek / rs.length;

  double volumeOf(engine.Muscle m) {
    var v = 0.0;
    for (final r in rs) {
      for (final s in r) {
        if (s.exercise.primary.contains(m)) v += s.sets * perRoutine;
        if (s.exercise.secondary.contains(m)) v += s.sets * perRoutine * engine.secondaryMuscleWeight;
      }
    }
    return v;
  }

  engine.MusclePriority pri(engine.Muscle m) => prefs.priorityOf(m);
  int rank(PlannedSlot s) => s.exercise.primary
      .map((m) => switch (pri(m)) {
            engine.MusclePriority.grow => 2,
            engine.MusclePriority.maintain => 1,
            engine.MusclePriority.minimum => 0,
          })
      .reduce(math.max);
  // ¿Sumar una serie a [e] pasaría a algún músculo de su techo?
  bool fits(Exercise e) => [
        for (final m in e.primary) (m, 1.0),
        for (final m in e.secondary) (m, engine.secondaryMuscleWeight),
      ].every((x) => volumeOf(x.$1) + x.$2 * perRoutine <= (targets[x.$1]?.max ?? double.infinity) + volumeTolerance);
  engine.Explanation note(String id, String text, Map<String, Object> inputs) => engine.Explanation(
        ruleId: 'plan.$id',
        summary: text,
        inputs: inputs,
        evidence: const [engine.Sources.engine],
      );

  // A. Mínimo.
  for (final r in rs) {
    final drop = [
      for (final s in r)
        if (s.exercise.primary.every((m) => pri(m) == engine.MusclePriority.minimum)) s,
    ];
    for (final s in drop) {
      if (r.length <= engine.minSetsPerExercise) break;
      r.remove(s);
      notes.add(note('drop_minimum', 'Se quitó ${s.exercise.name}: '
          '${s.exercise.primary.map((m) => m.label).join(' y ')} en Mínimo; '
          'lo trabajan otros ejercicios.', {'ejercicio': s.exercise.id}));
    }
  }

  // B. Mantener por encima del techo.
  for (final m in engine.Muscle.values) {
    if (pri(m) != engine.MusclePriority.maintain) continue;
    final max = targets[m]!.max;
    var guard = 40;
    while (volumeOf(m) > max + volumeTolerance && guard-- > 0) {
      final options = [
        for (final r in rs)
          for (final s in r)
            if (s.exercise.primary.contains(m) && rank(s) < 2) (r, s),
      ]..sort((a, b) => b.$2.sets.compareTo(a.$2.sets));
      if (options.isEmpty) break;
      final (r, s) = options.first;
      if (s.sets > engine.minSetsPerExercise) {
        r[r.indexOf(s)] = s.copyWith(sets: s.sets - 1);
      } else if (r.length > 2) {
        r.remove(s);
      } else {
        break;
      }
    }
  }

  // C. Subir hasta el objetivo.
  final candidates = [
    for (final e in library.availableWith(owned))
      if (!prefs.banned.contains(e.id)) e,
  ]..sort((a, b) => a.id.compareTo(b.id));
  final growOrder = [
    for (final m in engine.Muscle.values)
      if (pri(m) != engine.MusclePriority.minimum) m,
  ]..sort((a, b) => pri(a).index.compareTo(pri(b).index)); // Crecer primero
  var budget = 80; // límite de pasos: el bucle siempre termina
  for (final m in growOrder) {
    final target = targets[m]!.sets;
    while (volumeOf(m) < target - volumeTolerance && budget-- > 0) {
      // C1. Una serie más a un ejercicio que ya lo trabaja.
      final options = [
        for (final r in rs)
          for (final s in r)
            if (s.exercise.primary.contains(m) && s.sets < engine.maxSetsPerExercise && fits(s.exercise)) (r, s),
      ]..sort((a, b) {
          final spec = a.$2.exercise.primary.length.compareTo(b.$2.exercise.primary.length);
          return spec != 0 ? spec : a.$2.sets.compareTo(b.$2.sets);
        });
      if (options.isNotEmpty) {
        final (r, s) = options.first;
        r[r.indexOf(s)] = s.copyWith(sets: s.sets + 1);
        continue;
      }
      // C2. Un ejercicio nuevo en la rutina que menos trabaja ese músculo.
      final routineOrder = [for (var i = 0; i < rs.length; i++) i]..sort((a, b) {
          double load(int i) => rs[i].where((s) => s.exercise.primary.contains(m)).fold(0.0, (v, s) => v + s.sets);
          final c = load(a).compareTo(load(b));
          return c != 0 ? c : _minutes(rs[a]).compareTo(_minutes(rs[b]));
        });
      final usedInPlan = {for (final r in rs) for (final s in r) s.exercise.id};
      Exercise? pick;
      int? into;
      for (final i in routineOrder) {
        final inDay = {for (final s in rs[i]) s.exercise.id};
        final scored = [
          for (final e in candidates)
            if (e.primary.contains(m) && !inDay.contains(e.id) && fits(e))
              (
                e,
                (prefs.favorites.contains(e.id) ? 3 : 0) +
                    (e.primary.length == 1 ? 2 : 0) +
                    (usedInPlan.contains(e.id) ? 0 : 1) +
                    (e.stressedOf(prefs.joints).isEmpty ? 4 : 0) +
                    (e.compound ? 0 : 0.5),
              ),
        ]..sort((a, b) => b.$2.compareTo(a.$2));
        if (scored.isNotEmpty) {
          pick = scored.first.$1;
          into = i;
          break;
        }
      }
      if (pick == null || into == null) {
        notes.add(note('no_exercise', 'No hay más ejercicios para ${m.label} con tu equipo: '
            'se queda en ${volumeOf(m).toStringAsFixed(0)} de ${target.toInt()} series.',
            {'músculo': m.name}));
        break;
      }
      final need = ((target - volumeOf(m)) / perRoutine).ceil();
      final caution = pick.stressedOf(prefs.joints);
      rs[into].add(PlannedSlot(
        exercise: pick,
        sets: need.clamp(engine.minSetsPerExercise, addedExerciseSets),
        targetRir: pick.compound ? policy.rirCompound : policy.rirIsolation,
        notes: [
          'Añadido: ${m.label} está en ${pri(m).label}',
          if (caution.isNotEmpty) 'Carga tu ${_areas(caution)}: RIR +1 y para si duele',
        ],
        caution: caution,
        added: true,
      ));
    }
  }

  // D. Tiempo por sesión.
  final limit = prefs.sessionMinutes;
  if (limit != null) {
    var trimmed = 0;
    for (final r in rs) {
      var guard = 60;
      while (_minutes(r) > limit && guard-- > 0) {
        final order = [...r]..sort((a, b) {
            final c = rank(a).compareTo(rank(b));
            return c != 0 ? c : b.sets.compareTo(a.sets);
          });
        final s = order.first;
        if (s.sets > engine.minSetsPerExercise) {
          r[r.indexOf(s)] = s.copyWith(sets: s.sets - 1);
        } else if (r.length > 2) {
          r.remove(s);
        } else {
          break;
        }
        trimmed++;
      }
    }
    if (trimmed > 0) {
      notes.add(note('time_trim', 'Para caber en $limit min por sesión se recortaron '
          '$trimmed series, empezando por lo menos prioritario.', {'minutos': limit, 'series': trimmed}));
    }
  }

  // Aviso único: objetivos que no se alcanzan (Crecer y Mantener).
  final short = <String>[];
  final shortInputs = <String, Object>{};
  for (final m in engine.Muscle.values) {
    if (pri(m) == engine.MusclePriority.minimum) continue;
    final v = volumeOf(m), t = targets[m]!.sets;
    if (v < t - 1) {
      short.add('${m.label} ${v.toStringAsFixed(0)}/${t.toInt()}');
      shortInputs[m.name] = '${v.toStringAsFixed(1)}/${t.toInt()}';
    }
  }
  if (short.isNotEmpty) {
    notes.add(note(
      'short',
      'No llega a su objetivo: ${short.join(', ')} series. '
          '${limit != null ? 'Sube los minutos por sesión o pasa músculos a Mantener o Mínimo.' : 'Pasa músculos a Mantener o Mínimo para hacerles sitio.'}',
      shortInputs,
    ));
  }

  final routines = [
    for (final (i, r) in base.indexed) PlannedRoutine(name: r.name, slots: List.unmodifiable(rs[i]), skipped: r.skipped),
  ];
  return PlanBuild(
    routines: routines,
    volume: {for (final m in engine.Muscle.values) m: volumeOf(m)},
    targets: targets,
    notes: notes,
  );
}

double _minutes(List<PlannedSlot> r) => engine.sessionMinutes([for (final s in r) s.timed]);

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
/// Puntos mínimos de un favorito para ocupar el lugar de un ejercicio de la
/// plantilla: mismo patrón (4) y al menos un músculo principal (2).
const double _samePatternScore = 6;

Exercise? _bestSubstitute(
  Exercise original,
  List<Exercise> candidates,
  Set<String> usedInDay,
  Set<String> usedInPlan, {
  double minScore = double.negativeInfinity,
}) {
  Exercise? best;
  var bestScore = double.negativeInfinity;
  for (final c in candidates) {
    if (usedInDay.contains(c.id)) continue;
    final score = substituteScore(original, c, usedElsewhere: usedInPlan.contains(c.id));
    if (score != null && score >= minScore && score > bestScore) {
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
