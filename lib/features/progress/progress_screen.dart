import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../train/explanation_tile.dart';
import '../../data/plan_repository.dart' show dayKey;
import '../plan/plan_snapshot.dart';
import '../body_check/body_check_screen.dart';
import '../quick_log/quick_log_sheet.dart';
import 'body_log.dart';
import 'consistency_matrix.dart';
import 'exercise_history_screen.dart';
import 'body_summary.dart';
import 'muscle_groups.dart';
import 'progress_insights.dart';
import 'volume_bars.dart';

/// e1RM de un ejercicio ahora y hace [StrengthRow.lookbackDays] días.
class StrengthRow {
  const StrengthRow({
    required this.exercise,
    required this.now,
    required this.before,
    required this.lastDone,
  });

  /// Ventana para comparar: igual que la de la descarga anticipada (motor).
  static const lookbackDays = deloadLookbackDays;

  final Exercise exercise;
  final E1rmEstimate now;
  final E1rmEstimate? before;
  final DateTime lastDone;

  double? get changePct =>
      before == null ? null : (now.kg - before!.kg) / before!.kg * 100;
}

class ProgressData {
  const ProgressData({
    required this.body,
    required this.strength,
    required this.volume,
    required this.trainedDays,
    required this.now,
    required this.rir,
    required this.loadDays,
    required this.form,
    required this.fatigue,
    required this.volumeHistory,
    required this.targets,
    required this.records30,
    required this.sessionsThisWeek,
    required this.strengthHistory,
    required this.forecasts,
    required this.weightForecast,
    required this.weeklyHardSets,
    required this.daySets,
    required this.streak,
  });

  final BodySummary body;
  final List<StrengthRow> strength;
  final Map<Muscle, double> volume;

  /// Días entrenados ("AAAA-MM-DD"), para el calendario de constancia.
  final Set<String> trainedDays;
  final DateTime now;

  /// Sesgo de tu RIR (null hasta tener suficientes series al fallo).
  final Recommendation<RirBias>? rir;

  /// Modelo de forma y fatiga de las últimas 12 semanas (ADR 0015).
  final List<LoadDay> loadDays;
  final Recommendation<TrainingForm>? form;

  /// Carga reciente por músculo, 0–1 (mapa corporal).
  final Map<Muscle, double> fatigue;

  /// Series duras por músculo de las últimas 8 semanas.
  final List<Map<Muscle, double>> volumeHistory;

  /// Objetivos de la semana según tus prioridades (null sin plan).
  final Map<Muscle, MuscleTarget>? targets;
  final int records30;
  final int sessionsThisWeek;

  /// e1RM por sesión de cada multiarticular (id → puntos).
  final Map<String, List<(DateTime, double)>> strengthHistory;

  /// Tendencia y previsión de cada multiarticular con datos suficientes.
  final Map<String, Recommendation<Forecast>> forecasts;
  final Recommendation<Forecast>? weightForecast;

  /// Series duras reales por semana (8 semanas; la última es la actual).
  final List<int> weeklyHardSets;

  /// Series duras por día y racha de semanas (matriz de constancia).
  final Map<String, int> daySets;
  final int streak;
}

class ProgressController extends ScreenController<ProgressData> {
  ProgressController(super.services);

  late final log = BodyLog(services);

