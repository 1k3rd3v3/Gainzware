import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/plan_repository.dart';
import '../../engine/engine.dart';
import '../../library/plan_preferences.dart';
import '../../library/split.dart';
import 'plan_personalize_screen.dart';

/// Elegir días, nivel y división. Las divisiones se filtran por los días que
/// puedes entrenar: la mejor división es la que puedes cumplir.
class PlanSetupScreen extends StatefulWidget {
  const PlanSetupScreen({super.key, this.current});

  final PlanSettings? current;

  @override
  State<PlanSetupScreen> createState() => _PlanSetupScreenState();
}

class _PlanSetupScreenState extends State<PlanSetupScreen> {
  late final Set<int> _days = {...?widget.current?.weekdays};
  late TrainingLevel _level = widget.current?.level ?? TrainingLevel.novice;
  late String? _splitId = widget.current?.splitId;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final fitting = _days.isEmpty ? const <TrainingSplit>[] : s.splits.fitting(_days.length);
    if (_splitId != null && !fitting.any((f) => f.id == _splitId)) _splitId = null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(widget.current == null ? 'Crear plan' : 'Cambiar plan')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          const SectionLabel('1 · Días que puedes entrenar'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                for (var d = 1; d <= 7; d++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _DayToggle(
                        letter: weekdayLetters[d - 1],
                        name: weekdayNames[d - 1],
                        selected: _days.contains(d),
                        onTap: () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              'Elige solo los días que de verdad puedes cumplir. Con el mismo '
              'volumen, la frecuencia importa poco; la constancia, mucho.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SectionLabel('2 · Tu nivel'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<TrainingLevel>(
              showSelectedIcon: false,
              segments: [
                for (final l in TrainingLevel.values) ButtonSegment(value: l, label: Text(l.label)),
              ],
              selected: {_level},
              onSelectionChanged: (v) => setState(() => _level = v.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(_levelText(_level), style: theme.textTheme.bodySmall),
          ),
          SectionLabel('3 · División${_days.isEmpty ? '' : ' para ${_days.length} días'}'),
          if (_days.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('Elige primero tus días.'),
            )
          else if (fitting.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'No hay divisiones para ${_days.length} días. Prueba con entre 2 y 6.',
                style: const TextStyle(color: Gz.warn),
              ),
            )
          else
            for (final split in fitting)
              _SplitCard(
                split: split,
                selected: split.id == _splitId,
                onTap: () => setState(() => _splitId = split.id),
              ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _splitId == null || _days.isEmpty || _saving ? null : () => _save(s),
            child: Text(_saving ? 'Guardando…' : 'Guardar plan'),
          ),
        ),
      ),
    );
  }

  String _levelText(TrainingLevel l) {
    final p = levelPolicies[l]!;
    return '${l.description}. Series ×${p.setFactor}, RIR ${p.rirCompound} en '
        'multiarticulares y ${p.rirIsolation} en aislamiento, bloques de '
        '${p.blockWeeks - 1} semanas + 1 de descarga.';
  }

  Future<void> _save(AppServices s) async {
    setState(() => _saving = true);
    final current = widget.current;
    // Cambiar de división o de nivel empieza un bloque nuevo; cambiar solo
    // los días conserva el bloque en curso.
    final newBlock = current == null || current.splitId != _splitId || current.level != _level;
    try {
      final saved = PlanSettings(
        splitId: _splitId!,
        level: _level,
        weekdays: _days,
        // Se guarda el instante exacto: las semanas del bloque cuentan desde
        // su lunes, y los días previos de esta semana no cuentan como faltas.
        blockStart: newBlock ? DateTime.now() : current.blockStart,
        // La personalización (prioridades, molestias…) no se pierde al
        // cambiar de días, nivel o división.
        preferences: current?.preferences ?? const PlanPreferences(),
      );
      await s.plans.save(saved);
      s.changed();
      // Los avisos siguen a los días del plan.
      await s.reminders.sync(_days);
      if (!mounted) return;
      if (current == null) {
        // Plan nuevo: siguiente paso del alta, tu volumen óptimo y prioridades.
        await Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => PlanPersonalizeScreen(settings: saved),
        ));
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se guardó: $e')));
    }
  }
}

/// Casilla cuadrada de un día: las 7 caben en una fila.
class _DayToggle extends StatelessWidget {
  const _DayToggle({required this.letter, required this.name, required this.selected, required this.onTap});

  final String letter;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: name,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Gz.text : Gz.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? Gz.text : Gz.outline),
            ),
            child: Text(
              letter,
              style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Gz.bg : Gz.text),
            ),
          ),
        ),
      );
}

class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.split, required this.selected, required this.onTap});

  final TrainingSplit split;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Gz.radius),
        side: BorderSide(color: selected ? Gz.text : Gz.edge, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(Gz.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(split.name, style: theme.textTheme.titleMedium)),
                  Icon(selected ? CupertinoIcons.largecircle_fill_circle : CupertinoIcons.circle,
                      color: selected ? Gz.text : Gz.dim),
                  const SizedBox(width: 8),
                ],
              ),
              const SizedBox(height: 2),
              Text(split.summary, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text('${split.sessionMinutes} min por sesión · ${split.bestFor}',
                  style: theme.textTheme.bodySmall),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(right: 8, bottom: 8),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text('Pros, contras y evidencia', style: theme.textTheme.labelLarge),
                children: [
                  for (final p in split.pros) Text('+  $p'),
                  const SizedBox(height: 6),
                  for (final c in split.cons) Text('–  $c', style: const TextStyle(color: Gz.muted)),
                  const SizedBox(height: 8),
                  Text(split.evidenceNote, style: theme.textTheme.bodySmall),
                  for (final src in split.sources)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${src.verified ? '' : '[sin verificar] '}${src.text}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
