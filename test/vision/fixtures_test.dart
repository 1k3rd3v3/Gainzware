import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/vision/vision.dart';

import 'synthetic.dart';

/// Arnés de precisión con datos REALES: cada grabación en
/// test/fixtures/vision/ (series tuyas, solo puntos del cuerpo y tu conteo)
/// se vuelve a analizar y se compara con la verdad.
///
/// Criterio de CLAUDE.md: conteo ≥95 % correcto. Cada cambio a la visión
/// que empeore el conteo en tus series reales hará fallar este test.
void main() {
  final dir = Directory('test/fixtures/vision');
  final files = dir.existsSync()
      ? (dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];

  if (files.isEmpty) {
    test('precisión con series reales', () {}, skip: 'Aún no hay grabaciones en test/fixtures/vision/');
    return;
  }

  var correctReps = 0;
  var totalReps = 0;

  for (final file in files) {
    test('${file.uri.pathSegments.last}: el conteo coincide con el real', () {
      final recording = PoseRecording.fromJson(file.readAsStringSync());
      final truth = recording.trueReps;
      if (truth == null) fail('La grabación no tiene trueReps');
      final analyzer = RepAnalyzer(exerciseFromAssets(recording.exerciseId));
      recording.frames.forEach(analyzer.addFrame);
      final counted = analyzer.reps.length;
      totalReps += truth;
      correctReps += truth - (counted - truth).abs();
      expect(counted, truth, reason: '${recording.exerciseId}: contó $counted de $truth');
    });
  }

  tearDownAll(() {
    if (totalReps == 0) return;
    // ignore: avoid_print
    print('Precisión de conteo en series reales: '
        '${(correctReps / totalReps * 100).toStringAsFixed(1)} % '
        '($totalReps reps en ${files.length} series)');
  });
}
