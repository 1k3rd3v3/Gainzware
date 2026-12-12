import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/accent.dart';
import 'package:gainzware/app/theme.dart';
import 'package:gainzware/data/connection.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  tearDown(() => Gz.accentChoice = AccentChoice.neon);

  test('sin nada guardado, el acento es verde neón', () async {
    Gz.accentChoice = AccentChoice.orange;
    expect(await AccentPrefs(MemorySecretStore()).load(), AccentChoice.neon);
    expect(Gz.accent, AccentChoice.neon.color);
  });

  test('un valor desconocido (p. ej. el cobalto de la 1.3) no rompe: vuelve a verde neón', () async {
    final store = MemorySecretStore()..values['ui.accent'] = 'cobalt';
    expect(await AccentPrefs(store).load(), AccentChoice.neon);
  });

  test('el entrenamiento sigue al acento y ninguna métrica se le parece', () {
    for (final c in AccentChoice.values) {
      Gz.accentChoice = c;
      expect(Gz.training, c.color);
      for (final m in [Gz.weight, Gz.kcal, Gz.recovery, Gz.strength]) {
        expect(m, isNot(Gz.accent), reason: c.label);
      }
    }
  });

  testWidgets('elegir un acento lo aplica, repinta y lo guarda', (tester) async {
    final store = MemorySecretStore();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(children: [
            Container(key: const ValueKey('swatch'), width: 10, height: 10, color: Gz.accent),
            AccentPicker(
              selected: Gz.accentChoice,
              onChanged: (c) => AccentPrefs(store).set(context, c),
            ),
          ]),
        ),
      ),
    ));
    await tester.tap(find.text('Naranja intenso'));
    await tester.pump();
    expect(Gz.accentChoice, AccentChoice.orange);
    expect((tester.widget<Container>(find.byKey(const ValueKey('swatch'))).color), AccentChoice.orange.color);
    expect(store.values['ui.accent'], 'orange');
  });
}
