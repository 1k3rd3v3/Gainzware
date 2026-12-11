import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart' show velocityRirEstimate;
import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/vision/vision.dart';

RepMetrics rep({required Duration toTurn, required Duration toRest, double rest = 160, double extreme = 55}) => RepMetrics(
      index: 0,
      restDeg: rest,
      extremeDeg: extreme,
      toTurn: toTurn,
      toRest: toRest,
      concentric: toTurn,
      concentricDegPerSec: 100,
      faults: const [],
      lowConfidence: false,
    );

void main() {
  test('tempo: avisa si la bajada dura menos de 1 s', () {
    // Curl: la concéntrica es subir (hacia el giro), la excéntrica volver.
    final fast = rep(toTurn: const Duration(milliseconds: 900), toRest: const Duration(milliseconds: 600));
    expect(tempoAdvice(fast, ConcentricPhase.toTurn), contains('0,6 s'));
    final controlled = rep(toTurn: const Duration(seconds: 1), toRest: const Duration(seconds: 2));
    expect(tempoAdvice(controlled, ConcentricPhase.toTurn), isNull);
    // Press: la excéntrica es bajar (hacia el giro).
    expect(tempoAdvice(fast, ConcentricPhase.toRest), contains('0,9 s'));
  });

  test('recorrido: fracción del objetivo del ejercicio', () {
    const signal = RepSignal(angle: JointAngle.elbow, restDeg: 160, turnDeg: 55, concentric: ConcentricPhase.toTurn);
    expect(romFraction(rep(toTurn: Duration.zero, toRest: Duration.zero), signal), closeTo(1, 1e-9));
    expect(romFraction(rep(toTurn: Duration.zero, toRest: Duration.zero, extreme: 107.5), signal), closeTo(0.5, 1e-9));
  });

  test('RIR por pérdida de velocidad: más pérdida, menos RIR, siempre con margen', () {
    expect(velocityRirEstimate(5).value, 4);
    expect(velocityRirEstimate(25).value, 2);
    expect(velocityRirEstimate(55).value, 0);
    expect(velocityRirEstimate(25).why.summary, contains('±1'));
    expect(velocityRirEstimate(25).why.summary, contains('sin validar'));
  });
}
