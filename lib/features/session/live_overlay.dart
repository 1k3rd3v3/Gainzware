import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../library/exercise.dart' show JointAngle;
import '../../vision/vision.dart';

/// Color de cada fase: esfuerzo en naranja, giro en amarillo, retorno
/// controlado en violeta, reposo en gris (ADR 0013).
Color phaseColor(MovementPhase p) => switch (p) {
      MovementPhase.rest => Gz.muted,
      MovementPhase.concentric => Gz.training,
      MovementPhase.turn => Gz.kcal,
      MovementPhase.eccentric => Gz.recovery,
    };

String phaseLabel(MovementPhase p) => switch (p) {
      MovementPhase.rest => 'LISTO',
      MovementPhase.concentric => 'ESFUERZO',
      MovementPhase.turn => 'GIRO',
      MovementPhase.eccentric => 'CONTROL',
    };

/// Los segmentos del cuerpo que se dibujan tenues, para que veas que la
/// cámara te sigue.
const _bones = [
  (BodyPoint.shoulder, BodyPoint.elbow),
  (BodyPoint.elbow, BodyPoint.wrist),
  (BodyPoint.shoulder, BodyPoint.hip),
  (BodyPoint.hip, BodyPoint.knee),
  (BodyPoint.knee, BodyPoint.ankle),
];

/// Dibuja sobre la imagen de la cámara el esqueleto tenue y, resaltado con
/// el color de la fase, el ángulo que cuenta las repeticiones con su valor.
/// Las coordenadas vienen en la imagen analizada; [size] es la vista previa.
class LimbOverlay extends CustomPainter {
  LimbOverlay({
    required this.pose,
    required this.imageSize,
    required this.angle,
    required this.side,
    required this.bothSides,
    required this.phase,
    required this.mirror,
    required this.depth,
    this.trail = const [],
  });

  final PoseFrame pose;
  final Size imageSize;
  final JointAngle angle;
  final Side? side;
  final bool bothSides;
  final MovementPhase phase;

  /// Cámara frontal: la vista previa sale en espejo, el dibujo también.
  final bool mirror;
  final bool depth;