  @override
  Future<ProgressData> load() async {
    final now = DateTime.now();
    final history = await services.training.activeSets();
    final past = now.subtract(const Duration(days: StrengthRow.lookbackDays));
    final rows = <StrengthRow>[];
    final strengthHistory = <String, List<(DateTime, double)>>{};
    final forecasts = <String, Recommendation<Forecast>>{};
    for (final e in services.library.all.where((e) => e.compound)) {
      final mine = [
        for (final w in history)
          if (w.exerciseId == e.id) w,
      ];
      if (mine.isEmpty) continue;
      final today = currentE1rm(
        exercise: e.toProfile(),
        history: mine,
        now: now,
      );
      if (today == null) continue;
      final before = currentE1rm(
        exercise: e.toProfile(),
        history: mine,
        now: past,
      );
      rows.add(
        StrengthRow(
          exercise: e,
          now: today.value,
          before: before?.value,
          lastDone: mine
              .map((w) => w.performedAt)
              .reduce((a, b) => a.isAfter(b) ? a : b),
        ),
      );
      strengthHistory[e.id] = e1rmBySession(mine);
      final f = strengthForecast(history: mine, now: now, exerciseName: e.name);
      if (f != null) forecasts[e.id] = f;
    }
    rows.sort((a, b) => b.lastDone.compareTo(a.lastDone));
    final body = await BodySummary.load(services, at: now);
    final monday = startOfWeek(now);
    final plan = await loadPlanSnapshot(services, at: now);
    final loadDays = loadHistory(history: history, from: now.subtract(const Duration(days: 84)), now: now);
    return ProgressData(
      body: body,
      strength: rows,
      volume: weeklyVolume(
        history: history,
        exercises: services.library.profiles,
        monday: monday,
      ),
      trainedDays: {
        for (final w in history)
          if (!w.isWarmup) dayKey(w.performedAt),
      },
      now: now,
      rir: rirCalibration(history: history, now: now),
      loadDays: loadDays,
      form: formToday(loadDays),
      fatigue: muscleFatigue(history: history, exercises: services.library.profiles, now: now),
      volumeHistory: weeklyVolumeHistory(history: history, exercises: services.library.profiles, now: now),
      targets: plan?.targets,
      records30: recordsSince(history, now.subtract(const Duration(days: 30))),
      sessionsThisWeek: {
        for (final w in history)
          if (!w.isWarmup && !w.performedAt.isBefore(monday)) w.sessionId,
      }.length,
      strengthHistory: strengthHistory,
      forecasts: forecasts,
      weeklyHardSets: weeklyHardSetCounts(history: history, now: now),
      daySets: hardSetsByDay(history),
      streak: weekStreak(history: history, now: now, perWeek: plan?.settings.weekdays.length ?? 3),
      weightForecast: trendForecast(
        series: [for (final p in body.trend) (p.day, p.trendKg)],
        now: now,
        what: 'Peso (tendencia)',
        unit: 'kg',
        evidence: const [Sources.weightTrendSmoothing, Sources.engine],
      ),
    );
  }
}

/// Las cuatro áreas de Progreso (ADR 0015).
enum ProgressSection {
  summary('Resumen'),
  strength('Fuerza'),
  volume('Volumen'),
  body('Cuerpo');

  const ProgressSection(this.label);
  final String label;
}

