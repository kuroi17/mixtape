import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_key_cue.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 8: Flat-Screen Widescreen HDTV (2006–2010).
///
/// Solo Hero Authentic Hardware (zero redundant IR remote panel):
/// - Full-width glossy black HDTV (`hdtv_chassis_cutout.png`, 900x579)
/// - Live 16:9 screen with translucent 2008 HDTV On-Screen Display (OSD) transport
///   controls (`PREV`, `PLAY/PAUSE`, `NEXT`, `VOL-`, `VOL+`, `HDMI`, `PWR`) right
///   inside the TV glass so everything is directly clickable and big on phones
class FlatScreenTvMedium extends MediumDefinition {
  const FlatScreenTvMedium();

  static const String _chassisAsset =
      'assets/mediums/flat_screen_tv/hdtv_chassis_cutout.png';

  @override
  String get id => 'flat_screen_tv';

  @override
  String get name => 'Flat-Screen TV';

  @override
  String get eraLabel => '2006–2010 HDTV';

  @override
  String get shortDescription =>
      'Glossy black widescreen HDTV cutout with live 1080p interactive OSD.';

  @override
  String get audioCharacterLabel =>
      'Thin flat-panel stereo speakers · Living room';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.desktop_windows;

  @override
  Color get accentColor => const Color(0xFF4BB8FF);

  @override
  DspProfile get defaultDspProfile => DspPresets.flatScreenTv;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _FlatScreenTvStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _FlatScreenTvStage(stage: stage, isLandscape: true);
  }
}

class _FlatScreenTvStage extends StatefulWidget {
  const _FlatScreenTvStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_FlatScreenTvStage> createState() => _FlatScreenTvStageState();
}

class _FlatScreenTvStageState extends State<_FlatScreenTvStage> {
  bool _isTvPowerOn = true;
  String _inputSource = 'HDMI 1 · 1080p';

