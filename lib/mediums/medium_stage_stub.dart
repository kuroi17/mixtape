import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/audio_track.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/playback_queue.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';

/// Interactive Portrait + Landscape hardware blueprint stage used by mediums
/// until their dedicated real-asset hardware faces ship in Phases 4-6.
///
/// Proves full MediumDefinition contract: live playback, real-time DSP,
/// live FFT + Stereo L/R meters, tactile feedback, and distinct Portrait vs.
/// Landscape layouts with zero audio interruption on rotation.
class BlueprintMediumDefinition extends MediumDefinition {
  const BlueprintMediumDefinition({
    required this.id,
    required this.name,
    required this.eraLabel,
    required this.shortDescription,
    required this.audioCharacterLabel,
    required this.wave,
    required this.icon,
    required this.accentColor,
    required this.defaultDspProfile,
    this.portraitLayoutHint = 'Vertical Handheld / Stacked Console',
    this.landscapeLayoutHint = 'Wide Full-Deck Hardware Layout',
  });

  @override
  final String id;
  @override
  final String name;
  @override
  final String eraLabel;
  @override
  final String shortDescription;
  @override
  final String audioCharacterLabel;
  @override
  final MediumWave wave;
  @override
  final IconData icon;
  @override
  final Color accentColor;
  @override
  final DspProfile defaultDspProfile;

  final String portraitLayoutHint;
  final String landscapeLayoutHint;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _BlueprintStageBody(
      medium: this,
      stage: stage,
      isLandscape: false,
    );
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _BlueprintStageBody(
      medium: this,
      stage: stage,
      isLandscape: true,
    );
  }
}

class _BlueprintStageBody extends StatelessWidget {
  const _BlueprintStageBody({
    required this.medium,
    required this.stage,
    required this.isLandscape,
  });

  final BlueprintMediumDefinition medium;
  final MediumStageContext stage;
  final bool isLandscape;

