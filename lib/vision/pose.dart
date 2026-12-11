/// Un fotograma de pose, independiente del modelo que lo produjo
/// (ML Kit hoy, quizá MediaPipe mañana). Solo guardamos los puntos que
/// usamos: nunca imagen ni video.
library;

enum Side { left, right }

enum BodyPoint { shoulder, elbow, wrist, hip, knee, ankle }

class Keypoint {
  const Keypoint(this.x, this.y, this.likelihood, {this.z = 0});

  /// Píxeles de la imagen ya rotada (y crece hacia abajo).
  final double x;
  final double y;

  /// Profundidad relativa (ML Kit: más pequeña = más cerca de la cámara, en
  /// la misma escala aproximada que x). Permite medir ángulos en 3D cuando
  /// no estás de perfil o de frente exactos (ADR 0013). 0 si no se conoce.
  final double z;

  /// 0–1: qué tan seguro está el modelo de que el punto es visible y correcto.
  final double likelihood;
}

class PoseFrame {
  const PoseFrame(this.timestamp, this.points);

  /// Tiempo desde el inicio de la serie (reloj monótono).
  final Duration timestamp;
  final Map<(Side, BodyPoint), Keypoint> points;

  Keypoint? point(Side side, BodyPoint p) => points[(side, p)];

  /// Los modelos de pose ESTIMAN puntos fuera del encuadre (p. ej. la cadera
  /// si solo se ve el torso), a veces con probabilidad alta. Un punto que no
  /// está en la imagen no se vio: su probabilidad pasa a 0.
  PoseFrame insideImage(double width, double height) => PoseFrame(timestamp, {
        for (final MapEntry(key: key, value: k) in points.entries)
          key: (k.x < 0 || k.y < 0 || k.x > width || k.y > height)
              ? Keypoint(k.x, k.y, 0, z: k.z)
              : k,
      });

  double get seconds => timestamp.inMicroseconds / 1e6;
}
