/// Prioridades por músculo, volumen objetivo de la semana y su progresión
/// dentro del bloque con tu feedback (ADR 0014).
/// Fundamento: docs/science/planificacion.md, "Prioridades y volumen".
library;

import 'dart:math' as math;

import 'e1rm.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';
import 'planning.dart';
import 'volume.dart' show hardSetMaxRir;

// ── Prioridad ──────────────────────────────────────────────────────────────

enum MusclePriority {
  grow('Crecer', 'Más volumen, que sube semana a semana'),
  maintain('Mantener', 'Dosis mínima para no perder lo ganado'),
  minimum('Mínimo', 'Sin trabajo directo: basta con el indirecto');

  const MusclePriority(this.label, this.description);
  final String label;
  final String description;
}

/// Punto de partida razonable: todo crece salvo el deltoide anterior, que ya
/// recibe mucho trabajo indirecto en los empujes, y pantorrillas y abdomen,
/// que se mantienen. Lo cambias en Plan → Personalizar.
const defaultPriorities = {
  Muscle.chest: MusclePriority.grow,
  Muscle.lats: MusclePriority.grow,
  Muscle.upperBack: MusclePriority.grow,
  Muscle.frontDelts: MusclePriority.minimum,
  Muscle.sideDelts: MusclePriority.grow,
  Muscle.rearDelts: MusclePriority.grow,
  Muscle.biceps: MusclePriority.grow,
  Muscle.triceps: MusclePriority.grow,
  Muscle.quads: MusclePriority.grow,
  Muscle.hamstrings: MusclePriority.grow,
  Muscle.glutes: MusclePriority.grow,
  Muscle.calves: MusclePriority.maintain,
  Muscle.abs: MusclePriority.maintain,
};

/// Más de esta cantidad de músculos en "Crecer" diluye la especialización:
/// el tiempo y la recuperación son finitos.
const int focusedGrowMuscles = 6;

// ── Rangos de series semanales ────────────────────────────────────────────

/// Series semanales (principal = 1, secundario = 0.5) de un músculo.
class VolumeRange {
  const VolumeRange(this.start, this.max);

  /// Objetivo de la primera semana del bloque (Crecer) o mínimo (resto).
  final double start;
  final double max;
}

/// Crecer, según el nivel: se empieza cerca del extremo bajo de la
/// dosis-respuesta (10–20 series; Schoenfeld 2017, Pelland 2024) y se sube
/// durante el bloque. Los avanzados toleran y necesitan más.
const growRanges = {
  TrainingLevel.novice: VolumeRange(10, 16),
  TrainingLevel.intermediate: VolumeRange(12, 20),
  TrainingLevel.advanced: VolumeRange(14, 24),
};

// ── Volumen óptimo personal (ADR 0018) ─────────────────────────────────────

/// Lo que cambia cuánto volumen recuperas. Lo respondes en Personalizar.
class RecoveryProfile {
  const RecoveryProfile({this.sleepHours = 7, this.stress = 3, this.recovery = 3});

  /// Sueño habitual por noche.
  final double sleepHours;

  /// Estrés fuera del gimnasio, 1 (bajo) a 5 (muy alto).
  final int stress;

  /// Cómo te recuperas entre sesiones, 1 (lento) a 5 (muy rápido).
  final int recovery;
}

/// Límites del rango personal: nunca por debajo de lo que estimula ni por
/// encima de lo que la evidencia separa de los rendimientos decrecientes.
const double personalStartMin = 8;
const double personalMaxCeiling = 26;

