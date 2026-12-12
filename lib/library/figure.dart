/// Figura animada de un ejercicio, generada desde el bloque `figure:` de su
/// YAML (ADR 0007). Dart puro: aquí solo hay geometría; el dibujo está en
/// `lib/app/ui/exercise_figure.dart`.
///
/// Cómo funciona, en tres pasos:
/// 1. El YAML da dos poses con ángulos de articulación: `rest` (inicio) y
///    `turn` (punto de giro). Es la misma idea que `vision.rep`.
/// 2. [FigureSpec.skeletonAt] mezcla las dos poses (t = 0 inicio, 1 giro) y
///    calcula la posición 3D de cada articulación con *cinemática directa*:
///    como un brazo de grúa, cada segmento parte del extremo del anterior
///    girado cierto ángulo.
/// 3. El punto de apoyo (`contact`) se fija sobre el suelo o el banco, para
///    que la figura no "flote" mientras se mueve.
///
/// Es una guía visual aproximada, no una medición.
library;

import 'dart:math' as math;

import 'yaml_fields.dart';

/// Dirección de la fase concéntrica (la que vence a la carga).
enum ConcentricPhase {
  /// Del inicio al punto de giro: curl, remo, elevación lateral.
  toTurn,

  /// Del punto de giro de vuelta al inicio: press, sentadilla, peso muerto.
  toRest,
}

/// Sobre qué se apoya el cuerpo (y qué se dibuja debajo).
enum FigureSupport { floor, bench, inclineBench, step, pullUpBar }

/// Puntos del cuerpo que tocan el apoyo. Se mantienen fijos en la animación.
enum FigureContact {
  pelvis,
  upperBack,
  back,

  /// Boca abajo sobre el banco (curl femoral, remo con apoyo).
  chest,
  feet,
  footLeft,
  footRight,
  hands,
  handLeft,
  handRight,
  kneeLeft,
  kneeRight,
}

/// Dónde se dibuja la carga.
enum FigureLoad { none, bothHands, betweenHands, betweenFeet, rightHand, leftHand, hips, chest, barbell, backBar }

enum Joint {
  pelvis,
  neck,
  head,
  shoulderLeft,
  shoulderRight,
  elbowLeft,
  elbowRight,
  handLeft,
  handRight,
  hipLeft,
  hipRight,
  kneeLeft,
  kneeRight,
  ankleLeft,
  ankleRight,
  toeLeft,
  toeRight,
}

class Vec3 {
  const Vec3(this.x, this.y, this.z);
  static const zero = Vec3(0, 0, 0);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double k) => Vec3(x * k, y * k, z * k);
  Vec3 operator -() => Vec3(-x, -y, -z);
  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;
  double get length => math.sqrt(dot(this));
  Vec3 get normalized {
    final l = length;
    return l == 0 ? this : this * (1 / l);
  }

  @override
  String toString() => '(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})';
}

/// Ángulo interior en [b] entre los segmentos b→a y b→c, en grados. Es lo
/// mismo que mide la visión (p. ej. hombro–codo–muñeca).
double interiorAngle(Vec3 a, Vec3 b, Vec3 c) {
  final u = (a - b).normalized;
  final v = (c - b).normalized;
  return math.acos(u.dot(v).clamp(-1.0, 1.0)) * 180 / math.pi;
}

/// Ángulos de una extremidad (brazo y pierna del mismo lado), en grados.
class LimbPose {
  const LimbPose({
    this.shoulderFlex = 0,
    this.shoulderAbd = 8,
    this.shoulderRot = 0,
    this.elbow = 170,
    this.hipFlex = 0,
    this.hipAbd = 4,
    this.knee = 178,
    this.ankle = 90,
  });

  /// Brazo respecto al tronco, de perfil: 0 = colgando, 90 = al frente,
  /// 180 = arriba. Negativo = por detrás del tronco.
  final double shoulderFlex;

  /// Separación lateral del brazo: 0 = pegado, 90 = en cruz.
  final double shoulderAbd;

  /// Rotación externa del brazo: gira hacia dónde dobla el codo. Con el
  /// brazo en cruz, 90 = antebrazo hacia arriba (press sentado).
  final double shoulderRot;

  /// Ángulo interior del codo: 180 = estirado.
  final double elbow;

  /// Muslo respecto al tronco: 0 = de pie, 90 = sentado.
  final double hipFlex;
  final double hipAbd;

  /// Ángulo interior de la rodilla: 180 = estirada.
  final double knee;

