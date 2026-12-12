import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../../library/planner.dart';
import '../library/exercise_detail_screen.dart';
import '../progress/volume_bars.dart';
import '../train/explanation_tile.dart';
import 'plan_personalize_screen.dart';
import 'plan_setup_screen.dart';
import 'plan_snapshot.dart';
import 'week_strip.dart';

class PlanData {
  const PlanData(this.plan);

  /// null = aún no hay plan.
  final PlanSnapshot? plan;
}

class PlanController extends ScreenController<PlanData> {
  PlanController(super.services);

  @override
  Future<PlanData> load() async => PlanData(await loadPlanSnapshot(services));

  /// Adelanta la descarga a esta semana (señal de fatiga del motor).
  Future<void> deloadNow(PlanSnapshot p) async {
    await services.plans.save(p.settings.copyWith(
      blockStart: blockStartForDeloadNow(now: DateTime.now(), level: p.settings.level),
    ));
    services.changed();
  }
}

/// Pestaña Plan: semana, bloque, adherencia, rutinas y volumen planificado.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) => ControllerScope<PlanController>(
        create: PlanController.new,
        builder: (context, c) {
          final p = c.data!.plan;
          void openSetup() => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PlanSetupScreen(current: p?.settings),
              ));
          final days = (p?.settings.weekdays.toList() ?? <int>[])..sort();
          return ListView(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 132),
            children: [
              ScreenHeader(
                kicker: p == null
                    ? 'Divisiones, bloques y descargas'
                    : '${p.split.name} · ${days.map((d) => weekdayLetters[d - 1]).join(' ')} · ${p.settings.level.label}',
                title: 'Plan',
                trailing: p == null
                    ? null
                    : OutlinedButton(onPressed: openSetup, child: const Text('Cambiar')),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 0),
                child: p == null ? _Empty(onCreate: openSetup) : _Overview(plan: p, onDeloadNow: () => c.deloadNow(p)),
              ),
            ],
          );
        },
      );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Aún no tienes plan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Elige qué días puedes entrenar y tu nivel. El plan te propone una '
              'división, adapta cada ejercicio a tu equipo y organiza bloques de '
              'semanas con su descarga.',
              style: TextStyle(color: Gz.muted, height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onCreate, child: const Text('Crear mi plan')),
          ],
        ),
      );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.plan, required this.onDeloadNow});

  final PlanSnapshot plan;
  final VoidCallback onDeloadNow;

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final block = p.block.value;
    final adherence = p.adherence;
    final trained = [for (final m in Muscle.values) if ((p.volume[m] ?? 0) > 0) p.volume[m]!];
    final avgSets = trained.isEmpty ? 0.0 : trained.reduce((a, b) => a + b) / trained.length;
    final aims = [for (final t in p.targets.values) if (t.priority != MusclePriority.minimum) t.sets];
    final avgTarget = aims.isEmpty ? 0.0 : aims.reduce((a, b) => a + b) / aims.length;
    var i = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(index: i++, child: WeekStrip(days: p.week, showRoutine: true)),
        const SizedBox(height: Gz.gap),
        Reveal(
          index: i++,
          child: GzCard(
            marked: true,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BLOQUE · ${block.length - 1} SEMANAS + DESCARGA', style: Gz.kickerStyle),
                const SizedBox(height: 6),
                if (block.isDeload)
                  Text('Descarga', style: Gz.number(34))
                else
                  Text.rich(TextSpan(children: [
                    TextSpan(text: 'Semana ${block.week}', style: Gz.number(34)),
                    TextSpan(text: '  de ${block.length - 1}', style: Gz.number(20, color: Gz.muted)),
                  ])),
                const SizedBox(height: 2),
                Text(
                  block.isDeload
                      ? 'Mitad de series y más margen: recuperas para el bloque siguiente'
                      : block.length - block.week == 1
                          ? 'La semana que viene toca descarga'
                          : 'Descarga en ${block.length - block.week} semanas',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Gz.training),
                ),
                const SizedBox(height: 18),
                _BlockBars(block: block),
                const SizedBox(height: 12),
                Text(p.block.why.summary, style: const TextStyle(fontSize: 13, color: Gz.muted, height: 1.4)),
                ExplanationTile(explanation: p.block.why),
              ],
            ),
          ),
        ),
        if (p.deload.value && !block.isDeload) ...[
          const SizedBox(height: Gz.gap),
          GzCard(
            borderColor: Gz.warn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Conviene adelantar la descarga',
                    style: TextStyle(color: Gz.warn, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(p.deload.why.summary),
                ExplanationTile(explanation: p.deload.why),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(onPressed: onDeloadNow, child: const Text('Descargar esta semana')),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Gz.gap),
        Reveal(index: i++, child: _FocusCard(plan: p)),
        const SizedBox(height: Gz.gap),
        Reveal(
          index: i++,
          child: GzCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                ProgressRing(
                  value: adherence ?? 0,
                  size: 96,
                  stroke: 10,
                  color: adherence != null && adherence < 0.85 ? Gz.muted : Gz.weight,
                  semanticLabel: adherence == null ? 'Sin sesiones previstas aún' : 'Adherencia ${(adherence * 100).round()} %',
                  center: Text(adherence == null ? '—' : '${(adherence * 100).round()}%', style: Gz.number(22)),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Adherencia', style: Gz.labelStyle),
                      Text(
                        adherence == null ? 'Desde que empezó el bloque' : '${p.doneSoFar} de ${p.plannedSoFar} sesiones',
                        style: Gz.noteStyle,
                      ),
                      const SizedBox(height: 14),
                      const Text('Series por músculo', style: Gz.labelStyle),
                      const SizedBox(height: 4),
                      ValueUnit(decimal(avgSets), '/ sem', size: 26, color: Gz.training),
                      const SizedBox(height: 8),
                      _RangeMarker(value: avgSets),
                      const SizedBox(height: 4),
                      Text('Objetivo medio ${decimal(avgTarget)} (según tus prioridades)', style: Gz.noteStyle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text('RUTINAS · ROTAN CON TUS SESIONES', style: Gz.kickerStyle),
        const SizedBox(height: 8),
        for (final (j, r) in p.routines.indexed) ...[
          Reveal(index: i++, child: _RoutineCard(routine: r, isNext: identical(r, p.nextRoutine), plan: p)),
          if (j < p.routines.length - 1) const SizedBox(height: Gz.gap),
        ],
        const SizedBox(height: 20),
        const Text('VOLUMEN POR PRIORIDAD · SERIES/SEMANA', style: Gz.kickerStyle),
        const SizedBox(height: 8),
        GzCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            VolumeBars(volume: p.volume, targets: p.targets),
            const SizedBox(height: 8),
            const Text(
              'Franja: tu rango según la prioridad. Naranja = Crecer, violeta = Mantener, '
              'gris = Mínimo (solo trabajo indirecto). Cuenta 1 serie para el músculo '
              'principal y media para los secundarios.',
              style: Gz.noteStyle,
            ),
            for (final n in p.build.notes) ...[
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                  n.ruleId == 'plan.short' ? CupertinoIcons.exclamationmark_triangle : CupertinoIcons.wand_stars,
                  size: 16,
                  color: n.ruleId == 'plan.short' ? Gz.kcal : Gz.muted,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(n.summary, style: Gz.noteStyle.copyWith(color: Gz.text))),
              ]),
            ],
          ]),
        ),
      ],
    );
  }
}

