/// Puente entre la base de datos y el motor: guarda lo que registras y
/// entrega al motor sus propios modelos (`WorkSet`, `WeightEntry`...).
/// Todas las fechas se guardan en UTC y se devuelven en hora local.
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../engine/engine.dart' as engine;
import 'database.dart';

class TrainingRepository {
  TrainingRepository(
    this._db, {
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  });

  final AppDatabase _db;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<String> startSession({DateTime? at}) async {
    final id = _uuid.v4();
    await _db.into(_db.sessions).insert(
          SessionsCompanion.insert(id: id, startedAt: (at ?? _clock()).toUtc()),
        );
    return id;
  }

  /// La sesión más reciente, si empezó hace menos de [within]: así, cerrar y
  /// abrir la app a mitad del entrenamiento continúa la misma sesión.
  Future<String?> recentSessionId({
    Duration within = const Duration(hours: 4),
  }) async {
    final row = await (_db.select(_db.sessions)
          ..orderBy([(s) => OrderingTerm.desc(s.startedAt)])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) return null;
    return _clock().toUtc().difference(row.startedAt) <= within ? row.id : null;
  }

  /// Guarda una serie. Cuando este Future termina, la serie ya está en disco:
  /// la UI solo debe mostrarla como guardada después de eso.
  Future<String> logSet({
    required String sessionId,
    required String exerciseId,
    required double loadKg,
    required int reps,
    int? rir,
    bool isWarmup = false,
    DateTime? performedAt,
  }) async {
    final at = performedAt ?? _clock();
    // Mismas reglas de validez que el motor, antes de tocar el disco.
    engine.WorkSet(
      sessionId: sessionId,
      exerciseId: exerciseId,
      loadKg: loadKg,
      reps: reps,
      rir: rir,
      performedAt: at,
      isWarmup: isWarmup,
    );
    final id = _uuid.v4();
    await _db.into(_db.setEvents).insert(
          SetEventsCompanion.insert(
            id: id,
            sessionId: sessionId,
            exerciseId: exerciseId,
            loadKg: loadKg,
            reps: reps,
            rir: Value(rir),
            isWarmup: Value(isWarmup),
            performedAt: at.toUtc(),
            recordedAt: _clock().toUtc(),
          ),
        );
    return id;
  }

  /// Corrige una serie agregando una versión nueva; la original se conserva
  /// como historial. Solo se puede corregir la versión más reciente.
  Future<String> correctSet(
    String setId, {
    required double loadKg,
    required int reps,
    int? rir,
    bool isWarmup = false,
  }) {
    return _db.transaction(() async {
      final target = await _requireActive(setId);
      engine.WorkSet(
        sessionId: target.sessionId,
        exerciseId: target.exerciseId,
        loadKg: loadKg,
        reps: reps,
        rir: rir,
        performedAt: target.performedAt,
        isWarmup: isWarmup,
      );
      final id = _uuid.v4();
      await _db.into(_db.setEvents).insert(
            SetEventsCompanion.insert(
              id: id,
              sessionId: target.sessionId,
              exerciseId: target.exerciseId,
              loadKg: loadKg,
              reps: reps,
              rir: Value(rir),
              isWarmup: Value(isWarmup),
              performedAt: target.performedAt,
              recordedAt: _clock().toUtc(),
              supersedes: Value(setId),
            ),
          );
      return id;
    });
  }

  /// Borra una serie agregando un evento de borrado (la original queda en
  /// el historial).
  Future<void> deleteSet(String setId) {
    return _db.transaction(() async {
      final target = await _requireActive(setId);
      await _db.into(_db.setEvents).insert(
            target
                .toCompanion(false)
                .copyWith(
                  id: Value(_uuid.v4()),
                  recordedAt: Value(_clock().toUtc()),
                  supersedes: Value(setId),
                  isDeletion: const Value(true),
                ),
          );
    });
  }

  /// Series vigentes (sin las reemplazadas ni las borradas), en orden
  /// cronológico.
  Future<List<engine.WorkSet>> activeSets({
    String? exerciseId,
    DateTime? since,
  }) async {
    final later = _db.alias(_db.setEvents, 'later');
    final query = _db.select(_db.setEvents)
      ..where((e) {
        var condition = e.isDeletion.equals(false) &
            notExistsQuery(
              _db.select(later)..where((l) => l.supersedes.equalsExp(e.id)),
            );
        if (exerciseId != null) {
          condition = condition & e.exerciseId.equals(exerciseId);
        }
        if (since != null) {
          condition = condition & e.performedAt.isBiggerOrEqualValue(since.toUtc());
        }
        return condition;
      })
      ..orderBy([(e) => OrderingTerm.asc(e.performedAt)]);

    final rows = await query.get();
    return [
      for (final r in rows)
        engine.WorkSet(
          sessionId: r.sessionId,
          exerciseId: r.exerciseId,
          loadKg: r.loadKg,
          reps: r.reps,
          rir: r.rir,
          performedAt: r.performedAt.toLocal(),
          isWarmup: r.isWarmup,
          id: r.id,
        ),
    ];
  }

  /// Cuántos eventos hay en total (vigentes + historial). Útil para auditar.
  Future<int> setEventCount() async {
    final count = _db.setEvents.id.count();
    final row = await (_db.selectOnly(_db.setEvents)..addColumns([count])).getSingle();
    return row.read(count)!;
  }

