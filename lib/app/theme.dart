/// Sistema de diseño de Gainzware, "Telemetría" (ADR 0018, sobre 0017).
///
/// - **Cyber-fitness limpio y técnico:** fondo carbón, tarjetas de gris
///   metálico con borde de 1 px y esquinas firmes (6–8 px), rejilla tenue de
///   fondo y marcas de visor en las piezas protagonistas.
/// - **Dos capas:** el contenido en superficies opacas; el vidrio líquido
///   (`Glass`) solo en la capa de controles. Nunca en tarjetas ni sobre la
///   cámara.
/// - **Acento elegible** en Ajustes ([AccentChoice]: verde neón por
///   defecto o naranja intenso): marca y entrenamiento.
/// - **Un color por métrica:** acento = entrenamiento, azul = peso,
///   amarillo = calorías, violeta = recuperación, cian = fuerza. Blanco =
///   acción principal; rojo = avisos.
/// - **Tipografía:** Rajdhani (geométrica condensada) en títulos, Inter en
///   textos y JetBrains Mono en cifras, unidades y etiquetas.
/// - Minimalista en lo visual, NO en los datos.
/// - Los widgets reutilizables están en `lib/app/ui/`.
library;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Acentos disponibles (ADR 0018).
enum AccentChoice {
  neon('Verde neón', Color(0xFF39FF14)),
  orange('Naranja intenso', Color(0xFFFF5500));

  const AccentChoice(this.label, this.color);
  final String label;
  final Color color;
}

/// Tokens de color: úsalos por su nombre, nunca un `Color(0x…)` suelto.
abstract final class Gz {
  static const bg = Color(0xFF0D0F12);
  static const surface = Color(0xFF121417);
  static const surfaceHigh = Color(0xFF1E2229);
  static const edge = Color(0xFF2A2F38);
  static const outline = Color(0xFF3B424E);
  static const text = Color(0xFFF2F4F7);
  static const muted = Color(0xFF9CA3AF);

  /// Texto terciario. Contraste ≥4.5:1 sobre `surfaceHigh` (texto pequeño legible).
  static const dim = Color(0xFF8A929E);

  /// Vidrio líquido: relleno casi transparente, borde de luz (solo en `Glass`).
  static const glassTop = Color(0x2EFFFFFF);
  static const glassBottom = Color(0x0FFFFFFF);
  static const glassTint = Color(0x66121417);
  static const glassEdge = Color(0x29FFFFFF);
  static const glassRim = Color(0x99FFFFFF);

  /// Tarjetas: gris metálico con un borde fino.
  static const cardTop = Color(0xFF1E2229);
  static const cardBottom = Color(0xFF191C22);
  static const cardEdge = Color(0x17FFFFFF);

  /// Rejilla de fondo: líneas finas y mayores.
  static const gridMinor = Color(0x06FFFFFF);
  static const gridMajor = Color(0x0CFFFFFF);

  /// Acento elegido. Cambiarlo cambia toda la app (`repaintAll`).
  static AccentChoice accentChoice = AccentChoice.neon;

  /// Color de marca y de entrenamiento (series, carga, bloque).
  static Color get accent => accentChoice.color;

  /// Colores por métrica. El peso deja el verde a la marca y pasa a azul.
  static Color get training => accent;
  static const weight = Color(0xFF4D7CFF);
  static const kcal = Color(0xFFFFD23F);
  static const recovery = Color(0xFFA78BFA);
  static const strength = Color(0xFF38C9F0);

  /// Avisos (molestias, fatiga, volumen excesivo).
  static const warn = Color(0xFFF43F5E);

  /// Esquinas firmes, ligeramente redondeadas (ADR 0018).
  static const radius = 6.0;

  /// Radio de las tarjetas.
  static const cardRadius = 8.0;

  /// Margen lateral de las pantallas y separación entre bloques.
  static const gutter = 20.0;
  static const gap = 12.0;

