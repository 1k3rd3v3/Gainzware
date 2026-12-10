/// Ficha de un ejercicio, leída desde `assets/exercises/<id>.yaml`.
/// Formato documentado en docs/biblioteca-ejercicios.md.
///
/// Dart puro: la visión y el motor consumen estas fichas, así que agregar un
/// ejercicio es escribir datos, no código.
library;

import '../engine/engine.dart' as engine;

class LibraryFormatException implements Exception {
  const LibraryFormatException(this.message);

  final String message;

  @override
  String toString() => 'LibraryFormatException: $message';
}

enum Equipment { dumbbells, flatBench, inclineBench, step }

/// Cómo se carga el ejercicio, para saber qué pesos son posibles.
enum Loading {
  /// Una mancuerna en cada mano (2–11 kg cada una en casa).
  pair,

  /// Una sola mancuerna con todos los discos (2–20 kg en casa).
  single,

  /// Solo peso corporal: se progresa con repeticiones y variantes.
  bodyweight,
}

enum MovementPattern {
  horizontalPush,
  verticalPush,
  horizontalPull,
  squat,
  hinge,
  lunge,
  hipExtension,
  elbowFlexion,
  elbowExtension,
  shoulderAbduction,
  shoulderHorizontalAbduction,
  shoulderHorizontalAdduction,
  shoulderExtension,
  plantarFlexion,
  spinalFlexion,
}

enum CameraView { lateral, frontal }

/// Ángulos que la visión puede medir con los puntos del cuerpo que detecta
/// el modelo de pose (hombros, codos, muñecas, caderas, rodillas, tobillos).
/// La columna NO tiene puntos propios: la flexión lumbar no se puede medir.
enum JointAngle {
  elbow('hombro–codo–muñeca'),
  shoulderFlexion('brazo respecto al tronco, de perfil'),
  shoulderAbduction('brazo respecto al tronco, de frente'),
  hip('hombro–cadera–rodilla'),
  knee('cadera–rodilla–tobillo'),
  trunkLean('inclinación del tronco respecto a la vertical');

  const JointAngle(this.landmarks);
  final String landmarks;
}

/// Momento de la repetición en que se evalúa un fallo.
enum FaultPhase {
  /// En el punto de giro (abajo en un press, arriba en un curl).
  turn,

  /// En la posición de inicio y fin.
  rest,

  /// En cualquier momento de la repetición.
  whole,
}

enum Comparison { above, below }

class Citation {
  const Citation(this.text, {required this.verified});

  final String text;
  final bool verified;
}

class JointAction {
  const JointAction(this.joint, this.action);

  final String joint;
  final String action;
}

class TechniqueFault {
  const TechniqueFault({
    required this.id,
    required this.description,
    required this.risk,
    required this.correction,
  });

  final String id;
  final String description;
  final String risk;
  final String correction;
}

class Technique {
  const Technique({
    required this.setup,
    required this.execution,
    required this.cues,
    required this.faults,
  });

  final List<String> setup;
  final List<String> execution;
  final List<String> cues;
  final List<TechniqueFault> faults;
}

/// En qué tramo de la repetición se vence la carga (fase concéntrica).
enum ConcentricPhase {
  /// Del inicio al punto de giro: curl, remo, elevación lateral.
  toTurn,

  /// Del punto de giro de vuelta al inicio: press, sentadilla, peso muerto.
  toRest,
}

/// Una repetición = el ángulo sale de [restDeg], llega a [turnDeg] y vuelve.
/// Sirve para cualquier dirección: en el press el codo se cierra al bajar;
/// en el curl también, pero al subir.
class RepSignal {
  const RepSignal({
    required this.angle,
    required this.restDeg,
    required this.turnDeg,
    required this.concentric,
  });

  final JointAngle angle;
  final int restDeg;
  final int turnDeg;
  final ConcentricPhase concentric;
}

class VisionFault {
  const VisionFault({
    required this.id,
    required this.phase,
    required this.angle,
    required this.when,
    required this.deg,
    required this.message,
  });

  /// Coincide con un `TechniqueFault.id`: de ahí sale la corrección.
  final String id;
  final FaultPhase phase;
  final JointAngle angle;
  final Comparison when;
  final int deg;
  final String message;
}

class VisionSpec {
  const VisionSpec({
    required this.view,
    required this.rep,
    required this.faults,
    required this.provisional,
  });

  final CameraView view;
  final RepSignal rep;
  final List<VisionFault> faults;

