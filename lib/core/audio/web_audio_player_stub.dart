import 'package:flutter/foundation.dart';

class PlatformWebAudioPlayer {
  void init() {}

  void play(
    String assetPath, {
    double volume = 1.0,
    double speed = 1.0,
    required VoidCallback onEnded,
  }) {}

  void pause() {}

  void resume() {}

  void stop() {}

  void seek(Duration position) {}

  void setVolume(double volume) {}

  void setSpeed(double speed) {}

  Duration get position => Duration.zero;

  Duration get duration => Duration.zero;

  bool get isPlaying => false;
}

PlatformWebAudioPlayer createPlatformWebAudioPlayer() =>
    PlatformWebAudioPlayer();
