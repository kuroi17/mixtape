import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_key_cue.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 2 Medium 7: Vintage Hi-Fi Audio Amplifier (1970s Silver Face & Walnut).
///
/// Solo Hero Authentic Hardware (zero redundant preamp rack box):
/// - Full-width walnut-cheeked silver faceplate (`amp_faceplate.jpg`)
/// - Live swinging dual amber VU needles + rotating spun-aluminum `VOLUME`,
///   `BASS`, `TREBLE`, `MID`, and `WARMTH` knobs directly on the real faceplate
/// - Clearly emphasized tactile switch cues (`PWR`, `TONE`, `LOUD`, `◀`, `▶`, `LIB`)
class AudioAmplifierMedium extends MediumDefinition {
  const AudioAmplifierMedium();

  static const String _faceplateAsset =
      'assets/mediums/audio_amplifier/amp_faceplate.jpg';
  static const String _walnutAsset =
      'assets/mediums/audio_amplifier/texture_walnut_wood_dark_hd.jpg';
  static const String _vuMeterAsset =
      'assets/mediums/audio_amplifier/vu_meter_silver_dual_amber.jpg';
  static const String _volumeKnobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

  @override
  String get id => 'audio_amplifier';

  @override
  String get name => 'Audio Amplifier';

  @override
  String get eraLabel => '1970s Silver Face';

  @override
  String get shortDescription =>
      'Brushed silver & walnut Hi-Fi amplifier with dual amber VU meters & live EQ.';

  @override
  String get audioCharacterLabel => 'Live rotary Bass / Mid / Treble + warmth';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.tune;

  @override
  Color get accentColor => const Color(0xFFD49A4A);

  @override
  DspProfile get defaultDspProfile => DspPresets.audioAmp;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _AudioAmplifierStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _AudioAmplifierStage(stage: stage, isLandscape: true);
  }
}

class _AudioAmplifierStage extends StatefulWidget {
  const _AudioAmplifierStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_AudioAmplifierStage> createState() => _AudioAmplifierStageState();
}

class _AudioAmplifierStageState extends State<_AudioAmplifierStage> {
  double _bassGain = 1.54;
  double _midGain = 0.98;
  double _trebleGain = 1.55;
  double _warmthAmount = 0.28;

  bool _isPowerOn = true;
  bool _isLoudnessOn = false;
  bool _isEqDirectBypass = false;

  void _applyEqToEngine() {
    final current = widget.stage.dsp.profile;
    final updated = current.copyWith(
      eqEnabled: !_isEqDirectBypass,
      eqSubGain: _isEqDirectBypass
          ? 1.0
          : (_isLoudnessOn ? _bassGain * 1.35 : _bassGain * 1.15),
      eqBassGain: _isEqDirectBypass
          ? 1.0
          : (_isLoudnessOn ? _bassGain * 1.25 : _bassGain),
      eqMidGain: _isEqDirectBypass ? 1.0 : _midGain,
      eqTrebleGain: _isEqDirectBypass
          ? 1.0
          : (_isLoudnessOn ? _trebleGain * 1.22 : _trebleGain),
      saturationEnabled: _warmthAmount > 0.01,
      saturationAmount: _warmthAmount,
      saturationWet: (_warmthAmount * 1.6).clamp(0.0, 0.85),
    );
    widget.stage.audioEngine.applyDspProfile(updated);
  }

