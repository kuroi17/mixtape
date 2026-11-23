import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:mixtape/core/library/demo_seeder.dart';
import 'package:mixtape/core/library/direct_audio_downloader.dart';
import 'package:mixtape/core/library/scanner/audio_permission_service.dart';
import 'package:mixtape/core/library/scanner/library_scanner.dart';
import 'package:mixtape/core/library/spotify_playlist_matcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Orchestrates the local-first music library, SQLite persistence, background
/// scanning, demo track seeding, playlists CRUD, and onboarding completion.
class LibraryController {
  LibraryController({
    required this.repository,
    required this.scanner,
    required this.demoSeeder,
    required this.permissionService,
    required this.prefs,
    required this.audioEngine,
  });

  static const String _onboardingDoneKey = 'mixtape_onboarding_completed_v1';

  final LibraryRepository repository;
  final LibraryScanner scanner;
  final DemoSeeder demoSeeder;
  final AudioPermissionService permissionService;
  final SharedPreferences prefs;
  final AudioEngine audioEngine;

  LibraryState _state = const LibraryState();
  final StreamController<LibraryState> _stateController =
      StreamController<LibraryState>.broadcast();

  LibraryState get state => _state;
  Stream<LibraryState> get stream => _stateController.stream;

  Future<void> init() async {
    if (kIsWeb) {
      final onboardingDone = prefs.getBool(_onboardingDoneKey) ?? true;
      _emit(
        _state.copyWith(
          onboardingCompleted: onboardingDone,
          hasAudioPermission: true,
          tracks: DemoSeeder.factoryDemoTracks,
        ),
      );
      if (audioEngine.snapshot.queue.isEmpty && _state.tracks.isNotEmpty) {
        await audioEngine.setQueue(
          _state.tracks,
          startIndex: 0,
          autoPlay: false,
        );
      }
      return;
    }

    await demoSeeder.seedIfFirstLaunch();
    final onboardingDone = prefs.getBool(_onboardingDoneKey) ?? false;
    final hasPerm = await permissionService.hasPermission();

    _emit(
      _state.copyWith(
        onboardingCompleted: onboardingDone,
        hasAudioPermission: hasPerm,
      ),
    );

    await refreshFromDb();

    // Populate the shared playback queue on boot without auto-playing.
    if (audioEngine.snapshot.queue.isEmpty && _state.tracks.isNotEmpty) {
      await audioEngine.setQueue(_state.tracks, startIndex: 0, autoPlay: false);
    }
  }

  Future<void> refreshFromDb() async {
    if (kIsWeb) return;
    final tracks = await repository.getAllTracks();
    final playlists = await repository.getAllPlaylists();
    final folders = await repository.getWatchedFolders();
    _emit(
      _state.copyWith(
        tracks: tracks,
        playlists: playlists,
        watchedFolders: folders,
      ),
    );
  }

  Future<void> completeOnboarding() async {
    await prefs.setBool(_onboardingDoneKey, true);
    _emit(_state.copyWith(onboardingCompleted: true));
  }

  Future<void> resetOnboardingForTesting() async {
    await prefs.setBool(_onboardingDoneKey, false);
    _emit(_state.copyWith(onboardingCompleted: false));
  }

  Future<({bool granted, bool permanentlyDenied, ScanResult? scanResult})>
  requestPermissionAndScan() async {
    final perm = await permissionService.requestPermission();
    _emit(_state.copyWith(hasAudioPermission: perm.granted));
    if (!perm.granted) {
      return (
        granted: false,
        permanentlyDenied: perm.permanentlyDenied,
        scanResult: null,
      );
    }
    final result = await scanLocalFolders();
    return (granted: true, permanentlyDenied: false, scanResult: result);
  }

  Future<ScanResult> scanLocalFolders({bool forceRescan = false}) async {
    if (_state.isScanning) return const ScanResult();
    _emit(_state.copyWith(isScanning: true, scanMessage: 'Scanning audio...'));
    try {
      final result = await scanner.scanLibrary(
        forceRescanExisting: forceRescan,
      );
      await refreshFromDb();
      if (audioEngine.snapshot.queue.isEmpty && _state.tracks.isNotEmpty) {
        await audioEngine.setQueue(
          _state.tracks,
          startIndex: 0,
          autoPlay: false,
        );
      }
      _emit(_state.copyWith(isScanning: false, scanMessage: result.summary));
      return result;
    } catch (e) {
      _emit(
        _state.copyWith(isScanning: false, scanMessage: 'Scan failed: $e'),
      );
      return const ScanResult();
    }
  }

  Future<ScanResult> importFilesManually() async {
    _emit(_state.copyWith(isScanning: true, scanMessage: 'Importing files...'));
    try {
      final result = await scanner.importPickedFiles();
      await refreshFromDb();
      _emit(
        _state.copyWith(
          isScanning: false,
          scanMessage: result.added > 0
              ? 'Imported ${result.added} track(s)'
              : 'No new audio files imported',
        ),
      );
      return result;
    } catch (e) {
      _emit(
        _state.copyWith(isScanning: false, scanMessage: 'Import failed: $e'),
      );
      return const ScanResult();
    }
  }

  Future<String?> addWatchedFolderViaPicker() async {
    _emit(_state.copyWith(isScanning: true, scanMessage: 'Adding folder...'));
    try {
      final picked = await scanner.pickAndWatchFolder();
      await refreshFromDb();
      _emit(
        _state.copyWith(
          isScanning: false,
          scanMessage: picked.resolvedPath != null
              ? 'Added folder · ${picked.result.summary}'
              : 'Folder selection canceled or unsupported storage path',
        ),
      );
      return picked.resolvedPath;
    } catch (e) {
      _emit(
        _state.copyWith(
          isScanning: false,
          scanMessage: 'Folder add failed: $e',
        ),
      );
      return null;
    }
  }

