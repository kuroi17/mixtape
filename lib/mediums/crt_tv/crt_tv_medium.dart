import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 6: 1990s Color CRT Television.
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `crt_chassis_cutout.png` (front-facing 1990s charcoal Trinitron CRT TV cutout)
/// - `crt_remote_cutout.png` (authentic 1990s vertical black IR remote cutout)
/// - Live 4:3 CRT screen mounted cleanly inside the glass aperture with phosphor
///   oscilloscope (`ValueListenableBuilder` + `RepaintBoundary`), scanlines, and beam collapse
/// - Direct invisible tactile hitboxes over the real photographed remote buttons
class CrtTvMedium extends MediumDefinition {
  const CrtTvMedium();

  static const String _chassisAsset =
      'assets/mediums/crt_tv/crt_chassis_cutout.png';
  static const String _remoteAsset =
      'assets/mediums/crt_tv/crt_remote_cutout.png';

  @override
  String get id => 'crt_tv';

  @override
  String get name => 'CRT TV';

  @override
  String get eraLabel => '1990s Tube';

  @override
  String get shortDescription =>
      'Authentic 1990s charcoal CRT set with phosphor scope & real IR remote.';

  @override
  String get audioCharacterLabel => 'Hollow TV box cabinet · Midrange focus';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.tv;

  @override
  Color get accentColor => const Color(0xFF6B8AFF);

  @override
  DspProfile get defaultDspProfile => DspPresets.crtTv;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _CrtTvStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _CrtTvStage(stage: stage, isLandscape: true);
  }
}

class _CrtTvStage extends StatefulWidget {
  const _CrtTvStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_CrtTvStage> createState() => _CrtTvStageState();
}