/// Tu enfoque: qué crece, cuánto subió el volumen en el bloque y el acceso a
/// Personalizar.
class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.plan});

  final PlanSnapshot plan;

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final prefs = p.settings.preferences;
    final grow = [for (final t in p.targets.values) if (t.priority == MusclePriority.grow) t];
    final offset = grow.isEmpty ? 0.0 : grow.map((t) => t.offset).reduce((a, b) => a + b) / grow.length;
    final facts = [
      prefs.sessionMinutes == null ? 'Sin límite de tiempo' : '${prefs.sessionMinutes} min por sesión',
      if (prefs.joints.isNotEmpty) 'Cuidando ${prefs.joints.map((j) => j.label.toLowerCase()).join(', ')}',
      if (prefs.favorites.isNotEmpty) '${prefs.favorites.length} favoritos',
      if (prefs.banned.isNotEmpty) '${prefs.banned.length} vetados',
    ];
    return GzCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('TU ENFOQUE', style: Gz.kickerStyle)),
            if (!p.block.value.isDeload && grow.isNotEmpty)
              TintPill(
                '${offset >= 0 ? '+' : ''}${decimal(offset)} series en el bloque',
                color: offset >= 0 ? Gz.training : Gz.recovery,
              ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in grow) TintPill(t.muscle.label, color: Gz.training),
            if (grow.isEmpty) const Text('Ningún músculo en Crecer', style: Gz.noteStyle),
          ]),
          const SizedBox(height: 10),
          Text(facts.join(' · '), style: Gz.noteStyle),
          const SizedBox(height: 4),
          Text(
            'Sobrecarga en dos ejes: peso y repeticiones (doble progresión) y series '
            'de los músculos en Crecer, que suben cada semana según tu feedback.',
            style: Gz.noteStyle,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PlanPersonalizeScreen(settings: p.settings),
              )),
              icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 18),
              label: const Text('Personalizar'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra 0–30 con la franja 10–20 y una marca en [value].
class _RangeMarker extends StatelessWidget {
  const _RangeMarker({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        const maxShown = weeklySetsMax * 1.5;
        double x(double v) => (v / maxShown).clamp(0, 1) * c.maxWidth;
        return SizedBox(
          height: 14,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: 0,
              right: 0,
              top: 3,
              height: 8,
              child: DecoratedBox(decoration: BoxDecoration(color: Gz.training.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4))),
            ),
            Positioned(
              left: x(weeklySetsMin),
              width: x(weeklySetsMax) - x(weeklySetsMin),
              top: 3,
              height: 8,
              child: DecoratedBox(decoration: BoxDecoration(color: Gz.training.withValues(alpha: 0.32), borderRadius: BorderRadius.circular(4))),
            ),
            Positioned(
              left: (x(value) - 2).clamp(0, c.maxWidth - 4),
              top: 0,
              width: 4,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Gz.text,
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: const [BoxShadow(color: Color(0x80FFFFFF), blurRadius: 6)],
                ),
              ),
            ),
          ]),
        );
      });
}

