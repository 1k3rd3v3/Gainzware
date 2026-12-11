/// Sistema de diseño de Gainzware: oscuro, monocromo más un acento (ADR 0007).
///
/// - El color NO decora: comunica. Blanco = acción principal; acento =
///   datos y progreso; rojo = avisos. Todo lo demás son grises.
/// - Tarjetas opacas en rejilla bento. El vidrio (`Glass`) solo en capas que
///   flotan sobre contenido: barra de navegación, botón +, controles.
/// - Minimalista en lo visual, NO en los datos: la información se muestra
///   completa, con jerarquía (números grandes, unidades pequeñas y apagadas).
/// - Los widgets reutilizables están en `lib/app/ui/`.
library;

import 'package:material_ui/material_ui.dart';

/// Tokens de color: úsalos por su nombre, nunca un `Color(0x…)` suelto.
abstract final class Gz {
  static const bg = Color(0xFF0A0A0B);
  static const surface = Color(0xFF141416);
  static const surfaceHigh = Color(0xFF1C1C1F);
  static const edge = Color(0xFF222225);
  static const outline = Color(0xFF3A3A3F);
  static const text = Color(0xFFF4F4F5);
  static const muted = Color(0xFFA1A1AA);

  /// Texto terciario. Contraste ≥4.5:1 sobre `surface` (texto pequeño legible).
  static const dim = Color(0xFF8A8A93);

  /// Vidrio: relleno translúcido y borde claro (solo en `Glass`).
  static const glassTop = Color(0x99303036);
  static const glassBottom = Color(0x8C1C1C20);
  static const glassEdge = Color(0x24FFFFFF);

  /// Acento: solo datos y progreso (anillos, tendencias, series hechas,
  /// el día de hoy). Nunca decoración ni acción principal (ADR 0007).
  static const accent = Color(0xFFC6F432);

  /// Avisos (molestias, fatiga, volumen excesivo).
  static const warn = Color(0xFFFF6B6B);

  static const radius = 16.0;

  /// Radio de las tarjetas bento.
  static const cardRadius = 24.0;

  /// Margen lateral de las pantallas y separación de la rejilla.
  static const gutter = 20.0;
  static const gap = 12.0;

  /// Duraciones de las animaciones: rápidas para no hacer esperar.
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 600);

  // Estilos de texto con nombre, para la jerarquía de la rejilla.
  static const titleStyle = TextStyle(
    fontFamily: font,
    fontSize: 34,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
    color: text,
  );
  static const labelStyle = TextStyle(fontFamily: font, fontSize: 13, fontWeight: FontWeight.w600, color: muted);
  static const noteStyle = TextStyle(fontFamily: font, fontSize: 12, height: 1.35, color: muted);
  static const kickerStyle = TextStyle(
    fontFamily: font,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    color: dim,
  );
  static const font = 'Jakarta';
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
        fontFamily: Gz.font,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: Gz.text,
      ),
    ),
    cardTheme: CardThemeData(
      color: Gz.surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Gz.radius),
        side: const BorderSide(color: Gz.edge),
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
      backgroundColor: Gz.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Gz.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Gz.edge),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Gz.text,
      contentTextStyle: const TextStyle(fontFamily: Gz.font, color: Gz.bg, fontWeight: FontWeight.w600),
      shape: rounded(14),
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
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

/// Número grande con su unidad pequeña y apagada: "62.4 kg".
class ValueUnit extends StatelessWidget {
  const ValueUnit(this.value, this.unit, {super.key, this.size = 28});

  final String value;
  final String unit;
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.035 * size,
              height: 1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (unit.isNotEmpty)
            TextSpan(
              text: ' $unit',
              style: TextStyle(fontSize: size * 0.48, fontWeight: FontWeight.w600, color: Gz.muted),
            ),
        ]),
        maxLines: 1,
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
