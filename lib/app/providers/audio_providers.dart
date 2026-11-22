import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/background_handler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';

/// Singleton core audio engine overridden at app bootstrap in `main()`.
final audioEngineProvider = Provider<AudioEngine>((ref) {
  throw UnimplementedError('audioEngineProvider must be overridden in main()');
});

/// Singleton Android background [MixtapeAudioHandler] overridden in `main()`.
final audioHandlerProvider = Provider<MixtapeAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden in main()');
});

/// Tactile haptics + Bus 3 mechanical SFX service.
final sfxHapticsProvider = Provider<SfxHapticsService>((ref) {
  final engine = ref.watch(audioEngineProvider);
  final service = SfxHapticsService(onPlaySfx: engine.playSfxAsset);
  return service;
});

/// Live playback state stream (seed value = current synchronous snapshot).
final playbackSnapshotProvider = StreamProvider<PlaybackSnapshot>((ref) async* {
  final engine = ref.watch(audioEngineProvider);
  yield engine.snapshot;
  yield* engine.playbackStream;
});

/// Live DSP state stream (seed value = current synchronous DSP state).
final dspStateProvider = StreamProvider<DspState>((ref) async* {
  final engine = ref.watch(audioEngineProvider);
  yield engine.dspState;
  yield* engine.dspStream;
});

/// Live 32-bin FFT + Stereo L/R VU peak meter stream.
final audioMeterProvider = StreamProvider<AudioMeterSnapshot>((ref) async* {
  final engine = ref.watch(audioEngineProvider);
  yield AudioMeterSnapshot.zero();
  yield* engine.meterStream;
});
