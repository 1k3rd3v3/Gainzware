import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:gainzware/health/food_lookup.dart';

void main() {
  group('Open Food Facts', () {
    test('lee nombre, kcal y proteína por 100 g y la ración', () {
      final p = parseOpenFoodFacts({
        'status': 1,
        'product': {
          'product_name': 'Peanut butter',
          'product_name_es': 'Crema de cacahuete',
          'serving_quantity': '30',
          'nutriments': {'energy-kcal_100g': 610, 'proteins_100g': 25.5},
        },
      }, '8410000000000')!;
      expect(p.name, 'Crema de cacahuete');
      expect(p.kcalPer100g, 610);
      expect(p.servingG, 30);
      expect(p.kcalFor(30), closeTo(183, 1e-9));
      expect(p.proteinFor(30), closeTo(7.65, 1e-9));
    });

    test('si solo trae kJ, los convierte a kcal', () {
      final p = parseOpenFoodFacts({
        'status': 1,
        'product': {
          'product_name': 'Avena',
          'nutriments': {'energy_100g': 1548, 'proteins_100g': 13},
        },
      }, '123456789')!;
      expect(p.kcalPer100g, closeTo(370, 0.5));
      expect(p.servingG, isNull);
    });

    test('producto inexistente o sin calorías: null', () {
      expect(parseOpenFoodFacts({'status': 0}, '123456'), isNull);
      expect(parseOpenFoodFacts({'status': 1, 'product': {'product_name': 'x', 'nutriments': {}}}, '123456'), isNull);
    });

    test('un código que no es numérico ni siquiera se busca', () async {
      expect(await OpenFoodFactsLookup().byBarcode('abc'), isNull);
    });
  });

  group('comidas frecuentes', () {
    late Directory tmp;
    late AppDatabase db;
    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('gainzware_food');
      final key = generateDatabaseKey();
      db = AppDatabase(NativeDatabase(File('${tmp.path}/a.db'), setup: (raw) => configureConnection(raw, key)));
    });
    tearDown(() async {
      await db.close();
      tmp.deleteSync(recursive: true);
    });

    test('ordena por frecuencia y guarda los valores de la última vez', () async {
      final body = BodyRepository(db);
      final now = DateTime(2026, 12, 11, 20);
      Future<void> eat(String label, double kcal, int daysAgo) =>
          body.addIntake(label: label, kcal: kcal, proteinG: 10, eatenAt: now.subtract(Duration(days: daysAgo)));
      await eat('Avena', 400, 5);
      await eat('avena', 420, 3);
      await eat('Batido', 600, 2);
      await eat('Avena', 450, 1);
      await eat('Pizza', 900, 40); // fuera de los 30 días
      final frequent = await body.frequentFoods(now: now);
      expect(frequent.map((f) => f.label), ['Avena', 'Batido']);
      expect(frequent.first.timesLogged, 3);
      expect(frequent.first.kcal, 450);
    });

    test('lo de un día concreto', () async {
      final body = BodyRepository(db);
      await body.addIntake(label: 'Arroz', kcal: 500, proteinG: 10, eatenAt: DateTime(2026, 12, 10, 13));
      await body.addIntake(label: 'Huevos', kcal: 300, proteinG: 20, eatenAt: DateTime(2026, 12, 11, 9));
      final day = await body.foodsOn(DateTime(2026, 12, 10));
      expect(day.single.label, 'Arroz');
    });
  });
}
