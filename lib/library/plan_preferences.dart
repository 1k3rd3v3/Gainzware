/// Lo que personaliza tu plan más allá de días, nivel y equipo (ADR 0014):
/// prioridad de cada músculo, minutos por sesión, molestias articulares,
/// favoritos y vetados. Vive en la base cifrada, nunca en el repo.
library;

import '../engine/engine.dart' as engine;
import 'exercise.dart';

/// Zonas que pueden molestar. Cada una se reconoce en la ficha del ejercicio
/// por sus articulaciones (`joint_actions`) o su patrón de movimiento.
enum JointArea {
  shoulder('Hombro'),
  elbow('Codo'),
  lowBack('Zona lumbar'),
  hip('Cadera'),
  knee('Rodilla'),
  ankle('Tobillo');

  const JointArea(this.label);
  final String label;
}

extension JointStress on Exercise {
  /// ¿Este ejercicio carga [area]? Sale de los datos de la ficha: no hay
  /// listas de ejercicios escritas a mano.
  bool stresses(JointArea area) {
    bool joint(List<String> words) =>
        jointActions.any((a) => words.any((w) => a.joint.toLowerCase().contains(w)));
    return switch (area) {
      JointArea.shoulder => joint(['hombro', 'escápula']),
      JointArea.elbow => joint(['codo']),
      // La bisagra y la flexión de tronco cargan la zona lumbar.
      JointArea.lowBack =>
        pattern == MovementPattern.hinge || pattern == MovementPattern.spinalFlexion || joint(['columna']),
      JointArea.hip => joint(['cadera']),
      JointArea.knee => joint(['rodilla']),
      JointArea.ankle => joint(['tobillo']),
    };
  }

  Set<JointArea> stressedOf(Set<JointArea> areas) => {for (final a in areas) if (stresses(a)) a};
}

/// Minutos por sesión por defecto.
const int defaultPlanMinutes = 60;

class PlanPreferences {
  const PlanPreferences({
    this.priorities = engine.defaultPriorities,
    this.sessionMinutes = defaultPlanMinutes,
    this.joints = const {},
    this.favorites = const {},
    this.banned = const {},
    this.recovery,
  });

  /// Sin personalizar y sin límite de tiempo: lo que hacía el generador
  /// antes del ADR 0014.
  static const none = PlanPreferences(sessionMinutes: null);

  final Map<engine.Muscle, engine.MusclePriority> priorities;

  /// Minutos disponibles por sesión; null = sin límite. Por defecto 60:
  /// sin límite, un plan con todo en Crecer pasa de hora y media.
  final int? sessionMinutes;

  /// Zonas con molestias: se evitan los ejercicios que las cargan si hay
  /// sustituto, y si no, se dejan con más margen (RIR +1).
  final Set<JointArea> joints;

  /// Ids de ejercicios que prefieres: se eligen antes que otros parecidos.
  final Set<String> favorites;

  /// Ids de ejercicios que nunca quieres en el plan.
  final Set<String> banned;

  /// Sueño, estrés y recuperación para tu volumen óptimo; null = sin
  /// responder (se usa el rango del nivel).
  final engine.RecoveryProfile? recovery;

  engine.MusclePriority priorityOf(engine.Muscle m) =>
      priorities[m] ?? engine.defaultPriorities[m]!;

  PlanPreferences copyWith({
    Map<engine.Muscle, engine.MusclePriority>? priorities,
    int? Function()? sessionMinutes,
    Set<JointArea>? joints,
    Set<String>? favorites,
    Set<String>? banned,
    engine.RecoveryProfile? recovery,
  }) =>
      PlanPreferences(
        priorities: priorities ?? this.priorities,
        sessionMinutes: sessionMinutes == null ? this.sessionMinutes : sessionMinutes(),
        joints: joints ?? this.joints,
        favorites: favorites ?? this.favorites,
        banned: banned ?? this.banned,
        recovery: recovery ?? this.recovery,
      );
}
