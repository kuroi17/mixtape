import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/audio_track.dart';

/// Represents a parsed metadata entry from a Spotify playlist or track list.
class ExternalTrackEntry {
  const ExternalTrackEntry({
    required this.title,
    required this.artist,
  });

  final String title;
  final String artist;

  String get displayLabel =>
      artist.isEmpty ? title : '$title — $artist';
}

/// Summary of matching an external Spotify playlist against the local library.
class SpotifyMatchResult {
  const SpotifyMatchResult({
    required this.playlistName,
    required this.matchedTracks,
    required this.missingTracks,
  });

  final String playlistName;
  final List<AudioTrack> matchedTracks;
  final List<ExternalTrackEntry> missingTracks;
}

/// Legal Spotify Playlist Metadata Bridge.
///
/// Parses track titles & artists from a public Spotify playlist/track URL (via
/// public embed/oEmbed metadata) or from a pasted tracklist, and fuzzy-matches
/// them against the user's local music library.
class SpotifyPlaylistMatcher {
  const SpotifyPlaylistMatcher._();

  /// Fetches metadata from a public Spotify URL or parses raw line-by-line
  /// `Artist - Title` text.
  static Future<({String playlistName, List<ExternalTrackEntry> entries})>
  extractMetadata(String input, {String? customPlaylistName}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return (playlistName: 'Imported Mixtape', entries: const <ExternalTrackEntry>[]);
    }

    // Check if the user pasted a Spotify URL
    final uri = Uri.tryParse(trimmed);
    if (!kIsWeb &&
        uri != null &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.toLowerCase().contains('spotify.com')) {
      final fetched = await _fetchSpotifyPublicEmbedMetadata(uri);
      if (fetched.entries.isNotEmpty) {
        return (
          playlistName:
              (customPlaylistName != null && customPlaylistName.trim().isNotEmpty)
              ? customPlaylistName.trim()
              : fetched.playlistName,
          entries: fetched.entries,
        );
      }
    }