  void _togglePower() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() => _isTvPowerOn = !_isTvPowerOn);
    if (!_isTvPowerOn && widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else if (_isTvPowerOn && !widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _cycleInput() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _inputSource = switch (_inputSource) {
        'HDMI 1 · 1080p' => 'HDMI 2 · OPTICAL',
        'HDMI 2 · OPTICAL' => 'COMPONENT · HD',
        _ => 'HDMI 1 · 1080p',
      };
    });
  }

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (!_isTvPowerOn) {
      setState(() => _isTvPowerOn = true);
    }
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _adjustVolume(double delta) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    final next = (widget.stage.playback.volume + delta).clamp(0.0, 1.0);
    widget.stage.audioEngine.setVolume(next);
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isLandscape ? 16 : 4,
        vertical: 8,
      ),
      child: Center(
        child: _buildAuthenticHdtv(maxWidth: widget.isLandscape ? 860 : 620),
      ),
    );
  }

  /// Large Solo High-Res Glossy Black HDTV (`hdtv_chassis_cutout.png`, 900x579)
  Widget _buildAuthenticHdtv({required double maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 900.0 / 579.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                // Layer 1 (Back): Live 16:9 HDTV Screen sitting right behind the bezel cutout
                Positioned(
                  left: w * 0.014,
                  top: h * 0.022,
                  width: w * 0.972,
                  height: h * 0.832,
                  child: Container(
                    color: const Color(0xFF04070C),
                    child: _isTvPowerOn
                        ? _buildLiveHdtvScreen()
                        : GestureDetector(
                            onTap: _togglePower,
                            child: const Center(
                              child: Text(
                                'STANDBY · TAP TO POWER ON',
                                style: TextStyle(
                                  color: Color(0xFF56637A),
                                  fontSize: 11,
                                  letterSpacing: 2,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ),
                  ),
                ),

                // Layer 2 (Front): Authentic Punched Glossy HDTV Bezel + Stand Cutout
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Image.asset(
                        FlatScreenTvMedium._chassisAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 900,
                      ),
                    ),
                  ),
                ),

                // Layer 3: Subtle bottom-right power LED
                Positioned(
                  right: w * 0.06,
                  top: h * 0.862,
                  child: IgnorePointer(
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isTvPowerOn
                            ? const Color(0xFF4BB8FF)
                            : const Color(0xFFFF4D4D),
                        boxShadow: [
                          BoxShadow(
                            color:
                                (_isTvPowerOn
                                        ? const Color(0xFF4BB8FF)
                                        : const Color(0xFFFF4D4D))
                                    .withValues(alpha: 0.85),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLiveHdtvScreen() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;
    final totalMs = math.max(1, playback.duration.inMilliseconds);
    const blue = Color(0xFF4BB8FF);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final vx = d.primaryVelocity ?? 0.0;
        if (vx < -140) {
          widget.stage.tactile.trigger(TactileEvent.click);
          unawaited(widget.stage.audioHandler.skipToNext());
        } else if (vx > 140) {
          widget.stage.tactile.trigger(TactileEvent.click);
          unawaited(widget.stage.audioHandler.skipToPrevious());
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: 0.30,
            child: TrackArtworkImage(
              track: track,
              fallbackIcon: Icons.desktop_windows,
              fallbackAccent: blue,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF06101E).withValues(alpha: 0.60),
                  const Color(0xFF03060B).withValues(alpha: 0.88),
                ],
              ),
            ),
          ),

          // Live Sinusoidal Audio Wave Visualizer
          RepaintBoundary(
            child: ValueListenableBuilder(
              valueListenable: widget.stage.meterListenable,
              builder: (context, meter, _) {
                return CustomPaint(
                  painter: _FlatTvWaveVisualizerPainter(
                    level: isPlaying ? meter.leftLevel : 0.04,
                    rightLevel: isPlaying ? meter.rightLevel : 0.04,
                    isPlaying: isPlaying,
                  ),
                );
              },
            ),
          ),

          // Top 2008 HDTV OSD Strip
          Positioned(
            top: 8,
            left: 10,
            right: 10,
            child: Row(
              children: [
                GestureDetector(
                  onTap: _cycleInput,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A192A).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: blue.withValues(alpha: 0.65)),
                    ),
                    child: Text(
                      _inputSource,
                      style: const TextStyle(
                        color: Color(0xFF8CD5FF),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'VOL ${(playback.volume * 100).round()}% · ${isPlaying ? '▶' : '❚❚'}',
                  style: const TextStyle(
                    color: blue,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          // Center Media Presentation
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 30, 14, 52),
            child: Row(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: TrackArtworkImage(
                      track: track,
                      fallbackIcon: Icons.music_note,
                      fallbackAccent: blue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track?.title ?? 'Select a Song',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        track?.artist ?? 'Mixtape HD Audio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF9AC8E8),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // In-Screen 2008 HDTV Direct OSD Transport Dock + Progress Bar
          Positioned(
            left: 10,
            right: 10,
            bottom: 6,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 26,
                  child: Row(
                    children: [
                      Expanded(
                        child: HardwareKeyCue(
                          icon: Icons.skip_previous_rounded,
                          accent: blue,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(
                              widget.stage.audioHandler.skipToPrevious(),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 2,
                        child: HardwareKeyCue(
                          icon: isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          label: isPlaying ? 'PAUSE' : 'PLAY',
                          accent: blue,
                          active: isPlaying,
                          onTap: _togglePlayPause,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HardwareKeyCue(
                          icon: Icons.skip_next_rounded,
                          accent: blue,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(widget.stage.audioHandler.skipToNext());
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HardwareKeyCue(
                          label: 'V-',
                          accent: blue,
                          onTap: () => _adjustVolume(-0.10),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HardwareKeyCue(
                          label: 'V+',
                          accent: blue,
                          onTap: () => _adjustVolume(0.10),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: HardwareKeyCue(
                          icon: Icons.power_settings_new_rounded,
                          accent: blue,
                          active: _isTvPowerOn,
                          onTap: _togglePower,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<Duration>(
                  valueListenable: widget.stage.positionListenable,
                  builder: (context, pos, _) {
                    final liveProgress = (pos.inMilliseconds / totalMs).clamp(
                      0.0,
                      1.0,
                    );
                    return Row(
                      children: [
                        Text(
                          _fmtDuration(pos),
                          style: const TextStyle(
                            color: Color(0xFF8CD5FF),
                            fontSize: 8,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: liveProgress,
                              minHeight: 3,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                blue,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _fmtDuration(playback.duration),
                          style: const TextStyle(
                            color: Color(0xFF8CD5FF),
                            fontSize: 8,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlatTvWaveVisualizerPainter extends CustomPainter {
  const _FlatTvWaveVisualizerPainter({
    required this.level,
    required this.rightLevel,
    required this.isPlaying,
  });

  final double level;
  final double rightLevel;
  final bool isPlaying;

  static final Paint _wavePaint = Paint()
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.42)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _glowPaint = Paint()
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.14)
    ..strokeWidth = 6.0
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPlaying) return;

    final centerY = size.height * 0.66;
    final path = Path();
    const points = 32;
    final dx = size.width / points;
    final phase = DateTime.now().millisecondsSinceEpoch / 120.0;

    for (var i = 0; i <= points; i++) {
      final x = i * dx;
      final harmonic = math.sin((i / points) * math.pi * 4 + phase);
      final amp = ((level + rightLevel) * 0.5) * 24.0;
      final y = centerY + (harmonic * amp);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, _glowPaint);
    canvas.drawPath(path, _wavePaint);
  }

  @override
  bool shouldRepaint(covariant _FlatTvWaveVisualizerPainter oldDelegate) {
    return oldDelegate.level != level ||
        oldDelegate.rightLevel != rightLevel ||
        oldDelegate.isPlaying != isPlaying;
  }
}
