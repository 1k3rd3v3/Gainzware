import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Anillo de progreso (0–1) que se llena con una animación al aparecer.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 84,
    this.stroke = 8,
    this.color,
    this.center,
    this.semanticLabel,
  });

  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Widget? center;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
        label: semanticLabel,
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => CustomPaint(
              painter: _RingPainter(v, stroke, color ?? Gz.accent),
              child: Center(child: child),
            ),
            child: center,
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.color);

  final double value;
  final double stroke;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    // Pista teñida del color de la métrica, como los anillos de Apple.
    canvas.drawArc(r, 0, math.pi * 2, false,
        Paint()
          ..color = color.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    if (value <= 0) return;
    final sweep = math.pi * 2 * value;
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(-math.pi / 2);
    canvas.translate(-rect.center.dx, -rect.center.dy);
    canvas.drawArc(r, 0, sweep, false,
        Paint()
          ..shader = SweepGradient(
            endAngle: math.max(sweep, 0.01),
            colors: [Color.lerp(color, const Color(0xFF000000), 0.25)!, color],
          ).createShader(r)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Línea de tendencia con relleno suave. Los valores se escalan a su rango.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.height = 40, this.color});

  final List<double> values;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: values.length < 2
            ? const Center(child: Text('—', style: TextStyle(color: Gz.dim)))
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => CustomPaint(painter: _SparkPainter(values, color ?? Gz.accent, v)),
              ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.progress);

  final List<double> values;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final span = (hi - lo).abs() < 1e-9 ? 1.0 : hi - lo;
    final pts = [
      for (final (i, v) in values.indexed)
        Offset(size.width * i / (values.length - 1), 3 + (size.height - 6) * (1 - (v - lo) / span)),
    ];
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    if (progress >= 1) {
      // El último valor brilla: es "hoy".
      final end = pts.last;
      canvas.drawCircle(end, 7, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawCircle(end, 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values || old.progress != progress;
}

/// Barra horizontal 0–1 que se llena al aparecer.
class MeterBar extends StatelessWidget {
  const MeterBar({super.key, required this.value, this.color, this.height = 8});

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            Positioned.fill(child: ColoredBox(color: (color ?? Gz.accent).withValues(alpha: 0.16))),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.clamp(0, 1)),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FractionallySizedBox(
                widthFactor: v,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height / 2),
                    gradient: LinearGradient(colors: [Color.lerp(color ?? Gz.accent, const Color(0xFF000000), 0.2)!, color ?? Gz.accent]),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// Columnas pequeñas (series por músculo). Cada valor 0–1; `strong` decide
/// cuáles van con el acento.
class MiniBars extends StatelessWidget {
  const MiniBars({super.key, required this.values, required this.strong, this.height = 40, this.color});

  final List<double> values;
  final List<bool> strong;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, v) in values.indexed) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: v.clamp(0.06, 1)),
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow,
                  curve: Curves.easeOutCubic,
                  builder: (context, h, _) => Container(
                    height: height * h,
                    decoration: BoxDecoration(
                      color: strong[i] ? (color ?? Gz.accent) : (color ?? Gz.accent).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
}
