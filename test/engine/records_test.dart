import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

WorkSet w(double kg, int reps, {int day = 1, int? rir, String session = 's'}) => WorkSet(
      sessionId: '$session$day',
      exerciseId: 'db_curl',
      loadKg: kg,
      reps: reps,
      rir: rir,
      performedAt: DateTime(2026, 12, day, 10),
    );

void main() {
  group('isPersonalRecord', () {
    test('la primera serie es la marca de partida', () {
      final r = isPersonalRecord(w(8, 10), const []);
      expect(r.value, isTrue);
      expect(r.why.summary, contains('partida'));
    });

    test('más peso con las mismas reps, o más reps con el mismo peso, es récord', () {
      final before = [w(8, 10)];
      expect(isPersonalRecord(w(9, 10, day: 2), before).value, isTrue);
      expect(isPersonalRecord(w(8, 11, day: 2), before).value, isTrue);
    });

    test('igualar o quedar por debajo no es récord', () {
      final before = [w(8, 10)];
      expect(isPersonalRecord(w(8, 10, day: 2), before).value, isFalse);
      expect(isPersonalRecord(w(7, 9, day: 2), before).value, isFalse);
    });

    test('menos peso con más reps también es récord (otro punto del rango)', () {
      expect(isPersonalRecord(w(6, 15, day: 2), [w(8, 10)]).value, isTrue);
    });

    test('peso corporal: cuentan las repeticiones', () {
      expect(isPersonalRecord(w(0, 21, day: 2), [w(0, 20)]).value, isTrue);
      expect(isPersonalRecord(w(0, 18, day: 2), [w(0, 20)]).value, isFalse);
    });
  });

  test('frontera: solo series no superadas, de menos a más peso', () {
    final front = recordFrontier([w(8, 12), w(8, 10, day: 2), w(9, 10, day: 3), w(10, 7, day: 4), w(9, 8, day: 5)]);
    expect([for (final s in front) (s.loadKg, s.reps)], [(8.0, 12), (9.0, 10), (10.0, 7)]);
  });

  test('frontera: ante un empate exacto queda la serie más antigua', () {
    final front = recordFrontier([w(8, 10), w(8, 10, day: 2)]);
    expect(front.single.performedAt.day, 1);
  });

  test('e1RM por sesión: la mejor serie válida de cada día', () {
    final points = e1rmBySession([w(10, 8, rir: 2), w(11, 6, rir: 1), w(10, 9, day: 3, rir: 1)]);
    expect(points, hasLength(2));
    expect(points.first.$2, closeTo(epley(11, 7), 1e-9)); // 11 kg × (6+1) supera a 10 kg × (8+2)
  });
}
