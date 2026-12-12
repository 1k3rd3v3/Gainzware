import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/library/figure.dart';
import 'package:gainzware/library/technique_guide.dart';

import 'split_planner_test.dart' show loadLibrary;

void main() {
  final library = loadLibrary();

  test('cada ejercicio tiene sus 4 fases, con duraciones del tempo', () {
    for (final e in library.all) {
      final steps = phaseGuide(e);
      expect(steps.map((s) => s.phase).toSet(), FigurePhase.values.toSet(), reason: e.id);
      expect(steps.first.phase, FigurePhase.start, reason: e.id);
      expect(steps.firstWhere((s) => s.phase == FigurePhase.concentric).seconds, FigureTempo.concentric);
      expect(steps.firstWhere((s) => s.phase == FigurePhase.eccentric).seconds, FigureTempo.eccentric);
    }
  });

  test('curl: primero la concéntrica (sube) con el recorrido del codo', () {
    final steps = phaseGuide(library.byId['db_curl']!);
    expect(steps[1].phase, FigurePhase.concentric);
    expect(steps[1].text, contains('el codo de'));
  });

  test('press: primero se baja controlando y después se empuja', () {
    final steps = phaseGuide(library.byId['db_flat_press']!);
    expect(steps[1].phase, FigurePhase.eccentric);
    expect(steps[3].phase, FigurePhase.concentric);
    expect(steps[3].text, startsWith('Empuja'));
  });

  test('la fase de la animación sigue al tempo y se activa más el músculo al vencer la carga', () {
    final spec = library.byId['db_curl']!.figure;
    expect(spec.phaseAt(0.1).phase, FigurePhase.start);
    expect(spec.phaseAt(FigureTempo.pauseAtRest + 0.5).phase, FigurePhase.concentric);
    expect(spec.phaseAt(FigureTempo.pauseAtRest + FigureTempo.concentric + 0.2).phase, FigurePhase.turn);
    expect(spec.phaseAt(FigureTempo.cycle - 0.1).phase, FigurePhase.eccentric);
    expect(FigurePhase.concentric.activation, greaterThan(FigurePhase.eccentric.activation));
  });
}
