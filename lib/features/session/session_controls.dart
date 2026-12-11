import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/theme.dart';
import '../../app/ui/ui.dart';
import '../../engine/engine.dart';

/// Peso o repeticiones con − y + a los lados (botones de 48 px).
class ValueStepper extends StatelessWidget {
  const ValueStepper({super.key, required this.label, required this.value, required this.unit, this.onMinus, this.onPlus});

  final String label;
  final String value;
  final String unit;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => Container(
        height: 64,
        decoration: BoxDecoration(color: Gz.surfaceHigh, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          IconButton(tooltip: 'Menos $label', onPressed: onMinus, icon: const Icon(Icons.remove)),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(label, style: Gz.noteStyle.copyWith(fontSize: 11)),
              AnimatedSwitcher(
                duration: Gz.fast,
                transitionBuilder: (child, a) => ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: ValueUnit(value, unit, key: ValueKey(value), size: 22),
              ),
            ]),
          ),
          IconButton(tooltip: 'Más $label', onPressed: onPlus, icon: const Icon(Icons.add)),
        ]),
      );
}

/// Opción redonda seleccionable (RIR).
class ChoiceButton extends StatelessWidget {
  const ChoiceButton({super.key, required this.label, required this.selected, required this.onTap, required this.semantics});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String semantics;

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
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Gz.text : Gz.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Gz.bg : Gz.text)),
          ),
        ),
      );
}

/// RIR de 0 a 4+ y "?" (no lo sé).
class RirSelector extends StatelessWidget {
  const RirSelector({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, v) in const <int?>[0, 1, 2, 3, 4, null].indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: ChoiceButton(
              label: v == null ? '?' : (v == 4 ? '4+' : '$v'),
              selected: value == v,
              onTap: () => onChanged(v),
              semantics: v == null ? 'RIR desconocido' : 'RIR $v',
            ),
          ),
        ],
      ]);
}

/// Resultado de la hoja de edición: valores nuevos o borrar.
sealed class SetEdit {
  const SetEdit();
}

class SetChanged extends SetEdit {
  const SetChanged({required this.loadKg, required this.reps, required this.rir});
  final double loadKg;
  final int reps;
  final int? rir;
}

class SetDeleted extends SetEdit {
  const SetDeleted();
}

/// Hoja para corregir o borrar una serie ya guardada. La original queda en
/// el historial (registro append-only): corregir no destruye datos.
Future<SetEdit?> showSetEditor(
  BuildContext context, {
  required WorkSet set,
  required LoadLadder ladder,
  required bool bodyweight,
  required int number,
}) =>
    showModalBottomSheet<SetEdit>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SetEditor(set: set, ladder: ladder, bodyweight: bodyweight, number: number),
    );

class _SetEditor extends StatefulWidget {
  const _SetEditor({required this.set, required this.ladder, required this.bodyweight, required this.number});

  final WorkSet set;
  final LoadLadder ladder;
  final bool bodyweight;
  final int number;

  @override
  State<_SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends State<_SetEditor> {
  late double _load = widget.set.loadKg;
  late int _reps = widget.set.reps;
  late int? _rir = widget.set.rir;

  void _stepLoad(int d) {
    final loads = widget.ladder.loadsKg;
    var i = loads.indexOf(_load);
    if (i < 0) i = 0; // un peso que ya no está en tu escalera
    setState(() => _load = loads[(i + d).clamp(0, loads.length - 1)]);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Borrar la serie ${widget.number}?'),
        content: const Text('Deja de contar para tu progreso. Queda en el historial de la base.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Borrar', style: TextStyle(color: Gz.warn)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop(const SetDeleted());
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, Gz.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Corregir serie ${widget.number}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: ValueStepper(
                    label: 'Peso',
                    value: widget.bodyweight ? 'Corporal' : decimal(_load),
                    unit: widget.bodyweight ? '' : 'kg',
                    onMinus: widget.bodyweight ? null : () => _stepLoad(-1),
                    onPlus: widget.bodyweight ? null : () => _stepLoad(1),
                  ),
                ),
                const SizedBox(width: Gz.gap),
                Expanded(
                  child: ValueStepper(
                    label: 'Reps',
                    value: '$_reps',
                    unit: '',
                    onMinus: _reps > 0 ? () => setState(() => _reps--) : null,
                    onPlus: () => setState(() => _reps++),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              const Text('RIR', style: Gz.labelStyle),
              const SizedBox(height: 8),
              RirSelector(value: _rir, onChanged: (v) => setState(() => _rir = v)),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => Navigator.of(context).pop(SetChanged(loadKg: _load, reps: _reps, rir: _rir)),
                child: const Text('Guardar cambios'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _delete,
                child: const Text('Borrar serie', style: TextStyle(color: Gz.warn)),
              ),
            ],
          ),
        ),
      );
}
