import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/device.dart';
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
import 'session_controller.dart';
import 'live_count_panel.dart';
import 'muscle_feedback_sheet.dart';
import 'session_controls.dart';
import 'set_report_card.dart';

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

  /// Cámara abierta dentro de la sesión (en vez de la figura).
  bool _liveCamera = false;

  @override
  void initState() {
    super.initState();
    Device.keepScreenOn(true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= SessionController(Services.of(context), followPlan: widget.followPlan)..load();
  }

  @override
  void dispose() {
    Device.keepScreenOn(false);
    _c?.dispose();
    super.dispose();
  }

  /// Los avisos flotan por encima de los controles de vidrio, no encima.
  EdgeInsets get _above => EdgeInsets.fromLTRB(16, 0, 16, 158 + MediaQuery.paddingOf(context).bottom);

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), margin: _above));

  /// Terminar: primero la valoración por músculo (se puede omitir).
  Future<void> _finish() async {
    final id = _c?.sessionId;
    if (id != null) await showMuscleFeedback(context, sessionId: id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final c = _c!;
    final error = await c.logSet();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error), margin: _above));
      return;
    }
    final record = c.lastRecord;
    record == null ? Device.tapFeedback() : Device.alertFeedback();
    // Celebra desde el botón de guardar (centro de la barra de abajo); un
    // récord, con confeti de todos los colores.
    final size = MediaQuery.sizeOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    celebrate(context, Offset(size.width / 2, size.height - bottom - 60), big: record != null);
    // Con la cámara: resumen hablado y la corrección para la siguiente.
    if (c.lastReport case final report?) {
      final e = c.exercise;
      final lastSet = c.setsToday(e.id).length >= c.prescriptionFor(e.id).sets;
      c.services.voice.say(report.speech(lastSet: lastSet), interrupt: true);
    }
    messenger.showSnackBar(SnackBar(
      content: record == null
          ? const Text('Serie guardada')
          : Row(children: [
              const Icon(CupertinoIcons.rosette, color: Gz.bg, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(record.why.summary)),
            ]),
      duration: const Duration(seconds: 5),
      margin: _above,
      action: SnackBarAction(
        label: 'Deshacer',
        textColor: Gz.bg,
        onPressed: () async {
          final undo = await c.undoLast();
          if (undo != null && mounted) _toast(undo);
        },
      ),
    ));
  }

  Future<void> _edit(WorkSet set, int number) async {
    final c = _c!;
    final e = c.exercise;
    final result = await showSetEditor(
      context,
      set: set,
      ladder: c.ladderFor(e),
      bodyweight: e.loading == Loading.bodyweight,
      number: number,
    );
    final error = switch (result) {
      null => null,
      SetChanged(:final loadKg, :final reps, :final rir) => await c.correctSet(set, loadKg: loadKg, reps: reps, rir: rir),
      SetDeleted() => await c.deleteSet(set),
    };
    if (error != null && mounted) _toast(error);
  }

  Future<void> _addExercise() async {
    final c = _c!;
    final profile = await c.services.profiles.load();
    if (!mounted) return;
    final owned = profile?.activeEquipment ?? AthleteProfile.homeEquipment;
    final e = await pickExercise(context, c.services.library.availableWith(owned));
    if (e != null) c.addExercise(e);
  }

  void _countWithCamera() => setState(() => _liveCamera = !_liveCamera);

  Future<void> _swap() async {
    final c = _c!;
    final options = c.substitutesForCurrent();
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, 4),
              child: Text('Cambiar ${c.exercise.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, 8),
              child: Text(
                'Solo por hoy: el plan no cambia. Ordenados por parecido (mismos músculos y patrón).',
                style: Gz.noteStyle,
              ),
            ),
            if (options.isEmpty)
              const Padding(
                padding: EdgeInsets.all(Gz.gutter),
                child: Text('No hay sustitutos dignos con tu equipo de hoy.', style: TextStyle(color: Gz.muted)),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final e in options.take(8))
                  ListTile(
                    title: Text(e.name),
                    subtitle: Text(e.primary.map((m) => m.label).join(', ')),
                    trailing: e.pattern == c.exercise.pattern ? const Pill('Mismo patrón') : null,
                    onTap: () => Navigator.of(context).pop(e),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
    if (picked != null) c.swapCurrent(picked);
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
                const Positioned.fill(child: LightField(layout: 2)),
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
                                  onEdit: _edit,
                                  onSwap: _swap,
                                  onSave: _save,
                                  liveCamera: _liveCamera && c.exercise.vision != null,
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
                    child: _ControlBar(controller: c, onSave: _save, onFinish: _finish),
                  ),
                  if (c.lastSetAt != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 108 + MediaQuery.paddingOf(context).bottom,
                      child: Center(
                        child: _RestPill(
                          key: ValueKey(c.lastSetAt),
                          since: c.lastSetAt!,
                          target: restTarget(compound: c.exercise.compound).value,
                        ),
                      ),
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
                icon: CupertinoIcons.xmark,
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
              CircleIconButton(icon: CupertinoIcons.list_bullet, tooltip: 'Ejercicios de la sesión', onPressed: onList),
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
                      curve: Gz.spring,
                      height: i == c.index ? 6 : 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: c.isComplete(id)
                            ? Gz.training
                            : i == c.index
                                ? Gz.text
                                : const Color(0x1FFFFFFF),
                        boxShadow: i == c.index
                            ? const [BoxShadow(color: Color(0x66FFFFFF), blurRadius: 8)]
                            : null,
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
  const _ExercisePanel({
    super.key,
    required this.controller,
    required this.onCamera,
    required this.onEdit,
    required this.onSwap,
    required this.liveCamera,
    required this.onSave,
  });

  final SessionController controller;
  final VoidCallback onCamera;
  final VoidCallback onSave;
  final VoidCallback onSwap;
  final bool liveCamera;
  final void Function(WorkSet set, int number) onEdit;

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
        if (liveCamera)
          LiveCountPanel(
            // Nueva serie guardada → conteo desde cero.
            key: ValueKey('${e.id}-${c.lastSavedId}'),
            exercise: e,
            coach: c.coachContext(),
            voice: c.services.voice,
            onReps: c.setReps,
            onReport: (r) => c.pendingReport = r,
            onClose: onCamera,
            onSave: onSave,
          )
        else
          // Escenario: la figura bajo un foco, sin marco de tarjeta.
          SizedBox(
            height: 270,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: RadialGradient(
                        center: const Alignment(0, 0.4),
                        radius: 0.85,
                        colors: [Gz.training.withValues(alpha: 0.16), Gz.training.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: ExerciseFigure(exercise: e)),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Column(children: [
                    if (e.vision != null) ...[
                      CircleIconButton(icon: CupertinoIcons.videocam, tooltip: 'Contar repeticiones con la cámara aquí', onPressed: onCamera),
                      const SizedBox(height: 8),
                    ],
                    CircleIconButton(icon: CupertinoIcons.arrow_right_arrow_left, tooltip: 'Cambiar por otro ejercicio', onPressed: onSwap),
                    const SizedBox(height: 8),
                    CircleIconButton(
                      icon: CupertinoIcons.info_circle,
                      tooltip: 'Técnica completa',
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ExerciseDetailScreen(exercise: e),
                      )),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(e.name, style: const TextStyle(fontFamily: Gz.display, fontSize: 28, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: 0)),
        const SizedBox(height: 4),
        Text(
          [...e.primary, ...e.secondary].map((m) => m.label).join(' · '),
          style: Gz.noteStyle.copyWith(fontSize: 13),
        ),
        if (c.replacedBy(e.id) case final original?)
          Text('En lugar de ${original.name} (solo hoy)', style: Gz.noteStyle.copyWith(fontSize: 13)),
        const SizedBox(height: 14),
        _TargetCard(
          target: target.value,
          bodyweight: bodyweight,
          plan: c.isPlanned(e.id)
              ? 'Plan ${rx.sets} × ${rx.repMin}–${rx.repMax} · RIR ${rx.targetRir}'
              : '${rx.repMin}–${rx.repMax} reps · RIR ${rx.targetRir}',
          e1rm: e1rm == null ? null : 'e1RM ${kg(e1rm.value.kg)}${e1rm.value.isLowerBound ? ' (mín.)' : ''}',
          warmup: warm.isEmpty ? null : warm.map((s) => '${kg(s.loadKg)} × ${s.reps}').join('  ·  '),
        ),
        ExplanationTile(explanation: target.why),
        if (!e.compound && done.length + 1 == rx.sets) ...[
          const Text(
            'Última serie de un aislamiento: si quieres, llega al fallo (RIR 0). '
            'Así la app calibra cómo estimas tu RIR. Es de bajo riesgo en estos ejercicios.',
            style: Gz.noteStyle,
          ),
          const SizedBox(height: 8),
        ],
        _EntryCard(controller: c, setNumber: done.length + 1, planned: rx.sets, bodyweight: bodyweight),
        if (c.lastReportFor(e.id) case final report?) ...[
          const SizedBox(height: 12),
          SetReportCard(report: report),
        ],
        const SizedBox(height: 16),
        _SetsTable(done: done, planned: rx.sets, bodyweight: bodyweight, onEdit: onEdit),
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

/// Lo que el motor propone para esta serie, en grande: es lo primero que
/// buscas entre serie y serie.
class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.target, required this.bodyweight, required this.plan, this.e1rm, this.warmup});

  final NextTarget target;
  final bool bodyweight;
  final String plan;
  final String? e1rm;
  final String? warmup;

  @override
  Widget build(BuildContext context) {
    final t = target;
    final calibrate = t.action == ProgressionAction.calibrate;
    final why = switch (t.action) {
      ProgressionAction.calibrate => 'Primera vez: elige un peso para calibrar',
      ProgressionAction.addReps => 'Suma una repetición',
      ProgressionAction.increaseLoad => 'Sube de peso',
      ProgressionAction.extendRepRange => 'Más repeticiones',
      ProgressionAction.hold => 'Repite',
      ProgressionAction.decreaseLoad => 'Baja de peso',
    };
    return GzCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('OBJETIVO DEL MOTOR', style: Gz.kickerStyle)),
            Text(calibrate ? 'Calibrar' : why, style: Gz.labelStyle.copyWith(color: calibrate ? Gz.muted : Gz.training)),
          ]),
          const SizedBox(height: 10),
          if (!calibrate)
            Semantics(
              label: targetLabel(t, bodyweight),
              excludeSemantics: true,
              child: Text.rich(TextSpan(children: [
                if (t.loadKg != null && !bodyweight) ...[
                  TextSpan(text: decimal(t.loadKg!), style: Gz.number(44, color: Gz.training)),
                  TextSpan(text: ' kg  ', style: Gz.labelStyle.copyWith(fontSize: 16)),
                  TextSpan(text: '× ', style: Gz.number(28, color: Gz.muted)),
                ],
                TextSpan(text: '${t.targetReps}', style: Gz.number(44)),
                TextSpan(text: ' reps', style: Gz.labelStyle.copyWith(fontSize: 16)),
              ])),
            )
          else
            Text(why, style: const TextStyle(fontFamily: Gz.display, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Pill(plan),
            if (e1rm != null) TintPill(e1rm!, color: Gz.strength),
          ]),
          if (warmup != null) ...[
            const SizedBox(height: 10),
            Text('Calentamiento: $warmup', style: Gz.noteStyle.copyWith(fontSize: 13)),
          ],
        ],
      ),
    );
  }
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(setNumber > planned ? 'SERIE EXTRA' : 'SERIE $setNumber DE $planned', style: Gz.kickerStyle),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: ValueStepper(
                label: 'Peso',
                value: bodyweight ? 'Corporal' : decimal(c.draftLoad),
                unit: bodyweight ? '' : 'kg',
                onMinus: bodyweight ? null : () => c.stepLoad(-1),
                onPlus: bodyweight ? null : () => c.stepLoad(1),
              ),
            ),
            const SizedBox(width: Gz.gap),
            Expanded(
              child: ValueStepper(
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
          RirSelector(value: c.draftRir, onChanged: c.setRir),
        ],
      ),
    );
  }
}

