import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../plan/plan_setup_screen.dart';
import '../plan/plan_snapshot.dart';
import '../plan/week_strip.dart';
import '../progress/body_summary.dart';
import '../progress/muscle_groups.dart';
import '../session/session_screen.dart';
import '../train/explanation_tile.dart';

class TodayData {
  const TodayData({required this.plan, required this.body, required this.volume, required this.now});

  final PlanSnapshot? plan;
  final BodySummary body;
  final Map<Muscle, double> volume;
  final DateTime now;
}

/// Carga lo que muestra Hoy y guarda la disposición del día.
class TodayController extends ScreenController<TodayData> {
  TodayController(super.services);

  @override
  Future<TodayData> load() async {
    final now = DateTime.now();
    final history = await services.training.activeSets();
    return TodayData(
      plan: await loadPlanSnapshot(services, at: now),
      body: await BodySummary.load(services, at: now),
      volume: weeklyVolume(history: history, exercises: services.library.profiles, monday: startOfWeek(now)),
      now: now,
    );
  }

  Future<String?> saveCheckin(Checkin c) async {
    try {
      await services.plans.saveCheckin(DateTime.now(), c);
      services.changed();
      return null;
    } catch (e) {
      return 'No se guardó: $e';
    }
  }
}

/// Pestaña Hoy: la semana, la sesión que toca y cuatro módulos clave.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.onOpenPlan, required this.onOpenProgress, required this.onOpenSettings});

  final VoidCallback onOpenPlan;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => ControllerScope<TodayController>(
        create: TodayController.new,
        builder: (context, c) {
          final d = c.data!;
          final p = d.plan;
          var i = 0;
          return ListView(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 132),
            children: [
              ScreenHeader(
                kicker: longDate(d.now),
                title: 'Hoy',
                trailing: CircleIconButton(icon: Icons.tune, tooltip: 'Ajustes y datos', onPressed: onOpenSettings),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (p != null) ...[Reveal(index: i++, child: WeekStrip(days: p.week)), const SizedBox(height: Gz.gap)],
                    Reveal(index: i++, child: _SessionHero(plan: p, onOpenPlan: onOpenPlan)),
                    if (p != null && p.isTrainingDay && p.checkin == null) ...[
                      const SizedBox(height: Gz.gap),
                      Reveal(index: i++, child: _CheckinCard(onSave: c.saveCheckin)),
                    ],
                    const SizedBox(height: Gz.gap),
                    Reveal(
                      index: i++,
                      child: BentoRow(children: [
                        _BlockTile(plan: p, onTap: onOpenPlan),
                        _WeightTile(body: d.body, onTap: onOpenProgress),
                      ]),
                    ),
                    const SizedBox(height: Gz.gap),
                    Reveal(
                      index: i++,
                      child: BentoRow(children: [
                        _CaloriesTile(body: d.body, onTap: onOpenProgress),
                        _VolumeTile(volume: d.volume, onTap: onOpenProgress),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

class _SessionHero extends StatelessWidget {
  const _SessionHero({required this.plan, required this.onOpenPlan});

  final PlanSnapshot? plan;
  final VoidCallback onOpenPlan;

  void _start(BuildContext context, {required bool followPlan}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => SessionScreen(followPlan: followPlan)));

  @override
  Widget build(BuildContext context) {
    final p = plan;
    if (p == null) {
      return GzCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SIN PLAN', style: Gz.kickerStyle),
            const SizedBox(height: 4),
            const Text('Crea tu plan', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Elige tus días y tu nivel: el plan te dirá qué entrenar cada día.', style: TextStyle(color: Gz.muted)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlanSetupScreen())),
                  child: const Text('Crear mi plan'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(onPressed: () => _start(context, followPlan: false), child: const Text('Sesión libre')),
            ]),
          ],
        ),
      );
    }
    final routine = p.sessionRoutine;
    final sets = routine.slots.fold(0, (a, s) => a + p.prescriptionFor(s).sets);
    // Estimación para planificar el día: ~1 min por serie más ~2 de
    // descanso, y 5 de calentamiento. Solo informativa.
    final minutes = sets * 3 + 5;
    final rir = routine.slots.isEmpty ? null : p.prescriptionFor(routine.slots.first).targetRir;
    final r = p.readiness;
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Pill(p.block.value.label),
            const Spacer(),
            if (rir != null) Text('RIR $rir', style: Gz.labelStyle),
          ]),
          const SizedBox(height: 14),
          Text(p.isTrainingDay ? 'SESIÓN DE HOY' : 'DESCANSO · PRÓXIMA SESIÓN', style: Gz.kickerStyle),
          const SizedBox(height: 4),
          Text(routine.name, style: const TextStyle(fontSize: 26, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
          const SizedBox(height: 4),
          Text('${routine.slots.length} ejercicios · $sets series · ~$minutes min',
              style: const TextStyle(color: Gz.muted, fontFeatures: [FontFeature.tabularFigures()])),
          if (p.checkin != null) ...[
            const SizedBox(height: 10),
            Text(r.why.summary, style: TextStyle(fontSize: 13, color: r.value.jointWarning ? Gz.warn : Gz.text)),
            ExplanationTile(explanation: r.why),
          ],
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _start(context, followPlan: true),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(p.trainedToday ? 'Continuar' : (p.isTrainingDay ? 'Empezar' : 'Entrenar igual')),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              tooltip: 'Ver rutinas del plan',
              onPressed: onOpenPlan,
              icon: const Icon(Icons.format_list_bulleted),
              style: IconButton.styleFrom(
                fixedSize: const Size.square(52),
                backgroundColor: Gz.surfaceHigh,
                side: const BorderSide(color: Gz.edge),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Cuatro preguntas de 1 a 5. Ajusta el esfuerzo de hoy, no tu progreso.
class _CheckinCard extends StatefulWidget {
  const _CheckinCard({required this.onSave});

  final Future<String?> Function(Checkin) onSave;

  @override
  State<_CheckinCard> createState() => _CheckinCardState();
}

class _CheckinCardState extends State<_CheckinCard> {
  final _values = <String, int>{'sleep': 3, 'energy': 3, 'soreness': 3, 'joints': 3};
  static const _labels = {
    'sleep': ('Sueño', 'mal', 'muy bien'),
    'energy': ('Energía', 'baja', 'alta'),
    'soreness': ('Agujetas', 'muchas', 'ninguna'),
    'joints': ('Articulaciones', 'molestias', 'perfectas'),
  };

  Future<void> _save() async {
    final error = await widget.onSave(Checkin(
      sleep: _values['sleep']!,
      energy: _values['energy']!,
      soreness: _values['soreness']!,
      joints: _values['joints']!,
    ));
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) => GzCard(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Cómo llegas hoy?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            const Text('1 = peor, 5 = mejor. Ajusta el esfuerzo de hoy, no el peso.', style: Gz.noteStyle),
            for (final MapEntry(key: k, value: (label, low, high)) in _labels.entries)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(children: [
                  SizedBox(width: 108, child: Text(label, style: const TextStyle(fontSize: 14))),
                  for (var v = 1; v <= 5; v++)
                    Expanded(
                      child: Center(
                        child: _Dot(
                          value: v,
                          selected: _values[k] == v,
                          semantics: '$label $v${v == 1 ? ' ($low)' : v == 5 ? ' ($high)' : ''}',
                          onTap: () => setState(() => _values[k] = v),
                        ),
                      ),
                    ),
                ]),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _save, child: const Text('Guardar')),
            ),
          ],
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.value, required this.selected, required this.semantics, required this.onTap});

  final int value;
  final bool selected;
  final String semantics;
  final VoidCallback onTap;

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
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? Gz.text : Gz.surfaceHigh,
            ),
            child: Text('$value',
                style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Gz.bg : Gz.muted)),
          ),
        ),
      );
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({required this.plan, required this.onTap});

  final PlanSnapshot? plan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = plan?.block.value;
    final left = b == null ? 0 : b.length - b.week;
    return StatTile(
      label: 'Bloque',
      onTap: onTap,
      center: true,
      footer: b == null
          ? 'Sin plan'
          : b.isDeload
              ? 'Semana de descarga'
              : 'Descarga en $left ${left == 1 ? 'semana' : 'semanas'}',
      child: ProgressRing(
        value: b == null ? 0 : b.week / b.length,
        semanticLabel: b == null ? 'Sin bloque' : 'Semana ${b.week} de ${b.length}',
        center: Text(b == null ? '—' : '${b.week}/${b.length}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
      ),
    );
  }
}

