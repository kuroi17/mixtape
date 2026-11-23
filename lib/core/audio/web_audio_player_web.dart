// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'package:flutter/foundation.dart';

class PlatformWebAudioPlayer {
  html.AudioElement? _audio;
  VoidCallback? _onEnded;

  void init() {}

  void play(
    String assetPath, {
    double volume = 1.0,
    double speed = 1.0,
    required VoidCallback onEnded,
  }) {
    _onEnded = onEnded;
    _audio?.pause();
    _audio = null;

    // Flutter Web serves pubspec assets from 'assets/<assetPath>'
    final url = assetPath.startsWith('assets/')
        ? 'assets/$assetPath'
        : 'assets/assets/$assetPath';
    final audio = html.AudioElement(url)
      ..volume = volume.clamp(0.0, 1.0)
      ..playbackRate = speed.clamp(0.5, 2.0);

    audio.onEnded.listen((_) {
      _onEnded?.call();
    });

    audio.play().catchError((dynamic e) {
      debugPrint('Web AudioElement play error (user gesture may be needed): $e');
    });
    _audio = audio;
  }

  void pause() {
    _audio?.pause();
  }

  void resume() {
    _audio?.play().catchError((dynamic e) {
      debugPrint('Web AudioElement resume error: $e');
    });
  }

  void stop() {
    _audio?.pause();
    if (_audio != null) {
      _audio!.currentTime = 0;
    }
    _audio = null;
  }

  void seek(Duration position) {
    if (_audio != null) {
      _audio!.currentTime = position.inMilliseconds / 1000.0;
    }
  }

  void setVolume(double volume) {
    if (_audio != null) {
      _audio!.volume = volume.clamp(0.0, 1.0);
    }
  }

  void setSpeed(double speed) {
    if (_audio != null) {
      _audio!.playbackRate = speed.clamp(0.5, 2.0);
    }
  }

  Duration get position {
    if (_audio != null && _audio!.currentTime.isFinite) {
      return Duration(milliseconds: (_audio!.currentTime * 1000).round());
    }
    return Duration.zero;
  }

  Duration get duration {
    if (_audio != null && _audio!.duration.isFinite && _audio!.duration > 0) {
      return Duration(milliseconds: (_audio!.duration * 1000).round());
    }
    return Duration.zero;
  }

  bool get isPlaying => _audio != null && !_audio!.paused && !_audio!.ended;
}

PlatformWebAudioPlayer createPlatformWebAudioPlayer() =>
    PlatformWebAudioPlayer();