  /// Ángulo entre espinilla y pie: 90 = neutro, más = de puntillas.
  final double ankle;

  LimbPose lerp(LimbPose o, double t) {
    double m(double a, double b) => a + (b - a) * t;
    return LimbPose(
      shoulderFlex: m(shoulderFlex, o.shoulderFlex),
      shoulderAbd: m(shoulderAbd, o.shoulderAbd),
      shoulderRot: m(shoulderRot, o.shoulderRot),
      elbow: m(elbow, o.elbow),
      hipFlex: m(hipFlex, o.hipFlex),
      hipAbd: m(hipAbd, o.hipAbd),
      knee: m(knee, o.knee),
      ankle: m(ankle, o.ankle),
    );
  }

  /// Lee las claves presentes en [f]; las que faltan se toman de [base].
  static LimbPose read(YamlFields f, LimbPose base) {
    double v(String key, double fallback, int min, int max) =>
        f.optInteger(key, min: min, max: max)?.toDouble() ?? fallback;
    return LimbPose(
      shoulderFlex: v('shoulder_flex', base.shoulderFlex, -60, 200),
      shoulderAbd: v('shoulder_abd', base.shoulderAbd, -40, 180),
      shoulderRot: v('shoulder_rot', base.shoulderRot, -90, 120),
      elbow: v('elbow', base.elbow, 20, 180),
      hipFlex: v('hip_flex', base.hipFlex, -40, 140),
      hipAbd: v('hip_abd', base.hipAbd, -20, 70),
      knee: v('knee', base.knee, 20, 180),
      ankle: v('ankle', base.ankle, 60, 150),
    );
  }
}

/// Pose completa: inclinación del tronco y las dos extremidades.
class BodyPose {
  const BodyPose({
    this.trunk = 0,
    this.shrug = 0,
    this.left = const LimbPose(),
    this.right = const LimbPose(),
  });

  /// Tronco respecto a la vertical: 0 = erguido, 90 = boca abajo
  /// (plancha), −90 = boca arriba (tumbado en el banco).
  final double trunk;

  /// Hombros elevados hacia las orejas, en cm (encogimientos).
  final double shrug;
  final LimbPose left;
  final LimbPose right;

  LimbPose limb(bool isLeft) => isLeft ? left : right;

  BodyPose lerp(BodyPose o, double t) => BodyPose(
        trunk: trunk + (o.trunk - trunk) * t,
        shrug: shrug + (o.shrug - shrug) * t,
        left: left.lerp(o.left, t),
        right: right.lerp(o.right, t),
      );

  /// Las claves sueltas valen para los dos lados; `left:` y `right:`
  /// las sobrescriben para uno solo (zancadas, remo a una mano).
  static BodyPose read(YamlFields f, BodyPose base) {
    final trunk = f.optInteger('trunk', min: -140, max: 140)?.toDouble() ?? base.trunk;
    final shrug = f.optInteger('shrug', min: 0, max: 10)?.toDouble() ?? base.shrug;
    final both = (LimbPose.read(f, base.left), LimbPose.read(f, base.right));
    LimbPose side(String key, LimbPose fallback) {
      final s = f.optChild(key);
      if (s == null) return fallback;
      final pose = LimbPose.read(s, fallback);
      s.done();
      return pose;
    }

    final pose = BodyPose(trunk: trunk, shrug: shrug, left: side('left', both.$1), right: side('right', both.$2));
    f.done();
    return pose;
  }
}

/// Puntos 3D del cuerpo. Ejes: x = izquierda de la persona, y = arriba,
/// z = hacia donde mira. Unidades: metros de una persona de ~1,75 m.
class Skeleton {
  const Skeleton(this.points, {required this.up, required this.front});

  final Map<Joint, Vec3> points;

  /// Dirección pelvis→cuello y hacia dónde mira el pecho.
  final Vec3 up;
  final Vec3 front;

  Vec3 operator [](Joint j) => points[j]!;

  Skeleton shifted(Vec3 d) =>
      Skeleton({for (final e in points.entries) e.key: e.value + d}, up: up, front: front);
}

/// Medidas de los segmentos (m). Proporciones antropométricas habituales
/// para ~1,75 m; solo afectan al dibujo.
abstract final class BodySize {
  static const torso = 0.50;
  static const neckToHead = 0.13;
  static const shoulderHalfWidth = 0.18;
  static const hipHalfWidth = 0.09;
  static const upperArm = 0.29;
  static const forearm = 0.27;
  static const thigh = 0.43;
  static const shin = 0.42;
  static const foot = 0.17;

