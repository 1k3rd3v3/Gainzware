import 'dart:ui' as ui show FragmentProgram, ImageFilter;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Vidrio líquido: desenfoca y satura lo que pasa por debajo, con un borde de
/// luz que imita el canto de un cristal (ADR 0011).
///
/// Solo para la capa de controles que flota sobre el contenido (barra,
/// botón +, barra superior, controles de la sesión, hojas). Nunca en tarjetas
/// ni sobre la cámara. Es el único lugar con `BackdropFilter`: si en el
/// teléfono real cuesta demasiado, se cambia aquí por un fondo translúcido.
class Glass extends StatefulWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 32,
    this.padding = EdgeInsets.zero,
    this.blur = 9,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double blur;
  final bool shadow;

  static ui.FragmentProgram? _program;

  /// Carga el shader de refracción una vez, al arrancar. Si el teléfono no
  /// lo admite (sin Impeller) o falla, el vidrio usa solo el desenfoque.
  static Future<void> preload() async {
    try {
      if (!ui.ImageFilter.isShaderFilterSupported) return;
      _program = await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag');
    } catch (_) {
      _program = null;
    }
  }

  /// Desenfoque más saturación: los colores de detrás se ven vivos a través
  /// del vidrio, como en el material de Apple, en vez de grises.
  static ImageFilter filter(double blur) => ImageFilter.compose(
        outer: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        inner: const ColorFilter.matrix(_saturate),
      );

  /// Vidrio líquido completo: primero desenfoca y satura; después el shader
  /// curva la luz en el canto (refracción) con una leve separación de colores.
  ///
  /// [rect] es dónde está el vidrio en la pantalla, en píxeles físicos: el
  /// shader recibe la pantalla entera y necesita saber dónde curvar. Sin él
  /// (el primer fotograma), solo desenfoca.
  static ImageFilter liquid({required double blur, required double radius, required double dpr, Rect? rect}) {
    final program = _program;
    if (program == null || rect == null) return filter(blur);
    final shader = program.fragmentShader()
      ..setFloat(2, rect.left)
      ..setFloat(3, rect.top)
      ..setFloat(4, rect.width)
      ..setFloat(5, rect.height)
      ..setFloat(6, radius * dpr)
      ..setFloat(7, 14 * dpr)
      ..setFloat(8, 22 * dpr);
    return ImageFilter.compose(outer: ImageFilter.shader(shader), inner: filter(blur));
  }

  // Matriz de saturación ×1,6 (pesos de luminancia Rec. 709).
  static const _saturate = <double>[
    1.4725, -0.4290, -0.0434, 0, 0, //
    -0.1275, 1.1710, -0.0434, 0, 0, //
    -0.1275, -0.4290, 1.5566, 0, 0, //
    0, 0, 0, 1, 0,
  ];

  @override
  State<Glass> createState() => _GlassState();
}

/// Sigue dónde está cada vidrio en pantalla tras cada fotograma (también
/// cuando se mueve sin reconstruirse, p. ej. en una transición). Un solo
/// callback para todos los vidrios; solo reconstruye el que se movió.
class _GlassState extends State<Glass> {
  static final _alive = <_GlassState>{};
  static bool _hooked = false;

  Rect? _rect;

  static void _afterFrame(Duration _) {
    for (final g in _alive.toList()) {
      g._measure();
    }
  }

  @override
  void initState() {
    super.initState();
    _alive.add(this);
    if (!_hooked) {
      _hooked = true;
      WidgetsBinding.instance.addPersistentFrameCallback(_afterFrame);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void dispose() {
    _alive.remove(this);
    super.dispose();
  }

  void _measure() {
    if (!mounted || Glass._program == null) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final r = (box.localToGlobal(Offset.zero) * dpr) & (box.size * dpr);
    final old = _rect;
    if (old != null &&
        (old.left - r.left).abs() < 0.5 &&
        (old.top - r.top).abs() < 0.5 &&
        (old.width - r.width).abs() < 0.5 &&
        (old.height - r.height).abs() < 0.5) {
      return;
    }
    // Fuera de la fase de construcción: pide otro fotograma con la posición.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _rect = r);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      // La sombra va fuera del recorte para que se vea.
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: widget.shadow
            ? const [
                BoxShadow(color: Color(0x66000000), blurRadius: 32, offset: Offset(0, 14)),
                BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: Glass.liquid(
            blur: widget.blur,
            radius: radius,
            dpr: MediaQuery.devicePixelRatioOf(context),
            rect: _rect,
          ),
          child: CustomPaint(
            foregroundPainter: _RimPainter(radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                color: Gz.glassTint,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Gz.glassTop, Gz.glassBottom],
                ),
              ),
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Canto de luz del vidrio: brillante arriba a la izquierda, se apaga en los
/// lados y vuelve tenue abajo a la derecha (la luz "atraviesa" el cristal).
class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Gz.glassRim, Gz.glassEdge, Color(0x0AFFFFFF), Color(0x38FFFFFF)],
          stops: [0, 0.32, 0.62, 1],
        ).createShader(rect),
    );
    // Reflejo especular: un velo de luz arriba que se desvanece hacia la
    // mitad, sin bordes visibles.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
          stops: [0, 0.55],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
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
        child: _Squish(
          onTap: onPressed,
          child: Glass(
            radius: size / 2,
            child: SizedBox.square(
              dimension: size,
              child: Icon(icon, color: Gz.text, size: 26),
            ),
          ),
        ),
      );
}

