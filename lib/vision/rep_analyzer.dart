/// Convierte una secuencia de poses en repeticiones con métricas y fallos,
/// usando la configuración `vision` de la ficha del ejercicio.
/// Fundamento y límites: docs/decisions/0004-vision-prototipo.md
library;

import 'dart:math' as math;

import '../library/exercise.dart';
import 'angles.dart';
import 'framing.dart';
import 'one_euro_filter.dart';
import 'pose.dart';

/// Progreso de la repetición: 0 = posición de inicio, 1 = punto de giro
/// (según la ficha). Se cuenta una repetición al pasar del umbral de salida
/// y volver por debajo del de vuelta; la diferencia (histéresis) evita
/// contar dos veces por el temblor del modelo.
///
/// Umbrales adaptativos (ADR 0013): la primera repetición usa los de la
/// ficha, algo más permisivos ([leaveRestProgress], [returnRestProgress]);
/// después se colocan dentro de TU recorrido real ([leaveFraction] y
/// [returnFraction] de la amplitud medida). Así cuenta aunque tu recorrido o
/// el ángulo de la cámara no coincidan con la ficha. [minAmplitude] evita
/// que un balanceo pequeño cuente como repetición. Provisional.
const double leaveRestProgress = 0.42;
const double returnRestProgress = 0.3;
const double leaveFraction = 0.5;
const double returnFraction = 0.3;
const double minAmplitude = 0.3;

/// Peso de cada repetición nueva en la estimación de tu recorrido (media
/// móvil exponencial).
const double rangeLearningRate = 0.5;

/// Fotogramas seguidos sin ver el lado fijado (vista lateral) antes de
/// cambiar al otro, solo entre repeticiones. ~0,5 s a 30 fps.
const int sideSwitchFrames = 15;

/// Fotogramas seguidos con otra vista antes de cambiar entre 2D y 3D.
const int viewSwitchFrames = 10;

/// Velocidad mínima (en recorridos por segundo) para considerar que hay
/// movimiento; por debajo, estás quieto (en el giro o en reposo).
const double movingSpeed = 0.25;

/// Fin de serie: quieto en la posición de inicio [setEndIdle] o fuera de
/// cámara [setEndLost], tras al menos una repetición. Provisional.
const Duration setEndIdle = Duration(seconds: 4);
const Duration setEndLost = Duration(seconds: 3);

/// Fase del movimiento, para mostrarla y decirla.
enum MovementPhase { rest, concentric, turn, eccentric }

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
    this.peakDegPerSec = 0,
    this.holdAtTurn = Duration.zero,
    this.depth = false,
    this.curve = const [],
    this.path = const [],
    this.pathPoint,
    this.asymmetryPct,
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

  /// Velocidad angular máxima en la fase de esfuerzo.
  final double peakDegPerSec;

  /// Pausa en el punto de giro.
  final Duration holdAtTurn;

  /// Se midió en 3D (no estabas en la vista ideal).
  final bool depth;

  /// Tiempo bajo tensión de la repetición.
  Duration get tut => toTurn + toRest;

  /// Curva del ángulo: (fracción del tiempo de la repetición 0–1, grados),
  /// [curvePoints] muestras (ADR 0016).
  final List<(double, double)> curve;

  /// Trayectoria del punto que más se mueve, relativa a su posición de
  /// inicio y en largos de tronco (x a la derecha, y hacia abajo), con
  /// [curvePoints] muestras en el tiempo. Vacía si no se pudo medir.
  final List<(double, double)> path;

  /// Qué punto describe [path] (p. ej. la muñeca en un press).
  final BodyPoint? pathPoint;

  /// Diferencia de recorrido entre izquierda y derecha, en % del recorrido
  /// medio. null si no se vieron bien los dos lados (lo normal de perfil).
  final double? asymmetryPct;
}

/// Muestras por repetición de la curva y de la trayectoria.
const int curvePoints = 24;

/// Cobertura mínima de cada lado para comparar izquierda y derecha.
const double minSideCoverage = 0.6;

/// Duración de la estela que se dibuja en vivo.
const Duration trailLength = Duration(milliseconds: 1500);

