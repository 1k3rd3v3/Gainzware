import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../library/exercise_detail_screen.dart';
import '../train/exercise_picker.dart';
import '../train/explanation_tile.dart';
import '../vision_lab/vision_lab_screen.dart';
import 'session_controller.dart';

/// Sesión en curso: figura de técnica, objetivo del motor, la serie que vas
/// a guardar y las hechas. Los controles flotan en vidrio abajo.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, this.followPlan = true});

  final bool followPlan;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  SessionController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= SessionController(Services.of(context), followPlan: widget.followPlan)..load();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    final error = await _c!.logSet();
    if (error != null && mounted) _toast(error);
  }

  Future<void> _addExercise() async {
    final c = _c!;
    final profile = await c.services.profiles.load();
    if (!mounted) return;
    final owned = profile?.equipment ?? AthleteProfile.homeEquipment;
    final e = await pickExercise(context, c.services.library.availableWith(owned));
    if (e != null) c.addExercise(e);
  }

  Future<void> _countWithCamera() async {
    final c = _c!;
    final reps = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => VisionLabScreen(
        library: c.services.library,
        initialExerciseId: c.exercise.id,
        returnsReps: true,
      ),
    ));
    if (reps != null) c.setReps(reps);
  }

  void _openList() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => _ExerciseListSheet(controller: _c!, onAdd: () {
          Navigator.of(context).pop();
          _addExercise();
        }),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListenableBuilder(
          listenable: _c!,
          builder: (context, _) {
            final c = _c!;
            if (c.loading) return const Center(child: CircularProgressIndicator());
            return Stack(
              children: [
                const Positioned.fill(child: AmbientGlow(alignment: Alignment(0.2, -1.2))),
                SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _TopBar(controller: c, onList: _openList),
                      Expanded(
                        child: c.isEmpty
                            ? _EmptySession(onAdd: _addExercise)
                            : AnimatedSwitcher(
                                duration: Gz.medium,
                                switchInCurve: Curves.easeOutCubic,
                                transitionBuilder: (child, a) => FadeTransition(
                                  opacity: a,
                                  child: SlideTransition(
                                    position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(a),
                                    child: child,
                                  ),
                                ),
                                child: _ExercisePanel(
                                  key: ValueKey(c.exercise.id),
                                  controller: c,
                                  onCamera: _countWithCamera,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                if (!c.isEmpty) ...[
                  Positioned(
                    left: Gz.gutter,
                    right: Gz.gutter,
                    bottom: 24 + MediaQuery.paddingOf(context).bottom,
                    child: _ControlBar(controller: c, onSave: _save, onFinish: () => Navigator.of(context).pop()),
                  ),
                  if (c.lastSetAt != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 108 + MediaQuery.paddingOf(context).bottom,
                      child: Center(child: _RestPill(since: c.lastSetAt!)),
                    ),
                ],
              ],
            );
          },
        ),
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller, required this.onList});

  final SessionController controller;
  final VoidCallback onList;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final title = c.routine?.name ?? 'Entrenamiento libre';
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gz.gutter, 8, Gz.gutter, 0),
      child: Column(
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: Icons.close,
                tooltip: 'Salir de la sesión',
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    _Ticking(builder: () {
                      final elapsed = clock(DateTime.now().difference(c.startedAt));
                      return c.isEmpty ? elapsed : '$elapsed · ejercicio ${c.index + 1} de ${c.exerciseIds.length}';
                    }, style: Gz.noteStyle),
                  ],
                ),
              ),
              CircleIconButton(icon: Icons.format_list_bulleted, tooltip: 'Ejercicios de la sesión', onPressed: onList),
            ],
          ),
          if (!c.isEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, id) in c.exerciseIds.indexed) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: Gz.medium,
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: c.isComplete(id)
                            ? Gz.accent
                            : i == c.index
                                ? Gz.text
                                : const Color(0x1FFFFFFF),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ExercisePanel extends StatelessWidget {
  const _ExercisePanel({super.key, required this.controller, required this.onCamera});

  final SessionController controller;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final e = c.exercise;
    final rx = c.prescriptionFor(e.id);
    final target = c.targetFor(e);
    final e1rm = c.e1rmFor(e);
    final warm = c.warmupsFor(e);
    final done = c.setsToday(e.id);
    final bodyweight = e.loading == Loading.bodyweight;

    return ListView(
      padding: EdgeInsets.fromLTRB(Gz.gutter, 16, Gz.gutter, 200 + MediaQuery.paddingOf(context).bottom),
      children: [
        GzCard(
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: 280,
            child: Stack(
              children: [
                Positioned.fill(child: ExerciseFigure(exercise: e)),
                const Positioned(left: 14, top: 14, child: Pill('Guía de técnica')),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Row(children: [
                    if (e.vision != null)
                      IconButton(
                        tooltip: 'Contar repeticiones con la cámara',
                        icon: const Icon(Icons.videocam_outlined),
                        onPressed: onCamera,
                      ),
                    IconButton(
                      tooltip: 'Técnica completa',
                      icon: const Icon(Icons.info_outline),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ExerciseDetailScreen(exercise: e),
                      )),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(e.name, style: const TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
        const SizedBox(height: 2),
        Text(
          [...e.primary, ...e.secondary].map((m) => m.label).join(' · '),
          style: Gz.noteStyle.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Pill(c.isPlanned(e.id) ? 'Plan ${rx.sets} × ${rx.repMin}–${rx.repMax} · RIR ${rx.targetRir}'
              : '${rx.repMin}–${rx.repMax} reps · RIR ${rx.targetRir}'),
          if (e1rm != null) Pill('e1RM ${kg(e1rm.value.kg)}${e1rm.value.isLowerBound ? ' (mín.)' : ''}'),
        ]),
        const SizedBox(height: 12),
        Text(targetLabel(target.value, bodyweight), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        if (warm.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Calentamiento: ${warm.map((s) => '${kg(s.loadKg)} × ${s.reps}').join('  ·  ')}',
              style: Gz.noteStyle.copyWith(fontSize: 13)),
        ],
        ExplanationTile(explanation: target.why),
        _EntryCard(controller: c, setNumber: done.length + 1, planned: rx.sets, bodyweight: bodyweight),
        const SizedBox(height: 16),
        _SetsTable(done: done, planned: rx.sets, bodyweight: bodyweight),
      ],
    );
  }
}

/// "Objetivo: 9 kg × 10 reps (suma una)".
String targetLabel(NextTarget t, bool bodyweight) {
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

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.controller, required this.setNumber, required this.planned, required this.bodyweight});

  final SessionController controller;
  final int setNumber;
  final int planned;
  final bool bodyweight;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return GzCard(
      borderColor: Gz.outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(setNumber > planned ? 'SERIE EXTRA' : 'SERIE $setNumber DE $planned', style: Gz.kickerStyle),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: _Stepper(
                label: 'Peso',
                value: bodyweight ? 'Corporal' : decimal(c.draftLoad),
                unit: bodyweight ? '' : 'kg',
                onMinus: bodyweight ? null : () => c.stepLoad(-1),
                onPlus: bodyweight ? null : () => c.stepLoad(1),
              ),
            ),
            const SizedBox(width: Gz.gap),
            Expanded(
              child: _Stepper(
                label: 'Reps',
                value: '${c.draftReps}',
                unit: '',
                onMinus: c.draftReps > 0 ? () => c.stepReps(-1) : null,
                onPlus: () => c.stepReps(1),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          const Text('RIR: repeticiones que te quedaban', style: Gz.labelStyle),
          const SizedBox(height: 8),
          Row(children: [
            for (final (i, v) in const <int?>[0, 1, 2, 3, 4, null].indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _Choice(
                  label: v == null ? '?' : (v == 4 ? '4+' : '$v'),
                  selected: c.draftRir == v,
                  onTap: () => c.setRir(v),
                  semantics: v == null ? 'RIR desconocido' : 'RIR $v',
                ),
              ),
            ],
          ]),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.unit, this.onMinus, this.onPlus});

  final String label;
  final String value;
  final String unit;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => Container(
        height: 64,
        decoration: BoxDecoration(color: Gz.surfaceHigh, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          IconButton(tooltip: 'Menos $label', onPressed: onMinus, icon: const Icon(Icons.remove)),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label, style: Gz.noteStyle.copyWith(fontSize: 11)),
              AnimatedSwitcher(
                duration: Gz.fast,
                transitionBuilder: (child, a) => ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: child)),
                child: ValueUnit(value, unit, key: ValueKey(value), size: 22),
              ),
            ]),
          ),
          IconButton(tooltip: 'Más $label', onPressed: onPlus, icon: const Icon(Icons.add)),
        ]),
      );
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap, required this.semantics});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String semantics;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: semantics,
        excludeSemantics: true,
        child: PressableScale(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Gz.fast,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Gz.text : Gz.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label,
                style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Gz.bg : Gz.text)),
          ),
        ),
      );
}

