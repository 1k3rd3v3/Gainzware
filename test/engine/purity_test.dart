import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guardia de arquitectura: el motor debe seguir siendo Dart puro.
/// Si alguien importa Flutter o I/O en lib/engine, este test falla.
void main() {
  test('lib/engine no importa Flutter ni I/O', () {
    final files = Directory('lib/engine')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(source.contains('package:flutter'), isFalse, reason: file.path);
      expect(source.contains("'dart:io'"), isFalse, reason: file.path);
    }
  });
}