/// Pestaña Progreso: resumen (forma, mapa muscular, constancia), fuerza con
/// previsión, volumen por semana y cuerpo (peso, comida, medidas).
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  ProgressSection _section = ProgressSection.summary;

  @override
  Widget build(BuildContext context) => ControllerScope<ProgressController>(
    create: ProgressController.new,
    builder: (context, c) {
      final d = c.data!;
      final b = d.body;
      var i = 0;
      Widget gap() => const SizedBox(height: Gz.gap);
      final children = switch (_section) {
        ProgressSection.summary => [
            Reveal(index: i++, child: FormCard(days: d.loadDays, form: d.form)),
            gap(),
            Reveal(index: i++, child: BodyMapCard(fatigue: d.fatigue, volume: d.volume, targets: d.targets)),
            gap(),
            Reveal(
              index: i++,
              child: WeekStatsRow(
                sessions: d.sessionsThisWeek,
                hardSets: d.weeklyHardSets.last,
                records: d.records30,
              ),
            ),
            gap(),
            Reveal(index: i++, child: ConsistencyMatrix(daySets: d.daySets, now: d.now, streak: d.streak)),
          ],
        ProgressSection.strength => [
            Reveal(
              index: i++,
              child: StrengthChartCard(
                rows: d.strength,
                history: d.strengthHistory,
                forecasts: d.forecasts,
                now: d.now,
              ),
            ),
            gap(),
            Reveal(index: i++, child: _StrengthCard(rows: d.strength)),
            gap(),
            Reveal(index: i++, child: _RirCard(rir: d.rir)),
          ],
        ProgressSection.volume => [
            Reveal(
              index: i++,
              child: VolumeHeatmapCard(
                history: d.volumeHistory,
                totals: d.weeklyHardSets,
                targets: d.targets,
                now: d.now,
              ),
            ),
            gap(),
            Reveal(
              index: i++,
              child: GzCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Series duras esta semana', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      d.targets == null
                          ? 'Meta por músculo: ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}. Los secundarios cuentan media serie.'
                          : 'Franja: tu rango según la prioridad de cada músculo. Los secundarios cuentan media serie.',
                      style: Gz.noteStyle,
                    ),
                    const SizedBox(height: 12),
                    VolumeBars(volume: d.volume, targets: d.targets),
                  ],
                ),
              ),
            ),
          ],
        ProgressSection.body => [
            if (b.profile == null) ...[
              GzCard(
                onTap: widget.onOpenSettings,
                semanticLabel: 'Completar perfil',
                child: const Row(
                  children: [
                    Icon(CupertinoIcons.person),
                    SizedBox(width: 12),
                    Expanded(child: Text('Completa tu perfil (altura, edad y sexo) para estimar tus calorías.')),
                    Icon(CupertinoIcons.chevron_right),
                  ],
                ),
              ),
              gap(),
            ],
            Reveal(index: i++, child: _WeightCard(body: b, log: c.log, forecast: d.weightForecast)),
            gap(),
            Reveal(
              index: i++,
              child: _NutritionCard(
                kcal: b.kcalToday,
                kcalGoal: b.target?.value.kcal.toDouble(),
                protein: b.proteinToday,
                proteinGoal: b.target?.value.proteinMinG.toDouble(),
              ),
            ),
            gap(),
            if ((b.adjustment?.value ?? 0) != 0) ...[
              _AdjustmentCard(adjustment: b.adjustment!),
              gap(),
            ],
            Reveal(index: i++, child: _FoodCard(body: b, log: c.log)),
            gap(),
            GzCard(
              onTap: () => openBodyCheck(context),
              semanticLabel: 'Medidas y fotos, con bloqueo',
              child: const Row(
                children: [
                  Icon(CupertinoIcons.lock),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Medidas y fotos', style: TextStyle(fontWeight: FontWeight.w700)),
                        Text('Con huella o PIN. Cintura, brazo, pecho, muslo y fotos de progreso.', style: Gz.noteStyle),
                      ],
                    ),
                  ),
                  Icon(CupertinoIcons.chevron_right),
                ],
              ),
            ),
          ],
      };
      return ListView(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 132),
        children: [
          ScreenHeader(
            kicker: 'Forma, fuerza, volumen y cuerpo',
            title: 'Progreso',
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              CircleIconButton(icon: CupertinoIcons.plus, tooltip: 'Registrar peso o comida', onPressed: () => showQuickLog(context)),
              const SizedBox(width: 8),
              CircleIconButton(icon: CupertinoIcons.slider_horizontal_3, tooltip: 'Ajustes y datos', onPressed: widget.onOpenSettings),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 0),
            child: SectionTabs<ProgressSection>(
              values: ProgressSection.values,
              selected: _section,
              label: (s) => s.label,
              onChanged: (s) => setState(() => _section = s),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gz.gutter, 14, Gz.gutter, 0),
            child: Column(
              key: ValueKey(_section),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      );
    },
  );
}

void _toast(BuildContext context, String? error, String ok) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? ok)));

class _WeightCard extends StatefulWidget {
  const _WeightCard({required this.body, required this.log, this.forecast});

  final BodySummary body;
  final BodyLog log;
  final Recommendation<Forecast>? forecast;

  @override
  State<_WeightCard> createState() => _WeightCardState();
}

