/// Sobrecarga progresiva automática: qué peso y cuántas repeticiones hacer
/// la próxima sesión de un ejercicio.
/// Fundamento: docs/science/motor-v1.md#progresion
library;

import 'dart:math' as math;

import 'e1rm.dart';
import 'evidence.dart';
import 'explanation.dart';
import 'models.dart';

/// Margen aceptado respecto al RIR objetivo: si apuntabas a RIR 2 y quedaste
/// en RIR 1, cuenta como cumplido; en RIR 0, no.
const int rirTolerance = 1;

/// Sesiones seguidas por debajo del rango antes de bajar el peso.
/// Un solo mal día (sueño, estrés) no debe cambiar el plan.
const int failedSessionsBeforeLoadDrop = 2;

/// Límite al extender el rango cuando no hay un peso mayor disponible.
/// La hipertrofia ocurre en un rango amplio de repeticiones si las series
/// terminan cerca del fallo (Schoenfeld 2021, Refalo 2023).
const int maxExtendedReps = 30;

class Prescription {
  Prescription({
    required this.exerciseId,
    required this.repMin,
    required this.repMax,
    required this.targetRir,
    required this.sets,
  }) {
    if (repMin < 1 || repMax < repMin) {
      throw ArgumentError('Rango de repeticiones inválido: $repMin–$repMax');
    }
    if (targetRir < 0 || targetRir > 5) {
      throw ArgumentError.value(targetRir, 'targetRir', 'debe estar entre 0 y 5');
    }
    if (sets < 1) throw ArgumentError.value(sets, 'sets', 'mínimo 1');
  }

  final String exerciseId;
  final int repMin;
  final int repMax;
  final int targetRir;
  final int sets;
}

/// Los pesos que realmente tienes disponibles (p. ej. tus mancuernas).
/// Pesos típicos de un gimnasio comercial (suposición hasta conocer el
/// tuyo): mancuernas fijas de 2 en 2 kg hasta 50 kg; barra olímpica de
/// 20 kg con discos desde 1,25 kg (saltos de 2,5 kg).
const double gymDumbbellMinKg = 2;
const double gymDumbbellMaxKg = 50;
const double gymDumbbellStepKg = 2;
const double gymBarbellMinKg = 20;
const double gymBarbellMaxKg = 200;
const double gymBarbellStepKg = 2.5;

class LoadLadder {
  LoadLadder(Iterable<double> available)
      : loadsKg = List.unmodifiable(available.toSet().toList()..sort()) {
    if (loadsKg.isEmpty) throw ArgumentError('No hay pesos disponibles');
    // 0 = solo peso corporal (sin carga externa).
    if (loadsKg.first < 0) throw ArgumentError('Los pesos no pueden ser negativos');
  }

  /// Pesos de [minKg] a [maxKg] en pasos de [stepKg] (mancuernas fijas o
  /// barra del gimnasio).
  factory LoadLadder.range({required double minKg, required double maxKg, required double stepKg}) {
    if (minKg < 0 || maxKg < minKg || stepKg <= 0) {
      throw ArgumentError('Rango inválido: $minKg–$maxKg kg de $stepKg en $stepKg');
    }
    final n = ((maxKg - minKg) / stepKg).floor();
    return LoadLadder([for (var i = 0; i <= n; i++) ((minKg + i * stepKg) * 100).roundToDouble() / 100]);
  }

