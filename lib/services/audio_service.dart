import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService();

  final AudioPlayer _dropPlayer = AudioPlayer();
  bool effectsEnabled = true;

  Future<void> init() async {
    try {
      await _dropPlayer.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  Future<void> playDrop() async {
    if (!effectsEnabled) return;
    try {
      await _dropPlayer.stop();
      await _dropPlayer.play(AssetSource('audio/block.wav'));
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _dropPlayer.dispose();
    } catch (_) {}
  }
}
