import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/playback_queue.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/audio/web_audio_player.dart';

/// Immutable snapshot of transport & queue state emitted by [AudioEngine].
class PlaybackSnapshot {
  const PlaybackSnapshot({
    this.isInitialized = false,
    this.isLoading = false,
    this.isPlaying = false,
    this.isCompleted = false,
    this.currentTrack,
    this.queue = const [],
    this.currentIndex = -1,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1.0,
    this.speed = 1.0,
    this.repeatMode = QueueRepeatMode.off,
    this.shuffleEnabled = false,
    this.errorMessage,
  });

  final bool isInitialized;
  final bool isLoading;
  final bool isPlaying;
  final bool isCompleted;
  final AudioTrack? currentTrack;
  final List<AudioTrack> queue;
  final int currentIndex;
  final Duration position;
  final Duration duration;
  final double volume;
  final double speed;
  final QueueRepeatMode repeatMode;
  final bool shuffleEnabled;
  final String? errorMessage;

  PlaybackSnapshot copyWith({
    bool? isInitialized,
    bool? isLoading,
    bool? isPlaying,
    bool? isCompleted,
    AudioTrack? currentTrack,
    bool clearCurrentTrack = false,
    List<AudioTrack>? queue,
    int? currentIndex,
    Duration? position,
    Duration? duration,
    double? volume,
    double? speed,
    QueueRepeatMode? repeatMode,
    bool? shuffleEnabled,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlaybackSnapshot(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      isPlaying: isPlaying ?? this.isPlaying,
      isCompleted: isCompleted ?? this.isCompleted,
      currentTrack: clearCurrentTrack
          ? null
          : (currentTrack ?? this.currentTrack),
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      volume: volume ?? this.volume,
      speed: speed ?? this.speed,
      repeatMode: repeatMode ?? this.repeatMode,
      shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Real-time 32-bin FFT + Stereo L/R peak levels for VU meters and visualizers.
class AudioMeterSnapshot {
  AudioMeterSnapshot({
    required this.fftBins,
    required this.leftLevel,
    required this.rightLevel,
  });

  factory AudioMeterSnapshot.zero() => AudioMeterSnapshot(
    fftBins: Float32List(32),
    leftLevel: 0.0,
    rightLevel: 0.0,
  );

  final Float32List fftBins;
  final double leftLevel;
  final double rightLevel;
}

/// Core 3-bus real-time DSP audio engine powered by `flutter_soloud`.
///
/// Topology:
/// - Bus 1 (`music`): active track + real-time DSP filter chain.
/// - Bus 2 (`texture`): looping ambient hardware texture synced to Play/Pause.
/// - Bus 3 (`sfx`): preloaded dry mechanical UI sound effects.
class AudioEngine {
  AudioEngine();

  final SoLoud _soloud = SoLoud.instance;
  final PlaybackQueue _queue = PlaybackQueue();
  final PlatformWebAudioPlayer _webAudio = getWebAudioPlayer();

  Bus? _musicBus;
  Bus? _textureBus;
  Bus? _sfxBus;

  final Map<String, AudioSource> _sfxSources = {};
  final Map<AmbientTextureId, AudioSource> _textureSources = {};

  AudioSource? _activeTrackSource;
  SoundHandle? _activeTrackHandle;
  StreamSubscription<StreamSoundEvent>? _trackEventSub;

  AmbientTextureId _playingTextureId = AmbientTextureId.none;
  SoundHandle? _activeTextureHandle;

  final Float32List _fftBinsBuffer = Float32List(32);
  final List<double> _webStereoLr = [0.0, 0.0];
  int _lastMeterEmitMs = 0;
  bool _appForeground = true;
  StreamSubscription<AudioVisualizationData>? _vizSub;
  Timer? _webMeterTimer;
  Timer? _positionTimer;
  int _loadGeneration = 0;

  late final _MeterNotifier _meterNotifier = _MeterNotifier(
    AudioMeterSnapshot.zero(),
    onListenerChanged: _syncVisualizationState,
  );
  final ValueNotifier<Duration> _positionNotifier = ValueNotifier<Duration>(
    Duration.zero,
  );
  ValueListenable<AudioMeterSnapshot> get meterNotifier => _meterNotifier;
  ValueListenable<Duration> get positionNotifier => _positionNotifier;

  bool _initialized = false;
  bool _ducked = false;
  double _userVolume = 1.0;
  double _playbackSpeed = 1.0;

  PlaybackSnapshot _snapshot = const PlaybackSnapshot();
  DspState _dspState = const DspState(profile: DspPresets.clean);

  final StreamController<PlaybackSnapshot> _playbackController =
      StreamController<PlaybackSnapshot>.broadcast();
  final StreamController<DspState> _dspController =
      StreamController<DspState>.broadcast();
  final StreamController<AudioMeterSnapshot> _meterController =
      StreamController<AudioMeterSnapshot>.broadcast();

  Stream<PlaybackSnapshot> get playbackStream => _playbackController.stream;
  Stream<DspState> get dspStream => _dspController.stream;
  Stream<AudioMeterSnapshot> get meterStream => _meterController.stream;

  PlaybackSnapshot get snapshot => _snapshot;
  DspState get dspState => _dspState;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb) {
      // Web Audio API 3-bus DSP engine (EQ, Biquad, Saturation, Echo, FFT, SFX).
      _webAudio.init();
      _initialized = true;
      _webAudio.applyDsp(_dspState.effectiveProfile);
      _emitPlayback(_snapshot.copyWith(isInitialized: true, clearError: true));
      _emitDsp(_dspState);
      return;
    }
    try {
      if (!_soloud.isInitialized) {
        await _soloud.init();
      }

      _musicBus = _soloud.createMixingBus(name: 'music')..playOnEngine();
      _textureBus = _soloud.createMixingBus(name: 'texture')..playOnEngine();
      _sfxBus = _soloud.createMixingBus(name: 'sfx')..playOnEngine();

      _musicBus!.setChannels(channels: Channels.stereo);
      _applyMasterVolume();

      // Preload dry mechanical SFX onto memory for instant zero-latency clicks.
      final uniqueSfxPaths = TactileEvent.values
          .map((e) => e.assetPath)
          .toSet();
      for (final assetPath in uniqueSfxPaths) {
        _sfxSources[assetPath] = await _soloud.loadAsset(assetPath);
      }

      // Preload seamless ambient hardware texture loops.
      for (final texture in AmbientTextureId.values) {
        final assetPath = texture.assetPath;
        if (assetPath != null) {
          _textureSources[texture] = await _soloud.loadAsset(assetPath);
        }
      }

      // Enable bus visualization for FFT & L/R VU meters.
      _setupVisualization();

      _initialized = true;

      // Apply initial DSP profile (limiter on, flat EQ) now that engine is initialized.
      _applyFiltersToMusicBus(_dspState.effectiveProfile);

      _emitPlayback(_snapshot.copyWith(isInitialized: true, clearError: true));
      _emitDsp(_dspState);
    } catch (e) {
      _emitPlayback(_snapshot.copyWith(errorMessage: 'Audio init failed: $e'));
      rethrow;
    }
  }

  void _setupVisualization() {
    final bus = _musicBus;
    if (bus == null) return;
    // Start disabled; _syncVisualizationState enables C++ FFT strictly when
    // foreground + playing + actively observed by a visible medium stage.
    bus.setVisualizationEnabled(false);
    _vizSub?.cancel();
    _vizSub = bus.audioVisualizationEvents.listen((data) {
      if (!_meterController.hasListener && !_meterNotifier.isObserved) return;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - _lastMeterEmitMs < 40) return; // Cap meter UI at ~25 FPS
      _lastMeterEmitMs = nowMs;

      final fft = data.fftData;
      if (fft == null || fft.isEmpty) return;

      final step = (fft.length / 32).floor().clamp(1, fft.length);
      for (var i = 0; i < 32; i++) {
        final idx = (i * step).clamp(0, fft.length - 1);
        _fftBinsBuffer[i] = fft[idx].clamp(0.0, 1.0);
      }
      final left = bus.getChannelVolume(0).clamp(0.0, 1.0);
      final right = bus.getChannelVolume(1).clamp(0.0, 1.0);

      final snap = AudioMeterSnapshot(
        fftBins: _fftBinsBuffer,
        leftLevel: left,
        rightLevel: right,
      );
      _meterNotifier.value = snap;
      if (_meterController.hasListener) {
        _meterController.add(snap);
      }
    });
  }

  /// Pause or resume real-time FFT visualization (e.g. pause when app is in
  /// background to save battery while audio + DSP continue playing).
  void setVisualizationActive(bool active) {
    _appForeground = active;
    _syncVisualizationState();
  }

  void _syncVisualizationState() {
    if (kIsWeb) {
      final shouldPoll =
          _appForeground &&
          _snapshot.isPlaying &&
          (_meterNotifier.isObserved || _meterController.hasListener);
      if (shouldPoll) {
        _webMeterTimer ??= Timer.periodic(const Duration(milliseconds: 42), (_) {
          if (!_webAudio.readSpectrum(_fftBinsBuffer, _webStereoLr)) return;
          final snap = AudioMeterSnapshot(
            fftBins: _fftBinsBuffer,
            leftLevel: _webStereoLr[0],
            rightLevel: _webStereoLr[1],
          );
          _meterNotifier.value = snap;
          if (_meterController.hasListener) {
            _meterController.add(snap);
          }
        });
      } else {
        _webMeterTimer?.cancel();
        _webMeterTimer = null;
        final zero = AudioMeterSnapshot.zero();
        _meterNotifier.value = zero;
        if (_meterController.hasListener) {
          _meterController.add(zero);
        }
      }
      return;
    }
    final bus = _musicBus;
    if (!_initialized || bus == null) return;
    final shouldEnable =
        _appForeground &&
        _snapshot.isPlaying &&
        (_meterNotifier.isObserved || _meterController.hasListener);
    if (bus.getVisualizationEnabled() == shouldEnable) return;
    bus.setVisualizationEnabled(
      shouldEnable,
      windowSize: 256,
      kind: VisualizationKind.fft,
    );
    if (!shouldEnable) {
      final zero = AudioMeterSnapshot.zero();
      _meterNotifier.value = zero;
      if (_meterController.hasListener) {
        _meterController.add(zero);
      }
    }
  }

  /// Play a preloaded dry mechanical SFX on Bus 3 (bypasses music DSP).
  void playSfxAsset(String assetPath, double volume) {
    if (kIsWeb) {
      _webAudio.playSfx(assetPath, volume);
      return;
    }
    if (!_initialized || _sfxBus == null) return;
    final source = _sfxSources[assetPath];
    if (source == null) return;
    _sfxBus!.play(source, volume: volume.clamp(0.0, 1.0));
  }

  // ---------------------------------------------------------------------------
  // Queue & Transport Controls
  // ---------------------------------------------------------------------------

  Future<void> setQueue(
    List<AudioTrack> tracks, {
    int startIndex = 0,
    bool autoPlay = false,
  }) async {
    _queue.setTracks(tracks, startIndex: startIndex);
    _syncQueueMetadata();
    if (_queue.currentTrack != null) {
      await _loadAndStartTrack(_queue.currentTrack!, autoPlay: autoPlay);
    } else {
      await stop();
    }
  }

  Future<void> addTrackToQueue(AudioTrack track, {bool playNow = false}) async {
    _queue.addTrack(track);
    if (playNow) {
      _queue.jumpToTrackIndex(_queue.length - 1);
      _syncQueueMetadata();
      await _loadAndStartTrack(track, autoPlay: true);
    } else {
      _syncQueueMetadata();
      if (_activeTrackSource == null && _queue.currentTrack != null) {
        await _loadAndStartTrack(_queue.currentTrack!, autoPlay: false);
      }
    }
  }

  Future<void> playTrackAt(int trackIndex, {bool autoPlay = true}) async {
    if (!_queue.jumpToTrackIndex(trackIndex)) return;
    final track = _queue.currentTrack;
    if (track == null) return;
    _syncQueueMetadata();
    await _loadAndStartTrack(track, autoPlay: autoPlay);
  }

  Future<void> play() async {
    if (kIsWeb) {
      final current = _queue.currentTrack;
      if (current != null) {
        if (!_webAudio.isPlaying && _webAudio.position > Duration.zero) {
          _webAudio.resume();
        } else {
          _webAudio.play(
            current.sourcePath,
            volume: _userVolume,
            speed: _playbackSpeed,
            onEnded: () => unawaited(skipToNext(userInitiated: false)),
          );
        }
      }
      _webAudio.applyDsp(_dspState.effectiveProfile);
      _syncAmbientTexture(isPlaying: true);
      _startPositionTimer();
      _emitPlayback(_snapshot.copyWith(isPlaying: true, isCompleted: false));
      return;
    }
    if (!_initialized) return;
    final handle = _activeTrackHandle;
    if (handle != null && _soloud.getIsValidVoiceHandle(handle)) {
      _soloud.setPause(handle, false);
      _syncAmbientTexture(isPlaying: true);
      _startPositionTimer();
      _emitPlayback(
        _snapshot.copyWith(isPlaying: true, isCompleted: false),
      );
      return;
    }

    final current = _queue.currentTrack;
    if (current != null) {
      await _loadAndStartTrack(current, autoPlay: true);
    }
  }

  Future<void> pause() async {
    if (kIsWeb) {
      _webAudio.pause();
      _stopPositionTimer();
      _emitPlayback(
        _snapshot.copyWith(
          isPlaying: false,
          position: _readCurrentPosition(),
        ),
      );
      return;
    }
    if (!_initialized) return;
    final handle = _activeTrackHandle;
    if (handle != null && _soloud.getIsValidVoiceHandle(handle)) {
      _soloud.setPause(handle, true);
    }
    _syncAmbientTexture(isPlaying: false);
    _stopPositionTimer();
    _emitPlayback(
      _snapshot.copyWith(isPlaying: false, position: _readCurrentPosition()),
    );
  }

  Future<void> togglePlayPause() async {
    if (_snapshot.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> stop() async {
    _loadGeneration++;
    _stopPositionTimer();
    if (kIsWeb) {
      _webAudio.stop();
    }
    await _disposeActiveTrack();
    _syncAmbientTexture(isPlaying: false);
    _emitPlayback(
      _snapshot.copyWith(
        isPlaying: false,
        isLoading: false,
        isCompleted: false,
        position: Duration.zero,
      ),
    );
  }

  Future<void> seek(Duration position) async {
    if (kIsWeb) {
      _webAudio.seek(position);
      _emitPlayback(_snapshot.copyWith(position: position, isCompleted: false));
      return;
    }
    if (!_initialized) return;
    final handle = _activeTrackHandle;
    if (handle == null || !_soloud.getIsValidVoiceHandle(handle)) return;
    final maxMs = _snapshot.duration.inMilliseconds;
    final clampedMs = maxMs > 0
        ? position.inMilliseconds.clamp(0, maxMs)
        : math.max(0, position.inMilliseconds);
    final clamped = Duration(milliseconds: clampedMs);
    _soloud.seek(handle, clamped);
    _emitPlayback(_snapshot.copyWith(position: clamped, isCompleted: false));
  }

  Future<void> skipToNext({bool userInitiated = true}) async {
    final next = _queue.advanceNext(userInitiated: userInitiated);
    if (next == null) {
      _stopPositionTimer();
      _syncAmbientTexture(isPlaying: false);
      _emitPlayback(
        _snapshot.copyWith(
          isPlaying: false,
          isCompleted: true,
          position: _snapshot.duration,
        ),
      );
      return;
    }
    _syncQueueMetadata();
    await _loadAndStartTrack(
      next,
      autoPlay: userInitiated ? _snapshot.isPlaying || true : true,
    );
  }

  Future<void> skipToPrevious() async {
    final result = _queue.resolvePrevious(
      currentPosition: _readCurrentPosition(),
    );
    if (result.track == null) return;
    if (result.restartCurrent &&
        _activeTrackHandle != null &&
        _soloud.getIsValidVoiceHandle(_activeTrackHandle!)) {
      await seek(Duration.zero);
      return;
    }
    _syncQueueMetadata();
    await _loadAndStartTrack(result.track!, autoPlay: _snapshot.isPlaying);
  }

  void setVolume(double volume) {
    _userVolume = volume.clamp(0.0, 1.0);
    if (kIsWeb) {
      _webAudio.setVolume(_userVolume);
    }
    _applyMasterVolume();
    _emitPlayback(_snapshot.copyWith(volume: _userVolume));
  }

  void setDucking(bool ducked) {
    if (_ducked == ducked) return;
    _ducked = ducked;
    _applyMasterVolume();
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed.clamp(0.5, 2.0);
    if (kIsWeb) {
      _webAudio.setSpeed(_playbackSpeed);
    }
    final handle = _activeTrackHandle;
    if (_initialized &&
        handle != null &&
        _soloud.getIsValidVoiceHandle(handle)) {
      _soloud.setRelativePlaySpeed(handle, _playbackSpeed);
    }
    _emitPlayback(_snapshot.copyWith(speed: _playbackSpeed));
  }

  void setRepeatMode(QueueRepeatMode mode) {
    _queue.repeatMode = mode;
    _emitPlayback(_snapshot.copyWith(repeatMode: mode));
  }

  QueueRepeatMode cycleRepeatMode() {
    final next = _queue.cycleRepeatMode();
    _emitPlayback(_snapshot.copyWith(repeatMode: next));
    return next;
  }

  void setShuffle(bool enabled) {
    _queue.setShuffle(enabled);
    _emitPlayback(
      _snapshot.copyWith(
        shuffleEnabled: _queue.shuffleEnabled,
        currentIndex: _queue.currentTrackIndex,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Real-Time DSP Switching (Zero Playback Interruption)
  // ---------------------------------------------------------------------------

  void applyDspProfile(DspProfile profile) {
    _dspState = _dspState.copyWith(profile: profile);
    _applyFiltersToMusicBus(_dspState.effectiveProfile);
    _syncAmbientTexture(isPlaying: _snapshot.isPlaying);
    _emitDsp(_dspState);
  }

  void updateLiveDsp(DspProfile Function(DspProfile current) updater) {
    applyDspProfile(updater(_dspState.profile));
  }

  void setBypass(bool bypass) {
    if (_dspState.bypassEnabled == bypass) return;
    _dspState = _dspState.copyWith(bypassEnabled: bypass);
    _applyFiltersToMusicBus(_dspState.effectiveProfile);
    _syncAmbientTexture(isPlaying: _snapshot.isPlaying);
    _emitDsp(_dspState);
  }

  void setAmbientMasterScale(double scale) {
    _dspState = _dspState.copyWith(ambientMasterScale: scale);
    _syncAmbientTexture(isPlaying: _snapshot.isPlaying);
    _emitDsp(_dspState);
  }

  void _safeFilter(String label, void Function() fn) {
    try {
      fn();
    } catch (e) {
      debugPrint('AudioEngine DSP [$label] skipped: $e');
    }
  }

  void _applyFiltersToMusicBus(DspProfile profile) {
    if (kIsWeb) {
      _webAudio.applyDsp(profile);
      return;
    }
    final bus = _musicBus;
    if (!_initialized || bus == null || !bus.isActive) return;

    final f = bus.filters;

    final wantBiquad = profile.biquadEnabled && profile.biquadWet > 0.0;
    final wantEq = profile.eqEnabled || profile.lowCutHz > 25.0;
    final wantBass =
        profile.bassBoostEnabled &&
        profile.bassBoostAmount > 0.0 &&
        profile.bassBoostWet > 0.0;
    final wantSat =
        profile.saturationEnabled &&
        profile.saturationAmount.abs() > 0.001 &&
        profile.saturationWet > 0.0;
    final wantReverb = profile.reverbEnabled && profile.reverbWet > 0.0;
    final wantEcho = profile.echoEnabled && profile.echoWet > 0.0;
    final wantPitch = profile.needsPitchFilter;
    final wantLimiter = profile.limiterEnabled;

    // Pass 1: Deactivate unused filters FIRST so SoLoud's 8-slot bus limit never overflows.
    if (!wantBiquad && f.biquadFilter.isActive) {
      _safeFilter('biquad off', () => f.biquadFilter.deactivate());
    }
    if (!wantEq && f.parametricEqFilter.isActive) {
      _safeFilter('eq off', () => f.parametricEqFilter.deactivate());
    }
    if (!wantBass && f.bassBoostFilter.isActive) {
      _safeFilter('bass off', () => f.bassBoostFilter.deactivate());
    }
    if (!wantSat && f.waveShaperFilter.isActive) {
      _safeFilter('sat off', () => f.waveShaperFilter.deactivate());
    }
    if (!wantReverb && f.freeverbFilter.isActive) {
      _safeFilter('reverb off', () => f.freeverbFilter.deactivate());
    }
    if (!wantEcho && f.echoFilter.isActive) {
      _safeFilter('echo off', () => f.echoFilter.deactivate());
    }
    if (!wantPitch && f.pitchShiftFilter.isActive) {
      _safeFilter('pitch off', () => f.pitchShiftFilter.deactivate());
    }
    if (!wantLimiter && f.limiterFilter.isActive) {
      _safeFilter('limiter off', () => f.limiterFilter.deactivate());
    }

    // Pass 2: Activate and configure all active filters for this medium.
    // 1. Biquad Resonant Filter (LP / HP / BP)
    if (wantBiquad) {
      _safeFilter('biquad', () {
        if (!f.biquadFilter.isActive) f.biquadFilter.activate();
        f.biquadFilter.type().value = profile.biquadMode.soloudValue;
        f.biquadFilter.frequency().value = profile.biquadFrequencyHz.clamp(
          10.0,
          16000.0,
        );
        f.biquadFilter.resonance().value = profile.biquadResonance.clamp(
          0.1,
          20.0,
        );
        f.biquadFilter.wet().value = profile.biquadWet.clamp(0.0, 1.0);
      });
    }

    // 2. 6-Band Sculpted Speaker Parametric EQ (55, 150, 420, 1200, 3200, 8500 Hz; Q=0.58)
    if (wantEq) {
      _safeFilter('eq', () {
        if (!f.parametricEqFilter.isActive) {
          f.parametricEqFilter.activate();
          f.parametricEqFilter.numBands().value = 6;
          f.parametricEqFilter.bandFreq(0).value = 55.0;
          f.parametricEqFilter.bandFreq(1).value = 150.0;
          f.parametricEqFilter.bandFreq(2).value = 420.0;
          f.parametricEqFilter.bandFreq(3).value = 1200.0;
          f.parametricEqFilter.bandFreq(4).value = 3200.0;
          f.parametricEqFilter.bandFreq(5).value = 8500.0;
          for (var i = 0; i < 6; i++) {
            f.parametricEqFilter.bandQ(i).value = 0.58;
          }
        }
        f.parametricEqFilter.wet().value = 1.0;
        final lowCutCap = profile.lowCutHz >= 220
            ? 0.05
            : (profile.lowCutHz >= 120
                  ? 0.16
                  : (profile.lowCutHz >= 55 ? 0.65 : 1.0));
        final subGain = profile.eqEnabled
            ? math.min(profile.eqSubGain, lowCutCap)
            : lowCutCap;
        f.parametricEqFilter.bandGain(0).value = subGain.clamp(0.02, 3.5);
        f.parametricEqFilter.bandGain(1).value = profile.eqEnabled
            ? profile.eqBassGain.clamp(0.02, 3.5)
            : 1.0;
        f.parametricEqFilter.bandGain(2).value = profile.eqEnabled
            ? profile.eqLowMidGain.clamp(0.02, 3.5)
            : 1.0;
        f.parametricEqFilter.bandGain(3).value = profile.eqEnabled
            ? profile.eqMidGain.clamp(0.02, 3.5)
            : 1.0;
        f.parametricEqFilter.bandGain(4).value = profile.eqEnabled
            ? profile.eqPresenceGain.clamp(0.02, 3.5)
            : 1.0;
        f.parametricEqFilter.bandGain(5).value = profile.eqEnabled
            ? profile.eqTrebleGain.clamp(0.02, 3.5)
            : 1.0;
      });
    }

    // 3. Bass Boost
    if (wantBass) {
      _safeFilter('bass', () {
        if (!f.bassBoostFilter.isActive) f.bassBoostFilter.activate();
        f.bassBoostFilter.boost().value = profile.bassBoostAmount.clamp(
          0.0,
          10.0,
        );
        f.bassBoostFilter.wet().value = profile.bassBoostWet.clamp(0.0, 1.0);
      });
    }

    // 4. WaveShaper Warm Saturation
    if (wantSat) {
      _safeFilter('sat', () {
        if (!f.waveShaperFilter.isActive) f.waveShaperFilter.activate();
        f.waveShaperFilter.amount().value = profile.saturationAmount.clamp(
          -1.0,
          1.0,
        );
        f.waveShaperFilter.wet().value = profile.saturationWet.clamp(0.0, 1.0);
      });
    }

    // 5. Freeverb (Room / Car Cabin / Karaoke)
    if (wantReverb) {
      _safeFilter('reverb', () {
        if (!f.freeverbFilter.isActive) f.freeverbFilter.activate();
        f.freeverbFilter.roomSize().value = profile.reverbRoomSize.clamp(
          0.0,
          1.0,
        );
        f.freeverbFilter.damp().value = profile.reverbDamp.clamp(0.0, 1.0);
        f.freeverbFilter.width().value = profile.reverbWidth.clamp(0.0, 1.0);
        f.freeverbFilter.wet().value = profile.reverbWet.clamp(0.0, 1.0);
      });
    }

    // 6. Echo (Karaoke / Cabin Slapback)
    if (wantEcho) {
      _safeFilter('echo', () {
        if (!f.echoFilter.isActive) f.echoFilter.activate();
        f.echoFilter.delay().value = profile.echoDelaySec.clamp(0.001, 3.0);
        f.echoFilter.decay().value = profile.echoDecay.clamp(0.001, 1.0);
        f.echoFilter.wet().value = profile.echoWet.clamp(0.0, 1.0);
      });
    }

    // 7. Pitch Shift (Karaoke Key Shift + Cassette Wow & Flutter LFO)
    if (wantPitch) {
      _safeFilter('pitch', () {
        if (!f.pitchShiftFilter.isActive) f.pitchShiftFilter.activate();
        f.pitchShiftFilter.wet().value = 1.0;
        final baseRatio = math
            .pow(2.0, profile.pitchShiftSemitones / 12.0)
            .toDouble();
        if (profile.wowFlutterDepth > 0.0001) {
          final from = (baseRatio * (1.0 - profile.wowFlutterDepth)).clamp(
            0.5,
            2.0,
          );
          final to = (baseRatio * (1.0 + profile.wowFlutterDepth)).clamp(
            0.5,
            2.0,
          );
          f.pitchShiftFilter.shift().oscillateFilterParameter(
            from: from,
            to: to,
            time: Duration(milliseconds: profile.wowFlutterPeriodMs),
          );
        } else {
          f.pitchShiftFilter.shift().value = baseRatio.clamp(0.5, 2.0);
        }
      });
    }

    // 8. Output Protection Limiter (always prevents clipping)
    if (wantLimiter) {
      _safeFilter('limiter', () {
        if (!f.limiterFilter.isActive) f.limiterFilter.activate();
        f.limiterFilter.wet().value = 1.0;
        f.limiterFilter.threshold().value = profile.limiterThresholdDb.clamp(
          -60.0,
          0.0,
        );
        f.limiterFilter.outputCeiling().value = profile.limiterCeilingDb.clamp(
          -60.0,
          0.0,
        );
      });
    }
  }

  void _syncAmbientTexture({required bool isPlaying}) {
    final desiredTexture = _dspState.bypassEnabled
        ? AmbientTextureId.none
        : _dspState.profile.ambientTexture;
    final desiredVol = _dspState.effectiveAmbientVolume;

    if (kIsWeb) {
      _webAudio.syncAmbientTexture(
        desiredTexture.assetPath,
        desiredVol,
        isPlaying,
      );
      return;
    }
    if (!_initialized || _textureBus == null) return;

    // Stop previous texture if switching to a different loop or turning off.
    if (desiredTexture != _playingTextureId || desiredVol <= 0.001) {
      final oldHandle = _activeTextureHandle;
      if (oldHandle != null && _soloud.getIsValidVoiceHandle(oldHandle)) {
        unawaited(_soloud.stop(oldHandle));
      }
      _activeTextureHandle = null;
      _playingTextureId = AmbientTextureId.none;
    }

    if (desiredTexture == AmbientTextureId.none || desiredVol <= 0.001) {
      return;
    }

    final source = _textureSources[desiredTexture];
    if (source == null) return;

    final existing = _activeTextureHandle;
    if (existing != null && _soloud.getIsValidVoiceHandle(existing)) {
      _soloud.setVolume(existing, desiredVol);
      _soloud.setPause(existing, !isPlaying);
      return;
    }

    if (!isPlaying) return;

    _playingTextureId = desiredTexture;
    _activeTextureHandle = _textureBus!.play(
      source,
      volume: desiredVol,
      looping: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Internal Track Loading & Lifecycle
  // ---------------------------------------------------------------------------

  Future<void> _loadAndStartTrack(
    AudioTrack track, {
    required bool autoPlay,
  }) async {
    if (kIsWeb) {
      if (autoPlay) {
        _webAudio.play(
          track.sourcePath,
          volume: _userVolume,
          speed: _playbackSpeed,
          onEnded: () => unawaited(skipToNext(userInitiated: false)),
        );
        _webAudio.applyDsp(_dspState.effectiveProfile);
        _syncAmbientTexture(isPlaying: true);
        _startPositionTimer();
      } else {
        _webAudio.stop();
        _syncAmbientTexture(isPlaying: false);
        _stopPositionTimer();
      }
      _emitPlayback(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: autoPlay,
          isCompleted: false,
          currentTrack: track,
          currentIndex: _queue.currentTrackIndex,
          position: Duration.zero,
          duration: track.duration,
          clearError: true,
        ),
      );
      return;
    }
    if (!_initialized) {
      await init();
    }
    final generation = ++_loadGeneration;
    _stopPositionTimer();
    _emitPlayback(
      _snapshot.copyWith(
        isLoading: true,
        isCompleted: false,
        currentTrack: track,
        currentIndex: _queue.currentTrackIndex,
        position: Duration.zero,
        clearError: true,
      ),
    );

    await _disposeActiveTrack();

    try {
      final source = track.isAsset
          ? await _soloud.loadAsset(track.sourcePath)
          : await _soloud.loadFile(track.sourcePath, mode: LoadMode.disk);

      if (generation != _loadGeneration) {
        await _soloud.disposeSource(source);
        return;
      }

      final length = _soloud.getLength(source);
      final resolvedTrack = length > Duration.zero
          ? track.copyWith(duration: length)
          : track;

      final handle = _musicBus!.play(source, paused: !autoPlay);
      if ((_playbackSpeed - 1.0).abs() > 0.001) {
        _soloud.setRelativePlaySpeed(handle, _playbackSpeed);
      }

      _activeTrackSource = source;
      _activeTrackHandle = handle;

      _trackEventSub = source.soundEvents.listen((event) {
        if (generation != _loadGeneration) return;
        if (event.event == SoundEventType.handleIsNoMoreValid &&
            event.handle == _activeTrackHandle) {
          unawaited(skipToNext(userInitiated: false));
        }
      });

      _syncAmbientTexture(isPlaying: autoPlay);
      if (autoPlay) {
        _startPositionTimer();
      }

      _emitPlayback(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: autoPlay,
          isCompleted: false,
          currentTrack: resolvedTrack,
          currentIndex: _queue.currentTrackIndex,
          position: Duration.zero,
          duration: resolvedTrack.duration,
          clearError: true,
        ),
      );
    } catch (e) {
      if (generation != _loadGeneration) return;
      _syncAmbientTexture(isPlaying: false);
      _emitPlayback(
        _snapshot.copyWith(
          isLoading: false,
          isPlaying: false,
          errorMessage: 'Failed to load "${track.title}": $e',
        ),
      );
    }
  }

  Future<void> _disposeActiveTrack() async {
    await _trackEventSub?.cancel();
    _trackEventSub = null;

    final handle = _activeTrackHandle;
    _activeTrackHandle = null;
    if (handle != null && _soloud.getIsValidVoiceHandle(handle)) {
      await _soloud.stop(handle);
    }

    final source = _activeTrackSource;
    _activeTrackSource = null;
    if (source != null) {
      try {
        await _soloud.disposeSource(source);
      } catch (e) {
        debugPrint('AudioEngine disposeSound warning: $e');
      }
    }
  }

  Duration _readCurrentPosition() {
    if (kIsWeb) {
      final webPos = _webAudio.position;
      return webPos > Duration.zero ? webPos : _snapshot.position;
    }
    final handle = _activeTrackHandle;
    if (!_initialized ||
        handle == null ||
        !_soloud.getIsValidVoiceHandle(handle)) {
      return _snapshot.position;
    }
    return _soloud.getPosition(handle);
  }

  void _applyMasterVolume() {
    final effective = (_ducked ? _userVolume * 0.28 : _userVolume).clamp(
      0.0,
      1.0,
    );
    final musicHandle = _musicBus?.soundHandle;
    if (musicHandle != null && _soloud.getIsValidVoiceHandle(musicHandle)) {
      _soloud.setVolume(musicHandle, effective);
    }
    final texHandle = _textureBus?.soundHandle;
    if (texHandle != null && _soloud.getIsValidVoiceHandle(texHandle)) {
      _soloud.setVolume(texHandle, effective);
    }
  }

  void _startPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_snapshot.isPlaying) return;
      final pos = _readCurrentPosition();
      _positionNotifier.value = pos;
    });
  }

  void _stopPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  void _syncQueueMetadata() {
    _emitPlayback(
      _snapshot.copyWith(
        queue: _queue.tracks,
        currentIndex: _queue.currentTrackIndex,
        currentTrack: _queue.currentTrack,
        clearCurrentTrack: _queue.currentTrack == null,
      ),
    );
  }

  void _emitPlayback(PlaybackSnapshot next) {
    final playChanged = _snapshot.isPlaying != next.isPlaying;
    _snapshot = next;
    _positionNotifier.value = next.position;
    if (!_playbackController.isClosed) {
      _playbackController.add(next);
    }
    if (playChanged) {
      _syncVisualizationState();
    }
  }

  void _emitDsp(DspState next) {
    _dspState = next;
    if (!_dspController.isClosed) {
      _dspController.add(next);
    }
  }

  Future<void> dispose() async {
    _stopPositionTimer();
    _webMeterTimer?.cancel();
    _webMeterTimer = null;
    await _vizSub?.cancel();
    await _disposeActiveTrack();

    final texHandle = _activeTextureHandle;
    if (texHandle != null && _soloud.getIsValidVoiceHandle(texHandle)) {
      await _soloud.stop(texHandle);
    }

    if (_soloud.isInitialized) {
      for (final s in _sfxSources.values) {
        try {
          await _soloud.disposeSource(s);
        } catch (_) {}
      }
      for (final s in _textureSources.values) {
        try {
          await _soloud.disposeSource(s);
        } catch (_) {}
      }
      _sfxSources.clear();
      _textureSources.clear();

      _musicBus?.dispose();
      _textureBus?.dispose();
      _sfxBus?.dispose();
    }

    _meterNotifier.dispose();
    _positionNotifier.dispose();
    await _playbackController.close();
    await _dspController.close();
    await _meterController.close();
  }
}

class _MeterNotifier extends ValueNotifier<AudioMeterSnapshot> {
  _MeterNotifier(super.value, {required this.onListenerChanged});

  final VoidCallback onListenerChanged;

  bool get isObserved => hasListeners;

  @override
  void addListener(VoidCallback listener) {
    final wasObserved = hasListeners;
    super.addListener(listener);
    if (!wasObserved && hasListeners) onListenerChanged();
  }

  @override
  void removeListener(VoidCallback listener) {
    final wasObserved = hasListeners;
    super.removeListener(listener);
    if (wasObserved && !hasListeners) onListenerChanged();
  }
}
