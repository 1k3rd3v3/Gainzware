import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

void main() {
  final curl = exerciseFromAssets('db_curl');
  final lateralRaise = exerciseFromAssets('db_lateral_raise');

  group('guía de encuadre', () {
    test('de perfil y con todo visible: sin avisos', () {
      // Hombros superpuestos (perfil): el lado oculto en la misma posición.
      final f = sideFrame(0, elbowDeg: 160, hiddenLikelihood: 0.9);
      expect(adviseFraming(f, curl.vision!), isEmpty);
    });

    test('sin persona: pide colocarse frente a la cámara', () {
      final f = sideFrame(0, likelihood: 0.1, hiddenLikelihood: 0.1);
      expect(adviseFraming(f, curl.vision!).single, contains('No te veo'));
    });

    test('cadera fuera del encuadre: cuenta igual, pero avisa que no revisa esa técnica', () {
      final f = sideFrame(0, elbowDeg: 90, shoulderFlexDeg: 20).insideImage(600, 330);
      // El curl se cuenta con hombro, codo y muñeca: la cadera no bloquea.
      expect(adviseFraming(f, curl.vision!), isEmpty);
      expect(framingNotes(f, curl.vision!).join(), contains('cadera'));
    });

    test('muñeca fuera del encuadre: no puede contar y lo dice', () {
      final f = sideFrame(0, elbowDeg: 170).insideImage(600, 330);
      expect(adviseFraming(f, curl.vision!).join(), contains('muñeca'));
    });

    test('de frente en un ejercicio lateral: no bloquea, mide en 3D', () {
      final f = frontFrame(0, abductionDeg: 10);
      expect(adviseFraming(f, curl.vision!), isEmpty);
      expect(framingNotes(f, curl.vision!).join(), contains('3D'));
      expect(viewOf(f), ViewKind.frontal);
    });

    test('de frente en elevaciones laterales: correcto', () {
      final f = frontFrame(0, abductionDeg: 20);
      expect(adviseFraming(f, lateralRaise.vision!), isEmpty);
    });
  });

  group('grabaciones', () {
    test('ida y vuelta a JSON sin perder la señal', () {
      final keys = repKeys(count: 3, rest: 160, turn: 50);
      final angle = track(keys);
      final frames = [
        for (var i = 0; i <= durationOf(keys) * fps; i++) sideFrame(i / fps, elbowDeg: angle(i / fps)),
      ];
      final original = PoseRecording(
        exerciseId: 'db_curl',
        recordedAt: DateTime(2026, 12, 10, 18),
        frames: frames,
        trueReps: 3,
      );
      final restored = PoseRecording.fromJson(original.toJson());
      expect(restored.trueReps, 3);
      expect(restored.frames.length, frames.length);

      // La misma grabación, analizada de nuevo, da el mismo conteo.
      final a = RepAnalyzer(curl);
      restored.frames.forEach(a.addFrame);
      expect(a.reps.length, 3);
    });

    test('un formato desconocido se rechaza', () {
      expect(
        () => PoseRecording.fromJson('{"format": 99}'),
        throwsFormatException,
      );
    });
  });
}
