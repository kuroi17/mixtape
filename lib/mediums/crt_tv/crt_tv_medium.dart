import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_key_cue.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 6: 1990s Color CRT Television.
///
/// Solo Hero Authentic Hardware (zero redundant IR remote panel):
/// - Full-width 1990s charcoal CRT TV (`crt_chassis_cutout.png`) filling the stage
/// - Live 4:3 CRT picture tube (tap = Play/Pause, swipe = Change Channel)
/// - Clearly emphasized tactile front-bezel keys right on the TV chin
///   (`CH-`, `PLAY`, `CH+`, `VOL-`, `VOL+`, `PWR`)
class CrtTvMedium extends MediumDefinition {
  const CrtTvMedium();

  static const String _chassisAsset =
      'assets/mediums/crt_tv/crt_chassis_cutout.png';

  @override
  String get id => 'crt_tv';

  @override
  String get name => 'CRT TV';

  @override
  String get eraLabel => '1990s Tube';

  @override
  String get shortDescription =>
      'Authentic 1990s charcoal CRT set with phosphor scope & direct bezel controls.';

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

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (!_isTvPowerOn) {
      _togglePower();
      return;
    }
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _changeChannel(int delta) {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _currentChannel = ((_currentChannel + delta - 1) % 99 + 99) % 99 + 1;
      _showOsd = true;
    });
    if (delta > 0) {
      unawaited(widget.stage.audioHandler.skipToNext());
    } else {
      unawaited(widget.stage.audioHandler.skipToPrevious());
    }
  }

  void _adjustVolume(double delta) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    setState(() => _showOsd = true);
    final next = (widget.stage.playback.volume + delta).clamp(0.0, 1.0);
    widget.stage.audioEngine.setVolume(next);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isLandscape ? 16 : 4,
        vertical: 8,
      ),
      child: Center(child: _buildAuthenticCrtChassis()),
    );
  }

  /// Large Solo 1990s Charcoal CRT Television (`crt_chassis_cutout.png`, 494x463)
  /// with direct tactile front-chin controls (no separate remote needed).
  Widget _buildAuthenticCrtChassis() {
    final isPlaying = widget.stage.playback.isPlaying;
    const phosphor = Color(0xFF38FF68);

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
                    cacheWidth: 800,
                  ),
                ),
              ),

              // Layer 2: Live 4:3 CRT Picture Tube (tap = Play/Pause, swipe = Channel)
              Positioned(
                left: w * 0.082,
                top: h * 0.082,
                width: w * 0.838,
                height: h * 0.662,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: GestureDetector(
                    onTap: _togglePlayPause,
                    onHorizontalDragEnd: (d) {
                      final vx = d.primaryVelocity ?? 0.0;
                      if (vx < -140) {
                        _changeChannel(1);
                      } else if (vx > 140) {
                        _changeChannel(-1);
                      }
                    },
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
              ),

              // Layer 3: Direct Emphasized Front-Chin Bezel Buttons on the Real TV Chassis
              Positioned(
                left: w * 0.10,
                right: w * 0.10,
                top: h * 0.855,
                height: h * 0.105,
                child: Row(
                  children: [
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'CH-',
                        accent: phosphor,
                        onTap: () => _changeChannel(-1),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: HardwareKeyCue(
                        icon: isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        label: isPlaying ? 'PAUSE' : 'PLAY',
                        accent: phosphor,
                        active: isPlaying,
                        onTap: _togglePlayPause,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'CH+',
                        accent: phosphor,
                        onTap: () => _changeChannel(1),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'V-',
                        accent: phosphor,
                        onTap: () => _adjustVolume(-0.10),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'V+',
                        accent: phosphor,
                        onTap: () => _adjustVolume(0.10),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: HardwareKeyCue(
                        icon: Icons.power_settings_new_rounded,
                        accent: _isTvPowerOn
                            ? phosphor
                            : const Color(0xFFFF4B4B),
                        active: _isTvPowerOn,
                        onTap: _togglePower,
                      ),
                    ),
                  ],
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
    final volBars = (playback.volume * 12).round().clamp(0, 12);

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
              'CH ${_currentChannel.toString().padLeft(2, '0')} · VIDEO 1',
              style: const TextStyle(
                color: Color(0xFF38FF68),
                fontSize: 10.5,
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
                fontSize: 10.5,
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              color: Colors.black.withValues(alpha: 0.66),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          track?.title ?? 'NO SIGNAL · OPEN LIBRARY',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF55FF80),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'VOL ${(playback.volume * 100).round()}',
                        style: const TextStyle(
                          color: Color(0xFF38FF68),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          track?.artist ?? 'Stereo Tube Audio',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF9BFFB4),
                            fontSize: 9,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${'▮' * volBars}${'▯' * (12 - volBars)}',
                        style: const TextStyle(
                          color: Color(0xFF38FF68),
                          fontSize: 8.5,
                          letterSpacing: 0.5,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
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
    ..color = const Color(0xFF38FF68).withValues(alpha: 0.85)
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
          ? math.sin(i * 0.35 + phase) * meterLevel * size.height * 0.34
          : 0.0;
      path.lineTo(x, midY + wave);
    }

    canvas.drawPath(path, _scopePaint);
  }

  @override
  bool shouldRepaint(covariant _CrtOscilloscopePainter oldDelegate) =>
      oldDelegate.meterLevel != meterLevel || oldDelegate.isPlaying != isPlaying;
}
