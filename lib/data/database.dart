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

/// Perfil del usuario y su equipo. Una sola fila (id = 1). Son datos
/// personales: viven aquí, cifrados, y nunca en el código.
@DataClassName('ProfileRow')
class UserProfile extends Table {
  IntColumn get id => integer().check(id.equals(1))();
  TextColumn get sex => text()(); // 'male' | 'female' (Sex del motor)
  IntColumn get birthYear => integer().check(birthYear.isBetweenValues(1900, 2100))();
  RealColumn get heightCm => real().check(heightCm.isBetweenValues(100, 250))();

  /// Ritmo de ganancia objetivo, % del peso por semana.
  RealColumn get targetGainPct =>
      real().check(targetGainPct.isBetweenValues(-1, 1))();

  /// Equipo disponible: nombres de `Equipment` separados por coma.
  TextColumn get equipment => text()();
  RealColumn get handleKg => real().check(handleKg.isBiggerThanValue(0))();

  /// Discos como JSON: {"2.0": 4, "1.0": 8}.
  TextColumn get platesJson => text()();

  /// Equipo del gimnasio (mismo formato que [equipment]). Vacío = sin gimnasio.
  TextColumn get gymEquipment => text().withDefault(const Constant(''))();

  /// Dónde entrenas ahora: 'home' | 'gym'.
  TextColumn get location =>
      text().withDefault(const Constant('home')).check(location.isIn(['home', 'gym']))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Medidas corporales (cm). Todas opcionales: mides lo que quieras ese día.
@DataClassName('MeasurementRow')
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  DateTimeColumn get measuredAt => dateTime()();
  RealColumn get waistCm => real().nullable().check(waistCm.isBetweenValues(30, 200))();
  RealColumn get armCm => real().nullable().check(armCm.isBetweenValues(15, 80))();
  RealColumn get chestCm => real().nullable().check(chestCm.isBetweenValues(50, 200))();
  RealColumn get thighCm => real().nullable().check(thighCm.isBetweenValues(25, 120))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Fotos de progreso: PNG sin metadatos (sin EXIF ni ubicación), dentro de
/// la base cifrada. No entran en la exportación (pesarían demasiado).
@DataClassName('PhotoRow')
class ProgressPhotos extends Table {
  TextColumn get id => text()();
  DateTimeColumn get takenAt => dateTime()();
  TextColumn get pose => text().check(pose.isIn(['front', 'side', 'back']))();
  BlobColumn get png => blob()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Plan de entrenamiento. Una sola fila (id = 1). Las rutinas no se
/// guardan: se generan de la división, tu equipo y tu nivel (deterministas),
/// así que cambiar de equipo regenera el plan sin datos huérfanos.
/// Minutos por sesión por defecto (ADR 0017).
const int defaultSessionMinutes = 60;

@DataClassName('PlanRow')
class TrainingPlan extends Table {
  IntColumn get id => integer().check(id.equals(1))();

  /// Id de la división (`assets/splits/<id>.yaml`).
  TextColumn get splitId => text()();

  /// Nombre de `TrainingLevel` del motor.
  TextColumn get level => text()();

  /// Días de entrenamiento: 1 = lunes … 7 = domingo, separados por coma.
  TextColumn get weekdays => text()();

  /// Inicio del bloque actual (las semanas del bloque cuentan desde aquí).
  DateTimeColumn get blockStart => dateTime()();

  // Personalización (esquema 6, ADR 0014). Listas como texto separado por
  // comas; vacío = valores por defecto.

  /// `músculo:prioridad` (nombres de `Muscle` y `MusclePriority`).
  TextColumn get priorities => text().withDefault(const Constant(''))();

  /// Minutos por sesión; null = sin límite. Los planes que ya existían al
  /// migrar reciben 60: sin límite, el plan por prioridades hace sesiones
  /// de más de hora y media.
  IntColumn get sessionMinutes => integer()
      .nullable()
      .check(sessionMinutes.isBetweenValues(20, 180))
      .withDefault(const Constant(defaultSessionMinutes))();