class _SetsTable extends StatelessWidget {
  const _SetsTable({required this.done, required this.planned, required this.bodyweight});

  final List<WorkSet> done;
  final int planned;
  final bool bodyweight;

  @override
  Widget build(BuildContext context) {
    final rows = done.length > planned ? done.length : planned;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SERIES DE HOY', style: Gz.kickerStyle),
        const SizedBox(height: 8),
        for (var i = 0; i < rows; i++) ...[
          _SetRow(number: i + 1, set: i < done.length ? done[i] : null, bodyweight: bodyweight),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({required this.number, required this.set, required this.bodyweight});

  final int number;
  final WorkSet? set;
  final bool bodyweight;

  @override
  Widget build(BuildContext context) {
    final w = set;
    const num = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]);
    return AnimatedContainer(
      duration: Gz.medium,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Gz.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Gz.edge),
      ),
      child: Row(children: [
        SizedBox(width: 28, child: Text('$number', style: num.copyWith(color: Gz.muted))),
        Expanded(
          child: w == null
              ? const Text('pendiente', style: TextStyle(color: Gz.dim))
              : Text('${bodyweight ? 'corporal' : kg(w.loadKg)} × ${w.reps}', style: num),
        ),
        if (w?.rir != null) Text('RIR ${w!.rir}', style: Gz.noteStyle.copyWith(fontSize: 13)),
        const SizedBox(width: 12),
        AnimatedContainer(
          duration: Gz.medium,
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: w == null ? Colors.transparent : Gz.accent,
            border: w == null ? Border.all(color: const Color(0x2EFFFFFF), width: 1.5) : null,
          ),
          child: w == null ? null : const Icon(Icons.check, size: 16, color: Gz.bg),
        ),
      ]),
    );
  }
}

