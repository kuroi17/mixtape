import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 1 Medium 2: Vinyl Turntable (Analog Hi-Fi).
///
/// 100% pure floating turntable hardware (zero Flutter control panels outside
/// the plinth): walnut/silver plinth, motor-inertia spinning vinyl platter,
/// album-art record label, tappable + groove-draggable articulated tonearm,
/// physical 33/45 RPM switches, cue prev/next keys, pitch fader slot, and real
/// rotating spun-aluminum Volume & Crackle knobs mounted directly on the deck.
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
  static const String _knobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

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
  String get audioCharacterLabel => 'Warm phono preamp · Real vinyl crackle';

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
  double _angularVelocity = 0.0;

  _TurntableFinish _finish = _TurntableFinish.walnut;
  bool _rpm45 = false;
  double _pitchPercent = 0.0;
  double _crackleLevel = DspPresets.vinyl.ambientVolume;
  bool _passedCenterPitch = false;

  @override
  void initState() {
    super.initState();
    _crackleLevel = widget.stage.dsp.profile.ambientVolume;
    _armEngageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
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

    final baseRadPerSec = _rpm45 ? 4.712 : 3.490;
    final targetVel = widget.stage.playback.isPlaying
        ? baseRadPerSec * (1.0 + _pitchPercent / 100.0)
        : 0.0;

    final responseRate = widget.stage.playback.isPlaying ? 5.2 : 3.2;
    final nextVel =
        _angularVelocity +
        (targetVel - _angularVelocity) * math.min(1.0, dt * responseRate);

    if (nextVel.abs() < 0.004 && targetVel == 0.0) {
      _angularVelocity = 0.0;
      return;
    }

    _angularVelocity = nextVel;
    _platterAngle.value =
        (_platterAngle.value + _angularVelocity * dt) % (math.pi * 2);
  }

  void _applyPlaybackSpeed() {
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

  void _seekByGrooveDelta(double normalizedDelta) {
    final totalMs = widget.stage.playback.duration.inMilliseconds;
    if (totalMs <= 0) return;
    final curMs = widget.stage.positionListenable.value.inMilliseconds;
    final nextMs = (curMs + (normalizedDelta * totalMs).round()).clamp(
      0,
      totalMs,
    );
    widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.35);
    unawaited(widget.stage.audioHandler.seek(Duration(milliseconds: nextMs)));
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
    widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.25);
    widget.stage.audioEngine.updateLiveDsp(
      (current) => current.copyWith(
        ambientTexture: AmbientTextureId.vinylCrackle,
        ambientVolume: value,
      ),
    );
  }

  void _setVolume(double value) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.25);
    widget.stage.audioEngine.setVolume(value);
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
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        12,
        widget.isLandscape ? 4 : 8,
        12,
        widget.isLandscape ? 10 : 16,
      ),
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final maxH = constraints.maxHeight;
            final ratio = widget.isLandscape ? 1.38 : 0.96;
            double deckW = maxW;
            double deckH = deckW / ratio;
            if (deckH > maxH) {
              deckH = maxH;
              deckW = deckH * ratio;
            }

            return ValueListenableBuilder<Duration>(
              valueListenable: widget.stage.positionListenable,
              builder: (context, pos, _) {
                final totalMs = math.max(1, playback.duration.inMilliseconds);
                final progress = (pos.inMilliseconds / totalMs).clamp(0.0, 1.0);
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
                  volume: playback.volume,
                  crackleLevel: _crackleLevel,
                  isLandscape: widget.isLandscape,
                  onTogglePlay: _toggleNeedlePlayPause,
                  onToggleFinish: _toggleFinish,
                  onSelect33: () => _setRpm(false),
                  onSelect45: () => _setRpm(true),
                  onPitchChanged: _setPitch,
                  onVolumeChanged: _setVolume,
                  onCrackleChanged: _setCrackle,
                  onGrooveDrag: _seekByGrooveDelta,
                  onPrevTrack: () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    unawaited(widget.stage.audioHandler.skipToPrevious());
                  },
                  onNextTrack: () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    unawaited(widget.stage.audioHandler.skipToNext());
                  },
                  onOpenLibrary: widget.stage.openLibrary,
                );
              },
            );
          },
        ),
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
    required this.volume,
    required this.crackleLevel,
    required this.isLandscape,
    required this.onTogglePlay,
    required this.onToggleFinish,
    required this.onSelect33,
    required this.onSelect45,
    required this.onPitchChanged,
    required this.onVolumeChanged,
    required this.onCrackleChanged,
    required this.onGrooveDrag,
    required this.onPrevTrack,
    required this.onNextTrack,
    required this.onOpenLibrary,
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
  final double volume;
  final double crackleLevel;
  final bool isLandscape;
  final VoidCallback onTogglePlay;
  final VoidCallback onToggleFinish;
  final VoidCallback onSelect33;
  final VoidCallback onSelect45;
  final ValueChanged<double> onPitchChanged;
  final ValueChanged<double> onVolumeChanged;
  final ValueChanged<double> onCrackleChanged;
  final ValueChanged<double> onGrooveDrag;
  final VoidCallback onPrevTrack;
  final VoidCallback onNextTrack;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final isWalnut = finish == _TurntableFinish.walnut;
    final platterSize = math.min(
      height * (isLandscape ? 0.84 : 0.72),
      width * (isLandscape ? 0.64 : 0.76),
    );
    final platterLeft = width * 0.045;
    final platterTop = isLandscape ? (height - platterSize) / 2 : height * 0.06;

    final armHeight = platterSize * 0.92;
    final armWidth = armHeight * (290.0 / 388.0);
    final armRight = isLandscape ? width * 0.13 : width * 0.025;
    final armTop = platterTop + platterSize * 0.04;

    final pivotAlignment = isWalnut
        ? const Alignment(-0.003, -0.510)
        : const Alignment(0.0, -0.546);

    final targetGrooveAngle = 0.34 + (trackProgress * 0.21);
    final knobSize = math.min(52.0, math.max(38.0, width * 0.125));
    final ink = isWalnut ? const Color(0xFFF3E2CC) : const Color(0xFF1F2730);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 28,
            offset: const Offset(0, 14),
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

            // Subtle plinth edge bevel
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isWalnut
                          ? Colors.black.withValues(alpha: 0.42)
                          : Colors.white.withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            // 2. Machined Platter + Spinning Vinyl Disc + Dynamic Album Art Label
            Positioned(
              left: platterLeft,
              top: platterTop,
              width: platterSize,
              height: platterSize,
              child: GestureDetector(
                onTap: onTogglePlay,
                onDoubleTap: onOpenLibrary,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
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

            // 3. Strobe Pilot Lamp (top-left — tap to swap Walnut / Silver plinth!)
            Positioned(
              left: 12,
              top: 12,
              child: GestureDetector(
                onTap: onToggleFinish,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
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
                                  color: const Color(
                                    0xFFFF6D2E,
                                  ).withValues(alpha: 0.85),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isWalnut ? 'WALNUT' : 'SILVER',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: ink.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Direct Plinth Controls (bottom-left: START/STOP, 33/45, CUE ◀ ▶)
            Positioned(
              left: 10,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MachinedDeckButton(
                        label: isPlaying ? 'STOP' : 'START',
                        active: isPlaying,
                        ledColor: const Color(0xFF39E87A),
                        darkStyle: isWalnut,
                        onTap: onTogglePlay,
                      ),
                      const SizedBox(width: 5),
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
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MachinedDeckButton(
                        label: '◀ CUE',
                        active: false,
                        ledColor: const Color(0xFFFFA53B),
                        darkStyle: isWalnut,
                        compact: true,
                        onTap: onPrevTrack,
                      ),
                      const SizedBox(width: 5),
                      _MachinedDeckButton(
                        label: 'CUE ▶',
                        active: false,
                        ledColor: const Color(0xFFFFA53B),
                        darkStyle: isWalnut,
                        compact: true,
                        onTap: onNextTrack,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 5. Real Rotating Spun-Aluminum Knobs directly on the plinth (VOL + CRACKLE)
            Positioned(
              right: isLandscape ? width * 0.14 : 12,
              bottom: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HardwareRotaryKnob(
                    assetPath: VinylPlayerMedium._knobAsset,
                    value: crackleLevel,
                    min: 0.0,
                    max: 0.65,
                    size: knobSize,
                    label: 'CRACKLE',
                    labelColor: ink,
                    onChanged: onCrackleChanged,
                  ),
                  const SizedBox(width: 10),
                  HardwareRotaryKnob(
                    assetPath: VinylPlayerMedium._knobAsset,
                    value: volume,
                    min: 0.0,
                    max: 1.0,
                    size: knobSize,
                    label: 'VOLUME',
                    labelColor: ink,
                    onChanged: onVolumeChanged,
                  ),
                ],
              ),
            ),

            // 6. Recessed Vertical Pitch Fader on right edge (Landscape)
            if (isLandscape)
              Positioned(
                right: 10,
                top: height * 0.18,
                bottom: 16,
                width: 38,
                child: Column(
                  children: [
                    Text(
                      '${pitchPercent >= 0 ? '+' : ''}${pitchPercent.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                        color: ink,
                      ),
                    ),
                    Expanded(
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6.5,
                            ),
                            overlayShape: SliderComponentShape.noOverlay,
                          ),
                          child: Slider(
                            value: pitchPercent,
                            min: -8.0,
                            max: 8.0,
                            activeColor: const Color(0xFFE08A3C),
                            inactiveColor: Colors.black45,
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
                        color: ink.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),

            // 7. Articulated Tonearm (Tap = needle drop Play/Pause; Drag = real groove seek!)
            Positioned(
              right: armRight,
              top: armTop,
              width: armWidth,
              height: armHeight,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: onTogglePlay,
                onHorizontalDragUpdate: (d) {
                  // Drag left toward center spindle = seek forward; right = seek back
                  onGrooveDrag(-d.delta.dx / (platterSize * 0.55));
                },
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
          horizontal: compact ? 7.5 : 10,
          vertical: 5.5,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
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
            if (active || !compact) ...[
              Container(
                width: 5.5,
                height: 5.5,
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
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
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
