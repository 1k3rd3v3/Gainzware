import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show Muscle;
import '../theme.dart';
import 'anatomy_data.dart';
import 'svg_path.dart';

/// Vista del cuerpo.
enum BodyView { front, back }

/// Una zona anatómica ya interpretada: sus trazados por lado y el músculo
/// del motor al que corresponde (null = solo silueta: cabeza, manos…).
class _Zone {
  _Zone(this.slug, this.left, this.right, this.common);
  final String slug;
  final Path left, right, common;
  late final Path all = Path()
    ..addPath(left, Offset.zero)
    ..addPath(right, Offset.zero)
    ..addPath(common, Offset.zero);
}

Path _join(List<String> ds) {
  final p = Path();
  for (final d in ds) {
    p.addPath(parseSvgPath(d), Offset.zero);
  }
  return p;
}

List<_Zone> _zones(Map<String, ({List<String> left, List<String> right, List<String> common})> parts) => [
      for (final MapEntry(key: slug, value: p) in parts.entries)
        _Zone(slug, _join(p.left), _join(p.right), _join(p.common)),
    ];

/// Trazados interpretados una sola vez (son ~90).
final _front = _zones(anatomyFrontParts);
final _back = _zones(anatomyBackParts);
final _frontOutline = parseSvgPath(anatomyFrontOutline);
final _backOutline = parseSvgPath(anatomyBackOutline);

/// Músculo del motor de cada zona del dibujo. Los deltoides de frente son
/// la cabeza anterior (y lateral); de espalda, la posterior (y lateral).
Muscle? _muscleOf(String slug, BodyView v) => switch (slug) {
      'chest' => Muscle.chest,
      'deltoids' => v == BodyView.front ? Muscle.frontDelts : Muscle.rearDelts,
      'biceps' => Muscle.biceps,
      'triceps' => Muscle.triceps,
      'abs' || 'obliques' => Muscle.abs,
      'quadriceps' => Muscle.quads,
      'calves' => Muscle.calves,
      'trapezius' => Muscle.upperBack,
      'upper-back' => Muscle.lats,
      'gluteal' => Muscle.glutes,
      'hamstring' => Muscle.hamstrings,
      _ => null,
    };

/// Dirección de las fibras (grados respecto a la horizontal) del lado
/// izquierdo del dibujo; el derecho es su espejo. Aproximada a la anatomía:
/// el pectoral converge hacia el hombro, el dorsal sube en diagonal, etc.
double? _fiberAngle(String slug) => switch (slug) {
      'chest' => 18,
      'deltoids' => 72,
      'biceps' || 'triceps' || 'hamstring' || 'calves' || 'lower-back' => 90,
      'abs' => 0,
      'obliques' => 55,
      'quadriceps' => 82,
      'trapezius' => -32,
      'upper-back' => 58,
      'gluteal' => 34,
      'forearm' => 80,
      'adductors' => 70,
      _ => null,
    };

/// Mapa muscular anatómico de frente y de espalda (ADR 0018), con los
/// trazados de react-native-body-highlighter (MIT) y fibras dibujadas en la
/// dirección de cada músculo. Cada músculo se pinta con [colorOf] y una
/// intensidad 0–1 de [values]; tocarlo llama a [onTap].
class BodyMap extends StatelessWidget {
  const BodyMap({
    super.key,
    required this.values,
    required this.colorOf,
    this.selected,
    this.onTap,
    this.height = 300,
  });

