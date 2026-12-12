import 'package:material_ui/material_ui.dart';

import '../data/connection.dart' show SecretStore;
import 'theme.dart';

/// Acento elegido en Ajustes (ADR 0017). Se guarda en el almacén seguro
/// que ya usa la app (no es un secreto, pero así no hace falta otra
/// dependencia) y se aplica a toda la interfaz al momento.
class AccentPrefs {
  const AccentPrefs(this._store);

  final SecretStore _store;
  static const _key = 'ui.accent';

  /// Lee el acento guardado y lo aplica. Sin guardar: verde neón.
  Future<AccentChoice> load() async {
    final name = await _store.read(_key);
    final choice = AccentChoice.values.where((c) => c.name == name).firstOrNull ?? AccentChoice.neon;
    Gz.accentChoice = choice;
    return choice;
  }

  /// Guarda [choice], lo aplica y repinta toda la app sin perder la
  /// pantalla en la que estás.
  Future<void> set(BuildContext context, AccentChoice choice) async {
    Gz.accentChoice = choice;
    repaintAll(context);
    await _store.write(_key, choice.name);
  }
}

/// Marca para reconstruir todos los elementos de la app: los colores del
/// acento se leen en cada `build`, así que reconstruir basta para cambiarlo
/// sin reiniciar la navegación.
void repaintAll(BuildContext context) {
  void mark(Element e) {
    e.markNeedsBuild();
    e.visitChildren(mark);
  }

  final root = WidgetsBinding.instance.rootElement;
  if (root != null) mark(root);
}

/// Muestras de acento para elegir: un círculo de cada color con su nombre.
class AccentPicker extends StatelessWidget {
  const AccentPicker({super.key, required this.selected, required this.onChanged});

  final AccentChoice selected;
  final ValueChanged<AccentChoice> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in AccentChoice.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: c == selected,
                label: 'Acento ${c.label}',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(c),
                  child: Column(children: [
                    AnimatedContainer(
                      duration: Gz.fast,
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: c == selected ? Gz.text : Colors.transparent, width: 2),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.color,
                          boxShadow: [BoxShadow(color: c.color.withValues(alpha: 0.45), blurRadius: 12)],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      c.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: c == selected ? FontWeight.w700 : FontWeight.w500,
                        color: c == selected ? Gz.text : Gz.muted,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
        ],
      );
}
