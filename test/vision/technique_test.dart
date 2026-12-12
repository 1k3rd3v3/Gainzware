import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

void main() {
  final curl = exerciseFromAssets('db_curl');
  final raise = exerciseFromAssets('db_lateral_raise');

  List<RepMetrics> curlReps({double toRest = 2, double turn = 50, int count = 5}) {
    final keys = repKeys(count: count, rest: 160, turn: turn, toRest: toRest);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
    return a.reps;
  }

  group('datos por repetición', () {
    test('curva del ángulo: 24 muestras de inicio a fin, con el giro en medio', () {
      final r = curlReps(toRest: 1).last;
      expect(r.curve, hasLength(curvePoints));
      expect(r.curve.first.$1, 0);
      expect(r.curve.last.$1, 1);
      final lowest = r.curve.map((c) => c.$2).reduce((a, b) => a < b ? a : b);
      expect(lowest, closeTo(50, 8));
    });

    test('trayectoria: en un curl lo que más se mueve es la muñeca', () {
      final r = curlReps().last;
      expect(r.pathPoint, BodyPoint.wrist);
      expect(r.path, hasLength(curvePoints));
      expect(r.path.first.$1, closeTo(0, 1e-9));
      // La muñeca sube (y negativa) al flexionar el codo.
      expect(r.path.map((p) => p.$2).reduce((a, b) => a < b ? a : b), lessThan(-0.2));
    });

    test('de perfil no hay simetría (no se ven los dos lados)', () {
      expect(curlReps().last.asymmetryPct, isNull);
    });

    test('de frente, un brazo que sube menos: asimetría medida', () {
      final keys = repKeys(count: 4, rest: 15, turn: 85);
      final f = track(keys);
      final a = RepAnalyzer(raise);
      run(a, durationOf(keys), (t) => frontFrame(t, abductionDeg: f(t), rightAbductionDeg: 15 + (f(t) - 15) * 0.7));
      expect(a.reps, isNotEmpty);
      // Recorridos 70° y 49°: diferencia 21 / media 59.5 ≈ 35 %.
      expect(a.reps.last.asymmetryPct, closeTo(35, 8));
    });
  });

  group('nota de técnica', () {
    test('recorrido completo, bajada de 2 s y sin fallos: excelente', () {
      final s = scoreRep(curlReps().last, curl.vision!);
      expect(s.value, greaterThan(85));
      expect(s.grade, 'Excelente');
    });

    test('dejarse caer en 0,3 s baja la parte de control a 0', () {
      final s = scoreRep(curlReps(toRest: 0.3).last, curl.vision!);
      expect(s.parts.firstWhere((p) => p.label == 'Control').value, 0);
      expect(s.value, lessThan(scoreRep(curlReps().last, curl.vision!).value));
    });

    test('media repetición: el recorrido puntúa proporcional', () {
      final s = scoreRep(curlReps(turn: 105).last, curl.vision!);
      final rom = s.parts.firstWhere((p) => p.label == 'Recorrido');
      expect(rom.value, lessThan(0.7));
    });

    test('lo que no se mide no cuenta: sin simetría, la nota sigue sobre 100', () {
      final s = scoreRep(curlReps().last, curl.vision!);
      expect(s.parts.any((p) => p.label == 'Simetría'), isFalse);
      expect(s.value, lessThanOrEqualTo(100));
    });

    test('serie: media de repeticiones con constancia del recorrido', () {
      final set = scoreSet(curlReps(), curl.vision!)!;
      expect(set.perRep, hasLength(greaterThanOrEqualTo(3)));
      expect(set.romCvPct, lessThan(romCvOkPct));
      expect(set.value, greaterThan(80));
    });

    test('etiquetas por rango', () {
      expect(gradeOf(90), 'Excelente');
      expect(gradeOf(72), 'Buena');
      expect(gradeOf(55), 'Mejorable');
      expect(gradeOf(10), 'Revisar');
    });
  });

  test('trayectoria repetible: las repeticiones iguales casi no se separan de la media', () {
    final c = pathConsistency(curlReps())!;
    expect(c.mean, hasLength(curvePoints));
    for (final d in c.deviationPct) {
      expect(d, lessThan(5));
    }
  });

  test('el informe de la serie lleva nota, curvas y trayectorias', () {
    final reps = curlReps();
    final r = SetReport.from(curl, reps, context: const SetContext(setNumber: 1, plannedSets: 3, targetRir: 2));
    expect(r.score, isNotNull);
    expect(r.repScores, isNotEmpty);
    expect(r.curves, isNotEmpty);
    expect(r.paths, isNotEmpty);
    expect(r.lines.map((l) => l.$1), contains('Nota técnica'));
    expect(r.speech(lastSet: false), contains('de 100'));
  });

  test('la estela en vivo sigue a la muñeca y dura como mucho 1,5 s', () {
    final keys = repKeys(count: 2, rest: 160, turn: 50);
    final f = track(keys);
    final a = RepAnalyzer(curl);
    run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
    expect(a.livePoint, BodyPoint.wrist);
    expect(a.trail.length, inInclusiveRange(2, (trailLength.inMilliseconds / 1000 * fps).ceil() + 1));
  });

  test('VBT estimada: un curl a velocidad normal da del orden de décimas de m/s', () {
    final r = curlReps().last;
    final v = estimatedVelocityMps(r, curl.vision!, heightCm: 178)!;
    expect(v, inInclusiveRange(0.1, 1.5));
    // Más alto con la misma imagen = más metros por píxel.
    expect(estimatedVelocityMps(r, curl.vision!, heightCm: 190)!, greaterThan(v));
  });
}