class _WeightCardState extends State<_WeightCard> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final error = await widget.log.addWeight(_ctrl.text);
    if (!mounted) return;
    if (error == null) {
      _ctrl.clear();
      FocusScope.of(context).unfocus();
    }
    _toast(context, error, 'Peso guardado');
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.body;
    final rate = b.rate;
    final last = b.trend.isEmpty ? null : b.trend.last;
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Peso · tendencia', style: Gz.labelStyle),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: last == null
                      ? const ValueUnit('—', 'kg', size: 48)
                      : CountUp(value: last.trendKg, format: decimal, unit: 'kg', size: 48),
                ),
              ),
              const SizedBox(width: 8),
              if (rate != null)
                TintPill(
                  '${rate.value >= 0 ? '↑' : '↓'} ${decimal(rate.value.abs(), digits: 2)} %/sem',
                  color: rate.value >= 0 ? Gz.weight : Gz.muted,
                ),
            ],
          ),
          if (last != null)
            Text('Último pesaje: ${kg(last.rawKg)}', style: Gz.noteStyle),
          const SizedBox(height: 12),
          if (widget.forecast case final f?) ...[
            ForecastChart(forecast: f.value, color: Gz.weight, unit: 'kg'),
            ExplanationTile(explanation: f.why, title: '¿Hacia dónde va tu peso?'),
          ] else
            Sparkline(values: b.recentTrend(60), height: 96, color: Gz.weight),
          if (rate != null) ...[
            ExplanationTile(
              explanation: rate.why,
              title: '¿Cómo se calcula el ritmo?',
            ),
            ExplanationTile(
              explanation: assessGainRate(rate.value).why,
              title: '¿Es buen ritmo para ganar músculo?',
            ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Con 8 pesajes en 2 semanas verás tu ritmo de cambio.',
                style: Gz.noteStyle,
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Peso de hoy (kg)',
                  ),
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(onPressed: _save, child: const Text('Guardar')),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Pésate en ayunas cada mañana: la tendencia filtra el ruido diario.',
            style: Gz.noteStyle,
          ),
        ],
      ),
    );
  }
}

/// Calorías (anillo exterior, amarillo) y proteína (interior, cian) en un
/// solo gráfico, como los anillos de actividad de Apple.
class _NutritionCard extends StatelessWidget {
  const _NutritionCard({required this.kcal, required this.kcalGoal, required this.protein, required this.proteinGoal});

  final double kcal;
  final double? kcalGoal;
  final double protein;
  final double? proteinGoal;

