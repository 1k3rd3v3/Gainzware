import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../data/backup_reminder.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../plan/plan_setup_screen.dart';
import '../plan/plan_snapshot.dart';
import '../plan/week_strip.dart';
import '../progress/body_summary.dart';
import '../progress/muscle_groups.dart';
import '../progress/weekly_summary.dart';
import '../quick_log/quick_log_sheet.dart';
import '../session/session_screen.dart';
import '../train/explanation_tile.dart';

class TodayData {
  const TodayData({
    required this.plan,
    required this.body,
    required this.volume,
    required this.now,
    required this.lastExport,
    required this.backupDue,
    required this.weekly,
    required this.nextWeek,
    required this.hasWeights,
    required this.sleepHours,
  });

  final PlanSnapshot? plan;
  final BodySummary body;
  final Map<Muscle, double> volume;
  final DateTime now;

  /// Último respaldo exportado y si toca recordarlo.
  final DateTime? lastExport;
  final bool backupDue;

  /// Resumen semanal: el domingo, de esta semana; el lunes, de la pasada.
  /// null los demás días.
  final WeeklySummary? weekly;

  /// Qué toca la semana siguiente del bloque (con plan).
  final BlockWeek? nextWeek;
  final bool hasWeights;

  /// Sueño de anoche medido por el reloj (Health Connect), si lo hay.
  final double? sleepHours;

  /// Falta algo del primer arranque (perfil, plan o primer pesaje).
  bool get needsSetup => body.profile == null || plan == null || !hasWeights;
}

/// Carga lo que muestra Hoy y guarda la disposición del día.
class TodayController extends ScreenController<TodayData> {
  TodayController(super.services);

  @override
  Future<TodayData> load() async {
    final now = DateTime.now();
    final history = await services.training.activeSets();
    final body = await BodySummary.load(services, at: now);
    final lastExport = await services.backupReminder.lastExport();
    final plan = await loadPlanSnapshot(services, at: now);
    final monday = startOfWeek(now);
    final reviewMonday = switch (now.weekday) {
      DateTime.sunday => monday,
      DateTime.monday => DateTime(monday.year, monday.month, monday.day - 7),
      _ => null,
    };
    return TodayData(
      plan: plan,
      body: body,
      volume: weeklyVolume(history: history, exercises: services.library.profiles, monday: startOfWeek(now)),
      now: now,
      lastExport: lastExport,
      weekly: reviewMonday == null
          ? null
          : buildWeeklySummary(
              monday: reviewMonday,
              history: history,
              exercises: services.library.profiles,
              weekdays: plan?.settings.weekdays ?? const {},
              trend: body.trend,
            ),
      nextWeek: plan == null
          ? null
          : blockWeek(
              blockStart: plan.settings.blockStart,
              now: DateTime(monday.year, monday.month, monday.day + 7),
              level: plan.settings.level,
            ).value,
      hasWeights: body.weights.isNotEmpty,
      sleepHours: (await services.health.peek(now))?.sleepHours,
      backupDue: BackupReminder.isDue(
        last: lastExport,
        now: now,
        hasData: history.isNotEmpty || body.weights.isNotEmpty,
      ),
    );
  }

