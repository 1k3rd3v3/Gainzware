import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Estallido de partículas desde [origin] (coordenadas globales): celebra una
/// serie guardada o, con [big], un récord (ADR 0012).
///
/// Es una capa encima de todo que se borra sola al terminar. No intercepta
/// toques. Con "reducir movimiento" no se muestra.
void celebrate(BuildContext context, Offset origin, {bool big = false, Color color = Gz.accent}) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _Burst(origin: origin, big: big, color: color, onDone: () => entry.remove()),
    ),
  );
  overlay.insert(entry);
}

/// Centro global de un widget, para lanzar la celebración desde un botón.
Offset centerOf(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) return Offset.zero;
  return box.localToGlobal(box.size.center(Offset.zero));
}

class _Burst extends StatefulWidget {
  const _Burst({required this.origin, required this.big, required this.color, required this.onDone});

  final Offset origin;
  final bool big;
  final Color color;
  final VoidCallback onDone;

  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.big ? 1400 : 950),
  )
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  late final List<_Particle> _particles = () {
    final rnd = math.Random();
    final n = widget.big ? 42 : 20;
    final palette = widget.big
        ? const [Gz.accent, Gz.kcal, Gz.weight, Gz.strength, Gz.recovery, Gz.text]
        : [widget.color, Gz.text];
    return [
      for (var i = 0; i < n; i++)
        _Particle(
          angle: (i / n) * math.pi * 2 + rnd.nextDouble() * 0.4,
          speed: (widget.big ? 260 : 170) * (0.55 + rnd.nextDouble() * 0.6),
          size: 3 + rnd.nextDouble() * (widget.big ? 4 : 2.5),
          color: palette[i % palette.length],
          spin: rnd.nextDouble() * 6 - 3,
          long: rnd.nextBool(),
        ),
    ];
  }();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _BurstPainter(widget.origin, _particles, _t.value),
        ),
      );
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
    required this.long,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double spin;

  /// Confeti alargado o punto redondo.
  final bool long;
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.origin, this.particles, this.t);

  final Offset origin;
  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final ease = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    // Anillo de luz que se expande al principio.
    if (t < 0.5) {
      final k = t / 0.5;
      canvas.drawCircle(
        origin,
        18 + 60 * Curves.easeOut.transform(k),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - k)
          ..color = particles.first.color.withValues(alpha: 0.6 * (1 - k)),
      );
    }
    for (final p in particles) {
      final d = p.speed * ease;
      // Caen un poco al final, como confeti.
      final pos = origin + Offset(math.cos(p.angle) * d, math.sin(p.angle) * d + 140 * t * t);
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      if (p.long) {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(p.angle + p.spin * t);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size * 2.4, height: p.size), const Radius.circular(2)),
          paint,
        );
        canvas.restore();
      } else {
        canvas.drawCircle(pos, p.size * (1 - 0.4 * t), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
