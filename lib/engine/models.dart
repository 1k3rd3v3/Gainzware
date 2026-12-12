/// Datos de entrada del motor. Son clases inmutables y sin dependencias:
/// la base de datos y la UI las construyen, el motor solo las lee.
library;

enum Muscle {
  chest('Pecho'),
  lats('Dorsales'),
  upperBack('Espalda alta'),
  frontDelts('Deltoide anterior'),
  sideDelts('Deltoide lateral'),
  rearDelts('Deltoide posterior'),
  biceps('Bíceps'),
  triceps('Tríceps'),
  quads('Cuádriceps'),
  hamstrings('Isquiotibiales'),
  glutes('Glúteos'),
  calves('Pantorrillas'),
  abs('Abdomen');

  /// Nombre para mostrar, con mayúscula inicial (norma del español: solo la
  /// primera palabra, "Deltoide lateral").
  const Muscle(this.label);
  final String label;
}

/// Lo mínimo que el motor necesita saber de un ejercicio. La ficha completa
/// (biomecánica, técnica, vista de cámara) vive en la biblioteca.
class ExerciseProfile {
  ExerciseProfile({
    required this.id,
    required this.primary,
    this.secondary = const {},
    required this.isCompound,
  }) {
    if (primary.isEmpty) {
      throw ArgumentError('$id: necesita al menos un músculo principal');
    }
    final overlap = primary.intersection(secondary);
    if (overlap.isNotEmpty) {
      throw ArgumentError('$id: $overlap no puede ser principal y secundario');
    }
  }

  final String id;
  final Set<Muscle> primary;
  final Set<Muscle> secondary;

  /// Multiarticular (press, remo, sentadilla). Solo en estos tiene sentido
  /// estimar 1RM; en aislamiento se usan récords por repeticiones.
  final bool isCompound;
}

/// Una serie registrada.
class WorkSet {
  WorkSet({
    required this.sessionId,
    required this.exerciseId,
    required this.loadKg,
    required this.reps,
    this.rir,
    required this.performedAt,
    this.isWarmup = false,
    this.id,
  }) {
    if (loadKg < 0) {
      throw ArgumentError.value(loadKg, 'loadKg', 'no puede ser negativa');
    }
    if (reps < 0) {
      throw ArgumentError.value(reps, 'reps', 'no puede ser negativo');
    }
    final r = rir;
    if (r != null && (r < 0 || r > 10)) {
      throw ArgumentError.value(r, 'rir', 'debe estar entre 0 y 10');
    }
  }

  final String sessionId;
  final String exerciseId;

  /// Carga tal como la registras. En ejercicios con mancuernas: el peso de
  /// UNA mancuerna (así coincide con lo que tienes en el rack).
  final double loadKg;
  final int reps;

  /// Repeticiones en reserva: cuántas más podrías haber hecho.
  /// `null` = no registrado.
  final int? rir;
  final DateTime performedAt;
  final bool isWarmup;

  /// Id del evento vigente en la base, para corregirlo o borrarlo.
  /// null si la serie no viene de la base (tests, cálculos).
  final String? id;
}

/// Agrupa series por sesión, en orden cronológico.
List<List<WorkSet>> groupBySession(Iterable<WorkSet> sets) {
  final bySession = <String, List<WorkSet>>{};
  for (final s in sets) {
    (bySession[s.sessionId] ??= []).add(s);
  }
  final sessions = bySession.values.toList();
  for (final session in sessions) {
    session.sort((a, b) => a.performedAt.compareTo(b.performedAt));
  }
  sessions.sort((a, b) => a.first.performedAt.compareTo(b.first.performedAt));
  return sessions;
}
