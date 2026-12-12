/// Planificación: nivel, bloques (mesociclos) con descarga, disposición del
/// día, calentamientos, rotación de rutinas y volumen planificado.
/// Fundamento: docs/science/planificacion.md
library;

import 'dart:math' as math;

import 'e1rm.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';
import 'progression.dart';
import 'rest.dart';
import 'stats.dart';
import 'volume.dart' show secondaryMuscleWeight;

// ── Nivel ──────────────────────────────────────────────────────────────────

enum TrainingLevel {
  novice('Novato', 'Menos de ~1 año entrenando con constancia'),
  intermediate('Intermedio', '1–3 años con progreso constante'),
  advanced('Avanzado', 'Más de 3 años; progresar ya cuesta mucho');

  const TrainingLevel(this.label, this.description);
  final String label;
  final String description;
}

/// Lo que cambia entre niveles. Cada número está justificado en
/// docs/science/planificacion.md#nivel.
class LevelPolicy {
  const LevelPolicy({
    required this.setFactor,
    required this.rirCompound,
    required this.rirIsolation,
    required this.blockWeeks,
  });

  /// Multiplica las series de la plantilla de la división.
  final double setFactor;

  /// Repeticiones en reserva objetivo en multiarticulares y en aislamiento.
  final int rirCompound;
  final int rirIsolation;

  /// Semanas por bloque, contando la semana de descarga final.
  final int blockWeeks;
}

const levelPolicies = {
  TrainingLevel.novice:
      LevelPolicy(setFactor: 0.75, rirCompound: 3, rirIsolation: 2, blockWeeks: 7),
  TrainingLevel.intermediate:
      LevelPolicy(setFactor: 1.0, rirCompound: 2, rirIsolation: 1, blockWeeks: 6),
  TrainingLevel.advanced:
      LevelPolicy(setFactor: 1.25, rirCompound: 1, rirIsolation: 0, blockWeeks: 5),
};

/// Series por ejercicio y sesión: ni tan pocas que no estimulen ni tantas que
/// la calidad caiga (rendimientos decrecientes por sesión, Pelland 2024).
const int minSetsPerExercise = 2;
const int maxSetsPerExercise = 5;

// ── Bloque (mesociclo) ─────────────────────────────────────────────────────

/// Cambio de RIR la primera semana del bloque (ajustar cargas con margen).
const int firstWeekRirShift = 1;

/// Cambio de RIR la última semana dura (lo más cerca del fallo del bloque).
const int lastHardWeekRirShift = -1;

/// En la descarga: la mitad de series y 2 repeticiones más en reserva.
const double deloadSetFactor = 0.5;
const int deloadRirShift = 2;

class BlockWeek {
  const BlockWeek({
    required this.week,
    required this.length,
    required this.rirShift,
    required this.setFactor,
  });

  /// Semana actual, empezando en 1.
  final int week;

  /// Semanas del bloque, contando la descarga.
  final int length;

  /// Se suma al RIR objetivo de cada ejercicio.
  final int rirShift;

  /// Multiplica las series de cada ejercicio.
  final double setFactor;

  bool get isDeload => week == length;
  String get label => isDeload ? 'Descarga' : 'Semana $week de ${length - 1}';
}