  /// `true` mientras los umbrales no se hayan calibrado con videos propios
  /// anotados a mano (criterio de éxito de CLAUDE.md).
  final bool provisional;
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.aliases,
    required this.equipment,
    required this.loading,
    required this.pattern,
    required this.compound,
    required this.unilateral,
    required this.primary,
    required this.secondary,
    required this.jointActions,
    required this.resistanceProfile,
    required this.repMin,
    required this.repMax,
    required this.targetRir,
    required this.technique,
    required this.vision,
    required this.harder,
    required this.easier,
    required this.sources,
    required this.evidenceNote,
  });

  final String id;
  final String name;
  final List<String> aliases;
  final Set<Equipment> equipment;
  final Loading loading;
  final MovementPattern pattern;
  final bool compound;
  final bool unilateral;
  final Set<engine.Muscle> primary;
  final Set<engine.Muscle> secondary;
  final List<JointAction> jointActions;

  /// Dónde es más difícil el ejercicio a lo largo del recorrido.
  final String resistanceProfile;
  final int repMin;
  final int repMax;
  final int targetRir;
  final Technique technique;

  /// `null` = la visión todavía no soporta este ejercicio.
  final VisionSpec? vision;
  final List<String> harder;
  final List<String> easier;
  final List<Citation> sources;
  final String evidenceNote;

  bool availableWith(Set<Equipment> owned) => owned.containsAll(equipment);

  engine.ExerciseProfile toProfile() => engine.ExerciseProfile(
        id: id,
        primary: primary,
        secondary: secondary,
        isCompound: compound,
      );

  engine.Prescription prescription({int sets = 3}) => engine.Prescription(
        exerciseId: id,
        repMin: repMin,
        repMax: repMax,
        targetRir: targetRir,
        sets: sets,
      );

  /// Pesos posibles para este ejercicio con tus mancuernas ajustables.
  engine.LoadLadder ladder({
    required double handleKg,
    required Map<double, int> plates,
  }) =>
      switch (loading) {
        Loading.pair => engine.LoadLadder.fromAdjustableDumbbells(
            handleKg: handleKg, plates: plates, dumbbells: 2),
        Loading.single => engine.LoadLadder.fromAdjustableDumbbells(
            handleKg: handleKg, plates: plates, dumbbells: 1),
        Loading.bodyweight => engine.LoadLadder(const [0]),
      };

  /// Lee y valida una ficha. Cualquier error (clave desconocida, valor
  /// inválido, referencia rota) lanza [LibraryFormatException] indicando
  /// exactamente dónde está.
  factory Exercise.fromMap(Object? data, {required String source}) {
    final f = _Fields(data, source);
    final id = f.string('id');
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(id)) {
      throw LibraryFormatException('$source.id: "$id" debe ser snake_case');
    }

    final muscles = f.child('muscles');
    final primary = muscles.enumSet('primary', engine.Muscle.values);
    final secondary = muscles.enumSet('secondary', engine.Muscle.values, optional: true);
    muscles.done();
    if (primary.isEmpty) {
      throw LibraryFormatException('$source.muscles.primary: no puede estar vacío');
    }
    if (primary.intersection(secondary).isNotEmpty) {
      throw LibraryFormatException(
          '$source.muscles: ${primary.intersection(secondary)} está en primary y secondary');
    }

    final bio = f.child('biomechanics');
    final jointActions = [
      for (final (i, item) in bio.list('joint_actions').indexed)
        () {
          final j = _Fields(item, '$source.biomechanics.joint_actions[$i]');
          final action = JointAction(j.string('joint'), j.string('action'));
          j.done();
          return action;
        }(),
    ];
    final resistanceProfile = bio.string('resistance_profile');
    bio.done();

    final rx = f.child('prescription');
    final reps = rx.list('rep_range');
    if (reps.length != 2 || reps.any((r) => r is! int)) {
      throw LibraryFormatException('$source.prescription.rep_range: usa [min, max]');
    }
    final repMin = reps[0] as int;
    final repMax = reps[1] as int;
    final targetRir = rx.integer('target_rir');
    rx.done();
    try {
      engine.Prescription(
          exerciseId: id, repMin: repMin, repMax: repMax, targetRir: targetRir, sets: 1);
    } on ArgumentError catch (e) {
      throw LibraryFormatException('$source.prescription: ${e.message}');
    }

    final tech = f.child('technique');
    final faults = [
      for (final (i, item) in tech.list('common_faults').indexed)
        () {
          final t = _Fields(item, '$source.technique.common_faults[$i]');
          final fault = TechniqueFault(
            id: t.string('id'),
            description: t.string('description'),
            risk: t.string('risk'),
            correction: t.string('correction'),
          );
          t.done();
          return fault;
        }(),
    ];
    final technique = Technique(
      setup: tech.strings('setup'),
      execution: tech.strings('execution'),
      cues: tech.strings('cues'),
      faults: faults,
    );
    tech.done();
    final faultIds = {for (final t in faults) t.id};
    if (faultIds.length != faults.length) {
      throw LibraryFormatException('$source.technique.common_faults: ids repetidos');
    }

    final visionFields = f.optChild('vision');
    VisionSpec? vision;
    if (visionFields != null) {
      final v = visionFields;
      final r = v.child('rep');
      final rep = RepSignal(
        angle: r.enumValue('angle', JointAngle.values),
        restDeg: r.degrees('rest_deg'),
        turnDeg: r.degrees('turn_deg'),
        concentric: r.enumValue('concentric', ConcentricPhase.values),
      );
      r.done();
      if ((rep.restDeg - rep.turnDeg).abs() < 20) {
        throw LibraryFormatException(
            '${v.path}.rep: rest_deg y turn_deg deben separarse al menos 20°');
      }
      final visionFaults = [
        for (final (i, item) in v.list('faults', optional: true).indexed)
          () {
            final vf = _Fields(item, '${v.path}.faults[$i]');
            final fault = VisionFault(
              id: vf.string('id'),
              phase: vf.enumValue('phase', FaultPhase.values),
              angle: vf.enumValue('angle', JointAngle.values),
              when: vf.enumValue('when', Comparison.values),
              deg: vf.degrees('deg'),
              message: vf.string('message'),
            );
            vf.done();
            if (!faultIds.contains(fault.id)) {
              throw LibraryFormatException(
                  '${vf.path}.id: "${fault.id}" no existe en technique.common_faults');
            }
            return fault;
          }(),
      ];
      vision = VisionSpec(
        view: v.enumValue('camera_view', CameraView.values),
        rep: rep,
        faults: visionFaults,
        provisional: v.boolean('thresholds_provisional'),
      );
      v.done();
    }

    final sources = [
      for (final (i, item) in f.list('sources', optional: true).indexed)
        () {
          final s = _Fields(item, '$source.sources[$i]');
          final citation = Citation(s.string('citation'), verified: s.boolean('verified'));
          s.done();
          return citation;
        }(),
    ];

    final exercise = Exercise(
      id: id,
      name: f.string('name'),
      aliases: f.strings('aliases', optional: true),
      equipment: f.enumSet('equipment', Equipment.values, optional: true),
      loading: f.enumValue('loading', Loading.values),
      pattern: f.enumValue('pattern', MovementPattern.values),
      compound: f.boolean('compound'),
      unilateral: f.boolean('unilateral'),
      primary: primary,
      secondary: secondary,
      jointActions: jointActions,
      resistanceProfile: resistanceProfile,
      repMin: repMin,
      repMax: repMax,
      targetRir: targetRir,
      technique: technique,
      vision: vision,
      harder: f.strings('harder', optional: true),
      easier: f.strings('easier', optional: true),
      sources: sources,
      evidenceNote: f.string('evidence_note'),
    );
    f.done();
    return exercise;
  }
}