/// Punto que se dibuja en vivo por defecto: el extremo que suele moverse.
BodyPoint movingPointFor(JointAngle a) => switch (a) {
      JointAngle.elbow => BodyPoint.wrist,
      JointAngle.shoulderFlexion || JointAngle.shoulderAbduction => BodyPoint.elbow,
      JointAngle.hip || JointAngle.trunkLean => BodyPoint.shoulder,
      JointAngle.knee => BodyPoint.hip,
    };

class _Sample {
  const _Sample(
    this.timestamp,
    this.angles, {
    this.pointX,
    this.torso,
    this.points = const {},
    this.sides = (null, null),
  });

  final Duration timestamp;
  final Map<JointAngle, double> angles;

  /// Posición (px) de los puntos del ángulo principal, para la trayectoria.
  final Map<BodyPoint, (double, double)> points;

  /// Ángulo principal medido por separado a la izquierda y a la derecha.
  final (double?, double?) sides;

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

  /// En vista lateral se fija el lado más visible al inicio. Solo se cambia
  /// entre repeticiones y si se pierde durante [sideSwitchFrames]: saltar de
  /// un brazo al otro a mitad de repetición mezclaría dos señales.
  Side? lockedSide;
  double? currentAngle;
  double currentProgress = 0;

  /// Medición en 3D: la vista no es la de la ficha (p. ej. en diagonal).
  bool useDepth = false;
  int _otherViewFrames = 0;
  int _lockedMissing = 0;

  /// Tu recorrido real, en unidades de progreso (ver [leaveFraction]).
  double _restRef = 0;
  double _turnRef = 1;

  /// Fase actual y velocidad del progreso (recorridos por segundo).
  MovementPhase phase = MovementPhase.rest;
  MovementPhase? _pendingPhase;
  int _pendingFrames = 0;
  MovementPhase? _phaseEvent;
  double _speed = 0;
  double? _lastP;
  Duration? _lastT;

  /// Fin de serie detectado (se reinicia si vuelves a moverte).
  bool setEnded = false;
  bool _setEndEvent = false;
  Duration _lastMotionAt = Duration.zero;
  Duration _lastValidAt = Duration.zero;
  Duration _now = Duration.zero;

  double get _amp => math.max(_turnRef - _restRef, minAmplitude);

  /// Umbral para empezar a contar una repetición.
  double get leaveThreshold => reps.isEmpty ? leaveRestProgress : _restRef + leaveFraction * _amp;

  /// Umbral para darla por terminada.
  double get returnThreshold => reps.isEmpty ? returnRestProgress : _restRef + returnFraction * _amp;

  /// Progreso dentro de TU recorrido (0 inicio, 1 giro), para dibujarlo.
  double get rangeProgress => ((currentProgress - _restRef) / _amp).clamp(0.0, 1.2);

  /// Si la fase cambió desde la última consulta, la devuelve (una vez).
  MovementPhase? takePhaseChange() {
    final e = _phaseEvent;
    _phaseEvent = null;
    return e;
  }

  /// `true` una vez cuando se detecta el final de la serie.
  bool takeSetEnd() {
    final e = _setEndEvent;
    _setEndEvent = false;
    return e;
  }

  /// Segundos quieto o fuera de cámara (para mostrar "¿terminaste?").
  Duration get idleFor => _now - (_lastValidAt > _lastMotionAt ? _lastMotionAt : _lastValidAt);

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

  /// Estela del punto que se mueve, en píxeles de la imagen, para dibujarla
  /// en vivo (los últimos [trailLength]).
  List<(double, double)> get trail => [for (final (_, p) in _trail) p];
  final _trail = <(Duration, (double, double))>[];

