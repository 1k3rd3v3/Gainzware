import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../../library/planner.dart';
import '../library/exercise_detail_screen.dart';
import '../plan/plan_snapshot.dart';
import '../vision_lab/vision_lab_screen.dart';
import 'exercise_picker.dart';
import 'explanation_tile.dart';

class TrainScreen extends StatefulWidget {
  const TrainScreen({super.key, this.onOpenPlan});

  final VoidCallback? onOpenPlan;

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen> {
  AppServices? _services;
  String? _sessionId;
  final _addedIds = <String>[];
  List<WorkSet> _history = const [];
  AthleteProfile? _profile;
  PlanSnapshot? _plan;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_services == null) {
      _services = Services.of(context)..revision.addListener(_reload);
      _reload();
    }
  }

  @override
  void dispose() {
    _services?.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final s = _services!;
    final history = await s.training.activeSets();
    final profile = await s.profiles.load();
    final session = _sessionId ?? await s.training.recentSessionId();
    final plan = await loadPlanSnapshot(s);
    if (!mounted) return;
    setState(() {
      _history = history;
      _profile = profile;
      _plan = plan;
      _sessionId = session;
      _loading = false;
    });
  }

  /// Ejercicios de esta sesión, en el orden en que se hicieron.
  List<String> get _sessionExerciseIds {
    final ids = <String>[];
    for (final set in _history) {
      if (set.sessionId == _sessionId && !ids.contains(set.exerciseId)) {
        ids.add(set.exerciseId);
      }
    }
    for (final id in _addedIds) {
      if (!ids.contains(id)) ids.add(id);
    }
    return ids;
  }

  Future<void> _log(Exercise e, double load, int reps, int? rir) async {
    final s = _services!;
    try {
      final session = _sessionId ?? await s.training.startSession();
      _sessionId = session;
      // Primero al disco; la pantalla se actualiza después (0 pérdidas).
      await s.training.logSet(
        sessionId: session,
        exerciseId: e.id,
        loadKg: load,
        reps: reps,
        rir: rir,
      );
      s.changed();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se guardó la serie: $error')),
      );
    }
  }

  /// Ejercicios de la rutina de hoy, para usar su prescripción del plan.
  Map<String, PlannedSlot> get _todaySlots {
    final plan = _plan;
    if (plan == null) return const {};
    return {for (final slot in plan.sessionRoutine.slots) slot.exercise.id: slot};
  }

  void _loadRoutine() {
    final plan = _plan;
    if (plan == null) return;
    setState(() {
      for (final slot in plan.sessionRoutine.slots) {
        if (!_addedIds.contains(slot.exercise.id)) _addedIds.add(slot.exercise.id);
      }
    });
  }

  Future<void> _saveCheckin(Checkin c) async {
    final s = _services!;
    try {
      await s.plans.saveCheckin(DateTime.now(), c);
      s.changed();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se guardó: $error')));
    }
  }

  Future<void> _addExercise() async {
    final s = _services!;
    final owned = (_profile?.equipment ?? AthleteProfile.homeEquipment);
    final exercise = await pickExercise(context, s.library.availableWith(owned));
    if (exercise != null) setState(() => _addedIds.add(exercise.id));
  }

  @override
  Widget build(BuildContext context) {
    final s = _services;
    if (s == null || _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final ids = _sessionExerciseIds;
    return Scaffold(
      appBar: AppBar(title: const Text('Entrenar')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExercise,
        icon: const Icon(Icons.add),
        label: const Text('Agregar ejercicio'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _TodayCard(
            plan: _plan,
            loaded: _todaySlots.keys.every(ids.contains) && _todaySlots.isNotEmpty,
            onOpenPlan: widget.onOpenPlan,
            onLoadRoutine: _loadRoutine,
            onCheckin: _saveCheckin,
          ),
          _WeeklyVolumeCard(history: _history, services: s),
          if (ids.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Carga la rutina de hoy o agrega un ejercicio. El motor te dirá '
                'qué peso y cuántas repeticiones hacer, y por qué.',
              ),
            ),
          for (final id in ids)
            if (s.library.byId[id] case final exercise?)
              _ExerciseCard(
                key: ValueKey(id),
                exercise: exercise,
                prescription: switch (_todaySlots[id]) {
                  final slot? => _plan!.prescriptionFor(slot),
                  null => null,
                },
                history: [for (final w in _history) if (w.exerciseId == id) w],
                sessionId: _sessionId,
                ladder: exercise.ladder(
                  handleKg: _profile?.handleKg ?? 2,
                  plates: _profile?.plates ?? AthleteProfile.homePlates,
                ),
                onLog: (load, reps, rir) => _log(exercise, load, reps, rir),
              ),
        ],
      ),
    );
  }
}

