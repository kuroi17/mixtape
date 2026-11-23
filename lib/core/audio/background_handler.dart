import 'dart:async';
import 'dart:io' show Platform;

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/playback_queue.dart';

/// Bridges [AudioEngine] to Android's Foreground Service, lock-screen media
/// notification, headset/Bluetooth buttons, and [AudioSession] focus events.
class MixtapeAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  MixtapeAudioHandler(this.engine) {
    _playbackSub = engine.playbackStream.listen(_broadcastSnapshot);
    unawaited(_configureAudioSession());
  }

  final AudioEngine engine;

  AudioSession? _session;
  StreamSubscription<PlaybackSnapshot>? _playbackSub;
  StreamSubscription<void>? _noisySub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  bool _resumeAfterInterruption = false;

  Future<void> _configureAudioSession() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
      return;
    }
    try {
      final session = await AudioSession.instance;
      _session = session;
      await session.configure(const AudioSessionConfiguration.music());

      // Pause immediately when headphones or Bluetooth audio disconnect.
      _noisySub = session.becomingNoisyEventStream.listen((_) {
        if (engine.snapshot.isPlaying) {
          unawaited(pause());
        }
      });

      // Handle phone calls, navigation ducking, and other apps taking focus.
      _interruptionSub = session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              engine.setDucking(true);
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              _resumeAfterInterruption = engine.snapshot.isPlaying;
              if (_resumeAfterInterruption) {
                unawaited(pause());
              }
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              engine.setDucking(false);
            case AudioInterruptionType.pause:
              if (_resumeAfterInterruption) {
                _resumeAfterInterruption = false;
                unawaited(play());
              }
            case AudioInterruptionType.unknown:
              _resumeAfterInterruption = false;
          }
        }
      });
    } catch (e) {
      debugPrint('AudioSession configuration skipped: $e');
    }
  }

  void _broadcastSnapshot(PlaybackSnapshot snap) {
    final items = snap.queue.map((t) => t.toMediaItem()).toList(growable: false);
    if (queue.value.length != items.length ||
        !_sameQueueIds(queue.value, items)) {
      queue.add(items);
    }

    final activeItem = snap.currentTrack?.toMediaItem();
    if (mediaItem.value?.id != activeItem?.id ||
        mediaItem.value?.duration != activeItem?.duration) {
      mediaItem.add(activeItem);
    }

    final processingState = !snap.isInitialized
        ? AudioProcessingState.idle
        : snap.isLoading
        ? AudioProcessingState.loading
        : snap.isCompleted
        ? AudioProcessingState.completed
        : snap.currentTrack == null
        ? AudioProcessingState.idle
        : AudioProcessingState.ready;

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (snap.isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processingState,
        playing: snap.isPlaying,
        updatePosition: snap.position,
        bufferedPosition: snap.duration,
        speed: snap.speed,
        queueIndex: snap.currentIndex >= 0 ? snap.currentIndex : null,
        repeatMode: switch (snap.repeatMode) {
          QueueRepeatMode.off => AudioServiceRepeatMode.none,
          QueueRepeatMode.all => AudioServiceRepeatMode.all,
          QueueRepeatMode.one => AudioServiceRepeatMode.one,
        },
        shuffleMode: snap.shuffleEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
      ),
    );
  }

  bool _sameQueueIds(List<MediaItem> a, List<MediaItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  @override
  Future<void> play() async {
    final active = await _session?.setActive(true) ?? true;
    if (!active) return;
    await engine.play();
  }

  @override
  Future<void> pause() => engine.pause();

  @override
  Future<void> stop() async {
    await engine.stop();
    await _session?.setActive(false);
    return super.stop();
  }

  @override
  Future<void> seek(Duration position) => engine.seek(position);

  @override
  Future<void> skipToNext() => engine.skipToNext(userInitiated: true);

  @override
  Future<void> skipToPrevious() => engine.skipToPrevious();

  @override
  Future<void> skipToQueueItem(int index) =>
      engine.playTrackAt(index, autoPlay: true);

  @override
  Future<void> setSpeed(double speed) async {
    engine.setPlaybackSpeed(speed);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    engine.setRepeatMode(switch (repeatMode) {
      AudioServiceRepeatMode.none => QueueRepeatMode.off,
      AudioServiceRepeatMode.one => QueueRepeatMode.one,
      AudioServiceRepeatMode.all || AudioServiceRepeatMode.group =>
        QueueRepeatMode.all,
    });
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    engine.setShuffle(shuffleMode != AudioServiceShuffleMode.none);
  }

  Future<void> disposeHandler() async {
    await _playbackSub?.cancel();
    await _noisySub?.cancel();
    await _interruptionSub?.cancel();
  }
}

/// Initializes [AudioService] with [MixtapeAudioHandler].
Future<MixtapeAudioHandler> initMixtapeAudioService(AudioEngine engine) async {
  if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS)) {
    return MixtapeAudioHandler(engine);
  }
  return AudioService.init(
    builder: () => MixtapeAudioHandler(engine),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.mixtape.player.channel.audio',
      androidNotificationChannelName: 'Mixtape Playback',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: true,
    ),
  );
}
