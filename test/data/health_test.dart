import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/reminders.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/data/training_repository.dart';
import 'package:gainzware/engine/engine.dart';
import 'package:gainzware/health/health_source.dart';
import 'package:gainzware/health/health_sync.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _FakeHealth implements HealthSource {
  _FakeHealth(this.snapshot);
  final HealthSnapshot snapshot;
  bool revoked = false;

  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<bool> connect() async => true;
  @override
  Future<void> disconnect() async => revoked = true;
  @override
  Future<HealthSnapshot> read(DateTime now) async => snapshot;
}

void main() {
  test('sueño medido → puntuación 1–5 (≥7 h es un 4)', () {
    expect(sleepScore(4.5).value, 1);
    expect(sleepScore(6.2).value, 3);
    expect(sleepScore(7.4).value, 4);
    expect(sleepScore(8.5).value, 5);
    expect(sleepScore(7.4).why.summary, contains('7.4 h'));
  });

  test('pesajes nuevos: sin repetir el mismo minuto ni valores imposibles', () {
    final at = DateTime(2026, 12, 10, 7, 30);
    final fresh = newWeighIns([(at, 60.4), (at.add(const Duration(days: 1)), 60.6), (at, 5)], [at]);
    expect(fresh, [(at.add(const Duration(days: 1)), 60.6)]);
  });

  test('el aviso semanal cae en el próximo día de plan a esa hora', () {
    tzdata.initializeTimeZones();
    final madrid = tz.getLocation('Europe/Madrid');
    final thursday = tz.TZDateTime(madrid, 2026, 12, 10, 19); // jueves, ya pasadas las 18
    expect(nextWeekdayAt(thursday, DateTime.thursday, 18), tz.TZDateTime(madrid, 2026, 12, 17, 18));
    expect(nextWeekdayAt(thursday, DateTime.saturday, 18), tz.TZDateTime(madrid, 2026, 12, 12, 18));
  });

  group('HealthSync', () {
    late Directory tmp;
    late AppDatabase db;
    setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
    setUp(() {
      tmp = Directory.systemTemp.createTempSync('gainzware_health');
      final key = generateDatabaseKey();
      db = AppDatabase(NativeDatabase(File('${tmp.path}/a.db'), setup: (raw) => configureConnection(raw, key)));
    });
    tearDown(() async {
      await db.close();
      tmp.deleteSync(recursive: true);
    });

    test('sin conectar no lee nada; conectado importa los pesajes una sola vez', () async {
      final now = DateTime(2026, 12, 11, 9);
      final source = _FakeHealth(HealthSnapshot(sleepHours: 7, weights: [(DateTime(2026, 12, 11, 7), 60.5)]));
      final body = BodyRepository(db);
      final sync = HealthSync(source, MemorySecretStore(), body);
      expect(await sync.peek(now), isNull);
      expect(await sync.importWeights(now), 0);

      await sync.connect();
      expect((await sync.peek(now))!.sleepHours, 7);
      expect(await sync.importWeights(now), 1);
      expect(await sync.importWeights(now), 0); // ya estaba
      expect((await body.weights()).single.kg, 60.5);

      await sync.disconnect();
      expect(source.revoked, isTrue);
      expect(await sync.isConnected(), isFalse);
    });
  });
}