class _WeeklyVolumeCard extends StatelessWidget {
  const _WeeklyVolumeCard({required this.history, required this.services});

  final List<WorkSet> history;
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final monday = startOfWeek(DateTime.now());
    final volume = hardSetsPerMuscle(
      sets: [for (final w in history) if (services.library.byId.containsKey(w.exerciseId)) w],
      exercises: services.library.profiles,
      from: monday,
      to: monday.add(const Duration(days: 7)),
    );
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Series duras esta semana', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Objetivo por músculo: ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}. '
              'Los músculos secundarios cuentan media serie.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in Muscle.values)
                  _VolumeChip(muscle: m, sets: volume[m] ?? 0),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeChip extends StatelessWidget {
  const _VolumeChip({required this.muscle, required this.sets});

  final Muscle muscle;
  final double sets;

  @override
  Widget build(BuildContext context) {
    final status = assessWeeklyVolume(muscle, sets).value;
    // El color comunica: apagado = falta, blanco = en rango, rojo = exceso.
    final color = switch (status) {
      VolumeStatus.belowRange => Gz.dim,
      VolumeStatus.inRange => Gz.text,
      VolumeStatus.aboveRange => Gz.warn,
    };
    final n = sets % 1 == 0 ? sets.toInt().toString() : sets.toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('${muscle.label} $n', style: TextStyle(color: color, fontSize: 12)),
    );
  }
}

class _ExerciseCard extends StatefulWidget {
  const _ExerciseCard({
    super.key,
    required this.exercise,
    this.prescription,
    required this.history,
    required this.sessionId,
    required this.ladder,
    required this.onLog,
  });

  final Exercise exercise;

  /// Prescripción del plan de hoy (series, rango, RIR ajustado por el bloque
  /// y por cómo llegas). Sin plan, la por defecto del ejercicio.
  final Prescription? prescription;
  final List<WorkSet> history;
  final String? sessionId;
  final LoadLadder ladder;
  final Future<void> Function(double load, int reps, int? rir) onLog;

