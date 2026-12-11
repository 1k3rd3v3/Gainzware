import 'package:flutter/services.dart';

/// Funciones del teléfono que usa la sesión (ADR 0008).
abstract final class Device {
  static const _screen = MethodChannel('gainzware/screen');

  /// Mantiene la pantalla encendida mientras entrenas. Si la plataforma no
  /// lo soporta (tests, escritorio), no hace nada.
  static Future<void> keepScreenOn(bool on) async {
    try {
      await _screen.invokeMethod<void>('keepOn', on);
    } on MissingPluginException {
      // Sin canal nativo: no es un error.
    } on PlatformException {
      // Fallo del sistema: la sesión sigue funcionando.
    }
  }

  /// Vibración corta: confirma una serie guardada sin mirar la pantalla.
  static Future<void> tapFeedback() => HapticFeedback.mediumImpact();

  /// Vibración fuerte: el descanso terminó.
  static Future<void> alertFeedback() => HapticFeedback.heavyImpact();
}