class _ControlBar extends StatelessWidget {
  const _ControlBar({required this.controller, required this.onSave, required this.onFinish});

  final SessionController controller;
  final VoidCallback onSave;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final e = c.exercise;
    final complete = c.isComplete(e.id);
    final last = c.index == c.exerciseIds.length - 1;
    final allDone = c.exerciseIds.every(c.isComplete);
    final bodyweight = e.loading == Loading.bodyweight;
    final (label, action) = switch ((complete, last, allDone)) {
      (true, _, true) => ('Terminar sesión', onFinish),
      (true, false, _) => ('Siguiente ejercicio', c.next),
      _ => (
          c.saving ? 'Guardando…' : 'Guardar · ${bodyweight ? '' : '${decimal(c.draftLoad)} kg × '}${c.draftReps}',
          c.saving ? null : onSave
        ),
    };
    return Glass(
      radius: 36,
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        height: 56,
        child: Row(children: [
          IconButton(
            tooltip: 'Ejercicio anterior',
            onPressed: c.index > 0 ? c.previous : null,
            icon: const Icon(Icons.skip_previous_rounded),
            iconSize: 26,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FilledButton(
              onPressed: action,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              child: AnimatedSwitcher(
                duration: Gz.fast,
                child: Text(label, key: ValueKey(label), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: complete ? 'Guardar una serie extra' : 'Siguiente ejercicio',
            onPressed: complete ? onSave : (last ? null : c.next),
            icon: Icon(complete ? Icons.add_rounded : Icons.skip_next_rounded),
            iconSize: 26,
          ),
        ]),
      ),
    );
  }
}

/// Tiempo de descanso desde la última serie.
class _RestPill extends StatelessWidget {
  const _RestPill({required this.since});

  final DateTime since;

  @override
  Widget build(BuildContext context) => Glass(
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: _Ticking(
          builder: () => 'Descanso ${clock(DateTime.now().difference(since))}',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
        ),
      );
}

/// Texto que se reconstruye cada segundo (cronómetros). Solo él se redibuja.
class _Ticking extends StatefulWidget {
  const _Ticking({required this.builder, required this.style});

  final String Function() builder;
  final TextStyle style;

  @override
  State<_Ticking> createState() => _TickingState();
}

class _TickingState extends State<_Ticking> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(widget.builder(), style: widget.style);
}

class _EmptySession extends StatelessWidget {
  const _EmptySession({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Gz.gutter),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Sesión libre', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Agrega un ejercicio. El motor te dirá qué peso y cuántas repeticiones hacer, y por qué.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Gz.muted),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Agregar ejercicio')),
          ],
        ),
      );
}

class _ExerciseListSheet extends StatelessWidget {
  const _ExerciseListSheet({required this.controller, required this.onAdd});

  final SessionController controller;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, 8),
            child: Text('Ejercicios de la sesión', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (i, id) in c.exerciseIds.indexed)
                  ListTile(
                    selected: i == c.index,
                    selectedColor: Gz.text,
                    leading: Icon(
                      c.isComplete(id) ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: c.isComplete(id) ? Gz.accent : Gz.dim,
                    ),
                    title: Text(c.services.library.byId[id]!.name),
                    trailing: Text('${c.setsToday(id).length}/${c.prescriptionFor(id).sets}',
                        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                    onTap: () {
                      c.select(i);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Gz.gutter),
            child: OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Agregar ejercicio')),
          ),
        ],
      ),
    );
  }
}
