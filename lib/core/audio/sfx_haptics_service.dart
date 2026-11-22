import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

enum TactileEvent {
  click('assets/sfx/click.wav', 0.65, 16, 110),
  heavySwitch('assets/sfx/clunk.wav', 0.72, 26, 175),
  cassetteClunk('assets/sfx/clunk.wav', 0.85, 36, 220),
  needleDrop('assets/sfx/needle_drop.wav', 0.8, 28, 150),
  wheelTick('assets/sfx/wheel_tick.wav', 0.45, 10, 75),
  dialDetent('assets/sfx/wheel_tick.wav', 0.55, 14, 95);

  const TactileEvent(
    this.assetPath,
    this.defaultVolume,
    this.vibrationMs,
    this.amplitude,
  );

  final String assetPath;
  final double defaultVolume;
  final int vibrationMs;
  final int amplitude;
}

typedef SfxPlayerCallback = void Function(String assetPath, double volume);

/// Coordinates calibrated Android haptic feedback + dry Bus 3 mechanical SFX.
class SfxHapticsService {
  SfxHapticsService({required this.onPlaySfx});

  final SfxPlayerCallback onPlaySfx;

  bool hapticsEnabled = true;
  bool sfxEnabled = true;

  bool _checkedVibrator = false;
  bool _hasVibrator = false;
  bool _hasAmplitude = false;

  Future<void> init() async {
    if (_checkedVibrator) return;
    _checkedVibrator = true;
    try {
      _hasVibrator = await Vibration.hasVibrator();
      if (_hasVibrator) {
        _hasAmplitude = await Vibration.hasAmplitudeControl();
      }
    } catch (_) {
      _hasVibrator = false;
      _hasAmplitude = false;
    }
  }

  void trigger(TactileEvent event, {double? volumeOverride}) {
    if (sfxEnabled) {
      onPlaySfx(event.assetPath, volumeOverride ?? event.defaultVolume);
    }
    if (hapticsEnabled) {
      unawaited(_vibrate(event));
    }
  }

  Future<void> _vibrate(TactileEvent event) async {
    if (!_checkedVibrator) {
      await init();
    }
    if (_hasVibrator && !kIsWeb) {
      try {
        if (_hasAmplitude) {
          await Vibration.vibrate(
            duration: event.vibrationMs,
            amplitude: event.amplitude,
          );
        } else {
          await Vibration.vibrate(duration: event.vibrationMs);
        }
        return;
      } catch (_) {
        // Fall through to Flutter built-in haptics.
      }
    }

    switch (event) {
      case TactileEvent.wheelTick:
      case TactileEvent.dialDetent:
        await HapticFeedback.selectionClick();
      case TactileEvent.click:
        await HapticFeedback.lightImpact();
      case TactileEvent.needleDrop:
      case TactileEvent.heavySwitch:
        await HapticFeedback.mediumImpact();
      case TactileEvent.cassetteClunk:
        await HapticFeedback.heavyImpact();
    }
  }
}
