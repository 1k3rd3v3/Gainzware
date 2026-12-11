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
    var i = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(index: i++, child: WeekStrip(days: p.week, showRoutine: true)),
        const SizedBox(height: Gz.gap),
        Reveal(
          index: i++,
          child: GzCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text('Bloque de ${block.length} semanas', style: Gz.labelStyle)),
                  Text(block.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Gz.accent)),
                ]),
                const SizedBox(height: 14),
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
        Reveal(
          index: i++,
          child: BentoRow(children: [
            StatTile(
              label: 'Adherencia',
              center: true,
              footer: adherence == null ? 'Desde que empezó el bloque' : '${p.doneSoFar} de ${p.plannedSoFar} sesiones',
              child: ProgressRing(
                value: adherence ?? 0,
                color: adherence != null && adherence < 0.85 ? Gz.muted : Gz.accent,
                semanticLabel: adherence == null ? 'Sin sesiones previstas aún' : 'Adherencia ${(adherence * 100).round()} %',
                center: Text(adherence == null ? '—' : '${(adherence * 100).round()} %',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
            StatTile(
              label: 'Series por músculo',
              footer: 'Media planificada · meta ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ValueUnit(decimal(avgSets), '/ sem', size: 32),
                const SizedBox(height: 10),
                _RangeMarker(value: avgSets),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('RUTINAS · ROTAN CON TUS SESIONES', style: Gz.kickerStyle),
        const SizedBox(height: 8),
        for (final (j, r) in p.routines.indexed) ...[
          Reveal(index: i++, child: _RoutineCard(routine: r, isNext: identical(r, p.nextRoutine), plan: p)),
          if (j < p.routines.length - 1) const SizedBox(height: Gz.gap),
        ],
        const SizedBox(height: 20),
        const Text('VOLUMEN PLANIFICADO · SERIES/SEMANA', style: Gz.kickerStyle),
        const SizedBox(height: 8),
        GzCard(
          child: Column(children: [
            VolumeBars(volume: p.volume),
            const SizedBox(height: 8),
            const Text(
              'Cuenta 1 serie para el músculo principal y media para los secundarios. '
              'Por debajo del rango, el músculo crece más lento; muy por encima, cuesta más recuperarse.',
              style: Gz.noteStyle,
            ),
          ]),
        ),
      ],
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
              child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(4))),
            ),
            Positioned(
              left: x(weeklySetsMin),
              width: x(weeklySetsMax) - x(weeklySetsMin),
              top: 3,
              height: 8,
              child: DecoratedBox(decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(4))),
            ),
            Positioned(
              left: (x(value) - 2).clamp(0, c.maxWidth - 4),
              top: 0,
              width: 4,
              height: 14,
              child: DecoratedBox(decoration: BoxDecoration(color: Gz.accent, borderRadius: BorderRadius.circular(2))),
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
        height: 112,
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
                      curve: Curves.easeOutCubic,
                      builder: (context, h, _) => Container(
                        height: h,
                        decoration: BoxDecoration(
                          color: w == block.week
                              ? Gz.accent
                              : w < block.week
                                  ? const Color(0x73F4F4F5)
                                  : const Color(0x1AFFFFFF),
                          borderRadius: BorderRadius.circular(8),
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        borderColor: isNext ? Gz.outline : Gz.edge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(routine.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              if (isNext) const Pill('SIGUIENTE', accent: true),
            ]),
            const SizedBox(height: 6),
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
    final notes = [
      if (slot.replaces case final r?) 'en lugar de ${r.name} (falta equipo)',
      if (slot.absorbs.isNotEmpty) 'incluye las series de ${slot.absorbs.map((a) => a.name).join(', ')}',
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(exercise: e),
      )),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Gz.edge))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name, style: const TextStyle(fontSize: 14)),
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