  @override
  State<_ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<_ExerciseCard> {
  late double _load;
  late int _reps;
  int? _rir;
  bool _saving = false;
  bool _initialized = false;

  Prescription get _rx => widget.prescription ?? widget.exercise.prescription();

  Recommendation<NextTarget> get _target => nextTarget(
        prescription: _rx,
        history: widget.history,
        ladder: widget.ladder,
      );

  void _resetEntry() {
    final t = _target.value;
    final loads = widget.ladder.loadsKg;
    final lastLoad = widget.history.isEmpty ? null : widget.history.last.loadKg;
    _load = t.loadKg ?? lastLoad ?? loads[loads.length ~/ 3];
    if (!loads.contains(_load)) _load = loads.first;
    _reps = t.targetReps ?? widget.exercise.repMin;
    _rir = _rx.targetRir;
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      _resetEntry();
      _initialized = true;
    }
    final theme = Theme.of(context);
    final e = widget.exercise;
    final target = _target;
    final today = [for (final w in widget.history) if (w.sessionId == widget.sessionId) w];
    final e1rm = currentE1rm(exercise: e.toProfile(), history: widget.history, now: DateTime.now());
    final bodyweight = e.loading == Loading.bodyweight;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(e.name, style: theme.textTheme.titleMedium)),
                IconButton(
                  tooltip: 'Técnica',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(exercise: e),
                  )),
                ),
                if (e.vision != null)
                  IconButton(
                    tooltip: 'Contar con cámara',
                    icon: const Icon(Icons.videocam_outlined),
                    onPressed: _countWithCamera,
                  ),
              ],
            ),
            Text(
              _targetLabel(target.value, bodyweight),
              style: theme.textTheme.titleMedium,
            ),
            if (e1rm != null)
              Text(
                'e1RM ≈ ${kg(e1rm.value.kg)}${e1rm.value.isLowerBound ? ' (mínimo)' : ''}',
                style: theme.textTheme.bodySmall,
              ),
            if (widget.prescription case final rx?)
              Text(
                'Plan: ${rx.sets} series de ${rx.repMin}–${rx.repMax}, RIR ${rx.targetRir}'
                '  ·  hechas ${today.length}/${rx.sets}',
                style: theme.textTheme.bodySmall,
              ),
            if (today.isEmpty && !bodyweight && target.value.loadKg != null)
              if (warmups(
                workKg: target.value.loadKg!,
                targetReps: target.value.targetReps ?? _rx.repMin,
                ladder: widget.ladder,
                compound: e.compound,
              ) case final w when w.isNotEmpty)
                Text(
                  'Calentamiento: ${w.map((s) => '${kg(s.loadKg)} × ${s.reps}').join('  ·  ')}',
                  style: theme.textTheme.bodySmall,
                ),
            ExplanationTile(explanation: target.why),
            for (final (i, w) in today.indexed)
              Text(
                '${i + 1}.  ${bodyweight ? 'peso corporal' : kg(w.loadKg)} × ${w.reps}'
                '${w.rir == null ? '' : '  ·  RIR ${w.rir}'}',
              ),
            const SizedBox(height: 8),
            _entryRow(bodyweight),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('RIR'),
                const SizedBox(width: 8),
                Expanded(
                  child: SegmentedButton<int?>(
                    showSelectedIcon: false,
                    segments: [
                      for (final v in [0, 1, 2, 3, 4])
                        ButtonSegment(value: v, label: Text(v == 4 ? '4+' : '$v')),
                      const ButtonSegment(value: null, label: Text('?')),
                    ],
                    selected: {_rir},
                    onSelectionChanged: (s) => setState(() => _rir = s.first),
                  ),
                ),
              ],
            ),
            Text(
              'RIR = repeticiones que te quedaban en reserva. "?" si no lo sabes.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(_saving ? 'Guardando…' : 'Guardar serie'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entryRow(bool bodyweight) => Row(
        children: [
          if (!bodyweight)
            DropdownButton<double>(
              value: _load,
              items: [
                for (final l in widget.ladder.loadsKg)
                  DropdownMenuItem(value: l, child: Text(kg(l))),
              ],
              onChanged: (v) => setState(() => _load = v ?? _load),
            )
          else
            const Text('Peso corporal'),
          const Spacer(),
          IconButton(
            onPressed: _reps > 0 ? () => setState(() => _reps--) : null,
            icon: const Icon(Icons.remove),
          ),
          Text('$_reps reps', style: Theme.of(context).textTheme.titleMedium),
          IconButton(
            onPressed: () => setState(() => _reps++),
            icon: const Icon(Icons.add),
          ),
        ],
      );

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.onLog(_load, _reps, _rir);
    if (!mounted) return;
    setState(() => _saving = false);
  }

  Future<void> _countWithCamera() async {
    final library = Services.of(context).library;
    final reps = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => VisionLabScreen(
        library: library,
        initialExerciseId: widget.exercise.id,
        returnsReps: true,
      ),
    ));
    if (reps != null && mounted) setState(() => _reps = reps);
  }

  @override
  void didUpdateWidget(_ExerciseCard old) {
    super.didUpdateWidget(old);
    // Tras guardar una serie, la recomendación cambia: actualizar la entrada.
    if (old.history.length != widget.history.length) _resetEntry();
  }

  static String _targetLabel(NextTarget t, bool bodyweight) {
    final load = t.loadKg == null || bodyweight ? '' : '${kg(t.loadKg!)} × ';
    return switch (t.action) {
      ProgressionAction.calibrate => 'Primera vez: elige un peso para calibrar',
      ProgressionAction.addReps => 'Objetivo: $load${t.targetReps} reps (suma una)',
      ProgressionAction.increaseLoad => 'Objetivo: $load${t.targetReps} reps (sube peso)',
      ProgressionAction.extendRepRange => 'Objetivo: $load${t.targetReps} reps (más reps)',
      ProgressionAction.hold => 'Objetivo: $load${t.targetReps} reps (repite)',
      ProgressionAction.decreaseLoad => 'Objetivo: $load${t.targetReps} reps (baja peso)',
    };
  }
}

