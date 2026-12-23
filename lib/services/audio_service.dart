import 'package:flutter_tts/flutter_tts.dart';

class AudioService {
  AudioService();

  final FlutterTts tts = FlutterTts();

  bool musicEnabled = false;
  bool effectsEnabled = false;
  bool voiceEnabled = true;

  Future<void> init() async {
    try {
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.48);
    } catch (_) {}
  }

  Future<void> playMusic(bool enabled) async {
    musicEnabled = enabled;
  }

  Future<void> speak(String phrase) async {
    if (!voiceEnabled) return;
    try {
      await tts.stop();
      await tts.speak(phrase);
    } catch (_) {}
  }

  Future<void> stopVoice() async {
    try {
      await tts.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    await stopVoice();
  }
}
