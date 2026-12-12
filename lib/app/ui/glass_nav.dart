import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart' show HapticFeedback;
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
  const GlassNavBar({super.key, required this.items, required this.index, required this.onSelect, this.centerGap = 0});

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  /// Hueco en el centro para el botón principal (Entrenar), ADR 0018.
  final double centerGap;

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
        radius: 22,
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          height: 52,
          child: LayoutBuilder(
            builder: (context, box) {
              final n = widget.items.length;
              final gap = widget.centerGap;
              final slot = (box.maxWidth - gap) / n;
              // Posición x de la gota: salta el hueco central a mitad de camino.
              double xOf(double p) => p * slot + gap * (p - (n / 2 - 1)).clamp(0.0, 1.0);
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
                        left: xOf(_position) - (w - slot) / 2,
                        top: 0,
                        bottom: 0,
                        width: w,
                        child: const _Droplet(),
                      );
                    },
                  ),
                  Row(
                    children: [
                      for (final (i, item) in widget.items.indexed) ...[
                        if (gap > 0 && i == n ~/ 2) SizedBox(width: gap),
                        Expanded(
                          child: _Item(item: item, selected: i == widget.index, onTap: () => widget.onSelect(i)),
                        ),
                      ],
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
          borderRadius: BorderRadius.circular(16),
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

/// Botón principal "Entrenar" (ADR 0018): círculo grande en el color del
/// acento con su resplandor, icono y etiqueta. Al pulsar se hunde con un
/// muelle y vibra; con texto negro, el contraste es máximo sobre el neón.
class TrainButton extends StatefulWidget {
  const TrainButton({super.key, required this.onPressed, this.size = 76});

  final VoidCallback onPressed;
  final double size;

  @override
  State<TrainButton> createState() => _TrainButtonState();
}

class _TrainButtonState extends State<TrainButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final a = Gz.accent;
    final s = widget.size;
    return Semantics(
      button: true,
      label: 'Entrenar ahora',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) {
          setState(() => _down = false);
          HapticFeedback.mediumImpact();
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: Gz.fast,
          curve: Gz.spring,
          child: Container(
            width: s,
            height: s,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: a,
              border: Border.all(color: Gz.bg, width: 4),
              boxShadow: [
                BoxShadow(color: a.withValues(alpha: 0.45), blurRadius: 24, spreadRadius: 1),
                const BoxShadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 6)),
              ],
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(CupertinoIcons.play_fill, color: Color(0xFF0A0B0D), size: 26),
              const SizedBox(height: 1),
              Text(
                'ENTRENAR',
                style: TextStyle(
                  fontFamily: Gz.display,
                  fontSize: s * 0.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: const Color(0xFF0A0B0D),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
