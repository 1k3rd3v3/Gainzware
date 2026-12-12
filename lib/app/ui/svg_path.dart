/// Intérprete mínimo de trazados SVG (`d="…"`) a `Path` de Flutter, para
/// el mapa anatómico (ADR 0018). Soporta todos los comandos: M L H V C S Q T
/// A Z, absolutos y relativos, y la notación compacta (`.5.5`, `-1-2`,
/// banderas de arco pegadas como `012.89`).
library;

import 'dart:ui';

Path parseSvgPath(String d) {
  final t = _Tokens(d);
  final path = Path();
  var cx = 0.0, cy = 0.0; // punto actual
  var sx = 0.0, sy = 0.0; // inicio del subtrazado
  // Último punto de control (para S y T).
  double? lcx, lcy;
  String? lastCmd;
  String? cmd;

  while (t.more) {
    if (t.peekIsCommand) {
      cmd = t.command();
    } else if (cmd == null) {
      throw FormatException('Trazado SVG sin comando inicial', d);
    } else if (cmd == 'M') {
      cmd = 'L'; // coordenadas extra tras M son líneas
    } else if (cmd == 'm') {
      cmd = 'l';
    }
    final c = cmd;
    final rel = c == c.toLowerCase() && c != 'z';
    double nx() => t.number() + (rel ? cx : 0);
    double ny() => t.number() + (rel ? cy : 0);
    switch (c.toUpperCase()) {
      case 'M':
        cx = nx();
        cy = ny();
        sx = cx;
        sy = cy;
        path.moveTo(cx, cy);
        lcx = lcy = null;
      case 'L':
        final x = nx(), y = ny();
        path.lineTo(x, y);
        cx = x;
        cy = y;
        lcx = lcy = null;
      case 'H':
        cx = t.number() + (rel ? cx : 0);
        path.lineTo(cx, cy);
        lcx = lcy = null;
      case 'V':
        cy = t.number() + (rel ? cy : 0);
        path.lineTo(cx, cy);
        lcx = lcy = null;
      case 'C':
        final x1 = nx(), y1 = ny(), x2 = nx(), y2 = ny(), x = nx(), y = ny();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
        cx = x;
        cy = y;
      case 'S':
        final smooth = lastCmd != null && 'CcSs'.contains(lastCmd) && lcx != null;
        final x1 = smooth ? 2 * cx - lcx : cx, y1 = smooth ? 2 * cy - lcy! : cy;
        final x2 = nx(), y2 = ny(), x = nx(), y = ny();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
        cx = x;
        cy = y;
      case 'Q':
        final x1 = nx(), y1 = ny(), x = nx(), y = ny();
        path.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
        cx = x;
        cy = y;
      case 'T':
        final smooth = lastCmd != null && 'QqTt'.contains(lastCmd) && lcx != null;
        final x1 = smooth ? 2 * cx - lcx : cx, y1 = smooth ? 2 * cy - lcy! : cy;
        final x = nx(), y = ny();
        path.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
        cx = x;
        cy = y;
      case 'A':
        final rx = t.number(), ry = t.number(), rot = t.number();
        final large = t.flag(), sweep = t.flag();
        final x = nx(), y = ny();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx.abs(), ry.abs()),
          rotation: rot,
          largeArc: large,
          clockwise: sweep,
        );
        cx = x;
        cy = y;
        lcx = lcy = null;
      case 'Z':
        path.close();
        cx = sx;
        cy = sy;
        lcx = lcy = null;
      default:
        throw FormatException('Comando SVG no soportado: $c', d);
    }
    lastCmd = c;
  }
  return path;
}

class _Tokens {
  _Tokens(this.s);

  final String s;
  int i = 0;

  void _skip() {
    while (i < s.length && (s[i] == ' ' || s[i] == ',' || s[i] == '\n' || s[i] == '\t' || s[i] == '\r')) {
      i++;
    }
  }

  bool get more {
    _skip();
    return i < s.length;
  }

  bool get peekIsCommand {
    _skip();
    return i < s.length && 'MmLlHhVvCcSsQqTtAaZz'.contains(s[i]);
  }

  String command() {
    _skip();
    return s[i++];
  }

  /// Bandera de arco: un solo carácter 0 o 1 (puede ir pegada al número).
  bool flag() {
    _skip();
    final c = s[i++];
    if (c != '0' && c != '1') throw FormatException('Bandera de arco inválida', s, i - 1);
    return c == '1';
  }

  double number() {
    _skip();
    final start = i;
    if (i < s.length && (s[i] == '-' || s[i] == '+')) i++;
    var dot = false;
    while (i < s.length) {
      final c = s[i];
      if (c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57) {
        i++;
      } else if (c == '.' && !dot) {
        dot = true;
        i++;
      } else if ((c == 'e' || c == 'E') && i > start) {
        i++;
        if (i < s.length && (s[i] == '-' || s[i] == '+')) i++;
      } else {
        break;
      }
    }
    if (i == start) throw FormatException('Número esperado', s, i);
    return double.parse(s.substring(start, i));
  }
}