  Future<void> addCustomWatchedFolder(String path) async {
    await repository.addWatchedFolder(path);
    await scanLocalFolders();
  }

  Future<void> removeWatchedFolder(String path) async {
    await repository.removeWatchedFolder(path);
    await refreshFromDb();
  }

  Future<void> deleteTrack(String trackId) async {
    await repository.deleteTrack(trackId);
    await refreshFromDb();
  }

  Future<void> removeDemoTracks() async {
    await repository.deleteDemoTracks();
    await refreshFromDb();
  }

  Future<void> restoreDemoTracks() async {
    await demoSeeder.restoreDemoTracks();
    await refreshFromDb();
  }

  // ---------------------------------------------------------------------------
  // Playback Bridge
  // ---------------------------------------------------------------------------

  Future<void> playFromAllTracks(int index) async {
    if (_state.tracks.isEmpty) return;
    await audioEngine.setQueue(
      _state.tracks,
      startIndex: index.clamp(0, _state.tracks.length - 1),
      autoPlay: true,
    );
  }

  Future<void> playPlaylist(String playlistId, {int startIndex = 0}) async {
    final tracks = await repository.getPlaylistTracks(playlistId);
    if (tracks.isEmpty) return;
    await audioEngine.setQueue(
      tracks,
      startIndex: startIndex.clamp(0, tracks.length - 1),
      autoPlay: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Playlists CRUD
  // ---------------------------------------------------------------------------

  Future<PlaylistModel> createPlaylist(String name) async {
    final created = await repository.createPlaylist(name);
    await refreshFromDb();
    return created;
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    await repository.renamePlaylist(playlistId, newName);
    await refreshFromDb();
  }

  Future<void> deletePlaylist(String playlistId) async {
    await repository.deletePlaylist(playlistId);
    await refreshFromDb();
  }

  Future<List<AudioTrack>> getPlaylistTracks(String playlistId) {
    return repository.getPlaylistTracks(playlistId);
  }

  Future<void> addTrackToPlaylist(String playlistId, String trackId) async {
    await repository.addTrackToPlaylist(playlistId, trackId);
    await refreshFromDb();
  }

  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    await repository.removeTrackFromPlaylist(playlistId, trackId);
    await refreshFromDb();
  }

  Future<void> reorderPlaylistTrack(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    await repository.reorderPlaylistTrack(playlistId, oldIndex, newIndex);
    await refreshFromDb();
  }

  // ---------------------------------------------------------------------------
  // Built-In Direct Audio / Cloud Link Downloader & Spotify Metadata Bridge
  // ---------------------------------------------------------------------------

  Future<AudioDownloadResult> downloadDirectAudioOrCloudUrl({
    required String rawUrl,
    String? customTitle,
    String? customArtist,
  }) async {
    _emit(
      _state.copyWith(
        isScanning: true,
        scanMessage: 'Downloading audio track...',
      ),
    );
    try {
      final res = await DirectAudioDownloader.downloadTrack(
        rawUrl: rawUrl,
        customTitle: customTitle,
        customArtist: customArtist,
      );
      if (res.success && res.track != null) {
        await repository.upsertTracks([res.track!]);
        final downloadFolder = p.dirname(res.track!.sourcePath);
        await repository.addWatchedFolder(downloadFolder);
        await refreshFromDb();
      }
      _emit(_state.copyWith(isScanning: false, scanMessage: res.message));
      return res;
    } catch (e) {
      final msg = 'Download failed: $e';
      _emit(_state.copyWith(isScanning: false, scanMessage: msg));
      return AudioDownloadResult(success: false, message: msg);
    }
  }

  Future<SpotifyMatchResult> importSpotifyOrTracklistPlaylist({
    required String input,
    String? customPlaylistName,
  }) async {
    _emit(
      _state.copyWith(
        isScanning: true,
        scanMessage: 'Matching playlist tracks against local library...',
      ),
    );
    try {
      final extracted = await SpotifyPlaylistMatcher.extractMetadata(
        input,
        customPlaylistName: customPlaylistName,
      );
      final matchResult = SpotifyPlaylistMatcher.matchAgainstLibrary(
        playlistName: extracted.playlistName,
        entries: extracted.entries,
        localTracks: _state.tracks,
      );

      if (matchResult.matchedTracks.isNotEmpty) {
        final pl = await repository.createPlaylist(matchResult.playlistName);
        for (final track in matchResult.matchedTracks) {
          await repository.addTrackToPlaylist(pl.id, track.id);
        }
        await refreshFromDb();
      }

      _emit(
        _state.copyWith(
          isScanning: false,
          scanMessage:
              'Playlist "${matchResult.playlistName}": '
              '${matchResult.matchedTracks.length} matched · '
              '${matchResult.missingTracks.length} missing',
        ),
      );
      return matchResult;
    } catch (e) {
      _emit(
        _state.copyWith(
          isScanning: false,
          scanMessage: 'Playlist match error: $e',
        ),
      );
      return const SpotifyMatchResult(
        playlistName: 'Import Error',
        matchedTracks: [],
        missingTracks: [],
      );
    }
  }

  void _emit(LibraryState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  Future<void> dispose() async {
    await _stateController.close();
  }
}