  @override
  Widget build(BuildContext context) {
    double share(double v, double? g) => g == null || g == 0 ? 0 : v / g;
    Widget legend(String label, double v, double? g, String unit, Color color) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(label, style: Gz.labelStyle),
            ]),
            const SizedBox(height: 4),
            CountUp(value: v, format: thousands, unit: g == null ? unit : '/ ${thousands(g)} $unit', size: 24, color: color),
          ],
        );
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 116,
            child: Stack(alignment: Alignment.center, children: [
              ProgressRing(
                value: share(kcal, kcalGoal),
                size: 116,
                stroke: 13,
                color: Gz.kcal,
                semanticLabel: 'Calorías: ${thousands(kcal)}${kcalGoal == null ? '' : ' de ${thousands(kcalGoal!)}'}',
              ),
              ProgressRing(
                value: share(protein, proteinGoal),
                size: 84,
                stroke: 13,
                color: Gz.strength,
                semanticLabel: 'Proteína: ${thousands(protein)} g${proteinGoal == null ? '' : ' de ${thousands(proteinGoal!)}'}',
              ),
            ]),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                legend('Calorías', kcal, kcalGoal, 'kcal', Gz.kcal),
                const SizedBox(height: 14),
                legend('Proteína', protein, proteinGoal, 'g', Gz.strength),
                if (kcalGoal == null) ...[
                  const SizedBox(height: 8),
                  const Text('Sin objetivo aún', style: Gz.noteStyle),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodCard extends StatefulWidget {
  const _FoodCard({required this.body, required this.log});

  final BodySummary body;
  final BodyLog log;

  @override
  State<_FoodCard> createState() => _FoodCardState();
}

class _FoodCardState extends State<_FoodCard> {
  final _food = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();

  @override
  void dispose() {
    for (final c in [_food, _kcal, _protein]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final error = await widget.log.addFood(
      label: _food.text,
      kcal: _kcal.text,
      protein: _protein.text,
    );
    if (!mounted) return;
    if (error == null) {
      for (final c in [_food, _kcal, _protein]) {
        c.clear();
      }
      FocusScope.of(context).unfocus();
    }
    _toast(context, error, 'Comida guardada');
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.body;
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Comida de hoy',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          if (b.target case final t?)
            ExplanationTile(
              explanation: t.why,
              title: '¿De dónde sale tu objetivo?',
            ),
          for (final i in b.todayIntake)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Text(
                    hhmm(i.date),
                    style: Gz.noteStyle.copyWith(fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    '${thousands(i.kcal)} kcal · ${i.proteinG.round()} g',
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _food,
            decoration: const InputDecoration(labelText: 'Qué comiste'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _kcal,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'kcal'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _protein,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Proteína (g)'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _save, child: const Text('Agregar')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StrengthCard extends StatelessWidget {
  const _StrengthCard({required this.rows});

  final List<StrengthRow> rows;

  @override
  Widget build(BuildContext context) => GzCard(
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fuerza estimada (e1RM)',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Cambio en ${StrengthRow.lookbackDays} días. Solo multiarticulares con series de ≤10 reps.',
          style: Gz.noteStyle,
        ),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          const Text(
            'Aún no hay datos: entrena y aparecerá aquí.',
            style: TextStyle(color: Gz.muted),
          ),
        for (final r in rows)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExerciseHistoryScreen(exercise: r.exercise),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      r.exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${kg(r.now.kg)}${r.now.isLowerBound ? '+' : ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      switch (r.changePct) {
                        null => 'nuevo',
                        final p => '${p >= 0 ? '+' : ''}${decimal(p)} %',
                      },
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: switch (r.changePct) {
                          null => Gz.dim,
                          final p when p <= -e1rmDropPct => Gz.warn,
                          final p when p > 0 => Gz.strength,
                          _ => Gz.muted,
                        },
                      ),
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right, size: 18, color: Gz.dim),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// Qué tan bien estimas el RIR, comparado con tus series al fallo.
class _RirCard extends StatelessWidget {
  const _RirCard({required this.rir});

  final Recommendation<RirBias>? rir;

  @override
  Widget build(BuildContext context) {
    final r = rir;
    return GzCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Precisión de tu RIR',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              if (r != null)
                Text(
                  '${r.value.reps >= 0 ? '+' : '−'}${decimal(r.value.reps.abs())} reps',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: r.value.isAccurate ? Gz.recovery : Gz.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (r == null)
            const Text(
              'Para calibrarlo, lleva la última serie de un ejercicio de aislamiento '
              'hasta el fallo (RIR 0) unas 5 veces. La app compara lo que anotas con '
              'lo que en realidad te quedaba.',
              style: TextStyle(color: Gz.muted, height: 1.4),
            )
          else ...[
            Text(r.why.summary, style: const TextStyle(height: 1.4)),
            Text('${r.value.pairs} comparaciones en 6 semanas', style: Gz.noteStyle),
            ExplanationTile(explanation: r.why, title: '¿Cómo se calcula?'),
          ],
        ],
      ),
    );
  }
}

/// Sugerencia de calorías por tu ritmo real de subida.
class _AdjustmentCard extends StatelessWidget {
  const _AdjustmentCard({required this.adjustment});

  final Recommendation<int> adjustment;

  @override
  Widget build(BuildContext context) {
    final kcal = adjustment.value;
    return GzCard(
      borderColor: Gz.outline,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ajuste de calorías', style: Gz.labelStyle),
          const SizedBox(height: 4),
          ValueUnit('${kcal > 0 ? '+' : '−'}${kcal.abs()}', 'kcal/día', size: 30),
          const SizedBox(height: 6),
          Text(adjustment.why.summary, style: const TextStyle(height: 1.4)),
          ExplanationTile(explanation: adjustment.why),
        ],
      ),
    );
  }
}
