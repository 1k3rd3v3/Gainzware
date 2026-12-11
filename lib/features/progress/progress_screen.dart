import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/screen_controller.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';
import '../../library/exercise.dart';
import '../train/explanation_tile.dart';
import 'body_log.dart';
import 'body_summary.dart';
import 'muscle_groups.dart';
import 'volume_bars.dart';

/// e1RM de un ejercicio ahora y hace [StrengthRow.lookbackDays] días.
class StrengthRow {
  const StrengthRow({required this.exercise, required this.now, required this.before, required this.lastDone});

  /// Ventana para comparar: igual que la de la descarga anticipada (motor).
  static const lookbackDays = deloadLookbackDays;

  final Exercise exercise;
  final E1rmEstimate now;
  final E1rmEstimate? before;
  final DateTime lastDone;

  double? get changePct => before == null ? null : (now.kg - before!.kg) / before!.kg * 100;
}

class ProgressData {
  const ProgressData({required this.body, required this.strength, required this.volume});

  final BodySummary body;
  final List<StrengthRow> strength;
  final Map<Muscle, double> volume;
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
    for (final e in services.library.all.where((e) => e.compound)) {
      final mine = [for (final w in history) if (w.exerciseId == e.id) w];
      if (mine.isEmpty) continue;
      final today = currentE1rm(exercise: e.toProfile(), history: mine, now: now);
      if (today == null) continue;
      final before = currentE1rm(exercise: e.toProfile(), history: mine, now: past);
      rows.add(StrengthRow(
        exercise: e,
        now: today.value,
        before: before?.value,
        lastDone: mine.map((w) => w.performedAt).reduce((a, b) => a.isAfter(b) ? a : b),
      ));
    }
    rows.sort((a, b) => b.lastDone.compareTo(a.lastDone));
    return ProgressData(
      body: await BodySummary.load(services, at: now),
      strength: rows,
      volume: weeklyVolume(history: history, exercises: services.library.profiles, monday: startOfWeek(now)),
    );
  }
}

/// Pestaña Progreso: tendencia de peso, comida de hoy, fuerza y volumen.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => ControllerScope<ProgressController>(
        create: ProgressController.new,
        builder: (context, c) {
          final d = c.data!;
          final b = d.body;
          var i = 0;
          return ListView(
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 132),
            children: [
              ScreenHeader(
                kicker: 'Peso, comida y fuerza',
                title: 'Progreso',
                trailing: CircleIconButton(icon: Icons.tune, tooltip: 'Ajustes y datos', onPressed: onOpenSettings),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (b.profile == null) ...[
                      GzCard(
                        onTap: onOpenSettings,
                        semanticLabel: 'Completar perfil',
                        child: const Row(children: [
                          Icon(Icons.person_outline),
                          SizedBox(width: 12),
                          Expanded(child: Text('Completa tu perfil (altura, edad y sexo) para estimar tus calorías.')),
                          Icon(Icons.chevron_right),
                        ]),
                      ),
                      const SizedBox(height: Gz.gap),
                    ],
                    Reveal(index: i++, child: _WeightCard(body: b, log: c.log)),
                    const SizedBox(height: Gz.gap),
                    Reveal(
                      index: i++,
                      child: BentoRow(children: [
                        _RingTile(
                          label: 'Calorías',
                          value: b.kcalToday,
                          goal: b.target?.value.kcal.toDouble(),
                          unit: 'kcal',
                        ),
                        _RingTile(
                          label: 'Proteína',
                          value: b.proteinToday,
                          goal: b.target?.value.proteinMinG.toDouble(),
                          unit: 'g',
                        ),
                      ]),
                    ),
                    const SizedBox(height: Gz.gap),
                    Reveal(index: i++, child: _FoodCard(body: b, log: c.log)),
                    const SizedBox(height: Gz.gap),
                    Reveal(index: i++, child: _StrengthCard(rows: d.strength)),
                    const SizedBox(height: Gz.gap),
                    Reveal(
                      index: i++,
                      child: GzCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Series duras esta semana', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                              'Meta por músculo: ${weeklySetsMin.toInt()}–${weeklySetsMax.toInt()}. '
                              'Los secundarios cuentan media serie.',
                              style: Gz.noteStyle,
                            ),
                            const SizedBox(height: 12),
                            VolumeBars(volume: d.volume),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
}

void _toast(BuildContext context, String? error, String ok) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? ok)));

