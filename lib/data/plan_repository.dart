import 'package:drift/drift.dart';

import '../engine/engine.dart' as engine;
import '../library/plan_preferences.dart';
import 'database.dart';

/// Tu plan, en tipos del dominio.
class PlanSettings {
  PlanSettings({
    required this.splitId,
    required this.level,
    required Set<int> weekdays,
    required this.blockStart,
    this.preferences = const PlanPreferences(),
  }) : weekdays = Set.unmodifiable(weekdays) {
    if (weekdays.isEmpty || weekdays.any((d) => d < 1 || d > 7)) {
      throw ArgumentError.value(weekdays, 'weekdays', 'días entre 1 (lunes) y 7 (domingo)');
    }
  }

  final String splitId;
  final engine.TrainingLevel level;

  /// 1 = lunes … 7 = domingo.
  final Set<int> weekdays;
  final DateTime blockStart;

  /// Prioridades, minutos, molestias, favoritos y vetados (ADR 0014).
  final PlanPreferences preferences;

  PlanSettings copyWith({
    String? splitId,
    engine.TrainingLevel? level,
    Set<int>? weekdays,
    DateTime? blockStart,
    PlanPreferences? preferences,
  }) =>
      PlanSettings(
        splitId: splitId ?? this.splitId,
        level: level ?? this.level,
        weekdays: weekdays ?? this.weekdays,
        blockStart: blockStart ?? this.blockStart,
        preferences: preferences ?? this.preferences,
      );
}

/// Día del calendario local como texto AAAA-MM-DD.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class PlanRepository {
  PlanRepository(this._db);

  final AppDatabase _db;

  Future<PlanSettings?> load() async {
    final row = await _db.select(_db.trainingPlan).getSingleOrNull();
    if (row == null) return null;
    return PlanSettings(
      splitId: row.splitId,
      level: engine.TrainingLevel.values.byName(row.level),
      weekdays: {
        for (final d in row.weekdays.split(','))
          if (d.isNotEmpty) int.parse(d),
      },
      blockStart: row.blockStart.toLocal(),
      preferences: PlanPreferences(
        priorities: {
          ...engine.defaultPriorities,
          for (final pair in _list(row.priorities))
            if (pair.split(':') case [final m, final p]
                when _has(engine.Muscle.values, m) && _has(engine.MusclePriority.values, p))
              engine.Muscle.values.byName(m): engine.MusclePriority.values.byName(p),
        },
        sessionMinutes: row.sessionMinutes,
        joints: {
          for (final j in _list(row.joints))
            if (_has(JointArea.values, j)) JointArea.values.byName(j),
        },
        favorites: _list(row.favorites).toSet(),
        banned: _list(row.banned).toSet(),
        recovery: _recovery(row.recoveryProfile),
      ),
    );
  }

  Future<void> save(PlanSettings p) {
    final prefs = p.preferences;
    return _db.into(_db.trainingPlan).insertOnConflictUpdate(
          TrainingPlanCompanion.insert(
            id: const Value(1),
            splitId: p.splitId,
            level: p.level.name,
            weekdays: (p.weekdays.toList()..sort()).join(','),
            blockStart: p.blockStart.toUtc(),
            priorities: Value([
              for (final MapEntry(key: m, value: v) in prefs.priorities.entries) '${m.name}:${v.name}',
            ].join(',')),
            sessionMinutes: Value(prefs.sessionMinutes),
            joints: Value(prefs.joints.map((j) => j.name).join(',')),
            favorites: Value((prefs.favorites.toList()..sort()).join(',')),
            banned: Value((prefs.banned.toList()..sort()).join(',')),
            recoveryProfile: Value(switch (prefs.recovery) {
              final r? => '${r.sleepHours},${r.stress},${r.recovery}',
              null => '',
            }),
          ),
        );
  }

  // ── Feedback por músculo ──

  /// Guarda (o corrige) cómo respondió cada músculo a una sesión.
  Future<void> saveFeedback(Iterable<engine.MuscleFeedback> items) => _db.batch((b) {
        for (final f in items) {
          b.insert(
            _db.muscleFeedbackEntries,
            MuscleFeedbackEntriesCompanion.insert(
              sessionId: f.sessionId,
              muscle: f.muscle.name,
              pump: f.pump.index,
              recovery: f.recovery.index,
              performance: f.performance.index,
              recordedAt: f.recordedAt.toUtc(),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });

  /// Feedback desde [since] (o todo), en hora local.
  Future<List<engine.MuscleFeedback>> feedback({DateTime? since, String? sessionId}) async {
    final q = _db.select(_db.muscleFeedbackEntries);
    if (since != null) q.where((f) => f.recordedAt.isBiggerOrEqualValue(since.toUtc()));
    if (sessionId != null) q.where((f) => f.sessionId.equals(sessionId));
    return [
      for (final r in await q.get())
        if (_has(engine.Muscle.values, r.muscle))
          engine.MuscleFeedback(
            sessionId: r.sessionId,
            muscle: engine.Muscle.values.byName(r.muscle),
            pump: engine.Pump.values[r.pump],
            recovery: engine.Recovery.values[r.recovery],
            performance: engine.Performance.values[r.performance],
            recordedAt: r.recordedAt.toLocal(),
          ),
    ];
  }

  Future<engine.Checkin?> checkinFor(DateTime day) async {
    final row = await (_db.select(_db.checkins)..where((c) => c.day.equals(dayKey(day))))
        .getSingleOrNull();
    if (row == null) return null;
    return engine.Checkin(
      sleep: row.sleep,
      energy: row.energy,
      soreness: row.soreness,
      joints: row.joints,
    );
  }

  /// Guarda (o corrige) cómo llegas hoy. Los valores se validan con el
  /// constructor del motor antes de escribir.
  Future<void> saveCheckin(DateTime day, engine.Checkin c) =>
      _db.into(_db.checkins).insertOnConflictUpdate(CheckinsCompanion.insert(
            day: dayKey(day),
            sleep: c.sleep,
            energy: c.energy,
            soreness: c.soreness,
            joints: c.joints,
            recordedAt: DateTime.now().toUtc(),
          ));
}

Iterable<String> _list(String s) => s.split(',').where((x) => x.isNotEmpty);
bool _has(List<Enum> values, String name) => values.any((v) => v.name == name);

engine.RecoveryProfile? _recovery(String s) {
  final p = s.split(',');
  if (p.length != 3) return null;
  final sleep = double.tryParse(p[0]), stress = int.tryParse(p[1]), rec = int.tryParse(p[2]);
  if (sleep == null || stress == null || rec == null) return null;
  return engine.RecoveryProfile(sleepHours: sleep, stress: stress.clamp(1, 5), recovery: rec.clamp(1, 5));
}
