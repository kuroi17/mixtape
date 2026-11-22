import 'dart:io';
import 'dart:isolate';

import 'package:file_picker/file_picker.dart';
import 'package:mixtape/core/library/db/library_models.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:mixtape/core/library/scanner/metadata_extractor.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Scans Android local music folders and manually picked files/folders into
/// SQLite, extracting tags and artwork in a background isolate.
class LibraryScanner {
  LibraryScanner(this._repository);

  final LibraryRepository _repository;

  /// Standard public Android audio directories scanned automatically once
  /// audio read permission is granted.
  static const List<String> defaultAndroidDirectories = [
    '/storage/emulated/0/Music',
    '/storage/emulated/0/Download',
    '/storage/emulated/0/Downloads',
    '/storage/emulated/0/Audiobooks',
  ];

  Future<String> _artworkCacheDirPath() async {
    final cacheRoot = await getTemporaryDirectory();
    return p.join(cacheRoot.path, 'artwork_cache');
  }

  /// Full scan across default Android directories + user-watched folders.
  /// Also prunes stale local tracks whose files were deleted from storage.
  Future<ScanResult> scanLibrary({bool forceRescanExisting = false}) async {
    final watched = await _repository.getWatchedFolders();
    final candidateDirs = <String>{
      if (Platform.isAndroid) ...defaultAndroidDirectories,
      ...watched.map((w) => w.folderPath),
    }.toList(growable: false);

    final existingDirs = <String>[];
    for (final dirPath in candidateDirs) {
      try {
        if (Directory(dirPath).existsSync()) {
          existingDirs.add(dirPath);
        }
      } catch (_) {}
    }

    // Enumerate files in a background isolate so large folders never jank UI.
    final discoveredPaths = await Isolate.run(
      () => _discoverAudioFilesSync(existingDirs),
    );

    final indexedPaths = await _repository.getIndexedLocalFilePaths();

    // Verify stale files: only remove a previously indexed local file if it no
    // longer exists on disk (preserves manually picked files outside defaults).
    final missingPaths = <String>{};
    for (final indexed in indexedPaths) {
      if (discoveredPaths.contains(indexed)) continue;
      if (!File(indexed).existsSync()) {
        missingPaths.add(indexed);
      }
    }
    final removed = await _repository.removeMissingLocalTracks(missingPaths);

    final toExtract = forceRescanExisting
        ? discoveredPaths.toList(growable: false)
        : discoveredPaths
              .where((path) => !indexedPaths.contains(path))
              .toList(growable: false);

    final skippedExisting = discoveredPaths.length - toExtract.length;
    if (toExtract.isEmpty) {
      return ScanResult(
        added: 0,
        skippedExisting: skippedExisting,
        removedMissing: removed,
        failed: 0,
        scannedFolders: existingDirs,
      );
    }

    final artCacheDir = await _artworkCacheDirPath();
    final extracted = await extractMetadataBatchInIsolate(
      filePaths: toExtract,
      artworkCacheDirPath: artCacheDir,
    );

    await _repository.upsertTracks(extracted.tracks);

    return ScanResult(
      added: extracted.tracks.length,
      skippedExisting: skippedExisting,
      removedMissing: removed,
      failed: extracted.failedCount,
      scannedFolders: existingDirs,
    );
  }

  /// Manually import one or more local audio files via the native file picker.
  Future<ScanResult> importPickedFiles() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'mp3',
        'flac',
        'wav',
        'ogg',
        'opus',
        'm4a',
        'aac',
      ],
    );
    if (picked.isEmpty) {
      return const ScanResult();
    }

    final validPaths = picked
        .map((f) => f.path)
        .whereType<String>()
        .where((path) => path.isNotEmpty && isSupportedAudioFile(path))
        .toSet()
        .toList(growable: false);

    if (validPaths.isEmpty) {
      return const ScanResult();
    }

    final artCacheDir = await _artworkCacheDirPath();
    final extracted = await extractMetadataBatchInIsolate(
      filePaths: validPaths,
      artworkCacheDirPath: artCacheDir,
    );

    await _repository.upsertTracks(extracted.tracks);

    return ScanResult(
      added: extracted.tracks.length,
      failed: extracted.failedCount,
    );
  }

  /// Adds a user-specified directory to watched folders and scans it.
  /// Also translates Android SAF primary-storage tree URIs when possible.
  Future<({String? resolvedPath, ScanResult result})>
  pickAndWatchFolder() async {
    final uri = await FilePicker.pickDirectory(
      dialogTitle: 'Choose a local music folder',
    );
    if (uri == null) {
      return (resolvedPath: null, result: const ScanResult());
    }

    final resolved = resolveFolderUriToPath(uri);
    if (resolved == null || !Directory(resolved).existsSync()) {
      return (resolvedPath: null, result: const ScanResult());
    }

    await _repository.addWatchedFolder(resolved);
    final scan = await scanLibrary();
    return (resolvedPath: resolved, result: scan);
  }

  /// Converts a `file://` URI or Android SAF `primary:...` tree URI into a
  /// readable local filesystem path when backed by primary external storage.
  static String? resolveFolderUriToPath(Uri uri) {
    if (uri.isScheme('file')) {
      return uri.toFilePath();
    }
    if (uri.isScheme('content')) {
      final decoded = Uri.decodeFull(uri.toString());
      final marker = 'primary:';
      final idx = decoded.lastIndexOf(marker);
      if (idx != -1) {
        final relative = decoded.substring(idx + marker.length);
        return relative.isEmpty
            ? '/storage/emulated/0'
            : '/storage/emulated/0/$relative';
      }
    }
    return null;
  }
}

Set<String> _discoverAudioFilesSync(List<String> rootDirs) {
  final results = <String>{};

  void walk(Directory dir) {
    List<FileSystemEntity> entries;
    try {
      entries = dir.listSync(followLinks: false);
    } catch (_) {
      return;
    }

    for (final entity in entries) {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;

      if (entity is Directory) {
        if (name == 'Android' || name == 'Ringtones' || name == 'Notifications') {
          continue;
        }
        walk(entity);
      } else if (entity is File && isSupportedAudioFile(entity.path)) {
        results.add(entity.path);
      }
    }
  }

  for (final root in rootDirs) {
    walk(Directory(root));
  }
  return results;
}
