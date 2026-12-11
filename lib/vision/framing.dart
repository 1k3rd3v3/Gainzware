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

/// Desde dónde te ve la cámara, por la proporción hombros / tronco.
enum ViewKind { frontal, lateral, oblique }

/// `null` si no se ven hombros y cadera.
ViewKind? viewOf(PoseFrame frame) {
  final r = _shoulderToTorsoRatio(frame);
  if (r == null) return null;
  if (r >= facingCameraMinRatio) return ViewKind.frontal;
  if (r <= sidewaysMaxRatio) return ViewKind.lateral;
  return ViewKind.oblique;
}

/// ¿La vista actual es la que pide la ficha? Si no, se mide en 3D.
bool matchesSpec(ViewKind? view, CameraView spec) => switch (view) {
      null => true,
      ViewKind.lateral => spec == CameraView.lateral,
      ViewKind.frontal => spec == CameraView.frontal,
      ViewKind.oblique => false,
    };

/// Lo IMPRESCINDIBLE para contar (lista vacía = puedes empezar): que se vean
/// los tres puntos del ángulo principal, de al menos un lado. Ya no se exige
/// estar exactamente de perfil o de frente: fuera de esa vista se mide en 3D
/// (ADR 0013). Lo recomendable va en [framingNotes].
List<String> adviseFraming(PoseFrame frame, VisionSpec spec) {
  final needed = pointsFor(spec.rep.angle);
  bool seen(Side s, BodyPoint p) => (frame.point(s, p)?.likelihood ?? 0) >= minLikelihood;

  final all = {...needed, for (final f in spec.faults) ...pointsFor(f.angle)};
  if (!Side.values.any((s) => all.any((p) => seen(s, p)))) {
    return ['No te veo: colócate frente a la cámara.'];
  }
  // El lado que mejor se ve.
  final best = Side.values.reduce((a, b) =>
      needed.where((p) => seen(a, p)).length >= needed.where((p) => seen(b, p)).length ? a : b);
  final missing = {for (final p in needed) if (!seen(best, p)) p};
  if (missing.isEmpty) return const [];
  final names = BodyPoint.values.where(missing.contains).map((p) => _pointNames[p]).join(', ');
  return ['No veo: $names. Aléjate o ajusta la cámara para que entren en la imagen.'];
}

/// Recomendaciones que NO impiden contar: puntos para detectar fallos que
/// no se ven, o una vista distinta de la ideal.
List<String> framingNotes(PoseFrame frame, VisionSpec spec) {
  bool seen(Side s, BodyPoint p) => (frame.point(s, p)?.likelihood ?? 0) >= minLikelihood;
  final faultPoints = {for (final f in spec.faults) ...pointsFor(f.angle)};
  final notes = <String>[];
  final missing = {
    for (final p in faultPoints)
      if (!Side.values.any((s) => seen(s, p))) p,
  };
  if (missing.isNotEmpty) {
    final names = BodyPoint.values.where(missing.contains).map((p) => _pointNames[p]).join(', ');
    notes.add('Para revisar la técnica también necesito ver: $names.');
  }
  final view = viewOf(frame);
  if (!matchesSpec(view, spec.view)) {
    notes.add(spec.view == CameraView.lateral
        ? 'Mido en 3D; de perfil es aún más preciso.'
        : 'Mido en 3D; de frente es aún más preciso.');
  }
  return notes;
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
