import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/app.dart';
import 'package:gainzware/app/format.dart';
import 'package:gainzware/app/private_gate.dart';
import 'package:gainzware/app/services.dart';
import 'package:gainzware/app/ui/ui.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/features/progress/progress_screen.dart';
import 'package:gainzware/library/exercise_library.dart';
import 'package:gainzware/library/split.dart';
import 'package:material_ui/material_ui.dart';

/// La app completa, con una base cifrada temporal y la biblioteca real.
/// Protege contra un error que los tests de cada módulo no veían: una
/// pantalla abierta con Navigator.push que no encuentra `Services`.
void main() {
  late Directory tmp;
  late AppServices services;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('gainzware_app');
    final key = generateDatabaseKey();
    final db = AppDatabase(NativeDatabase(
      File('${tmp.path}/app.db'),
      setup: (raw) => configureConnection(raw, key),
    ));
    final files = Directory('assets/exercises')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.yaml'));
    final library = ExerciseLibrary([
      for (final f in files) ExerciseLibrary.parseYaml(f.readAsStringSync(), source: f.path),
    ]);
    final splits = SplitCatalog([
      for (final f in Directory('assets/splits').listSync().whereType<File>())
        if (f.path.endsWith('.yaml')) TrainingSplit.parseYaml(f.readAsStringSync(), source: f.path),
    ], library);
    services = AppServices(
      db: db,
      library: library,
      splits: splits,
      secrets: MemorySecretStore(),
      privateGate: _OpenGate(),
    );
  });

  tearDown(() async {
    await services.db.close();
    tmp.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    // La base hace I/O real: se le da tiempo real y luego se dibuja.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
  }

  /// Con "reducir movimiento" la figura no se anima en bucle, así
  /// `pumpAndSettle` puede terminar (y se prueba ese modo de accesibilidad).
  Future<void> start(WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GainzwareApp(open: () async => services));
    await settle(tester);
  }

  Finder tab(String label) => find.descendant(of: find.byType(GlassNavBar), matching: find.text(label));

  testWidgets('la ficha de un ejercicio se abre desde Ejercicios', (tester) async {
    await start(tester);
    await tester.tap(tab('Ejercicios'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Curl concentrado'), 300,
        scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first);
    await tester.tap(find.text('Curl concentrado'));
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('BIOMECÁNICA'), findsOneWidget);
    expect(find.text('Probar con cámara'), findsOneWidget);
    expect(find.byType(ExerciseFigure), findsOneWidget);

    // El historial se abre aunque aún no haya series.
    await tester.ensureVisible(find.text('Tu historial y récords'));
    await tester.tap(find.text('Tu historial y récords'));
    await settle(tester);
    expect(find.text('Aún no hay series de este ejercicio.'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // Volver no rompe nada.
    await tester.tap(find.byTooltip('Volver'));
    await settle(tester);
    expect(find.text('Curl concentrado'), findsOneWidget);
  });

  testWidgets('crear un plan, ver sus rutinas y guardar una serie en la sesión', (tester) async {
    await start(tester);

    expect(find.text('Crea tu plan'), findsOneWidget);
    await tester.tap(find.text('Crear mi plan'));
    await settle(tester);

    // Tres días que incluyen hoy, para que el test no dependa de la fecha.
    final today = DateTime.now().weekday - 1;
    for (final k in [0, 2, 4]) {
      await tester.tap(find.text(weekdayLetters[(today + k) % 7]));
    }
    await settle(tester);
    await tester.ensureVisible(find.text('Cuerpo completo · 3 días'));
    await settle(tester);
    await tester.tap(find.text('Cuerpo completo · 3 días'));
    await settle(tester);
    await tester.tap(find.text('Guardar plan'));
    await settle(tester);

    // Hoy ya muestra la sesión y la pregunta de cómo llegas.
    expect(find.text('Cuerpo completo A'), findsOneWidget);
    expect(find.text('¿Cómo llegas hoy?'), findsOneWidget);

    // El plan muestra sus rutinas, adaptadas al equipo de casa.
    await tester.tap(tab('Plan'));
    await settle(tester);
    await tester.scrollUntilVisible(find.textContaining('falta equipo').first, 300);
    expect(find.textContaining('falta equipo'), findsWidgets); // sin banco inclinable
    expect(tester.takeException(), isNull);

    // Empezar la sesión y guardar una serie: se escribe en la base.
    await tester.tap(tab('Hoy'));
    await settle(tester);
    // La sesión es la protagonista de Hoy (ADR 0011): el botón queda bajo la
    // figura animada, así que se desplaza hasta él.
    await tester.ensureVisible(find.text('Empezar'));
    await settle(tester);
    await tester.tap(find.text('Empezar'));
    await settle(tester);
    expect(find.textContaining('SERIE 1 DE'), findsOneWidget);
    expect(find.textContaining('Primera vez'), findsOneWidget); // sin historial: calibrar
    await tester.tap(find.textContaining('Guardar ·'));
    await settle(tester);
    expect(find.textContaining('SERIE 2 DE'), findsOneWidget);
    expect(find.textContaining('Descanso'), findsOneWidget);
    final saved = await tester.runAsync(() => services.training.activeSets());
    expect(saved, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('las cuatro pestañas y los ajustes se dibujan sin errores', (tester) async {
    await start(tester);
    for (final label in ['Hoy', 'Plan', 'Progreso', 'Ejercicios']) {
      await tester.tap(tab(label));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: label);
    }
    await tester.tap(tab('Hoy'));
    await settle(tester);
    await tester.tap(find.byTooltip('Ajustes y datos'));
    await settle(tester);
    expect(find.text('Ajustes y datos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('medidas y fotos se abren tras desbloquear', (tester) async {
    await start(tester);
    await tester.tap(tab('Progreso'));
    await settle(tester);
    final list = find.descendant(of: find.byType(ProgressScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Medidas y fotos'), 300, scrollable: list);
    // Al centro de la pantalla, para que no quede bajo la barra flotante.
    await tester.ensureVisible(find.text('Medidas y fotos'));
    await Scrollable.ensureVisible(tester.element(find.text('Medidas y fotos')), alignment: 0.4);
    await settle(tester);
    await tester.tap(find.text('Medidas y fotos'));
    await settle(tester);
    expect(find.text('Nueva medida'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Cintura (cm)'), '72');
    await tester.tap(find.text('Guardar medidas'));
    await settle(tester);
    final saved = await tester.runAsync(() => services.bodyMetrics.measurements());
    expect(saved!.single.waistCm, 72);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el registro rápido guarda el peso', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Registro rápido: peso, comida o entrenar'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '60,5');
    await tester.tap(find.text('Guardar'));
    await settle(tester);
    final weights = await tester.runAsync(() => services.body.weights());
    expect(weights!.single.kg, 60.5);
    expect(find.text('Peso guardado'), findsOneWidget);
  });
}

/// Desbloqueo falso: en los tests no hay sensor de huella.
class _OpenGate implements PrivateGate {
  @override
  Future<GateResult> unlock(String reason) async => GateResult.unlocked;
}