/// Tu rango de "Crecer": el del nivel, movido por sueño, estrés,
/// recuperación y edad. Cada factor suma o resta series al techo (y la
/// mitad al punto de partida). La relación dosis-respuesta da mucho de 10 a
/// 20 series y cada vez menos por encima (Schoenfeld 2017, Pelland 2024);
/// dónde está tu techo depende de lo que recuperas, y eso es lo que se
/// ajusta aquí. Los números por factor son suposiciones del motor; el
/// feedback semanal corrige lo que esta estimación no acierte.
Recommendation<VolumeRange> personalGrowRange({
  required TrainingLevel level,
  RecoveryProfile profile = const RecoveryProfile(),
  int? age,
}) {
  final base = growRanges[level]!;
  final sleep = switch (profile.sleepHours) {
    >= 8 => 2,
    >= 7 => 0,
    >= 6 => -2,
    _ => -4,
  };
  final stress = switch (profile.stress) { 1 => 2, 2 => 1, 3 => 0, 4 => -2, _ => -4 };
  final recovery = switch (profile.recovery) { 1 => -4, 2 => -2, 3 => 0, 4 => 2, _ => 3 };
  final ageAdj = age == null ? 0 : (age >= 50 ? -3 : age >= 40 ? -1 : 0);
  final delta = sleep + stress + recovery + ageAdj;
  final max = (base.max + delta).clamp(base.start + 2, personalMaxCeiling).toDouble();
  final start = (base.start + delta / 2).roundToDouble().clamp(personalStartMin, max - 2).toDouble();
  String sign(int v) => v > 0 ? '+$v' : '$v';
  return Recommendation(
    VolumeRange(start, max),
    Explanation(
      ruleId: 'volume.personal_range',
      summary: 'Tu rango para crecer: ${start.toInt()} → ${max.toInt()} series por semana '
          '(${level.label.toLowerCase()}: ${base.start.toInt()} → ${base.max.toInt()}; '
          'sueño ${sign(sleep)}, estrés ${sign(stress)}, recuperación ${sign(recovery)}'
          '${age == null ? '' : ', edad ${sign(ageAdj)}'}). De 10 a 20 series la ganancia es grande; '
          'por encima, cada serie aporta menos y cuesta más recuperarla.',
      inputs: {
        'nivel': level.label,
        'sueño_h': profile.sleepHours,
        'estrés': profile.stress,
        'recuperación': profile.recovery,
        'edad': ?age,
        'ajuste': delta,
      },
      evidence: const [Sources.schoenfeld2017Volume, Sources.pelland2024, Sources.engine],
    ),
  );
}

/// Mantener: en adultos jóvenes, ~1/3 del volumen mantuvo el tamaño
/// muscular durante meses (Bickel 2011). Con 12–20 de partida, 4–8.
const maintainRange = VolumeRange(4, 8);

/// Lo más que el feedback puede bajar a un músculo en Crecer por debajo de
/// su punto de partida.
const int growFloorBelowStart = 2;

/// Sin feedback, cada semana dura completada suma esto a los músculos en
/// Crecer: sobrecarga progresiva de volumen por defecto.
const int defaultWeeklyStep = 1;

/// Límite del ajuste de una semana, en series.
const int maxWeeklyStep = 2;

// ── Feedback por músculo ───────────────────────────────────────────────────

enum Pump {
  low('Poco'),
  moderate('Bien'),
  high('Mucho');

  const Pump(this.label);
  final String label;
}

/// ¿Cómo llegaste a esta sesión desde la anterior de ese músculo?
enum Recovery {
  early('Recuperado de sobra'),
  onTime('Justo a tiempo'),
  stillSore('Aún con agujetas');

  const Recovery(this.label);
  final String label;
}

enum Performance {
  worse('Peor'),
  same('Igual'),
  better('Mejor');

  const Performance(this.label);
  final String label;
}

class MuscleFeedback {
  const MuscleFeedback({
    required this.sessionId,
    required this.muscle,
    required this.pump,
    required this.recovery,
    required this.performance,
    required this.recordedAt,
  });

  final String sessionId;
  final Muscle muscle;
  final Pump pump;
  final Recovery recovery;
  final Performance performance;
  final DateTime recordedAt;
}

/// Cuántas series semanales sumar (+) o quitar (−) a un músculo por una
/// valoración. Lógica: el rendimiento y la recuperación mandan (son señales
/// de que el volumen supera lo que recuperas); el bombeo solo matiza cuando
/// la recuperación sobra. Es la idea de la autorregulación de RP
/// (práctica de entrenadores); los números son del motor.
Recommendation<int> volumeStep(MuscleFeedback f) {
  final inputs = <String, Object>{
    'bombeo': f.pump.label,
    'recuperación': f.recovery.label,
    'rendimiento': f.performance.label,
  };
  const evidence = [Sources.rpAutoregulation, Sources.engine];
  final name = f.muscle.label;

  Recommendation<int> r(int step, String id, String why) => Recommendation(
        step,
        Explanation(ruleId: 'volume.feedback.$id', summary: why, inputs: inputs, evidence: evidence),
      );

  if (f.recovery == Recovery.stillSore && f.performance == Performance.worse) {
    return r(-2, 'overreached', '$name: llegaste con agujetas y rendiste peor. '
        'El volumen supera lo que recuperas: −2 series la próxima semana.');
  }
  if (f.recovery == Recovery.stillSore || f.performance == Performance.worse) {
    return r(-1, 'strained', '$name: ${f.recovery == Recovery.stillSore ? 'llegaste con agujetas' : 'rendiste peor'}. '
        'Se baja 1 serie para que recuperes.');
  }
  if (f.recovery == Recovery.early && f.pump == Pump.low) {
    return r(2, 'room', '$name: te recuperas de sobra y apenas notas el bombeo. '
        'Hay margen: +2 series.');
  }
  if (f.recovery == Recovery.early || f.performance == Performance.better) {
    return r(1, 'progress', '$name: ${f.recovery == Recovery.early ? 'te recuperas de sobra' : 'rindes mejor'}. '
        '+1 serie: sobrecarga de volumen.');
  }
  return r(0, 'hold', '$name: recuperas justo y rindes igual. Se mantiene el volumen.');
}

