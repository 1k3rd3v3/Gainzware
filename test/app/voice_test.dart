import 'package:flutter_test/flutter_test.dart';
import 'package:gainzware/app/voice.dart';
import 'package:gainzware/data/connection.dart';

class _NoSpanish implements Speaker {
  @override
  Future<SpeakResult> say(String text, {bool interrupt = false}) async => SpeakResult.unavailable;

  @override
  Future<void> stop() async {}
}

void main() {
  test('activada por defecto; si la apagas, calla y se recuerda', () async {
    final secrets = MemorySecretStore();
    final speaker = RecordingSpeaker();
    final voice = Voice(secrets, speaker);
    await voice.load();
    expect(voice.enabled, isTrue);
    await voice.say('1.');
    await voice.setEnabled(false);
    await voice.say('2.');
    expect(speaker.said, ['1.']);

    final again = Voice(secrets, speaker);
    await again.load();
    expect(again.enabled, isFalse);
  });

  test('sin voz en español instalada, lo marca para explicarlo en pantalla', () async {
    final voice = Voice(MemorySecretStore(), _NoSpanish());
    await voice.say('Serie 1 de 3.');
    expect(voice.unavailable, isTrue);
  });

  test('sin canal nativo (tests, escritorio) no falla', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    expect(await const PlatformSpeaker().say('hola'), SpeakResult.unavailable);
  });
}
