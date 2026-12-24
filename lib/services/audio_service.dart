import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService();

  final AudioPlayer _dropPlayer = AudioPlayer();
  final AudioPlayer _blastPlayer = AudioPlayer();

  bool effectsEnabled = true;
  bool _disposed = false;

  Future<void> init() async {
    try {
      await _dropPlayer.setReleaseMode(ReleaseMode.stop);
      await _blastPlayer.setReleaseMode(ReleaseMode.stop);
    } catch (_) {}
  }

  Future<void> playDrop() => _playEffect(_dropPlayer, 'audio/block.wav');

  Future<void> playBlast() => _playEffect(_blastPlayer, 'audio/blast.wav');

  Future<void> _playEffect(AudioPlayer player, String asset) async {
    if (!effectsEnabled || _disposed) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final player in [_dropPlayer, _blastPlayer]) {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