// ── Objetivo de la semana ─────────────────────────────────────────────────

class MuscleTarget {
  const MuscleTarget({
    required this.muscle,
    required this.priority,
    required this.sets,
    required this.max,
    required this.offset,
    required this.why,
  });

  final Muscle muscle;
  final MusclePriority priority;

  /// Series semanales que el plan intenta dar esta semana. En "Mínimo" es 0:
  /// no se programa trabajo directo.
  final double sets;

  /// Techo del rango (más no se programa).
  final double max;

  /// Ajuste acumulado del bloque respecto al punto de partida (Crecer).
  final int offset;
  final Explanation why;
}

/// Objetivo de series de cada músculo para la semana de [now], según su
/// prioridad, tu nivel y lo que avanzó el bloque.
///
/// En Crecer: punto de partida del nivel + un paso por cada semana dura ya
/// completada del bloque. El paso es el del feedback de esa semana (el más
/// reciente por músculo) o [defaultWeeklyStep] si no valoraste. El total se
/// mantiene entre `start − 2` y el techo. Cada bloque empieza de cero.
Map<Muscle, MuscleTarget> weeklyTargets({
  required Map<Muscle, MusclePriority> priorities,
  required TrainingLevel level,
  required BlockWeek week,
  required DateTime now,
  Iterable<MuscleFeedback> feedback = const [],
  VolumeRange? growRange,
}) {
  final grow = growRange ?? growRanges[level]!;
  // Lunes de la semana 1 del bloque actual.
  final monday = DateTime(now.year, now.month, now.day - (now.weekday - DateTime.monday));
  final blockMonday = DateTime(monday.year, monday.month, monday.day - 7 * (week.week - 1));
  final hardWeeksDone = week.isDeload ? week.length - 1 : week.week - 1;

  final out = <Muscle, MuscleTarget>{};
  for (final m in Muscle.values) {
    final p = priorities[m] ?? defaultPriorities[m]!;
    switch (p) {
      case MusclePriority.minimum:
        out[m] = MuscleTarget(
          muscle: m,
          priority: p,
          sets: 0,
          max: double.infinity,
          offset: 0,
          why: Explanation(
            ruleId: 'priority.minimum',
            summary: '${_cap(m.label)}: Mínimo. Sin ejercicios directos; '
                'lo trabajan otros ejercicios de forma indirecta.',
            inputs: {'prioridad': p.label},
            evidence: const [Sources.engine],
          ),
        );
      case MusclePriority.maintain:
        out[m] = MuscleTarget(
          muscle: m,
          priority: p,
          sets: maintainRange.start,
          max: maintainRange.max,
          offset: 0,
          why: Explanation(
            ruleId: 'priority.maintain',
            summary: '${_cap(m.label)}: Mantener, ${maintainRange.start.toInt()}–'
                '${maintainRange.max.toInt()} series. Con ~1/3 del volumen '
                'habitual se conserva el músculo y liberas recuperación para lo prioritario.',
            inputs: {'prioridad': p.label},
            evidence: const [Sources.bickel2011, Sources.engine],
          ),
        );
      case MusclePriority.grow:
        var offset = 0;
        final steps = <String>[];
        for (var w = 0; w < hardWeeksDone; w++) {
          final from = DateTime(blockMonday.year, blockMonday.month, blockMonday.day + 7 * w);
          final to = DateTime(from.year, from.month, from.day + 7);
          final rated = [
            for (final f in feedback)
              if (f.muscle == m && !f.recordedAt.isBefore(from) && f.recordedAt.isBefore(to)) f,
          ]..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
          final step = rated.isEmpty
              ? defaultWeeklyStep
              : volumeStep(rated.last).value.clamp(-maxWeeklyStep, maxWeeklyStep);
          steps.add(step >= 0 ? '+$step' : '$step');
          offset = (offset + step)
              .clamp(-growFloorBelowStart, (grow.max - grow.start).toInt());
        }
        final sets = grow.start + offset;
        out[m] = MuscleTarget(
          muscle: m,
          priority: p,
          sets: sets,
          max: grow.max,
          offset: offset,
          why: Explanation(
            ruleId: 'priority.grow',
            summary: '${_cap(m.label)}: Crecer. Empiezas el bloque con '
                '${grow.start.toInt()} series y ${steps.isEmpty ? 'esta es la primera semana' : 'el bloque va ${steps.join(' ')}'}'
                ': ${sets.toInt()} series esta semana (techo ${grow.max.toInt()}).',
            inputs: {
              'prioridad': p.label,
              'nivel': level.label,
              'inicio': grow.start,
              'ajuste': offset,
              'semana': week.week,
            },
            evidence: const [Sources.schoenfeld2017Volume, Sources.pelland2024, Sources.rpAutoregulation],
          ),
        );
    }
  }
  return out;
}

