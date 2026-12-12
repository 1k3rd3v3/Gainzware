import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../engine/engine.dart';
import '../../library/plan_preferences.dart';
import 'session_controls.dart';

/// Músculos que conviene valorar tras la sesión [sessionId]: los principales
/// de lo que entrenaste, sin los que están en Mínimo, del más trabajado al
/// menos. Como mucho [maxMuscles] para que sean pocos toques.
List<Muscle> musclesToRate({
  required String sessionId,
  required Iterable<WorkSet> history,
  required Map<String, ExerciseProfile> exercises,
  PlanPreferences preferences = const PlanPreferences(),
  int maxMuscles = 6,
}) {
  final sets = <Muscle, int>{};
  for (final s in history) {
    if (s.sessionId != sessionId || s.isWarmup || s.reps == 0) continue;
    for (final m in exercises[s.exerciseId]?.primary ?? const <Muscle>{}) {
      if (preferences.priorityOf(m) == MusclePriority.minimum) continue;
      sets[m] = (sets[m] ?? 0) + 1;
    }
  }
  final order = sets.keys.toList()..sort((a, b) => sets[b]!.compareTo(sets[a]!));
  return order.take(maxMuscles).toList();
}

/// Al terminar la sesión: bombeo, recuperación y rendimiento por músculo
/// (ADR 0014). El motor ajusta con esto las series de la semana siguiente.
/// Se puede omitir; sin feedback, los músculos en Crecer suben +1 serie.
Future<void> showMuscleFeedback(BuildContext context, {required String sessionId}) async {
  final s = Services.of(context);
  final history = await s.training.activeSets();
  final plan = await s.plans.load();
  final muscles = musclesToRate(
    sessionId: sessionId,
    history: history,
    exercises: s.library.profiles,
    preferences: plan?.preferences ?? const PlanPreferences(),
  );
  if (muscles.isEmpty || !context.mounted) return;
  final measured = {
    for (final m in muscles)
      m: measuredPerformance(muscle: m, sessionId: sessionId, history: history, exercises: s.library.profiles),
  };
  final existing = {for (final f in await s.plans.feedback(sessionId: sessionId)) f.muscle: f};
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FeedbackSheet(
      sessionId: sessionId,
      muscles: muscles,
      measured: measured,
      existing: existing,
      services: s,
    ),
  );
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet({
    required this.sessionId,
    required this.muscles,
    required this.measured,
    required this.existing,
    required this.services,
  });

  final String sessionId;
  final List<Muscle> muscles;
  final Map<Muscle, Recommendation<Performance>?> measured;
  final Map<Muscle, MuscleFeedback> existing;
  final AppServices services;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  late final Map<Muscle, (Pump, Recovery, Performance)> _values = {
    for (final m in widget.muscles) m: _initial(m),
  };

  (Pump, Recovery, Performance) _initial(Muscle m) {
    final f = widget.existing[m];
    if (f != null) return (f.pump, f.recovery, f.performance);
    return (Pump.moderate, Recovery.onTime, widget.measured[m]?.value ?? Performance.same);
  }
  bool _saving = false;

  MuscleFeedback _feedback(Muscle m, DateTime at) {
    final (pump, recovery, performance) = _values[m]!;
    return MuscleFeedback(
      sessionId: widget.sessionId,
      muscle: m,
      pump: pump,
      recovery: recovery,
      performance: performance,
      recordedAt: at,
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final now = DateTime.now();
    try {
      await widget.services.plans.saveFeedback([for (final m in widget.muscles) _feedback(m, now)]);
      widget.services.changed();
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se guardó: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (context, scroll) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 16),
                children: [
                  const Text('¿Cómo respondió cada músculo?', style: Gz.titleStyle),
                  const SizedBox(height: 6),
                  const Text(
                    'Tres toques por músculo. Con esto el motor sube, mantiene o baja '
                    'sus series la próxima semana. El rendimiento viene medido de tus series; '
                    'corrígelo si no cuadra.',
                    style: Gz.noteStyle,
                  ),
                  for (final m in widget.muscles) _MuscleBlock(
                    muscle: m,
                    value: _values[m]!,
                    measured: widget.measured[m],
                    step: volumeStep(_feedback(m, DateTime.now())),
                    onChanged: (v) => setState(() => _values[m] = v),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 12),
                child: Row(children: [
                  TextButton(
                    onPressed: _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Omitir'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Guardando…' : 'Guardar valoración'),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      );
}

class _MuscleBlock extends StatelessWidget {
  const _MuscleBlock({
    required this.muscle,
    required this.value,
    required this.measured,
    required this.step,
    required this.onChanged,
  });

  final Muscle muscle;
  final (Pump, Recovery, Performance) value;
  final Recommendation<Performance>? measured;
  final Recommendation<int> step;
  final ValueChanged<(Pump, Recovery, Performance)> onChanged;

  @override
  Widget build(BuildContext context) {
    final (pump, recovery, performance) = value;
    final name = muscle.label[0].toUpperCase() + muscle.label.substring(1);
    final n = step.value;
    final stepColor = n > 0 ? Gz.training : (n < 0 ? Gz.recovery : Gz.muted);

    Widget row<T extends Enum>(String label, List<T> options, T selected, String Function(T) text, ValueChanged<T> pick) =>
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Gz.labelStyle),
            const SizedBox(height: 6),
            Row(children: [
              for (final (i, o) in options.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: ChoiceButton(
                    label: text(o),
                    selected: o == selected,
                    onTap: () => pick(o),
                    semantics: '$name, $label: ${text(o)}',
                  ),
                ),
              ],
            ]),
          ]),
        );

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0x0AFFFFFF),
        borderRadius: BorderRadius.circular(Gz.cardRadius),
        border: Border.all(color: Gz.cardEdge),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(name, style: const TextStyle(fontFamily: Gz.display, fontSize: 21, fontWeight: FontWeight.w700))),
          AnimatedSwitcher(
            duration: Gz.fast,
            child: Text(
              n == 0 ? 'Mantener series' : '${n > 0 ? '+' : ''}$n series',
              key: ValueKey(n),
              style: TextStyle(fontWeight: FontWeight.w800, color: stepColor),
            ),
          ),
        ]),
        row('Bombeo', Pump.values, pump, (p) => p.label, (p) => onChanged((p, recovery, performance))),
        row('Llegaste', Recovery.values, recovery, (r) => switch (r) {
              Recovery.early => 'De sobra',
              Recovery.onTime => 'Justo',
              Recovery.stillSore => 'Con agujetas',
            }, (r) => onChanged((pump, r, performance))),
        row('Rendimiento', Performance.values, performance, (p) => p.label, (p) => onChanged((pump, recovery, p))),
        if (measured case final m?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Medido: ${m.why.summary}', style: Gz.noteStyle),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(step.why.summary, style: Gz.noteStyle),
        ),
      ]),
    );
  }
}
