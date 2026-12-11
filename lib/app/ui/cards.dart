import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Encoge un poco lo que pulsas: confirma el toque sin color decorativo.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && v != _down) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.97 : 1,
          duration: Gz.fast,
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Tarjeta opaca de la rejilla bento.
class GzCard extends StatelessWidget {
  const GzCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor = Gz.edge,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color borderColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Material (no DecoratedBox): así las filas tocables de dentro muestran
    // su efecto al pulsar.
    final card = Material(
      color: Gz.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Gz.cardRadius),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: PressableScale(onTap: onTap, child: card),
    );
  }
}

/// Fila de la rejilla: 1 hijo ocupa todo el ancho; 2 hijos, mitad y mitad.
/// Con `square`, cada mitad es un cuadrado (la retícula bento simétrica).
class BentoRow extends StatelessWidget {
  const BentoRow({super.key, required this.children, this.square = true});

  final List<Widget> children;
  final bool square;

  @override
  Widget build(BuildContext context) {
    assert(children.length == 1 || children.length == 2);
    if (children.length == 1) return children.first;
    Widget cell(Widget w) => Expanded(child: square ? AspectRatio(aspectRatio: 1, child: w) : w);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [cell(children[0]), const SizedBox(width: Gz.gap), cell(children[1])],
      ),
    );
  }
}

/// Módulo bento: etiqueta arriba, dato en el centro y nota abajo.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.child,
    this.footer,
    this.onTap,
    this.center = false,
  });

  final String label;
  final Widget child;
  final String? footer;
  final VoidCallback? onTap;
  final bool center;

  @override
  Widget build(BuildContext context) => GzCard(
        onTap: onTap,
        semanticLabel: label,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Gz.labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
            Align(alignment: center ? Alignment.center : Alignment.centerLeft, child: child),
            Text(
              footer ?? '',
              style: Gz.noteStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: center ? TextAlign.center : TextAlign.start,
            ),
          ],
        ),
      );
}

/// Pastilla pequeña (estado, semana del bloque). `accent` la rellena con el
/// color de datos (p. ej. "Siguiente").
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.accent = false, this.warn = false});

  final String text;
  final bool accent;
  final bool warn;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: accent ? Gz.accent : (warn ? Gz.warn.withValues(alpha: 0.14) : const Color(0x0FFFFFFF)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: accent ? FontWeight.w800 : FontWeight.w600,
            color: accent ? Gz.bg : (warn ? Gz.warn : Gz.text),
          ),
        ),
      );
}

/// Botón redondo de 44 px con icono (ajustes, ver rutina, cerrar).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          fixedSize: const Size.square(44),
          backgroundColor: Gz.surfaceHigh,
          foregroundColor: Gz.text,
          side: const BorderSide(color: Gz.edge),
        ),
      );
}

/// Encabezado grande de cada pestaña: fecha o contexto arriba, título y una
/// acción a la derecha.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.kicker, this.trailing});

  final String title;
  final String? kicker;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gz.gutter, 12, Gz.gutter, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kicker != null) Text(kicker!, style: Gz.noteStyle.copyWith(fontSize: 13)),
                  Text(title, style: Gz.titleStyle),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

/// Aparece con un desvanecido y un pequeño desplazamiento, escalonado por
/// [index]. Con "reducir movimiento" aparece sin animar.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Gz.slow + Duration(milliseconds: 50 * index.clamp(0, 8)),
      curve: Interval(0.08 * index.clamp(0, 8) / (1 + 0.08 * 8), 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child),
      ),
    );
  }
}
