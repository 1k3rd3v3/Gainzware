import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/training_repository.dart' show FoodEntry;
import '../../health/food_lookup.dart';
import '../progress/body_log.dart';
import '../session/session_screen.dart';
import 'barcode_scan_screen.dart';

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
  bool _searching = false;
  List<FoodEntry> _frequent = const [];
  List<FoodEntry> _yesterday = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final body = Services.of(context).body;
    final now = DateTime.now();
    Future.wait([body.frequentFoods(), body.foodsOn(DateTime(now.year, now.month, now.day - 1))]).then((r) {
      if (!mounted) return;
      setState(() {
        _frequent = r[0];
        _yesterday = r[1];
      });
    });
  }

  void _fill(String label, double kcal, double protein) => setState(() {
        _food.text = label;
        _kcal.text = kcal.round().toString();
        _protein.text = protein.round().toString();
      });

  Future<void> _scan() async {
    final lookup = Services.of(context).foodLookup;
    final messenger = ScaffoldMessenger.of(context);
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const BarcodeScanScreen()));
    if (code == null || !mounted) return;
    setState(() => _searching = true);
    FoodProduct? product;
    String? error;
    try {
      product = await lookup.byBarcode(code);
    } catch (e) {
      error = 'Sin conexión con Open Food Facts';
    }
    if (!mounted) return;
    setState(() => _searching = false);
    if (product == null) {
      messenger.showSnackBar(SnackBar(content: Text(error ?? 'No se encontró el código $code. Escríbelo a mano.')));
      return;
    }
    final grams = await _askGrams(product);
    if (grams != null) _fill('${product.name} (${grams.round()} g)', product.kcalFor(grams), product.proteinFor(grams));
  }

  Future<double?> _askGrams(FoodProduct p) {
    final ctrl = TextEditingController(text: (p.servingG ?? 100).round().toString());
    return showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(p.name),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p.kcalPer100g.round()} kcal y ${decimal(p.proteinPer100g)} g de proteína por 100 g.'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '¿Cuántos gramos?'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(BodyLog.parse(ctrl.text)),
            child: const Text('Usar'),
          ),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  Future<void> _repeatYesterday() async {
    final foods = _yesterday;
    final total = foods.fold(0.0, (a, f) => a + f.kcal);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Repetir lo de ayer'),
        content: Text('Registrar hoy ${foods.length} comidas (${thousands(total)} kcal):\n'
            '${foods.map((f) => '· ${f.label}').join('\n')}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Registrar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final log = BodyLog(Services.of(context));
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    for (final f in foods) {
      final error = await log.addFood(
        label: f.label,
        kcal: f.kcal.toString(),
        protein: f.proteinG.toString(),
      );
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
        return;
      }
    }
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text('${foods.length} comidas registradas')));
  }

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
                icon: const Icon(CupertinoIcons.play_fill),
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
                  ButtonSegment(value: _Mode.weight, label: Text('Peso'), icon: Icon(CupertinoIcons.gauge)),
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
                    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _searching ? null : _scan,
                              icon: _searching
                                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(CupertinoIcons.qrcode_viewfinder),
                              label: const Text('Escanear'),
                            ),
                          ),
                          if (_yesterday.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _repeatYesterday,
                                icon: const Icon(CupertinoIcons.arrow_counterclockwise),
                                label: const Text('Lo de ayer'),
                              ),
                            ),
                          ],
                        ]),
                        if (_frequent.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text('FRECUENTES', style: Gz.kickerStyle),
                          const SizedBox(height: 6),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            for (final f in _frequent)
                              ActionChip(
                                label: Text('${f.label} · ${f.kcal.round()}'),
                                onPressed: () => _fill(f.label, f.kcal, f.proteinG),
                              ),
                          ]),
                        ],
                        const SizedBox(height: 10),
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