  final Map<Muscle, double> values;
  final Color Function(Muscle) colorOf;
  final Muscle? selected;
  final ValueChanged<Muscle>? onTap;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(children: [
          for (final v in BodyView.values)
            Expanded(
              child: Column(children: [
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    final (x, y, w, h) = v == BodyView.front ? anatomyFrontBox : anatomyBackBox;
                    final scale = math.min(box.maxWidth / w, box.maxHeight / h);
                    final origin = Offset((box.maxWidth - w * scale) / 2 - x * scale, (box.maxHeight - h * scale) / 2 - y * scale);
                    return GestureDetector(
                      onTapUp: onTap == null
                          ? null
                          : (d) {
                              final p = (d.localPosition - origin) / scale;
                              for (final z in (v == BodyView.front ? _front : _back).reversed) {
                                final m = _muscleOf(z.slug, v);
                                if (m != null && z.all.contains(p)) {
                                  onTap!(m);
                                  return;
                                }
                              }
                            },
                      child: CustomPaint(
                        size: Size(box.maxWidth, box.maxHeight),
                        painter: _AnatomyPainter(v, values, colorOf, selected, scale, origin),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),
                Text(v == BodyView.front ? 'FRENTE' : 'ESPALDA', style: Gz.kickerStyle.copyWith(fontSize: 10)),
              ]),
            ),
        ]),
      );
}

class _AnatomyPainter extends CustomPainter {
  _AnatomyPainter(this.view, this.values, this.colorOf, this.selected, this.scale, this.origin);

  final BodyView view;
  final Map<Muscle, double> values;
  final Color Function(Muscle) colorOf;
  final Muscle? selected;
  final double scale;
  final Offset origin;

  static const _neutral = Color(0xFF262B33);
  static const _skin = Color(0xFF1A1E24);

  double _value(Muscle m) => switch (m) {
        // Los deltoides del dibujo incluyen la cabeza lateral.
        Muscle.frontDelts || Muscle.rearDelts => math.max(values[m] ?? 0, values[Muscle.sideDelts] ?? 0),
        _ => values[m] ?? 0,
      };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    final outline = view == BodyView.front ? _frontOutline : _backOutline;
    canvas.drawPath(outline, Paint()..color = _skin);

    for (final z in view == BodyView.front ? _front : _back) {
      final m = _muscleOf(z.slug, view);
      final v = m == null ? 0.0 : _value(m).clamp(0.0, 1.0);
      final base = m == null ? _neutral : colorOf(m);
      final fill = m == null ? _neutral : Color.lerp(_neutral, base, 0.10 + 0.90 * v)!;
      canvas.drawPath(z.all, Paint()..color = fill);
      if (m != null && v > 0.55) {
        canvas.drawPath(
          z.all,
          Paint()
            ..color = base.withValues(alpha: 0.45 * v)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10),
        );
      }
      // Fibras: líneas finas recortadas a cada músculo, en su dirección.
      final angle = _fiberAngle(z.slug);
      if (angle != null) {
        final fiber = Paint()
          ..color = (m != null && v > 0.3 ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
              .withValues(alpha: m != null && v > 0.3 ? 0.22 : 0.05)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        _fibers(canvas, z.left, angle, fiber);
        _fibers(canvas, z.right, -angle, fiber);
        _fibers(canvas, z.common, angle, fiber);
      }
      canvas.drawPath(
        z.all,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = m != null && m == selected ? 6 : 1.4
          ..color = m != null && m == selected ? Gz.text : const Color(0x66000000),
      );
    }
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x33FFFFFF),
    );
    canvas.restore();
  }

  /// Líneas paralelas cada 9 unidades en el ángulo dado, recortadas a [p].
  void _fibers(Canvas canvas, Path p, double angleDeg, Paint paint) {
    final b = p.getBounds();
    if (b.isEmpty) return;
    canvas.save();
    canvas.clipPath(p);
    final a = angleDeg * math.pi / 180;
    final dir = Offset(math.cos(a), -math.sin(a));
    final normal = Offset(-dir.dy, dir.dx);
    final c = b.center;
    final reach = b.longestSide;
    for (var k = -reach; k <= reach; k += 9) {
      final o = c + normal * k;
      canvas.drawLine(o - dir * reach, o + dir * reach, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AnatomyPainter old) =>
      old.values != values || old.selected != selected || old.scale != scale || old.view != view;
}
