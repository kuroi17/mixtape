import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Result of a built-in direct audio or cloud link download operation.
class AudioDownloadResult {
  const AudioDownloadResult({
    required this.success,
    required this.message,
    this.track,
  });

  final bool success;
  final String message;
  final AudioTrack? track;
}

/// Built-in Direct Audio & Cloud Link Downloader (100% Google Play Store compliant).
///
/// Supports:
/// - Direct audio URLs (`.mp3`, `.flac`, `.wav`, `.ogg`, `.m4a`, `.aac`, `.opus`)
/// - Google Drive shared file links (auto-converted to direct download endpoint)
/// - Dropbox shared file links (`dl=0` auto-converted to `dl=1`)
/// - Internet Archive / self-hosted cloud audio links
///
/// Explicitly blocks DRM-protected streaming sites (YouTube, Spotify audio streams)
/// to preserve Google Play Store compliance.
class DirectAudioDownloader {
  const DirectAudioDownloader._();

  static const Set<String> supportedExtensions = {
    '.mp3',
    '.flac',
    '.wav',
    '.ogg',
    '.m4a',
    '.aac',
    '.opus',
  };

  static const Set<String> _blockedStreamingHosts = {
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
    'music.youtube.com',
    'open.spotify.com',
    'spotify.com',
  };