  /// Pesos posibles con mancuernas ajustables: maneral + pares de discos.
  /// Cada disco va con su gemelo en el otro extremo, porque una mancuerna
  /// desbalanceada cambia la técnica y es insegura.
  ///
  /// [plates]: peso del disco → cuántos tienes EN TOTAL.
  /// [dumbbells]: 2 si usas un par idéntico (press, remo con ambas manos);
  /// 1 si juntas todo en una sola (goblet squat, remo a una mano).
  /// Los discos sobrantes que no forman pareja se ignoran.
  factory LoadLadder.fromAdjustableDumbbells({
    required double handleKg,
    required Map<double, int> plates,
    int dumbbells = 2,
  }) {
    if (handleKg <= 0) throw ArgumentError.value(handleKg, 'handleKg');
    if (dumbbells != 1 && dumbbells != 2) {
      throw ArgumentError.value(dumbbells, 'dumbbells', 'debe ser 1 o 2');
    }
    for (final MapEntry(key: weight, value: count) in plates.entries) {
      if (weight <= 0 || count < 0) {
        throw ArgumentError('Disco inválido: $count × $weight kg');
      }
    }

    // Pares disponibles por mancuerna para cada tipo de disco.
    final pairs = [
      for (final MapEntry(key: weight, value: count) in plates.entries)
        (weight: weight, pairs: count ~/ (2 * dumbbells)),
    ];

    // Todas las combinaciones: de cada tipo, entre 0 y los pares disponibles.
    var sums = <double>{0};
    for (final plate in pairs) {
      sums = {
        for (final s in sums)
          for (var k = 0; k <= plate.pairs; k++) s + 2 * k * plate.weight,
      };
    }
    // Redondeo a centésimas para que 0.1 + 0.2 no cree pesos "distintos".
    return LoadLadder(
      sums.map((s) => ((handleKg + s) * 100).roundToDouble() / 100),
    );
  }

  final List<double> loadsKg;

  double? nextAbove(double kg) {
    for (final load in loadsKg) {
      if (load > kg + 1e-9) return load;
    }
    return null;
  }

  double? nextBelow(double kg) {
    for (final load in loadsKg.reversed) {
      if (load < kg - 1e-9) return load;
    }
    return null;
  }
}

enum ProgressionAction {
  /// Sin historial: elegir un peso inicial.
  calibrate,

  /// Mismo peso, una repetición más.
  addReps,

  /// Subir al siguiente peso disponible.
  increaseLoad,

  /// El siguiente peso es un salto demasiado grande (o no existe):
  /// seguir sumando repeticiones por encima del rango.
  extendRepRange,

  /// Repetir lo mismo.
  hold,

  /// Bajar al peso anterior.
  decreaseLoad,
}

class NextTarget {
  const NextTarget({required this.action, this.loadKg, this.targetReps});

  final ProgressionAction action;
  final double? loadKg;
  final int? targetReps;
}

