import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'glass.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Barra de navegación flotante de vidrio. El contenido pasa por debajo.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({super.key, required this.items, required this.index, required this.onSelect});

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Glass(
        radius: 32,
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              for (final (i, item) in items.indexed)
                Expanded(child: _Item(item: item, selected: i == index, onTap: () => onSelect(i))),
            ],
          ),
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
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: AnimatedContainer(
              duration: Gz.medium,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: selected ? const Color(0x1FFFFFFF) : Colors.transparent,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(selected ? item.selectedIcon : item.icon, size: 22, color: selected ? Gz.text : Gz.muted),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? Gz.text : Gz.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
