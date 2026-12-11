import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../../library/planner.dart';
import '../plan/plan_snapshot.dart';

/// Estado y acciones de una sesión de entrenamiento (ADR 0007).
///
/// Responsabilidad única: decidir qué ejercicio toca, con qué objetivo, y
/// guardar cada serie. La pantalla (`SessionScreen`) solo dibuja lo que hay
/// aquí y llama a sus métodos; por eso se puede probar sin pantalla.
class SessionController extends ChangeNotifier {
  SessionController(this.services, {this.followPlan = true, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppServices services;

  /// Cargar la rutina del plan (`false` = entrenamiento libre).
  final bool followPlan;
  final DateTime Function() _clock;

  bool loading = true;
  List<WorkSet> _history = const [];
  AthleteProfile? _profile;
  PlanSnapshot? plan;
  String? sessionId;
  final List<String> exerciseIds = [];
  int index = 0;
  late DateTime startedAt = _clock();

  /// Momento de la última serie guardada (para el descanso).
  DateTime? lastSetAt;
  bool saving = false;

  // Borrador de la serie que estás por guardar.
  double draftLoad = 0;
  int draftReps = 8;
  int? draftRir;

  /// Rutina que sigue esta sesión (null en entrenamiento libre o sin plan).
  PlannedRoutine? get routine => followPlan ? plan?.sessionRoutine : null;

  Future<void> load() async {
    final s = services;
    _history = await s.training.activeSets();
    _profile = await s.profiles.load();
    plan = await loadPlanSnapshot(s, at: _clock());
    sessionId = await s.training.recentSessionId();

    final logged = [
      for (final w in _history)
        if (w.sessionId == sessionId) w,
    ];
    if (logged.isNotEmpty) {
      startedAt = logged.map((w) => w.performedAt).reduce((a, b) => a.isBefore(b) ? a : b);
      lastSetAt = logged.map((w) => w.performedAt).reduce((a, b) => a.isAfter(b) ? a : b);
    }
    exerciseIds
      ..clear()
      ..addAll([for (final slot in routine?.slots ?? const <PlannedSlot>[]) slot.exercise.id]);
    for (final w in logged) {
      if (!exerciseIds.contains(w.exerciseId) && s.library.byId.containsKey(w.exerciseId)) {
        exerciseIds.add(w.exerciseId);
      }
    }
    // Empieza por el primer ejercicio que aún no está completo.
    final pending = exerciseIds.indexWhere((id) => !isComplete(id));
    index = pending < 0 ? 0 : pending;
    loading = false;
    if (exerciseIds.isNotEmpty) resetDraft();
    notifyListeners();
  }

  bool get isEmpty => exerciseIds.isEmpty;

  Exercise get exercise => services.library.byId[exerciseIds[index]]!;

  PlannedSlot? slotFor(String id) {
    for (final slot in routine?.slots ?? const <PlannedSlot>[]) {
      if (slot.exercise.id == id) return slot;
    }
    return null;
  }

  /// Prescripción de hoy: la del plan (ajustada por bloque y disposición)
  /// o, fuera del plan, la por defecto del ejercicio.
  Prescription prescriptionFor(String id) {
    final slot = slotFor(id);
    final p = plan;
    if (slot != null && p != null) return p.prescriptionFor(slot);
    return services.library.byId[id]!.prescription();
  }

  bool isPlanned(String id) => slotFor(id) != null;

  LoadLadder ladderFor(Exercise e) => e.ladder(
        handleKg: _profile?.handleKg ?? 2,
        plates: _profile?.plates ?? AthleteProfile.homePlates,
      );

  List<WorkSet> historyFor(String id) => [for (final w in _history) if (w.exerciseId == id) w];

  /// Series de trabajo de hoy en esta sesión.
  List<WorkSet> setsToday(String id) => [
        for (final w in _history)
          if (w.exerciseId == id && w.sessionId == sessionId && sessionId != null && !w.isWarmup) w,
      ];

  bool isComplete(String id) => setsToday(id).length >= prescriptionFor(id).sets;

  Recommendation<NextTarget> targetFor(Exercise e) => nextTarget(
        prescription: prescriptionFor(e.id),
        history: historyFor(e.id),
        ladder: ladderFor(e),
      );

  Recommendation<E1rmEstimate>? e1rmFor(Exercise e) =>
      currentE1rm(exercise: e.toProfile(), history: historyFor(e.id), now: _clock());

  /// Calentamiento, solo antes de la primera serie del ejercicio.
  List<WarmupSet> warmupsFor(Exercise e) {
    final t = targetFor(e).value;
    if (setsToday(e.id).isNotEmpty || e.loading == Loading.bodyweight || t.loadKg == null) return const [];
    return warmups(
      workKg: t.loadKg!,
      targetReps: t.targetReps ?? prescriptionFor(e.id).repMin,
      ladder: ladderFor(e),
      compound: e.compound,
    );
  }

  void select(int i) {
    if (i < 0 || i >= exerciseIds.length || i == index) return;
    index = i;
    resetDraft();
    notifyListeners();
  }

  void next() => select(index + 1);
  void previous() => select(index - 1);

  void addExercise(Exercise e) {
    if (!exerciseIds.contains(e.id)) exerciseIds.add(e.id);
    index = exerciseIds.indexOf(e.id);
    resetDraft();
    notifyListeners();
  }

  /// Pone el borrador en lo que recomienda el motor.
  void resetDraft() {
    final e = exercise;
    final t = targetFor(e).value;
    final loads = ladderFor(e).loadsKg;
    final history = historyFor(e.id);
    var load = t.loadKg ?? (history.isEmpty ? loads[loads.length ~/ 3] : history.last.loadKg);
    if (!loads.contains(load)) load = loads.first;
    draftLoad = load;
    draftReps = t.targetReps ?? prescriptionFor(e.id).repMin;
    draftRir = prescriptionFor(e.id).targetRir;
  }

  /// Sube o baja un escalón de tus pesos reales.
  void stepLoad(int direction) {
    final loads = ladderFor(exercise).loadsKg;
    final i = (loads.indexOf(draftLoad) + direction).clamp(0, loads.length - 1);
    draftLoad = loads[i];
    notifyListeners();
  }

  void stepReps(int direction) {
    draftReps = (draftReps + direction).clamp(0, 99);
    notifyListeners();
  }

  void setReps(int reps) {
    draftReps = reps.clamp(0, 99);
    notifyListeners();
  }

  void setRir(int? rir) {
    draftRir = rir;
    notifyListeners();
  }

  /// Guarda la serie del borrador. Devuelve un mensaje de error o null.
  Future<String?> logSet() async {
    if (saving) return null;
    saving = true;
    notifyListeners();
    final s = services;
    try {
      final id = sessionId ?? await s.training.startSession(at: _clock());
      sessionId = id;
      // Primero al disco; la pantalla se actualiza después (0 pérdidas).
      await s.training.logSet(
        sessionId: id,
        exerciseId: exercise.id,
        loadKg: draftLoad,
        reps: draftReps,
        rir: draftRir,
        performedAt: _clock(),
      );
      _history = await s.training.activeSets();
      lastSetAt = _clock();
      resetDraft();
      s.changed();
      return null;
    } catch (e) {
      return 'No se guardó la serie: $e';
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
