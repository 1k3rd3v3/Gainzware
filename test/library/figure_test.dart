import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/library/exercise.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/library/figure.dart';

import 'library_test.dart' show loadFromDisk, yaml;

/// La figura animada sale del YAML; estas pruebas comprueban que la
/// geometría es coherente y que coincide con lo que mide la visión.
void main() {
  final library = loadFromDisk();

  double visionAngle(Exercise e, Skeleton s) => switch (e.vision!.rep.angle) {
        JointAngle.elbow => interiorAngle(s[Joint.shoulderRight], s[Joint.elbowRight], s[Joint.handRight]),
        JointAngle.knee => interiorAngle(s[Joint.hipRight], s[Joint.kneeRight], s[Joint.ankleRight]),
        JointAngle.hip => interiorAngle(s[Joint.neck], s[Joint.hipRight], s[Joint.kneeRight]),
        JointAngle.shoulderAbduction ||
        JointAngle.shoulderFlexion =>
          interiorAngle(s[Joint.hipRight], s[Joint.shoulderRight], s[Joint.elbowRight]),
        JointAngle.trunkLean => double.nan,
      };

  test('la figura de cada ejercicio con visión recorre los mismos ángulos (±15°)', () {
    for (final e in library.all.where((e) => e.vision != null)) {
      final rep = e.vision!.rep;
      final atRest = visionAngle(e, e.figure.skeletonAt(0));
      final atTurn = visionAngle(e, e.figure.skeletonAt(1));
      expect(atRest, closeTo(rep.restDeg, 15), reason: '${e.id}: inicio');
      expect(atTurn, closeTo(rep.turnDeg, 15), reason: '${e.id}: punto de giro');
    }
  });

  test('los segmentos no cambian de largo durante la animación', () {
    for (final e in library.all) {
      for (final t in [0.0, 0.5, 1.0]) {
        final s = e.figure.skeletonAt(t);
        expect((s[Joint.elbowRight] - s[Joint.shoulderRight]).length, closeTo(BodySize.upperArm, 1e-9));
        expect((s[Joint.kneeLeft] - s[Joint.hipLeft]).length, closeTo(BodySize.thigh, 1e-9));
        expect((s[Joint.ankleLeft] - s[Joint.kneeLeft]).length, closeTo(BodySize.shin, 1e-9));
      }
    }
  });

  test('el punto de apoyo queda fijo y a la altura del apoyo', () {
    final row = library.byId['db_curl']!.figure;
    final a = row.skeletonAt(0), b = row.skeletonAt(1);
    expect(a[Joint.ankleRight].y, closeTo(b[Joint.ankleRight].y, 1e-6));
    expect(a[Joint.ankleRight].z, closeTo(b[Joint.ankleRight].z, 1e-6));
  });

  test('el codo de la figura es exactamente el ángulo pedido', () {
    final s = solvePose(const BodyPose(right: LimbPose(shoulderFlex: 30, shoulderAbd: 40, elbow: 75)));
    expect(interiorAngle(s[Joint.shoulderRight], s[Joint.elbowRight], s[Joint.handRight]), closeTo(75, 1e-6));
  });

  test('tempo: la concéntrica dura menos que la excéntrica', () {
    final curl = library.byId['db_curl']!.figure; // concéntrica = subir (hacia el giro)
    expect(curl.tAt(0), 0);
    final reachTurn = FigureTempo.pauseAtRest + FigureTempo.concentric;
    expect(curl.tAt(reachTurn + 0.01), 1);
    expect(curl.tAt(FigureTempo.cycle), 0); // ciclo completo
    final press = library.byId['db_flat_press']!.figure; // concéntrica = volver al inicio
    expect(press.tAt(reachTurn + 0.01), lessThan(1)); // aún bajando, más lento
  });

  test('sin vision.rep la figura debe declarar su fase concéntrica', () {
    expect(
      () => ExerciseLibrary.parseYaml(
          yaml(figure: 'figure: {support: floor, contact: [feet], rest: {elbow: 160}, turn: {elbow: 60}}'),
          source: 'x'),
      throwsA(isA<LibraryFormatException>()),
    );
  });

  test('una clave de pose mal escrita es un error con su ruta', () {
    expect(
      () => ExerciseLibrary.parseYaml(
          yaml(figure: 'figure: {support: floor, contact: [feet], concentric: toTurn, rest: {elbo: 160}, turn: {}}'),
          source: 'x'),
      throwsA(isA<LibraryFormatException>()
          .having((e) => e.message, 'message', contains('figure.rest'))),
    );
  });

  test('un ángulo fuera de rango es un error', () {
    expect(
      () => ExerciseLibrary.parseYaml(
          yaml(figure: 'figure: {support: floor, contact: [feet], concentric: toTurn, rest: {elbow: 200}, turn: {}}'),
          source: 'x'),
      throwsA(isA<LibraryFormatException>()),
    );
  });
}