  /// Medio grosor del tronco: separa el punto de apoyo del eje del cuerpo.
  static const torsoHalfDepth = 0.11;
}

/// Alturas de los apoyos (m).
abstract final class SupportSize {
  static const benchTop = 0.45;
  static const stepTop = 0.20;

  /// Altura de la barra de dominadas (agarre).
  static const pullUpBar = 2.3;
}

const _deg = math.pi / 180;

Vec3 _cross(Vec3 a, Vec3 b) =>
    Vec3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);

Skeleton solvePose(BodyPose p) {
  const up = Vec3(0, 1, 0);
  const fwd = Vec3(0, 0, 1);
  const left = Vec3(1, 0, 0);
  final pitch = p.trunk * _deg;
  // Tronco inclinado hacia delante: su "arriba" se acerca a z y su "frente"
  // a −y (boca abajo). Con pitch negativo, al revés (boca arriba).
  final u = up * math.cos(pitch) + fwd * math.sin(pitch);
  final f = fwd * math.cos(pitch) - up * math.sin(pitch);

  final pelvis = Vec3.zero;
  final neck = pelvis + u * BodySize.torso;
  final pts = <Joint, Vec3>{
    Joint.pelvis: pelvis,
    Joint.neck: neck,
    Joint.head: neck + u * BodySize.neckToHead,
  };

  for (final isLeft in [true, false]) {
    final side = left * (isLeft ? 1 : -1);
    final limb = p.limb(isLeft);

    // Brazo: primero el ángulo de perfil (flexión), luego la separación.
    final phi = limb.shoulderFlex * _deg;
    final alpha = limb.shoulderAbd * _deg;
    final shoulder = neck - u * (0.03 - p.shrug / 100) + side * BodySize.shoulderHalfWidth;
    final sagittal = -u * math.cos(phi) + f * math.sin(phi);
    final arm = (sagittal * math.cos(alpha) + side * math.sin(alpha)).normalized;
    // El codo dobla hacia la palma: perpendicular al brazo, "hacia delante".
    final flexDir = u * math.sin(phi) + f * math.cos(phi);
    // La rotación externa gira esa dirección alrededor del brazo; el signo
    // se ajusta por lado para que +90 lleve el antebrazo hacia arriba.
    final outward = _cross(arm, flexDir) * (isLeft ? -1 : 1);
    final rot = limb.shoulderRot * _deg;
    final palm = (flexDir * math.cos(rot) + outward * math.sin(rot)).normalized;
    final elbow = shoulder + arm * BodySize.upperArm;
    final bend = (180 - limb.elbow) * _deg;
    final forearm = arm * math.cos(bend) + palm * math.sin(bend);
    final hand = elbow + forearm * BodySize.forearm;

    // Pierna: el muslo como el brazo; la rodilla dobla hacia atrás.
    final psi = limb.hipFlex * _deg;
    final beta = limb.hipAbd * _deg;
    final hip = pelvis - u * 0.02 + side * BodySize.hipHalfWidth;
    final thighDir = ((-u * math.cos(psi) + f * math.sin(psi)) * math.cos(beta) + side * math.sin(beta))
        .normalized;
    final back = -(u * math.sin(psi) + f * math.cos(psi));
    final knee = hip + thighDir * BodySize.thigh;
    final kneeBend = (180 - limb.knee) * _deg;
    final shin = thighDir * math.cos(kneeBend) + back * math.sin(kneeBend);
    final ankle = knee + shin * BodySize.shin;
    final shinFront = thighDir * math.sin(kneeBend) - back * math.cos(kneeBend);
    final a = limb.ankle * _deg;
    final footDir = shinFront * math.sin(a) - shin * math.cos(a);
    final toe = ankle + footDir * BodySize.foot;

    pts.addAll(isLeft
        ? {
            Joint.shoulderLeft: shoulder,
            Joint.elbowLeft: elbow,
            Joint.handLeft: hand,
            Joint.hipLeft: hip,
            Joint.kneeLeft: knee,
            Joint.ankleLeft: ankle,
            Joint.toeLeft: toe,
          }
        : {
            Joint.shoulderRight: shoulder,
            Joint.elbowRight: elbow,
            Joint.handRight: hand,
            Joint.hipRight: hip,
            Joint.kneeRight: knee,
            Joint.ankleRight: ankle,
            Joint.toeRight: toe,
          });
  }
  return Skeleton(pts, up: u, front: f);
}

