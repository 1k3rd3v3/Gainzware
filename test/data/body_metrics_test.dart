import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/data/body_metrics_repository.dart';
import 'package:gainzware/data/connection.dart';
import 'package:gainzware/data/database.dart';
import 'package:gainzware/features/body_check/photo_codec.dart';

void main() {
  late Directory tmp;
  late AppDatabase db;
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('gainzware_body');
    final key = generateDatabaseKey();
    db = AppDatabase(NativeDatabase(File('${tmp.path}/a.db'), setup: (raw) => configureConnection(raw, key)));
  });
  tearDown(() async {
    await db.close();
    tmp.deleteSync(recursive: true);
  });

  test('medidas: se guardan las que anotas y se leen en orden', () async {
    final repo = BodyMetricsRepository(db);
    await repo.addMeasurement(Measurement(measuredAt: DateTime(2026, 12, 1), waistCm: 72, armCm: 28));
    await repo.addMeasurement(Measurement(measuredAt: DateTime(2026, 12, 11), waistCm: 72.5));
    final ms = await repo.measurements();
    expect(ms.map((m) => m.waistCm), [72, 72.5]);
    expect(ms.last.armCm, isNull);
  });

  test('una medida vacía o irreal no se guarda', () async {
    expect(() => Measurement(measuredAt: DateTime(2026, 12, 1)), throwsArgumentError);
    final repo = BodyMetricsRepository(db);
    // La base rechaza 5 cm de cintura (CHECK en SQL).
    await expectLater(repo.addMeasurement(Measurement(measuredAt: DateTime(2026, 12, 1), waistCm: 5)), throwsA(anything));
  });

  test('fotos: se listan sin cargar la imagen y se pueden borrar', () async {
    final repo = BodyMetricsRepository(db);
    final png = Uint8List.fromList([1, 2, 3]);
    final a = await repo.addPhoto(pose: PhotoPose.front, png: png, takenAt: DateTime(2026, 12, 1));
    await repo.addPhoto(pose: PhotoPose.side, png: png, takenAt: DateTime(2026, 12, 2));
    final photos = await repo.photos();
    expect(photos.map((p) => p.pose), [PhotoPose.side, PhotoPose.front]);
    expect(await repo.photoBytes(a), png);
    await repo.deletePhoto(a);
    expect(await repo.photos(), hasLength(1));
  });

  testWidgets('la foto se reduce y se recodifica en PNG (sin metadatos)', (tester) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 3000, 1500), ui.Paint()..color = const ui.Color(0xFF336699));
      final image = await recorder.endRecording().toImage(3000, 1500);
      final original = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();

      final cleaned = await cleanProgressPhoto(original);
      expect(cleaned.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]); // firma PNG
      final codec = await ui.instantiateImageCodec(cleaned);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1280);
      expect(frame.image.height, 640);
    });
  });
}
