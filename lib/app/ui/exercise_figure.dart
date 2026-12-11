import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show Muscle;
import '../../library/exercise.dart';
import '../../library/figure.dart';
import '../theme.dart';

/// Maniquí animado de un ejercicio, generado desde su `figure:` (ADR 0007).
///
/// Se repite con tempo (concéntrica rápida, excéntrica lenta). Con "reducir
/// movimiento" activado en el teléfono, se queda quieto en el punto de giro.
class ExerciseFigure extends StatefulWidget {
  const ExerciseFigure({super.key, required this.exercise, this.t, this.showAngle = true});

  final Exercise exercise;

  /// Pose fija (0 inicio, 1 giro). Si es null, se anima.
  final double? t;
  final bool showAngle;

  @override
  State<ExerciseFigure> createState() => _ExerciseFigureState();
}

class _ExerciseFigureState extends State<ExerciseFigure> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (FigureTempo.cycle * 1000).round()),
  );
  late FigureScene _scene = FigureScene(widget.exercise);

  @override
  void didUpdateWidget(ExerciseFigure old) {
    super.didUpdateWidget(old);
    if (old.exercise.id != widget.exercise.id) _scene = FigureScene(widget.exercise);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = widget.t != null || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.t ?? (MediaQuery.disableAnimationsOf(context) ? 1.0 : null);
    return Semantics(
      label: 'Figura animada: ${widget.exercise.name}',
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FigurePainter(
            scene: _scene,
            clock: _clock,
            fixedT: fixed,
            showAngle: widget.showAngle,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// Geometría precalculada de un ejercicio: apoyo, carga y encuadre fijo
/// (el encuadre no cambia durante la animación, así la figura no "salta").
class FigureScene {
  FigureScene(this.exercise) : spec = exercise.figure {
    final rest = spec.skeletonAt(0);
    _props = _buildProps(rest);
    final pts = <Vec3>[
      for (final t in [0.0, 0.25, 0.5, 0.75, 1.0]) ...spec.skeletonAt(t).points.values,
      for (final p in _props) ...p.points,
    ];
    var minX = double.infinity, maxX = -double.infinity, minY = double.infinity, maxY = -double.infinity;
    for (final p in pts) {
      final s = project(p);
      minX = math.min(minX, s.dx);
      maxX = math.max(maxX, s.dx);
      minY = math.min(minY, s.dy);
      maxY = math.max(maxY, s.dy);
    }
    const margin = 0.2;
    bounds = Rect.fromLTRB(minX - margin, minY - margin, maxX + margin, maxY + margin);
  }

  final Exercise exercise;
  final FigureSpec spec;
  late final List<_Prop> _props;
  late final Rect bounds;

  /// Cámara de tres cuartos: ~30° desde el lado derecho y un poco desde arriba.
  static const _yaw = 30 * math.pi / 180;
  static const _tilt = 14 * math.pi / 180;

  /// Punto 3D → plano (y hacia arriba, sin escalar).
  static Offset project(Vec3 p) {
    final x = p.z * math.cos(_yaw) + p.x * math.sin(_yaw);
    final w = p.z * math.sin(_yaw) - p.x * math.cos(_yaw);
    final y = p.y * math.cos(_tilt) - w * math.sin(_tilt);
    return Offset(x, y);
  }

  /// Cercanía a la cámara: más alto = se dibuja encima.
  static double depth(Vec3 p) {
    final w = p.z * math.sin(_yaw) - p.x * math.cos(_yaw);
    return w * math.cos(_tilt) + p.y * math.sin(_tilt);
  }

  List<_Prop> _buildProps(Skeleton rest) {
    final top = spec.supportTop;
    final props = <_Prop>[];
    // Eje del banco: a lo largo del tronco si está tumbado o inclinado; de
    // lado si solo se apoyan pies (step-up) o la espalda alta (hip thrust).
    final flat = Vec3(rest.up.x, 0, rest.up.z);
    final onlyFeet = spec.contacts.every((c) =>
        c == FigureContact.feet || c == FigureContact.footLeft || c == FigureContact.footRight);
    final across = onlyFeet || spec.contacts.contains(FigureContact.upperBack);
    final axis = across ? const Vec3(1, 0, 0) : (flat.length > 0.25 ? flat.normalized : const Vec3(0, 0, 1));
    final side = Vec3(axis.z, 0, -axis.x);

    if (spec.benchUnder case final c?) {
      final p = FigureSpec.contactPoints(rest, c).first;
      props.addAll(_bench(Vec3(p.x, 0, p.z), const Vec3(1, 0, 0), const Vec3(0, 0, -1),
          length: 0.9, top: p.y));
    }
    switch (spec.support) {
      case FigureSupport.floor:
        break;
      case FigureSupport.pullUpBar:
        // Barra a lo ancho sobre las manos, con dos postes hasta el suelo.
        const y = SupportSize.pullUpBar;
        props.add(_Prop.bar(const Vec3(-0.65, y, 0), const Vec3(0.65, y, 0), 0.02, const Color(0xFF5A5A62)));
        for (final x in [-0.65, 0.65]) {
          props.add(_Prop.bar(Vec3(x, y, 0), Vec3(x, 0, 0), 0.03, const Color(0xFF26262B)));
        }
      case FigureSupport.step:
        props.addAll(_box(Vec3.zero, axis, side, length: 0.42, width: 0.32, height: top));
      case FigureSupport.bench:
        var center = Vec3.zero;
        if (spec.contacts.contains(FigureContact.upperBack)) {
          // La espalda alta apoya en el borde; el banco queda detrás.
          final back = Vec3(-rest.up.x, 0, -rest.up.z);
          center = back.length > 0.2 ? back.normalized * 0.16 : const Vec3(0, 0, -0.16);
        }
        props.addAll(_bench(center, axis, side, length: across ? 1.0 : 1.15, top: top));
      case FigureSupport.inclineBench:
        final forward = Vec3(rest.front.x, 0, rest.front.z).length > 0.1
            ? Vec3(rest.front.x, 0, rest.front.z).normalized
            : const Vec3(0, 0, 1);
        final lat = Vec3(forward.z, 0, -forward.x);
        if (spec.rest.trunk > 0) {
          // Boca abajo (remo con apoyo en el pecho): respaldo delante del pecho.
          final chest = (rest[Joint.pelvis] + rest[Joint.neck]) * 0.5 + rest.front * 0.14;
          final along = rest.up * 0.42;
          props.add(_Prop.bar(Vec3(chest.x, chest.y - 0.3, chest.z) - along * 0.3, Vec3(chest.x, 0, chest.z),
              0.035, const Color(0xFF26262B)));
          props.add(_Prop.quad([
            chest - along + lat * 0.15,
            chest - along - lat * 0.15,
            chest + along - lat * 0.15,
            chest + along + lat * 0.15,
          ], const Color(0xFF34343A)));
          break;
        }
        props.addAll(_bench(forward * 0.12, forward, lat, length: 0.5, top: top));
        // Respaldo: plano detrás de la espalda, con la inclinación del tronco.
        final base = Vec3(0, top, 0) - rest.front * 0.04 - forward * 0.12;
        final up = rest.up;
        final back = rest.front * -0.03;
        props.add(_Prop.quad([
          base + lat * 0.15 + back,
          base - lat * 0.15 + back,
          base - lat * 0.15 + up * 0.78 + back,
          base + lat * 0.15 + up * 0.78 + back,
        ], const Color(0xFF34343A)));
    }
    return props;
  }

  static List<_Prop> _bench(Vec3 c, Vec3 axis, Vec3 side,
      {required double length, required double top}) {
    const w = 0.15, thick = 0.07;
    Vec3 at(double a, double s, double y) => Vec3(c.x, y, c.z) + axis * a + side * s;
    final h = length / 2;
    return [
      for (final a in [-h + 0.12, h - 0.12])
        _Prop.bar(at(a, 0, top - thick), at(a, 0, 0), 0.035, const Color(0xFF26262B)),
      _Prop.quad([at(-h, w, top - thick), at(h, w, top - thick), at(h, -w, top - thick), at(-h, -w, top - thick)],
          const Color(0xFF26262B)),
      _Prop.quad([at(-h, w, top), at(h, w, top), at(h, -w, top), at(-h, -w, top)], const Color(0xFF3A3A41)),
    ];
  }

  static List<_Prop> _box(Vec3 c, Vec3 axis, Vec3 side,
      {required double length, required double width, required double height}) {
    Vec3 at(double a, double s, double y) => c + axis * a + side * s + Vec3(0, y, 0);
    final h = length / 2, w = width / 2;
    return [
      _Prop.quad([at(-h, -w, 0), at(h, -w, 0), at(h, -w, height), at(-h, -w, height)], const Color(0xFF26262B)),
      _Prop.quad([at(-h, w, height), at(h, w, height), at(h, -w, height), at(-h, -w, height)],
          const Color(0xFF3A3A41)),
    ];
  }
}

/// Objeto fijo (banco, cajón): lista de puntos 3D más cómo dibujarlos.
class _Prop {
  _Prop.quad(this.points, this.color)
      : radius = 0,
        isBar = false;
  _Prop.bar(Vec3 a, Vec3 b, this.radius, this.color)
      : points = [a, b],
        isBar = true;

  final List<Vec3> points;
  final Color color;
  final double radius;
  final bool isBar;

  double get depth => points.map(FigureScene.depth).reduce((a, b) => a + b) / points.length;
}

class _FigurePainter extends CustomPainter {
  _FigurePainter({
    required this.scene,
    required this.clock,
    required this.fixedT,
    required this.showAngle,
  }) : super(repaint: clock);

  final FigureScene scene;
  final Animation<double> clock;
  final double? fixedT;
  final bool showAngle;

  static const _near = Color(0xFFE6E6EA);
  static const _far = Color(0xFF8C8C95);
  static const _torso = Color(0xFFD6D6DC);

  @override
  void paint(Canvas canvas, Size size) {
    final spec = scene.spec;
    final t = fixedT ?? spec.tAt(clock.value * FigureTempo.cycle);
    final s = spec.skeletonAt(t);
    final b = scene.bounds;
    final k = math.min(size.width / b.width, size.height / b.height);
    final dx = (size.width - b.width * k) / 2;
    final dy = (size.height - b.height * k) / 2;
    Offset px(Vec3 p) {
      final o = FigureScene.project(p);
      return Offset(dx + (o.dx - b.left) * k, dy + (b.bottom - o.dy) * k);
    }

    // Sombra en el suelo.
    final floor = px(Vec3(s[Joint.pelvis].x, 0, s[Joint.pelvis].z));
    canvas.drawOval(
      Rect.fromCenter(center: floor, width: 0.9 * k, height: 0.16 * k),
      Paint()
        ..shader = RadialGradient(colors: [Colors.black.withValues(alpha: 0.55), Colors.transparent])
            .createShader(Rect.fromCenter(center: floor, width: 0.9 * k, height: 0.16 * k)),
    );

    final items = <(double, void Function())>[];
    void bar(Vec3 a, Vec3 c, double r, Color color, {double? z}) {
      items.add((
        z ?? (FigureScene.depth(a) + FigureScene.depth(c)) / 2,
        () => canvas.drawLine(
              px(a),
              px(c),
              Paint()
                ..color = color
                ..strokeWidth = r * 2 * k
                ..strokeCap = StrokeCap.round,
            ),
      ));
    }

    void ball(Vec3 c, double r, Color color) => items.add((
          FigureScene.depth(c),
          () => canvas.drawCircle(px(c), r * k, Paint()..color = color),
        ));

    for (final p in scene._props) {
      if (p.isBar) {
        bar(p.points[0], p.points[1], p.radius, p.color);
      } else {
        items.add((
          p.depth - 0.4, // los apoyos siempre por detrás del cuerpo que tocan
          () => canvas.drawPath(Path()..addPolygon([for (final q in p.points) px(q)], true), Paint()..color = p.color),
        ));
      }
    }

    final accent = Gz.accent;
    final primary = scene.exercise.primary;
    bool hits(Set<Muscle> ms) => ms.any(primary.contains);
    Color limb(Joint j, Set<Muscle> ms) {
      if (hits(ms)) return accent;
      final isNear = FigureScene.depth(s[j]) > FigureScene.depth(s[Joint.pelvis]) - 0.02;
      return isNear ? _near : _far;
    }

    // Tronco: pelvis–pecho y las barras de hombros y caderas.
    bar(s[Joint.pelvis], s[Joint.neck] - s.up * 0.06, 0.12, _torso);
    bar(s[Joint.shoulderLeft], s[Joint.shoulderRight], 0.07, _torso);
    bar(s[Joint.hipLeft], s[Joint.hipRight], 0.085, _torso);
    bar(s[Joint.neck], s[Joint.head], 0.04, _torso);
    ball(s[Joint.head], 0.1, _torso);

    // Parches musculares sobre el tronco (pecho, abdomen, espalda).
    final u = s.up, f = s.front, l = const Vec3(1, 0, 0);
    if (primary.contains(Muscle.chest)) {
      for (final side in [1.0, -1.0]) {
        bar(s[Joint.neck] - u * 0.09 + l * (0.11 * side) + f * 0.085,
            s[Joint.neck] - u * 0.17 + l * (0.04 * side) + f * 0.09, 0.05, accent);
      }
    }
    if (primary.contains(Muscle.abs)) {
      bar(s[Joint.pelvis] + u * 0.1 + f * 0.1, s[Joint.pelvis] + u * 0.3 + f * 0.105, 0.05, accent);
    }
    if (hits({Muscle.lats, Muscle.upperBack})) {
      for (final side in [1.0, -1.0]) {
        bar(s[Joint.neck] - u * 0.1 + l * (0.12 * side) - f * 0.08,
            s[Joint.pelvis] + u * 0.2 + l * (0.08 * side) - f * 0.085, 0.05, accent);
      }
    }
    if (primary.contains(Muscle.glutes)) {
      for (final side in [1.0, -1.0]) {
        ball(s[Joint.pelvis] + l * (0.08 * side) - f * 0.09 - u * 0.02, 0.07, accent);
      }
    }

    for (final left in [true, false]) {
      Joint j(Joint a, Joint b) => left ? a : b;
      final shoulder = s[j(Joint.shoulderLeft, Joint.shoulderRight)];
      final elbow = s[j(Joint.elbowLeft, Joint.elbowRight)];
      final hand = s[j(Joint.handLeft, Joint.handRight)];
      final hip = s[j(Joint.hipLeft, Joint.hipRight)];
      final knee = s[j(Joint.kneeLeft, Joint.kneeRight)];
      final ankle = s[j(Joint.ankleLeft, Joint.ankleRight)];
      final toe = s[j(Joint.toeLeft, Joint.toeRight)];
      bar(shoulder, elbow, 0.047, limb(j(Joint.elbowLeft, Joint.elbowRight), {Muscle.biceps, Muscle.triceps}));
      bar(elbow, hand, 0.038, limb(j(Joint.handLeft, Joint.handRight), const {}));
      ball(hand, 0.04, limb(j(Joint.handLeft, Joint.handRight), const {}));
      bar(hip, knee, 0.072, limb(j(Joint.kneeLeft, Joint.kneeRight), {Muscle.quads, Muscle.hamstrings}));
      bar(knee, ankle, 0.054, limb(j(Joint.ankleLeft, Joint.ankleRight), {Muscle.calves}));
      bar(ankle, toe, 0.035, limb(j(Joint.toeLeft, Joint.toeRight), const {}));
      if (hits({Muscle.frontDelts, Muscle.sideDelts, Muscle.rearDelts})) ball(shoulder, 0.065, accent);
    }

    _addLoad(s, bar);

    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final item in items) {
      item.$2();
    }

    if (showAngle) _paintAngle(canvas, s, px, size);
  }

  void _addLoad(Skeleton s, void Function(Vec3, Vec3, double, Color, {double? z}) bar) {
    void dumbbell(Vec3 center, Vec3 axis) {
      final a = axis.normalized;
      final z = FigureScene.depth(center) + 0.05;
      bar(center - a * 0.09, center + a * 0.09, 0.014, const Color(0xFF7A7A83), z: z);
      for (final end in [-1.0, 1.0]) {
        bar(center + a * (0.075 * end), center + a * (0.125 * end), 0.055, const Color(0xFF45454C), z: z);
      }
    }

    // Barra olímpica a lo ancho (dibujada algo más corta que la real).
    void barbell(Vec3 center) {
      const a = Vec3(1, 0, 0);
      final z = FigureScene.depth(center) + 0.05;
      bar(center - a * 0.62, center + a * 0.62, 0.014, const Color(0xFF8A8A93), z: z);
      for (final end in [-1.0, 1.0]) {
        bar(center + a * (0.46 * end), center + a * (0.52 * end), 0.12, const Color(0xFF3A3A41), z: z);
      }
    }

    Vec3 grip(Joint elbow, Joint hand) {
      final fore = (s[hand] - s[elbow]).normalized;
      return s[hand] + fore * 0.02;
    }

    Vec3 across(Joint elbow, Joint hand) {
      final fore = (s[hand] - s[elbow]).normalized;
      const l = Vec3(1, 0, 0);
      final a = l - fore * l.dot(fore);
      return a.length < 0.2 ? s.front : a;
    }

    switch (scene.spec.load) {
      case FigureLoad.none:
        break;
      case FigureLoad.bothHands:
        dumbbell(grip(Joint.elbowLeft, Joint.handLeft), across(Joint.elbowLeft, Joint.handLeft));
        dumbbell(grip(Joint.elbowRight, Joint.handRight), across(Joint.elbowRight, Joint.handRight));
      case FigureLoad.rightHand:
        dumbbell(grip(Joint.elbowRight, Joint.handRight), across(Joint.elbowRight, Joint.handRight));
      case FigureLoad.leftHand:
        dumbbell(grip(Joint.elbowLeft, Joint.handLeft), across(Joint.elbowLeft, Joint.handLeft));
      case FigureLoad.betweenHands:
        dumbbell((s[Joint.handLeft] + s[Joint.handRight]) * 0.5, s.up);
      case FigureLoad.betweenFeet:
        dumbbell((s[Joint.ankleLeft] + s[Joint.ankleRight]) * 0.5, const Vec3(1, 0, 0));
      case FigureLoad.hips:
        dumbbell(s[Joint.pelvis] + s.front * 0.16, const Vec3(1, 0, 0));
      case FigureLoad.chest:
        dumbbell(s[Joint.neck] - s.up * 0.16 + s.front * 0.17, const Vec3(1, 0, 0));
      case FigureLoad.barbell:
        barbell((s[Joint.handLeft] + s[Joint.handRight]) * 0.5);
      case FigureLoad.backBar:
        barbell(s[Joint.neck] - s.up * 0.06 - s.front * 0.09);
    }
  }

  /// Punto y valor del ángulo que mide la visión (del lado cercano).
  void _paintAngle(Canvas canvas, Skeleton s, Offset Function(Vec3) px, Size size) {
    final rep = scene.exercise.vision?.rep;
    if (rep == null) return;
    final (Joint a, Joint b, Joint c, String name)? joints = switch (rep.angle) {
      JointAngle.elbow => (Joint.shoulderRight, Joint.elbowRight, Joint.handRight, 'Codo'),
      JointAngle.knee => (Joint.hipRight, Joint.kneeRight, Joint.ankleRight, 'Rodilla'),
      JointAngle.hip => (Joint.neck, Joint.hipRight, Joint.kneeRight, 'Cadera'),
      JointAngle.shoulderAbduction ||
      JointAngle.shoulderFlexion =>
        (Joint.hipRight, Joint.shoulderRight, Joint.elbowRight, 'Hombro'),
      JointAngle.trunkLean => null,
    };
    if (joints == null) return;
    final (a, b, c, name) = joints;
    final deg = interiorAngle(s[a], s[b], s[c]).round();
    final at = px(s[b]);
    canvas.drawCircle(at, 5, Paint()..color = Gz.accent);
    canvas.drawCircle(
      at,
      9,
      Paint()
        ..color = Gz.accent.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final label = TextPainter(
      text: TextSpan(
        text: '$name $deg°',
        style: const TextStyle(
          fontFamily: Gz.font,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Gz.text,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // A la derecha del punto; a la izquierda si no cabe.
    final w = label.width + 14, h = label.height + 8;
    final left = at.dx + 12 + w > size.width - 4 ? at.dx - 12 - w : at.dx + 12;
    final box = Rect.fromLTWH(left, (at.dy - 22).clamp(4, size.height - h - 4), w, h);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(10)),
        Paint()..color = const Color(0xCC1C1C1F));
    label.paint(canvas, box.topLeft + const Offset(7, 4));
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.scene != scene || old.fixedT != fixedT || old.showAngle != showAngle;
}
