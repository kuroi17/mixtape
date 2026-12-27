import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';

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

  void applyDsp(DspProfile profile) {}

  void syncAmbientTexture(String? assetPath, double volume, bool isPlaying) {}

  void playSfx(String assetPath, double volume) {}

  bool readSpectrum(Float32List outBins, List<double> outStereoLr) => false;

  Duration get position => Duration.zero;

  Duration get duration => Duration.zero;

  bool get isPlaying => false;
}

PlatformWebAudioPlayer createPlatformWebAudioPlayer() =>
    PlatformWebAudioPlayer();
