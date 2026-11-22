import 'package:mixtape/core/audio/audio_track.dart';

class PlaylistModel {
  const PlaylistModel({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.trackCount = 0,
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int trackCount;

  PlaylistModel copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? trackCount,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      trackCount: trackCount ?? this.trackCount,
    );
  }
}

class WatchedFolder {
  const WatchedFolder({
    required this.id,
    required this.folderPath,
    required this.dateAdded,
  });

  final int id;
  final String folderPath;
  final DateTime dateAdded;
}

class ScanResult {
  const ScanResult({
    this.added = 0,
    this.skippedExisting = 0,
    this.removedMissing = 0,
    this.failed = 0,
    this.scannedFolders = const [],
  });

  final int added;
  final int skippedExisting;
  final int removedMissing;
  final int failed;
  final List<String> scannedFolders;

  String get summary =>
      'Added $added · Existing $skippedExisting · Removed $removedMissing'
      '${failed > 0 ? ' · Skipped unreadable $failed' : ''}';
}

class LibraryState {
  const LibraryState({
    this.tracks = const [],
    this.playlists = const [],
    this.watchedFolders = const [],
    this.isScanning = false,
    this.scanMessage,
    this.onboardingCompleted = false,
    this.hasAudioPermission = false,
  });

  final List<AudioTrack> tracks;
  final List<PlaylistModel> playlists;
  final List<WatchedFolder> watchedFolders;
  final bool isScanning;
  final String? scanMessage;
  final bool onboardingCompleted;
  final bool hasAudioPermission;

  LibraryState copyWith({
    List<AudioTrack>? tracks,
    List<PlaylistModel>? playlists,
    List<WatchedFolder>? watchedFolders,
    bool? isScanning,
    String? scanMessage,
    bool clearScanMessage = false,
    bool? onboardingCompleted,
    bool? hasAudioPermission,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      playlists: playlists ?? this.playlists,
      watchedFolders: watchedFolders ?? this.watchedFolders,
      isScanning: isScanning ?? this.isScanning,
      scanMessage: clearScanMessage ? null : (scanMessage ?? this.scanMessage),
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      hasAudioPermission: hasAudioPermission ?? this.hasAudioPermission,
    );
  }
}