class _SetsTable extends StatelessWidget {
  const _SetsTable({required this.done, required this.planned, required this.bodyweight, required this.onEdit});

  final List<WorkSet> done;
  final int planned;
  final bool bodyweight;
  final void Function(WorkSet set, int number) onEdit;

  @override
  Widget build(BuildContext context) {
    final rows = done.length > planned ? done.length : planned;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Text('SERIES DE HOY', style: Gz.kickerStyle),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              done.isEmpty ? '' : 'Toca una para corregirla',
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Gz.noteStyle.copyWith(fontSize: 11),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        for (var i = 0; i < rows; i++) ...[
          _SetRow(
            number: i + 1,
            set: i < done.length ? done[i] : null,
            bodyweight: bodyweight,
            onTap: i < done.length ? () => onEdit(done[i], i + 1) : null,
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({required this.number, required this.set, required this.bodyweight, this.onTap});

  final int number;
  final WorkSet? set;
  final bool bodyweight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final w = set;
    final num = Gz.number(17);
    final row = AnimatedContainer(
      duration: Gz.medium,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: w == null ? const Color(0x08FFFFFF) : Gz.training.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: w == null ? const Color(0x0FFFFFFF) : Gz.training.withValues(alpha: 0.22)),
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
            color: w == null ? Colors.transparent : Gz.training,
            border: w == null ? Border.all(color: const Color(0x2EFFFFFF), width: 1.5) : null,
            boxShadow: w == null ? null : [BoxShadow(color: Gz.training.withValues(alpha: 0.5), blurRadius: 10)],
          ),
          child: w == null ? null : const Icon(CupertinoIcons.checkmark, size: 16, color: Gz.bg),
        ),
      ]),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: 'Corregir serie $number',
      child: PressableScale(onTap: onTap, child: row),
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
      radius: 22,
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        height: 56,
        child: Row(children: [
          IconButton(
            tooltip: 'Ejercicio anterior',
            onPressed: c.index > 0 ? c.previous : null,
            icon: const Icon(CupertinoIcons.backward_end),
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
            icon: Icon(complete ? CupertinoIcons.plus : CupertinoIcons.forward_end),
            iconSize: 26,
          ),
        ]),
      ),
    );
  }
}

