/// Convierte una secuencia de poses en repeticiones con métricas y fallos,
/// usando la configuración `vision` de la ficha del ejercicio.
/// Fundamento y límites: docs/decisions/0004-vision-prototipo.md
library;

import 'dart:math' as math;

import '../library/exercise.dart';
import 'angles.dart';
import 'one_euro_filter.dart';
import 'pose.dart';

/// Progreso de la repetición: 0 = posición de inicio, 1 = punto de giro.
/// Se cuenta una repetición al pasar de [leaveRestProgress] y volver por
/// debajo de [returnRestProgress]. La diferencia entre ambos (histéresis)
/// evita contar dos veces por el temblor del modelo cerca de un umbral.
/// Provisional: se calibra con videos anotados.
const double leaveRestProgress = 0.5;
const double returnRestProgress = 0.35;

/// Mientras el progreso esté a menos de 5 % del reposo, sigues "en reposo":
/// el tempo empieza a contar en el ÚLTIMO instante así, no en el primero
/// (si no, la pausa antes de subir se sumaría al tempo).
const double restTolerance = 0.05;

/// Si más del 30 % de los fotogramas de una repetición no se pudieron
/// medir, sus métricas se marcan como poco confiables.
const double lowConfidenceInvalidRatio = 0.3;

/// Atasco (sticking point): durante la fase de esfuerzo, el progreso se
/// queda dentro de una franja de 4 % del recorrido durante al menos 0,3 s,
/// lejos de los extremos (15–85 %), donde una pausa es normal.
/// SUPOSICIÓN DEL MOTOR, a calibrar con videos (docs/science/vision-coach.md).
const double stallBand = 0.04;
const Duration stallMin = Duration(milliseconds: 300);
const double stallFrom = 0.15;
const double stallTo = 0.85;

/// La estabilidad solo se juzga si el punto se vio en al menos el 60 % de
/// los fotogramas de la repetición.
const double minStabilityCoverage = 0.6;

class DetectedFault {
  const DetectedFault({
    required this.id,
    required this.message,
    required this.measuredDeg,
    required this.thresholdDeg,
  });

  final String id;
  final String message;
  final double measuredDeg;
  final int thresholdDeg;
}

class RepMetrics {
  const RepMetrics({
    required this.index,
    required this.restDeg,
    required this.extremeDeg,
    required this.toTurn,
    required this.toRest,
    required this.concentric,
    required this.concentricDegPerSec,
    required this.faults,
    required this.lowConfidence,
    this.driftPct,
    this.stall = Duration.zero,
  });

  final int index;

  /// Ángulo en la posición de inicio y en el punto de giro.
  final double restDeg;
  final double extremeDeg;
  double get romDeg => (restDeg - extremeDeg).abs();

  /// Tempo: del inicio al giro y del giro de vuelta.
  final Duration toTurn;
  final Duration toRest;

  /// Duración y velocidad angular media de la fase de esfuerzo. La pérdida
  /// de velocidad entre repeticiones será la base para estimar el RIR.
  final Duration concentric;
  final double concentricDegPerSec;

  final List<DetectedFault> faults;
  final bool lowConfidence;

  /// Desvío horizontal del punto de estabilidad, en % del tronco. `null` si
  /// el ejercicio no lo vigila o el punto no se vio lo suficiente.
  final double? driftPct;

  /// Pausa más larga a mitad de la fase de esfuerzo (atasco). Cero si no hubo.
  final Duration stall;
  bool get stuck => stall >= stallMin;
}

class _Sample {
  const _Sample(this.timestamp, this.angles, {this.pointX, this.torso});

  final Duration timestamp;
  final Map<JointAngle, double> angles;

  /// Posición horizontal del punto de estabilidad y largo del tronco, en
  /// píxeles (si se vieron).
  final double? pointX;
  final double? torso;
}

class RepAnalyzer {
  RepAnalyzer(this.exercise)
      : spec = exercise.vision ??
            (throw ArgumentError('${exercise.id} no tiene configuración de visión')) {
    _tracked = {spec.rep.angle, for (final f in spec.faults) f.angle};
  }

  final Exercise exercise;
  final VisionSpec spec;
  late final Set<JointAngle> _tracked;

  final reps = <RepMetrics>[];
  int totalFrames = 0;
  int validFrames = 0;

  /// En vista lateral se fija el lado más visible al inicio y no se cambia:
  /// saltar de un brazo al otro a mitad de serie mezclaría dos señales.
  Side? lockedSide;
  double? currentAngle;
  double currentProgress = 0;

  final _filters = <JointAngle, OneEuroFilter>{};
  bool _inRep = false;
  _Sample? _rest;
  double _restProgress = double.infinity;
  _Sample? _extreme;
  double _extremeProgress = -double.infinity;
  final _repMax = <JointAngle, double>{};
  final _repMin = <JointAngle, double>{};
  int _repFrames = 0;
  int _repInvalid = 0;

