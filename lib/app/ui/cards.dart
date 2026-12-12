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
          scale: _down ? 0.965 : 1,
          duration: _down ? Gz.fast : Gz.medium,
          curve: _down ? Curves.easeOut : Gz.spring,
          child: widget.child,
        ),
      );
}

/// Superficie de contenido (ADR 0011): opaca, cálida y un poco más clara
/// arriba, con un canto de luz muy tenue. No es vidrio: el vidrio es para
/// los controles que flotan.
class GzCard extends StatelessWidget {
  const GzCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.borderColor,
    this.semanticLabel,
    this.radius = Gz.cardRadius,
    this.marked = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Marcas de esquina tipo visor de instrumento: solo en las piezas
  /// protagonistas, para que destaquen (ADR 0017).
  final bool marked;

  /// Solo para avisos (p. ej. rojo en el del respaldo).
  final Color? borderColor;
  final String? semanticLabel;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? Gz.cardEdge),
    );
    // Material (no DecoratedBox): así las filas tocables de dentro muestran
    // su efecto al pulsar.
    final card = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 10))],
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Gz.cardTop, Gz.cardBottom],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        child: Padding(padding: padding, child: child),
      ),
    );
    final framed = marked ? CustomPaint(foregroundPainter: _CornerMarks(Gz.accent), child: card) : card;
    if (onTap == null) return framed;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: PressableScale(onTap: onTap, child: framed),
    );
  }
}

/// Cuatro escuadras finas en las esquinas, separadas del borde.
class _CornerMarks extends CustomPainter {
  const _CornerMarks(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 7.0, len = 12.0;
    final p = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    final r = Rect.fromLTWH(inset, inset, size.width - 2 * inset, size.height - 2 * inset);
    for (final (corner, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy + dy * len)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx + dx * len, corner.dy),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_CornerMarks old) => old.color != color;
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
          color: accent ? Gz.accent : (warn ? Gz.warn.withValues(alpha: 0.14) : const Color(0x14FFFFFF)),
          border: accent || warn ? null : Border.all(color: const Color(0x14FFFFFF)),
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

/// Pastilla teñida con el color de una métrica (verde peso, cian fuerza…).
class TintPill extends StatelessWidget {
  const TintPill(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      );
}

/// Botón redondo de 44 px con icono (ajustes, ver rutina, cerrar). Es un
/// control de la barra: translúcido con canto de luz, pero sin desenfoque
/// (no flota sobre contenido que se mueva, así que no hace falta pagarlo).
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
          backgroundColor: const Color(0x14FFFFFF),
          foregroundColor: Gz.text,
          side: const BorderSide(color: Color(0x1FFFFFFF)),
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
        padding: const EdgeInsets.fromLTRB(Gz.gutter, 18, Gz.gutter, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kicker != null)
                    Text(kicker!, style: Gz.labelStyle.copyWith(color: Gz.accent, letterSpacing: 0.1)),
                  Text(title, style: Gz.titleStyle),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

/// Aparece con un desvanecido, un pequeño ascenso y una escala que se asienta
/// con muelle, escalonado por [index]. Con "reducir movimiento" aparece sin
/// animar.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final i = index.clamp(0, 8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Gz.slow + Duration(milliseconds: 60 * i),
      curve: Interval(0.09 * i / (1 + 0.09 * 8), 1, curve: Curves.linear),
      child: child,
      builder: (context, v, child) {
        final move = Gz.spring.transform(v);
        return Opacity(
          opacity: Curves.easeOut.transform(v),
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - move)),
            child: Transform.scale(scale: 0.955 + 0.045 * move, child: child),
          ),
        );
      },
    );
  }
}
