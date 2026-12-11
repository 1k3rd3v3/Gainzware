import 'package:flutter/widgets.dart';

import '../data/backup.dart';
import '../data/backup_reminder.dart';
import '../data/body_metrics_repository.dart';
import '../data/connection.dart';
import '../data/database.dart';
import '../data/plan_repository.dart';
import '../data/profile_repository.dart';
import '../data/training_repository.dart';
import '../health/food_lookup.dart';
import '../health/health_source.dart';
import '../health/health_sync.dart';
import '../library/exercise_library.dart';
import '../library/split.dart';
import 'private_gate.dart';
import 'reminders.dart';
import 'voice.dart';

/// Todo lo que las pantallas necesitan, creado una sola vez al arrancar.
/// Las pantallas lo obtienen con `Services.of(context)` en vez de crear sus
/// propias conexiones (una sola base abierta, un solo lugar que cambiar).
class AppServices {
  AppServices({
    required this.db,
    required this.library,
    required this.splits,
    this.secrets = const SecureStorageSecretStore(),
    FoodLookup? foodLookup,
    PrivateGate? privateGate,
    HealthSource? healthSource,
    Speaker speaker = const PlatformSpeaker(),
  })  : voice = Voice(secrets, speaker),
        foodLookup = foodLookup ?? OpenFoodFactsLookup(),
        healthSource = healthSource ?? HealthConnectSource(),
        privateGate = privateGate ?? LocalAuthGate(),
        bodyMetrics = BodyMetricsRepository(db),
        training = TrainingRepository(db),
        plans = PlanRepository(db),
        body = BodyRepository(db),
        profiles = ProfileRepository(db),
        backup = BackupService(db);

  final AppDatabase db;
  final ExerciseLibrary library;
  final SplitCatalog splits;
  final PlanRepository plans;
  final TrainingRepository training;
  final BodyRepository body;
  final ProfileRepository profiles;
  final BackupService backup;

  /// Llaves y marcas locales (Keystore en el teléfono, memoria en tests).
  final SecretStore secrets;

  /// Búsqueda de alimentos por código de barras (Open Food Facts).
  final FoodLookup foodLookup;

  /// Huella o PIN antes de mostrar medidas y fotos.
  final PrivateGate privateGate;
  final BodyMetricsRepository bodyMetrics;

  /// Health Connect (sueño, pulso y peso). Solo lectura.
  final HealthSource healthSource;
  late final health = HealthSync(healthSource, secrets, body);

  /// Voz del entrenador durante la serie (ADR 0009).
  final Voice voice;

  /// Aviso "hoy toca entrenar".
  late final reminders = Reminders(secrets);

  BackupReminder get backupReminder => BackupReminder(secrets);

  /// Sube cada vez que se guardan datos; las pantallas lo escuchan para
  /// recargar (p. ej. el volumen semanal tras registrar una serie).
  final revision = ValueNotifier<int>(0);

  void changed() => revision.value++;

  /// Perfil guardado o, si aún no existe, uno con el equipo de casa.
  Future<AthleteProfile?> profile() => profiles.load();
}

class Services extends InheritedWidget {
  const Services({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Services>()!.services;

  @override
  bool updateShouldNotify(Services oldWidget) => services != oldWidget.services;
}
