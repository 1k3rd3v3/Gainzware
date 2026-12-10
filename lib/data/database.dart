/// Esquema de la base de datos local. Tras cambiar una tabla:
/// `dart run build_runner build` y subir [AppDatabase.schemaVersion] con su
/// migración.
library;

// Drift declara restricciones CHECK usando la columna dentro de su propio
// getter (p. ej. `reps.isBiggerOrEqualValue(0)`); el lint lo confunde con
// recursión infinita, pero drift_dev solo analiza el código, no lo ejecuta.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

part 'database.g.dart';

@DataClassName('SessionRow')
class Sessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Series como eventos que solo se agregan, nunca se editan ni se borran.
/// - Corrección: evento nuevo con `supersedes` = la versión que reemplaza.
/// - Borrado: evento con `isDeletion` = true que reemplaza a la versión.
/// Una serie está activa si no es un borrado y nadie la reemplaza.
@DataClassName('SetEventRow')
@TableIndex(name: 'set_events_exercise_time', columns: {#exerciseId, #performedAt})
class SetEvents extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(Sessions, #id)();
  TextColumn get exerciseId => text()();
  RealColumn get loadKg => real().check(loadKg.isBiggerOrEqualValue(0))();
  IntColumn get reps => integer().check(reps.isBiggerOrEqualValue(0))();
  IntColumn get rir => integer().nullable().check(rir.isBetweenValues(0, 10))();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();

  /// Cuándo hiciste la serie.
  DateTimeColumn get performedAt => dateTime()();

  /// Cuándo se escribió este evento (difiere en correcciones).
  DateTimeColumn get recordedAt => dateTime()();

  /// Único: una versión solo puede ser reemplazada una vez. Dos correcciones
  /// simultáneas de la misma versión son un conflicto explícito, no una
  /// sobrescritura silenciosa.
  TextColumn get supersedes =>
      text().nullable().unique().references(SetEvents, #id)();
  BoolColumn get isDeletion => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

enum WeightSource { manual, healthConnect }

@DataClassName('WeightRow')
class WeightEntries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get measuredAt => dateTime()();
  RealColumn get kg =>
      real().check(kg.isBiggerThanValue(0) & kg.isSmallerOrEqualValue(400))();
  TextColumn get source => textEnum<WeightSource>()();

  /// Id del registro en Health Connect. Único: sincronizar dos veces no
  /// duplica pesajes (la operación es idempotente).
  TextColumn get externalId => text().nullable().unique()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('IntakeRow')
class IntakeEntries extends Table {
  TextColumn get id => text()();
  DateTimeColumn get eatenAt => dateTime()();
  TextColumn get label => text().withLength(min: 1, max: 200)();
  RealColumn get kcal => real().check(kcal.isBiggerOrEqualValue(0))();
  RealColumn get proteinG => real().check(proteinG.isBiggerOrEqualValue(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Sessions, SetEvents, WeightEntries, IntakeEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
