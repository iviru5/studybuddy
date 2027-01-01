import 'package:audioplayers/audioplayers.dart';

enum Ambience {
  rain('Soft rain'),
  fire('Fireplace'),
  library('Library'),
  lofi('Lo-fi static');

  const Ambience(this.label);
  final String label;
}

/// What the app needs from the speaker. Tests use this silent version.
class Sounds {
  Future<void> chime() async {}

  /// Plays [ambience] on a loop, or goes quiet when it is null.
  Future<void> ambience(Ambience? ambience, double volume) async {}
}

class DeviceSounds implements Sounds {
  final _ambience = AudioPlayer(playerId: 'ambience');
  final _chime = AudioPlayer(playerId: 'chime');
  Ambience? _playing;
  late final _ready = _setUp();

  // Mixes with her own music, and the chime doesn't cut off the rain.
  Future<void> _setUp() async {
    for (final p in [_ambience, _chime]) {
      await p.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
    }
    await _ambience.setReleaseMode(ReleaseMode.loop);
    await _chime.setReleaseMode(ReleaseMode.stop);
  }

  @override
  Future<void> chime() async {
    try {
      await _ready;
      await _chime.stop();
      await _chime.play(AssetSource('audio/chime.ogg'), volume: .7);
    } on Exception {
      // No sound is never worth interrupting her for.
    }
  }

  @override
  Future<void> ambience(Ambience? ambience, double volume) async {
    final was = _playing;
    _playing = ambience;
    try {
      await _ready;
      if (ambience == null) {
        if (was != null) await _ambience.stop();
      } else if (ambience == was) {
        await _ambience.setVolume(volume);
      } else {
        await _ambience.play(AssetSource('audio/${ambience.name}.ogg'), volume: volume);
      }
    } on Exception {
      _playing = null;
    }
  }
}
