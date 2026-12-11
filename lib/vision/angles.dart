/// Ángulos articulares a partir de los puntos de un fotograma.
library;

import 'dart:math' as math;

import '../library/exercise.dart' show JointAngle;
import 'pose.dart';

/// Por debajo de esta probabilidad, un punto se considera no visto. Es
/// preferible no medir a medir un punto que el modelo está adivinando.
/// 0,4 (antes 0,5): con el filtro 1€ y la histéresis, los puntos algo
/// dudosos ya no hacen contar de más, y así se pierden menos fotogramas con
/// poca luz o ropa holgada (ADR 0013). Provisional.
const double minLikelihood = 0.4;

/// Los tres puntos que forman cada ángulo (el del medio es el vértice).
/// `trunkLean` usa solo hombro y cadera, comparados contra la vertical.
List<BodyPoint> pointsFor(JointAngle angle) => switch (angle) {
      JointAngle.elbow => const [BodyPoint.shoulder, BodyPoint.elbow, BodyPoint.wrist],
      JointAngle.shoulderFlexion ||
      JointAngle.shoulderAbduction =>
        const [BodyPoint.hip, BodyPoint.shoulder, BodyPoint.elbow],
      JointAngle.hip => const [BodyPoint.shoulder, BodyPoint.hip, BodyPoint.knee],
      JointAngle.knee => const [BodyPoint.hip, BodyPoint.knee, BodyPoint.ankle],
      JointAngle.trunkLean => const [BodyPoint.shoulder, BodyPoint.hip],
    };

/// Peso de la profundidad en los ángulos 3D. La z de ML Kit es más ruidosa
/// que x e y, así que cuenta un poco menos. Provisional (ADR 0013).
const double depthWeight = 0.8;

/// Ángulo en el vértice [b] entre los segmentos b→a y b→c, en grados (0–180).
/// Con [depth], usa también la profundidad: el ángulo real del cuerpo no
/// depende de desde dónde lo mires, la proyección en 2D sí.
double angleAt(Keypoint a, Keypoint b, Keypoint c, {bool depth = false}) {
  final w = depth ? depthWeight : 0.0;
  final v1x = a.x - b.x, v1y = a.y - b.y, v1z = (a.z - b.z) * w;
  final v2x = c.x - b.x, v2y = c.y - b.y, v2z = (c.z - b.z) * w;
  final cx = v1y * v2z - v1z * v2y;
  final cy = v1z * v2x - v1x * v2z;
  final cz = v1x * v2y - v1y * v2x;
  final cross = math.sqrt(cx * cx + cy * cy + cz * cz);
  final dot = v1x * v2x + v1y * v2y + v1z * v2z;
  return (math.atan2(cross, dot) * 180 / math.pi);
}

/// Inclinación del tronco respecto a la vertical, en grados (0 = erguido).
double trunkLeanDeg(Keypoint shoulder, Keypoint hip, {bool depth = false}) {
  final dx = shoulder.x - hip.x;
  final dz = depth ? (shoulder.z - hip.z) * depthWeight : 0.0;
  final dy = hip.y - shoulder.y; // y crece hacia abajo: "arriba" es positivo
  return (math.atan2(math.sqrt(dx * dx + dz * dz), dy) * 180 / math.pi);
}

/// Mide [angle] de un lado, o `null` si algún punto no es confiable.
double? measure(PoseFrame frame, JointAngle angle, Side side, {bool depth = false}) {
  final points = <Keypoint>[];
  for (final p in pointsFor(angle)) {
    final k = frame.point(side, p);
    if (k == null || k.likelihood < minLikelihood) return null;
    points.add(k);
  }
  return angle == JointAngle.trunkLean
      ? trunkLeanDeg(points[0], points[1], depth: depth)
      : angleAt(points[0], points[1], points[2], depth: depth);
}

/// Confianza mínima entre los puntos que necesita [angle] en un lado.
double sideConfidence(PoseFrame frame, JointAngle angle, Side side) {
  var minimum = 1.0;
  for (final p in pointsFor(angle)) {
    minimum = math.min(minimum, frame.point(side, p)?.likelihood ?? 0);
  }
  return minimum;
}