  /// Cambia entre casa y gimnasio: el plan se regenera con ese equipo.
  Future<void> setLocation(TrainingLocation l) async {
    final p = data?.body.profile;
    if (p == null || p.location == l) return;
    await services.profiles.save(p.copyWith(location: l));
    services.changed();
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

/// Pestaña Hoy: la semana, la sesión que toca (protagonista), el peso a lo
/// ancho y una fila compacta de señales: bloque, calorías y series.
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
                    if (d.needsSetup) ...[
                      Reveal(index: i++, child: _SetupCard(data: d, onOpenSettings: onOpenSettings)),
                      const SizedBox(height: Gz.gap),
                    ],
                    if (d.weekly case final w?) ...[
                      Reveal(index: i++, child: _WeeklyCard(summary: w, next: d.nextWeek)),
                      const SizedBox(height: Gz.gap),
                    ],
                    if (d.backupDue) ...[
                      Reveal(index: i++, child: _BackupCard(last: d.lastExport, now: d.now, onExport: onOpenSettings)),
                      const SizedBox(height: Gz.gap),
                    ],
                    if (p != null) ...[Reveal(index: i++, child: WeekStrip(days: p.week)), const SizedBox(height: Gz.gap)],
                    if (d.body.profile case final profile? when profile.gymEquipment.isNotEmpty) ...[
                      Reveal(
                        index: i++,
                        child: SegmentedButton<TrainingLocation>(
                          showSelectedIcon: false,
                          segments: [
                            for (final l in TrainingLocation.values)
                              ButtonSegment(
                                value: l,
                                label: Text(l.label),
                                icon: Icon(l == TrainingLocation.home ? Icons.home_outlined : Icons.fitness_center),
                              ),
                          ],
                          selected: {profile.location},
                          onSelectionChanged: (s) => c.setLocation(s.first),
                        ),
                      ),
                      const SizedBox(height: Gz.gap),
                    ],
                    Reveal(index: i++, child: _SessionHero(plan: p, onOpenPlan: onOpenPlan)),
                    if (p != null && p.isTrainingDay && p.checkin == null) ...[
                      const SizedBox(height: Gz.gap),
                      Reveal(index: i++, child: _CheckinCard(onSave: c.saveCheckin, sleepHours: d.sleepHours)),
                    ],
                    const SizedBox(height: Gz.gap),
                    Reveal(index: i++, child: _WeightPanel(body: d.body, onTap: onOpenProgress)),
                    const SizedBox(height: Gz.gap),
                    Reveal(
                      index: i++,
                      child: _SignalsRow(plan: p, body: d.body, volume: d.volume, onPlan: onOpenPlan, onProgress: onOpenProgress),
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
    final first = routine.slots.isEmpty ? null : routine.slots.first.exercise;
    return GzCard(
      padding: EdgeInsets.zero,
      radius: 32,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Escenario: la primera figura del día bajo un foco de luz.
          SizedBox(
            height: 210,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, 0.35),
                        radius: 0.9,
                        colors: [Gz.training.withValues(alpha: 0.2), Gz.training.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
                if (first != null)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 36, 24, 6),
                      child: ExerciseFigure(exercise: first, showAngle: false),
                    ),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 16,
                  child: Row(children: [
                    Pill(p.block.value.label),
                    const Spacer(),
                    if (rir != null) Pill('RIR $rir'),
                  ]),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.isTrainingDay ? 'SESIÓN DE HOY' : 'DESCANSO · PRÓXIMA SESIÓN', style: Gz.kickerStyle),
                const SizedBox(height: 6),
                Text(routine.name,
                    style: const TextStyle(fontFamily: Gz.display, fontSize: 32, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.9)),
                const SizedBox(height: 6),
                Text('${routine.slots.length} ejercicios · $sets series · ~$minutes min',
                    style: const TextStyle(color: Gz.muted, fontFeatures: [FontFeature.tabularFigures()])),
                if (routine.slots.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    routine.slots.map((s) => s.exercise.name).take(3).join(' · ') +
                        (routine.slots.length > 3 ? ' …' : ''),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Gz.noteStyle,
                  ),
                ],
                if (p.checkin != null) ...[
                  const SizedBox(height: 10),
                  Text(r.why.summary, style: TextStyle(fontSize: 13, color: r.value.jointWarning ? Gz.warn : Gz.text)),
                  ExplanationTile(explanation: r.why),
                ],
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _start(context, followPlan: true),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(p.trainedToday ? 'Continuar' : (p.isTrainingDay ? 'Empezar' : 'Entrenar igual')),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleIconButton(icon: Icons.format_list_bulleted, tooltip: 'Ver rutinas del plan', onPressed: onOpenPlan),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuatro preguntas de 1 a 5. Ajusta el esfuerzo de hoy, no tu progreso.
class _CheckinCard extends StatefulWidget {
  const _CheckinCard({required this.onSave, this.sleepHours});

  final Future<String?> Function(Checkin) onSave;
  final double? sleepHours;

  @override
  State<_CheckinCard> createState() => _CheckinCardState();
}

class _CheckinCardState extends State<_CheckinCard> {
  // Con el sueño medido por el reloj, la primera respuesta ya viene puesta
  // (puedes cambiarla).
  late final _measured = widget.sleepHours == null ? null : sleepScore(widget.sleepHours!);
  late final _values = <String, int>{
    'sleep': _measured?.value ?? 3,
    'energy': 3,
    'soreness': 3,
    'joints': 3,
  };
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
            if (_measured case final m?) ...[
              const SizedBox(height: 6),
              Text(m.why.summary, style: Gz.noteStyle.copyWith(color: Gz.text)),
            ],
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

/// Peso a lo ancho: es la entrada principal del motor para alguien que
/// quiere ganar peso, así que merece más sitio que el resto.
class _WeightPanel extends StatelessWidget {
  const _WeightPanel({required this.body, required this.onTap});