/// Demasiados músculos en Crecer: aviso explicable, o null si está bien.
/// A un novato no se le avisa: con poco volumen todo crece a la vez, y
/// especializar le aporta poco.
Explanation? focusWarning(Map<Muscle, MusclePriority> priorities, {TrainingLevel? level}) {
  if (level == TrainingLevel.novice) return null;
  final n = priorities.values.where((p) => p == MusclePriority.grow).length;
  if (n <= focusedGrowMuscles) return null;
  return Explanation(
    ruleId: 'priority.too_many',
    summary: 'Tienes $n músculos en Crecer. Especializar es elegir: con más de '
        '$focusedGrowMuscles, el volumen extra se reparte tanto que cada uno '
        'crece menos. Pasa algunos a Mantener durante este bloque y rótalos en el siguiente.',
    inputs: {'en_crecer': n, 'recomendado': focusedGrowMuscles},
    evidence: const [Sources.engine],
  );
}

// ── Rendimiento medido ────────────────────────────────────────────────────

/// Cambio mínimo de la mejor serie para llamarlo "mejor" o "peor" y no ruido.
const double performanceNoisePct = 2.5;

/// Sugerencia de "rendimiento" para [muscle] a partir de tus series: compara
/// la mejor serie de hoy de cada ejercicio (e1RM de Epley con reps + RIR)
/// con la de la sesión anterior de ese ejercicio. null si no hay con qué
/// comparar. Así el feedback no depende solo de la sensación.
Recommendation<Performance>? measuredPerformance({
  required Muscle muscle,
  required String sessionId,
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
}) {
  final changes = <double>[];
  final byExercise = <String, List<WorkSet>>{};
  for (final s in history) {
    if (s.isWarmup || s.reps == 0 || s.loadKg <= 0) continue;
    if ((s.rir ?? 0) > hardSetMaxRir) continue;
    final p = exercises[s.exerciseId];
    if (p == null || !p.primary.contains(muscle)) continue;
    (byExercise[s.exerciseId] ??= []).add(s);
  }
  for (final sets in byExercise.values) {
    final sessions = groupBySession(sets);
    final i = sessions.indexWhere((g) => g.first.sessionId == sessionId);
    if (i < 1) continue;
    double best(List<WorkSet> g) =>
        g.map((s) => epley(s.loadKg, math.max(1, s.reps + (s.rir ?? 0)))).reduce(math.max);
    final before = best(sessions[i - 1]);
    changes.add((best(sessions[i]) - before) / before * 100);
  }
  if (changes.isEmpty) return null;
  final avg = changes.reduce((a, b) => a + b) / changes.length;
  final value = avg >= performanceNoisePct
      ? Performance.better
      : avg <= -performanceNoisePct
          ? Performance.worse
          : Performance.same;
  return Recommendation(
    value,
    Explanation(
      ruleId: 'performance.measured',
      summary: '${_cap(muscle.label)}: tu mejor serie ${avg >= 0 ? 'subió' : 'bajó'} '
          '${avg.abs().toStringAsFixed(1)} % frente a la sesión anterior '
          '(${changes.length} ejercicio${changes.length == 1 ? '' : 's'}).',
      inputs: {'cambio_pct': double.parse(avg.toStringAsFixed(1)), 'umbral_pct': performanceNoisePct},
      evidence: const [Sources.epley1985, Sources.engine],
    ),
  );
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