/// Qué semana del bloque es [now]. Los bloques se repiten: al terminar la
/// descarga empieza otro. Las semanas empiezan en lunes.
Recommendation<BlockWeek> blockWeek({
  required DateTime blockStart,
  required DateTime now,
  required TrainingLevel level,
}) {
  final length = levelPolicies[level]!.blockWeeks;
  // Redondear (no truncar): con horario de verano una semana local puede
  // medir 6.96 días.
  final weeks = (daysBetween(_monday(blockStart), _monday(now)) / 7).round();
  final week = (math.max(0, weeks) % length) + 1;
  final inputs = <String, Object>{
    'nivel': level.label,
    'semanas_por_bloque': length,
    'semana': week,
  };
  const evidence = [Sources.bell2023Deload, Sources.refalo2023];

  if (week == length) {
    return Recommendation(
      BlockWeek(week: week, length: length, rirShift: deloadRirShift, setFactor: deloadSetFactor),
      Explanation(
        ruleId: 'block.deload',
        summary: 'Semana de descarga: la mitad de series y 2 repeticiones más '
            'en reserva, con el mismo peso. Baja la fatiga acumulada sin '
            'perder lo ganado; la próxima semana empieza otro bloque.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  if (week == 1) {
    return Recommendation(
      BlockWeek(week: week, length: length, rirShift: firstWeekRirShift, setFactor: 1),
      Explanation(
        ruleId: 'block.first_week',
        summary: 'Inicio de bloque: una repetición más en reserva de lo normal '
            'para ajustar los pesos con margen.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  if (week == length - 1) {
    return Recommendation(
      BlockWeek(week: week, length: length, rirShift: lastHardWeekRirShift, setFactor: 1),
      Explanation(
        ruleId: 'block.last_hard_week',
        summary: 'Última semana dura del bloque: una repetición menos en '
            'reserva. Después viene la descarga.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  return Recommendation(
    BlockWeek(week: week, length: length, rirShift: 0, setFactor: 1),
    Explanation(
      ruleId: 'block.accumulation',
      summary: 'Semana de acumulación: sigue la progresión normal.',
      inputs: inputs,
      evidence: evidence,
    ),
  );
}

/// Inicio de bloque que hace que la semana de [now] sea la descarga. Sirve
/// para adelantar la descarga cuando las señales lo piden.
DateTime blockStartForDeloadNow({required DateTime now, required TrainingLevel level}) {
  final length = levelPolicies[level]!.blockWeeks;
  final m = _monday(now);
  return DateTime(m.year, m.month, m.day - 7 * (length - 1));
}

/// Una caída del e1RM mayor que esto, en [deloadLookbackDays], cuenta como
/// "pierdes fuerza": supera el error típico de estimar con RIR (±1 rep ≈ ±3 %).
const double e1rmDropPct = 5;
const int deloadLookbackDays = 21;

/// Ejercicios que deben perder fuerza a la vez para adelantar la descarga.
/// Uno solo puede ser un mal día; varios apuntan a fatiga acumulada.
const int fallingExercisesForDeload = 2;

/// ¿Conviene adelantar la descarga? Compara el e1RM de cada multiarticular
/// hoy con el de hace [deloadLookbackDays] días.
Recommendation<bool> deloadSignal({
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  required DateTime now,
}) {
  final falling = <String>[];
  final checked = <String>[];
  final ids = {for (final s in history) s.exerciseId};
  final past = now.subtract(const Duration(days: deloadLookbackDays));
  for (final id in ids) {
    final profile = exercises[id];
    if (profile == null || !profile.isCompound) continue;
    final today = currentE1rm(exercise: profile, history: history, now: now);
    final before = currentE1rm(exercise: profile, history: history, now: past);
    if (today == null || before == null) continue;
    checked.add(id);
    final change = (today.value.kg - before.value.kg) / before.value.kg * 100;
    if (change < -e1rmDropPct) falling.add(id);
  }
  falling.sort();
  final inputs = <String, Object>{
    'ejercicios_comparados': checked.length,
    'ejercicios_perdiendo_fuerza': falling.length,
    if (falling.isNotEmpty) 'cuales': falling.join(', '),
    'umbral': '−${e1rmDropPct.toStringAsFixed(0)} % en $deloadLookbackDays días',
  };
  const evidence = [Sources.bell2023Deload, Sources.engine];
  if (falling.length >= fallingExercisesForDeload) {
    return Recommendation(
      true,
      Explanation(
        ruleId: 'block.early_deload',
        summary: 'Pierdes fuerza en ${falling.length} ejercicios a la vez: '
            'es fatiga acumulada, no falta de esfuerzo. Adelantar la descarga '
            'ahora te hará progresar más que seguir apretando.',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  return Recommendation(
    false,
    Explanation(
      ruleId: 'block.no_early_deload',
      summary: checked.isEmpty
          ? 'Aún no hay 3 semanas de datos para comparar tu fuerza.'
          : 'Tu fuerza no cae en varios ejercicios a la vez: sigue el bloque.',
      inputs: inputs,
      evidence: evidence,
    ),
  );
}

// ── Disposición del día ────────────────────────────────────────────────────

/// Cómo llegas hoy, de 1 (mal) a 5 (muy bien) en cada aspecto.
class Checkin {
  Checkin({
    required this.sleep,
    required this.energy,
    required this.soreness,
    required this.joints,
  }) {
    for (final (name, v) in [
      ('sleep', sleep),
      ('energy', energy),
      ('soreness', soreness),
      ('joints', joints),
    ]) {
      if (v < 1 || v > 5) throw ArgumentError.value(v, name, 'debe estar entre 1 y 5');
    }
  }

  final int sleep;
  final int energy;

  /// 1 = muchas agujetas, 5 = ninguna.
  final int soreness;

  /// 1 = molestias fuertes, 5 = ninguna.
  final int joints;

  /// Suma de desviaciones respecto a "normal" (3) en sueño, energía y agujetas.
  int get score => (sleep - 3) + (energy - 3) + (soreness - 3);
}

/// Con esta puntuación o menos, el día es "bajo".
const int lowReadinessScore = -2;

/// Con esta puntuación o más, el día es "alto".
const int highReadinessScore = 2;

/// Articulaciones con esta nota o menos: aviso de molestias.
const int jointWarningAt = 2;

class ReadinessAdjustment {
  const ReadinessAdjustment({required this.rirDelta, required this.jointWarning});

  /// Se suma al RIR objetivo de hoy. Con mancuernas de 1 kg en 1 kg, bajar
  /// un 3 % el peso no es posible: se ajusta el esfuerzo, no la carga.
  final int rirDelta;
  final bool jointWarning;
}

Recommendation<ReadinessAdjustment> readiness(Checkin? c) {
  const evidence = [Sources.helms2016, Sources.engine];
  if (c == null) {
    return const Recommendation(
      ReadinessAdjustment(rirDelta: 0, jointWarning: false),
      Explanation(
        ruleId: 'readiness.unknown',
        summary: 'Anota cómo dormiste y cómo te sientes para ajustar el '
            'esfuerzo de hoy.',
        evidence: evidence,
      ),
    );
  }
  final inputs = <String, Object>{
    'sueño': c.sleep,
    'energía': c.energy,
    'agujetas': c.soreness,
    'articulaciones': c.joints,
    'puntuación': c.score,
  };
  final joints = c.joints <= jointWarningAt;
  const jointText = ' Tienes molestias articulares: usa variantes que no '
      'duelan y, si el dolor es agudo, no entrenes esa zona.';
  if (c.score <= lowReadinessScore) {
    return Recommendation(
      ReadinessAdjustment(rirDelta: 1, jointWarning: joints),
      Explanation(
        ruleId: 'readiness.low',
        summary: 'Hoy llegas por debajo de lo normal: mismo peso, pero deja '
            'una repetición más en reserva. El progreso no se resiente por un '
            'día.${joints ? jointText : ''}',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  if (c.score >= highReadinessScore) {
    return Recommendation(
      ReadinessAdjustment(rirDelta: 0, jointWarning: joints),
      Explanation(
        ruleId: 'readiness.high',
        summary: 'Buen día: intenta una repetición más dentro de tu RIR '
            'objetivo.${joints ? jointText : ''}',
        inputs: inputs,
        evidence: evidence,
      ),
    );
  }
  return Recommendation(
    ReadinessAdjustment(rirDelta: 0, jointWarning: joints),
    Explanation(
      ruleId: 'readiness.normal',
      summary: 'Día normal: entrena según el plan.${joints ? jointText : ''}',
      inputs: inputs,
      evidence: evidence,
    ),
  );
}

// ── Calentamiento ──────────────────────────────────────────────────────────

class WarmupSet {
  const WarmupSet(this.loadKg, this.reps);
  final double loadKg;
  final int reps;
}

/// Series de aproximación para un multiarticular: cada vez más pesadas y con
/// menos repeticiones, para llegar preparado sin cansarte.
/// Pocas reps de trabajo (≤ 6) piden más escalones.
const heavyWarmupSteps = [(0.45, 8), (0.65, 4), (0.8, 2), (0.9, 1)];
const standardWarmupSteps = [(0.5, 8), (0.75, 3)];
const int heavyWarmupMaxReps = 6;

/// Las aproximaciones se redondean hacia abajo a tus pesos reales; se omiten
/// las repetidas y las que no queden por debajo del peso de trabajo.
List<WarmupSet> warmups({
  required double workKg,
  required int targetReps,
  required LoadLadder ladder,
  required bool compound,
}) {
  if (!compound || workKg <= 0) return const [];
  final steps = targetReps <= heavyWarmupMaxReps ? heavyWarmupSteps : standardWarmupSteps;
  final out = <WarmupSet>[];
  for (final (fraction, reps) in steps) {
    double? load;
    for (final l in ladder.loadsKg) {
      if (l > 0 && l <= workKg * fraction + 1e-9) load = l;
    }
    if (load == null || load >= workKg) continue;
    if (out.isNotEmpty && out.last.loadKg >= load) continue;
    out.add(WarmupSet(load, reps));
  }
  return out;
}

// ── Rotación y volumen planificado ─────────────────────────────────────────

class PlannedExercise {
  PlannedExercise({required this.exerciseId, required this.sets}) {
    if (sets < 1) throw ArgumentError.value(sets, 'sets', 'mínimo 1');
  }
  final String exerciseId;
  final int sets;
}

/// Qué rutina (A, B, C…) toca en la sesión número [sessionsDone] + [offset]:
/// la rotación sigue a tus sesiones reales, así que si faltas un día no te
/// saltas ninguna rutina.
int routineIndex({required int sessionsDone, required int routineCount, int offset = 0}) {
  if (routineCount < 1) throw ArgumentError.value(routineCount, 'routineCount');
  return (sessionsDone + offset) % routineCount;
}

/// Sesiones con al menos una serie de trabajo desde [since]: es lo que hace
/// avanzar la rotación de rutinas.
int sessionsDone(Iterable<WorkSet> sets, {required DateTime since}) => {
      for (final s in sets)
        if (!s.isWarmup && !s.performedAt.isBefore(since)) s.sessionId,
    }.length;

/// Series semanales por músculo que da un plan: cada rutina con su número
/// de sesiones por semana. Principal = 1 serie; secundario = media (igual
/// que el volumen real de volume.dart, para comparar con la misma vara).
Map<Muscle, double> plannedWeeklySets({
  required List<List<PlannedExercise>> routines,
  required double sessionsPerWeek,
  required Map<String, ExerciseProfile> exercises,
}) {
  final out = <Muscle, double>{};
  if (routines.isEmpty) return out;
  final perRoutine = sessionsPerWeek / routines.length;
  for (final routine in routines) {
    for (final e in routine) {
      final p = exercises[e.exerciseId];
      if (p == null) throw ArgumentError('Ejercicio sin perfil: ${e.exerciseId}');
      for (final m in p.primary) {
        out[m] = (out[m] ?? 0) + e.sets * perRoutine;
      }
      for (final m in p.secondary) {
        out[m] = (out[m] ?? 0) + e.sets * perRoutine * secondaryMuscleWeight;
      }
    }
  }
  return out;
}

// ── Duración de la sesión ──────────────────────────────────────────────────

/// Segundos de trabajo de una serie de 8–12 repeticiones a 2–3 s cada una.
const int workSecondsPerSet = 40;

/// Preparar el ejercicio y cambiar los discos.
const int transitionSecondsPerExercise = 60;

/// Calentamiento general y series de aproximación del primer multiarticular.
const int sessionOverheadMinutes = 8;

/// Un bloque de series de un ejercicio, para estimar la duración.
typedef TimedExercise = ({int sets, bool compound, bool unilateral});

/// Minutos estimados de una sesión: trabajo (el doble a una mano o a una
/// pierna: se hace cada lado), descanso entre series (rest.dart) y
/// transiciones. Es una estimación para planificar, no un cronómetro.
double sessionMinutes(Iterable<TimedExercise> exercises) {
  var seconds = sessionOverheadMinutes * 60.0;
  for (final e in exercises) {
    final work = workSecondsPerSet * (e.unilateral ? 2 : 1);
    final rest = (e.compound ? restCompound : restIsolation).inSeconds;
    seconds += e.sets * work + math.max(0, e.sets - 1) * rest + transitionSecondsPerExercise;
  }
  return seconds / 60;
}

DateTime _monday(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  // Aritmética de calendario (no Duration) para no saltar de día con el
  // cambio de horario.
  return DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));
}


/// Horas de sueño medidas → puntuación 1–5 de la disposición del día.
/// Consenso: los adultos necesitan ≥7 h (Watson 2015). Los cortes de 1 h
/// son una suposición del motor; tú puedes corregir el valor antes de guardar.
const sleepHoursForScore = [5.0, 6.0, 7.0, 8.0];

Recommendation<int> sleepScore(double hours) {
  var score = 1;
  for (final cut in sleepHoursForScore) {
    if (hours >= cut) score++;
  }
  return Recommendation(
    score,
    Explanation(
      ruleId: 'readiness.sleep_measured',
      summary: 'Dormiste ${hours.toStringAsFixed(1)} h según tu reloj: sueño $score de 5. '
          'Los adultos necesitan unas 7 h o más.',
      inputs: {'horas': hours},
      evidence: const [Sources.watson2015Sleep, Sources.engine],
    ),
  );
}