/// Doble progresión autorregulada por RIR:
/// 1. Dentro del rango, suma repeticiones.
/// 2. Cuando todas las series llegan al tope con el RIR objetivo, sube el peso.
/// 3. Antes de subir, predice cuántas reps harías con el nuevo peso; si
///    quedarías por debajo del rango, el salto es demasiado grande.
Recommendation<NextTarget> nextTarget({
  required Prescription prescription,
  required Iterable<WorkSet> history,
  required LoadLadder ladder,
}) {
  final p = prescription;
  final sessions = groupBySession(
    history.where((s) => s.exerciseId == p.exerciseId && !s.isWarmup),
  );

  if (sessions.isEmpty) {
    return Recommendation(
      const NextTarget(action: ProgressionAction.calibrate),
      Explanation(
        ruleId: 'progression.calibrate',
        summary: 'Aún no hay series de este ejercicio. Elige un peso con el que '
            'logres ${p.repMin}–${p.repMax} repeticiones dejando unas '
            '${p.targetRir} en reserva; el motor ajusta desde ahí.',
        evidence: const [Sources.helms2016],
      ),
    );
  }

  final last = sessions.last;
  final load = _topLoad(last);
  final topSets = last.where((s) => s.loadKg == load).toList();
  final minReps = topSets.map((s) => s.reps).reduce(math.min);
  final inputs = <String, Object>{
    'carga_kg': load,
    'reps_minimas_ultima_sesion': minReps,
    'series_hechas': topSets.length,
    'series_prescritas': p.sets,
    'rango': '${p.repMin}–${p.repMax}',
    'rir_objetivo': p.targetRir,
  };

  // 1. Fallo repetido → bajar peso.
  final recent = sessions.length >= failedSessionsBeforeLoadDrop
      ? sessions.sublist(sessions.length - failedSessionsBeforeLoadDrop)
      : const <List<WorkSet>>[];
  final repeatedFailure = recent.isNotEmpty &&
      recent.every((s) => _topLoad(s) == load && _belowRange(s, p));
  if (repeatedFailure) {
    final lower = ladder.nextBelow(load);
    if (lower != null) {
      return Recommendation(
        NextTarget(
          action: ProgressionAction.decreaseLoad,
          loadKg: lower,
          targetReps: p.repMin,
        ),
        Explanation(
          ruleId: 'progression.decrease_load',
          summary: 'En las últimas $failedSessionsBeforeLoadDrop sesiones con '
              '${_kg(load)} no llegaste a ${p.repMin} repeticiones. Baja a '
              '${_kg(lower)} para volver al rango y seguir progresando desde ahí.',
          inputs: inputs,
          evidence: const [Sources.doubleProgression, Sources.engine],
        ),
      );
    }
    return Recommendation(
      NextTarget(action: ProgressionAction.hold, loadKg: load, targetReps: p.repMin),
      Explanation(
        ruleId: 'progression.hold_no_lighter_load',
        summary: 'Llevas $failedSessionsBeforeLoadDrop sesiones por debajo de '
            '${p.repMin} repeticiones, pero no tienes un peso menor. Usa una '
            'variante más fácil del ejercicio o baja el rango de repeticiones.',
        inputs: inputs,
        evidence: const [Sources.engine],
      ),
    );
  }

  // 2. Un solo mal día → repetir.
  if (_belowRange(last, p)) {
    return Recommendation(
      NextTarget(action: ProgressionAction.hold, loadKg: load, targetReps: p.repMin),
      Explanation(
        ruleId: 'progression.hold_after_bad_session',
        summary: 'La última sesión quedó por debajo de ${p.repMin} repeticiones. '
            'Un solo mal día no cambia el plan: repite ${_kg(load)}.',
        inputs: inputs,
        evidence: const [Sources.engine],
      ),
    );
  }

  final repsAtTop = topSets.every((s) => s.reps >= p.repMax);
  final effortOk = topSets.every(
    (s) => (s.rir ?? p.targetRir) >= p.targetRir - rirTolerance,
  );
  final allSetsDone = topSets.length >= p.sets;

  // 3. Llegaste al tope, pero demasiado cerca del fallo → consolidar.
  if (repsAtTop && !effortOk) {
    return Recommendation(
      NextTarget(action: ProgressionAction.hold, loadKg: load, targetReps: p.repMax),
      Explanation(
        ruleId: 'progression.hold_effort_too_high',
        summary: 'Llegaste a ${p.repMax} repeticiones, pero casi al fallo. '
            'Repite ${_kg(load)} hasta lograrlo dejando unas ${p.targetRir} en '
            'reserva; así el siguiente peso no será un salto al vacío.',
        inputs: inputs,
        evidence: const [Sources.helms2016, Sources.zourdos2016],
      ),
    );
  }

  // 4. Tope del rango con todas las series → intentar subir el peso.
  if (repsAtTop && allSetsDone) {
    final next = ladder.nextAbove(load);
    final extendTo = math.min(minReps + 1, maxExtendedReps);

    if (next == null) {
      if (minReps >= maxExtendedReps) {
        return Recommendation(
          NextTarget(action: ProgressionAction.hold, loadKg: load, targetReps: minReps),
          Explanation(
            ruleId: 'progression.ceiling_reached',
            summary: 'Ya haces $minReps repeticiones con tu peso más alto. '
                'Agrega una serie o cambia a una variante más difícil '
                '(p. ej. una sola pierna o un tempo más lento).',
            inputs: inputs,
            evidence: const [Sources.schoenfeld2021Loading],
          ),
        );
      }
      return Recommendation(
        NextTarget(
          action: ProgressionAction.extendRepRange,
          loadKg: load,
          targetReps: extendTo,
        ),
        Explanation(
          ruleId: 'progression.extend_no_heavier_load',
          summary: '${_kg(load)} es tu peso más alto disponible. Sigue sumando '
              'repeticiones ($extendTo): el músculo crece en un rango amplio '
              'de repeticiones si terminas cerca del fallo.',
          inputs: inputs,
          evidence: const [Sources.schoenfeld2021Loading, Sources.refalo2023],
        ),
      );
    }

    // e1RM de la serie más débil: la predicción queda conservadora.
    final weakest = topSets.reduce(
      (a, b) => _repsToFailure(a, p) <= _repsToFailure(b, p) ? a : b,
    );
    final e1rm = epley(load, _repsToFailure(weakest, p));
    // El 1e-9 evita que un 7.9999999 por redondeo se convierta en 7.
    final predictedReps =
        (repsToFailureAt(e1rmKg: e1rm, loadKg: next) - p.targetRir + 1e-9).floor();
    final jumpPct = ((next / load - 1) * 100).round();
    inputs['siguiente_carga_kg'] = next;
    inputs['salto_pct'] = jumpPct;
    inputs['reps_predichas'] = predictedReps;

    if (predictedReps < p.repMin) {
      return Recommendation(
        NextTarget(
          action: ProgressionAction.extendRepRange,
          loadKg: load,
          targetReps: extendTo,
        ),
        Explanation(
          ruleId: 'progression.extend_jump_too_big',
          summary: 'Pasar a ${_kg(next)} es un salto del $jumpPct %: estimamos '
              'que solo harías $predictedReps repeticiones (menos de '
              '${p.repMin}). Primero sube a $extendTo repeticiones con '
              '${_kg(load)}; cuando seas más fuerte, el salto será posible.',
          inputs: inputs,
          evidence: const [
            Sources.epley1985,
            Sources.schoenfeld2021Loading,
            Sources.engine,
          ],
        ),
      );
    }

    final targetReps = predictedReps.clamp(p.repMin, p.repMax);
    return Recommendation(
      NextTarget(
        action: ProgressionAction.increaseLoad,
        loadKg: next,
        targetReps: targetReps,
      ),
      Explanation(
        ruleId: 'progression.increase_load',
        summary: 'Completaste ${p.sets} series de ${p.repMax} repeticiones con '
            'el esfuerzo objetivo. Sube a ${_kg(next)} (+$jumpPct %) y apunta a '
            '$targetReps repeticiones.',
        inputs: inputs,
        evidence: const [Sources.doubleProgression, Sources.helms2016],
      ),
    );
  }

  // 5. Dentro del rango → sumar una repetición.
  final targetReps = math.min(p.repMax, minReps + 1);
  final missingSets = allSetsDone
      ? ''
      : ' Además, completa las ${p.sets} series (hiciste ${topSets.length}).';
  return Recommendation(
    NextTarget(action: ProgressionAction.addReps, loadKg: load, targetReps: targetReps),
    Explanation(
      ruleId: 'progression.add_reps',
      summary: 'Mantén ${_kg(load)} y busca $targetReps repeticiones en cada '
          'serie.$missingSets Al llegar a ${p.repMax} en todas, subirá el peso.',
      inputs: inputs,
      evidence: const [Sources.doubleProgression],
    ),
  );
}

double _topLoad(List<WorkSet> session) =>
    session.map((s) => s.loadKg).reduce(math.max);

bool _belowRange(List<WorkSet> session, Prescription p) {
  final load = _topLoad(session);
  return session.where((s) => s.loadKg == load).any((s) => s.reps < p.repMin);
}

/// Sin RIR registrado se asume que cumpliste el objetivo.
int _repsToFailure(WorkSet s, Prescription p) => s.reps + (s.rir ?? p.targetRir);

String _kg(double kg) =>
    '${kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1)} kg';