  /// Validates and transforms cloud share URLs (Google Drive, Dropbox) into
  /// direct binary download URLs.
  static ({Uri? uri, String? error}) resolveDownloadUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return (uri: null, error: 'Please paste a valid audio or cloud URL.');
    }

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        !(parsed.isScheme('http') || parsed.isScheme('https')) ||
        parsed.host.isEmpty) {
      return (uri: null, error: 'Invalid URL. Use an https:// direct or cloud link.');
    }

    final host = parsed.host.toLowerCase();
    if (_blockedStreamingHosts.contains(host) ||
        host.endsWith('.youtube.com') ||
        host.endsWith('.spotify.com')) {
      return (
        uri: null,
        error:
            'YouTube/Spotify stream ripping is blocked for Google Play Store safety. '
            'Use a Google Drive, Dropbox, Internet Archive, or direct MP3/FLAC link, '
            'or use the Spotify Playlist Matcher in Playlists.',
      );
    }

    // Google Drive file share link: https://drive.google.com/file/d/<ID>/view...
    if (host.contains('drive.google.com')) {
      final fileIdMatch = RegExp(r'/file/d/([a-zA-Z0-9_-]+)').firstMatch(parsed.path);
      final idParam = parsed.queryParameters['id'];
      final fileId = fileIdMatch?.group(1) ?? idParam;
      if (fileId != null && fileId.isNotEmpty) {
        return (
          uri: Uri.parse(
            'https://drive.google.com/uc?export=download&id=$fileId',
          ),
          error: null,
        );
      }
    }

    // Dropbox share link: convert dl=0 -> dl=1
    if (host.contains('dropbox.com')) {
      final qp = Map<String, String>.from(parsed.queryParameters);
      qp['dl'] = '1';
      return (uri: parsed.replace(queryParameters: qp), error: null);
    }

    return (uri: parsed, error: null);
  }

  /// Downloads an audio track from [rawUrl] into local app storage and returns
  /// an [AudioTrack] ready to be indexed into SQLite.
  static Future<AudioDownloadResult> downloadTrack({
    required String rawUrl,
    String? customTitle,
    String? customArtist,
    Directory? targetDirectoryOverride,
  }) async {
    if (kIsWeb) {
      return const AudioDownloadResult(
        success: false,
        message: 'Direct file downloads require the Android or Desktop app.',
      );
    }

    final resolved = resolveDownloadUrl(rawUrl);
    if (resolved.error != null || resolved.uri == null) {
      return AudioDownloadResult(
        success: false,
        message: resolved.error ?? 'Invalid URL.',
      );
    }

    final downloadUri = resolved.uri!;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);

    try {
      final request = await client.getUrl(downloadUri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'MixtapePlayer/1.0 (Local Audio Importer)',
      );
      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return AudioDownloadResult(
          success: false,
          message: 'Download failed with HTTP ${response.statusCode}.',
        );
      }

      // Determine file extension & filename from Content-Disposition or URL path
      String ext = p.extension(downloadUri.path).toLowerCase();
      String baseName = p.basenameWithoutExtension(downloadUri.path);

      final disposition = response.headers.value('content-disposition') ?? '';
      final fileMatch = RegExp(
        r'filename\*?=(?:UTF-8'')?"?([^";\r\n]+)"?',
        caseSensitive: false,
      ).firstMatch(disposition);
      if (fileMatch != null) {
        final dispName = Uri.decodeFull(fileMatch.group(1)!.trim());
        final dispExt = p.extension(dispName).toLowerCase();
        if (supportedExtensions.contains(dispExt)) {
          ext = dispExt;
        }
        baseName = p.basenameWithoutExtension(dispName);
      }

      if (!supportedExtensions.contains(ext)) {
        final contentType =
            (response.headers.contentType?.mimeType ?? '').toLowerCase();
        if (contentType.contains('flac')) {
          ext = '.flac';
        } else if (contentType.contains('wav')) {
          ext = '.wav';
        } else if (contentType.contains('ogg')) {
          ext = '.ogg';
        } else if (contentType.contains('mp4') || contentType.contains('m4a')) {
          ext = '.m4a';
        } else if (contentType.contains('html')) {
          return const AudioDownloadResult(
            success: false,
            message:
                'The link returned an HTML web page instead of an audio file. '
                'Make sure the link is a direct audio file or public cloud file.',
          );
        } else {
          ext = '.mp3';
        }
      }

      final baseDir =
          targetDirectoryOverride ?? await getApplicationDocumentsDirectory();
      final downloadsDir = Directory(p.join(baseDir.path, 'mixtape_downloads'));
      if (!downloadsDir.existsSync()) {
        downloadsDir.createSync(recursive: true);
      }

      final cleanBase = baseName
          .replaceAll(RegExp(r'[^a-zA-Z0-9_\-\s]'), '_')
          .trim();
      final ts = DateTime.now().millisecondsSinceEpoch;
      final fileName =
          '${cleanBase.isEmpty ? "track_$ts" : cleanBase}_$ts$ext';
      final saveFile = File(p.join(downloadsDir.path, fileName));

      final sink = saveFile.openWrite();
      int bytesReceived = 0;
      await for (final chunk in response) {
        bytesReceived += chunk.length;
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();

      if (bytesReceived < 1024) {
        if (saveFile.existsSync()) saveFile.deleteSync();
        return const AudioDownloadResult(
          success: false,
          message: 'Downloaded file is too small to be a valid audio track.',
        );
      }

      final humanTitle = (customTitle != null && customTitle.trim().isNotEmpty)
          ? customTitle.trim()
          : _beautifyTitle(cleanBase.isEmpty ? 'Downloaded Track' : cleanBase);
      final humanArtist =
          (customArtist != null && customArtist.trim().isNotEmpty)
          ? customArtist.trim()
          : 'Cloud / Direct Import';

      final track = AudioTrack(
        id: 'dl_$ts',
        sourcePath: saveFile.path,
        title: humanTitle,
        artist: humanArtist,
        album: 'Direct Audio Downloads',
        duration: const Duration(minutes: 3, seconds: 30),
        format: ext.replaceFirst('.', '').toUpperCase(),
        isAsset: false,
        isDemo: false,
      );

      return AudioDownloadResult(
        success: true,
        message: 'Downloaded "$humanTitle" (${(bytesReceived / 1024).round()} KB)',
        track: track,
      );
    } catch (e) {
      return AudioDownloadResult(
        success: false,
        message: 'Download error: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  static String _beautifyTitle(String raw) {
    final decoded = Uri.decodeFull(raw)
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return decoded.isEmpty ? 'Downloaded Track' : decoded;
  }
}
