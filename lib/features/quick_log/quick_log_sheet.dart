import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../progress/body_log.dart';
import '../session/session_screen.dart';

/// Registro rápido (+): peso de hoy, una comida o empezar a entrenar, sin
/// cambiar de pestaña.
Future<void> showQuickLog(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: const _QuickLog(),
      ),
    );

enum _Mode { weight, food }

class _QuickLog extends StatefulWidget {
  const _QuickLog();

  @override
  State<_QuickLog> createState() => _QuickLogState();
}

class _QuickLogState extends State<_QuickLog> {
  _Mode _mode = _Mode.weight;
  final _weight = TextEditingController();
  final _food = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_weight, _food, _kcal, _protein]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final log = BodyLog(Services.of(context));
    setState(() => _saving = true);
    final error = switch (_mode) {
      _Mode.weight => await log.addWeight(_weight.text),
      _Mode.food => await log.addFood(label: _food.text, kcal: _kcal.text, protein: _protein.text),
    };
    if (!mounted) return;
    setState(() => _saving = false);
    final messenger = ScaffoldMessenger.of(context);
    if (error == null) Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(error ?? (_mode == _Mode.weight ? 'Peso guardado' : 'Comida guardada'))));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gz.gutter, 0, Gz.gutter, Gz.gutter),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Registro rápido', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Entrenar ahora'),
                onPressed: () {
                  final nav = Navigator.of(context)..pop();
                  nav.push(MaterialPageRoute(builder: (_) => const SessionScreen()));
                },
              ),
              const SizedBox(height: 16),
              SegmentedButton<_Mode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Mode.weight, label: Text('Peso'), icon: Icon(Icons.monitor_weight_outlined)),
                  ButtonSegment(value: _Mode.food, label: Text('Comida'), icon: Icon(Icons.restaurant_outlined)),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: Gz.medium,
                curve: Curves.easeOutCubic,
                child: _mode == _Mode.weight
                    ? TextField(
                        controller: _weight,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Peso de hoy (kg)', helperText: 'En ayunas, por la mañana'),
                        onSubmitted: (_) => _save(),
                      )
                    : Column(children: [
                        TextField(controller: _food, autofocus: true, decoration: const InputDecoration(labelText: 'Qué comiste')),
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
                        ]),
                      ]),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(_saving ? 'Guardando…' : 'Guardar'),
              ),
            ],
          ),
        ),
      );
}
