import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/connection.dart';

/// Resultado de pedir que se diga algo.
enum SpeakResult { spoken, unavailable }

/// Quien habla. En el teléfono es el texto a voz de Android; en los tests,
/// uno que solo anota (así se prueba qué se dijo sin altavoz).
abstract interface class Speaker {
  /// [interrupt] corta lo que se estaba diciendo: un número viejo ya no
  /// sirve cuando llega la siguiente repetición.
  Future<SpeakResult> say(String text, {bool interrupt = false});
  Future<void> stop();
}

/// Texto a voz de Android por el canal `gainzware/voice` (ADR 0009).
class PlatformSpeaker implements Speaker {
  const PlatformSpeaker();

  static const _channel = MethodChannel('gainzware/voice');

  @override
  Future<SpeakResult> say(String text, {bool interrupt = false}) async {
    try {
      final r = await _channel.invokeMethod<String>('speak', {'text': text, 'flush': interrupt});
      return r == 'unavailable' ? SpeakResult.unavailable : SpeakResult.spoken;
    } on MissingPluginException {
      return SpeakResult.unavailable; // tests o escritorio
    } on PlatformException {
      return SpeakResult.unavailable;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // Sin canal nativo: nada que parar.
    } on PlatformException {
      // El motor de voz falló: no bloquea la sesión.
    }
  }
}

/// Anota lo dicho en vez de hablar (tests).
class RecordingSpeaker implements Speaker {
  final said = <String>[];

  @override
  Future<SpeakResult> say(String text, {bool interrupt = false}) async {
    said.add(text);
    return SpeakResult.spoken;
  }

  @override
  Future<void> stop() async {}
}

/// Voz del entrenador con su preferencia guardada (activada por defecto).
class Voice extends ChangeNotifier {
  Voice(this._secrets, this._speaker);

  final SecretStore _secrets;
  final Speaker _speaker;

  static const _key = 'gainzware.voice_enabled.v1';

  bool enabled = true;

  /// El teléfono no tiene voz en español instalada.
  bool unavailable = false;
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      enabled = (await _secrets.read(_key)) != 'no';
    } catch (_) {
      enabled = true;
    }
    notifyListeners();
  }

  Future<void> setEnabled(bool on) async {
    enabled = on;
    if (!on) await _speaker.stop();
    notifyListeners();
    try {
      await _secrets.write(_key, on ? 'yes' : 'no');
    } catch (_) {
      // Si no se pudo guardar, vale para esta sesión.
    }
  }

  Future<void> say(String text, {bool interrupt = false}) async {
    if (!enabled || text.trim().isEmpty) return;
    final r = await _speaker.say(text, interrupt: interrupt);
    if (r == SpeakResult.unavailable && !unavailable) {
      unavailable = true;
      notifyListeners();
    }
  }

  Future<void> stop() => _speaker.stop();
}