  void _togglePower() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() => _isPowerOn = !_isPowerOn);
    if (!_isPowerOn && widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else if (_isPowerOn && !widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (!_isPowerOn) {
      setState(() => _isPowerOn = true);
    }
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _toggleLoudness() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _isLoudnessOn = !_isLoudnessOn);
    _applyEqToEngine();
  }

  void _toggleDirectBypass() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _isEqDirectBypass = !_isEqDirectBypass);
    _applyEqToEngine();
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.stage.playback.currentTrack;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isLandscape ? 14 : 4,
        vertical: 8,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildAuthenticAmpChassis(maxWidth: widget.isLandscape ? 940 : 620),
            if (!widget.isLandscape) ...[
              const SizedBox(height: 14),
              Text(
                '${(track?.title ?? 'AUX INPUT READY').toUpperCase()}  ·  VOL ${(widget.stage.playback.volume * 100).round()}%',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFFFD38E),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  fontFamily: 'monospace',
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Solo Hero 1970s Walnut-Cheeked Silver Amplifier (`amp_faceplate.jpg`, 1080x363)
  Widget _buildAuthenticAmpChassis({required double maxWidth}) {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;
    const amber = Color(0xFFFFB84D);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.62),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 10,
                  child: Image.asset(
                    AudioAmplifierMedium._walnutAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 64,
                  ),
                ),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1080.0 / 363.0,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final h = constraints.maxHeight;
                        final masterKnobDia = h * 0.45;
                        final toneKnobDia = h * 0.20;

                        return Stack(
                          children: [
                            // Layer 1: Authentic Silver-Face Integrated Amp Plate
                            Positioned.fill(
                              child: RepaintBoundary(
                                child: Image.asset(
                                  AudioAmplifierMedium._faceplateAsset,
                                  fit: BoxFit.fill,
                                  cacheWidth: 1080,
                                ),
                              ),
                            ),

                            // Layer 2: Live Dual Amber Analog VU Meter Bay (tap = Play/Pause)
                            Positioned(
                              left: w * 0.143,
                              top: h * 0.205,
                              width: w * 0.270,
                              height: h * 0.260,
                              child: GestureDetector(
                                onTap: _togglePlayPause,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Opacity(
                                        opacity: _isPowerOn ? 1.0 : 0.26,
                                        child: Image.asset(
                                          AudioAmplifierMedium._vuMeterAsset,
                                          fit: BoxFit.cover,
                                          cacheWidth: 420,
                                        ),
                                      ),
                                      RepaintBoundary(
                                        child: ValueListenableBuilder(
                                          valueListenable:
                                              widget.stage.meterListenable,
                                          builder: (context, meter, _) {
                                            return CustomPaint(
                                              painter: _DualVuNeedlesPainter(
                                                leftLevel:
                                                    (_isPowerOn && isPlaying)
                                                    ? meter.leftLevel
                                                    : 0.0,
                                                rightLevel:
                                                    (_isPowerOn && isPlaying)
                                                    ? meter.rightLevel
                                                    : 0.0,
                                                isPowerOn: _isPowerOn,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Layer 3: Real Rotating MASTER VOLUME Dial (tap = Play/Pause)
                            Positioned(
                              left: w * 0.631 - masterKnobDia / 2,
                              top: h * 0.345 - masterKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: playback.volume,
                                size: masterKnobDia,
                                indicatorColor: const Color(0xFFFF6D1F),
                                onTap: _togglePlayPause,
                                onChanged: (v) {
                                  widget.stage.audioEngine.setVolume(v);
                                  widget.stage.tactile.trigger(
                                    TactileEvent.wheelTick,
                                  );
                                },
                              ),
                            ),

                            // Layer 4: Real Rotating BASS, TREBLE, MID & WARMTH Faceplate Dials
                            Positioned(
                              left: w * 0.248 - toneKnobDia / 2,
                              top: h * 0.725 - toneKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: _bassGain,
                                min: 0.4,
                                max: 2.2,
                                size: toneKnobDia,
                                indicatorColor: const Color(0xFF1A1E24),
                                onChanged: (v) {
                                  setState(() => _bassGain = v);
                                  _applyEqToEngine();
                                  widget.stage.tactile.trigger(
                                    TactileEvent.wheelTick,
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              left: w * 0.353 - toneKnobDia / 2,
                              top: h * 0.725 - toneKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: _trebleGain,
                                min: 0.4,
                                max: 2.2,
                                size: toneKnobDia,
                                indicatorColor: const Color(0xFF1A1E24),
                                onChanged: (v) {
                                  setState(() => _trebleGain = v);
                                  _applyEqToEngine();
                                  widget.stage.tactile.trigger(
                                    TactileEvent.wheelTick,
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              left: w * 0.533 - toneKnobDia / 2,
                              top: h * 0.725 - toneKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: _midGain,
                                min: 0.4,
                                max: 2.2,
                                size: toneKnobDia,
                                indicatorColor: const Color(0xFF1A1E24),
                                onChanged: (v) {
                                  setState(() => _midGain = v);
                                  _applyEqToEngine();
                                  widget.stage.tactile.trigger(
                                    TactileEvent.wheelTick,
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              left: w * 0.726 - toneKnobDia / 2,
                              top: h * 0.725 - toneKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: _warmthAmount,
                                min: 0.0,
                                max: 0.6,
                                size: toneKnobDia,
                                indicatorColor: const Color(0xFFD49A4A),
                                onChanged: (v) {
                                  setState(() => _warmthAmount = v);
                                  _applyEqToEngine();
                                  widget.stage.tactile.trigger(
                                    TactileEvent.wheelTick,
                                  );
                                },
                              ),
                            ),

                            // Layer 5: Emphasized Backlit Hardware Switches right on the Faceplate
                            // POWER toggle (bottom-left)
                            Positioned(
                              left: w * 0.045,
                              top: h * 0.56,
                              width: w * 0.072,
                              height: h * 0.28,
                              child: HardwareKeyCue(
                                icon: Icons.power_settings_new_rounded,
                                accent: _isPowerOn
                                    ? const Color(0xFFFF8C2B)
                                    : Colors.white54,
                                active: _isPowerOn,
                                onTap: _togglePower,
                              ),
                            ),
                            // PLAY/PAUSE over left SPEAKERS knob
                            Positioned(
                              left: w * 0.038,
                              top: h * 0.20,
                              width: w * 0.085,
                              height: h * 0.22,
                              child: HardwareKeyCue(
                                icon: isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                accent: amber,
                                active: isPlaying,
                                borderRadius: 20,
                                onTap: _togglePlayPause,
                              ),
                            ),
                            // DIRECT EQ bypass toggle
                            Positioned(
                              left: w * 0.415,
                              top: h * 0.62,
                              width: w * 0.072,
                              height: h * 0.22,
                              child: HardwareKeyCue(
                                label: 'DIR',
                                accent: const Color(0xFF4BB8FF),
                                active: _isEqDirectBypass,
                                onTap: _toggleDirectBypass,
                              ),
                            ),
                            // LOUDNESS toggle
                            Positioned(
                              left: w * 0.580,
                              top: h * 0.62,
                              width: w * 0.078,
                              height: h * 0.22,
                              child: HardwareKeyCue(
                                label: 'LOUD',
                                accent: amber,
                                active: _isLoudnessOn,
                                onTap: _toggleLoudness,
                              ),
                            ),
                            // Tape Duplicate / Monitor switches -> PREV / NEXT Track
                            Positioned(
                              left: w * 0.728,
                              top: h * 0.20,
                              width: w * 0.056,
                              height: h * 0.24,
                              child: HardwareKeyCue(
                                icon: Icons.skip_previous_rounded,
                                accent: amber,
                                onTap: () {
                                  widget.stage.tactile.trigger(
                                    TactileEvent.click,
                                  );
                                  unawaited(
                                    widget.stage.audioHandler.skipToPrevious(),
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              left: w * 0.788,
                              top: h * 0.20,
                              width: w * 0.056,
                              height: h * 0.24,
                              child: HardwareKeyCue(
                                icon: Icons.skip_next_rounded,
                                accent: amber,
                                onTap: () {
                                  widget.stage.tactile.trigger(
                                    TactileEvent.click,
                                  );
                                  unawaited(
                                    widget.stage.audioHandler.skipToNext(),
                                  );
                                },
                              ),
                            ),
                            // Top-right FUNCTION dial -> Library
                            Positioned(
                              left: w * 0.858,
                              top: h * 0.20,
                              width: w * 0.095,
                              height: h * 0.24,
                              child: HardwareKeyCue(
                                label: 'LIB',
                                accent: amber,
                                borderRadius: 24,
                                onTap: () {
                                  widget.stage.tactile.trigger(
                                    TactileEvent.click,
                                  );
                                  widget.stage.openLibrary();
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 10,
                  child: Image.asset(
                    AudioAmplifierMedium._walnutAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 64,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DualVuNeedlesPainter extends CustomPainter {
  const _DualVuNeedlesPainter({
    required this.leftLevel,
    required this.rightLevel,
    required this.isPowerOn,
  });

  final double leftLevel;
  final double rightLevel;
  final bool isPowerOn;

  static final Paint _needlePaint = Paint()
    ..color = const Color(0xFF1A1A1A)
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;

  static final Paint _hubPaint = Paint()
    ..color = const Color(0xFFD49A4A)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPowerOn) return;

    final leftCenterX = size.width * 0.25;
    final pivotY = size.height * 0.84;
    final leftAngle = -0.48 + (leftLevel.clamp(0.0, 1.0) * 0.96);
    final needleLen = size.height * 0.62;

    canvas.drawLine(
      Offset(leftCenterX, pivotY),
      Offset(
        leftCenterX + math.sin(leftAngle) * needleLen,
        pivotY - math.cos(leftAngle) * needleLen,
      ),
      _needlePaint,
    );
    canvas.drawCircle(Offset(leftCenterX, pivotY), 3.0, _hubPaint);

    final rightCenterX = size.width * 0.74;
    final rightAngle = -0.48 + (rightLevel.clamp(0.0, 1.0) * 0.96);

    canvas.drawLine(
      Offset(rightCenterX, pivotY),
      Offset(
        rightCenterX + math.sin(rightAngle) * needleLen,
        pivotY - math.cos(rightAngle) * needleLen,
      ),
      _needlePaint,
    );
    canvas.drawCircle(Offset(rightCenterX, pivotY), 3.0, _hubPaint);
  }

  @override
  bool shouldRepaint(covariant _DualVuNeedlesPainter oldDelegate) =>
      oldDelegate.leftLevel != leftLevel ||
      oldDelegate.rightLevel != rightLevel ||
      oldDelegate.isPowerOn != isPowerOn;
}
