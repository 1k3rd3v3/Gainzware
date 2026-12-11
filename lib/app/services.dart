import 'package:flutter/widgets.dart';

import '../data/backup.dart';
import '../data/database.dart';
import '../data/plan_repository.dart';
import '../data/profile_repository.dart';
import '../data/training_repository.dart';
import '../library/exercise_library.dart';
import '../library/split.dart';

/// Todo lo que las pantallas necesitan, creado una sola vez al arrancar.
/// Las pantallas lo obtienen con `Services.of(context)` en vez de crear sus
/// propias conexiones (una sola base abierta, un solo lugar que cambiar).
class AppServices {
  AppServices({required this.db, required this.library, required this.splits})
      : training = TrainingRepository(db),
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
