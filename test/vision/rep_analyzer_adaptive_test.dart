import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/library/exercise.dart' show JointAngle;
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

/// El cuerpo de [sideFrame] girado [yawDeg] alrededor del eje vertical: la
/// cámara te ve en diagonal. Los hombros se separan ±60 px en profundidad,
/// así que de frente (90°) se verían separados y de perfil (0°) juntos.
PoseFrame turnedFrame(double t, {required double elbowDeg, required double yawDeg}) {
  final base = sideFrame(t, elbowDeg: elbowDeg, shoulderFlexDeg: 10, hiddenLikelihood: 0.95);
  final yaw = yawDeg * math.pi / 180;
  const cx = 300.0;
  return PoseFrame(base.timestamp, {
    for (final MapEntry(key: (side, point), value: k) in base.points.entries)
      (side, point): () {
        // Cada lado del cuerpo está desplazado en profundidad.
        final depth = side == Side.left ? -60.0 : 60.0;
        final dx = k.x - cx;
        return Keypoint(
          cx + dx * math.cos(yaw) + depth * math.sin(yaw),
          k.y,
          0.95,
          z: -dx * math.sin(yaw) + depth * math.cos(yaw),
        );
      }(),
  });
}

void main() {
  final curl = exerciseFromAssets('db_curl');

  test('recorrido corto pero constante: cuenta todas y aprende tu rango', () {
    // Solo el 60 % del recorrido de la ficha en cada repetición.
    final keys = repKeys(count: 6, rest: 160, turn: 95);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
    expect(a.reps.length, 6);
    // Ya no exige el 50 % de la ficha: el umbral está dentro de tu rango.
    expect(a.leaveThreshold, lessThan(leaveRestProgress));
  });

  test('si el brazo vigilado desaparece entre series, cambia al otro y sigue contando', () {
    final keys = repKeys(count: 4, rest: 160, turn: 50, pause: 1.2);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    // Las 2 primeras se ve el derecho; después solo el izquierdo.
    final switchAt = keys[7].$1; // reposo tras la segunda repetición
    run(a, durationOf(keys), (t) => sideFrame(t,
        elbowDeg: f(t),
        visible: t < switchAt ? Side.right : Side.left,
        hiddenLikelihood: 0.1));
    expect(a.lockedSide, Side.left);
    expect(a.reps.length, 4);
  });

  test('en diagonal mide en 3D y el recorrido sale como el real', () {
    final keys = repKeys(count: 5, rest: 160, turn: 50);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    run(a, durationOf(keys), (t) => turnedFrame(t, elbowDeg: f(t), yawDeg: 35));
    expect(viewOf(turnedFrame(0, elbowDeg: 160, yawDeg: 35)), ViewKind.oblique);
    expect(a.useDepth, isTrue);
    expect(a.reps.length, 5);
    for (final r in a.reps.skip(1)) {
      expect(r.depth, isTrue);
      expect(r.romDeg, closeTo(110, 10)); // criterio de éxito: ±10°
    }
  });

  test('en diagonal sin 3D el recorrido se deformaría (por eso existe el 3D)', () {
    final top = turnedFrame(0, elbowDeg: 50, yawDeg: 35);
    final flat = measure(top, JointAngle.elbow, Side.left)!;
    final real = measure(top, JointAngle.elbow, Side.left, depth: true)!;
    expect((flat - 50).abs(), greaterThan((real - 50).abs()));
  });

  test('fases: subida, giro y bajada en un curl', () {
    final keys = repKeys(count: 1, rest: 160, turn: 50, toTurn: 1, toRest: 2);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    final seen = <MovementPhase>[];
    for (var i = 0; i <= durationOf(keys) * fps; i++) {
      a.addFrame(sideFrame(i / fps, elbowDeg: f(i / fps)));
      if (a.takePhaseChange() case final p?) seen.add(p);
    }
    // En el curl la fase de esfuerzo es la subida (hacia el giro).
    expect(seen, containsAllInOrder([MovementPhase.concentric, MovementPhase.eccentric, MovementPhase.rest]));
  });

  test('fin de serie: quieto 4 s tras las repeticiones → lo avisa una vez', () {
    final keys = [...repKeys(count: 3, rest: 160, turn: 50), (12.0, 160.0)];
    final f = track(keys);
    final a = RepAnalyzer(curl);
    var ends = 0;
    for (var i = 0; i <= 12 * fps; i++) {
      a.addFrame(sideFrame(i / fps, elbowDeg: f(i / fps)));
      if (a.takeSetEnd()) ends++;
    }
    expect(a.reps.length, 3);
    expect(ends, 1);
    expect(a.setEnded, isTrue);
  });

  test('fin de serie: si sales de la cámara 3 s, también', () {
    final keys = repKeys(count: 2, rest: 160, turn: 50);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    final end = durationOf(keys);
    run(a, end + 4, (t) => sideFrame(t, elbowDeg: f(math.min(t, end)), likelihood: t > end ? 0.1 : 0.95));
    expect(a.setEnded, isTrue);
  });

  test('sin repeticiones no hay "fin de serie" aunque estés quieto', () {
    final a = RepAnalyzer(curl);
    run(a, 8, (t) => sideFrame(t, elbowDeg: 160));
    expect(a.setEnded, isFalse);
  });

  test('cada repetición trae más datos: pico de velocidad, giro y tiempo bajo tensión', () {
    final keys = repKeys(count: 2, rest: 160, turn: 50, toTurn: 1, toRest: 2);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
    final r = a.reps.last;
    expect(r.peakDegPerSec, greaterThan(r.concentricDegPerSec * 0.9));
    expect(r.tut.inMilliseconds, closeTo(3000, 400));
  });
}
