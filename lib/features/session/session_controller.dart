import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../../library/planner.dart';
import '../../vision/set_coach.dart';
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

  /// Cambios hechos hoy: ejercicio nuevo → el del plan que reemplaza. El
  /// sustituto hereda la prescripción del plan; el plan no se modifica.
  final Map<String, String> _swaps = {};
  int index = 0;
  late DateTime startedAt = _clock();

  /// Momento de la última serie guardada (para el descanso).
  DateTime? lastSetAt;

  /// Id de la última serie guardada desde esta pantalla (para "Deshacer").
  String? lastSavedId;

  /// La última serie guardada fue un récord (sin contar la primera serie de
  /// un ejercicio, que es solo la marca de partida).
  Recommendation<bool>? lastRecord;
  bool saving = false;

  /// Análisis de la cámara de la serie en curso (se guarda junto a la serie).
  SetReport? pendingReport;

  /// Análisis de la última serie guardada con cámara (para la voz).
  SetReport? lastReport;

  /// Análisis por serie guardada, solo en esta sesión (no va a la base: son
  /// métricas provisionales de una visión aún sin validar, ADR 0009).
  final Map<String, SetReport> _reports = {};

  SetReport? reportFor(WorkSet set) => set.id == null ? null : _reports[set.id];

  /// Análisis de la última serie de [id] hoy, si se grabó con la cámara.
  SetReport? lastReportFor(String id) {
    for (final w in setsToday(id).reversed) {
      final r = reportFor(w);
      if (r != null) return r;
    }
    return null;
  }

  /// Contexto de la serie que viene, para el entrenador de la cámara.
  SetContext coachContext() {
    final e = exercise;
    final rx = prescriptionFor(e.id);
    return SetContext(
      setNumber: setsToday(e.id).length + 1,
      plannedSets: rx.sets,
      targetRir: rx.targetRir,
      previous: lastReportFor(e.id),
    );
  }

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
    final planned = _swaps[id] ?? id;
    for (final slot in routine?.slots ?? const <PlannedSlot>[]) {
      if (slot.exercise.id == planned) return slot;
    }
    return null;
  }

  /// Ejercicio del plan que [id] reemplaza hoy, si lo hay.
  Exercise? replacedBy(String id) =>
      _swaps[id] == null ? null : services.library.byId[_swaps[id]!];

  /// Alternativas al ejercicio actual con tu equipo de hoy, de la más
  /// parecida a la menos.
  List<Exercise> substitutesForCurrent() => rankedSubstitutes(
        exercise,
        services.library.availableWith(_profile?.activeEquipment ?? AthleteProfile.homeEquipment),
        exclude: exerciseIds.toSet(),
      );

  /// Cambia el ejercicio actual por [substitute] solo en esta sesión.
  void swapCurrent(Exercise substitute) {
    final current = exercise.id;
    if (substitute.id == current || exerciseIds.contains(substitute.id)) return;
    _swaps[substitute.id] = _swaps.remove(current) ?? current;
    exerciseIds[index] = substitute.id;
    pendingReport = null;
    resetDraft();
    notifyListeners();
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
        atGym: _profile?.atGym ?? false,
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
    pendingReport = null;
    resetDraft();
    notifyListeners();
  }

  void next() => select(index + 1);
  void previous() => select(index - 1);

  void addExercise(Exercise e) {
    if (!exerciseIds.contains(e.id)) exerciseIds.add(e.id);
    index = exerciseIds.indexOf(e.id);
    pendingReport = null;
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

  /// Corrige una serie guardada (queda la original en el historial).
  Future<String?> correctSet(WorkSet set, {required double loadKg, required int reps, int? rir}) =>
      _change(() => services.training.correctSet(set.id!, loadKg: loadKg, reps: reps, rir: rir, isWarmup: set.isWarmup));

  /// Borra una serie guardada (evento de borrado; la original queda).
  Future<String?> deleteSet(WorkSet set) => _change(() => services.training.deleteSet(set.id!));

  /// Deshace la última serie guardada desde esta pantalla.
  Future<String?> undoLast() async {
    final id = lastSavedId;
    if (id == null) return null;
    final error = await _change(() => services.training.deleteSet(id));
    if (error == null) {
      _reports.remove(id);
      lastReport = null;
      lastSavedId = null;
      lastSetAt = null;
    }
    return error;
  }

  Future<String?> _change(Future<Object?> Function() write) async {
    try {
      await write();
      _history = await services.training.activeSets();
      resetDraft();
      services.changed();
      return null;
    } catch (e) {
      return 'No se guardó el cambio: $e';
    } finally {
      notifyListeners();
    }
  }

  /// Guarda la serie del borrador. Devuelve un mensaje de error o null.
  Future<String?> logSet() async {
    if (saving) return null;
    saving = true;
    notifyListeners();
    final s = services;
    try {
      final previous = historyFor(exercise.id);
      final id = sessionId ?? await s.training.startSession(at: _clock());
      sessionId = id;
      // Primero al disco; la pantalla se actualiza después (0 pérdidas).
      lastSavedId = await s.training.logSet(
        sessionId: id,
        exerciseId: exercise.id,
        loadKg: draftLoad,
        reps: draftReps,
        rir: draftRir,
        performedAt: _clock(),
      );
      final record = isPersonalRecord(
        WorkSet(
          sessionId: id,
          exerciseId: exercise.id,
          loadKg: draftLoad,
          reps: draftReps,
          rir: draftRir,
          performedAt: _clock(),
        ),
        previous,
      );
      lastRecord = previous.isNotEmpty && record.value ? record : null;
      final report = pendingReport;
      lastReport = report != null && report.reps > 0 ? report : null;
      if (lastReport != null) _reports[lastSavedId!] = lastReport!;
      pendingReport = null;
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
