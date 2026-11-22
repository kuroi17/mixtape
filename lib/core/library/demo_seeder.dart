import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seeds bundled CC0 demo tracks into the SQLite library on first launch so
/// users with zero local music files can immediately experience every medium.
class DemoSeeder {
  DemoSeeder({required this.repository, required this.prefs});

  static const String _seededKey = 'mixtape_demo_seeded_v1';

  static const List<AudioTrack> factoryDemoTracks = [
    AudioTrack(
      id: 'demo_midnight_tape',
      sourcePath: 'assets/demo_tracks/midnight_tape_loop.ogg',
      title: 'Midnight Tape Loop',
      artist: 'Mixtape CC0 Demo',
      album: 'Factory Demos',
      duration: Duration(seconds: 16),
      format: 'OGG',
      isAsset: true,
      isDemo: true,
    ),
    AudioTrack(
      id: 'demo_y2k_skyline',
      sourcePath: 'assets/demo_tracks/y2k_skyline.ogg',
      title: 'Y2K Skyline',
      artist: 'Mixtape CC0 Demo',
      album: 'Factory Demos',
      duration: Duration(seconds: 16),
      format: 'OGG',
      isAsset: true,
      isDemo: true,
    ),
  ];

  final LibraryRepository repository;
  final SharedPreferences prefs;

  /// Seeds factory demos once on fresh install. Respects later user deletion.
  Future<bool> seedIfFirstLaunch() async {
    final alreadySeeded = prefs.getBool(_seededKey) ?? false;
    if (alreadySeeded) return false;

    await repository.upsertTracks(factoryDemoTracks);
    await prefs.setBool(_seededKey, true);
    return true;
  }

  /// Explicitly restores factory demo tracks on user request (e.g. from Settings).
  Future<void> restoreDemoTracks() async {
    await repository.upsertTracks(factoryDemoTracks);
    await prefs.setBool(_seededKey, true);
  }
}