  Future<SetEventRow> _requireActive(String id) async {
    final row = await (_db.select(_db.setEvents)..where((e) => e.id.equals(id)))
        .getSingleOrNull();
    if (row == null) throw ArgumentError('No existe la serie $id');
    if (row.isDeletion) throw StateError('$id es un evento de borrado');
    final successor = await (_db.select(_db.setEvents)
          ..where((e) => e.supersedes.equals(id)))
        .getSingleOrNull();
    if (successor != null) {
      throw StateError(
        'La serie $id ya fue corregida o borrada; usa la versión más reciente '
        '(${successor.id}).',
      );
    }
    return row;
  }
}

class BodyRepository {
  BodyRepository(this._db, {this._uuid = const Uuid()});

  final AppDatabase _db;
  final Uuid _uuid;

  /// Si llega un [externalId] ya guardado (Health Connect sincronizando de
  /// nuevo), se ignora: repetir la sincronización no duplica pesajes.
  Future<void> addWeight({
    required double kg,
    required DateTime measuredAt,
    WeightSource source = WeightSource.manual,
    String? externalId,
  }) async {
    engine.WeightEntry(date: measuredAt, kg: kg);
    await _db.into(_db.weightEntries).insert(
          WeightEntriesCompanion.insert(
            id: _uuid.v4(),
            measuredAt: measuredAt.toUtc(),
            kg: kg,
            source: source,
            externalId: Value(externalId),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<List<engine.WeightEntry>> weights({DateTime? since}) async {
    final query = _db.select(_db.weightEntries)
      ..orderBy([(w) => OrderingTerm.asc(w.measuredAt)]);
    if (since != null) {
      query.where((w) => w.measuredAt.isBiggerOrEqualValue(since.toUtc()));
    }
    return [
      for (final r in await query.get())
        engine.WeightEntry(date: r.measuredAt.toLocal(), kg: r.kg),
    ];
  }

  Future<void> addIntake({
    required String label,
    required double kcal,
    required double proteinG,
    required DateTime eatenAt,
  }) async {
    engine.IntakeDay(date: eatenAt, kcal: kcal, proteinG: proteinG);
    await _db.into(_db.intakeEntries).insert(
          IntakeEntriesCompanion.insert(
            id: _uuid.v4(),
            eatenAt: eatenAt.toUtc(),
            label: label,
            kcal: kcal,
            proteinG: proteinG,
          ),
        );
  }

  /// Comidas que registras a menudo: las más frecuentes de los últimos
  /// [days] días, con los valores de la última vez (para repetirlas de un toque).
  Future<List<FoodEntry>> frequentFoods({int days = 30, int limit = 8, DateTime? now}) async {
    final since = (now ?? DateTime.now()).subtract(Duration(days: days)).toUtc();
    final rows = await (_db.select(_db.intakeEntries)
          ..where((i) => i.eatenAt.isBiggerOrEqualValue(since))
          ..orderBy([(i) => OrderingTerm.asc(i.eatenAt)]))
        .get();
    final byLabel = <String, (int, IntakeRow)>{};
    for (final r in rows) {
      final key = r.label.trim().toLowerCase();
      byLabel[key] = ((byLabel[key]?.$1 ?? 0) + 1, r);
    }
    final sorted = byLabel.values.toList()..sort((a, b) => b.$1.compareTo(a.$1));
    return [
      for (final (count, r) in sorted.take(limit))
        FoodEntry(label: r.label, kcal: r.kcal, proteinG: r.proteinG, eatenAt: r.eatenAt.toLocal(), timesLogged: count),
    ];
  }

  /// Comidas de un día concreto (p. ej. "repetir lo de ayer").
  Future<List<FoodEntry>> foodsOn(DateTime day) async {
    final from = DateTime(day.year, day.month, day.day);
    final to = DateTime(day.year, day.month, day.day + 1);
    final rows = await (_db.select(_db.intakeEntries)
          ..where((i) => i.eatenAt.isBiggerOrEqualValue(from.toUtc()) & i.eatenAt.isSmallerThanValue(to.toUtc()))
          ..orderBy([(i) => OrderingTerm.asc(i.eatenAt)]))
        .get();
    return [
      for (final r in rows)
        FoodEntry(label: r.label, kcal: r.kcal, proteinG: r.proteinG, eatenAt: r.eatenAt.toLocal(), timesLogged: 1),
    ];
  }

  /// Una entrada por comida; el motor las suma por día.
  Future<List<engine.IntakeDay>> intake({DateTime? since}) async {
    final query = _db.select(_db.intakeEntries)
      ..orderBy([(i) => OrderingTerm.asc(i.eatenAt)]);
    if (since != null) {
      query.where((i) => i.eatenAt.isBiggerOrEqualValue(since.toUtc()));
    }
    return [
      for (final r in await query.get())
        engine.IntakeDay(date: r.eatenAt.toLocal(), kcal: r.kcal, proteinG: r.proteinG),
    ];
  }
}

/// Una comida registrada, con su nombre (para repetirla).
class FoodEntry {
  const FoodEntry({
    required this.label,
    required this.kcal,
    required this.proteinG,
    required this.eatenAt,
    required this.timesLogged,
  });

  final String label;
  final double kcal;
  final double proteinG;
  final DateTime eatenAt;
  final int timesLogged;
}