  /// Punto que se dibuja en vivo: el que más se movió en la última
  /// repetición, o el de por defecto del ángulo.
  BodyPoint get livePoint => reps.lastOrNull?.pathPoint ?? movingPointFor(spec.rep.angle);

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
    _now = frame.timestamp;
    if (!_inRep) _updateView(frame);
    final sample = _measure(frame);
    if (sample == null) {
      if (_inRep) {
        _repInvalid++;
      } else {
        _invalidSinceRest++;
      }
      _checkSetEnd();
      return null;
    }
    validFrames++;
    _lastValidAt = frame.timestamp;
    final angle = sample.angles[spec.rep.angle]!;
    final p = progressOf(angle);
    currentAngle = angle;
    currentProgress = p;
    _updatePhase(p, frame.timestamp);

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
      if (p >= leaveThreshold && _rest != null) {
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
    if (p <= returnThreshold) {
      final rep = _finish(sample);
      reps.add(rep);
      // Aprende tu recorrido real para las siguientes.
      _turnRef += (_extremeProgress - _turnRef) * rangeLearningRate;
      _restRef += (_restProgress.clamp(-0.5, 0.5) - _restRef) * rangeLearningRate;
      _turnRef = math.max(_turnRef, _restRef + minAmplitude);
      setEnded = false;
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

  /// 2D en la vista de la ficha; 3D en cualquier otra. Cambia solo tras
  /// [viewSwitchFrames] seguidos, para no alternar en el límite.
  void _updateView(PoseFrame frame) {
    final view = viewOf(frame);
    if (view == null) return;
    final wantDepth = !matchesSpec(view, spec.view);
    if (wantDepth == useDepth) {
      _otherViewFrames = 0;
      return;
    }
    if (++_otherViewFrames >= viewSwitchFrames) {
      useDepth = wantDepth;
      _otherViewFrames = 0;
      _filters.clear(); // la señal cambia de escala: empieza de cero
    }
  }

  void _updatePhase(double p, Duration t) {
    final lastP = _lastP, lastT = _lastT;
    _lastP = p;
    _lastT = t;
    if (lastP == null || lastT == null) return;
    final dt = (t - lastT).inMicroseconds / 1e6;
    if (dt <= 0) return;
    final raw = (p - lastP) / dt / _amp;
    _speed += (raw - _speed) * 0.35;

    final MovementPhase next;
    if (_speed > movingSpeed && p > _restRef + 0.08 * _amp) {
      next = _away;
    } else if (_speed < -movingSpeed && (_inRep || p > _restRef + 0.08 * _amp)) {
      next = _back;
    } else if (_inRep && p >= _extremeProgress - 0.12 * _amp) {
      next = MovementPhase.turn;
    } else if (!_inRep && p <= leaveThreshold) {
      next = MovementPhase.rest;
    } else {
      next = phase;
    }
    if (next != MovementPhase.rest || _inRep || _speed.abs() > movingSpeed) _lastMotionAt = t;
    // Confirmar con 2 fotogramas seguidos: sin parpadeos.
    if (next == phase) {
      _pendingPhase = null;
      _pendingFrames = 0;
    } else if (next == _pendingPhase) {
      if (++_pendingFrames >= 2) {
        phase = next;
        _phaseEvent = next;
        _pendingPhase = null;
        _pendingFrames = 0;
      }
    } else {
      _pendingPhase = next;
      _pendingFrames = 1;
    }
    _checkSetEnd();
  }

  bool get _toTurnIsConcentric => spec.rep.concentric == ConcentricPhase.toTurn;
  MovementPhase get _away => _toTurnIsConcentric ? MovementPhase.concentric : MovementPhase.eccentric;
  MovementPhase get _back => _toTurnIsConcentric ? MovementPhase.eccentric : MovementPhase.concentric;

  void _checkSetEnd() {
    if (reps.isEmpty || _inRep || setEnded) return;
    final idle = _now - _lastMotionAt >= setEndIdle;
    final lost = _now - _lastValidAt >= setEndLost;
    if (idle || lost) {
      setEnded = true;
      _setEndEvent = true;
    }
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
    useDepth = false;
    _otherViewFrames = 0;
    _lockedMissing = 0;
    _restRef = 0;
    _turnRef = 1;
    phase = MovementPhase.rest;
    _pendingPhase = null;
    _phaseEvent = null;
    _speed = 0;
    _lastP = null;
    _lastT = null;
    setEnded = false;
    _setEndEvent = false;
    _lastMotionAt = Duration.zero;
    _lastValidAt = Duration.zero;
    _trail.clear();
    _sideFilters.clear();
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
    final measuredBack = end.timestamp - extreme.timestamp;

    final concentricToTurn = spec.rep.concentric == ConcentricPhase.toTurn;
    // La velocidad se calcula con el tramo realmente medido (duración y
    // grados del mismo tramo)...
    final measuredConcentric = concentricToTurn ? toTurn : measuredBack;
    final travel = concentricToTurn
        ? (extremeDeg - restDeg).abs()
        : (extremeDeg - endDeg).abs();
    final seconds = measuredConcentric.inMicroseconds / 1e6;

    // ...pero la repetición se cierra al cruzar el umbral de vuelta, antes de
    // llegar abajo del todo. Para el tempo y el tiempo bajo tensión se estima
    // lo que falta con la velocidad de ese momento (máx. 1,5 s).
    final left = (progressOf(endDeg) - _restRef) / _amp;
    final speed = _speed.abs();
    final extra = left <= 0 || speed < 0.05
        ? Duration.zero
        : Duration(microseconds: (math.min(left / speed, 1.5) * 1e6).round());
    final toRest = measuredBack + extra;
    final concentric = concentricToTurn ? toTurn : toRest;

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

    final path = _path();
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
      peakDegPerSec: _peakSpeed(extreme.timestamp, concentricToTurn),
      holdAtTurn: _hold(),
      depth: useDepth,
      curve: _curve(end),
      path: path?.$2 ?? const [],
      pathPoint: path?.$1,
      asymmetryPct: _asymmetry(),
    );
  }

  /// Muestras de la repetición en curso (de la salida del reposo al final).
  List<_Sample> get _repSamples => [
        for (final (s, _) in _trace)
          if (s.timestamp >= _leftRestAt) s,
      ];

  /// [values] (tiempo, valor) remuestreados a [curvePoints] instantes
  /// equiespaciados por interpolación lineal.
  static List<(double, double)> _resample(List<(double, double)> values) {
    if (values.length < 2) return const [];
    final out = <(double, double)>[];
    var j = 0;
    for (var i = 0; i < curvePoints; i++) {
      final t = i / (curvePoints - 1);
      while (j < values.length - 2 && values[j + 1].$1 < t) {
        j++;
      }
      final (t0, v0) = values[j];
      final (t1, v1) = values[j + 1];
      final k = t1 == t0 ? 0.0 : ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
      out.add((t, v0 + (v1 - v0) * k));
    }
    return out;
  }

  List<(double, double)> _curve(_Sample end) {
    final samples = _repSamples;
    if (samples.length < 2) return const [];
    final t0 = samples.first.timestamp, span = (samples.last.timestamp - t0).inMicroseconds;
    if (span <= 0) return const [];
    return _resample([
      for (final s in samples) ((s.timestamp - t0).inMicroseconds / span, s.angles[spec.rep.angle]!),
    ]);
  }

  /// El punto del ángulo principal que más recorrió, con su trayectoria en
  /// largos de tronco desde su posición de inicio.
  (BodyPoint, List<(double, double)>)? _path() {
    final samples = _repSamples;
    if (samples.length < 3) return null;
    final torsos = [for (final s in samples) ?s.torso];
    if (torsos.isEmpty) return null;
    final torso = torsos.reduce((a, b) => a + b) / torsos.length;
    if (torso <= 0) return null;
    BodyPoint? best;
    var bestLen = 0.0;
    for (final b in pointsFor(spec.rep.angle)) {
      final pts = [for (final s in samples) ?s.points[b]];
      if (pts.length < samples.length * minSideCoverage) continue;
      var len = 0.0;
      for (var i = 1; i < pts.length; i++) {
        len += math.sqrt(math.pow(pts[i].$1 - pts[i - 1].$1, 2) + math.pow(pts[i].$2 - pts[i - 1].$2, 2));
      }
      if (len > bestLen) {
        bestLen = len;
        best = b;
      }
    }
    if (best == null) return null;
    final t0 = samples.first.timestamp, span = (samples.last.timestamp - t0).inMicroseconds;
    if (span <= 0) return null;
    final seen = [for (final s in samples) if (s.points[best] case final p?) (s.timestamp, p)];
    final (ox, oy) = seen.first.$2;
    final xs = _resample([for (final (t, p) in seen) ((t - t0).inMicroseconds / span, (p.$1 - ox) / torso)]);
    final ys = _resample([for (final (t, p) in seen) ((t - t0).inMicroseconds / span, (p.$2 - oy) / torso)]);
    if (xs.isEmpty) return null;
    return (best, [for (var i = 0; i < xs.length; i++) (xs[i].$2, ys[i].$2)]);
  }

  double? _asymmetry() {
    final samples = _repSamples;
    if (samples.isEmpty) return null;
    final left = [for (final s in samples) ?s.sides.$1];
    final right = [for (final s in samples) ?s.sides.$2];
    if (left.length < samples.length * minSideCoverage || right.length < samples.length * minSideCoverage) return null;
    double rom(List<double> v) => v.reduce(math.max) - v.reduce(math.min);
    final l = rom(left), r = rom(right);
    final mean = (l + r) / 2;
    if (mean < 10) return null; // sin recorrido no hay nada que comparar
    return (l - r).abs() / mean * 100;
  }

  /// Velocidad angular máxima en la fase de esfuerzo (entre fotogramas
  /// separados al menos 60 ms, para no amplificar el ruido).
  double _peakSpeed(Duration turnAt, bool concentricToTurn) {
    final phase = [
      for (final (s, _) in _trace)
        if (concentricToTurn ? s.timestamp <= turnAt : s.timestamp >= turnAt)
          if (s.angles[spec.rep.angle] case final a?) (s.timestamp, a),
    ];
    var peak = 0.0;
    var j = 0;
    for (var i = 1; i < phase.length; i++) {
      while (j < i && (phase[i].$1 - phase[j].$1) > const Duration(milliseconds: 120)) {
        j++;
      }
      final k = j > 0 ? j - 1 : 0;
      final dt = (phase[i].$1 - phase[k].$1).inMicroseconds / 1e6;
      if (dt < 0.06) continue;
      peak = math.max(peak, (phase[i].$2 - phase[k].$2).abs() / dt);
    }
    return peak;
  }

  /// Tiempo cerca del punto de giro (dentro del 8 % de tu recorrido).
  Duration _hold() {
    final near = [
      for (final (s, p) in _trace)
        if (p >= _extremeProgress - 0.08 * _amp) s.timestamp,
    ];
    return near.length < 2 ? Duration.zero : near.last - near.first;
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
    final points = <BodyPoint, (double, double)>{
      for (final b in pointsFor(spec.rep.angle)) b: ?_pointXY(frame, b),
    };
    if (points[livePoint] case final xy?) {
      _trail.add((frame.timestamp, xy));
      while (_trail.isNotEmpty && frame.timestamp - _trail.first.$1 > trailLength) {
        _trail.removeAt(0);
      }
    }
    double? side(Side s) {
      final raw = measure(frame, spec.rep.angle, s, depth: useDepth);
      return raw == null ? null : (_sideFilters[s] ??= OneEuroFilter()).filter(raw, frame.seconds);
    }

    return _Sample(
      frame.timestamp,
      angles,
      pointX: point == null ? null : _pointX(frame, BodyPoint.values.byName(point.name)),
      torso: _torso(frame),
      points: points,
      sides: (side(Side.left), side(Side.right)),
    );
  }

  final _sideFilters = <Side, OneEuroFilter>{};

  /// Posición de [point] en los lados que se usan (media si son dos).
  (double, double)? _pointXY(PoseFrame frame, BodyPoint point) {
    final ks = [
      for (final side in _sides)
        if (frame.point(side, point) case final k? when k.likelihood >= minLikelihood) k,
    ];
    if (ks.isEmpty) return null;
    return (
      ks.fold(0.0, (a, k) => a + k.x) / ks.length,
      ks.fold(0.0, (a, k) => a + k.y) / ks.length,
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
        for (final side in Side.values) ?measure(frame, angle, side, depth: useDepth),
      ];
      return values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
    }
    final side = lockedSide ??= _chooseSide(frame);
    if (side == null) return null;
    final value = measure(frame, angle, side, depth: useDepth);
    if (angle != spec.rep.angle) return value;
    if (value != null) {
      _lockedMissing = 0;
      return value;
    }
    // El lado fijado no se ve: tras un rato, y solo entre repeticiones,
    // se pasa al otro si se ve bien (p. ej. te giraste).
    if (++_lockedMissing >= sideSwitchFrames && !_inRep) {
      final other = side == Side.left ? Side.right : Side.left;
      final alt = measure(frame, angle, other, depth: useDepth);
      if (alt != null) {
        lockedSide = other;
        _lockedMissing = 0;
        _filters.clear();
        return alt;
      }
    }
    return null;
  }

  Side? _chooseSide(PoseFrame frame) {
    final left = sideConfidence(frame, spec.rep.angle, Side.left);
    final right = sideConfidence(frame, spec.rep.angle, Side.right);
    if (math.max(left, right) < minLikelihood) return null;
    return left >= right ? Side.left : Side.right;
  }
}