class _WeightTile extends StatelessWidget {
  const _WeightTile({required this.body, required this.onTap});

  final BodySummary body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final trend = body.trendKg;
    final rate = body.rate?.value;
    return StatTile(
      label: 'Peso · tendencia',
      onTap: onTap,
      footer: trend == null ? 'Registra tu peso con +' : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueUnit(trend == null ? '—' : decimal(trend), 'kg', size: 30),
          if (rate != null)
            Text('${rate >= 0 ? '↑' : '↓'} ${decimal(rate.abs(), digits: 2)} %/sem',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: rate >= 0 ? Gz.accent : Gz.muted)),
          const SizedBox(height: 6),
          Sparkline(values: body.recentTrend(), height: 34),
        ],
      ),
    );
  }
}

class _CaloriesTile extends StatelessWidget {
  const _CaloriesTile({required this.body, required this.onTap});

  final BodySummary body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final target = body.target?.value.kcal;
    final left = target == null ? null : target - body.kcalToday;
    return StatTile(
      label: 'Calorías de hoy',
      onTap: onTap,
      footer: target == null
          ? 'Completa tu perfil para tener objetivo'
          : left! > 0
              ? 'Faltan ${thousands(left)} kcal'
              : 'Objetivo cumplido',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueUnit(thousands(body.kcalToday), target == null ? 'kcal' : '/ ${thousands(target)}', size: 26),
          const SizedBox(height: 10),
          MeterBar(value: target == null || target == 0 ? 0 : body.kcalToday / target),
        ],
      ),
    );
  }
}

class _VolumeTile extends StatelessWidget {
  const _VolumeTile({required this.volume, required this.onTap});

  final Map<Muscle, double> volume;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = volume.values.fold(0.0, (a, v) => a + v);
    final groups = MuscleGroup.values;
    final avg = [for (final g in groups) g.averageSets(volume)];
    return StatTile(
      label: 'Series esta semana',
      onTap: onTap,
      footer: 'Por grupo · meta ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ValueUnit(decimal(total), 'series', size: 26),
          const SizedBox(height: 8),
          Semantics(
            label: [for (final (i, g) in groups.indexed) '${g.label} ${decimal(avg[i])}'].join(', '),
            child: MiniBars(
              values: [for (final a in avg) a / weeklySetsMax],
              strong: [for (final a in avg) a >= weeklySetsMin],
              height: 34,
            ),
          ),
        ],
      ),
    );
  }
}
