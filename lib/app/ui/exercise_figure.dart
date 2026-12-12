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

  static const _near = Color(0xFFD9DCE1);
  static const _far = Color(0xFF7C838E);
  static const _torso = Color(0xFFC3C8CF);
  static const _torsoLight = Color(0xFFDDE1E6);

  /// Músculo en reposo (antes de mezclarlo con el acento).
  static const _muscleRest = Color(0xFF5A616B);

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
    final secondary = scene.exercise.secondary;
    final phase = scene.spec.phaseAt(clock.value * FigureTempo.cycle).phase;
    final act = fixedT != null ? 0.85 : phase.activation;

    /// Color de un músculo: el acento con la intensidad de la fase si es
    /// principal, más tenue si es secundario; null si no trabaja.
    Color? muscleColor(Set<Muscle> ms) {
      if (ms.any(primary.contains)) return Color.lerp(_muscleRest, accent, 0.35 + 0.65 * act);
      if (ms.any(secondary.contains)) return Color.lerp(_muscleRest, accent, 0.18 + 0.27 * act);
      return null;
    }

    bool near(Vec3 p) => FigureScene.depth(p) > FigureScene.depth(s[Joint.pelvis]) - 0.02;

    /// Segmento anatómico: grosor al inicio, en el vientre y al final, con
    /// sombreado cilíndrico (luz arriba a la izquierda).
    void seg(Vec3 a, Vec3 c, double r0, double r1, double r2, Color color, {double dz = 0, bool glow = false}) {
      items.add((
        (FigureScene.depth(a) + FigureScene.depth(c)) / 2 + dz,
        () {
          final pa = px(a), pc = px(c);
          final d = pc - pa;
          final len = d.distance;
          if (len < 0.5) return;
          final dir = d / len, n = Offset(-dir.dy, dir.dx);
          final m = (pa + pc) / 2;
          // Control de la curva para que pase por el vientre del músculo.
          double ctrl(double r) => 2 * r - (r0 + r2) / 2;
          final path = Path()
            ..moveTo((pa + n * r0 * k).dx, (pa + n * r0 * k).dy)
            ..quadraticBezierTo((m + n * ctrl(r1) * k).dx, (m + n * ctrl(r1) * k).dy, (pc + n * r2 * k).dx, (pc + n * r2 * k).dy)
            // Extremos redondeados hacia fuera (en pantalla, antihorario).
            ..arcToPoint(pc - n * r2 * k, radius: Radius.circular(math.max(0.5, r2 * k)), clockwise: false)
            ..quadraticBezierTo((m - n * ctrl(r1) * k).dx, (m - n * ctrl(r1) * k).dy, (pa - n * r0 * k).dx, (pa - n * r0 * k).dy)
            ..arcToPoint(pa + n * r0 * k, radius: Radius.circular(math.max(0.5, r0 * k)), clockwise: false)
            ..close();
          if (glow) {
            canvas.drawPath(path, Paint()
              ..color = color.withValues(alpha: 0.5 * act)
              ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 6));
          }
          final w = r1 * k;
          canvas.drawPath(
            path,
            Paint()
              ..shader = LinearGradient(
                colors: [Color.lerp(color, Colors.white, 0.18)!, color, Color.lerp(color, Colors.black, 0.35)!],
                stops: const [0, 0.45, 1],
              ).createShader(Rect.fromPoints(m + n * w, m - n * w)),
          );
        },
      ));
    }

    /// Un músculo sobre su segmento, de [f0] a [f1] de su largo, desplazado
    /// [off] (m) hacia delante (+) o hacia atrás (−) del cuerpo.
    void belly(Vec3 a, Vec3 c, double f0, double f1, double r, Set<Muscle> ms, {double off = 0, Vec3? toward}) {
      final color = muscleColor(ms);
      if (color == null) return;
      final shift = (toward ?? s.front) * off;
      seg(a + (c - a) * f0 + shift, a + (c - a) * f1 + shift, r * 0.45, r, r * 0.4, color, dz: 0.004);
    }

    // Tronco anatómico: hombros anchos, cintura más estrecha y caderas.
    final u = s.up;
    final lat = (s[Joint.shoulderRight] - s[Joint.shoulderLeft]).normalized;
    final chestTop = s[Joint.neck] - u * 0.05;
    final waist = s[Joint.pelvis] + u * 0.2;
    final torsoZ = (FigureScene.depth(s[Joint.pelvis]) + FigureScene.depth(s[Joint.neck])) / 2;
    items.add((
      torsoZ,
      () {
        final pts = [
          s[Joint.shoulderLeft] - u * 0.02,
          chestTop,
          s[Joint.shoulderRight] - u * 0.02,
          waist + lat * 0.13,
          s[Joint.hipRight] + lat * 0.04,
          s[Joint.pelvis] - u * 0.06,
          s[Joint.hipLeft] - lat * 0.04,
          waist - lat * 0.13,
        ].map(px).toList();
        final path = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i <= pts.length; i++) {
          final a = pts[i - 1], b = pts[i % pts.length];
          final mid = (a + b) / 2;
          path.quadraticBezierTo(a.dx, a.dy, mid.dx, mid.dy);
        }
        path.close();
        final top = px(chestTop), bottom = px(s[Joint.pelvis]);
        canvas.drawPath(
          path,
          Paint()..shader = LinearGradient(colors: [_torsoLight, _torso]).createShader(Rect.fromPoints(top, bottom)),
        );
      },
    ));
    // Volumen del tronco (se ve de perfil): de la pelvis al pecho.
    seg(s[Joint.pelvis] + u * 0.02, chestTop - u * 0.04, 0.115, 0.125, 0.13, _torso, dz: -0.001);
    seg(s[Joint.neck] - u * 0.03, s[Joint.head] - u * 0.06, 0.045, 0.042, 0.04, _torso, dz: 0.002);
    ball(s[Joint.head], 0.1, _torsoLight);

    // Músculos del tronco.
    for (final side in [1.0, -1.0]) {
      // Pectoral: del esternón hacia el hombro.
      belly(chestTop - u * 0.06 + lat * (0.02 * side), chestTop - u * 0.06 + lat * (0.15 * side), 0, 1, 0.06,
          {Muscle.chest}, off: 0.085);
      // Dorsal: de la axila hacia la cintura, por detrás.
      belly(s[Joint.neck] - u * 0.1 + lat * (0.13 * side), waist + lat * (0.06 * side), 0, 1, 0.06, {Muscle.lats},
          off: -0.08);
      // Trapecio y espalda alta: del cuello al hombro, por detrás.
      belly(s[Joint.neck] + lat * (0.02 * side), s[Joint.neck] - u * 0.12 + lat * (0.15 * side), 0, 1, 0.05,
          {Muscle.upperBack}, off: -0.07);
      // Glúteo.
      belly(s[Joint.pelvis] + lat * (0.08 * side) - u * 0.0, s[Joint.pelvis] + lat * (0.08 * side) - u * 0.12, 0, 1,
          0.075, {Muscle.glutes}, off: -0.08);
    }
    belly(waist + u * 0.12, s[Joint.pelvis] + u * 0.04, 0, 1, 0.07, {Muscle.abs}, off: 0.1);

    for (final left in [true, false]) {
      Joint j(Joint a, Joint b) => left ? a : b;
      final shoulder = s[j(Joint.shoulderLeft, Joint.shoulderRight)];
      final elbow = s[j(Joint.elbowLeft, Joint.elbowRight)];
      final hand = s[j(Joint.handLeft, Joint.handRight)];
      final hip = s[j(Joint.hipLeft, Joint.hipRight)];
      final knee = s[j(Joint.kneeLeft, Joint.kneeRight)];
      final ankle = s[j(Joint.ankleLeft, Joint.ankleRight)];
      final toe = s[j(Joint.toeLeft, Joint.toeRight)];
      final skin = near(elbow) ? _near : _far;
      final legSkin = near(knee) ? _near : _far;
      // Segmentos con forma: el brazo ensancha en el deltoides y el bíceps,
      // el antebrazo se afina hacia la muñeca, el muslo hacia la rodilla y
      // la pierna tiene el gemelo arriba.
      seg(shoulder, elbow, 0.058, 0.05, 0.036, skin);
      seg(elbow, hand, 0.04, 0.038, 0.026, skin);
      ball(hand, 0.034, skin);
      seg(hip, knee, 0.085, 0.075, 0.05, legSkin);
      seg(knee, ankle, 0.05, 0.052, 0.03, legSkin);
      seg(ankle, toe, 0.03, 0.03, 0.022, legSkin);

      // Músculos de las extremidades, delante o detrás del segmento.
      final arm = (elbow - shoulder).normalized;
      final armFront = (s.front - arm * s.front.dot(arm)).normalized;
      belly(shoulder, elbow, 0.0, 0.3, 0.06, {Muscle.frontDelts, Muscle.sideDelts, Muscle.rearDelts});
      belly(shoulder, elbow, 0.25, 0.85, 0.04, {Muscle.biceps}, off: 0.022, toward: armFront);
      belly(shoulder, elbow, 0.2, 0.85, 0.04, {Muscle.triceps}, off: -0.022, toward: armFront);
      final thigh = (knee - hip).normalized;
      final thighFront = (s.front - thigh * s.front.dot(thigh)).normalized;
      belly(hip, knee, 0.1, 0.85, 0.062, {Muscle.quads}, off: 0.03, toward: thighFront);
      belly(hip, knee, 0.15, 0.85, 0.055, {Muscle.hamstrings}, off: -0.03, toward: thighFront);
      final shin = (ankle - knee).normalized;
      final shinFront = (s.front - shin * s.front.dot(shin)).normalized;
      belly(knee, ankle, 0.08, 0.55, 0.045, {Muscle.calves}, off: -0.022, toward: shinFront);
    }

    _addLoad(s, bar);

    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final item in items) {
      item.$2();
    }

    if (showAngle) {
      _paintAngle(canvas, s, px, size);
      if (fixedT == null) _paintPhase(canvas, size);
    }
  }

  /// Rótulo de la fase en curso con su duración y una barra de avance.
  void _paintPhase(Canvas canvas, Size size) {
    final p = scene.spec.phaseAt(clock.value * FigureTempo.cycle);
    final color = switch (p.phase) {
      FigurePhase.concentric => Gz.accent,
      FigurePhase.eccentric => Gz.recovery,
      FigurePhase.turn => Gz.kcal,
      FigurePhase.start => Gz.muted,
    };
    final label = TextPainter(
      text: TextSpan(
        text: '${p.phase.label} · ${p.seconds.toStringAsFixed(1).replaceAll('.', ',')} s',
        style: TextStyle(fontFamily: Gz.mono, fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    const at = Offset(12, 12);
    final box = Rect.fromLTWH(at.dx, at.dy, label.width + 16, label.height + 12);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), Paint()..color = const Color(0xD90D0F12));
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.4),
    );
    label.paint(canvas, box.topLeft + const Offset(8, 4));
    final bar = Rect.fromLTWH(box.left + 8, box.bottom - 5, (box.width - 16) * p.progress.clamp(0.0, 1.0), 2);
    canvas.drawRect(bar, Paint()..color = color);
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

    // Arco del recorrido (ROM): punteado de la posición de inicio a la de
    // giro, y sólido hasta donde va ahora. Ángulos en la pantalla, medidos
    // desde el segmento de referencia (b→a) de cada momento.
    double dirOf(Offset o) => math.atan2(o.dy, o.dx);
    double rel(Skeleton sk) {
      final r = dirOf(px(sk[c]) - px(sk[b])) - dirOf(px(sk[a]) - px(sk[b]));
      return math.atan2(math.sin(r), math.cos(r));
    }

    final spec = scene.spec;
    final ref = dirOf(px(s[a]) - at);
    final r0 = rel(spec.skeletonAt(0)), r1 = rel(spec.skeletonAt(1)), rc = rel(s);
    final rect = Rect.fromCircle(center: at, radius: 30);
    final dashed = Paint()
      ..color = Gz.accent.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const steps = 18;
    for (var i = 0; i < steps; i += 2) {
      canvas.drawArc(rect, ref + r0 + (r1 - r0) * i / steps, (r1 - r0) / steps, false, dashed);
    }
    canvas.drawArc(
      rect,
      ref + r0,
      rc - r0,
      false,
      Paint()
        ..color = Gz.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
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
        text: '$name $deg° · ROM ${rep.restDeg}→${rep.turnDeg}°',
        style: const TextStyle(fontFamily: Gz.mono, fontSize: 11, fontWeight: FontWeight.w600, color: Gz.text),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // A la derecha del punto; a la izquierda si no cabe.
    final w = label.width + 14, h = label.height + 8;
    final left = at.dx + 12 + w > size.width - 4 ? at.dx - 12 - w : at.dx + 12;
    final box = Rect.fromLTWH(left, (at.dy - 22).clamp(4, size.height - h - 4), w, h);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)),
        Paint()..color = const Color(0xD90D0F12));
    label.paint(canvas, box.topLeft + const Offset(7, 4));
  }

  @override
  bool shouldRepaint(_FigurePainter old) =>
      old.scene != scene || old.fixedT != fixedT || old.showAngle != showAngle;
}
