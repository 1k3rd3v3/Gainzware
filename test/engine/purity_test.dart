import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guardia de arquitectura: el motor y el núcleo de visión deben seguir
/// siendo Dart puro (testeables sin teléfono, cámara ni Flutter).
/// Si alguien importa Flutter o I/O en estas carpetas, este test falla.
void main() {
  for (final dir in ['lib/engine', 'lib/vision']) {
    test('$dir no importa Flutter ni I/O', () {
      final files = Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      expect(files, isNotEmpty);
      for (final file in files) {
        final source = file.readAsStringSync();
        expect(source.contains('package:flutter'), isFalse, reason: file.path);
        expect(source.contains("'dart:io'"), isFalse, reason: file.path);
        expect(source.contains('google_mlkit'), isFalse, reason: file.path);
      }
    });
  }
}