  final BodySummary body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final trend = body.trendKg;
    final rate = body.rate?.value;
    return GzCard(
      onTap: onTap,
      semanticLabel: 'Peso y tendencia',
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('Peso · tendencia', style: Gz.labelStyle)),
            if (rate != null)
              TintPill('${rate >= 0 ? '↑' : '↓'} ${decimal(rate.abs(), digits: 2)} %/sem', color: rate > 0 ? Gz.weight : Gz.muted),
          ]),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (trend == null)
                const ValueUnit('—', 'kg', size: 46)
              else
                CountUp(value: trend, format: decimal, unit: 'kg', size: 46),
              const SizedBox(width: 16),
              Expanded(child: Sparkline(values: body.recentTrend(), height: 52, color: Gz.weight)),
            ],
          ),
          if (trend == null) ...[
            const SizedBox(height: 8),
            const Text('Registra tu primer peso con el botón +', style: Gz.noteStyle),
          ],
        ],
      ),
    );
  }
}

/// Bloque, calorías y series en una sola superficie con tres columnas: se
/// leen de un vistazo sin repetir tres tarjetas iguales.
class _SignalsRow extends StatelessWidget {
  const _SignalsRow({
    required this.plan,
    required this.body,
    required this.volume,
    required this.onPlan,
    required this.onProgress,
  });

  final PlanSnapshot? plan;
  final BodySummary body;
  final Map<Muscle, double> volume;
  final VoidCallback onPlan;
  final VoidCallback onProgress;

  @override
  Widget build(BuildContext context) {
    final b = plan?.block.value;
    final left = b == null ? 0 : b.length - b.week;
    final target = body.target?.value.kcal;
    final kcalLeft = target == null ? null : target - body.kcalToday;
    final adjust = body.adjustment?.value ?? 0;
    final total = volume.values.fold(0.0, (a, v) => a + v);
    final groups = MuscleGroup.values;
    final avg = [for (final g in groups) g.averageSets(volume)];
    const num = TextStyle(fontSize: 22, height: 1.1, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]);

    Widget column({
      required String label,
      required String semantics,
      required Widget value,
      required Widget visual,
      required String note,
      required VoidCallback onTap,
    }) =>
        Expanded(
          child: Semantics(
            button: true,
            label: semantics,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Gz.labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),
                    SizedBox(height: 40, child: Align(alignment: Alignment.centerLeft, child: visual)),
                    const SizedBox(height: 10),
                    value,
                    const SizedBox(height: 2),
                    Text(note, style: Gz.noteStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ),
        );

    const rule = VerticalDivider(width: 1, thickness: 1, color: Color(0x12FFFFFF), indent: 18, endIndent: 18);
    return GzCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            column(
              label: 'Bloque',
              semantics: b == null ? 'Bloque: sin plan' : (b.isDeload ? 'Bloque: semana de descarga' : 'Bloque: semana ${b.week} de ${b.length - 1}'),
              visual: ProgressRing(value: b == null ? 0 : b.week / b.length, size: 40, stroke: 5, color: Gz.training),
              value: Text(b == null ? '—' : (b.isDeload ? 'Desc.' : '${b.week}/${b.length - 1}'), style: num),
              note: b == null ? 'Sin plan' : (b.isDeload ? 'Descarga' : 'Descarga en $left sem'),
              onTap: onPlan,
            ),
            rule,
            column(
              label: 'Calorías',
              semantics: 'Calorías de hoy: ${thousands(body.kcalToday)}${target == null ? '' : ' de ${thousands(target)}'}',
              visual: SizedBox(
                width: double.infinity,
                child: MeterBar(value: target == null || target == 0 ? 0 : body.kcalToday / target, height: 6, color: Gz.kcal),
              ),
              value: Text(thousands(body.kcalToday), style: num),
              note: adjust != 0
                  ? 'Ajuste ${adjust > 0 ? '+' : '−'}${adjust.abs()}/día'
                  : target == null
                      ? 'Sin objetivo'
                      : kcalLeft! > 0
                          ? 'Faltan ${thousands(kcalLeft)}'
                          : 'Cumplido',
              onTap: onProgress,
            ),
            rule,
            column(
              label: 'Series',
              semantics: [
                'Series esta semana: ${decimal(total)}',
                for (final (i, g) in groups.indexed) '${g.label} ${decimal(avg[i])}',
              ].join(', '),
              visual: MiniBars(
                values: [for (final a in avg) a / weeklySetsMax],
                strong: [for (final a in avg) a >= weeklySetsMin],
                height: 32,
                color: Gz.training,
              ),
              value: Text(decimal(total), style: num),
              note: 'Meta ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}',
              onTap: onProgress,
            ),
          ],
        ),
      ),
    );
  }
}