  /// Nombres de `JointArea` con molestias.
  TextColumn get joints => text().withDefault(const Constant(''))();

  /// Ids de ejercicios favoritos y vetados.
  TextColumn get favorites => text().withDefault(const Constant(''))();
  TextColumn get banned => text().withDefault(const Constant(''))();

  /// Perfil de recuperación para el volumen óptimo personal (ADR 0018):
  /// `sueño,estrés,recuperación` (p. ej. `7.5,3,4`); vacío = sin responder.
  TextColumn get recoveryProfile => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cómo respondió cada músculo a una sesión (ADR 0014): bombeo,
/// recuperación desde la sesión anterior y rendimiento, de 0 a 2 (índice
/// de los enums del motor). Una fila por sesión y músculo; se puede corregir.
@DataClassName('FeedbackRow')
class MuscleFeedbackEntries extends Table {
  TextColumn get sessionId => text().references(Sessions, #id)();
  TextColumn get muscle => text()();
  IntColumn get pump => integer().check(pump.isBetweenValues(0, 2))();
  IntColumn get recovery => integer().check(recovery.isBetweenValues(0, 2))();
  IntColumn get performance => integer().check(performance.isBetweenValues(0, 2))();
  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, muscle};
}

/// Cómo llegas a entrenar cada día (1–5). Una fila por día.
@DataClassName('CheckinRow')
class Checkins extends Table {
  /// Día local en formato AAAA-MM-DD (un día del calendario, no un instante).
  TextColumn get day => text().withLength(min: 10, max: 10)();
  IntColumn get sleep => integer().check(sleep.isBetweenValues(1, 5))();
  IntColumn get energy => integer().check(energy.isBetweenValues(1, 5))();
  IntColumn get soreness => integer().check(soreness.isBetweenValues(1, 5))();
  IntColumn get joints => integer().check(joints.isBetweenValues(1, 5))();
  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {day};
}

@DriftDatabase(tables: [
  Sessions,
  SetEvents,
  WeightEntries,
  IntakeEntries,
  UserProfile,
  TrainingPlan,
  Checkins,
  BodyMeasurements,
  ProgressPhotos,
  MuscleFeedbackEntries,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Historial de versiones del esquema:
  /// 1. Sesiones, series, peso y comida.
  /// 2. Perfil y equipo (`user_profile`).
  /// 3. Plan (`training_plan`) y disposición diaria (`checkins`).
  /// 4. Equipo del gimnasio y lugar actual en `user_profile`.
  /// 5. Medidas (`body_measurements`) y fotos de progreso (`progress_photos`).
  /// 6. Personalización del plan en `training_plan` y `muscle_feedback_entries`.
  /// 7. Perfil de recuperación (`training_plan.recovery_profile`, ADR 0018).
  @override
  int get schemaVersion => 7;

  /// Una migración transforma una base vieja (del teléfono) en la nueva
  /// SIN perder datos. Nunca se borra y se recrea una tabla con datos.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(userProfile);
          if (from < 3) {
            await m.createTable(trainingPlan);
            await m.createTable(checkins);
          }
          // Desde el esquema 1, `user_profile` se acaba de crear ya completa.
          if (from >= 2 && from < 4) {
            await m.addColumn(userProfile, userProfile.gymEquipment);
            await m.addColumn(userProfile, userProfile.location);
          }
          if (from < 5) {
            await m.createTable(bodyMeasurements);
            await m.createTable(progressPhotos);
          }
          // Desde el esquema 2, `training_plan` se acaba de crear ya completa.
          if (from >= 3 && from < 6) {
            await m.addColumn(trainingPlan, trainingPlan.priorities);
            await m.addColumn(trainingPlan, trainingPlan.sessionMinutes);
            await m.addColumn(trainingPlan, trainingPlan.joints);
            await m.addColumn(trainingPlan, trainingPlan.favorites);
            await m.addColumn(trainingPlan, trainingPlan.banned);
          }
          if (from >= 3 && from < 7) await m.addColumn(trainingPlan, trainingPlan.recoveryProfile);
          if (from < 6) await m.createTable(muscleFeedbackEntries);
        },
      );
}
