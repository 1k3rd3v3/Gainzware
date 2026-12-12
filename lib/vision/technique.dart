/// Puntuación de técnica de cada repetición y de la serie (ADR 0016).
/// Dart puro. Fundamento y límites: docs/science/vision-coach.md,
/// "Puntuación de técnica".
library;

import 'dart:math' as math;

import '../library/exercise.dart';
import 'feedback.dart';
import 'rep_analyzer.dart';

/// Una parte de la puntuación: cuánto pesa y qué fracción (0–1) se logró.
class ScorePart {
  const ScorePart({required this.label, required this.weight, required this.value, required this.detail});

  final String label;
  final double weight;

  /// 0 = nada, 1 = perfecto.
  final double value;

  /// Qué se midió, en palabras.
  final String detail;

  double get points => weight * value;
}

/// Pesos de cada parte (suman 100 si se mide todo). Si una parte no se pudo
/// medir (p. ej. la simetría de perfil), su peso se reparte entre el resto.
/// SUPOSICIÓN DEL MOTOR: primero lo que más importa para el estímulo y la
/// seguridad (recorrido y fallos), luego el control y la estabilidad.
const double romWeight = 30;
const double faultWeight = 30;
const double controlWeight = 20;
const double stabilityWeight = 10;
const double symmetryWeight = 10;

/// Recorrido: el 90 % del objetivo ya puntúa entero (los umbrales de la
/// ficha tienen margen); por debajo, proporcional.
const double fullRomFraction = 0.9;

/// Bajada: 0 puntos por debajo de 0,5 s, enteros desde 1,5 s.
const double eccentricZeroS = 0.5;
const double eccentricFullS = 1.5;

/// Asimetría: entera hasta el 10 %, cero desde el 30 %.
const double asymmetryOkPct = 10;
const double asymmetryZeroPct = 30;

/// Cada fallo de técnica detectado resta la mitad de su parte.
const double faultPenalty = 0.5;

/// Consistencia de la serie: variación del recorrido entre repeticiones
/// (coeficiente de variación) entera hasta el 5 %, cero desde el 20 %.
const double romCvOkPct = 5;
const double romCvZeroPct = 20;

/// Peso de la consistencia en la nota de la serie (el resto, la media de
/// las repeticiones).
const double consistencyShare = 0.15;

double _ramp(double x, {required double zeroAt, required double fullAt}) =>
    ((x - zeroAt) / (fullAt - zeroAt)).clamp(0.0, 1.0);

class TechniqueScore {
  const TechniqueScore(this.parts);

  final List<ScorePart> parts;

  /// 0–100: puntos logrados sobre los puntos posibles de lo medido.
  double get value {
    final total = parts.fold(0.0, (a, p) => a + p.weight);
    return total == 0 ? 0 : parts.fold(0.0, (a, p) => a + p.points) / total * 100;
  }

  String get grade => gradeOf(value);
}

/// Etiqueta de una nota 0–100. SUPOSICIÓN DEL MOTOR.
String gradeOf(double score) => switch (score) {
      >= 85 => 'Excelente',
      >= 70 => 'Buena',
      >= 50 => 'Mejorable',
      _ => 'Revisar',
    };

TechniqueScore scoreRep(RepMetrics rep, VisionSpec spec) {
  final rom = romFraction(rep, spec.rep);
  final eccentric =
      (spec.rep.concentric == ConcentricPhase.toTurn ? rep.toRest : rep.toTurn).inMilliseconds / 1000;
  final parts = <ScorePart>[
    ScorePart(
      label: 'Recorrido',
      weight: romWeight,
      value: (rom / fullRomFraction).clamp(0.0, 1.0),
      detail: '${(rom * 100).round()} % del objetivo',
    ),
    ScorePart(
      label: 'Técnica',
      weight: faultWeight,
      value: math.max(0, 1 - faultPenalty * rep.faults.length),
      detail: rep.faults.isEmpty ? 'sin fallos' : rep.faults.map((f) => f.message).join(' · '),
    ),
    ScorePart(
      label: 'Control',
      weight: controlWeight,
      value: _ramp(eccentric, zeroAt: eccentricZeroS, fullAt: eccentricFullS),
      detail: 'bajada de ${_dec(eccentric)} s',
    ),
    if (spec.stability case final st? when rep.driftPct != null)
      ScorePart(
        label: 'Estabilidad',
        weight: stabilityWeight,
        value: 1 - _ramp(rep.driftPct!, zeroAt: st.maxDriftPct.toDouble(), fullAt: st.maxDriftPct * 2.0),
        detail: '${rep.driftPct!.round()} % del tronco (límite ${st.maxDriftPct} %)',
      ),
    if (rep.asymmetryPct case final a?)
      ScorePart(
        label: 'Simetría',
        weight: symmetryWeight,
        value: 1 - _ramp(a, zeroAt: asymmetryOkPct, fullAt: asymmetryZeroPct),
        detail: '${a.round()} % de diferencia izquierda–derecha',
      ),
  ];
  return TechniqueScore(parts);
}

