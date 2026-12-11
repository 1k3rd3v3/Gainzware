import 'package:drift/drift.dart';

import '../engine/engine.dart' as engine;
import 'database.dart';

/// Tu plan, en tipos del dominio.
class PlanSettings {
  PlanSettings({
    required this.splitId,
    required this.level,
    required Set<int> weekdays,
    required this.blockStart,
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

  PlanSettings copyWith({
    String? splitId,
    engine.TrainingLevel? level,
    Set<int>? weekdays,
    DateTime? blockStart,
  }) =>
      PlanSettings(
        splitId: splitId ?? this.splitId,
        level: level ?? this.level,
        weekdays: weekdays ?? this.weekdays,
        blockStart: blockStart ?? this.blockStart,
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
    );
  }

  Future<void> save(PlanSettings p) => _db.into(_db.trainingPlan).insertOnConflictUpdate(
        TrainingPlanCompanion.insert(
          id: const Value(1),
          splitId: p.splitId,
          level: p.level.name,
          weekdays: (p.weekdays.toList()..sort()).join(','),
          blockStart: p.blockStart.toUtc(),
        ),
      );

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
