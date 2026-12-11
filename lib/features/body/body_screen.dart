import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../data/profile_repository.dart';
import '../../engine/engine.dart';
import '../train/explanation_tile.dart';

class BodyScreen extends StatefulWidget {
  const BodyScreen({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  AppServices? _services;
  List<WeightEntry> _weights = const [];
  List<IntakeDay> _intake = const [];
  AthleteProfile? _profile;

  final _weightCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();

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
    for (final c in [_weightCtrl, _foodCtrl, _kcalCtrl, _proteinCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _reload() async {
    final s = _services!;
    final since = DateTime.now().subtract(const Duration(days: 60));
    final weights = await s.body.weights(since: since);
    final intake = await s.body.intake(since: since);
    final profile = await s.profiles.load();
    if (!mounted) return;
    setState(() {
      _weights = weights;
      _intake = intake;
      _profile = profile;
    });
  }

  double? _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _saveWeight() async {
    final kgValue = _parse(_weightCtrl);
    if (kgValue == null) return _toast('Escribe tu peso en kg, p. ej. 60.4');
    try {
      await _services!.body.addWeight(kg: kgValue, measuredAt: DateTime.now());
      _weightCtrl.clear();
      if (mounted) FocusScope.of(context).unfocus();
      _services!.changed();
    } catch (e) {
      _toast('No se guardó: $e');
    }
  }

  Future<void> _saveFood() async {
    final kcal = _parse(_kcalCtrl);
    final protein = _parse(_proteinCtrl) ?? 0;
    final label = _foodCtrl.text.trim();
    if (label.isEmpty || kcal == null) {
      return _toast('Escribe qué comiste y sus calorías');
    }
    try {
      await _services!.body.addIntake(
        label: label,
        kcal: kcal,
        proteinG: protein,
        eatenAt: DateTime.now(),
      );
      for (final c in [_foodCtrl, _kcalCtrl, _proteinCtrl]) {
        c.clear();
      }
      if (mounted) FocusScope.of(context).unfocus();
      _services!.changed();
    } catch (e) {
      _toast('No se guardó: $e');
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final trend = weightTrend(_weights);
    final rate = weeklyWeightChangePct(entries: _weights, now: now);
    final today = startOfDay(now);
    final todayIntake = [for (final i in _intake) if (!i.date.isBefore(today)) i];
    final kcalToday = todayIntake.fold<double>(0, (a, i) => a + i.kcal);
    final proteinToday = todayIntake.fold<double>(0, (a, i) => a + i.proteinG);
    final target = _calorieTarget(now, trend);

    return Scaffold(
      appBar: AppBar(title: const Text('Cuerpo')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (_profile == null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Completa tu perfil'),
                subtitle: const Text('Altura, edad y sexo para estimar tus calorías.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onOpenProfile,
              ),
            ),
          _section(
            'Peso',
            [
              if (trend.isNotEmpty)
                Text(
                  'Tendencia: ${kg(trend.last.trendKg)}  ·  último pesaje: ${kg(trend.last.rawKg)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              if (rate != null) ...[
                ExplanationTile(explanation: rate.why),
                ExplanationTile(explanation: assessGainRate(rate.value).why),
              ] else
                const Text('Con 8 pesajes en 2 semanas verás tu ritmo de cambio.'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _weightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Peso (kg)'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _saveWeight, child: const Text('Guardar')),
              ]),
              const SizedBox(height: 4),
              Text(
                'Pésate en ayunas, cada mañana: el ruido diario se filtra con la tendencia.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          _section(
            'Comida de hoy',
            [
              Text(
                target == null
                    ? '${kcalToday.round()} kcal · ${proteinToday.round()} g proteína'
                    : '${kcalToday.round()} / ${target.value.kcal} kcal · '
                        '${proteinToday.round()} / ${target.value.proteinMinG}–'
                        '${target.value.proteinMaxG} g proteína',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (target != null) ...[
                if (kcalToday > 0 || target.value.kcal > 0)
                  LinearProgressIndicator(
                    value: (kcalToday / target.value.kcal).clamp(0, 1),
                  ),
                ExplanationTile(explanation: target.why),
              ],
              for (final i in todayIntake)
                Text('${hhmm(i.date)}  ${i.kcal.round()} kcal · ${i.proteinG.round()} g'),
              const SizedBox(height: 8),
              TextField(
                controller: _foodCtrl,
                decoration: const InputDecoration(labelText: 'Qué comiste'),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _kcalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'kcal'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _proteinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Prot. (g)'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _saveFood, child: const Text('Agregar')),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  /// Usa el gasto medido con tus datos si ya hay suficientes; si no, el
  /// estimado por fórmula. La explicación dice cuál de los dos es.
  Recommendation<CalorieTarget>? _calorieTarget(DateTime now, List<TrendPoint> trend) {
    final profile = _profile;
    if (profile == null || trend.isEmpty) return null;
    final bodyweight = trend.last.trendKg;
    final measured = adaptiveTdee(intake: _intake, weights: _weights, now: now);
    final tdee = measured ??
        estimatedTdee(
          weightKg: bodyweight,
          heightCm: profile.heightCm,
          ageYears: profile.ageOn(now),
          sex: profile.sex,
        );
    final target = calorieTarget(
      tdee: tdee.value,
      bodyweightKg: bodyweight,
      weeklyGainPct: profile.targetGainPct,
    );
    return Recommendation(
      target.value,
      Explanation(
        ruleId: target.why.ruleId,
        summary: '${target.why.summary}\n\n${tdee.why.summary}',
        inputs: {...tdee.why.inputs, ...target.why.inputs},
        evidence: [...tdee.why.evidence, ...target.why.evidence],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );
}
