import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Vidrio: desenfoca lo que pasa por debajo (ADR 0007).
///
/// Solo para capas que flotan sobre contenido (barra de navegación, botón +,
/// controles de la sesión). Es el único lugar con `BackdropFilter`: si en el
/// teléfono real cuesta demasiado, se cambia aquí por un fondo translúcido.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 32,
    this.padding = EdgeInsets.zero,
    this.blur = 24,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      // La sombra va fuera del recorte para que se vea.
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(color: Gz.glassEdge),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Gz.glassTop, Gz.glassBottom],
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Botón redondo de vidrio (el + de registro rápido).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.size = 64});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Glass(
          radius: size / 2,
          child: SizedBox.square(
            dimension: size,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: Icon(icon, color: Gz.text, size: 26),
              ),
            ),
          ),
        ),
      );
}

/// Brillo ambiental del acento arriba de la pantalla: da al vidrio algo que
/// refractar sin decorar el contenido.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({super.key, this.alignment = const Alignment(-0.6, -1.15)});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: alignment,
              radius: 0.95,
              colors: [Gz.accent.withValues(alpha: 0.16), Gz.accent.withValues(alpha: 0)],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      );
}
