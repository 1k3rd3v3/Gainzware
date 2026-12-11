/// Guía de encuadre: antes de contar, ¿la cámara ve lo que necesita?
/// Un mal encuadre (como el 35 % de seguimiento de la primera prueba) es la
/// causa más común de mediciones malas, y se corrige con una frase.
library;

import 'dart:math' as math;

import '../library/exercise.dart';
import 'angles.dart';
import 'pose.dart';

/// Ancho de hombros ÷ largo del tronco. De frente suele ser ~0.7; de perfil
/// los hombros se superponen y baja a ~0.1–0.3. Umbrales provisionales.
const double facingCameraMinRatio = 0.45;
const double sidewaysMaxRatio = 0.3;

const _pointNames = {
  BodyPoint.shoulder: 'hombro',
  BodyPoint.elbow: 'codo',
  BodyPoint.wrist: 'muñeca',
  BodyPoint.hip: 'cadera',
  BodyPoint.knee: 'rodilla',
  BodyPoint.ankle: 'tobillo',
};

/// Mensajes para el usuario; lista vacía = encuadre correcto.
List<String> adviseFraming(PoseFrame frame, VisionSpec spec) {
  final needed = <BodyPoint>{
    ...pointsFor(spec.rep.angle),
    for (final f in spec.faults) ...pointsFor(f.angle),
  };
  bool seen(Side s, BodyPoint p) => (frame.point(s, p)?.likelihood ?? 0) >= minLikelihood;

  if (!Side.values.any((s) => needed.any((p) => seen(s, p)))) {
    return ['No te veo: colócate frente a la cámara.'];
  }

  final advice = <String>[];
  // En vista lateral basta un lado; en frontal se necesitan ambos.
  final sides = spec.view == CameraView.lateral
      ? [
          Side.values.reduce((a, b) =>
              needed.where((p) => seen(a, p)).length >= needed.where((p) => seen(b, p)).length
                  ? a
                  : b),
        ]
      : Side.values;
  final missing = <BodyPoint>{
    for (final s in sides)
      for (final p in needed)
        if (!seen(s, p)) p,
  };
  if (missing.isNotEmpty) {
    final names = BodyPoint.values.where(missing.contains).map((p) => _pointNames[p]).join(', ');
    advice.add('No veo: $names. Aléjate o ajusta la cámara para que entren en la imagen.');
  }

  final ratio = _shoulderToTorsoRatio(frame);
  if (ratio != null) {
    if (spec.view == CameraView.lateral && ratio > facingCameraMinRatio) {
      advice.add('Gírate de perfil: este ejercicio se mide de lado.');
    } else if (spec.view == CameraView.frontal && ratio < sidewaysMaxRatio) {
      advice.add('Ponte de frente a la cámara: este ejercicio se mide de frente.');
    }
  }
  return advice;
}

double? _shoulderToTorsoRatio(PoseFrame f) {
  final ls = f.point(Side.left, BodyPoint.shoulder);
  final rs = f.point(Side.right, BodyPoint.shoulder);
  final lh = f.point(Side.left, BodyPoint.hip);
  final rh = f.point(Side.right, BodyPoint.hip);
  if ([ls, rs].any((k) => k == null || k.likelihood < minLikelihood)) return null;
  // Tronco: del hombro a la cadera del lado que se vea mejor.
  final side = (lh?.likelihood ?? 0) >= (rh?.likelihood ?? 0) ? Side.left : Side.right;
  final shoulder = side == Side.left ? ls! : rs!;
  final hip = side == Side.left ? lh : rh;
  if (hip == null || hip.likelihood < minLikelihood) return null;
  final torso = math.sqrt(math.pow(shoulder.x - hip.x, 2) + math.pow(shoulder.y - hip.y, 2));
  if (torso == 0) return null;
  return (ls!.x - rs!.x).abs() / torso;
}
