/// Generador de poses sintéticas: un cuerpo de palitos cuyos ángulos
/// controlamos exactamente, para probar la visión sin cámara.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/vision/vision.dart';

const fps = 30.0;

Exercise exerciseFromAssets(String id) => ExerciseLibrary.parseYaml(
      File('assets/exercises/$id.yaml').readAsStringSync(),
      source: id,
    );

/// Interpolación lineal entre puntos clave (segundos, grados).
double Function(double t) track(List<(double, double)> keys) => (t) {
      if (t <= keys.first.$1) return keys.first.$2;
      for (var i = 1; i < keys.length; i++) {
        final (t1, v1) = keys[i];
        if (t <= t1) {
          final (t0, v0) = keys[i - 1];
          return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
        }
      }
      return keys.last.$2;
    };

/// [count] repeticiones: [toTurn] s hasta el giro y [toRest] s de vuelta,
/// con una pausa de [pause] s al inicio de cada una.
List<(double, double)> repKeys({
  required int count,
  required double rest,
  required double turn,
  double toTurn = 1,
  double toRest = 1,
  double pause = 0.5,
}) {
  final keys = <(double, double)>[(0, rest)];
  var t = 0.0;
  for (var i = 0; i < count; i++) {
    t += pause;
    keys.add((t, rest));
    t += toTurn;
    keys.add((t, turn));
    t += toRest;
    keys.add((t, rest));
  }
  keys.add((t + pause, rest));
  return keys;
}

({double x, double y}) _rotate(({double x, double y}) v, double deg) {
  final r = deg * math.pi / 180;
  return (x: v.x * math.cos(r) - v.y * math.sin(r), y: v.x * math.sin(r) + v.y * math.cos(r));
}

({double x, double y}) _add(({double x, double y}) a, ({double x, double y}) v, double len) =>
    (x: a.x + v.x * len, y: a.y + v.y * len);

/// Vista lateral: el lado [visible] con probabilidad alta y el otro tapado.
PoseFrame sideFrame(
  double t, {
  double elbowDeg = 170,
  double shoulderFlexDeg = 0,
  double trunkDeg = 0,
  double hipDeg = 175,
  double kneeDeg = 175,
  double likelihood = 0.95,
  Side visible = Side.left,
  double hiddenLikelihood = 0.3,
}) {
  const shoulder = (x: 300.0, y: 200.0);
  // Tronco: del hombro hacia abajo, inclinado trunkDeg.
  final torsoDir = _rotate((x: 0.0, y: 1.0), -trunkDeg);
  final hip = _add(shoulder, torsoDir, 200);
  final armDir = _rotate(torsoDir, -shoulderFlexDeg);
  final elbow = _add(shoulder, armDir, 100);
  final upToShoulder = (x: -armDir.x, y: -armDir.y);
  final wrist = _add(elbow, _rotate(upToShoulder, elbowDeg), 100);
  // Pierna: el ángulo de cadera se mide entre tronco y muslo.
  final hipToShoulder = (x: -torsoDir.x, y: -torsoDir.y);
  final thighDir = _rotate(hipToShoulder, hipDeg);
  final knee = _add(hip, thighDir, 150);
  final kneeToHip = (x: -thighDir.x, y: -thighDir.y);
  final ankle = _add(knee, _rotate(kneeToHip, -kneeDeg), 150);

  final geometry = {
    BodyPoint.shoulder: shoulder,
    BodyPoint.elbow: elbow,
    BodyPoint.wrist: wrist,
    BodyPoint.hip: hip,
    BodyPoint.knee: knee,
    BodyPoint.ankle: ankle,
  };
  return PoseFrame(Duration(microseconds: (t * 1e6).round()), {
    for (final side in Side.values)
      for (final MapEntry(key: p, value: v) in geometry.entries)
        (side, p): Keypoint(v.x, v.y, side == visible ? likelihood : hiddenLikelihood),
  });
}

/// Vista frontal: ambos brazos abiertos [abductionDeg] de forma simétrica.
/// Con [rightAbductionDeg], el brazo derecho va a otro ángulo (asimetría).
PoseFrame frontFrame(double t, {required double abductionDeg, double? rightAbductionDeg, double likelihood = 0.95}) {
  final points = <(Side, BodyPoint), Keypoint>{};
  for (final side in Side.values) {
    final sign = side == Side.left ? 1.0 : -1.0;
    final shoulder = (x: 300.0 - sign * 60, y: 200.0);
    final hip = (x: shoulder.x, y: 400.0);
    final deg = side == Side.right ? (rightAbductionDeg ?? abductionDeg) : abductionDeg;
    final armDir = _rotate((x: 0.0, y: 1.0), sign * deg);
    final elbow = _add(shoulder, armDir, 100);
    final wrist = _add(elbow, armDir, 100);
    for (final MapEntry(key: p, value: v) in {
      BodyPoint.shoulder: shoulder,
      BodyPoint.elbow: elbow,
      BodyPoint.wrist: wrist,
      BodyPoint.hip: hip,
    }.entries) {
      points[(side, p)] = Keypoint(v.x, v.y, likelihood);
    }
  }
  return PoseFrame(Duration(microseconds: (t * 1e6).round()), points);
}

/// Muestrea [duration] segundos a [fps] y pasa cada fotograma al analizador.
void run(RepAnalyzer analyzer, double duration, PoseFrame Function(double t) frameAt) {
  for (var i = 0; i <= duration * fps; i++) {
    analyzer.addFrame(frameAt(i / fps));
  }
}

double durationOf(List<(double, double)> keys) => keys.last.$1;
