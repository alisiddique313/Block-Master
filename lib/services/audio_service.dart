import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AudioService {
  AudioService();

  final AudioPlayer _dropPlayer = AudioPlayer();
  final AudioPlayer _blastPlayer = AudioPlayer();
  final AudioPlayer _comboPlayer = AudioPlayer();
  final AudioPlayer _collectPlayer = AudioPlayer();
  final AudioPlayer _endPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();

  bool effectsEnabled = true;
  bool musicEnabled = true;
  bool voiceEnabled = true;

  bool _musicPaused = false;
  bool _disposed = false;

  Future<void> init() async {
    try {
      await _dropPlayer.setReleaseMode(ReleaseMode.stop);
      await _blastPlayer.setReleaseMode(ReleaseMode.stop);
      await _comboPlayer.setReleaseMode(ReleaseMode.stop);
      await _collectPlayer.setReleaseMode(ReleaseMode.stop);
      await _endPlayer.setReleaseMode(ReleaseMode.stop);
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.setVolume(0.38);
    } catch (_) {}
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(false);
    } catch (_) {}
    await syncMusic();
  }

  Future<void> playDrop() => _playEffect(_dropPlayer, 'audio/block.wav');

  Future<void> playBlast() => _playEffect(_blastPlayer, 'audio/blast.wav');

  Future<void> playCombo() => _playEffect(_comboPlayer, 'audio/combo.wav');

  Future<void> playCollect() =>
      _playEffect(_collectPlayer, 'audio/collect.wav');

  Future<void> playVictory() => _playEffect(_endPlayer, 'audio/victory.wav');

  Future<void> playGameOver() => _playEffect(_endPlayer, 'audio/gameover.wav');

  Future<void> speak(String text) async {
    if (!voiceEnabled || text.trim().isEmpty || _disposed) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> syncMusic() async {
    if (_disposed) return;
    if (!musicEnabled) {
      await stopMusic();
      return;
    }
    if (_musicPaused) return;
    await playMusic();
  }

  Future<void> playMusic() async {
    if (!musicEnabled || _disposed) return;
    try {
      await _musicPlayer.setReleaseMode(ReleaseMode.loop);
      await _musicPlayer.stop();
      await _musicPlayer.play(AssetSource('audio/music.wav'));
      _musicPaused = false;
    } catch (_) {}
  }

  Future<void> pauseMusic() async {
    if (_disposed) return;
    _musicPaused = true;
    try {
      await _musicPlayer.pause();
    } catch (_) {}
  }

  Future<void> resumeMusic() async {
    if (_disposed) return;
    _musicPaused = false;
    if (!musicEnabled) return;
    try {
      await _musicPlayer.resume();
    } catch (_) {
      await playMusic();
    }
  }

  Future<void> stopMusic() async {
    if (_disposed) return;
    try {
      await _musicPlayer.stop();
    } catch (_) {}
  }

  Future<void> _playEffect(AudioPlayer player, String asset) async {
    if (!effectsEnabled || _disposed) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    try {
      await _tts.stop();
    } catch (_) {}
    for (final player in [
      _dropPlayer,
      _blastPlayer,
      _comboPlayer,
      _collectPlayer,
      _endPlayer,
      _musicPlayer,
    ]) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
