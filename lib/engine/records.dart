/// Récords personales. Fundamento: docs/science/motor-v1.md, "Récords".
///
/// Un récord es una serie que ninguna anterior "domina": ninguna tuvo a la
/// vez igual o más peso Y igual o más repeticiones. Sirve igual para
/// aislamiento (donde no se calcula 1RM) y para peso corporal (peso 0: solo
/// cuentan las repeticiones).
library;

import 'e1rm.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';

bool _dominates(WorkSet a, WorkSet b) => a.loadKg >= b.loadKg && a.reps >= b.reps;

/// ¿Es [set] un récord frente a las series [earlier] del mismo ejercicio?
Recommendation<bool> isPersonalRecord(WorkSet set, Iterable<WorkSet> earlier) {
  final previous = [
    for (final e in earlier)
      if (!e.isWarmup && e.exerciseId == set.exerciseId) e,
  ];
  final record = !set.isWarmup && set.reps > 0 && !previous.any((e) => _dominates(e, set));
  return Recommendation(
    record,
    Explanation(
      ruleId: record ? 'records.new' : 'records.none',
      summary: record
          ? previous.isEmpty
              ? 'Primera serie registrada: es tu marca de partida.'
              : 'Récord: nunca habías hecho ${set.reps} repeticiones con ${_kg(set.loadKg)} o más.'
          : 'Ya habías hecho al menos ${set.reps} repeticiones con ${_kg(set.loadKg)} o más.',
      inputs: {'kg': set.loadKg, 'reps': set.reps, 'series_previas': previous.length},
      evidence: const [Sources.engine],
    ),
  );
}

/// Tus mejores marcas: las series que ninguna otra supera en peso y en
/// repeticiones a la vez, de menos a más peso (p. ej. 8 kg × 12, 9 kg × 10,
/// 10 kg × 7). Si dos empatan, queda la más antigua.
List<WorkSet> recordFrontier(Iterable<WorkSet> history) {
  final sets = [for (final s in history) if (!s.isWarmup && s.reps > 0) s];
  final front = <WorkSet>[];
  for (final s in sets) {
    final beaten = sets.any((o) =>
        !identical(o, s) &&
        _dominates(o, s) &&
        (o.loadKg > s.loadKg || o.reps > s.reps || o.performedAt.isBefore(s.performedAt)));
    if (!beaten) front.add(s);
  }
  front.sort((a, b) => a.loadKg.compareTo(b.loadKg));
  return front;
}

/// Mejor e1RM de cada sesión (solo series válidas para estimarlo), en orden.
List<(DateTime, double)> e1rmBySession(Iterable<WorkSet> history) {
  final out = <(DateTime, double)>[];
  for (final session in groupBySession(history.where((s) => !s.isWarmup))) {
    double? best;
    for (final s in session) {
      final e = estimateFromSet(s);
      if (e != null && (best == null || e.kg > best)) best = e.kg;
    }
    if (best != null) out.add((session.first.performedAt, best));
  }
  return out;
}

String _kg(double v) => v == 0 ? 'peso corporal' : '${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)} kg';
