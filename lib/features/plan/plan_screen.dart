import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../engine/engine.dart';
import '../../library/planner.dart';
import '../library/exercise_detail_screen.dart';
import '../train/explanation_tile.dart';
import 'plan_setup_screen.dart';
import 'plan_snapshot.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  AppServices? _services;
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
    final plan = await loadPlanSnapshot(_services!);
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _loading = false;
    });
  }

  void _openSetup() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PlanSetupScreen(current: _plan?.settings),
      ));

  Future<void> _deloadNow(PlanSnapshot p) async {
    final s = _services!;
    await s.plans.save(p.settings.copyWith(
      blockStart: blockStartForDeloadNow(now: DateTime.now(), level: p.settings.level),
    ));
    s.changed();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final p = _plan;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan'),
        actions: [
          if (p != null) TextButton(onPressed: _openSetup, child: const Text('Cambiar')),
        ],
      ),
      body: p == null ? _Empty(onCreate: _openSetup) : _Overview(plan: p, onDeloadNow: () => _deloadNow(p)),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Aún no tienes plan', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Elige qué días puedes entrenar y tu nivel. El plan te propone una '
            'división, adapta cada ejercicio a tu equipo y organiza bloques de '
            'semanas con su descarga.',
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: onCreate, child: const Text('Crear mi plan')),
        ],
      );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.plan, required this.onDeloadNow});

  final PlanSnapshot plan;
  final VoidCallback onDeloadNow;

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final theme = Theme.of(context);
    final block = p.block.value;
    final days = p.settings.weekdays.toList()..sort();
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.split.name, style: theme.textTheme.titleMedium),
              Text(
                '${days.map((d) => weekdayLetters[d - 1]).join(' · ')}  ·  ${p.settings.level.label}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SectionLabel('Esta semana'),
        _WeekStrip(days: p.week),
        SectionLabel('Bloque · ${block.label}'),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BlockBars(block: block),
                const SizedBox(height: 12),
                Text(p.block.why.summary),
                ExplanationTile(explanation: p.block.why),
              ],
            ),
          ),
        ),
        if (p.deload.value && !block.isDeload)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Gz.radius),
              side: const BorderSide(color: Gz.warn),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
          ),
        const SectionLabel('Rutinas'),
        for (final (i, r) in p.routines.indexed)
          _RoutineCard(
            routine: r,
            isNext: identical(r, p.nextRoutine),
            letter: String.fromCharCode(65 + i),
            plan: p,
          ),
        SectionLabel('Volumen planificado',
            trailing: Text('series/semana · rango ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}',
                style: theme.textTheme.bodySmall)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final m in Muscle.values) _VolumeBar(muscle: m, sets: p.volume[m] ?? 0),
                const SizedBox(height: 8),
                Text(
                  'Cuenta 1 serie para el músculo principal y media para los '
                  'secundarios. Por debajo del rango, el músculo crece más lento; '
                  'muy por encima, cuesta más recuperarse.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.days});
  final List<PlanDay> days;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            for (final d in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _DayCell(day: d),
                ),
              ),
          ],
        ),
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day});
  final PlanDay day;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, mark) = switch (day.status) {
      DayStatus.done => (Gz.text, Gz.bg, Gz.text, '✓'),
      DayStatus.today => (Gz.surfaceHigh, Gz.text, Gz.text, 'Hoy'),
      DayStatus.planned => (Gz.surface, Gz.text, Gz.edge, '•'),
      DayStatus.missed => (Gz.bg, Gz.dim, Gz.edge, '–'),
      DayStatus.rest => (Gz.bg, Gz.dim, Gz.bg, ''),
    };
    final routine = day.routine?.name;
    return Semantics(
      label: '${weekdayNames[day.date.weekday - 1]}: ${switch (day.status) {
        DayStatus.done => 'entrenado',
        DayStatus.today => 'hoy, ${routine ?? ''}',
        DayStatus.planned => 'previsto, ${routine ?? ''}',
        DayStatus.missed => 'no entrenado',
        DayStatus.rest => 'descanso',
      }}',
      child: Container(
        height: 74,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(weekdayLetters[day.date.weekday - 1],
                style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
            Text(mark, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
            Text(
              routine == null ? '' : _short(routine),
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(color: day.status == DayStatus.done ? fg : Gz.muted, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  /// Abreviatura que cabe en la celda sin confundir rutinas:
  /// "Cuerpo completo A" → "Cue A", "Pierna B" → "Pie B", "Empuje" → "Empuje".
  static String _short(String name) {
    final parts = name.split(' ');
    final first = parts.first;
    if (parts.length > 1 && parts.last.length == 1) {
      return '${first.substring(0, first.length < 3 ? first.length : 3)} ${parts.last}';
    }
    return first.length <= 6 ? first : first.substring(0, 6);
  }
}

class _BlockBars extends StatelessWidget {
  const _BlockBars({required this.block});
  final BlockWeek block;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var w = 1; w <= block.length; w++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      // El esfuerzo sube semana a semana; la descarga es baja.
                      height: w == block.length ? 18 : 24.0 + 8 * w,
                      decoration: BoxDecoration(
                        color: w == block.week
                            ? Gz.text
                            : w < block.week
                                ? Gz.dim
                                : Gz.surfaceHigh,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      w == block.length ? 'Desc.' : 'S$w',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: w == block.week ? FontWeight.w700 : FontWeight.w500,
                        color: w == block.week ? Gz.text : Gz.dim,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({required this.routine, required this.isNext, required this.letter, required this.plan});

  final PlannedRoutine routine;
  final bool isNext;
  final String letter;
  final PlanSnapshot plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Gz.radius),
        side: BorderSide(color: isNext ? Gz.outline : Gz.edge),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(routine.name, style: theme.textTheme.titleMedium)),
                if (isNext)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Gz.text, borderRadius: BorderRadius.circular(20)),
                    child: const Text('Siguiente',
                        style: TextStyle(color: Gz.bg, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final slot in routine.slots) _SlotRow(slot: slot, plan: plan),
            for (final e in routine.skipped)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Sin ${e.name}: no hay sustituto con tu equipo.',
                    style: const TextStyle(color: Gz.warn, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }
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
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(exercise: e),
      )),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (notes.isNotEmpty)
                    Text(notes.join(' · '), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${rx.sets} × ${rx.repMin}–${rx.repMax}\nRIR ${rx.targetRir}',
              textAlign: TextAlign.right,
              style: const TextStyle(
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

class _VolumeBar extends StatelessWidget {
  const _VolumeBar({required this.muscle, required this.sets});

  final Muscle muscle;
  final double sets;

  @override
  Widget build(BuildContext context) {
    const maxShown = weeklySetsMax * 1.4;
    final status = assessWeeklyVolume(muscle, sets).value;
    final color = switch (status) {
      VolumeStatus.belowRange => Gz.dim,
      VolumeStatus.inRange => Gz.text,
      VolumeStatus.aboveRange => Gz.warn,
    };
    final n = sets % 1 == 0 ? sets.toInt().toString() : sets.toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 112, child: Text(muscle.label, style: const TextStyle(fontSize: 13))),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              double x(double v) => (v / maxShown).clamp(0, 1) * c.maxWidth;
              return SizedBox(
                height: 10,
                child: Stack(
                  children: [
                    Container(decoration: BoxDecoration(color: Gz.surfaceHigh, borderRadius: BorderRadius.circular(5))),
                    // Rango óptimo, marcado como una franja.
                    Positioned(
                      left: x(weeklySetsMin),
                      width: x(weeklySetsMax) - x(weeklySetsMin),
                      top: 0,
                      bottom: 0,
                      child: Container(color: Gz.outline),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                      width: x(sets),
                      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
                    ),
                  ],
                ),
              );
            }),
          ),
          SizedBox(
            width: 36,
            child: Text(n,
                textAlign: TextAlign.right,
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
  }
}
