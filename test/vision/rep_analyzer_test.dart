import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/library/exercise.dart' show JointAngle;
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

void main() {
  final curl = exerciseFromAssets('db_curl');
  final press = exerciseFromAssets('db_flat_press');
  final lateralRaise = exerciseFromAssets('db_lateral_raise');
  final goblet = exerciseFromAssets('db_goblet_squat');

  group('geometría', () {
    test('ángulo en el vértice', () {
      expect(angleAt(const Keypoint(0, -1, 1), const Keypoint(0, 0, 1),
              const Keypoint(1, 0, 1)),
          closeTo(90, 1e-9));
    });
    test('inclinación del tronco', () {
      expect(trunkLeanDeg(const Keypoint(1, 0, 1), const Keypoint(0, 1, 1)),
          closeTo(45, 1e-9));
    });
    test('el generador sintético produce los ángulos pedidos', () {
      final f = sideFrame(0, elbowDeg: 70, shoulderFlexDeg: 25, trunkDeg: 10);
      expect(measure(f, JointAngle.elbow, Side.left), closeTo(70, 1e-6));
      expect(measure(f, JointAngle.shoulderFlexion, Side.left), closeTo(25, 1e-6));
      expect(measure(f, JointAngle.trunkLean, Side.left), closeTo(10, 1e-6));
    });
    test('un punto fuera de la imagen no se mide aunque el modelo lo "vea"', () {
      // Encuadre de 600×330: el brazo entra, la cadera (y = 400) queda fuera.
      final f = sideFrame(0, elbowDeg: 90, shoulderFlexDeg: 20).insideImage(600, 330);
      expect(measure(f, JointAngle.elbow, Side.left), isNotNull);
      expect(measure(f, JointAngle.shoulderFlexion, Side.left), isNull);
      expect(measure(f, JointAngle.trunkLean, Side.left), isNull);
    });

    test('un punto poco confiable no se mide', () {
      final f = sideFrame(0, likelihood: 0.3);
      expect(measure(f, JointAngle.elbow, Side.left), isNull);
    });
  });

  group('filtro 1€', () {
    test('reduce el temblor sobre una señal quieta', () {
      final random = math.Random(1);
      final filter = OneEuroFilter();
      final raw = <double>[], filtered = <double>[];
      for (var i = 0; i < 300; i++) {
        final v = 100 + (random.nextDouble() - 0.5) * 8;
        raw.add(v);
        filtered.add(filter.filter(v, i / fps));
      }
      // Desviación estándar, no máximo − mínimo: el rango depende de un par
      // de valores extremos y mide mal el ruido.
      double std(List<double> xs) {
        final s = xs.skip(30).toList();
        final m = s.reduce((a, b) => a + b) / s.length;
        return math.sqrt(s.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / s.length);
      }

      expect(std(filtered), lessThan(std(raw) / 2));
    });
  });

  group('conteo de repeticiones', () {
    test('5 curls limpios → 5 reps, sin fallos y con ROM completo', () {
      final keys = repKeys(count: 5, rest: 160, turn: 50);
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.length, 5);
      expect(a.reps.every((r) => r.faults.isEmpty), isTrue);
      // El filtro recorta un poco los extremos: tolerancia de 10°.
      expect(a.reps.first.romDeg, closeTo(110, 10));
      expect(a.trackingQuality, 1);
    });

    test('con ruido de ±5° no cuenta de más ni de menos', () {
      final random = math.Random(42);
      final keys = repKeys(count: 8, rest: 160, turn: 50);
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys),
          (t) => sideFrame(t, elbowDeg: f(t) + (random.nextDouble() - 0.5) * 10));
      expect(a.reps.length, 8);
    });

    test('movimientos pequeños no son repeticiones', () {
      final keys = repKeys(count: 4, rest: 160, turn: 140);
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps, isEmpty);
    });

    test('media repetición cuenta, pero se marca recorrido parcial', () {
      final keys = repKeys(count: 3, rest: 160, turn: 90);
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.length, 3);
      expect(a.reps.first.faults.map((x) => x.id), contains('partial_rom'));
    });
  });

  group('fallos de técnica', () {
    test('codos que se adelantan en el curl', () {
      final keys = repKeys(count: 2, rest: 160, turn: 50);
      final elbow = track(keys);
      // El hombro se flexiona 40° justo cuando el codo sube.
      final drift = track([
        for (final (t, v) in keys) (t, v < 100 ? 40.0 : 0.0),
      ]);
      final a = RepAnalyzer(curl);
      run(a, durationOf(keys),
          (t) => sideFrame(t, elbowDeg: elbow(t), shoulderFlexDeg: drift(t)));
      expect(a.reps.length, 2);
      expect(a.reps.first.faults.map((x) => x.id), contains('elbow_drift'));
    });

    test('brazo que no se estira abajo: el fallo va a la siguiente repetición', () {
      // Empieza bien estirado (160°) pero entre reps solo vuelve a 130°.
      final keys = <(double, double)>[
        (0, 160), (0.5, 160), (1.5, 50), (2.5, 130), (3, 130), (4, 50), (5, 130), (5.5, 130),
      ];
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.length, 2);
      expect(a.reps[0].faults, isEmpty);
      expect(a.reps[1].faults.map((x) => x.id), contains('partial_rom'));
    });

    test('sentadilla poco profunda y tronco muy inclinado', () {
      final keys = repKeys(count: 2, rest: 170, turn: 110);
      final knee = track(keys);
      final a = RepAnalyzer(goblet);
      run(a, durationOf(keys),
          (t) => sideFrame(t, kneeDeg: knee(t), trunkDeg: knee(t) < 130 ? 55 : 5));
      expect(a.reps.length, 2);
      final ids = a.reps.first.faults.map((x) => x.id);
      expect(ids, containsAll(['shallow_depth', 'excessive_lean']));
    });
  });

  group('tempo y velocidad', () {
    test('el tempo no incluye la pausa antes de subir', () {
      // Pausa de 1.5 s, subida real de 1 s.
      final keys = repKeys(count: 2, rest: 160, turn: 50, pause: 1.5);
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.first.toTurn.inMilliseconds, closeTo(1000, 200));
    });

    test('press: la fase de esfuerzo es la subida (vuelta al inicio)', () {
      final keys = repKeys(count: 3, rest: 160, turn: 80, toTurn: 2, toRest: 1);
      final a = RepAnalyzer(press);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.length, 3);
      final r = a.reps.first;
      expect(r.concentric, r.toRest);
      expect(r.toTurn.inMilliseconds, greaterThan(r.toRest.inMilliseconds));
    });

    test('repeticiones cada vez más lentas → pérdida de velocidad', () {
      final keys = <(double, double)>[(0, 160)];
      var t = 0.0;
      for (final up in [0.8, 0.8, 1.0, 1.3, 1.8]) {
        keys..add((t += 0.5, 160))..add((t += up, 50))..add((t += 1, 160));
      }
      keys.add((t + 0.5, 160));
      final a = RepAnalyzer(curl);
      final f = track(keys);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(a.reps.length, 5);
      expect(a.velocityLossPct, greaterThan(30));
    });
  });

  group('calidad del seguimiento', () {
    test('el brazo tapado a medio movimiento marca la repetición como poco confiable', () {
      final keys = repKeys(count: 2, rest: 160, turn: 50);
      final f = track(keys);
      final a = RepAnalyzer(curl);
      // Durante 0.6 s de la primera repetición el modelo pierde el brazo.
      run(a, durationOf(keys),
          (t) => sideFrame(t, elbowDeg: f(t), likelihood: t > 0.9 && t < 1.5 ? 0.2 : 0.95));
      expect(a.reps.length, 2);
      expect(a.reps.first.lowConfidence, isTrue);
      expect(a.reps.last.lowConfidence, isFalse);
      expect(a.trackingQuality, lessThan(1));
    });

    test('el lado se fija al inicio y no salta al otro brazo', () {
      final keys = repKeys(count: 2, rest: 160, turn: 50);
      final f = track(keys);
      final a = RepAnalyzer(curl);
      run(a, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t),
          visible: t < 1 ? Side.right : Side.left, hiddenLikelihood: t < 1 ? 0.3 : 0.7));
      expect(a.lockedSide, Side.right);
    });
  });

  test('vista frontal: elevaciones laterales con ambos brazos', () {
    final keys = repKeys(count: 4, rest: 15, turn: 88);
    final f = track(keys);
    final a = RepAnalyzer(lateralRaise);
    run(a, durationOf(keys), (t) => frontFrame(t, abductionDeg: f(t)));
    expect(a.reps.length, 4);
    expect(a.reps.every((r) => r.faults.isEmpty), isTrue);
  });

  test('un ejercicio sin configuración de visión se rechaza', () {
    expect(() => RepAnalyzer(exerciseFromAssets('db_fly')), throwsArgumentError);
  });
}
