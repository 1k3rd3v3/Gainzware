import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/app.dart';
import 'package:gainzware/app/format.dart';
import 'package:gainzware/app/services.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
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
    services = AppServices(db: db, library: library, splits: splits);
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

  testWidgets('la ficha de un ejercicio se abre desde la biblioteca', (tester) async {
    await tester.pumpWidget(GainzwareApp(open: () async => services));
    await settle(tester);

    await tester.tap(find.text('Biblioteca'));
    await settle(tester);
    await tester.tap(find.text('Curl concentrado'));
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Músculos'), findsOneWidget);
    expect(find.text('Probar con cámara'), findsOneWidget);

    // Volver no rompe nada.
    await tester.pageBack();
    await settle(tester);
    expect(find.textContaining('Biblioteca ('), findsOneWidget);
  });

  testWidgets('crear un plan y cargar la rutina de hoy en Entrenar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GainzwareApp(open: () async => services));
    await settle(tester);

    expect(find.text('Sin plan'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Plan'));
    await settle(tester);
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

    // El plan muestra sus rutinas, adaptadas al equipo de casa.
    await tester.scrollUntilVisible(find.textContaining('falta equipo').first, 300);
    expect(find.text('Cuerpo completo A'), findsWidgets);
    expect(find.textContaining('falta equipo'), findsWidgets); // sin banco inclinable
    expect(tester.takeException(), isNull);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Entrenar'));
    await settle(tester);
    expect(find.text('¿Cómo llegas hoy?'), findsOneWidget);
    await tester.tap(find.textContaining('Cargar Cuerpo completo'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Press de banca plano con mancuernas'), 300);
    expect(find.text('Press de banca plano con mancuernas'), findsOneWidget);
    expect(find.textContaining('Plan: '), findsWidgets);
    expect(find.textContaining('Calentamiento'), findsNothing); // aún sin historial: calibrar
    expect(tester.takeException(), isNull);
  });

  testWidgets('las cinco secciones se dibujan sin errores', (tester) async {
    await tester.pumpWidget(GainzwareApp(open: () async => services));
    await settle(tester);
    for (final tab in ['Entrenar', 'Plan', 'Cuerpo', 'Biblioteca', 'Datos']) {
      await tester.tap(find.widgetWithText(NavigationDestination, tab));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}