/// Tiempos de la animación (s). Tempo didáctico habitual: bajar controlando
/// el doble de lento que subir, con una pausa breve en cada extremo. Es solo
/// la animación de la guía; no es una prescripción del motor.
/// Fases de la animación (y de la repetición): inicio, concéntrica (vence
/// la carga), giro y excéntrica (cede controlando).
enum FigurePhase {
  start('INICIO'),
  concentric('CONCÉNTRICA'),
  turn('GIRO'),
  eccentric('EXCÉNTRICA');

  const FigurePhase(this.label);
  final String label;

  /// Cuánto trabaja el músculo en esta fase, para iluminarlo (0–1). La
  /// excéntrica también es trabajo (frena la carga); en el inicio, poco.
  double get activation => switch (this) {
        FigurePhase.start => 0.35,
        FigurePhase.concentric => 1,
        FigurePhase.turn => 0.9,
        FigurePhase.eccentric => 0.7,
      };
}

abstract final class FigureTempo {
  static const concentric = 1.0;
  static const eccentric = 2.0;
  static const pauseAtTurn = 0.4;
  static const pauseAtRest = 0.6;
  static const cycle = concentric + eccentric + pauseAtTurn + pauseAtRest;
}

class FigureSpec {
  const FigureSpec({
    required this.support,
    required this.contacts,
    required this.load,
    required this.rest,
    required this.turn,
    required this.concentric,
    this.benchUnder,
  });

  final FigureSupport support;

  /// Banco extra bajo un punto que no se fija (el pie de atrás en la
  /// sentadilla búlgara). Su altura sale de la pose de inicio.
  final FigureContact? benchUnder;
  final Set<FigureContact> contacts;
  final FigureLoad load;
  final BodyPose rest;
  final BodyPose turn;
  final ConcentricPhase concentric;

  /// Lee `figure:`. [concentric] llega de `vision.rep` si el YAML no lo da.
  static FigureSpec read(YamlFields f, {required ConcentricPhase? concentricFromVision,
      required FigureLoad defaultLoad}) {
    final support = f.enumValue('support', FigureSupport.values);
    final contacts = f.enumSet('contact', FigureContact.values);
    final load = f.has('load') ? f.enumValue('load', FigureLoad.values) : defaultLoad;
    final rest = BodyPose.read(f.child('rest'), const BodyPose());
    final turn = BodyPose.read(f.child('turn'), rest);
    final benchUnder = f.has('bench_under') ? f.enumValue('bench_under', FigureContact.values) : null;
    final ownConcentric =
        f.has('concentric') ? f.enumValue('concentric', ConcentricPhase.values) : null;
    final concentric = ownConcentric ?? concentricFromVision;
    if (concentric == null) {
      throw LibraryFormatException('${f.path}.concentric: falta (no hay vision.rep de donde tomarlo)');
    }
    f.done();
    return FigureSpec(
      support: support,
      contacts: contacts,
      load: load,
      rest: rest,
      turn: turn,
      concentric: concentric,
      benchUnder: benchUnder,
    );
  }

  /// Pose mezclada: t = 0 inicio, 1 punto de giro.
  BodyPose poseAt(double t) => rest.lerp(turn, t);

  /// Altura a la que quedan los puntos de contacto. En el banco inclinado
  /// boca abajo (remo con apoyo) los pies siguen en el suelo.
  double get supportTop => switch (support) {
        FigureSupport.floor => 0,
        FigureSupport.step => SupportSize.stepTop,
        FigureSupport.bench => SupportSize.benchTop,
        FigureSupport.inclineBench => rest.trunk > 0 ? 0 : SupportSize.benchTop,
        FigureSupport.pullUpBar => SupportSize.pullUpBar,
      };

  /// Esqueleto en el instante t, apoyado: los puntos de contacto quedan en
  /// el mismo sitio (x, z) y a la altura del apoyo (y).
  Skeleton skeletonAt(double t) {
    final s = solvePose(poseAt(t));
    final pts = [for (final c in contacts) ..._contactPoints(s, c)];
    var cx = 0.0, cz = 0.0, minY = double.infinity;
    for (final p in pts) {
      cx += p.x;
      cz += p.z;
      minY = math.min(minY, p.y);
    }
    cx /= pts.length;
    cz /= pts.length;
    return s.shifted(Vec3(-cx, supportTop - minY, -cz));
  }

  /// Puntos de la superficie del cuerpo que tocan el apoyo.
  static List<Vec3> contactPoints(Skeleton s, FigureContact c) => _contactPoints(s, c);

