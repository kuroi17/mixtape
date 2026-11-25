import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 1 Medium 2: Vinyl Turntable (Analog Hi-Fi).
///
/// Built from real top-down turntable plates (`plinth_wood.jpg`,
/// `plinth_silver.png`, `vinyl_disc.png`, `tonearm_wood.png`,
/// `tonearm_silver.png`) with true platter inertia physics, gimbal-pivoted
/// articulated tonearm, dynamic album-art center record label, 33/45 RPM
/// selector, ±8% pitch fader, and real-time Bus 2 vinyl crackle control.
class VinylPlayerMedium extends MediumDefinition {
  const VinylPlayerMedium();

  static const String _plinthWood =
      'assets/mediums/vinyl_player/plinth_wood.jpg';
  static const String _plinthSilver =
      'assets/mediums/vinyl_player/plinth_silver.png';
  static const String _vinylDisc = 'assets/mediums/vinyl_player/vinyl_disc.png';
  static const String _tonearmWood =
      'assets/mediums/vinyl_player/tonearm_wood.png';
  static const String _tonearmSilver =
      'assets/mediums/vinyl_player/tonearm_silver.png';

  @override
  String get id => 'vinyl_player';

  @override
  String get name => 'Vinyl Turntable';

  @override
  String get eraLabel => 'Analog Hi-Fi';

  @override
  String get shortDescription =>
      'Walnut & silver studio turntable with inertia platter and articulated tonearm.';

  @override
  String get audioCharacterLabel => 'Warm analog low-mid · Gentle crackle';

  @override
  MediumWave get wave => MediumWave.wave1;

  @override
  IconData get icon => Icons.album;

  @override
  Color get accentColor => const Color(0xFFE08A3C);

  @override
  DspProfile get defaultDspProfile => DspPresets.vinyl;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _VinylTurntableStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _VinylTurntableStage(stage: stage, isLandscape: true);
  }
}

enum _TurntableFinish { walnut, silver }

class _VinylTurntableStage extends StatefulWidget {
  const _VinylTurntableStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_VinylTurntableStage> createState() => _VinylTurntableStageState();
}