class _WeightCard extends StatefulWidget {
  const _WeightCard({required this.body, required this.log});

  final BodySummary body;
  final BodyLog log;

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
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            ValueUnit(last == null ? '—' : decimal(last.trendKg), 'kg', size: 40),
            const Spacer(),
            if (rate != null)
              Text('${rate.value >= 0 ? '↑' : '↓'} ${decimal(rate.value.abs(), digits: 2)} %/sem',
                  style: TextStyle(fontWeight: FontWeight.w700, color: rate.value >= 0 ? Gz.accent : Gz.muted)),
          ]),
          if (last != null)
            Text('Último pesaje: ${kg(last.rawKg)}', style: Gz.noteStyle),
          const SizedBox(height: 12),
          Sparkline(values: b.recentTrend(60), height: 84),
          if (rate != null) ...[
            ExplanationTile(explanation: rate.why, title: '¿Cómo se calcula el ritmo?'),
            ExplanationTile(explanation: assessGainRate(rate.value).why, title: '¿Es buen ritmo para ganar músculo?'),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Con 8 pesajes en 2 semanas verás tu ritmo de cambio.', style: Gz.noteStyle),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Peso de hoy (kg)'),
                onSubmitted: (_) => _save(),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(onPressed: _save, child: const Text('Guardar')),
          ]),
          const SizedBox(height: 6),
          const Text('Pésate en ayunas cada mañana: la tendencia filtra el ruido diario.', style: Gz.noteStyle),
        ],
      ),
    );
  }
}

class _RingTile extends StatelessWidget {
  const _RingTile({required this.label, required this.value, required this.goal, required this.unit});

  final String label;
  final double value;
  final double? goal;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final g = goal;
    return StatTile(
      label: label,
      center: true,
      footer: g == null ? 'Sin objetivo aún' : 'de ${thousands(g)} $unit',
      child: ProgressRing(
        value: g == null || g == 0 ? 0 : value / g,
        size: 88,
        semanticLabel: '$label: ${thousands(value)} $unit${g == null ? '' : ' de ${thousands(g)}'}',
        center: Text(thousands(value),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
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
    final error = await widget.log.addFood(label: _food.text, kcal: _kcal.text, protein: _protein.text);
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
          const Text('Comida de hoy', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          if (b.target case final t?) ExplanationTile(explanation: t.why, title: '¿De dónde sale tu objetivo?'),
          for (final i in b.todayIntake)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Text(hhmm(i.date), style: Gz.noteStyle.copyWith(fontSize: 13)),
                const Spacer(),
                Text('${thousands(i.kcal)} kcal · ${i.proteinG.round()} g',
                    style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
              ]),
            ),
          const SizedBox(height: 8),
          TextField(controller: _food, decoration: const InputDecoration(labelText: 'Qué comiste')),
          const SizedBox(height: 8),
          Row(children: [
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
          ]),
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
            const Text('Fuerza estimada (e1RM)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Cambio en ${StrengthRow.lookbackDays} días. Solo multiarticulares con series de ≤10 reps.',
                style: Gz.noteStyle),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              const Text('Aún no hay datos: entrena y aparecerá aquí.', style: TextStyle(color: Gz.muted)),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(children: [
                  Expanded(child: Text(r.exercise.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Text('${kg(r.now.kg)}${r.now.isLowerBound ? '+' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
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
                          final p when p > 0 => Gz.accent,
                          _ => Gz.muted,
                        },
                      ),
                    ),
                  ),
                ]),
              ),
          ],
        ),
      );
}