  static List<Vec3> _contactPoints(Skeleton s, FigureContact c) {
    final down = Vec3(0, -BodySize.torsoHalfDepth, 0);
    Vec3 foot(Joint ankle, Joint toe) {
      final a = s[ankle], t = s[toe];
      // El punto más bajo del pie (talón o punta), con su suela.
      return (a.y - 0.07 < t.y - 0.02) ? a + const Vec3(0, -0.07, 0) : t + const Vec3(0, -0.02, 0);
    }

    return switch (c) {
      FigureContact.pelvis => [s[Joint.pelvis] + down],
      FigureContact.upperBack => [s[Joint.neck] - s.up * 0.12 - s.front * BodySize.torsoHalfDepth],
      FigureContact.back => [(s[Joint.pelvis] + s[Joint.neck]) * 0.5 - s.front * BodySize.torsoHalfDepth],
      FigureContact.chest => [(s[Joint.pelvis] + s[Joint.neck]) * 0.5 + s.front * BodySize.torsoHalfDepth],
      FigureContact.feet => [foot(Joint.ankleLeft, Joint.toeLeft), foot(Joint.ankleRight, Joint.toeRight)],
      FigureContact.footLeft => [foot(Joint.ankleLeft, Joint.toeLeft)],
      FigureContact.footRight => [foot(Joint.ankleRight, Joint.toeRight)],
      FigureContact.hands => [
          s[Joint.handLeft] + const Vec3(0, -0.03, 0),
          s[Joint.handRight] + const Vec3(0, -0.03, 0),
        ],
      FigureContact.handLeft => [s[Joint.handLeft] + const Vec3(0, -0.03, 0)],
      FigureContact.handRight => [s[Joint.handRight] + const Vec3(0, -0.03, 0)],
      FigureContact.kneeLeft => [s[Joint.kneeLeft] + const Vec3(0, -0.05, 0)],
      FigureContact.kneeRight => [s[Joint.kneeRight] + const Vec3(0, -0.05, 0)],
    };
  }

  /// t de la pose (0–1) a los [seconds] de empezar el ciclo, con tempo:
  /// la fase concéntrica es rápida y la excéntrica lenta.
  double tAt(double seconds) {
    final toTurn = concentric == ConcentricPhase.toTurn ? FigureTempo.concentric : FigureTempo.eccentric;
    final toRest = concentric == ConcentricPhase.toTurn ? FigureTempo.eccentric : FigureTempo.concentric;
    var s = seconds % FigureTempo.cycle;
    if (s < FigureTempo.pauseAtRest) return 0;
    s -= FigureTempo.pauseAtRest;
    if (s < toTurn) return _ease(s / toTurn);
    s -= toTurn;
    if (s < FigureTempo.pauseAtTurn) return 1;
    s -= FigureTempo.pauseAtTurn;
    return 1 - _ease(s / toRest);
  }

  /// Fase de la animación en el segundo [seconds] del ciclo, con lo que
  /// lleva de ella (0–1) y su duración, para rotularla.
  ({FigurePhase phase, double progress, double seconds}) phaseAt(double seconds) {
    final toTurn = concentric == ConcentricPhase.toTurn ? FigureTempo.concentric : FigureTempo.eccentric;
    final toRest = concentric == ConcentricPhase.toTurn ? FigureTempo.eccentric : FigureTempo.concentric;
    final away = concentric == ConcentricPhase.toTurn ? FigurePhase.concentric : FigurePhase.eccentric;
    final back = concentric == ConcentricPhase.toTurn ? FigurePhase.eccentric : FigurePhase.concentric;
    var s = seconds % FigureTempo.cycle;
    if (s < FigureTempo.pauseAtRest) {
      return (phase: FigurePhase.start, progress: s / FigureTempo.pauseAtRest, seconds: FigureTempo.pauseAtRest);
    }
    s -= FigureTempo.pauseAtRest;
    if (s < toTurn) return (phase: away, progress: s / toTurn, seconds: toTurn);
    s -= toTurn;
    if (s < FigureTempo.pauseAtTurn) {
      return (phase: FigurePhase.turn, progress: s / FigureTempo.pauseAtTurn, seconds: FigureTempo.pauseAtTurn);
    }
    s -= FigureTempo.pauseAtTurn;
    return (phase: back, progress: s / toRest, seconds: toRest);
  }

  static double _ease(double x) => x < 0.5 ? 4 * x * x * x : 1 - math.pow(-2 * x + 2, 3) / 2;
}
