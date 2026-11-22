import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/audio_track.dart';

/// Formats a [Duration] into a clean hardware clock string (`mm:ss` or `h:mm:ss`).
String formatHardwareTime(Duration d) {
  final totalSeconds = d.inSeconds.clamp(0, 359999);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}

/// Renders an [AudioTrack]'s cached local artwork cleanly with graceful fallback
/// for tracks missing embedded art or demo tracks.
class TrackArtworkImage extends StatelessWidget {
  const TrackArtworkImage({
    super.key,
    required this.track,
    required this.fallbackIcon,
    required this.fallbackAccent,
    this.fit = BoxFit.cover,
    this.darkFallback = true,
    this.compact = false,
  });

  final AudioTrack? track;
  final IconData fallbackIcon;
  final Color fallbackAccent;
  final BoxFit fit;
  final bool darkFallback;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final uri = track?.artworkUri;
    if (!kIsWeb && uri != null && uri.scheme == 'file') {
      final file = File.fromUri(uri);
      return Image.file(
        file,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _buildFallback(),
      );
    }
    return _buildFallback();
  }

  Widget _buildFallback() {
    final title = track?.title ?? 'MIXTAPE';
    final bgTop = darkFallback
        ? Color.lerp(const Color(0xFF1D242E), fallbackAccent, 0.28)!
        : Color.lerp(const Color(0xFFE7ECF2), fallbackAccent, 0.24)!;
    final bgBottom = darkFallback
        ? const Color(0xFF10151C)
        : const Color(0xFFC9D3DF);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
      ),
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isMini = compact || constraints.maxHeight < 50;
            if (isMini) {
              return Icon(
                fallbackIcon,
                color: fallbackAccent.withValues(alpha: 0.92),
                size: (constraints.maxHeight * 0.6).clamp(12.0, 24.0),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    fallbackIcon,
                    color: fallbackAccent.withValues(alpha: 0.92),
                    size: 26,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: darkFallback
                          ? Colors.white.withValues(alpha: 0.82)
                          : const Color(0xFF222B35),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
