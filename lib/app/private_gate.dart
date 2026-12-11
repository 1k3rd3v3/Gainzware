import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum GateResult { unlocked, cancelled, unavailable }

/// Bloqueo para datos sensibles (medidas y fotos): huella o PIN del
/// teléfono. Es una interfaz para poder probar las pantallas sin sensor.
abstract interface class PrivateGate {
  Future<GateResult> unlock(String reason);
}

class LocalAuthGate implements PrivateGate {
  final _auth = LocalAuthentication();

  @override
  Future<GateResult> unlock(String reason) async {
    try {
      // Sin bloqueo de pantalla configurado no hay nada que proteja los
      // datos: se informa en vez de abrir sin protección.
      if (!await _auth.isDeviceSupported()) return GateResult.unavailable;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        // Huella o, si no hay, el PIN/patrón del teléfono.
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      return ok ? GateResult.unlocked : GateResult.cancelled;
    } on LocalAuthException {
      return GateResult.cancelled;
    } on PlatformException {
      return GateResult.unavailable;
    } on MissingPluginException {
      return GateResult.unavailable;
    }
  }
}