/// Lo que toca hoy según el plan, y cómo llegas.
class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.plan,
    required this.loaded,
    required this.onOpenPlan,
    required this.onLoadRoutine,
    required this.onCheckin,
  });

  final PlanSnapshot? plan;
  final bool loaded;
  final VoidCallback? onOpenPlan;
  final VoidCallback onLoadRoutine;
  final Future<void> Function(Checkin) onCheckin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = plan;
    if (p == null) {
      return Card(
        child: ListTile(
          title: const Text('Sin plan'),
          subtitle: const Text('Crea tu plan para saber qué toca cada día.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: onOpenPlan,
        ),
      );
    }
    final isTrainingDay = p.isTrainingDay;
    final routine = p.sessionRoutine;
    final r = p.readiness;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${isTrainingDay ? 'Hoy' : 'Descanso'}  ·  ${p.block.value.label}',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 2),
            Text(isTrainingDay ? routine.name : 'Próxima: ${routine.name}',
                style: theme.textTheme.titleLarge),
            Text(
              '${routine.slots.length} ejercicios  ·  '
              '${routine.slots.fold(0, (a, s) => a + p.prescriptionFor(s).sets)} series',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            if (!isTrainingDay && p.checkin == null)
              const SizedBox.shrink()
            else if (p.checkin == null)
              _CheckinForm(onSave: onCheckin)
            else ...[
              Text(
                r.why.summary,
                style: TextStyle(color: r.value.jointWarning ? Gz.warn : Gz.text),
              ),
              ExplanationTile(explanation: r.why),
            ],
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: loaded
                  ? const OutlinedButton(onPressed: null, child: Text('Rutina cargada abajo'))
                  : isTrainingDay
                      ? FilledButton(onPressed: onLoadRoutine, child: Text('Cargar ${routine.name}'))
                      : OutlinedButton(onPressed: onLoadRoutine, child: Text('Entrenar igual: ${routine.name}')),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Cuatro preguntas de 1 a 5. Ajusta el esfuerzo de hoy, no tu progreso.
class _CheckinForm extends StatefulWidget {
  const _CheckinForm({required this.onSave});

  final Future<void> Function(Checkin) onSave;

  @override
  State<_CheckinForm> createState() => _CheckinFormState();
}

class _CheckinFormState extends State<_CheckinForm> {
  final _values = <String, int>{'sleep': 3, 'energy': 3, 'soreness': 3, 'joints': 3};
  static const _labels = {
    'sleep': ('Sueño', 'mal', 'muy bien'),
    'energy': ('Energía', 'baja', 'alta'),
    'soreness': ('Agujetas', 'muchas', 'ninguna'),
    'joints': ('Articulaciones', 'molestias', 'perfectas'),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('¿Cómo llegas hoy?', style: theme.textTheme.titleSmall),
        for (final MapEntry(key: k, value: (label, low, high)) in _labels.entries)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 104,
                  child: Text(label, style: const TextStyle(fontSize: 13)),
                ),
                Expanded(
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    segments: [
                      for (var v = 1; v <= 5; v++)
                        ButtonSegment(value: v, label: Text('$v'), tooltip: v == 1 ? low : v == 5 ? high : null),
                    ],
                    selected: {_values[k]!},
                    onSelectionChanged: (s) => setState(() => _values[k] = s.first),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Text('1 = ${_labels.values.first.$2}, 5 = ${_labels.values.first.$3}. '
            'Agujetas y articulaciones: 5 = nada.', style: theme.textTheme.bodySmall),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => widget.onSave(Checkin(
              sleep: _values['sleep']!,
              energy: _values['energy']!,
              soreness: _values['soreness']!,
              joints: _values['joints']!,
            )),
            child: const Text('Guardar'),
          ),
        ),
      ],
    );
  }
}
