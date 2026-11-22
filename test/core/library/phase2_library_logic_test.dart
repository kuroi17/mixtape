import 'package:flutter_test/flutter_test.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:mixtape/core/library/scanner/library_scanner.dart';
import 'package:mixtape/core/library/scanner/metadata_extractor.dart';

void main() {
  group('Metadata extractor helpers', () {
    test('recognizes supported audio file extensions case-insensitively', () {
      expect(isSupportedAudioFile('/Music/track.MP3'), isTrue);
      expect(isSupportedAudioFile('/Music/track.flac'), isTrue);
      expect(isSupportedAudioFile('/Music/track.m4a'), isTrue);
      expect(isSupportedAudioFile('/Music/track.wav'), isTrue);
      expect(isSupportedAudioFile('/Music/track.ogg'), isTrue);
      expect(isSupportedAudioFile('/Music/cover.jpg'), isFalse);
      expect(isSupportedAudioFile('/Music/notes.txt'), isFalse);
    });

    test('cleanFallbackTitle strips track numbers and underscores cleanly', () {
      expect(
        cleanFallbackTitle('/storage/emulated/0/Music/01 - Midnight_Loop.flac'),
        'Midnight Loop',
      );
      expect(
        cleanFallbackTitle('/storage/emulated/0/Music/09. Sunset_Drive.mp3'),
        'Sunset Drive',
      );
      expect(
        cleanFallbackTitle('/storage/emulated/0/Music/PlainSong.wav'),
        'PlainSong',
      );
    });

    test('fnv1aHashHex is deterministic and distinct for different inputs', () {
      final a = fnv1aHashHex('/music/a.mp3'.codeUnits);
      final b = fnv1aHashHex('/music/a.mp3'.codeUnits);
      final c = fnv1aHashHex('/music/b.mp3'.codeUnits);
      expect(a, b);
      expect(a, isNot(c));
      expect(a.length, 16);
    });
  });

  group('LibraryRepository serialization & SAF URI resolution', () {
    test('AudioTrack round-trips cleanly through SQLite row map', () {
      final track = AudioTrack(
        id: 'trk_123',
        sourcePath: '/storage/emulated/0/Music/song.flac',
        title: 'Duvet',
        artist: 'bôa',
        album: 'Twilight',
        duration: const Duration(minutes: 3, seconds: 23),
        artworkUri: Uri.file('/cache/art/abcd.jpg'),
        format: 'FLAC',
        isAsset: false,
        isDemo: false,
      );

      final row = LibraryRepository.trackToRow(track, dateAddedMs: 1700000000);
      final restored = LibraryRepository.trackFromRow(row);

      expect(restored.id, track.id);
      expect(restored.sourcePath, track.sourcePath);
      expect(restored.title, track.title);
      expect(restored.artist, track.artist);
      expect(restored.album, track.album);
      expect(restored.duration, track.duration);
      expect(restored.format, 'FLAC');
      expect(restored.artworkUri?.toFilePath(), '/cache/art/abcd.jpg');
    });

    test('resolves Android primary external storage SAF tree URIs', () {
      final uri = Uri.parse(
        'content://com.android.externalstorage.documents/tree/primary%3AMusic%2F90s',
      );
      expect(
        LibraryScanner.resolveFolderUriToPath(uri),
        '/storage/emulated/0/Music/90s',
      );
    });

    test('ScanResult produces readable summary', () {
      const res = ScanResult(added: 12, skippedExisting: 4, removedMissing: 1);
      expect(res.summary, 'Added 12 · Existing 4 · Removed 1');
    });
  });
}
