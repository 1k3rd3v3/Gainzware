import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/ui/anatomy_data.dart';
import 'package:gainzware/app/ui/svg_path.dart';

void main() {
  test('rectángulo con comandos relativos y cierre', () {
    final p = parseSvgPath('M10 10h20v30h-20z');
    expect(p.getBounds(), const Rect.fromLTRB(10, 10, 30, 40));
  });

  test('notación compacta: decimales pegados y banderas de arco', () {
    final p = parseSvgPath('M0 0l.5.5L-1-2a1.71 1.71 0 012.89 1.12z');
    expect(p.getBounds().isEmpty, isFalse);
  });

  test('S y T reflejan el control anterior', () {
    final p = parseSvgPath('M0 0C0 10 10 10 10 0S20-10 20 0Q25 10 30 0T40 0');
    expect(p.getBounds().right, 40);
  });

  test('todos los trazados del mapa anatómico se interpretan y caen en su vista', () {
    for (final (parts, outline, box) in [
      (anatomyFrontParts, anatomyFrontOutline, anatomyFrontBox),
      (anatomyBackParts, anatomyBackOutline, anatomyBackBox),
    ]) {
      final (x, y, w, h) = box;
      final frame = Rect.fromLTWH(x, y, w, h).inflate(60);
      expect(frame.contains(parseSvgPath(outline).getBounds().center), isTrue);
      for (final MapEntry(key: slug, value: p) in parts.entries) {
        for (final d in [...p.left, ...p.right, ...p.common]) {
          final b = parseSvgPath(d).getBounds();
          expect(frame.contains(b.center), isTrue, reason: slug);
        }
      }
    }
  });
}