class _BlockBars extends StatelessWidget {
  const _BlockBars({required this.block});

  final BlockWeek block;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 128,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var w = 1; w <= block.length; w++) ...[
              if (w > 1) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TweenAnimationBuilder<double>(
                      // El esfuerzo sube semana a semana; la descarga es baja.
                      tween: Tween(begin: 0, end: w == block.length ? 26 : 30.0 + 58 * w / (block.length - 1)),
                      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Gz.slow + Duration(milliseconds: 40 * w),
                      curve: Gz.spring,
                      builder: (context, h, _) => Container(
                        height: h.clamp(0, 104),
                        decoration: BoxDecoration(
                          gradient: w > block.week
                              ? null
                              : LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: w == block.week
                                      ? [Gz.training.withValues(alpha: 0.55), Gz.training]
                                      : [Gz.training.withValues(alpha: 0.18), Gz.training.withValues(alpha: 0.42)],
                                ),
                          color: w > block.week ? Gz.training.withValues(alpha: 0.10) : null,
                          borderRadius: BorderRadius.circular(10),
                          border: w == block.length ? Border.all(color: const Color(0x33FFFFFF)) : null,
                          boxShadow: w == block.week
                              ? [BoxShadow(color: Gz.training.withValues(alpha: 0.45), blurRadius: 16, offset: const Offset(0, 4))]
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      w == block.length ? 'Desc.' : 'S$w',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: w == block.week ? Gz.text : Gz.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.routine, required this.isNext, required this.plan});

  final PlannedRoutine routine;
  final bool isNext;
  final PlanSnapshot plan;

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        borderColor: isNext ? Gz.training.withValues(alpha: 0.45) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(routine.name,
                    style: const TextStyle(fontFamily: Gz.display, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 0)),
              ),
              if (isNext) const Pill('SIGUIENTE', accent: true),
            ]),
            Text(
                '${routine.slots.length} ejercicios · ${routine.slots.fold(0, (a, s) => a + plan.prescriptionFor(s).sets)} series'
                ' · ~${routine.minutes.round()} min',
                style: Gz.noteStyle),
            const SizedBox(height: 8),
            for (final slot in routine.slots) _SlotRow(slot: slot, plan: plan),
            for (final e in routine.skipped)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Text('Sin ${e.name}: no hay sustituto con tu equipo.',
                    style: const TextStyle(color: Gz.warn, fontSize: 12)),
              ),
          ],
        ),
      );
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.slot, required this.plan});

  final PlannedSlot slot;
  final PlanSnapshot plan;

  @override
  Widget build(BuildContext context) {
    final rx = plan.prescriptionFor(slot);
    final e = slot.exercise;
    final explained = slot.notes.any((n) => n.contains('en lugar de') || n.startsWith('Vetaste'));
    final notes = [
      ...slot.notes,
      if (slot.replaces case final r? when !explained) 'en lugar de ${r.name} (falta equipo)',
      if (slot.absorbs.isNotEmpty) 'incluye las series de ${slot.absorbs.map((a) => a.name).join(', ')}',
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(exercise: e),
      )),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x0FFFFFFF)))),
        child: Row(
          children: [
            // Miniatura quieta (pose de giro): reconoces el ejercicio sin leer.
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: const Color(0x0AFFFFFF), borderRadius: BorderRadius.circular(12)),
              child: ExcludeSemantics(child: ExerciseFigure(exercise: e, t: 1, showAngle: false)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(child: Text(e.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
                    if (slot.caution.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      const Icon(CupertinoIcons.bandage, size: 15, color: Gz.kcal, semanticLabel: 'Cuidado con una molestia'),
                    ],
                    if (slot.added) ...[
                      const SizedBox(width: 6),
                      Icon(CupertinoIcons.plus_circle, size: 15, color: Gz.training, semanticLabel: 'Añadido por prioridad'),
                    ],
                  ]),
                  if (notes.isNotEmpty) Text(notes.join(' · '), style: Gz.noteStyle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${rx.sets} × ${rx.repMin}–${rx.repMax}\nRIR ${rx.targetRir}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                color: Gz.muted,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
