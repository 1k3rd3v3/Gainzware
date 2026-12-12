import 'dart:async';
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
import 'package:gainzware/data/plan_repository.dart';
import 'package:gainzware/engine/engine.dart' as engine;
import 'package:gainzware/features/plan/plan_screen.dart';
import 'package:gainzware/features/progress/progress_screen.dart';
import 'package:gainzware/features/session/muscle_feedback_sheet.dart';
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
    // Plan nuevo: el alta sigue con el volumen óptimo y las prioridades.
    expect(find.text('Personalizar plan'), findsOneWidget);
    await tester.tap(find.text('Guardar y regenerar el plan'));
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
    // Medidas y fotos viven en el área Cuerpo (ADR 0015).
    await tester.tap(find.text('Cuerpo'));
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

  testWidgets('personalizar el plan y valorar los músculos al terminar', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.runAsync(() => services.plans.save(PlanSettings(
          splitId: 'full_body_3',
          level: engine.TrainingLevel.novice,
          weekdays: {1, 3, 5},
          blockStart: DateTime.now(),
        )));
    await start(tester);
    await tester.tap(tab('Plan'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Personalizar'), 300);
    // Centrado: abajo lo taparía la barra de navegación flotante.
    await Scrollable.ensureVisible(tester.element(find.text('Personalizar')), alignment: 0.4);
    await settle(tester);
    await tester.tap(find.text('Personalizar'));
    await settle(tester);
    expect(find.text('Personalizar plan'), findsOneWidget);
    final mantener = find.byKey(const ValueKey('priority_biceps_maintain'));
    final list = find.byType(Scrollable).last;
    // Centrar cada control: abajo lo taparía el botón flotante de guardar.
    Future<void> tapCentered(Finder f) async {
      await tester.scrollUntilVisible(f, 200, scrollable: list);
      await Scrollable.ensureVisible(tester.element(f), alignment: 0.4);
      await settle(tester);
      await tester.tap(f);
    }

    await tapCentered(mantener);
    await tapCentered(find.text('45 min'));
    await settle(tester);
    await tester.tap(find.text('Guardar y regenerar el plan'));
    await settle(tester);
    final prefs = (await tester.runAsync(() => services.plans.load()))!.preferences;
    expect(prefs.priorityOf(engine.Muscle.biceps), engine.MusclePriority.maintain);
    expect(prefs.sessionMinutes, 45);
    expect(find.text('VOLUMEN POR PRIORIDAD · SERIES/SEMANA'), findsOneWidget);

    // Una sesión con curl: el bíceps se valora y se guarda.
    final session = (await tester.runAsync(() async {
      final id = await services.training.startSession();
      await services.training.logSet(sessionId: id, exerciseId: 'db_curl', loadKg: 8, reps: 10, rir: 2);
      return id;
    }))!;
    final context = tester.element(find.byType(PlanScreen));
    unawaited(showMuscleFeedback(context, sessionId: session));
    await settle(tester);
    await settle(tester);
    expect(find.text('¿Cómo respondió cada músculo?'), findsOneWidget);
    final early = find.bySemanticsLabel('Bíceps, Llegaste: De sobra');
    await tester.ensureVisible(early);
    await settle(tester);
    await tester.tap(early);
    await settle(tester);
    await tester.tap(find.text('Guardar valoración'));
    await settle(tester);
    final saved = (await tester.runAsync(() => services.plans.feedback(sessionId: session)))!;
    expect(saved.single.muscle, engine.Muscle.biceps);
    expect(saved.single.recovery, engine.Recovery.early);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Progreso: las cuatro áreas con datos de varias semanas', (tester) async {
    await tester.runAsync(() async {
      final now = DateTime.now();
      for (var w = 6; w >= 0; w--) {
        for (final d in [0, 2, 4]) {
          final at = DateTime(now.year, now.month, now.day - 7 * w - d, 18);
          if (at.isAfter(now)) continue;
          final id = await services.training.startSession(at: at);
          for (var k = 0; k < 3; k++) {
            await services.training.logSet(
              sessionId: id,
              exerciseId: 'db_flat_press',
              loadKg: 14.0 + (6 - w),
              reps: 8,
              rir: 2,
              performedAt: at.add(Duration(minutes: 3 * k)),
            );
          }
          await services.training.logSet(sessionId: id, exerciseId: 'db_curl', loadKg: 8, reps: 10, rir: 1, performedAt: at.add(const Duration(minutes: 15)));
        }
      }
      for (var d = 40; d >= 0; d--) {
        await services.body.addWeight(kg: 60 + (40 - d) * 0.03, measuredAt: DateTime(now.year, now.month, now.day - d, 8));
      }
    });
    await start(tester);
    await tester.tap(tab('Progreso'));
    await settle(tester);
    expect(find.text('FORMA Y FATIGA · 12 SEMANAS'), findsOneWidget);
    expect(find.text('MAPA MUSCULAR'), findsOneWidget);
    await tester.tap(find.text('Fuerza'));
    await settle(tester);
    expect(find.textContaining('En 4 semanas:'), findsOneWidget);
    await tester.tap(find.text('Volumen'));
    await settle(tester);
    expect(find.text('VOLUMEN · SERIES DURAS POR SEMANA'), findsOneWidget);
    await tester.tap(find.text('Cuerpo'));
    await settle(tester);
    expect(find.text('¿Hacia dónde va tu peso?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Desbloqueo falso: en los tests no hay sensor de huella.
class _OpenGate implements PrivateGate {
  @override
  Future<GateResult> unlock(String reason) async => GateResult.unlocked;
}
