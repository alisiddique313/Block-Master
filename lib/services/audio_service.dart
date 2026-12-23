import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AudioService {
  AudioService();

  final AudioPlayer musicPlayer = AudioPlayer();
  final AudioPlayer placePlayer = AudioPlayer();
  final AudioPlayer blastPlayer = AudioPlayer();
  final AudioPlayer collectPlayer = AudioPlayer();
  final AudioPlayer comboPlayer = AudioPlayer();
  final AudioPlayer stingPlayer = AudioPlayer();
  final FlutterTts tts = FlutterTts();

  bool musicEnabled = true;
  bool effectsEnabled = true;
  bool voiceEnabled = true;

  Future<void> init() async {
    try {
      await musicPlayer.setReleaseMode(ReleaseMode.loop);
      await musicPlayer.setVolume(0.18);
      await placePlayer.setVolume(0.78);
      await blastPlayer.setVolume(0.9);
      await collectPlayer.setVolume(0.84);
      await comboPlayer.setVolume(0.8);
      await stingPlayer.setVolume(0.88);
      if (musicEnabled) {
        await musicPlayer.play(AssetSource('audio/music.wav'));
      }
    } catch (_) {}
    try {
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.48);
    } catch (_) {}
  }

  Future<void> playMusic(bool enabled) async {
    musicEnabled = enabled;
    try {
      if (enabled) {
        await musicPlayer.resume();
      } else {
        await musicPlayer.pause();
      }
    } catch (_) {
      if (enabled) {
        try {
          await musicPlayer.play(AssetSource('audio/music.wav'));
        } catch (_) {}
      }
    }
  }

  Future<void> playPlace() => _play(placePlayer, 'block.wav');
  Future<void> playBlast() => _play(blastPlayer, 'blast.wav');
  Future<void> playCollect() => _play(collectPlayer, 'collect.wav');
  Future<void> playCombo() => _play(comboPlayer, 'combo.wav');
  Future<void> playVictory() => _play(stingPlayer, 'victory.wav');
  Future<void> playGameOver() => _play(stingPlayer, 'gameover.wav');

  Future<void> _play(AudioPlayer player, String file) async {
    if (!effectsEnabled) return;
    try {
      await player.stop();
      await player.play(AssetSource('audio/$file'));
    } catch (_) {}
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
    for (final player in [
      musicPlayer,
      placePlayer,
      blastPlayer,
      collectPlayer,
      comboPlayer,
      stingPlayer,
    ]) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