/// Al pulsar, el vidrio se aplasta un poco y vuelve con rebote, como una gota.
class _Squish extends StatefulWidget {
  const _Squish({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_Squish> createState() => _SquishState();
}

class _SquishState extends State<_Squish> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapUp: (_) => setState(() => _down = false),
          onTapCancel: () => setState(() => _down = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? 0.9 : 1,
            duration: _down ? Gz.fast : Gz.medium,
            curve: _down ? Curves.easeOut : Gz.spring,
            child: widget.child,
          ),
        ),
      );
}

/// Dónde se colocan los dos focos de luz en cada pestaña. Al cambiar de
/// pestaña se deslizan a su nueva posición.
const lightLayouts = <(Alignment, Alignment)>[
  (Alignment(-0.9, -1.05), Alignment(1.1, -0.35)),
  (Alignment(0.95, -1.0), Alignment(-1.2, -0.2)),
  (Alignment(-0.2, -1.15), Alignment(1.15, 0.1)),
  (Alignment(1.0, -0.9), Alignment(-1.0, -0.55)),
];

/// Luz ambiental: un foco del acento y otro violeta, muy difusos.
///
/// [layout] elige la composición (una por pestaña) y [scroll] la desplaza
/// hacia arriba al bajar por el contenido, con paralaje. Solo se repinta
/// cuando algo de eso cambia: en reposo no consume.
class LightField extends StatelessWidget {
  const LightField({super.key, this.layout = 0, this.scroll = 0});

  final int layout;
  final double scroll;

  @override
  Widget build(BuildContext context) {
    final (a, b) = lightLayouts[layout % lightLayouts.length];
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<_Lights>(
          tween: _LightsTween(end: _Lights(a, b)),
          duration: still ? Duration.zero : Gz.drift,
          curve: Curves.easeInOutCubic,
          builder: (context, l, _) => CustomPaint(
            painter: _LightPainter(l, still ? 0 : scroll),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _Lights {
  const _Lights(this.warm, this.soft);
  final Alignment warm;
  final Alignment soft;
}

class _LightsTween extends Tween<_Lights> {
  _LightsTween({required super.end}) : super(begin: end);

  @override
  _Lights lerp(double t) => _Lights(
        Alignment.lerp(begin!.warm, end!.warm, t)!,
        Alignment.lerp(begin!.soft, end!.soft, t)!,
      );
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.lights, this.scroll);

  final _Lights lights;
  final double scroll;

  @override
  void paint(Canvas canvas, Size size) {
    // Paralaje: la luz sube a un tercio de la velocidad del contenido.
    final lift = (scroll * 0.35).clamp(0.0, size.height * 0.6);
    void orb(Alignment at, double radius, Color color, double alpha) {
      final c = at.alongSize(size) - Offset(0, lift);
      final r = size.width * radius;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: alpha), color.withValues(alpha: alpha * 0.35), color.withValues(alpha: 0)],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Laboratorio (ADR 0017): el acento y un azul frío se cruzan detrás del
    // contenido, más tenues que en la 1.x; dan profundidad y algo vivo que
    // el vidrio pueda refractar.
    orb(lights.warm, 1.05, Gz.accent, 0.16);
    orb(lights.soft, 0.95, const Color(0xFF9CA3AF), 0.05);

    // Rejilla de papel milimetrado: cada 24 px y una mayor cada 4 celdas.
    // Se desplaza con la luz (paralaje), no con el contenido.
    const cell = 24.0;
    final minor = Paint()
      ..color = Gz.gridMinor
      ..strokeWidth = 1;
    final major = Paint()
      ..color = Gz.gridMajor
      ..strokeWidth = 1;
    final offsetY = -(lift % (cell * 4));
    for (var i = 0; i * cell <= size.width; i++) {
      final x = i * cell + 0.5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), i % 4 == 0 ? major : minor);
    }
    for (var i = 0; offsetY + i * cell <= size.height; i++) {
      final y = offsetY + i * cell + 0.5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), i % 4 == 0 ? major : minor);
    }
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.scroll != scroll || old.lights.warm != lights.warm || old.lights.soft != lights.soft;
}