class _CrtTvStageState extends State<_CrtTvStage>
    with SingleTickerProviderStateMixin {
  bool _isTvPowerOn = true;
  int _currentChannel = 3;
  bool _showOsd = true;
  late final AnimationController _collapseAnim;

  @override
  void initState() {
    super.initState();
    _collapseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _collapseAnim.dispose();
    super.dispose();
  }

  void _togglePower() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (_isTvPowerOn) {
      unawaited(
        _collapseAnim.reverse().then((_) {
          if (mounted) setState(() => _isTvPowerOn = false);
        }),
      );
      if (widget.stage.playback.isPlaying) {
        unawaited(widget.stage.audioHandler.pause());
      }
    } else {
      setState(() => _isTvPowerOn = true);
      unawaited(_collapseAnim.forward());
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _changeChannel(int delta) {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _currentChannel = ((_currentChannel + delta - 1) % 99 + 99) % 99 + 1;
    });
    if (delta > 0) {
      unawaited(widget.stage.audioHandler.skipToNext());
    } else {
      unawaited(widget.stage.audioHandler.skipToPrevious());
    }
  }

  void _adjustVolume(double delta) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    final next = (widget.stage.playback.volume + delta).clamp(0.0, 1.0);
    widget.stage.audioEngine.setVolume(next);
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            flex: 7,
            child: Center(child: _buildAuthenticCrtChassis()),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 3,
            child: Center(child: _buildAuthenticRemote(maxHeight: 340)),
          ),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    final track = widget.stage.playback.currentTrack;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top: Real 1990s CRT TV Cutout with Live Embedded Picture Tube
          Expanded(
            flex: 6,
            child: Center(child: _buildAuthenticCrtChassis()),
          ),
          const SizedBox(height: 10),
          // Bottom: Authentic Cutout IR Remote alongside live CRT Channel Card
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  flex: 5,
                  child: Center(child: _buildAuthenticRemote(maxHeight: 260)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131720),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF2B3345)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CH ${_currentChannel.toString().padLeft(2, '0')} · VIDEO 1',
                          style: const TextStyle(
                            color: Color(0xFF38FF68),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          track?.title ?? 'No Signal',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track?.artist ?? 'Tap INPUT on remote for library',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF94A0B8),
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Tap remote buttons directly:\nPOWER · PLAY · PAUSE · PREV/NEXT · VOL/CH',
                          style: TextStyle(
                            color: Color(0xFF6B778F),
                            fontSize: 10,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Authentic 1990s Charcoal CRT Television (`crt_chassis_cutout.png`, 494x463)
  /// with live picture tube precisely fitted inside the recessed 4:3 glass aperture.
  Widget _buildAuthenticCrtChassis() {
    return AspectRatio(
      aspectRatio: 494.0 / 463.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            children: [
              // Layer 1: Authentic Pinterest 1990s CRT TV Cutout
              Positioned.fill(
                child: RepaintBoundary(
                  child: Image.asset(
                    CrtTvMedium._chassisAsset,
                    fit: BoxFit.fill,
                    cacheWidth: 720,
                  ),
                ),
              ),

              // Layer 2: Live 4:3 CRT Picture Tube fitted inside the real glass aperture
              Positioned(
                left: w * 0.082,
                top: h * 0.082,
                width: w * 0.838,
                height: h * 0.662,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    color: const Color(0xFF06080A),
                    child: AnimatedBuilder(
                      animation: _collapseAnim,
                      builder: (context, child) {
                        final v = _collapseAnim.value;
                        if (v <= 0.01) return const SizedBox.shrink();
                        final scaleY = v < 0.4 ? 0.025 : (v - 0.4) / 0.6;
                        final scaleX = v < 0.4 ? v / 0.4 : 1.0;
                        return Transform.scale(
                          scaleX: scaleX,
                          scaleY: scaleY,
                          child: child,
                        );
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildCrtScreenContent(),
                          const IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _CrtScanlinesPainter(),
                              ),
                            ),
                          ),
                          // Subtle curved CRT glass reflection
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.10),
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.35),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Layer 3: Real Front Power Button Hitbox on bottom bezel
              Positioned(
                left: w * 0.60,
                top: h * 0.88,
                width: w * 0.12,
                height: h * 0.10,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePower,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCrtScreenContent() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;

    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: 0.42,
          child: TrackArtworkImage(
            track: track,
            fallbackIcon: Icons.tv,
            fallbackAccent: const Color(0xFF6B8AFF),
          ),
        ),
        // Scoped live green phosphor oscilloscope (never rebuilds chassis!)
        RepaintBoundary(
          child: ValueListenableBuilder(
            valueListenable: widget.stage.meterListenable,
            builder: (context, meter, _) {
              return CustomPaint(
                painter: _CrtOscilloscopePainter(
                  meterLevel: isPlaying ? meter.leftLevel : 0.04,
                  isPlaying: isPlaying,
                ),
              );
            },
          ),
        ),
        if (_showOsd) ...[
          Positioned(
            top: 8,
            left: 10,
            child: Text(
              'CH ${_currentChannel.toString().padLeft(2, '0')} · STEREO',
              style: const TextStyle(
                color: Color(0xFF38FF68),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 10,
            child: Text(
              isPlaying ? 'PLAY ▶' : 'PAUSE ❚❚',
              style: const TextStyle(
                color: Color(0xFF38FF68),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: Colors.black.withValues(alpha: 0.62),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      track?.title ?? 'NO SIGNAL · INSERT TRACK',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF55FF80),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'VOL ${(playback.volume * 100).round()}',
                    style: const TextStyle(
                      color: Color(0xFF38FF68),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Authentic 1990s Black IR Remote Cutout (`crt_remote_cutout.png`, 167x680)
  /// with direct interactive touch hitboxes mapped onto its real printed buttons.
  Widget _buildAuthenticRemote({required double maxHeight}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: AspectRatio(
        aspectRatio: 167.0 / 680.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: Image.asset(
                      CrtTvMedium._remoteAsset,
                      fit: BoxFit.fill,
                      cacheWidth: 260,
                    ),
                  ),
                ),

                // Top-left INPUT -> Open Library
                Positioned(
                  left: w * 0.06,
                  top: h * 0.015,
                  width: w * 0.36,
                  height: h * 0.065,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      widget.stage.openLibrary();
                    },
                  ),
                ),

                // Top-right green POWER -> Toggle CRT Beam Power
                Positioned(
                  left: w * 0.54,
                  top: h * 0.015,
                  width: w * 0.40,
                  height: h * 0.065,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePower,
                  ),
                ),

                // Transport row 1: PREV | PAUSE | STOP | NEXT
                Positioned(
                  left: w * 0.04,
                  top: h * 0.13,
                  width: w * 0.92,
                  height: h * 0.055,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _changeChannel(-1),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(widget.stage.audioHandler.pause());
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(
                              TactileEvent.heavySwitch,
                            );
                            unawaited(widget.stage.audioHandler.stop());
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _changeChannel(1),
                        ),
                      ),
                    ],
                  ),
                ),

                // Transport row 2: PLAY button (center)
                Positioned(
                  left: w * 0.25,
                  top: h * 0.19,
                  width: w * 0.50,
                  height: h * 0.055,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.heavySwitch);
                      unawaited(widget.stage.audioHandler.play());
                    },
                  ),
                ),

                // Center D-Pad / DISPLAY -> Toggle OSD / Play-Pause
                Positioned(
                  left: w * 0.22,
                  top: h * 0.34,
                  width: w * 0.56,
                  height: h * 0.14,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      setState(() => _showOsd = !_showOsd);
                    },
                  ),
                ),

                // Bottom VOL +/- Rocker (left)
                Positioned(
                  left: w * 0.20,
                  top: h * 0.72,
                  width: w * 0.25,
                  height: h * 0.11,
                  child: Column(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _adjustVolume(0.1),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _adjustVolume(-0.1),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom CH +/- Rocker (right)
                Positioned(
                  left: w * 0.54,
                  top: h * 0.72,
                  width: w * 0.25,
                  height: h * 0.11,
                  child: Column(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _changeChannel(1),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _changeChannel(-1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CrtScanlinesPainter extends CustomPainter {
  const _CrtScanlinesPainter();

  static final Paint _linePaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.26)
    ..strokeWidth = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (double y = 0; y < size.height; y += 3.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrtOscilloscopePainter extends CustomPainter {
  const _CrtOscilloscopePainter({
    required this.meterLevel,
    required this.isPlaying,
  });

  final double meterLevel;
  final bool isPlaying;

  static final Paint _scopePaint = Paint()
    ..color = const Color(0xFF38FF68).withValues(alpha: 0.82)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final midY = size.height / 2;
    path.moveTo(0, midY);

    const points = 64;
    final phase = DateTime.now().millisecondsSinceEpoch / 55.0;
    for (int i = 0; i < points; i++) {
      final x = (i / (points - 1)) * size.width;
      final wave = isPlaying
          ? math.sin(i * 0.35 + phase) * meterLevel * size.height * 0.32
          : 0.0;
      path.lineTo(x, midY + wave);
    }

    canvas.drawPath(path, _scopePaint);
  }

  @override
  bool shouldRepaint(covariant _CrtOscilloscopePainter oldDelegate) =>
      oldDelegate.meterLevel != meterLevel || oldDelegate.isPlaying != isPlaying;
}
