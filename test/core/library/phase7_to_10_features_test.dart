import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/library/direct_audio_downloader.dart';
import 'package:mixtape/core/library/lrc_parser.dart';
import 'package:mixtape/core/library/spotify_playlist_matcher.dart';
import 'package:mixtape/mediums/medium_registry.dart';

void main() {
  group('Phase 7 — LrcParser (.lrc Sidecar Sync)', () {
    test('parses standard and multi-timestamp .lrc lines in chronological order', () {
      const sampleLrc = '''
[00:10.50] Second line
[00:02.00][00:20.00] Chorus hook
[00:00.00] Intro line
''';
      final parsed = LrcParser.parse(sampleLrc);
      expect(parsed.length, 4);
      expect(parsed[0].text, 'Intro line');
      expect(parsed[0].timestamp, Duration.zero);
      expect(parsed[1].text, 'Chorus hook');
      expect(parsed[1].timestamp, const Duration(seconds: 2));
      expect(parsed[2].text, 'Second line');
      expect(
        parsed[2].timestamp,
        const Duration(seconds: 10, milliseconds: 500),
      );
      expect(parsed[3].text, 'Chorus hook');
      expect(parsed[3].timestamp, const Duration(seconds: 20));
    });

    test('resolves active and next lyric lines accurately for playback position', () {
      final demoTrack = AudioTrack(
        id: 'demo_midnight_tape_loop',
        sourcePath: 'assets/demo_tracks/midnight_tape_loop.wav',
        title: 'Midnight Tape Loop',
        artist: 'Mixtape CC0 Demo',
        album: 'Factory Demos',
        duration: const Duration(seconds: 16),
        isAsset: true,
        isDemo: true,
      );
      final lines = LrcParser.loadForTrack(demoTrack);
      expect(lines, isNotEmpty);

      final frameAt5s = LrcParser.resolveFrame(
        lines: lines,
        position: const Duration(seconds: 5),
        isPlaying: true,
        track: demoTrack,
      );
      expect(frameAt5s.hasRealLrc, isTrue);
      expect(frameAt5s.currentLine, contains('MIDNIGHT BOULEVARD'));
      expect(frameAt5s.nextLine, contains('NEON REFLECTIONS'));
    });
  });

  group('Phase 7 — DirectAudioDownloader (Play Store Compliant URL Resolver)', () {
    test('converts Google Drive shared file link into direct download endpoint', () {
      final res = DirectAudioDownloader.resolveDownloadUrl(
        'https://drive.google.com/file/d/1aBcDeFgHiJkLmNoPqRsTuVwXyZ/view?usp=sharing',
      );
      expect(res.error, isNull);
      expect(
        res.uri.toString(),
        'https://drive.google.com/uc?export=download&id=1aBcDeFgHiJkLmNoPqRsTuVwXyZ',
      );
    });

    test('converts Dropbox dl=0 link into direct dl=1 download link', () {
      final res = DirectAudioDownloader.resolveDownloadUrl(
        'https://www.dropbox.com/s/sample123/synthwave.mp3?dl=0',
      );
      expect(res.error, isNull);
      expect(res.uri?.queryParameters['dl'], '1');
    });

    test('blocks YouTube and Spotify stream ripping domains for Play Store safety', () {
      final yt = DirectAudioDownloader.resolveDownloadUrl(
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(yt.uri, isNull);
      expect(yt.error, contains('blocked for Google Play Store safety'));

      final sp = DirectAudioDownloader.resolveDownloadUrl(
        'https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT',
      );
      expect(sp.uri, isNull);
      expect(sp.error, contains('blocked for Google Play Store safety'));
    });
  });

  group('Phase 7 — SpotifyPlaylistMatcher (Metadata Bridge)', () {
    test('parses tracklist lines and fuzzy-matches against local library', () {
      final localLibrary = <AudioTrack>[
        const AudioTrack(
          id: 't1',
          sourcePath: '/music/midnight_tape_loop.mp3',
          title: 'Midnight Tape Loop',
          artist: 'Mixtape CC0 Demo',
          album: 'Factory Demos',
          duration: Duration(seconds: 16),
        ),
        const AudioTrack(
          id: 't2',
          sourcePath: '/music/y2k_skyline.flac',
          title: 'Y2K Skyline',
          artist: 'Mixtape CC0 Demo',
          album: 'Factory Demos',
          duration: Duration(seconds: 16),
        ),
      ];

      const rawInput = '''
1. Mixtape CC0 Demo - Midnight Tape Loop
2. Y2K Skyline - Mixtape CC0 Demo
3. Daft Punk - Digital Love
''';

      final entries = SpotifyPlaylistMatcher.parseTrackListText(rawInput);
      expect(entries.length, 3);

      final result = SpotifyPlaylistMatcher.matchAgainstLibrary(
        playlistName: 'Cyber Night Mix',
        entries: entries,
        localTracks: localLibrary,
      );

      expect(result.playlistName, 'Cyber Night Mix');
      expect(result.matchedTracks.map((t) => t.id).toList(), ['t1', 't2']);
      expect(result.missingTracks.length, 1);
      expect(result.missingTracks.first.title, 'Digital Love');
    });
  });

  group('Phase 8 & 10 — All 10 Mediums Custom UI & Trademark Compliance', () {
    test('all 10 mediums have custom hardware UIs and zero third-party trademarks', () {
      final forbiddenBrands = RegExp(
        r'\b(SONY|BRAVIA|SHURE|ALPINE|KENWOOD|MTV|MYX|VH1|PIONEER|WALKMAN|TECHNICS)\b',
        caseSensitive: false,
      );

      expect(MediumRegistry.all.length, 10);
      for (final medium in MediumRegistry.all) {
        expect(medium.hasCustomHardwareUi, isTrue, reason: medium.id);
        expect(
          forbiddenBrands.hasMatch(medium.name),
          isFalse,
          reason: 'Brand found in ${medium.name}',
        );
        expect(
          forbiddenBrands.hasMatch(medium.shortDescription),
          isFalse,
          reason: 'Brand found in ${medium.shortDescription}',
        );
      }
    });
  });
}
