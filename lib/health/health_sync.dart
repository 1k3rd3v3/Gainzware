import '../data/connection.dart';
import '../data/training_repository.dart';
import 'health_source.dart';

/// Une Health Connect con la base: recuerda si lo conectaste, importa los
/// pesajes de la báscula y lee el sueño de anoche.
class HealthSync {
  HealthSync(this._source, this._secrets, this._body);

  final HealthSource _source;
  final SecretStore _secrets;
  final BodyRepository _body;

  static const _key = 'gainzware.health_connected.v1';

  Future<bool> isConnected() async {
    try {
      return await _secrets.read(_key) == 'yes';
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAvailable() => _source.isAvailable();

  Future<bool> connect() async {
    final ok = await _source.connect();
    if (ok) await _secrets.write(_key, 'yes');
    return ok;
  }

  Future<void> disconnect() async {
    await _source.disconnect();
    await _secrets.write(_key, 'no');
  }

  /// Lee sin escribir nada (para la pantalla Hoy). null si no está conectado.
  Future<HealthSnapshot?> peek(DateTime now) async {
    if (!await isConnected()) return null;
    try {
      return await _source.read(now);
    } catch (_) {
      return null;
    }
  }

  /// Importa los pesajes nuevos. Devuelve cuántos entraron.
  Future<int> importWeights(DateTime now) async {
    final snapshot = await peek(now);
    if (snapshot == null) return 0;
    final existing = await _body.weights(since: now.subtract(const Duration(days: 31)));
    final fresh = newWeighIns(snapshot.weights, existing.map((w) => w.date));
    for (final (at, kg) in fresh) {
      await _body.addWeight(kg: kg, measuredAt: at);
    }
    return fresh.length;
  }
}
