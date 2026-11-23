import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:path/path.dart' as p;

/// A single timestamped lyric line from an `.lrc` file.
class LrcLine {
  const LrcLine({
    required this.timestamp,
    required this.text,
  });

  final Duration timestamp;
  final String text;
}

/// Active and upcoming lyric pair at a given playback position.
class ActiveLyricFrame {
  const ActiveLyricFrame({
    required this.currentLine,
    required this.nextLine,
    required this.hasRealLrc,
  });

  final String currentLine;
  final String nextLine;
  final bool hasRealLrc;
}

/// Parses standard `.lrc` sidecar files (`[mm:ss.xx] Lyric text`) and resolves
/// synchronized lyrics for the Karaoke System medium.
class LrcParser {
  const LrcParser._();

  static final RegExp _timeTagRegex = RegExp(
    r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]',
  );

  /// Built-in synchronized `.lrc` lines for factory demo tracks so Karaoke works
  /// out of the box even before importing external `.lrc` sidecars.
  static const Map<String, String> _demoTrackLrc = {
    'demo_midnight_tape_loop': '''
[00:00.00] ♪ INSTRUMENTAL INTRO · TAPE LOOP ♪
[00:03.50] ROLLING DOWN THE MIDNIGHT BOULEVARD
[00:07.00] NEON REFLECTIONS ON THE WINDSHIELD GLASS
[00:10.50] ANALOG WARMTH IN THE STEREO DECK
[00:13.50] ♪ REWIND THE MEMORIES TONIGHT ♪
''',
    'demo_y2k_skyline': '''
[00:00.00] ♪ Y2K SKYLINE · DIGITAL SYNTH INTRO ♪
[00:03.00] CHROME HORIZON UNDER CYBER SKIES
[00:06.50] MILLENNIUM PULSE IN THE HEADPHONE WIRE
[00:10.00] SILVER FLIP PHONE GLOWING IN THE DARK
[00:13.00] ♪ FUTURE NOSTALGIA NEVER FADES ♪
''',
  };

  /// Parses raw `.lrc` content into sorted [LrcLine] entries.
  static List<LrcLine> parse(String rawLrc) {
    final lines = <LrcLine>[];
    for (final rawLine in rawLrc.split(RegExp(r'\r?\n'))) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;

      final matches = _timeTagRegex.allMatches(trimmed).toList();
      if (matches.isEmpty) continue;

      final lyricText = trimmed.replaceAll(_timeTagRegex, '').trim();
      final resolvedText = lyricText.isEmpty ? '♪' : lyricText;

      for (final match in matches) {
        final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
        final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
        final fractionRaw = match.group(3) ?? '0';
        int milliseconds = 0;
        if (fractionRaw.length == 1) {
          milliseconds = (int.tryParse(fractionRaw) ?? 0) * 100;
        } else if (fractionRaw.length == 2) {
          milliseconds = (int.tryParse(fractionRaw) ?? 0) * 10;
        } else {
          milliseconds = int.tryParse(fractionRaw) ?? 0;
        }

        lines.add(
          LrcLine(
            timestamp: Duration(
              minutes: minutes,
              seconds: seconds,
              milliseconds: milliseconds,
            ),
            text: resolvedText,
          ),
        );
      }
    }

    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }

  /// Attempts to load a sidecar `.lrc` file next to [track.sourcePath], or
  /// returns the built-in demo `.lrc` lines if [track] is a factory demo.
  static List<LrcLine> loadForTrack(AudioTrack? track) {
    if (track == null) return const [];

    final demoRaw = _demoTrackLrc[track.id];
    if (demoRaw != null) {
      return parse(demoRaw);
    }

    if (kIsWeb || track.isAsset || track.sourcePath.isEmpty) {
      return const [];
    }

    try {
      final audioPath = track.sourcePath;
      final withoutExt = p.withoutExtension(audioPath);
      final candidates = <String>[
        '$withoutExt.lrc',
        '$withoutExt.LRC',
        '$audioPath.lrc',
      ];
      for (final candidate in candidates) {
        final file = File(candidate);
        if (file.existsSync()) {
          final content = file.readAsStringSync();
          final parsed = parse(content);
          if (parsed.isNotEmpty) return parsed;
        }
      }
    } catch (_) {
      // Ignore file system errors and fall back cleanly.
    }
    return const [];
  }

  /// Resolves the active & next lyric line for [position].
  static ActiveLyricFrame resolveFrame({
    required List<LrcLine> lines,
    required Duration position,
    required bool isPlaying,
    required AudioTrack? track,
  }) {
    if (lines.isNotEmpty) {
      if (position < lines.first.timestamp) {
        return ActiveLyricFrame(
          currentLine: '♪ INTRO ♪',
          nextLine: lines.first.text,
          hasRealLrc: true,
        );
      }
      int activeIndex = 0;
      for (int i = 0; i < lines.length; i++) {
        if (position >= lines[i].timestamp) {
          activeIndex = i;
        } else {
          break;
        }
      }
      final current = lines[activeIndex].text;
      final next = (activeIndex + 1 < lines.length)
          ? lines[activeIndex + 1].text
          : '♪ END OF TRACK · READY FOR ENCORE ♪';
      return ActiveLyricFrame(
        currentLine: current,
        nextLine: next,
        hasRealLrc: true,
      );
    }

    if (!isPlaying) {
      return const ActiveLyricFrame(
        currentLine: 'PRESS PLAY TO START KARAOKE',
        nextLine: 'DROP A .LRC SIDECAR FILE FOR SYNCED LYRICS',
        hasRealLrc: false,
      );
    }

    const fallbackPhrases = <String>[
      '♪ SING ALONG WITH THE RHYTHM ♪',
      '♪ FEEL THE BASS & VOCAL ECHO ♪',
      '♪ USE KEY - / + TO MATCH YOUR VOCAL RANGE ♪',
      '♪ DROP A <SONG>.LRC FILE FOR SYNCED LYRICS ♪',
    ];
    final step = (position.inSeconds ~/ 4) % fallbackPhrases.length;
    final nextStep = (step + 1) % fallbackPhrases.length;
    return ActiveLyricFrame(
      currentLine: fallbackPhrases[step],
      nextLine: fallbackPhrases[nextStep],
      hasRealLrc: false,
    );
  }
}
