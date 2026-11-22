import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:path/path.dart' as p;

/// Supported local audio formats decoded by `flutter_soloud` + Android MediaCodec.
const Set<String> supportedAudioExtensions = {
  '.mp3',
  '.flac',
  '.wav',
  '.ogg',
  '.opus',
  '.m4a',
  '.aac',
};

bool isSupportedAudioFile(String filePath) {
  final ext = p.extension(filePath).toLowerCase();
  return supportedAudioExtensions.contains(ext);
}

/// Cleans a filename into a readable fallback track title when ID3/Vorbis tags
/// are absent (e.g., `01_midnight-groove.flac` -> `midnight groove`).
String cleanFallbackTitle(String filePath) {
  var name = p.basenameWithoutExtension(filePath).trim();
  if (name.isEmpty) return 'Untitled Track';

  // Strip common leading track numbers like "01 - ", "02. ", "03_".
  name = name.replaceFirst(RegExp(r'^\d{1,3}\s*[-._)\]]+\s*'), '');
  name = name.replaceAll(RegExp(r'[_]+'), ' ');
  name = name.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  return name.isEmpty ? p.basenameWithoutExtension(filePath) : name;
}

/// Deterministic FNV-1a 64-bit hex hash (zero external dependencies) used to
/// create stable track IDs and deduplicated artwork cache filenames.
String fnv1aHashHex(List<int> bytes) {
  // Using 53-bit safe masked arithmetic for cross-platform Dart compatibility.
  var h1 = 0x811c9dc5;
  var h2 = 0x01000193;
  for (final b in bytes) {
    h1 ^= b;
    h1 = (h1 * 0x01000193) & 0xffffffff;
    h2 ^= (b + 17) & 0xff;
    h2 = (h2 * 0x85ebca6b) & 0xffffffff;
  }
  return h1.toRadixString(16).padLeft(8, '0') +
      h2.toRadixString(16).padLeft(8, '0');
}

String stableLocalTrackId(String filePath) {
  return 'trk_${fnv1aHashHex(filePath.codeUnits)}';
}

class ExtractedBatchResult {
  const ExtractedBatchResult({required this.tracks, required this.failedCount});

  final List<AudioTrack> tracks;
  final int failedCount;
}

/// Extracts metadata and deduplicated album artwork thumbnails for a batch of
/// local audio files on a background Dart isolate so the UI never freezes.
Future<ExtractedBatchResult> extractMetadataBatchInIsolate({
  required List<String> filePaths,
  required String artworkCacheDirPath,
}) {
  return Isolate.run(
    () => _extractBatchSync(filePaths, artworkCacheDirPath),
  );
}

ExtractedBatchResult _extractBatchSync(
  List<String> filePaths,
  String artworkCacheDirPath,
) {
  final artDir = Directory(artworkCacheDirPath);
  if (!artDir.existsSync()) {
    artDir.createSync(recursive: true);
  }

  final tracks = <AudioTrack>[];
  var failed = 0;

  for (final filePath in filePaths) {
    final file = File(filePath);
    if (!file.existsSync()) {
      failed++;
      continue;
    }

    try {
      final stat = file.statSync();
      if (stat.size <= 0) {
        failed++;
        continue;
      }

      String? title;
      String? artist;
      String? album;
      Duration duration = Duration.zero;
      String? cachedArtPath;

      try {
        final meta = readMetadata(file, getImage: true);
        final rawTitle = meta.title?.trim();
        final rawArtist = meta.artist?.trim();
        final rawAlbum = meta.album?.trim();

        if (rawTitle != null && rawTitle.isNotEmpty) title = rawTitle;
        if (rawArtist != null && rawArtist.isNotEmpty) artist = rawArtist;
        if (rawAlbum != null && rawAlbum.isNotEmpty) album = rawAlbum;
        if (meta.duration != null && meta.duration! > Duration.zero) {
          duration = meta.duration!;
        }

        if (meta.pictures.isNotEmpty) {
          final front = meta.pictures.where(
            (pic) => pic.pictureType == PictureType.coverFront,
          );
          final chosen = front.isNotEmpty ? front.first : meta.pictures.first;
          if (chosen.bytes.isNotEmpty) {
            cachedArtPath = _writeDeduplicatedArtwork(
              chosen,
              artworkCacheDirPath,
            );
          }
        }
      } catch (_) {
        // Missing or unreadable metadata tags must never prevent local import.
      }

      final ext = p.extension(filePath).replaceFirst('.', '').toUpperCase();
      final parentFolder = p.basename(p.dirname(filePath));

      tracks.add(
        AudioTrack(
          id: stableLocalTrackId(filePath),
          sourcePath: filePath,
          title: title ?? cleanFallbackTitle(filePath),
          artist: artist ?? 'Unknown Artist',
          album:
              album ??
              (parentFolder.isNotEmpty ? parentFolder : 'Unknown Album'),
          duration: duration,
          artworkUri: cachedArtPath != null ? Uri.file(cachedArtPath) : null,
          format: ext,
          isAsset: false,
          isDemo: false,
        ),
      );
    } catch (_) {
      failed++;
    }
  }

  return ExtractedBatchResult(tracks: tracks, failedCount: failed);
}

String? _writeDeduplicatedArtwork(Picture pic, String cacheDirPath) {
  try {
    final mime = pic.mimetype.toLowerCase();
    final ext = mime.contains('png')
        ? '.png'
        : mime.contains('webp')
        ? '.webp'
        : '.jpg';
    final hash = fnv1aHashHex(pic.bytes);
    final targetPath = p.join(cacheDirPath, '$hash$ext');
    final outFile = File(targetPath);
    if (!outFile.existsSync()) {
      outFile.writeAsBytesSync(pic.bytes, flush: false);
    }
    return targetPath;
  } catch (_) {
    return null;
  }
}