  /// Fotogramas desde la posición de inicio, antes de que la repetición se
  /// detecte. Si el brazo se pierde justo al empezar, la repetición se
  /// detecta tarde y esos fotogramas perdidos también le pertenecen.
  int _validSinceRest = 0;
  int _invalidSinceRest = 0;
  Duration _leftRestAt = Duration.zero;

  /// Fotogramas desde que se salió del reposo (antes y durante la
  /// repetición): de aquí salen el atasco y la estabilidad.
  final _trace = <(_Sample, double)>[];

  double get trackingQuality => totalFrames == 0 ? 0 : validFrames / totalFrames;

  /// Pérdida de velocidad concéntrica: la mejor de las 2 primeras
  /// repeticiones contra la última. `null` con menos de 3 repeticiones.
  double? get velocityLossPct {
    final speeds = [for (final r in reps) if (!r.lowConfidence) r.concentricDegPerSec];
    if (speeds.length < 3) return null;
    final best = math.max(speeds[0], speeds[1]);
    if (best <= 0) return null;
    return (best - speeds.last) / best * 100;
  }

  double progressOf(double angle) =>
      (spec.rep.restDeg - angle) / (spec.rep.restDeg - spec.rep.turnDeg);

  /// Procesa un fotograma. Devuelve las métricas si con él se completó una
  /// repetición.
  RepMetrics? addFrame(PoseFrame frame) {
    totalFrames++;
    final sample = _measure(frame);
    if (sample == null) {
      if (_inRep) {
        _repInvalid++;
      } else {
        _invalidSinceRest++;
      }
      return null;
    }
    validFrames++;
    final angle = sample.angles[spec.rep.angle]!;
    final p = progressOf(angle);
    currentAngle = angle;
    currentProgress = p;

    if (!_inRep) {
      // Entre repeticiones: recordar la posición más "de inicio".
      // Ángulo de reposo: el más extremo (para el ROM y los fallos de reposo).
      if (p < _restProgress) {
        _rest = sample;
        _restProgress = p;
      }
      // Momento de salida: el último fotograma todavía cerca del reposo.
      if (p <= _restProgress + restTolerance) {
        _leftRestAt = sample.timestamp;
        _validSinceRest = 0;
        _invalidSinceRest = 0;
        _trace.clear();
      }
      _validSinceRest++;
      _trace.add((sample, p));
      if (p >= leaveRestProgress && _rest != null) {
        _inRep = true;
        _extreme = sample;
        _extremeProgress = p;
        _repMax.clear();
        _repMin.clear();
        _track(_rest!);
        _track(sample);
        _repFrames = _validSinceRest;
        _repInvalid = _invalidSinceRest;
      }
      return null;
    }

    _repFrames++;
    _track(sample);
    _trace.add((sample, p));
    if (p > _extremeProgress) {
      _extreme = sample;
      _extremeProgress = p;
    }
    if (p <= returnRestProgress) {
      final rep = _finish(sample);
      reps.add(rep);
      _inRep = false;
      _rest = sample;
      _restProgress = p;
      _leftRestAt = sample.timestamp;
      _validSinceRest = 0;
      _invalidSinceRest = 0;
      _trace
        ..clear()
        ..add((sample, p));
      return rep;
    }
    return null;
  }

  void reset() {
    reps.clear();
    totalFrames = 0;
    validFrames = 0;
    lockedSide = null;
    currentAngle = null;
    currentProgress = 0;
    _filters.clear();
    _inRep = false;
    _rest = null;
    _restProgress = double.infinity;
    _extreme = null;
    _extremeProgress = -double.infinity;
    _leftRestAt = Duration.zero;
    _validSinceRest = 0;
    _invalidSinceRest = 0;
    _trace.clear();
  }

  void _track(_Sample s) {
    for (final MapEntry(key: a, value: v) in s.angles.entries) {
      _repMax[a] = math.max(_repMax[a] ?? v, v);
      _repMin[a] = math.min(_repMin[a] ?? v, v);
    }
  }

  RepMetrics _finish(_Sample end) {
    final rest = _rest!;
    final extreme = _extreme!;
    final repAngle = spec.rep.angle;
    final restDeg = rest.angles[repAngle]!;
    final extremeDeg = extreme.angles[repAngle]!;
    final endDeg = end.angles[repAngle]!;
    final toTurn = extreme.timestamp - _leftRestAt;
    final toRest = end.timestamp - extreme.timestamp;

    final concentricToTurn = spec.rep.concentric == ConcentricPhase.toTurn;
    final concentric = concentricToTurn ? toTurn : toRest;
    final travel = concentricToTurn
        ? (extremeDeg - restDeg).abs()
        : (extremeDeg - endDeg).abs();
    final seconds = concentric.inMicroseconds / 1e6;

    final faults = <DetectedFault>[];
    for (final f in spec.faults) {
      final value = switch (f.phase) {
        FaultPhase.turn => extreme.angles[f.angle],
        // Se evalúa la posición de inicio de ESTA repetición.
        FaultPhase.rest => rest.angles[f.angle],
        FaultPhase.whole => f.when == Comparison.above ? _repMax[f.angle] : _repMin[f.angle],
      };
      if (value == null) continue; // ese ángulo no se vio: no se juzga
      final violated = f.when == Comparison.above ? value > f.deg : value < f.deg;
      if (violated) {
        faults.add(DetectedFault(
          id: f.id,
          message: f.message,
          measuredDeg: value,
          thresholdDeg: f.deg,
        ));
      }
    }

    return RepMetrics(
      index: reps.length + 1,
      restDeg: restDeg,
      extremeDeg: extremeDeg,
      toTurn: toTurn,
      toRest: toRest,
      concentric: concentric,
      concentricDegPerSec: seconds > 0 ? travel / seconds : 0,
      faults: faults,
      lowConfidence: _repInvalid / (_repFrames + _repInvalid) > lowConfidenceInvalidRatio,
      driftPct: _drift(),
      stall: _stall(extreme.timestamp, concentricToTurn),
    );
  }

