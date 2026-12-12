import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Una línea de la gráfica, en unidades de los datos (x = días, y = valor).
class ChartLine {
  const ChartLine({
    required this.points,
    required this.color,
    this.dashed = false,
    this.fill = false,
    this.dots = false,
    this.width = 2.5,
  });

  final List<Offset> points;
  final Color color;
  final bool dashed;

  /// Degradado bajo la línea.
  final bool fill;

  /// Un punto en cada dato (datos reales frente a la recta ajustada).
  final bool dots;
  final double width;
}

/// Franja de incertidumbre: para cada x, su mínimo y su máximo.
class ChartBand {
  const ChartBand({required this.xs, required this.lows, required this.highs, required this.color});

  final List<double> xs;
  final List<double> lows;
  final List<double> highs;
  final Color color;
}

/// Gráfica de líneas técnica: rejilla con 3 valores, franjas de previsión,
/// líneas continuas o discontinuas, marca vertical de "hoy" y etiquetas de
/// los extremos del eje x. Se dibuja de izquierda a derecha al aparecer.
class LineChart extends StatelessWidget {
  const LineChart({
    super.key,
    required this.lines,
    this.bands = const [],
    this.height = 180,
    this.nowX,
    this.xLabels = const ('', ''),
    this.yFormat = _defaultFormat,
    this.zeroLine = false,
    this.semanticLabel,
  });

  final List<ChartLine> lines;
  final List<ChartBand> bands;
  final double height;

  /// Posición de "hoy" en x: línea vertical punteada.
  final double? nowX;

  /// Texto bajo el inicio y el final del eje x.
  final (String, String) xLabels;
  final String Function(double) yFormat;

  /// Incluir el 0 y marcarlo (p. ej. para la forma, que puede ser negativa).
  final bool zeroLine;
  final String? semanticLabel;

  static String _defaultFormat(double v) => v.toStringAsFixed(v.abs() >= 100 ? 0 : 1);

  @override
  Widget build(BuildContext context) {
    final has = lines.any((l) => l.points.length >= 2);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: !has
            ? const Center(child: Text('Aún sin datos suficientes', style: TextStyle(color: Gz.dim)))
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => CustomPaint(
                  painter: _LineChartPainter(this, t),
                ),
              ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter(this.chart, this.progress);

  final LineChart chart;
  final double progress;

  static const _labelStyle = TextStyle(fontFamily: Gz.font, fontSize: 10.5, color: Gz.dim, fontWeight: FontWeight.w600);

  @override
  void paint(Canvas canvas, Size size) {
    final c = chart;
    final xs = <double>[
      for (final l in c.lines) ...l.points.map((p) => p.dx),
      for (final b in c.bands) ...b.xs,
      ?c.nowX,
    ];
    final ys = <double>[
      for (final l in c.lines) ...l.points.map((p) => p.dy),
      for (final b in c.bands) ...[...b.lows, ...b.highs],
      if (c.zeroLine) 0,
    ];
    var x0 = xs.reduce(math.min), x1 = xs.reduce(math.max);
    var y0 = ys.reduce(math.min), y1 = ys.reduce(math.max);
    if (x1 - x0 < 1e-9) x1 = x0 + 1;
    if (y1 - y0 < 1e-9) {
      y0 -= 1;
      y1 += 1;
    }
    final pad = (y1 - y0) * 0.12;
    y0 -= pad;
    y1 += pad;

    const right = 38.0, bottom = 18.0, top = 6.0;
    final plot = Rect.fromLTRB(0, top, size.width - right, size.height - bottom);
    Offset at(double x, double y) => Offset(
          plot.left + (x - x0) / (x1 - x0) * plot.width,
          plot.top + (1 - (y - y0) / (y1 - y0)) * plot.height,
        );

    // Rejilla: 3 líneas con su valor a la derecha.
    final grid = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final v = y0 + pad + (y1 - y0 - 2 * pad) * i / 2;
      final y = at(x0, v).dy;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(canvas, c.yFormat(v), Offset(plot.right + 6, y - 7));
    }
    if (c.zeroLine && y0 < 0 && y1 > 0) {
      final y = at(x0, 0).dy;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = 1);
    }
    _text(canvas, c.xLabels.$1, Offset(plot.left, plot.bottom + 4));
    _text(canvas, c.xLabels.$2, Offset(plot.right, plot.bottom + 4), alignRight: true);

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, plot.left + plot.width * progress, size.height));

    for (final b in c.bands) {
      if (b.xs.length < 2) continue;
      final path = Path()..moveTo(at(b.xs.first, b.highs.first).dx, at(b.xs.first, b.highs.first).dy);
      for (var i = 1; i < b.xs.length; i++) {
        path.lineTo(at(b.xs[i], b.highs[i]).dx, at(b.xs[i], b.highs[i]).dy);
      }
      for (var i = b.xs.length - 1; i >= 0; i--) {
        path.lineTo(at(b.xs[i], b.lows[i]).dx, at(b.xs[i], b.lows[i]).dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = b.color.withValues(alpha: 0.16));
    }

    if (c.nowX case final n?) {
      final x = at(n, y0).dx;
      _dashed(canvas, Offset(x, plot.top), Offset(x, plot.bottom), Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = 1);
      _text(canvas, 'hoy', Offset(x + 3, plot.top));
    }

    for (final l in c.lines) {
      if (l.points.length < 2) continue;
      final pts = [for (final p in l.points) at(p.dx, p.dy)];
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (l.fill) {
        final area = Path.from(path)
          ..lineTo(pts.last.dx, plot.bottom)
          ..lineTo(pts.first.dx, plot.bottom)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, plot.top),
              Offset(0, plot.bottom),
              [l.color.withValues(alpha: 0.26), l.color.withValues(alpha: 0)],
            ),
        );
      }
      final paint = Paint()
        ..color = l.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      if (l.dashed) {
        for (var i = 1; i < pts.length; i++) {
          _dashed(canvas, pts[i - 1], pts[i], paint);
        }
      } else {
        canvas.drawPath(path, paint);
      }
      if (l.dots) {
        for (final p in pts) {
          canvas.drawCircle(p, 3.6, Paint()..color = Gz.bg);
          canvas.drawCircle(p, 2.6, Paint()..color = l.color);
        }
      }
    }
    canvas.restore();
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 5.0, gap = 4.0;
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final dir = d / len;
    for (var s = 0.0; s < len; s += dash + gap) {
      canvas.drawLine(a + dir * s, a + dir * math.min(len, s + dash), paint);
    }
  }

  void _text(Canvas canvas, String s, Offset at, {bool alignRight = false}) {
    if (s.isEmpty) return;
    final tp = TextPainter(text: TextSpan(text: s, style: _labelStyle), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, alignRight ? at - Offset(tp.width, 0) : at);
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => old.chart != chart || old.progress != progress;
}
