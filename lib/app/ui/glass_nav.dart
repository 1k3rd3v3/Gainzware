import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'glass.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Barra de navegación flotante de vidrio líquido (ADR 0011).
///
/// La pestaña elegida lleva una "gota" de luz que se desliza con un muelle y
/// se estira mientras viaja, como un líquido. El contenido pasa por debajo.
class GlassNavBar extends StatefulWidget {
  const GlassNavBar({super.key, required this.items, required this.index, required this.onSelect});

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar> with SingleTickerProviderStateMixin {
  late final AnimationController _move = AnimationController(vsync: this, duration: Gz.slow);
  late double _from = widget.index.toDouble();
  late double _to = _from;

  @override
  void didUpdateWidget(GlassNavBar old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _from = _position;
    _to = widget.index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _move.value = 1;
    } else {
      _move.forward(from: 0);
    }
  }

  double get _position => _from + (_to - _from) * Gz.spring.transform(_move.value);

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Glass(
        radius: 32,
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          height: 52,
          child: LayoutBuilder(
            builder: (context, box) {
              final slot = box.maxWidth / widget.items.length;
              return Stack(
                children: [
                  AnimatedBuilder(
                    animation: _move,
                    builder: (context, _) {
                      // Se estira hasta un 35 % a mitad del viaje y recupera
                      // su forma al llegar.
                      final stretch = 1 + 0.35 * math.sin(math.pi * _move.value) * (_to - _from).abs().clamp(0, 1);
                      final w = slot * stretch;
                      return Positioned(
                        left: _position * slot - (w - slot) / 2,
                        top: 0,
                        bottom: 0,
                        width: w,
                        child: const _Droplet(),
                      );
                    },
                  ),
                  Row(
                    children: [
                      for (final (i, item) in widget.items.indexed)
                        Expanded(
                          child: _Item(item: item, selected: i == widget.index, onTap: () => widget.onSelect(i)),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      );
}

/// La gota: un vidrio más claro dentro del vidrio, con su propio canto.
class _Droplet extends StatelessWidget {
  const _Droplet();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x33FFFFFF), Color(0x14FFFFFF)],
          ),
          border: Border.all(color: const Color(0x2EFFFFFF)),
        ),
      );
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.selected, required this.onTap});

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        label: item.label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: Gz.medium,
                curve: Gz.spring,
                child: Icon(selected ? item.selectedIcon : item.icon, size: 22, color: selected ? Gz.text : Gz.muted),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: Gz.medium,
                style: TextStyle(
                  fontFamily: Gz.font,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Gz.text : Gz.muted,
                ),
                child: Text(item.label, maxLines: 1),
              ),
            ],
          ),
        ),
      );
}