/// Lector estricto: además de validar tipos, al final ([done]) rechaza
/// claves que nadie leyó. Así un error de escritura como `rep_rnage` no se
/// ignora en silencio.
class _Fields {
  _Fields(Object? value, this.path) : _map = _asMap(value, path);

  final Map<String, Object?> _map;
  final String path;
  final _read = <String>{};

  static Map<String, Object?> _asMap(Object? value, String path) {
    if (value is Map) return value.map((k, v) => MapEntry(k.toString(), v));
    throw LibraryFormatException('$path: se esperaba un objeto');
  }

  Object? _get(String key) {
    _read.add(key);
    return _map[key];
  }

  Never _fail(String key, String expected) =>
      throw LibraryFormatException('$path.$key: $expected');

  String string(String key) {
    final v = _get(key);
    if (v is String && v.trim().isNotEmpty) return v.trim();
    _fail(key, 'se esperaba texto no vacío');
  }

  int integer(String key) {
    final v = _get(key);
    if (v is int) return v;
    _fail(key, 'se esperaba un número entero');
  }

  int degrees(String key) {
    final v = integer(key);
    if (v < 0 || v > 180) _fail(key, 'los grados deben estar entre 0 y 180');
    return v;
  }

  bool boolean(String key) {
    final v = _get(key);
    if (v is bool) return v;
    _fail(key, 'se esperaba true o false');
  }

  List<Object?> list(String key, {bool optional = false}) {
    final v = _get(key);
    if (v == null && optional) return const [];
    if (v is List) return v;
    _fail(key, 'se esperaba una lista');
  }

  List<String> strings(String key, {bool optional = false}) {
    final items = list(key, optional: optional);
    if (!optional && items.isEmpty) _fail(key, 'la lista no puede estar vacía');
    return [
      for (final item in items)
        if (item is String && item.trim().isNotEmpty)
          item.trim()
        else
          _fail(key, 'cada elemento debe ser texto no vacío'),
    ];
  }

  T enumValue<T extends Enum>(String key, List<T> values) =>
      _byName(values, string(key), '$path.$key');

  Set<T> enumSet<T extends Enum>(String key, List<T> values, {bool optional = false}) {
    final names = strings(key, optional: optional);
    final set = {for (final n in names) _byName(values, n, '$path.$key')};
    if (set.length != names.length) _fail(key, 'valores repetidos');
    return set;
  }

  _Fields child(String key) => _Fields(_get(key), '$path.$key');

  _Fields? optChild(String key) {
    final v = _get(key);
    return v == null ? null : _Fields(v, '$path.$key');
  }

  void done() {
    final unknown = _map.keys.toSet().difference(_read);
    if (unknown.isNotEmpty) {
      throw LibraryFormatException(
          '$path: claves desconocidas $unknown (¿error de escritura?)');
    }
  }
}

T _byName<T extends Enum>(List<T> values, String name, String path) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw LibraryFormatException(
      '$path: "$name" no es válido; opciones: ${values.map((v) => v.name).join(', ')}');
}