/// Nota de la serie: media de las repeticiones fiables más la consistencia
/// del recorrido entre ellas. null sin repeticiones fiables.
({TechniqueScore mean, double value, double? romCvPct, List<double> perRep})? scoreSet(
  List<RepMetrics> reps,
  VisionSpec spec,
) {
  final reliable = [for (final r in reps) if (!r.lowConfidence) r];
  if (reliable.isEmpty) return null;
  final scores = [for (final r in reliable) scoreRep(r, spec)];
  // Media de cada parte entre repeticiones (para el desglose).
  final labels = <String>{for (final s in scores) for (final p in s.parts) p.label};
  double mean0(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
  final n = reliable.length;
  String setDetail(String label) {
    switch (label) {
      case 'Recorrido':
        final roms = [for (final r in reliable) romFraction(r, spec.rep) * 100];
        return 'media ${mean0(roms).round()} % del objetivo (mín. ${roms.reduce(math.min).round()} %)';
      case 'Técnica':
        final withFaults = reliable.where((r) => r.faults.isNotEmpty).length;
        return withFaults == 0 ? 'sin fallos en $n repeticiones' : 'fallos en $withFaults de $n repeticiones';
      case 'Control':
        final ecc = [
          for (final r in reliable)
            (spec.rep.concentric == ConcentricPhase.toTurn ? r.toRest : r.toTurn).inMilliseconds / 1000,
        ];
        return 'bajada media de ${_dec(mean0(ecc))} s (mín. ${_dec(ecc.reduce(math.min))} s)';
      case 'Estabilidad':
        final d = [for (final r in reliable) ?r.driftPct];
        return 'desvío medio ${mean0(d).round()} % del tronco (límite ${spec.stability?.maxDriftPct ?? '-'} %)';
      case 'Simetría':
        final a = [for (final r in reliable) ?r.asymmetryPct];
        return '${mean0(a).round()} % de diferencia izquierda–derecha';
      default:
        return '';
    }
  }

  final mean = TechniqueScore([
    for (final l in labels)
      () {
        final ps = [for (final s in scores) ...s.parts.where((p) => p.label == l)];
        return ScorePart(
          label: l,
          weight: ps.first.weight,
          value: ps.fold(0.0, (a, p) => a + p.value) / ps.length,
          detail: setDetail(l),
        );
      }(),
  ]);
  final perRep = [for (final s in scores) s.value];
  final avg = perRep.reduce((a, b) => a + b) / perRep.length;
  double? cv;
  if (reliable.length >= 3) {
    final roms = [for (final r in reliable) r.romDeg];
    final m = roms.reduce((a, b) => a + b) / roms.length;
    final sd = math.sqrt(roms.fold(0.0, (a, r) => a + (r - m) * (r - m)) / (roms.length - 1));
    cv = m <= 0 ? null : sd / m * 100;
  }
  final value = cv == null
      ? avg
      : avg * (1 - consistencyShare) + 100 * consistencyShare * (1 - _ramp(cv, zeroAt: romCvOkPct, fullAt: romCvZeroPct));
  return (mean: mean, value: value, romCvPct: cv, perRep: perRep);
}

/// Trayectoria media de la serie y cuánto se separa cada repetición de ella
/// (media de la distancia punto a punto, en % del tronco). Mide la
/// repetibilidad del movimiento: no hay una trayectoria "correcta" para
/// todos los ejercicios, pero sí una tuya que conviene repetir.
({List<(double, double)> mean, List<double> deviationPct})? pathConsistency(List<RepMetrics> reps) {
  final paths = [
    for (final r in reps)
      if (!r.lowConfidence && r.path.length == curvePoints) r.path,
  ];
  if (paths.length < 2) return null;
  final mean = [
    for (var i = 0; i < curvePoints; i++)
      (
        paths.fold(0.0, (a, p) => a + p[i].$1) / paths.length,
        paths.fold(0.0, (a, p) => a + p[i].$2) / paths.length,
      ),
  ];
  return (
    mean: mean,
    deviationPct: [
      for (final p in paths)
        [
              for (var i = 0; i < curvePoints; i++)
                math.sqrt(math.pow(p[i].$1 - mean[i].$1, 2) + math.pow(p[i].$2 - mean[i].$2, 2)),
            ].reduce((a, b) => a + b) /
            curvePoints *
            100,
    ],
  );
}

String _dec(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

// ── Velocidad lineal estimada (VBT) ───────────────────────────────────────

/// Largo del tronco (hombro–cadera) como fracción de la estatura. Tablas
/// antropométricas clásicas de segmentos (Drillis y Contini 1966, *sin
/// verificar*): ~0,29. Convierte "largos de tronco" en metros.
const double trunkHeightFraction = 0.288;

/// Velocidad media (m/s) del punto que más se mueve durante la fase de
/// esfuerzo de [rep], con tu estatura para pasar de píxeles a metros.
/// null si no hay trayectoria. Es una ESTIMACIÓN: depende de la vista, de
/// la estatura y de proporciones medias; sirve para comparar tus series
/// entre sí, no como un encoder lineal.
double? estimatedVelocityMps(RepMetrics rep, VisionSpec spec, {required double heightCm}) {
  final path = rep.path;
  final total = rep.tut.inMicroseconds;
  if (path.length < 3 || total <= 0 || heightCm <= 0) return null;
  final effort = rep.concentric.inMicroseconds / total;
  final concentricFirst = spec.rep.concentric == ConcentricPhase.toTurn;
  final last = path.length - 1;
  final cut = (effort * last).round().clamp(1, last);
  final from = concentricFirst ? 0 : last - cut;
  final to = concentricFirst ? cut : last;
  var dist = 0.0;
  for (var i = from + 1; i <= to; i++) {
    dist += math.sqrt(math.pow(path[i].$1 - path[i - 1].$1, 2) + math.pow(path[i].$2 - path[i - 1].$2, 2));
  }
  final seconds = rep.concentric.inMicroseconds / 1e6;
  if (seconds <= 0) return null;
  return dist * trunkHeightFraction * heightCm / 100 / seconds;
}
