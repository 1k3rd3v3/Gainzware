/// Divisiones de entrenamiento (full body, torso/pierna, PPL…), leídas desde
/// `assets/splits/<id>.yaml`. Formato documentado en docs/planificacion.md.
///
/// Igual que los ejercicios: son datos, no código. El generador
/// (planner.dart) las adapta a tu equipo y a tu nivel.
library;

import 'package:yaml/yaml.dart';

import 'exercise.dart';
import 'exercise_library.dart';
import 'yaml_fields.dart';

class SplitSlot {
  const SplitSlot(this.exerciseId, this.sets);
  final String exerciseId;
  final int sets;
}

class SplitDay {
  const SplitDay(this.name, this.slots);
  final String name;
  final List<SplitSlot> slots;
}

class TrainingSplit {
  const TrainingSplit({
    required this.id,
    required this.name,
    required this.summary,
    required this.minSessions,
    required this.maxSessions,
    required this.sessionMinutes,
    required this.bestFor,
    required this.pros,
    required this.cons,
    required this.days,
    required this.evidenceNote,
    required this.sources,
  });

  final String id;
  final String name;
  final String summary;

  /// Sesiones por semana para las que está pensada.
  final int minSessions;
  final int maxSessions;
  final String sessionMinutes;
  final String bestFor;
  final List<String> pros;
  final List<String> cons;
  final List<SplitDay> days;
  final String evidenceNote;
  final List<Citation> sources;

  bool fits(int sessionsPerWeek) =>
      sessionsPerWeek >= minSessions && sessionsPerWeek <= maxSessions;

  String get sessionsLabel => minSessions == maxSessions
      ? '$minSessions días por semana'
      : '$minSessions–$maxSessions días por semana';

  factory TrainingSplit.fromMap(Object? data, {required String source}) {
    final f = YamlFields(data, source);
    final id = f.string('id');
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(id)) {
      throw LibraryFormatException('$source.id: "$id" debe ser snake_case');
    }
    final sessions = f.child('sessions_per_week');
    final minS = sessions.integer('min');
    final maxS = sessions.integer('max');
    sessions.done();
    if (minS < 1 || maxS > 7 || maxS < minS) {
      throw LibraryFormatException('$source.sessions_per_week: rango inválido $minS–$maxS');
    }
    final days = <SplitDay>[
      for (final (i, item) in f.list('days').indexed)
        () {
          final d = YamlFields(item, '$source.days[$i]');
          final slots = <SplitSlot>[
            for (final (j, s) in d.list('slots').indexed)
              () {
                final sf = YamlFields(s, '${d.path}.slots[$j]');
                final sets = sf.integer('sets');
                if (sets < 1 || sets > 8) {
                  throw LibraryFormatException('${sf.path}.sets: debe estar entre 1 y 8');
                }
                final slot = SplitSlot(sf.string('exercise'), sets);
                sf.done();
                return slot;
              }(),
          ];
          if (slots.isEmpty) throw LibraryFormatException('${d.path}.slots: vacío');
          final day = SplitDay(d.string('name'), slots);
          d.done();
          return day;
        }(),
    ];
    if (days.isEmpty) throw LibraryFormatException('$source.days: vacío');
    final split = TrainingSplit(
      id: id,
      name: f.string('name'),
      summary: f.string('summary'),
      minSessions: minS,
      maxSessions: maxS,
      sessionMinutes: f.string('session_minutes'),
      bestFor: f.string('best_for'),
      pros: f.strings('pros'),
      cons: f.strings('cons'),
      days: days,
      evidenceNote: f.string('evidence_note'),
      sources: [
        for (final (i, item) in f.list('sources', optional: true).indexed)
          () {
            final s = YamlFields(item, '$source.sources[$i]');
            final c = Citation(s.string('citation'), verified: s.boolean('verified'));
            s.done();
            return c;
          }(),
      ],
    );
    f.done();
    return split;
  }

  static TrainingSplit parseYaml(String text, {required String source}) {
    final Object? data;
    try {
      data = loadYaml(text, sourceUrl: Uri.file(source));
    } on YamlException catch (e) {
      throw LibraryFormatException('$source: YAML inválido: ${e.message}');
    }
    return TrainingSplit.fromMap(data, source: source);
  }
}

/// Todas las divisiones, validadas contra la biblioteca de ejercicios.
class SplitCatalog {
  SplitCatalog(Iterable<TrainingSplit> splits, ExerciseLibrary library)
      : byId = _index(splits, library);

  final Map<String, TrainingSplit> byId;

  Iterable<TrainingSplit> get all => byId.values;

  static Map<String, TrainingSplit> _index(
      Iterable<TrainingSplit> splits, ExerciseLibrary library) {
    final byId = <String, TrainingSplit>{};
    // Ordenadas de menos a más días por semana, para mostrarlas así.
    final sorted = [...splits]..sort((a, b) => a.minSessions != b.minSessions
        ? a.minSessions.compareTo(b.minSessions)
        : a.id.compareTo(b.id));
    for (final s in sorted) {
      if (byId.containsKey(s.id)) throw LibraryFormatException('división repetida: ${s.id}');
      for (final d in s.days) {
        final seen = <String>{};
        for (final slot in d.slots) {
          if (!library.byId.containsKey(slot.exerciseId)) {
            throw LibraryFormatException(
                '${s.id} / ${d.name}: el ejercicio "${slot.exerciseId}" no existe');
          }
          if (!seen.add(slot.exerciseId)) {
            throw LibraryFormatException(
                '${s.id} / ${d.name}: "${slot.exerciseId}" está repetido en el mismo día');
          }
        }
      }
      byId[s.id] = s;
    }
    return Map.unmodifiable(byId);
  }

  /// Divisiones pensadas para [sessionsPerWeek], en orden del catálogo.
  List<TrainingSplit> fitting(int sessionsPerWeek) =>
      [for (final s in all) if (s.fits(sessionsPerWeek)) s];
}