/// Descanso desde la última serie frente al objetivo del ejercicio. Al
/// llegar al objetivo vibra una vez y se pinta de verde (listo).
class _RestPill extends StatefulWidget {
  const _RestPill({super.key, required this.since, required this.target});

  final DateTime since;
  final Duration target;

  @override
  State<_RestPill> createState() => _RestPillState();
}

class _RestPillState extends State<_RestPill> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  bool _alerted = false;

  void _tick() {
    final done = DateTime.now().difference(widget.since) >= widget.target;
    if (done && !_alerted) {
      _alerted = true;
      Device.alertFeedback();
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _timer; // arranca el cronómetro
    _alerted = DateTime.now().difference(widget.since) >= widget.target;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.since);
    final ready = elapsed >= widget.target;
    final progress = (elapsed.inMilliseconds / widget.target.inMilliseconds).clamp(0.0, 1.0);
    const num = [FontFeature.tabularFigures()];
    return Semantics(
      liveRegion: true,
      label: ready ? 'Descanso cumplido' : 'Descanso ${clock(elapsed)} de ${clock(widget.target)}',
      excludeSemantics: true,
      child: Glass(
        radius: 999,
        padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              color: Gz.recovery,
              backgroundColor: Gz.recovery.withValues(alpha: 0.18),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            ready ? 'Listo · ${clock(elapsed)}' : 'Descanso ${clock(elapsed)} / ${clock(widget.target)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ready ? Gz.weight : Gz.text,
              fontFeatures: num,
            ),
          ),
        ]),
      ),
    );
  }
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
            FilledButton.icon(onPressed: onAdd, icon: const Icon(CupertinoIcons.plus), label: const Text('Agregar ejercicio')),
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
                      c.isComplete(id) ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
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
            child: OutlinedButton.icon(onPressed: onAdd, icon: const Icon(CupertinoIcons.plus), label: const Text('Agregar ejercicio')),
          ),
        ],
      ),
    );
  }
}
