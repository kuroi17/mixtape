import 'package:audio_service/audio_service.dart';

/// Immutable representation of an audio track playable by [AudioEngine].
class AudioTrack {
  const AudioTrack({
    required this.id,
    required this.sourcePath,
    required this.title,
    this.artist = 'Unknown Artist',
    this.album = 'Unknown Album',
    this.duration = Duration.zero,
    this.artworkUri,
    this.format = '',
    this.isAsset = false,
    this.isDemo = false,
  });

  final String id;

  /// Absolute local file path or Flutter asset key (when [isAsset] is true).
  final String sourcePath;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final Uri? artworkUri;
  final String format;
  final bool isAsset;
  final bool isDemo;

  AudioTrack copyWith({
    String? id,
    String? sourcePath,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    Uri? artworkUri,
    String? format,
    bool? isAsset,
    bool? isDemo,
  }) {
    return AudioTrack(
      id: id ?? this.id,
      sourcePath: sourcePath ?? this.sourcePath,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      artworkUri: artworkUri ?? this.artworkUri,
      format: format ?? this.format,
      isAsset: isAsset ?? this.isAsset,
      isDemo: isDemo ?? this.isDemo,
    );
  }

  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration > Duration.zero ? duration : null,
      artUri: artworkUri,
      extras: <String, dynamic>{
        'sourcePath': sourcePath,
        'isAsset': isAsset,
        'format': format,
      },
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioTrack &&
        other.id == id &&
        other.sourcePath == sourcePath;
  }

  @override
  int get hashCode => Object.hash(id, sourcePath);
}
