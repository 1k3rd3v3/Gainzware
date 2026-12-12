import '../../app/format.dart';
import '../../app/services.dart';
import '../../data/plan_repository.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/planner.dart';
import '../../library/split.dart';

enum DayStatus { done, missed, today, planned, rest }

class PlanDay {
  const PlanDay({required this.date, required this.status, this.routine});
  final DateTime date;
  final DayStatus status;

  /// Rutina prevista (hoy y días futuros de entrenamiento).
  final PlannedRoutine? routine;
}

/// Todo lo que las pantallas necesitan saber del plan en un momento dado.
/// Se calcula a partir de la base de datos; no guarda estado propio.
class PlanSnapshot {
  PlanSnapshot({
    required this.settings,
    required this.split,
    required this.routines,
    required this.block,
    required this.deload,
    required this.sessionsBeforeToday,
    required this.trainedToday,
    required this.isTrainingDay,
    required this.checkin,
    required this.readiness,
    required this.week,
    required this.volume,
    required this.plannedSoFar,
    required this.doneSoFar,
    required this.build,
    required this.feedback,
  });

  final PlanSettings settings;
  final TrainingSplit split;
  final List<PlannedRoutine> routines;
  final Recommendation<BlockWeek> block;
  final Recommendation<bool> deload;
  final int sessionsBeforeToday;
  final bool trainedToday;

  /// Hoy es uno de tus días de entrenamiento.
  final bool isTrainingDay;
  final Checkin? checkin;
  final Recommendation<ReadinessAdjustment> readiness;
  final List<PlanDay> week;
  final Map<Muscle, double> volume;

  /// Adherencia del bloque: días de entrenamiento previstos hasta ayer y
  /// cuántos de ellos entrenaste. Criterio de éxito: ≥85 % (CLAUDE.md).
  final int plannedSoFar;
  final int doneSoFar;

  /// El plan equilibrado hacia tus prioridades (objetivos y avisos).
  final PlanBuild build;

  /// Tu feedback por músculo de las últimas semanas.
  final List<MuscleFeedback> feedback;

  Map<Muscle, MuscleTarget> get targets => build.targets;

  double? get adherence => plannedSoFar == 0 ? null : doneSoFar / plannedSoFar;

  /// La rutina de hoy: la que sigue a tus sesiones de días anteriores. Se
  /// mantiene durante toda la sesión de hoy, aunque ya hayas guardado series.
  PlannedRoutine get todayRoutine => routines[
      routineIndex(sessionsDone: sessionsBeforeToday, routineCount: routines.length)];

  /// La próxima rutina pendiente: si hoy ya entrenaste, la siguiente.
  PlannedRoutine get nextRoutine => routines[routineIndex(
        sessionsDone: sessionsBeforeToday + (trainedToday ? 1 : 0),
        routineCount: routines.length,
      )];

  /// La rutina para entrenar ahora: la de hoy en un día de entrenamiento; la
  /// próxima pendiente si hoy es descanso y aun así quieres entrenar.
  PlannedRoutine get sessionRoutine => isTrainingDay ? todayRoutine : nextRoutine;

  /// Prescripción de hoy: la del plan, ajustada por la semana del bloque y
  /// por cómo llegas.
  Prescription prescriptionFor(PlannedSlot slot) => slot.prescription(
        rirShift: block.value.rirShift + readiness.value.rirDelta,
        setFactor: block.value.setFactor,
      );
}

Future<PlanSnapshot?> loadPlanSnapshot(AppServices s, {DateTime? at}) async {
  final now = at ?? DateTime.now();
  final settings = await s.plans.load();
  if (settings == null) return null;
  final split = s.splits.byId[settings.splitId];
  if (split == null) return null; // división retirada: se elige otra
  final profile = await s.profiles.load();
  final history = await s.training.activeSets();
  final checkin = await s.plans.checkinFor(now);

  final block = blockWeek(blockStart: settings.blockStart, now: now, level: settings.level);
  final feedback = await s.plans.feedback(since: DateTime(now.year, now.month, now.day - 7 * 8));
  final prefs = settings.preferences;
  final build = buildPlan(
    split: split,
    library: s.library,
    owned: profile?.activeEquipment ?? AthleteProfile.homeEquipment,
    level: settings.level,
    preferences: prefs,
    targets: weeklyTargets(
      priorities: prefs.priorities,
      level: settings.level,
      week: block.value,
      now: now,
      feedback: feedback,
      growRange: switch (prefs.recovery) {
        final r? => personalGrowRange(level: settings.level, profile: r, age: profile?.ageOn(now)).value,
        null => null,
      },
    ),
    sessionsPerWeek: settings.weekdays.length,
  );
  final routines = build.routines;
  final today = startOfDay(now);
  final blockStart = startOfDay(settings.blockStart);
  final before = sessionsDone(
    [for (final w in history) if (w.performedAt.isBefore(today)) w],
    since: blockStart,
  );
  final trainedDays = {
    for (final w in history)
      if (!w.isWarmup) dayKey(w.performedAt),
  };
  final trainedToday = trainedDays.contains(dayKey(now));

  // Semana de lunes a domingo, con la rutina prevista en los días futuros.
  final monday = startOfWeek(now);
  final week = <PlanDay>[];
  var upcoming = before + (trainedToday ? 1 : 0);
  for (var i = 0; i < 7; i++) {
    final date = DateTime(monday.year, monday.month, monday.day + i);
    final key = dayKey(date);
    final isTraining = settings.weekdays.contains(date.weekday);
    final isToday = key == dayKey(now);
    final isPast = date.isBefore(today);
    // Antes de crear el plan no hubo días "fallados".
    final beforePlan = date.isBefore(blockStart);
    if (trainedDays.contains(key)) {
      week.add(PlanDay(date: date, status: DayStatus.done));
    } else if (isToday && isTraining) {
      week.add(PlanDay(
        date: date,
        status: DayStatus.today,
        routine: routines[routineIndex(sessionsDone: upcoming++, routineCount: routines.length)],
      ));
    } else if (isTraining && !isPast) {
      week.add(PlanDay(
        date: date,
        status: DayStatus.planned,
        routine: routines[routineIndex(sessionsDone: upcoming++, routineCount: routines.length)],
      ));
    } else {
      week.add(PlanDay(
        date: date,
        status: isTraining && isPast && !beforePlan ? DayStatus.missed : DayStatus.rest,
      ));
    }
  }

  // Adherencia: días previstos desde el inicio del bloque hasta ayer.
  var planned = 0, done = 0;
  for (var d = blockStart; d.isBefore(today); d = DateTime(d.year, d.month, d.day + 1)) {
    if (!settings.weekdays.contains(d.weekday)) continue;
    planned++;
    if (trainedDays.contains(dayKey(d))) done++;
  }

  return PlanSnapshot(
    settings: settings,
    split: split,
    routines: routines,
    block: block,
    deload: deloadSignal(history: history, exercises: s.library.profiles, now: now),
    sessionsBeforeToday: before,
    trainedToday: trainedToday,
    isTrainingDay: settings.weekdays.contains(now.weekday),
    checkin: checkin,
    readiness: readiness(checkin),
    week: week,
    volume: build.volume,
    plannedSoFar: planned,
    doneSoFar: done,
    build: build,
    feedback: feedback,
  );
}
