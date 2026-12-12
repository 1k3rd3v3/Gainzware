import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/library/plan_preferences.dart';
import 'package:gainzware/library/planner.dart';

import 'split_planner_test.dart' show loadLibrary, loadSplits;

void main() {
  final library = loadLibrary();
  final catalog = loadSplits(library);
  const home = {Equipment.dumbbells, Equipment.flatBench, Equipment.step};
  const level = engine.TrainingLevel.intermediate;
  const firstWeek = engine.BlockWeek(week: 1, length: 6, rirShift: 0, setFactor: 1);

  Map<engine.Muscle, engine.MuscleTarget> targets(Map<engine.Muscle, engine.MusclePriority> p) =>
      engine.weeklyTargets(priorities: p, level: level, week: firstWeek, now: DateTime(2026, 11, 2));

  PlanBuild build(PlanPreferences prefs, {String split = 'full_body_3', int days = 3}) => buildPlan(
        split: catalog.byId[split]!,
        library: library,
        owned: home,
        level: level,
        preferences: prefs,
        targets: targets(prefs.priorities),
        sessionsPerWeek: days,
      );

  test('los músculos en Crecer llegan a su objetivo si hay tiempo', () {
    final plan = build(const PlanPreferences(sessionMinutes: null));
    for (final MapEntry(key: m, value: t) in plan.targets.entries) {
      if (t.priority != engine.MusclePriority.grow) continue;
      expect(plan.volume[m], greaterThanOrEqualTo(t.sets - volumeTolerance), reason: m.label);
      expect(plan.volume[m], lessThanOrEqualTo(t.max + 1), reason: m.label);
    }
  });

  test('especializar: bíceps en Crecer y el resto en Mantener da más bíceps que pecho', () {
    final prefs = PlanPreferences(sessionMinutes: null, priorities: {
      for (final m in engine.Muscle.values)
        m: m == engine.Muscle.biceps ? engine.MusclePriority.grow : engine.MusclePriority.maintain,
    });
    final plan = build(prefs);
    expect(plan.volume[engine.Muscle.biceps]!, greaterThanOrEqualTo(12 - volumeTolerance));
    expect(plan.volume[engine.Muscle.chest]!, lessThan(plan.volume[engine.Muscle.biceps]!));
    expect(plan.volume[engine.Muscle.chest]!, lessThanOrEqualTo(maintainCeiling));
  });

  test('Mínimo: no quedan ejercicios cuyo único principal sea ese músculo', () {
    final plan = build(const PlanPreferences());
    for (final s in plan.routines.expand((r) => r.slots)) {
      expect(s.exercise.primary, isNot({engine.Muscle.frontDelts}), reason: s.exercise.id);
    }
  });

  test('por defecto, 60 minutos por sesión', () {
    expect(const PlanPreferences().sessionMinutes, defaultPlanMinutes);
    for (final r in build(const PlanPreferences()).routines) {
      expect(r.minutes, lessThanOrEqualTo(defaultPlanMinutes), reason: r.name);
    }
  });

  test('tiempo: ninguna sesión pasa de los minutos elegidos y se avisa', () {
    final plan = build(const PlanPreferences(sessionMinutes: 45));
    for (final r in plan.routines) {
      expect(r.minutes, lessThanOrEqualTo(45), reason: r.name);
    }
    expect(plan.notes.map((n) => n.ruleId), contains('plan.time_trim'));
  });

  test('vetado: nunca aparece', () {
    final all = build(const PlanPreferences()).routines.expand((r) => r.slots).map((s) => s.exercise.id).toSet();
    final banned = all.first;
    final plan = build(PlanPreferences(banned: {banned}));
    expect(plan.routines.expand((r) => r.slots).map((s) => s.exercise.id), isNot(contains(banned)));
  });

  test('molestia de hombro: menos ejercicios que lo cargan y los que quedan van con RIR +1', () {
    int count(PlanBuild p) => p.routines
        .expand((r) => r.slots)
        .where((s) => s.exercise.stresses(JointArea.shoulder))
        .length;
    final normal = build(const PlanPreferences());
    final sore = build(const PlanPreferences(joints: {JointArea.shoulder}));
    expect(count(sore), lessThanOrEqualTo(count(normal)));
    for (final s in sore.routines.expand((r) => r.slots)) {
      if (!s.exercise.stresses(JointArea.shoulder)) continue;
      expect(s.caution, contains(JointArea.shoulder));
      expect(s.prescription().targetRir, s.targetRir + PlannedSlot.cautionRirBonus);
    }
  });

  test('favorito del mismo patrón ocupa el lugar del de la plantilla', () {
    final base = generateRoutines(split: catalog.byId['full_body_3']!, library: library, owned: home, level: level);
    final original = base.first.slots.first.exercise;
    final fav = rankedSubstitutes(original, library.availableWith(home))
        .where((e) => e.pattern == original.pattern)
        .where((e) => !base.expand((r) => r.slots).any((s) => s.exercise.id == e.id))
        .firstOrNull;
    if (fav == null) return; // sin alternativa del mismo patrón en casa
    final routines = generateRoutines(
      split: catalog.byId['full_body_3']!,
      library: library,
      owned: home,
      level: level,
      preferences: PlanPreferences(favorites: {fav.id}),
    );
    expect(routines.expand((r) => r.slots).map((s) => s.exercise.id), contains(fav.id));
  });

  test('es determinista', () {
    List<String> ids() => build(const PlanPreferences(sessionMinutes: 60))
        .routines
        .expand((r) => r.slots)
        .map((s) => '${s.exercise.id}×${s.sets}')
        .toList();
    expect(ids(), ids());
  });
}

final maintainCeiling = engine.maintainRange.max + volumeTolerance;