class _VinylTurntableStageState extends State<_VinylTurntableStage>
    with TickerProviderStateMixin {
  late final Ticker _platterTicker;
  late final AnimationController _armEngageController;

  Duration _lastTick = Duration.zero;
  final ValueNotifier<double> _platterAngle = ValueNotifier<double>(0.0);
  double _angularVelocity = 0.0; // rad/s

  _TurntableFinish _finish = _TurntableFinish.walnut;
  bool _rpm45 = false;
  double _pitchPercent = 0.0; // -8.0 .. +8.0
  double _crackleLevel = DspPresets.vinyl.ambientVolume;
  bool _passedCenterPitch = false;

  @override
  void initState() {
    super.initState();
    _crackleLevel = widget.stage.dsp.profile.ambientVolume;
    _armEngageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.stage.playback.isPlaying ? 1.0 : 0.0,
    );
    _platterTicker = createTicker(_onPlatterTick)..start();
  }

  @override
  void didUpdateWidget(covariant _VinylTurntableStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isPlaying = widget.stage.playback.isPlaying;
    if (isPlaying && !oldWidget.stage.playback.isPlaying) {
      unawaited(_armEngageController.forward());
    } else if (!isPlaying && oldWidget.stage.playback.isPlaying) {
      unawaited(_armEngageController.reverse());
    }
  }

  @override
  void dispose() {
    if (_rpm45 || _pitchPercent != 0.0) {
      widget.stage.audioEngine.setPlaybackSpeed(1.0);
    }
    _platterTicker.dispose();
    _platterAngle.dispose();
    _armEngageController.dispose();
    super.dispose();
  }

  void _onPlatterTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    // 33.33 RPM = 3.49 rad/s; 45 RPM = 4.71 rad/s (scaled by pitch slider)
    final baseRadPerSec = _rpm45 ? 4.712 : 3.490;
    final targetVel = widget.stage.playback.isPlaying
        ? baseRadPerSec * (1.0 + _pitchPercent / 100.0)
        : 0.0;

    // Smooth platter motor acceleration & realistic coast-to-stop inertia
    final responseRate = widget.stage.playback.isPlaying ? 5.2 : 3.2;
    final nextVel =
        _angularVelocity + (targetVel - _angularVelocity) * math.min(1.0, dt * responseRate);

    if (nextVel.abs() < 0.004 && targetVel == 0.0) {
      _angularVelocity = 0.0;
      return;
    }

    _angularVelocity = nextVel;
    _platterAngle.value =
        (_platterAngle.value + _angularVelocity * dt) % (math.pi * 2);
  }

  void _applyPlaybackSpeed() {
    // 33 RPM = 1.0x nominal; 45 RPM = 1.15x playful high-speed spin + ±8% pitch
    final rpmFactor = _rpm45 ? 1.15 : 1.0;
    final speed = (rpmFactor * (1.0 + _pitchPercent / 100.0)).clamp(0.75, 1.35);
    widget.stage.audioEngine.setPlaybackSpeed(speed);
  }

  void _toggleNeedlePlayPause() {
    if (widget.stage.playback.isPlaying) {
      widget.stage.tactile.trigger(TactileEvent.heavySwitch);
      unawaited(widget.stage.audioHandler.pause());
    } else {
      widget.stage.tactile.trigger(TactileEvent.needleDrop);
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _setRpm(bool is45) {
    if (_rpm45 == is45) return;
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _rpm45 = is45);
    _applyPlaybackSpeed();
  }

  void _setPitch(double pct) {
    final snapped = pct.abs() < 0.45 ? 0.0 : pct;
    if (snapped == 0.0 && !_passedCenterPitch) {
      _passedCenterPitch = true;
      widget.stage.tactile.trigger(TactileEvent.dialDetent);
    } else if (snapped != 0.0) {
      _passedCenterPitch = false;
    }
    setState(() => _pitchPercent = snapped);
    _applyPlaybackSpeed();
  }

  void _setCrackle(double value) {
    setState(() => _crackleLevel = value);
    widget.stage.audioEngine.updateLiveDsp(
      (current) => current.copyWith(
        ambientTexture: AmbientTextureId.vinylCrackle,
        ambientVolume: value,
      ),
    );
  }

  void _toggleFinish() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _finish = _finish == _TurntableFinish.walnut
          ? _TurntableFinish.silver
          : _TurntableFinish.walnut;
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape
        ? _buildLandscape(context)
        : _buildPortrait(context);
  }

  Widget _buildPortrait(BuildContext context) {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final totalMs = math.max(1, playback.duration.inMilliseconds);
    final progress = (playback.position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        children: [
          // Top centerpiece: Authentic Turntable Deck
          Expanded(
            flex: 11,
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Turntable deck ratio ~1.12 wide for portrait plinth framing
                  final maxW = constraints.maxWidth;
                  final maxH = constraints.maxHeight;
                  final deckW = math.min(maxW, maxH * 1.15);
                  final deckH = math.min(maxH, deckW / 1.08);

                  return _TurntablePlinthDeck(
                    width: deckW,
                    height: deckH,
                    finish: _finish,
                    platterAngle: _platterAngle,
                    armAnimation: _armEngageController,
                    trackProgress: progress,
                    track: track,
                    isPlaying: playback.isPlaying,
                    rpm45: _rpm45,
                    pitchPercent: _pitchPercent,
                    showSidePitchSlider: false,
                    onTogglePlay: _toggleNeedlePlayPause,
                    onSelect33: () => _setRpm(false),
                    onSelect45: () => _setRpm(true),
                    onPitchChanged: _setPitch,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Bottom: Tactile Record Sleeve & Analog Controls Strip
          _VinylSleeveStrip(
            stage: widget.stage,
            finish: _finish,
            crackleLevel: _crackleLevel,
            pitchPercent: _pitchPercent,
            onToggleFinish: _toggleFinish,
            onCrackleChanged: _setCrackle,
            onPitchChanged: _setPitch,
          ),
        ],
      ),
    );
  }

  Widget _buildLandscape(BuildContext context) {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final totalMs = math.max(1, playback.duration.inMilliseconds);
    final progress = (playback.position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        children: [
          // Wide studio turntable deck (platter left + tonearm & pitch fader right)
          Expanded(
            flex: 7,
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = constraints.maxWidth;
                  final maxH = constraints.maxHeight;
                  final deckW = math.min(maxW, maxH * 1.38);
                  final deckH = math.min(maxH, deckW / 1.32);

                  return _TurntablePlinthDeck(
                    width: deckW,
                    height: deckH,
                    finish: _finish,
                    platterAngle: _platterAngle,
                    armAnimation: _armEngageController,
                    trackProgress: progress,
                    track: track,
                    isPlaying: playback.isPlaying,
                    rpm45: _rpm45,
                    pitchPercent: _pitchPercent,
                    showSidePitchSlider: true,
                    onTogglePlay: _toggleNeedlePlayPause,
                    onSelect33: () => _setRpm(false),
                    onSelect45: () => _setRpm(true),
                    onPitchChanged: _setPitch,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Right side: Record Jacket Sleeve + Crackle & Finish controls
          Expanded(
            flex: 3,
            child: _VinylLandscapeSidePanel(
              stage: widget.stage,
              finish: _finish,
              crackleLevel: _crackleLevel,
              onToggleFinish: _toggleFinish,
              onCrackleChanged: _setCrackle,
            ),
          ),
        ],
      ),
    );
  }
}

class _TurntablePlinthDeck extends StatelessWidget {
  const _TurntablePlinthDeck({
    required this.width,
    required this.height,
    required this.finish,
    required this.platterAngle,
    required this.armAnimation,
    required this.trackProgress,
    required this.track,
    required this.isPlaying,
    required this.rpm45,
    required this.pitchPercent,
    required this.showSidePitchSlider,
    required this.onTogglePlay,
    required this.onSelect33,
    required this.onSelect45,
    required this.onPitchChanged,
  });

  final double width;
  final double height;
  final _TurntableFinish finish;
  final ValueListenable<double> platterAngle;
  final Animation<double> armAnimation;
  final double trackProgress;
  final dynamic track;
  final bool isPlaying;
  final bool rpm45;
  final double pitchPercent;
  final bool showSidePitchSlider;
  final VoidCallback onTogglePlay;
  final VoidCallback onSelect33;
  final VoidCallback onSelect45;
  final ValueChanged<double> onPitchChanged;

  @override
  Widget build(BuildContext context) {
    final isWalnut = finish == _TurntableFinish.walnut;
    final platterSize = math.min(height * 0.84, width * 0.67);
    final platterLeft = width * 0.048;
    final platterTop = (height - platterSize) / 2;

    // Tonearm height matches platter span; pivots around exact measured gimbal center
    final armHeight = height * 0.78;
    final armWidth = armHeight * (290.0 / 388.0);
    final armRight = showSidePitchSlider ? width * 0.13 : width * 0.03;
    final armTop = height * 0.06;

    // Measured gimbal pivot Alignment on tonearm_wood.png / tonearm_silver.png
    final pivotAlignment = isWalnut
        ? const Alignment(-0.003, -0.510)
        : const Alignment(0.0, -0.546);

    // Groove tracking angle: outer rim ~0.34 rad -> inner runout ~0.55 rad
    final targetGrooveAngle = 0.34 + (trackProgress * 0.21);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            // 1. Real Wood or Brushed Silver Turntable Plinth
            Positioned.fill(
              child: Image.asset(
                isWalnut
                    ? VinylPlayerMedium._plinthWood
                    : VinylPlayerMedium._plinthSilver,
                fit: BoxFit.cover,
              ),
            ),

            // Subtle plinth edge bevel vignette
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isWalnut
                          ? Colors.black.withValues(alpha: 0.35)
                          : Colors.white.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            // 2. Machined Strobe Platter Rim + Spinning Vinyl Disc + Dynamic Center Label
            Positioned(
              left: platterLeft,
              top: platterTop,
              width: platterSize,
              height: platterSize,
              child: GestureDetector(
                onTap: onTogglePlay,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Metallic platter base & strobe dots
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF14161A),
                        border: Border.all(
                          color: isWalnut
                              ? const Color(0xFF2B2724)
                              : const Color(0xFF77808A),
                          width: 3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.52),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                    ),
                    // Rotating strobe rim dots + real vinyl disc + album art label
                    RepaintBoundary(
                      child: ValueListenableBuilder<double>(
                        valueListenable: platterAngle,
                        builder: (context, angle, discChild) {
                          return Transform.rotate(
                            angle: angle,
                            child: discChild,
                          );
                        },
                        child: SizedBox(
                          width: platterSize * 0.96,
                          height: platterSize * 0.96,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (!isWalnut)
                                CustomPaint(
                                  size: Size.square(platterSize * 0.96),
                                  painter: const _StrobeDotsPainter(),
                                ),
                              Padding(
                                padding: EdgeInsets.all(isWalnut ? 2 : 5),
                                child: Image.asset(
                                  VinylPlayerMedium._vinylDisc,
                                  fit: BoxFit.contain,
                                  cacheWidth: 512,
                                ),
                              ),
                            // Center record label mapped cleanly to 34.6% of disc diameter
                            SizedBox(
                              width: platterSize * 0.325,
                              height: platterSize * 0.325,
                              child: ClipOval(
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    TrackArtworkImage(
                                      track: track,
                                      fallbackIcon: Icons.album,
                                      fallbackAccent: const Color(0xFFE08A3C),
                                    ),
                                    // Subtle vinyl paper ring border
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.black.withValues(
                                            alpha: 0.38,
                                          ),
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Stationary metallic center spindle pin
                    Container(
                      width: platterSize * 0.042,
                      height: platterSize * 0.042,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          center: Alignment(-0.3, -0.3),
                          colors: [
                            Color(0xFFFFFFFF),
                            Color(0xFFB3BCC6),
                            Color(0xFF474E56),
                          ],
                        ),
                        border: Border.all(color: Colors.black54, width: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. Hardware Start/Stop + 33/45 Controls (bottom-left of plinth)
            Positioned(
              left: 10,
              bottom: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MachinedDeckButton(
                    label: isPlaying ? 'STOP' : 'START',
                    active: isPlaying,
                    ledColor: const Color(0xFF39E87A),
                    darkStyle: isWalnut,
                    onTap: onTogglePlay,
                  ),
                  const SizedBox(width: 6),
                  _MachinedDeckButton(
                    label: '33',
                    active: !rpm45,
                    ledColor: const Color(0xFFFFA53B),
                    darkStyle: isWalnut,
                    compact: true,
                    onTap: onSelect33,
                  ),
                  const SizedBox(width: 4),
                  _MachinedDeckButton(
                    label: '45',
                    active: rpm45,
                    ledColor: const Color(0xFFFFA53B),
                    darkStyle: isWalnut,
                    compact: true,
                    onTap: onSelect45,
                  ),
                ],
              ),
            ),

            // Warm Amber Strobe Pilot Lamp (top-left)
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isPlaying
                      ? const Color(0xFFFF6D2E)
                      : const Color(0xFF4B372C),
                  border: Border.all(color: Colors.black54),
                  boxShadow: isPlaying
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFF6D2E).withValues(alpha: 0.85),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              ),
            ),

            // 4. Optional Studio Vertical Pitch Fader (Landscape right edge)
            if (showSidePitchSlider)
              Positioned(
                right: 10,
                top: height * 0.24,
                bottom: 16,
                width: 40,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: isWalnut ? 0.34 : 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${pitchPercent >= 0 ? '+' : ''}${pitchPercent.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          color: isWalnut
                              ? const Color(0xFFF5DFC5)
                              : const Color(0xFF1F2833),
                        ),
                      ),
                      Expanded(
                        child: RotatedBox(
                          quarterTurns: 3,
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 7,
                              ),
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: Slider(
                              value: pitchPercent,
                              min: -8.0,
                              max: 8.0,
                              activeColor: const Color(0xFFE08A3C),
                              inactiveColor: Colors.black38,
                              onChanged: onPitchChanged,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        'PITCH',
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: isWalnut
                              ? const Color(0xFFDDC5A8)
                              : const Color(0xFF394452),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 5. Real Articulated Tonearm pivoting around its exact gimbal center!
            Positioned(
              right: armRight,
              top: armTop,
              width: armWidth,
              height: armHeight,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: onTogglePlay,
                child: AnimatedBuilder(
                  animation: armAnimation,
                  builder: (context, child) {
                    final eased = Curves.easeInOutCubic.transform(
                      armAnimation.value,
                    );
                    final angle = eased * targetGrooveAngle;
                    return Transform.rotate(
                      alignment: pivotAlignment,
                      angle: angle,
                      child: child,
                    );
                  },
                  child: Image.asset(
                    isWalnut
                        ? VinylPlayerMedium._tonearmWood
                        : VinylPlayerMedium._tonearmSilver,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StrobeDotsPainter extends CustomPainter {
  const _StrobeDotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2.5;
    final paint = Paint()..color = const Color(0xFFD5DCE4);
    const count = 48;
    for (var i = 0; i < count; i++) {
      final a = (i / count) * math.pi * 2;
      final p = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      canvas.drawCircle(p, 1.35, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MachinedDeckButton extends StatelessWidget {
  const _MachinedDeckButton({
    required this.label,
    required this.active,
    required this.ledColor,
    required this.darkStyle,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool active;
  final Color ledColor;
  final bool darkStyle;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 11,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: darkStyle
                ? const [Color(0xFF34302C), Color(0xFF1A1715)]
                : const [Color(0xFFF3F6FA), Color(0xFFC5CED9)],
          ),
          border: Border.all(
            color: active
                ? ledColor.withValues(alpha: 0.85)
                : Colors.black.withValues(alpha: 0.45),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? ledColor : Colors.black38,
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: ledColor.withValues(alpha: 0.75),
                          blurRadius: 5,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: darkStyle
                    ? const Color(0xFFF4EDE4)
                    : const Color(0xFF1B232D),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VinylSleeveStrip extends StatelessWidget {
  const _VinylSleeveStrip({
    required this.stage,
    required this.finish,
    required this.crackleLevel,
    required this.pitchPercent,
    required this.onToggleFinish,
    required this.onCrackleChanged,
    required this.onPitchChanged,
  });

  final MediumStageContext stage;
  final _TurntableFinish finish;
  final double crackleLevel;
  final double pitchPercent;
  final VoidCallback onToggleFinish;
  final ValueChanged<double> onCrackleChanged;
  final ValueChanged<double> onPitchChanged;

  @override
  Widget build(BuildContext context) {
    final playback = stage.playback;
    final track = playback.currentTrack;
    final totalMs = math.max(1, playback.duration.inMilliseconds);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF282320), Color(0xFF1A1715)],
        ),
        border: Border.all(color: const Color(0xFF4B423B)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Record jacket thumbnail (tap opens library)
              GestureDetector(
                onTap: stage.openLibrary,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: TrackArtworkImage(
                      track: track,
                      fallbackIcon: Icons.album,
                      fallbackAccent: const Color(0xFFE08A3C),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track?.title ?? 'Drop Needle or Pick Record',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFF6EFE6),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    ValueListenableBuilder<Duration>(
                      valueListenable: stage.positionListenable,
                      builder: (context, pos, _) => Text(
                        '${track?.artist ?? 'Mixtape'} · '
                        '${formatHardwareTime(pos)} / '
                        '${formatHardwareTime(playback.duration)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFBBA998),
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.skip_previous,
                  color: Color(0xFFF1E6D8),
                ),
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToPrevious());
                },
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.skip_next, color: Color(0xFFF1E6D8)),
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToNext());
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Groove progress scrub slider (scoped to positionListenable)
          ValueListenableBuilder<Duration>(
            valueListenable: stage.positionListenable,
            builder: (context, pos, _) {
              final livePosMs = pos.inMilliseconds.clamp(0, totalMs);
              return SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: livePosMs.toDouble(),
                  min: 0,
                  max: totalMs.toDouble(),
                  activeColor: const Color(0xFFE08A3C),
                  inactiveColor: Colors.white12,
                  onChanged: (v) {
                    unawaited(
                      stage.audioHandler.seek(
                        Duration(milliseconds: v.round()),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          // Crackle + Pitch + Plinth Finish row
          Row(
            children: [
              const Icon(Icons.grain, size: 14, color: Color(0xFFD6A87C)),
              const SizedBox(width: 4),
              const Text(
                'Dust',
                style: TextStyle(
                  color: Color(0xFFDCCBB9),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5.5,
                    ),
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: crackleLevel.clamp(0.0, 0.75),
                    min: 0.0,
                    max: 0.75,
                    activeColor: const Color(0xFFE08A3C),
                    inactiveColor: Colors.white12,
                    onChanged: onCrackleChanged,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Pitch',
                style: TextStyle(
                  color: Color(0xFFDCCBB9),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5.5,
                    ),
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: pitchPercent,
                    min: -8.0,
                    max: 8.0,
                    activeColor: const Color(0xFFE08A3C),
                    inactiveColor: Colors.white12,
                    onChanged: onPitchChanged,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onToggleFinish,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white.withValues(alpha: 0.1),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    finish == _TurntableFinish.walnut ? 'Walnut' : 'Silver',
                    style: const TextStyle(
                      color: Color(0xFFF6EFE6),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VinylLandscapeSidePanel extends StatelessWidget {
  const _VinylLandscapeSidePanel({
    required this.stage,
    required this.finish,
    required this.crackleLevel,
    required this.onToggleFinish,
    required this.onCrackleChanged,
  });

  final MediumStageContext stage;
  final _TurntableFinish finish;
  final double crackleLevel;
  final VoidCallback onToggleFinish;
  final ValueChanged<double> onCrackleChanged;

  @override
  Widget build(BuildContext context) {
    final playback = stage.playback;
    final track = playback.currentTrack;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF282320), Color(0xFF191614)],
        ),
        border: Border.all(color: const Color(0xFF4B423B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'SLEEVE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: Color(0xFFD6A87C),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onToggleFinish,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.white10,
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    finish == _TurntableFinish.walnut ? 'Walnut' : 'Silver',
                    style: const TextStyle(
                      color: Color(0xFFF6EFE6),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GestureDetector(
              onTap: stage.openLibrary,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TrackArtworkImage(
                  track: track,
                  fallbackIcon: Icons.album,
                  fallbackAccent: const Color(0xFFE08A3C),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            track?.title ?? 'No Record',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFF6EFE6),
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          Text(
            track?.artist ?? 'Select in Library',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFFBBA998), fontSize: 11),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.skip_previous,
                  color: Color(0xFFF1E6D8),
                ),
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToPrevious());
                },
              ),
              ValueListenableBuilder<Duration>(
                valueListenable: stage.positionListenable,
                builder: (context, pos, _) => Text(
                  formatHardwareTime(pos),
                  style: const TextStyle(
                    color: Color(0xFFE08A3C),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.skip_next, color: Color(0xFFF1E6D8)),
                onPressed: () {
                  stage.tactile.trigger(TactileEvent.click);
                  unawaited(stage.audioHandler.skipToNext());
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.grain, size: 13, color: Color(0xFFD6A87C)),
              const SizedBox(width: 4),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 5.5,
                    ),
                    overlayShape: SliderComponentShape.noOverlay,
                  ),
                  child: Slider(
                    value: crackleLevel.clamp(0.0, 0.75),
                    min: 0.0,
                    max: 0.75,
                    activeColor: const Color(0xFFE08A3C),
                    inactiveColor: Colors.white12,
                    onChanged: onCrackleChanged,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