  /// Rango horizontal del punto de estabilidad durante la repetición.
  double? _drift() {
    if (spec.stability == null || _trace.isEmpty) return null;
    var seen = 0;
    var minX = double.infinity, maxX = -double.infinity, torso = 0.0;
    for (final (s, _) in _trace) {
      final x = s.pointX, t = s.torso;
      if (x == null || t == null) continue;
      seen++;
      minX = math.min(minX, x);
      maxX = math.max(maxX, x);
      torso += t;
    }
    if (seen == 0 || seen / (_repFrames + _repInvalid) < minStabilityCoverage) return null;
    torso /= seen;
    return torso <= 0 ? null : (maxX - minX) / torso * 100;
  }

  /// Pausa más larga a mitad de la fase de esfuerzo.
  Duration _stall(Duration turnAt, bool concentricToTurn) {
    final phase = [
      for (final (s, p) in _trace)
        if ((concentricToTurn ? s.timestamp <= turnAt : s.timestamp >= turnAt) &&
            p >= stallFrom &&
            p <= stallTo)
          (s.timestamp, p),
    ];
    var longest = Duration.zero;
    for (var i = 0; i < phase.length; i++) {
      var lo = phase[i].$2, hi = lo;
      for (var j = i + 1; j < phase.length; j++) {
        lo = math.min(lo, phase[j].$2);
        hi = math.max(hi, phase[j].$2);
        if (hi - lo > stallBand) break;
        final span = phase[j].$1 - phase[i].$1;
        if (span > longest) longest = span;
      }
    }
    return longest;
  }

  _Sample? _measure(PoseFrame frame) {
    final angles = <JointAngle, double>{};
    for (final a in _tracked) {
      final raw = _raw(frame, a);
      if (raw == null) {
        if (a == spec.rep.angle) return null; // sin la señal principal no hay medición
        continue;
      }
      angles[a] = (_filters[a] ??= OneEuroFilter()).filter(raw, frame.seconds);
    }
    final point = spec.stability?.point;
    if (point == null) return _Sample(frame.timestamp, angles);
    return _Sample(
      frame.timestamp,
      angles,
      pointX: _pointX(frame, BodyPoint.values.byName(point.name)),
      torso: _torso(frame),
    );
  }

  /// Lados a usar: el fijado en vista lateral; ambos de frente.
  Iterable<Side> get _sides =>
      spec.view == CameraView.frontal ? Side.values : [?lockedSide];

  double? _pointX(PoseFrame frame, BodyPoint point) {
    final xs = [
      for (final side in _sides)
        if (frame.point(side, point) case final k? when k.likelihood >= minLikelihood) k.x,
    ];
    return xs.isEmpty ? null : xs.reduce((a, b) => a + b) / xs.length;
  }

  double? _torso(PoseFrame frame) {
    final lengths = [
      for (final side in _sides)
        if ((frame.point(side, BodyPoint.shoulder), frame.point(side, BodyPoint.hip))
            case (final s?, final h?) when s.likelihood >= minLikelihood && h.likelihood >= minLikelihood)
          math.sqrt(math.pow(s.x - h.x, 2) + math.pow(s.y - h.y, 2)),
    ];
    return lengths.isEmpty ? null : lengths.reduce((a, b) => a + b) / lengths.length;
  }

  double? _raw(PoseFrame frame, JointAngle angle) {
    if (spec.view == CameraView.frontal) {
      // De frente se ven ambos brazos: se promedian los lados visibles.
      final values = [
        for (final side in Side.values) ?measure(frame, angle, side),
      ];
      return values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
    }
    final side = lockedSide ??= _chooseSide(frame);
    return side == null ? null : measure(frame, angle, side);
  }

  Side? _chooseSide(PoseFrame frame) {
    final left = sideConfidence(frame, spec.rep.angle, Side.left);
    final right = sideConfidence(frame, spec.rep.angle, Side.right);
    if (math.max(left, right) < minLikelihood) return null;
    return left >= right ? Side.left : Side.right;
  }
}