  /// Estela del punto que se mueve (px de la imagen), de la más vieja a la
  /// más nueva: dibuja la trayectoria en vivo (ADR 0016).
  final List<(double, double)> trail;

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.isEmpty) return;
    final sx = size.width / imageSize.width, sy = size.height / imageSize.height;
    Offset at(Keypoint k) => Offset(mirror ? size.width - k.x * sx : k.x * sx, k.y * sy);
    bool ok(Keypoint? k) => k != null && k.likelihood >= minLikelihood;

    final faint = Paint()
      ..color = const Color(0x59FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final s in Side.values) {
      for (final (a, b) in _bones) {
        final ka = pose.point(s, a), kb = pose.point(s, b);
        if (ok(ka) && ok(kb)) canvas.drawLine(at(ka!), at(kb!), faint);
      }
    }

    // Estela: se desvanece hacia atrás en el tiempo.
    if (trail.length >= 2) {
      Offset atXY((double, double) p) => Offset(mirror ? size.width - p.$1 * sx : p.$1 * sx, p.$2 * sy);
      for (var i = 1; i < trail.length; i++) {
        final k = i / trail.length;
        canvas.drawLine(
          atXY(trail[i - 1]),
          atXY(trail[i]),
          Paint()
            ..color = Gz.strength.withValues(alpha: 0.85 * k)
            ..strokeWidth = 2 + 4 * k
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final color = phaseColor(phase);
    final strong = Paint()
      ..color = color
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final sides = bothSides ? Side.values : [?side];
    for (final s in sides) {
      final ks = [for (final p in pointsFor(angle)) pose.point(s, p)];
      if (!ks.every(ok)) continue;
      final pts = [for (final k in ks) at(k!)];
      for (var i = 1; i < pts.length; i++) {
        canvas.drawLine(pts[i - 1], pts[i], strong);
      }
      for (final p in pts) {
        canvas.drawCircle(p, 7, Paint()..color = Gz.text);
        canvas.drawCircle(p, 4, Paint()..color = color);
      }
      // Valor del ángulo junto al vértice.
      final value = measure(pose, angle, s, depth: depth);
      if (value == null) continue;
      final vertex = pts.length == 3 ? pts[1] : pts.last;
      final text = TextPainter(
        text: TextSpan(
          text: '${value.round()}°',
          style: const TextStyle(fontFamily: Gz.display, fontSize: 24, fontWeight: FontWeight.w700, color: Gz.bg),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = Rect.fromCenter(
        center: vertex + const Offset(36, -28),
        width: text.width + 16,
        height: text.height + 6,
      );
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(10)), Paint()..color = color);
      text.paint(canvas, box.topLeft + const Offset(8, 3));
    }
  }

  @override
  bool shouldRepaint(LimbOverlay old) =>
      old.pose != pose || old.phase != phase || old.mirror != mirror || old.trail.length != trail.length;
}

/// Medidor vertical: en qué fase estás y cuánto del recorrido llevas.
class PhaseMeter extends StatelessWidget {
  const PhaseMeter({super.key, required this.phase, required this.progress, required this.active});

  final MovementPhase phase;

  /// 0 = inicio, 1 = giro (dentro de tu recorrido real).
  final double progress;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = phaseColor(phase);
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Fase: ${phaseLabel(phase).toLowerCase()}',
      liveRegion: true,
      child: Column(
        children: [
          AnimatedContainer(
            duration: still ? Duration.zero : Gz.fast,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(color: active ? color : const Color(0xCC141416), borderRadius: BorderRadius.circular(999)),
            child: Text(
              phaseLabel(phase),
              style: TextStyle(fontSize: 10.5, letterSpacing: 0.6, fontWeight: FontWeight.w800, color: active ? Gz.bg : Gz.muted),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              width: 14,
              decoration: BoxDecoration(color: const Color(0xCC141416), borderRadius: BorderRadius.circular(7)),
              alignment: Alignment.bottomCenter,
              padding: const EdgeInsets.all(3),
              child: LayoutBuilder(
                builder: (context, box) => AnimatedContainer(
                  duration: still ? Duration.zero : const Duration(milliseconds: 90),
                  height: box.maxHeight * progress.clamp(0.0, 1.0),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// Marco del HUD de la cámara (ADR 0018): escuadras en las esquinas, una
/// retícula central fina y marcas de escala en el borde izquierdo. Con
/// [alert], más grueso y en rojo.
class HudFrame extends CustomPainter {
  HudFrame(this.color, {this.alert = false});

  final Color color;
  final bool alert;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: alert ? 0.95 : 0.8)
      ..strokeWidth = alert ? 3 : 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    const inset = 10.0, len = 22.0;
    final r = Rect.fromLTWH(inset, inset, size.width - 2 * inset, size.height - 2 * inset);
    for (final (c, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy + dy * len)
          ..lineTo(c.dx, c.dy)
          ..lineTo(c.dx + dx * len, c.dy),
        p,
      );
    }
    // Retícula central.
    final faint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    final c = size.center(Offset.zero);
    canvas.drawLine(c - const Offset(8, 0), c + const Offset(8, 0), faint);
    canvas.drawLine(c - const Offset(0, 8), c + const Offset(0, 8), faint);
    // Escala en el borde derecho: cada 10 % de la altura.
    for (var i = 1; i < 10; i++) {
      final y = r.top + r.height * i / 10;
      canvas.drawLine(Offset(r.right, y), Offset(r.right - (i == 5 ? 10 : 5), y), faint);
    }
  }

  @override
  bool shouldRepaint(HudFrame old) => old.color != color || old.alert != alert;
}
