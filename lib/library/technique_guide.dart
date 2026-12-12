/// Guía de la repetición por fases (ADR 0019), generada desde la ficha:
/// patrón de movimiento, ángulos de `vision.rep` y el tempo de la figura.
/// Dart puro: así cada ejercicio nuevo la tiene sin escribir texto.
library;

import 'exercise.dart';
import 'figure.dart';

class PhaseStep {
  const PhaseStep({required this.phase, required this.seconds, required this.text});

  final FigurePhase phase;
  final double seconds;
  final String text;
}

String _jointName(JointAngle a) => switch (a) {
      JointAngle.elbow => 'el codo',
      JointAngle.knee => 'la rodilla',
      JointAngle.hip => 'la cadera',
      JointAngle.shoulderFlexion || JointAngle.shoulderAbduction => 'el hombro',
      JointAngle.trunkLean => 'el tronco',
    };

/// Verbo de la fase que vence a la carga, según el patrón.
String _effortVerb(MovementPattern p) => switch (p) {
      MovementPattern.horizontalPush || MovementPattern.verticalPush || MovementPattern.elbowExtension => 'Empuja',
      MovementPattern.horizontalPull ||
      MovementPattern.verticalPull ||
      MovementPattern.shoulderExtension ||
      MovementPattern.shoulderHorizontalAbduction =>
        'Tira',
      MovementPattern.squat || MovementPattern.lunge => 'Sube empujando el suelo',
      MovementPattern.hinge || MovementPattern.hipExtension => 'Extiende la cadera',
      _ => 'Sube',
    };

/// Los cuatro momentos de una repetición, con su duración en la animación.
List<PhaseStep> phaseGuide(Exercise e) {
  final rep = e.vision?.rep;
  final concentricToTurn = e.figure.concentric == ConcentricPhase.toTurn;
  String range(int from, int to) => rep == null ? '' : ': ${_jointName(rep.angle)} de $from° a $to°';
  final (effortFrom, effortTo) = rep == null
      ? (0, 0)
      : concentricToTurn
          ? (rep.restDeg, rep.turnDeg)
          : (rep.turnDeg, rep.restDeg);
  final effort = PhaseStep(
    phase: FigurePhase.concentric,
    seconds: FigureTempo.concentric,
    text: '${_effortVerb(e.pattern)} con intención, venciendo la carga${range(effortFrom, effortTo)}. '
        'Suelta el aire al final.',
  );
  final control = PhaseStep(
    phase: FigurePhase.eccentric,
    seconds: FigureTempo.eccentric,
    text: 'Cede controlando${range(effortTo, effortFrom)}. El control al bajar también es estímulo: '
        'no la dejes caer.',
  );
  final turn = PhaseStep(
    phase: FigurePhase.turn,
    seconds: FigureTempo.pauseAtTurn,
    text: e.compound
        ? 'Punto de giro: sin rebotar ni perder la postura.'
        : 'Punto de giro: aprieta el músculo un instante.',
  );
  final start = PhaseStep(
    phase: FigurePhase.start,
    seconds: FigureTempo.pauseAtRest,
    text: 'Posición de inicio estable: respira y coloca el cuerpo antes de cada repetición.',
  );
  // En el orden en que ocurren: si la concéntrica es la vuelta (press,
  // sentadilla), primero se baja controlando.
  return concentricToTurn ? [start, effort, turn, control] : [start, control, turn, effort];
}