    // Otherwise parse line-by-line tracklist (e.g. "Artist - Title" or "Title")
    final parsedEntries = parseTrackListText(trimmed);
    return (
      playlistName:
          (customPlaylistName != null && customPlaylistName.trim().isNotEmpty)
          ? customPlaylistName.trim()
          : 'Spotify Matched Mixtape',
      entries: parsedEntries,
    );
  }

  /// Parses multi-line track list text (`1. Artist - Song Title` or `Song Title`).
  static List<ExternalTrackEntry> parseTrackListText(String rawText) {
    final entries = <ExternalTrackEntry>[];
    for (final line in rawText.split(RegExp(r'\r?\n'))) {
      var cleaned = line.trim();
      if (cleaned.isEmpty) continue;
      // Ignore pure URLs if they failed network fetch
      if (cleaned.startsWith('http://') || cleaned.startsWith('https://')) {
        continue;
      }
      // Strip leading track numbers like "1. " or "01 - "
      cleaned = cleaned.replaceFirst(RegExp(r'^\d+[\.\)\-\s]+'), '').trim();
      if (cleaned.isEmpty) continue;

      final parts = cleaned.split(RegExp(r'\s+[\-–—]\s+'));
      if (parts.length >= 2) {
        entries.add(
          ExternalTrackEntry(
            artist: parts.first.trim(),
            title: parts.sublist(1).join(' - ').trim(),
          ),
        );
      } else {
        entries.add(ExternalTrackEntry(title: cleaned, artist: ''));
      }
    }
    return entries;
  }

  /// Fuzzy-matches [entries] against [localTracks].
  static SpotifyMatchResult matchAgainstLibrary({
    required String playlistName,
    required List<ExternalTrackEntry> entries,
    required List<AudioTrack> localTracks,
  }) {
    final matched = <AudioTrack>[];
    final matchedIds = <String>{};
    final missing = <ExternalTrackEntry>[];

    for (final entry in entries) {
      final best = _findBestLocalMatch(entry, localTracks);
      if (best != null) {
        if (matchedIds.add(best.id)) {
          matched.add(best);
        }
      } else {
        missing.add(entry);
      }
    }

    return SpotifyMatchResult(
      playlistName: playlistName,
      matchedTracks: matched,
      missingTracks: missing,
    );
  }

  static AudioTrack? _findBestLocalMatch(
    ExternalTrackEntry target,
    List<AudioTrack> localTracks,
  ) {
    final normTargetTitle = _normalize(target.title);
    final normTargetArtist = _normalize(target.artist);
    if (normTargetTitle.isEmpty) return null;

    AudioTrack? bestTrack;
    int bestScore = 0;

    for (final candidate in localTracks) {
      final normTitle = _normalize(candidate.title);
      final normArtist = _normalize(candidate.artist);

      int score = 0;
      if (normTitle == normTargetTitle) {
        score += 100;
      } else if (normTitle.contains(normTargetTitle) ||
          normTargetTitle.contains(normTitle)) {
        score += 70;
      } else if ( normTargetArtist.isNotEmpty &&
          (normTitle.contains(normTargetArtist) &&
              normArtist.contains(normTargetTitle))) {
        // Handle swapped Artist - Title order
        score += 75;
      } else {
        // Token overlap
        final targetTokens = normTargetTitle.split(' ').where((t) => t.length > 2).toSet();
        final titleTokens = normTitle.split(' ').where((t) => t.length > 2).toSet();
        final common = targetTokens.intersection(titleTokens).length;
        if (targetTokens.isNotEmpty && common == targetTokens.length) {
          score += 65;
        } else if (common >= 2) {
          score += 45;
        }
      }

      if (score > 0 && normTargetArtist.isNotEmpty) {
        if (normArtist == normTargetArtist ||
            normArtist.contains(normTargetArtist) ||
            normTargetArtist.contains(normArtist)) {
          score += 30;
        }
      }

      if (score > bestScore && score >= 45) {
        bestScore = score;
        bestTrack = candidate;
      }
    }

    return bestTrack;
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'\([^\)]*\)'), ' ')
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Future<({String playlistName, List<ExternalTrackEntry> entries})>
  _fetchSpotifyPublicEmbedMetadata(Uri spotifyUri) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      String playlistTitle = 'Spotify Mixtape';
      final entries = <ExternalTrackEntry>[];

      // Convert open.spotify.com/playlist/<id> -> open.spotify.com/embed/playlist/<id>
      final segments = spotifyUri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.length >= 2) {
        final type = segments[segments.length - 2];
        final id = segments.last;
        final embedUri = Uri.parse('https://open.spotify.com/embed/$type/$id');

        final req = await client.getUrl(embedUri);
        req.headers.set(
          HttpHeaders.userAgentHeader,
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
        );
        final res = await req.close();
        if (res.statusCode == 200) {
          final html = await res.transform(utf8.decoder).join();

          // Extract __NEXT_DATA__ JSON payload if present
          final nextDataMatch = RegExp(
            r'<script id="__NEXT_DATA__" type="application/json">([^<]+)</script>',
          ).firstMatch(html);
          if (nextDataMatch != null) {
            final decoded = jsonDecode(nextDataMatch.group(1)!);
            final entity =
                decoded['props']?['pageProps']?['state']?['data']?['entity'];
            if (entity is Map) {
              playlistTitle =
                  (entity['name'] ?? entity['title'] ?? playlistTitle)
                      .toString();
              final trackList = entity['trackList'];
              if (trackList is List) {
                for (final item in trackList) {
                  if (item is Map) {
                    final t = (item['title'] ?? '').toString().trim();
                    final a = (item['subtitle'] ?? '').toString().trim();
                    if (t.isNotEmpty) {
                      entries.add(ExternalTrackEntry(title: t, artist: a));
                    }
                  }
                }
              } else {
                final t = (entity['title'] ?? entity['name'] ?? '')
                    .toString()
                    .trim();
                final a = (entity['subtitle'] ?? '').toString().trim();
                if (t.isNotEmpty) {
                  entries.add(ExternalTrackEntry(title: t, artist: a));
                }
              }
            }
          }
        }
      }

      // Fallback to Spotify public oEmbed endpoint for single track/playlist title
      if (entries.isEmpty) {
        final oembedUri = Uri.parse(
          'https://open.spotify.com/oembed?url=${Uri.encodeComponent(spotifyUri.toString())}',
        );
        final req = await client.getUrl(oembedUri);
        final res = await req.close();
        if (res.statusCode == 200) {
          final body = await res.transform(utf8.decoder).join();
          final json = jsonDecode(body);
          if (json is Map && json['title'] != null) {
            final title = json['title'].toString().trim();
            playlistTitle = title;
            entries.add(ExternalTrackEntry(title: title, artist: ''));
          }
        }
      }

      return (playlistName: playlistTitle, entries: entries);
    } catch (_) {
      return (playlistName: 'Spotify Mixtape', entries: const <ExternalTrackEntry>[]);
    } finally {
      client.close(force: true);
    }
  }
}