  String _fmt(Duration d) {
    final sec = d.inSeconds.clamp(0, 359999);
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final track = stage.playback.currentTrack;
    final dspActive = !stage.dsp.bypassEnabled;

    final lcdDisplay = InsetWell(
      darkLcd: true,
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AeroLedDot(
                color: stage.playback.isPlaying
                    ? AeroColors.ledGreen
                    : AeroColors.ledAmber,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${medium.name.toUpperCase()} · ${medium.eraLabel}',
                  style: const TextStyle(
                    color: AeroColors.lcdCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: dspActive
                      ? medium.accentColor.withValues(alpha: 0.28)
                      : Colors.white12,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: dspActive
                        ? medium.accentColor.withValues(alpha: 0.7)
                        : Colors.white24,
                  ),
                ),
                child: Text(
                  dspActive ? 'DSP ON' : 'BYPASS',
                  style: TextStyle(
                    color: dspActive ? Colors.white : Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _StageArtworkBadge(track: track, icon: medium.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track?.title ?? 'No Track Loaded',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track != null
                          ? '${track.artist} · ${track.album}'
                          : 'Open Library to pick a song',
                      style: const TextStyle(
                        color: Color(0xFFB7C7D8),
                        fontSize: 12.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      medium.audioCharacterLabel,
                      style: TextStyle(
                        color: AeroColors.lcdCyan.withValues(alpha: 0.85),
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder(
            valueListenable: stage.meterListenable,
            builder: (context, meter, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: isLandscape ? 58 : 74,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _StageFftPainter(
                          meter.fftBins,
                          accent: medium.accentColor,
                        ),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _LcdVuStrip(
                    left: meter.leftLevel,
                    right: meter.rightLevel,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );

    final durationMs = stage.playback.duration.inMilliseconds.toDouble();

    final transportDeck = AeroSurface(
      borderRadius: 18,
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: isLandscape ? 10 : 14,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<Duration>(
            valueListenable: stage.positionListenable,
            builder: (context, pos, _) {
              final posMs = pos.inMilliseconds.toDouble().clamp(
                0.0,
                durationMs > 0 ? durationMs : 1.0,
              );
              return Row(
                children: [
                  Text(
                    _fmt(pos),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: posMs,
                      max: durationMs > 0 ? durationMs : 1.0,
                      onChanged: durationMs > 0
                          ? (v) => stage.audioHandler.seek(
                              Duration(milliseconds: v.round()),
                            )
                          : null,
                    ),
                  ),
                  Text(
                    _fmt(stage.playback.duration),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ChromeIconButton(
                size: 38,
                tooltip: 'Shuffle',
                active: stage.playback.shuffleEnabled,
                icon: Icons.shuffle,
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  stage.audioEngine.setShuffle(!stage.playback.shuffleEnabled);
                },
              ),
              ChromeIconButton(
                size: 44,
                tooltip: 'Previous',
                icon: Icons.skip_previous,
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToPrevious());
                },
              ),
              GlossyPillButton(
                label: stage.playback.isPlaying ? 'Pause' : 'Play',
                icon: stage.playback.isPlaying ? Icons.pause : Icons.play_arrow,
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.heavySwitch);
                  if (stage.playback.isPlaying) {
                    unawaited(stage.audioHandler.pause());
                  } else {
                    unawaited(stage.audioHandler.play());
                  }
                },
              ),
              ChromeIconButton(
                size: 44,
                tooltip: 'Next',
                icon: Icons.skip_next,
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToNext());
                },
              ),
              ChromeIconButton(
                size: 38,
                tooltip: 'Repeat: ${stage.playback.repeatMode.name}',
                active: stage.playback.repeatMode != QueueRepeatMode.off,
                icon: stage.playback.repeatMode == QueueRepeatMode.one
                    ? Icons.repeat_one
                    : Icons.repeat,
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  stage.audioEngine.cycleRepeatMode();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          InsetWell(
            borderRadius: 10,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                Icon(medium.icon, size: 15, color: AeroColors.inkSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${isLandscape ? 'Landscape' : 'Portrait'} Blueprint · '
                    '${isLandscape ? medium.landscapeLayoutHint : medium.portraitLayoutHint} '
                    '(${medium.wave.label} real-asset hardware arrives next)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AeroColors.inkSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isLandscape) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(flex: 11, child: SingleChildScrollView(child: lcdDisplay)),
            const SizedBox(width: 14),
            Expanded(
              flex: 10,
              child: SingleChildScrollView(child: transportDeck),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          lcdDisplay,
          const SizedBox(height: 14),
          transportDeck,
        ],
      ),
    );
  }
}

class _StageArtworkBadge extends StatelessWidget {
  const _StageArtworkBadge({required this.track, required this.icon});

  final AudioTrack? track;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final uri = track?.artworkUri;
    if (uri != null && uri.isScheme('file')) {
      final file = File(uri.toFilePath());
      if (file.existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            file,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            cacheWidth: 160,
          ),
        );
      }
    }
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white24),
      ),
      child: Icon(icon, color: AeroColors.lcdCyan, size: 28),
    );
  }
}

class _LcdVuStrip extends StatelessWidget {
  const _LcdVuStrip({required this.left, required this.right});

  final double left;
  final double right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'L',
          style: TextStyle(
            color: Color(0xFF9EB5CA),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: left.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(AeroColors.ledGreen),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'R',
          style: TextStyle(
            color: Color(0xFF9EB5CA),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: right.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation(AeroColors.ledAqua),
            ),
          ),
        ),
      ],
    );
  }
}

class _StageFftPainter extends CustomPainter {
  _StageFftPainter(this.bins, {required this.accent});

  final List<double> bins;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (bins.isEmpty) return;
    final barW = size.width / bins.length;
    final paint = Paint()..color = accent;
    final capPaint = Paint()..color = Colors.white.withValues(alpha: 0.78);

    for (var i = 0; i < bins.length; i++) {
      final h = (bins[i] * (size.height - 4)).clamp(2.0, size.height - 4);
      final left = i * barW + 1;
      final width = (barW - 2).clamp(1.0, barW);
      final top = size.height - h;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width, h),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.drawRect(Rect.fromLTWH(left, top, width, 2), capPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StageFftPainter oldDelegate) => true;
}
