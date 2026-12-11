import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/engine/engine.dart';

void main() {
  test('multiarticulares descansan más que el aislamiento, con explicación', () {
    final c = restTarget(compound: true);
    final i = restTarget(compound: false);
    expect(c.value, restCompound);
    expect(i.value, restIsolation);
    expect(c.value, greaterThan(i.value));
    expect(c.why.ruleId, 'rest.compound');
    expect(c.why.summary, contains('2:30'));
    expect(c.why.evidence, isNotEmpty);
  });
}
