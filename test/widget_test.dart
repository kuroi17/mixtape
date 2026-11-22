import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';

void main() {
  test('AudioTrack converts cleanly to audio_service MediaItem', () {
    const track = AudioTrack(
      id: 'demo_1',
      sourcePath: 'assets/demo_tracks/midnight_tape_loop.ogg',
      title: 'Midnight Tape Loop',
      artist: 'Mixtape CC0 Demo',
      album: 'Factory Demos',
      duration: Duration(seconds: 16),
      format: 'OGG',
      isAsset: true,
      isDemo: true,
    );

    final mediaItem = track.toMediaItem();
    expect(mediaItem.id, 'demo_1');
    expect(mediaItem.title, 'Midnight Tape Loop');
    expect(mediaItem.artist, 'Mixtape CC0 Demo');
    expect(mediaItem.duration, const Duration(seconds: 16));
    expect(mediaItem.extras?['isAsset'], isTrue);
  });

  test('All TactileEvent entries map to bundled WAV assets', () {
    for (final event in TactileEvent.values) {
      expect(event.assetPath, startsWith('assets/sfx/'));
      expect(event.assetPath, endsWith('.wav'));
      expect(event.defaultVolume, inInclusiveRange(0.0, 1.0));
      expect(event.vibrationMs, greaterThan(0));
    }
  });
}
