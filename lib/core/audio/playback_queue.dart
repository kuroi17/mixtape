import 'dart:math';

import 'package:mixtape/core/audio/audio_track.dart';

enum QueueRepeatMode { off, all, one }

/// Pure-Dart playback queue state machine supporting ordered playback,
/// deterministic shuffle, and repeat modes.
class PlaybackQueue {
  PlaybackQueue({
    List<AudioTrack> tracks = const [],
    int currentIndex = -1,
    this.repeatMode = QueueRepeatMode.off,
    bool shuffleEnabled = false,
    Random? random,
  }) : _tracks = List<AudioTrack>.unmodifiable(tracks),
       _random = random ?? Random() {
    _shuffleEnabled = shuffleEnabled;
    if (_tracks.isEmpty) {
      _order = const [];
      _orderPosition = -1;
    } else {
      final safeIndex = currentIndex.clamp(0, _tracks.length - 1);
      if (_shuffleEnabled) {
        _order = _buildShuffledOrder(safeIndex);
        _orderPosition = 0;
      } else {
        _order = List<int>.generate(_tracks.length, (i) => i);
        _orderPosition = safeIndex;
      }
    }
  }

  final Random _random;
  List<AudioTrack> _tracks;
  List<int> _order = const [];
  int _orderPosition = -1;
  bool _shuffleEnabled = false;
  QueueRepeatMode repeatMode;

  List<AudioTrack> get tracks => _tracks;
  bool get isEmpty => _tracks.isEmpty;
  int get length => _tracks.length;
  bool get shuffleEnabled => _shuffleEnabled;

  /// Index in the original [tracks] list for the active track, or `-1`.
  int get currentTrackIndex {
    if (_orderPosition < 0 || _orderPosition >= _order.length) return -1;
    return _order[_orderPosition];
  }

  AudioTrack? get currentTrack {
    final idx = currentTrackIndex;
    if (idx < 0 || idx >= _tracks.length) return null;
    return _tracks[idx];
  }

  /// Active playback order as indices into [tracks].
  List<int> get playOrder => List<int>.unmodifiable(_order);

  void setTracks(List<AudioTrack> tracks, {int startIndex = 0}) {
    _tracks = List<AudioTrack>.unmodifiable(tracks);
    if (_tracks.isEmpty) {
      _order = const [];
      _orderPosition = -1;
      return;
    }
    final safeStart = startIndex.clamp(0, _tracks.length - 1);
    if (_shuffleEnabled) {
      _order = _buildShuffledOrder(safeStart);
      _orderPosition = 0;
    } else {
      _order = List<int>.generate(_tracks.length, (i) => i);
      _orderPosition = safeStart;
    }
  }

  void addTrack(AudioTrack track) {
    final nextTracks = [..._tracks, track];
    final newIdx = nextTracks.length - 1;
    _tracks = List<AudioTrack>.unmodifiable(nextTracks);
    if (_order.isEmpty) {
      _order = [0];
      _orderPosition = 0;
    } else {
      _order = [..._order, newIdx];
    }
  }

  bool jumpToTrackIndex(int trackIndex) {
    if (trackIndex < 0 || trackIndex >= _tracks.length) return false;
    final pos = _order.indexOf(trackIndex);
    if (pos == -1) return false;
    _orderPosition = pos;
    return true;
  }

  void setShuffle(bool enabled) {
    if (_shuffleEnabled == enabled) return;
    _shuffleEnabled = enabled;
    if (_tracks.isEmpty) return;

    final current = currentTrackIndex.clamp(0, _tracks.length - 1);
    if (enabled) {
      _order = _buildShuffledOrder(current);
      _orderPosition = 0;
    } else {
      _order = List<int>.generate(_tracks.length, (i) => i);
      _orderPosition = current;
    }
  }

  QueueRepeatMode cycleRepeatMode() {
    repeatMode = switch (repeatMode) {
      QueueRepeatMode.off => QueueRepeatMode.all,
      QueueRepeatMode.all => QueueRepeatMode.one,
      QueueRepeatMode.one => QueueRepeatMode.off,
    };
    return repeatMode;
  }

  /// Advances the queue to the next track and returns it, or `null` if the
  /// queue reached the end with [QueueRepeatMode.off].
  AudioTrack? advanceNext({required bool userInitiated}) {
    if (_tracks.isEmpty) return null;
    if (!userInitiated && repeatMode == QueueRepeatMode.one) {
      return currentTrack;
    }

    if (_orderPosition + 1 < _order.length) {
      _orderPosition++;
      return currentTrack;
    }

    if (repeatMode == QueueRepeatMode.all ||
        (userInitiated && repeatMode == QueueRepeatMode.one)) {
      _orderPosition = 0;
      return currentTrack;
    }

    return null;
  }

  /// Moves to the previous track. Returns `null` only if the queue is empty.
  /// If [currentPosition] exceeds [restartThreshold], returns the current track
  /// so the caller restarts from `Duration.zero`.
  ({AudioTrack? track, bool restartCurrent}) resolvePrevious({
    required Duration currentPosition,
    Duration restartThreshold = const Duration(seconds: 3),
  }) {
    if (_tracks.isEmpty) {
      return (track: null, restartCurrent: false);
    }
    if (currentPosition > restartThreshold) {
      return (track: currentTrack, restartCurrent: true);
    }
    if (_orderPosition > 0) {
      _orderPosition--;
      return (track: currentTrack, restartCurrent: false);
    }
    if (repeatMode == QueueRepeatMode.all) {
      _orderPosition = _order.length - 1;
      return (track: currentTrack, restartCurrent: false);
    }
    return (track: currentTrack, restartCurrent: true);
  }

  List<int> _buildShuffledOrder(int pinnedFirstIndex) {
    final rest = <int>[
      for (var i = 0; i < _tracks.length; i++)
        if (i != pinnedFirstIndex) i,
    ];
    for (var i = rest.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = rest[i];
      rest[i] = rest[j];
      rest[j] = tmp;
    }
    return [pinnedFirstIndex, ...rest];
  }
}