  /// Duraciones: rápidas para no hacer esperar; la luz se mueve despacio.
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 360);
  static const slow = Duration(milliseconds: 720);
  static const drift = Duration(milliseconds: 1100);

  /// Muelle con rebote visible (animación expresiva, ADR 0012).
  static const spring = Cubic(0.18, 0.95, 0.22, 1.14);

  // Estilos de texto con nombre, para la jerarquía.
  static const titleStyle = TextStyle(
    fontFamily: display,
    fontSize: 38,
    height: 1.05,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: text,
  );
  static const labelStyle = TextStyle(fontFamily: font, fontSize: 13, fontWeight: FontWeight.w600, color: muted);
  static const noteStyle = TextStyle(fontFamily: font, fontSize: 12.5, height: 1.4, color: muted);
  /// Etiqueta de instrumento: mono, mayúsculas espaciadas.
  static const kickerStyle = TextStyle(
    fontFamily: mono,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
    color: dim,
  );

  /// Unidades y datos pequeños en mono (kg, %, °/s…).
  static const monoStyle = TextStyle(fontFamily: mono, fontSize: 12, fontWeight: FontWeight.w500, color: muted);

  /// Cifras: JetBrains Mono, de ancho fijo por diseño (no bailan al cambiar).
  static TextStyle number(double size, {Color color = text}) => TextStyle(
        fontFamily: mono,
        fontSize: size,
        height: 1,
        fontWeight: size >= 28 ? FontWeight.w700 : FontWeight.w600,
        letterSpacing: -0.04 * size,
        color: color,
      );

  static const font = 'Inter';
  static const display = 'Rajdhani';
  static const mono = 'JetBrainsMono';
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Gz.text,
    onPrimary: Gz.bg,
    primaryContainer: Gz.surfaceHigh,
    onPrimaryContainer: Gz.text,
    secondary: Gz.muted,
    onSecondary: Gz.bg,
    secondaryContainer: Color(0xFF2A2A2E),
    onSecondaryContainer: Gz.text,
    tertiary: Gz.muted,
    onTertiary: Gz.bg,
    error: Gz.warn,
    onError: Gz.bg,
    surface: Gz.bg,
    onSurface: Gz.text,
    onSurfaceVariant: Gz.muted,
    surfaceContainerLowest: Gz.bg,
    surfaceContainerLow: Gz.surface,
    surfaceContainer: Gz.surface,
    surfaceContainerHigh: Gz.surfaceHigh,
    surfaceContainerHighest: Color(0xFF26262A),
    outline: Gz.outline,
    outlineVariant: Gz.edge,
    inverseSurface: Gz.text,
    onInverseSurface: Gz.bg,
    shadow: Colors.transparent,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: Gz.font);
  final text = base.textTheme.apply(bodyColor: Gz.text, displayColor: Gz.text);
  RoundedRectangleBorder rounded([double r = Gz.radius]) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

  return base.copyWith(
    scaffoldBackgroundColor: Gz.bg,
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: text.bodySmall?.copyWith(color: Gz.muted, height: 1.4),
      labelSmall: text.labelSmall?.copyWith(color: Gz.muted, fontWeight: FontWeight.w600),
    ),
    splashFactory: InkRipple.splashFactory,
    highlightColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: Gz.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: Gz.display,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: Gz.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: Gz.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Gz.cardEdge),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Gz.edge, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Gz.bg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Gz.surfaceHigh,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: Gz.font,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? Gz.text : Gz.dim,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? Gz.text : Gz.dim)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Gz.text,
        foregroundColor: Gz.bg,
        disabledBackgroundColor: Gz.surfaceHigh,
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontFamily: Gz.font, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Gz.text,
        side: const BorderSide(color: Gz.outline),
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Gz.text),
    ),
    // Secundario a propósito: la acción principal (blanca) es la del
    // contenido, p. ej. "Guardar serie". Dos botones blancos se funden.
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Gz.surfaceHigh,
      foregroundColor: Gz.text,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: StadiumBorder(side: BorderSide(color: Gz.outline)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide(color: Gz.outline)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Gz.text : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Gz.bg : Gz.text),
      ),
    ),
    // Chip seleccionado: gris claro con borde y marca, NO blanco (el blanco
    // es para la acción principal). Así el texto siempre es legible.
    chipTheme: ChipThemeData(
      backgroundColor: Gz.surface,
      selectedColor: const Color(0xFF2E2E34),
      checkmarkColor: Gz.text,
      side: WidgetStateBorderSide.resolveWith((s) =>
          BorderSide(color: s.contains(WidgetState.selected) ? Gz.muted : Gz.outline)),
      labelStyle: const TextStyle(fontFamily: Gz.font, color: Gz.text, fontWeight: FontWeight.w600),
      secondaryLabelStyle: const TextStyle(fontFamily: Gz.font, color: Gz.text, fontWeight: FontWeight.w700),
      shape: rounded(12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Gz.bg : Gz.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Gz.text : Gz.surfaceHigh),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Gz.text,
      inactiveTrackColor: Gz.surfaceHigh,
      thumbColor: Gz.text,
      trackHeight: 6,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Gz.surfaceHigh,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Gz.outline),
      ),
      labelStyle: const TextStyle(color: Gz.muted),
      floatingLabelStyle: const TextStyle(color: Gz.text),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Gz.surfaceHigh,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Gz.outline,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: Color(0x1FFFFFFF)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Gz.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0x1FFFFFFF)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Gz.text,
      contentTextStyle: const TextStyle(fontFamily: Gz.font, color: Gz.bg, fontWeight: FontWeight.w600),
      shape: rounded(18),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      iconColor: Gz.text,
      collapsedIconColor: Gz.muted,
      textColor: Gz.text,
      collapsedTextColor: Gz.text,
      shape: Border(),
      collapsedShape: Border(),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    }),
  );
}

/// Número grande con su unidad pequeña y apagada: "62.4 kg".
class ValueUnit extends StatelessWidget {
  const ValueUnit(this.value, this.unit, {super.key, this.size = 28, this.color = Gz.text});

  final String value;
  final String unit;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: value, style: Gz.number(size, color: color)),
          if (unit.isNotEmpty)
            TextSpan(
              text: ' $unit',
              style: TextStyle(fontFamily: Gz.font, fontSize: size * 0.42, fontWeight: FontWeight.w600, color: Gz.muted),
            ),
        ]),
        maxLines: 1,
      );
}

/// Cifra que cuenta desde cero al aparecer (y entre valores al cambiar).
/// [format] la escribe como el resto de la app (coma decimal, miles).
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    this.unit = '',
    this.size = 28,
    this.color = Gz.text,
  });

  final double value;
  final String Function(double) format;
  final String unit;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 1100),
        curve: Curves.easeOutExpo,
        builder: (context, v, _) => Semantics(
          label: '${format(value)} $unit',
          excludeSemantics: true,
          child: ValueUnit(format(v), unit, size: size, color: color),
        ),
      );
}

/// Título de sección en mayúsculas pequeñas, apagado.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text.toUpperCase(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: Gz.muted,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      );
}
