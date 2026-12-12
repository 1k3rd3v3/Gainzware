import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

/// Repetición de curl con los datos justos para el entrenador.
RepMetrics curlRep(
  int index, {
  double extreme = 55,
  double eccentric = 2,
  List<DetectedFault> faults = const [],
  double? drift,
  Duration stall = Duration.zero,
  double speed = 100,
}) =>
    RepMetrics(
      index: index,
      restDeg: 160,
      extremeDeg: extreme,
      toTurn: const Duration(seconds: 1),
      toRest: Duration(milliseconds: (eccentric * 1000).round()),
      concentric: const Duration(seconds: 1),
      concentricDegPerSec: speed,
      faults: faults,
      lowConfidence: false,
      driftPct: drift,
      stall: stall,
    );

const swing = DetectedFault(id: 'body_swing', message: 'Te estás balanceando.', measuredDeg: 20, thresholdDeg: 12);

void main() {
  final curl = exerciseFromAssets('db_curl');
  const first = SetContext(setNumber: 1, plannedSets: 3, targetRir: 2);

  group('estabilidad y atascos (analizador)', () {
    test('el codo que se adelanta 20° se mide como desvío; el curl limpio no', () {
      final keys = repKeys(count: 3, rest: 160, turn: 55);
      final f = track(keys);
      final clean = RepAnalyzer(curl);
      run(clean, durationOf(keys), (t) => sideFrame(t, elbowDeg: f(t)));
      expect(clean.reps.first.driftPct, lessThan(3));

      final drifting = RepAnalyzer(curl);
      // El hombro se flexiona 20° a la vez que sube la mancuerna.
      run(drifting, durationOf(keys),
          (t) => sideFrame(t, elbowDeg: f(t), shoulderFlexDeg: (160 - f(t)) / 105 * 20));
      // 100 px · sen 20° ≈ 34 px sobre un tronco de 200 px ≈ 17 %.
      expect(drifting.reps.first.driftPct, closeTo(17, 3));
    });

    test('una pausa a mitad de la subida es un atasco; una subida fluida no', () {
      final smooth = repKeys(count: 1, rest: 160, turn: 55);
      final f1 = track(smooth);
      final a = RepAnalyzer(curl);
      run(a, durationOf(smooth), (t) => sideFrame(t, elbowDeg: f1(t)));
      expect(a.reps.single.stuck, isFalse);

      const keys = [(0.0, 160.0), (0.5, 160.0), (1.0, 107.0), (1.6, 106.0), (2.0, 55.0), (3.0, 160.0), (3.5, 160.0)];
      final f2 = track(keys);
      final b = RepAnalyzer(curl);
      run(b, 3.5, (t) => sideFrame(t, elbowDeg: f2(t)));
      expect(b.reps.single.stuck, isTrue);
      expect(b.reps.single.stall.inMilliseconds, greaterThan(400));
    });
  });

  group('al empezar la serie', () {
    test('primera serie: número y la primera clave de técnica', () {
      expect(SetCoach(curl, first).opening().say, 'Serie 1 de 3. Codos pegados.');
    });

    test('si la serie anterior tuvo un patrón de error, se recuerda la corrección', () {
      final prevCoach = SetCoach(curl, first);
      final prev = prevCoach.report([
        for (var i = 1; i <= 6; i++) curlRep(i, faults: i.isEven ? const [swing] : const []),
      ]);
      expect(prev.focus.ok, isFalse);
      final second = SetCoach(curl, SetContext(setNumber: 2, plannedSets: 3, targetRir: 2, previous: prev));
      expect(second.opening().say, 'Serie 2 de 3. Para esta: Te estás balanceando.');
    });

    test('última serie de un aislamiento: permiso para llegar al fallo', () {
      final last = SetCoach(curl, const SetContext(setNumber: 3, plannedSets: 3, targetRir: 2));
      expect(last.opening().say, 'Última serie. Si quieres, llega al fallo.');
    });
  });

  group('durante la serie', () {
    test('repetición limpia: solo el número', () {
      final coach = SetCoach(curl, first);
      final cue = coach.onRep(curlRep(1), [curlRep(1)]);
      expect(cue.say, '1.');
      expect(cue.show, isNull);
    });

    test('el mismo fallo no se repite en voz en reps seguidas, pero sigue en pantalla', () {
      final coach = SetCoach(curl, first);
      final reps = <RepMetrics>[];
      final said = <String>[];
      for (var i = 1; i <= 4; i++) {
        reps.add(curlRep(i, faults: const [swing]));
        final cue = coach.onRep(reps.last, reps);
        said.add(cue.say);
        expect(cue.show, 'Te estás balanceando.');
        expect(cue.alert, isTrue);
      }
      expect(said, ['1. Te estás balanceando.', '2.', '3.', '4. Te estás balanceando.']);
    });

    test('prioridad: el fallo de técnica va antes que el tempo', () {
      final coach = SetCoach(curl, first);
      final rep = curlRep(1, faults: const [swing], eccentric: 0.5);
      expect(coach.onRep(rep, [rep]).kind, CueKind.fault);
      final rep2 = curlRep(2, faults: const [swing], eccentric: 0.5);
      // El fallo se dijo hace una rep: ahora toca el tempo.
      expect(coach.onRep(rep2, [rep, rep2]).say, '2. Controla la bajada.');
    });

    test('repetición parcial y codo que se mueve', () {
      final coach = SetCoach(curl, first);
      final partial = curlRep(1, extreme: 110);
      expect(coach.onRep(partial, [partial]).say, '1. Recorrido completo.');
      final drift = curlRep(2, drift: 25);
      expect(coach.onRep(drift, [partial, drift]).say, '2. Codo quieto; que no se vaya adelante.');
    });

    test('acortar el recorrido al final de la serie', () {
      final coach = SetCoach(curl, first);
      final reps = [curlRep(1), curlRep(2), curlRep(3), curlRep(4, extreme: 72)];
      expect(coach.onRep(reps.last, reps).kind, CueKind.shortening);
    });

    test('la pérdida de velocidad avisa en dos escalones: en el objetivo y al pasarlo', () {
      final coach = SetCoach(curl, first);
      final reps = [for (var i = 1; i <= 6; i++) curlRep(i)];
      expect(coach.onRep(reps[2], reps.take(3).toList(), velocityLossPct: 10).say, '3.');
      // −25 % → RIR 2 = tu objetivo: una más y termina.
      expect(coach.onRep(reps[3], reps.take(4).toList(), velocityLossPct: 25).say, '4. Te quedan unas 2: una más y termina.');
      // −35 % → RIR 1: ya pasaste el objetivo.
      expect(coach.onRep(reps[4], reps.take(5).toList(), velocityLossPct: 35).say, '5. Para aquí: ya pasaste tu objetivo.');
      // Cada aviso, una sola vez.
      expect(coach.onRep(reps[5], reps.take(6).toList(), velocityLossPct: 40).say, '6.');
    });

    test('última serie de un aislamiento: no pide parar (llegar al fallo es la idea)', () {
      final coach = SetCoach(curl, const SetContext(setNumber: 3, plannedSets: 3, targetRir: 2));
      final reps = [for (var i = 1; i <= 5; i++) curlRep(i)];
      expect(coach.onRep(reps[4], reps, velocityLossPct: 35).say, '5. Te quedan unas 1.');
    });

    test('voz de fases: palabra corta según el ejercicio', () {
      final coach = SetCoach(curl, first);
      expect(coach.onPhase(MovementPhase.concentric)!.say, 'Sube.');
      expect(coach.onPhase(MovementPhase.eccentric)!.say, 'Baja lento.');
      expect(coach.onPhase(MovementPhase.turn)!.say, 'Aprieta.'); // aislamiento
      expect(coach.onPhase(MovementPhase.rest), isNull);
    });

    test('fin de serie: cuenta, reserva estimada y qué hacer', () {
      final coach = SetCoach(curl, first);
      final reps = [for (var i = 1; i <= 8; i++) curlRep(i)];
      final end = coach.onSetEnd(reps, velocityLossPct: 25);
      expect(end.kind, CueKind.end);
      expect(end.say, 'Serie terminada: 8 repeticiones. Te quedaban unas 2. Anota tu RIR y guarda.');
    });

    test('un aviso que cede el turno a un fallo se dice en la repetición siguiente', () {
      final coach = SetCoach(curl, first);
      final stuck = curlRep(1, faults: const [swing], stall: const Duration(milliseconds: 500));
      expect(coach.onRep(stuck, [stuck]).kind, CueKind.fault);
      final next = curlRep(2);
      expect(coach.onRep(next, [stuck, next]).say, '2.');
      final stuckAgain = curlRep(3, stall: const Duration(milliseconds: 500));
      expect(coach.onRep(stuckAgain, [stuck, next, stuckAgain]).kind, CueKind.stall);
    });

    test('un atasco se avisa una vez', () {
      final coach = SetCoach(curl, first);
      final stuck = curlRep(5, stall: const Duration(milliseconds: 500));
      expect(coach.onRep(stuck, [stuck]).kind, CueKind.stall);
      final again = curlRep(9, stall: const Duration(milliseconds: 500));
      expect(coach.onRep(again, [stuck, again]).say, '9.');
    });
  });

  group('resumen de la serie', () {
    test('serie limpia: sin corrección', () {
      final r = SetCoach(curl, first).report([for (var i = 1; i <= 8; i++) curlRep(i, drift: 5)]);
      expect(r.focus.ok, isTrue);
      expect(r.romPct, closeTo(100, 0.1));
      expect(r.speech(lastSet: false), startsWith('Serie hecha: 8 repeticiones. Técnica '));
      expect(r.speech(lastSet: false), endsWith('de 100. Técnica estable: repite así.'));
    });

    test('un fallo aislado no es un patrón; repetido sí, y usa la corrección de la ficha', () {
      final once = SetCoach(curl, first).report([
        curlRep(1, faults: const [swing]),
        for (var i = 2; i <= 8; i++) curlRep(i),
      ]);
      expect(once.focus.ok, isTrue);

      final often = SetCoach(curl, first).report([
        for (var i = 1; i <= 6; i++) curlRep(i, faults: i <= 3 ? const [swing] : const []),
      ]);
      expect(often.focus.ok, isFalse);
      expect(often.focus.why, contains('3 de 6'));
      expect(often.focus.why, contains('apóyate en una pared'));
      expect(often.speech(lastSet: false), contains('Para la siguiente: Te estás balanceando.'));
    });

    test('prioridades del resumen: recorrido antes que estabilidad y tempo', () {
      final r = SetCoach(curl, first).report([
        for (var i = 1; i <= 6; i++) curlRep(i, extreme: 115, drift: 30, eccentric: 0.4),
      ]);
      expect(r.focus.say, startsWith('Recorrido completo'));
      final s = SetCoach(curl, first).report([for (var i = 1; i <= 6; i++) curlRep(i, drift: 30, eccentric: 0.4)]);
      expect(s.focus.say, 'Codo quieto; que no se vaya adelante.');
      final t = SetCoach(curl, first).report([for (var i = 1; i <= 6; i++) curlRep(i, eccentric: 0.4)]);
      expect(t.focus.say, 'Baja en unos 2 segundos.');
    });

    test('poca pérdida de velocidad: te sobraban repeticiones', () {
      final r = SetCoach(curl, first).report([for (var i = 1; i <= 8; i++) curlRep(i)], velocityLossPct: 5);
      expect(r.rir!.value, greaterThanOrEqualTo(4));
      expect(r.focus.say, startsWith('Te sobraban repeticiones'));
    });

    test('compara con la serie anterior', () {
      final prev = SetCoach(curl, first).report([for (var i = 1; i <= 6; i++) curlRep(i)]);
      final now = SetCoach(curl, SetContext(setNumber: 2, plannedSets: 3, targetRir: 2, previous: prev))
          .report([for (var i = 1; i <= 6; i++) curlRep(i, extreme: 76)]);
      final rom = now.lines.firstWhere((l) => l.$1 == 'Recorrido');
      expect(rom.$2, contains('−20 % vs. anterior'));
    });
  });
}