/// Aviso de respaldo: rojo porque es un riesgo real de perder datos.
class _BackupCard extends StatelessWidget {
  const _BackupCard({required this.last, required this.now, required this.onExport});

  final DateTime? last;
  final DateTime now;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final days = last == null ? null : now.difference(last!).inDays;
    return GzCard(
      borderColor: Gz.warn,
      child: Row(children: [
        const Icon(Icons.cloud_off_outlined, color: Gz.warn),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(days == null ? 'Aún no tienes respaldo' : 'Último respaldo hace $days días',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            const Text('Si borran el teléfono, solo se salva lo exportado.', style: Gz.noteStyle),
          ]),
        ),
        const SizedBox(width: 8),
        TextButton(onPressed: onExport, child: const Text('Exportar')),
      ]),
    );
  }
}

/// Primer arranque en 3 pasos. Desaparece cuando están los tres.
class _SetupCard extends StatelessWidget {
  const _SetupCard({required this.data, required this.onOpenSettings});

  final TodayData data;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        'Tu perfil y tu equipo',
        'Altura, edad y qué tienes en casa: el motor calcula calorías y pesos con esto.',
        data.body.profile != null,
        onOpenSettings,
      ),
      (
        'Tu plan',
        'Qué días puedes entrenar y tu nivel.',
        data.plan != null,
        () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlanSetupScreen())),
      ),
      (
        'Tu primer pesaje',
        'En ayunas, por la mañana. Es la base de tu tendencia de peso.',
        data.hasWeights,
        () => showQuickLog(context),
      ),
    ];
    final done = steps.where((s) => s.$3).length;
    return GzCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('Empieza aquí', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            Text('$done de 3', style: Gz.labelStyle),
          ]),
          const SizedBox(height: 8),
          MeterBar(value: done / 3),
          const SizedBox(height: 4),
          for (final (title, note, ok, open) in steps)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked, color: ok ? Gz.accent : Gz.dim),
              title: Text(title, style: TextStyle(color: ok ? Gz.muted : Gz.text, fontWeight: FontWeight.w600)),
              subtitle: ok ? null : Text(note, style: Gz.noteStyle),
              trailing: ok ? null : const Icon(Icons.chevron_right),
              onTap: ok ? null : open,
            ),
        ],
      ),
    );
  }
}

/// Resumen de la semana: sesiones, series, récords, peso y lo que viene.
class _WeeklyCard extends StatelessWidget {
  const _WeeklyCard({required this.summary, required this.next});

  final WeeklySummary summary;
  final BlockWeek? next;

  @override
  Widget build(BuildContext context) {
    final w = summary;
    final change = w.weightChangeKg;
    Widget stat(String label, String value, {Color color = Gz.text}) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                )),
            Text(label, style: Gz.noteStyle),
          ]),
        );
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('TU SEMANA · ${w.label.toUpperCase()}', style: Gz.kickerStyle),
          const SizedBox(height: 12),
          Row(children: [
            stat('sesiones', w.plannedDays == 0 ? '${w.doneDays}' : '${w.doneDays}/${w.plannedDays}',
                color: w.plannedDays > 0 && w.doneDays >= w.plannedDays ? Gz.training : Gz.text),
            stat('series', decimal(w.hardSets)),
            stat('récords', '${w.records}', color: w.records > 0 ? Gz.strength : Gz.text),
            stat('peso', change == null ? '—' : '${change >= 0 ? '+' : '−'}${decimal(change.abs())}',
                color: (change ?? 0) > 0 ? Gz.weight : Gz.text),
          ]),
          if (next != null) ...[
            const SizedBox(height: 12),
            Text(
              next!.isDeload
                  ? 'La semana que viene toca descarga: mitad de series y más margen.'
                  : 'La semana que viene: ${next!.label.toLowerCase()} del bloque.',
              style: const TextStyle(color: Gz.muted, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}
