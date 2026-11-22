import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/playback_queue.dart';

List<AudioTrack> _sampleTracks() => const [
  AudioTrack(id: 't0', sourcePath: '/music/a.mp3', title: 'Track A'),
  AudioTrack(id: 't1', sourcePath: '/music/b.flac', title: 'Track B'),
  AudioTrack(id: 't2', sourcePath: '/music/c.wav', title: 'Track C'),
  AudioTrack(id: 't3', sourcePath: '/music/d.m4a', title: 'Track D'),
];

void main() {
  group('PlaybackQueue', () {
    test('ordered advance stops at end when repeat is off', () {
      final queue = PlaybackQueue(tracks: _sampleTracks(), currentIndex: 2);
      expect(queue.currentTrack?.id, 't2');

      expect(queue.advanceNext(userInitiated: false)?.id, 't3');
      expect(queue.advanceNext(userInitiated: false), isNull);
    });

    test('repeat all wraps around cleanly', () {
      final queue = PlaybackQueue(
        tracks: _sampleTracks(),
        currentIndex: 3,
        repeatMode: QueueRepeatMode.all,
      );
      expect(queue.advanceNext(userInitiated: false)?.id, 't0');
      expect(queue.currentTrackIndex, 0);
    });

    test('repeat one stays on track on auto-advance but skips on user next', () {
      final queue = PlaybackQueue(
        tracks: _sampleTracks(),
        currentIndex: 1,
        repeatMode: QueueRepeatMode.one,
      );
      expect(queue.advanceNext(userInitiated: false)?.id, 't1');
      expect(queue.advanceNext(userInitiated: true)?.id, 't2');
    });

    test('resolvePrevious restarts current track past 3 seconds', () {
      final queue = PlaybackQueue(tracks: _sampleTracks(), currentIndex: 2);
      final resRestart = queue.resolvePrevious(
        currentPosition: const Duration(seconds: 5),
      );
      expect(resRestart.restartCurrent, isTrue);
      expect(resRestart.track?.id, 't2');

      final resPrev = queue.resolvePrevious(
        currentPosition: const Duration(seconds: 1),
      );
      expect(resPrev.restartCurrent, isFalse);
      expect(resPrev.track?.id, 't1');
    });

    test('shuffle pins current track first and unshuffle restores index', () {
      final queue = PlaybackQueue(
        tracks: _sampleTracks(),
        currentIndex: 2,
        random: Random(42),
      );
      queue.setShuffle(true);
      expect(queue.currentTrack?.id, 't2');
      expect(queue.playOrder.first, 2);
      expect(queue.playOrder.toSet(), {0, 1, 2, 3});

      queue.setShuffle(false);
      expect(queue.currentTrack?.id, 't2');
      expect(queue.playOrder, [0, 1, 2, 3]);
    });
  });

  group('DspProfile & DspState', () {
    test('copyWith clamps out-of-range filter values safely', () {
      final clamped = DspPresets.clean.copyWith(
        biquadFrequencyHz: 99999,
        eqBassGain: 99.0,
        pitchShiftSemitones: -40.0,
        ambientVolume: 5.0,
      );
      expect(clamped.biquadFrequencyHz, 16000.0);
      expect(clamped.eqBassGain, 2.5);
      expect(clamped.pitchShiftSemitones, -6.0);
      expect(clamped.ambientVolume, 1.0);
    });

    test('bypass overrides effective profile to clean and silences ambient', () {
      const active = DspState(profile: DspPresets.vinyl, bypassEnabled: false);
      expect(active.effectiveProfile.id, 'vinyl_player');
      expect(active.effectiveAmbientVolume, greaterThan(0.0));

      final bypassed = active.copyWith(bypassEnabled: true);
      expect(bypassed.effectiveProfile.id, 'clean');
      expect(bypassed.effectiveAmbientVolume, 0.0);
    });

    test('cassette preset enables pitch filter for wow and flutter', () {
      expect(DspPresets.cassette.needsPitchFilter, isTrue);
      expect(DspPresets.cassette.ambientTexture, AmbientTextureId.tapeHiss);
      expect(DspPresets.all.length, 12);
    });
  });
}
