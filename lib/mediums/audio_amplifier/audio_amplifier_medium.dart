import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 2 Medium 7: Vintage Hi-Fi Audio Amplifier (1970s Silver Face & Walnut).
///
/// 100% Authentic Stacked Silver-Face Hardware (zero dark Flutter card boxes):
/// - Top: `amp_faceplate.jpg` flanked by real oiled walnut wood cheeks, live dual
///   amber analog VU needles, real rotating spun-aluminum potentiometers directly
///   over the `VOLUME`, `BASS`, `TREBLE`, `MID`, and `WARMTH` dials, plus tactile
///   faceplate toggle switches (`POWER`, `TONE`, `LOUDNESS`, `PREV`, `NEXT`)
/// - Portrait companion: Matching brushed-aluminum rack preamp plate with larger
///   one-hand spun-aluminum rotary EQ dials & chrome toggle switches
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
  static const String _brushedMetalAsset =
      'assets/mediums/y2k_player/brushed_metal.jpg';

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
  double _bassGain = 1.24;
  double _midGain = 0.96;
  double _trebleGain = 1.12;
  double _warmthAmount = 0.22;

  bool _isPowerOn = true;
  bool _isLoudnessOn = false;
  bool _isEqDirectBypass = false;

  void _applyEqToEngine() {
    final current = widget.stage.dsp.profile;
    final updated = current.copyWith(
      eqEnabled: !_isEqDirectBypass,
      eqBassGain: _isEqDirectBypass
          ? 1.0
          : (_isLoudnessOn ? _bassGain * 1.25 : _bassGain),
      eqMidGain: _isEqDirectBypass ? 1.0 : _midGain,
      eqTrebleGain: _isEqDirectBypass
          ? 1.0
          : (_isLoudnessOn ? _trebleGain * 1.18 : _trebleGain),
      saturationEnabled: _warmthAmount > 0.01,
      saturationAmount: _warmthAmount,
      saturationWet: (_warmthAmount * 1.8).clamp(0.0, 0.8),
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
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Center(child: _buildAuthenticAmpChassis(maxWidth: 920)),
    );
  }

  Widget _buildPortrait() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Top Unit: Authentic 1970s Walnut-Cheeked Silver Power Amplifier Faceplate
          _buildAuthenticAmpChassis(maxWidth: 540),
          const SizedBox(height: 14),
          // Bottom Unit: Matching Brushed-Aluminum Walnut-Cheeked Preamp Control Unit
          _buildBrushedMetalPreampRack(maxWidth: 540),
        ],
      ),
    );
  }

  /// Authentic 1970s Silver-Face Integrated Amplifier (`amp_faceplate.jpg`, 1080x363)
  /// flanked by real oiled walnut wood side cheeks, live incandescent dual VU meters,
  /// and real rotating spun-aluminum knobs mounted directly on the faceplate dials.
  Widget _buildAuthenticAmpChassis({required double maxWidth}) {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.56),
              blurRadius: 22,
              offset: const Offset(0, 10),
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
                  width: 13,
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
                        final masterKnobDia = h * 0.43;
                        final toneKnobDia = h * 0.165;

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

                            // Layer 2: Live Dual Amber Analog VU Meter Bay
                            Positioned(
                              left: w * 0.143,
                              top: h * 0.205,
                              width: w * 0.270,
                              height: h * 0.260,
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

                            // Layer 3: Real Rotating MASTER VOLUME Dial (tap = Play/Pause)
                            Positioned(
                              left: w * 0.631 - masterKnobDia / 2,
                              top: h * 0.345 - masterKnobDia / 2,
                              child: HardwareRotaryKnob(
                                assetPath:
                                    AudioAmplifierMedium._volumeKnobAsset,
                                value: playback.volume,
                                size: masterKnobDia,
                                indicatorColor: const Color(0xFF1A1E24),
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
                                max: 1.8,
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
                                max: 1.8,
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
                                max: 1.8,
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
                                max: 0.5,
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

                            // Layer 5: Direct Faceplate Toggles (POWER, TONE, LOUDNESS, PREV, NEXT, FUNCTION)
                            // Power toggle + glowing amber indicator
                            Positioned(
                              left: w * 0.050,
                              top: h * 0.55,
                              width: w * 0.065,
                              height: h * 0.32,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _togglePower,
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: Container(
                                    margin: EdgeInsets.only(top: h * 0.03),
                                    width: 5,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: _isPowerOn
                                          ? const Color(0xFFFF8C2B)
                                          : const Color(0xFF332820),
                                      borderRadius: BorderRadius.circular(1),
                                      boxShadow: _isPowerOn
                                          ? const [
                                              BoxShadow(
                                                color: Color(0xFFFF8C2B),
                                                blurRadius: 8,
                                              ),
                                            ]
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Tone Direct Bypass toggle
                            Positioned(
                              left: w * 0.42,
                              top: h * 0.58,
                              width: w * 0.055,
                              height: h * 0.30,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleDirectBypass,
                              ),
                            ),
                            // Loudness toggle
                            Positioned(
                              left: w * 0.58,
                              top: h * 0.58,
                              width: w * 0.055,
                              height: h * 0.30,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _toggleLoudness,
                              ),
                            ),
                            // Tape Duplicate / Monitor switches -> Prev / Next Track
                            Positioned(
                              left: w * 0.735,
                              top: h * 0.20,
                              width: w * 0.050,
                              height: h * 0.25,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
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
                              width: w * 0.050,
                              height: h * 0.25,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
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
                              left: w * 0.85,
                              top: h * 0.16,
                              width: w * 0.11,
                              height: h * 0.32,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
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
                  width: 13,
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

  /// Matching brushed-aluminum & walnut Preamp Companion Module for comfortable
  /// one-hand Portrait control (replaces old dark Flutter boxes & ElevatedButton).
  Widget _buildBrushedMetalPreampRack({required double maxWidth}) {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.54),
              blurRadius: 20,
              offset: const Offset(0, 10),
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
                  width: 13,
                  child: Image.asset(
                    AudioAmplifierMedium._walnutAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 64,
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Real brushed aluminum faceplate texture
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: Image.asset(
                            AudioAmplifierMedium._brushedMetalAsset,
                            fit: BoxFit.cover,
                            cacheWidth: 720,
                          ),
                        ),
                      ),
                      // Subtle etched aluminum rim
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.25),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Recessed amber phosphor readout strip
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF14110D),
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                  color: Colors.black54,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      (track?.title ?? 'AUX INPUT · READY')
                                          .toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFFFC168),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'monospace',
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'VOL ${(playback.volume * 100).round()}%',
                                    style: const TextStyle(
                                      color: Color(0xFFD49A4A),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            // 4 Real Spun-Aluminum Tone Potentiometers
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                HardwareRotaryKnob(
                                  assetPath:
                                      AudioAmplifierMedium._volumeKnobAsset,
                                  value: _bassGain,
                                  min: 0.4,
                                  max: 1.8,
                                  size: 50,
                                  label: 'BASS',
                                  labelColor: const Color(0xFF1F2227),
                                  indicatorColor: const Color(0xFF1A1E24),
                                  onChanged: (v) {
                                    setState(() => _bassGain = v);
                                    _applyEqToEngine();
                                    widget.stage.tactile.trigger(
                                      TactileEvent.wheelTick,
                                    );
                                  },
                                ),
                                HardwareRotaryKnob(
                                  assetPath:
                                      AudioAmplifierMedium._volumeKnobAsset,
                                  value: _midGain,
                                  min: 0.4,
                                  max: 1.8,
                                  size: 50,
                                  label: 'MID',
                                  labelColor: const Color(0xFF1F2227),
                                  indicatorColor: const Color(0xFF1A1E24),
                                  onChanged: (v) {
                                    setState(() => _midGain = v);
                                    _applyEqToEngine();
                                    widget.stage.tactile.trigger(
                                      TactileEvent.wheelTick,
                                    );
                                  },
                                ),
                                HardwareRotaryKnob(
                                  assetPath:
                                      AudioAmplifierMedium._volumeKnobAsset,
                                  value: _trebleGain,
                                  min: 0.4,
                                  max: 1.8,
                                  size: 50,
                                  label: 'TREBLE',
                                  labelColor: const Color(0xFF1F2227),
                                  indicatorColor: const Color(0xFF1A1E24),
                                  onChanged: (v) {
                                    setState(() => _trebleGain = v);
                                    _applyEqToEngine();
                                    widget.stage.tactile.trigger(
                                      TactileEvent.wheelTick,
                                    );
                                  },
                                ),
                                HardwareRotaryKnob(
                                  assetPath:
                                      AudioAmplifierMedium._volumeKnobAsset,
                                  value: _warmthAmount,
                                  min: 0.0,
                                  max: 0.5,
                                  size: 50,
                                  label: 'WARMTH',
                                  labelColor: const Color(0xFF1F2227),
                                  indicatorColor: const Color(0xFFB36218),
                                  onChanged: (v) {
                                    setState(() => _warmthAmount = v);
                                    _applyEqToEngine();
                                    widget.stage.tactile.trigger(
                                      TactileEvent.wheelTick,
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Tactile Chrome Lever Switches & Master Attenuation Dial
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _ChromeToggleLever(
                                  label: 'LOUD',
                                  active: _isLoudnessOn,
                                  onTap: _toggleLoudness,
                                ),
                                _ChromeToggleLever(
                                  label: 'DIRECT',
                                  active: _isEqDirectBypass,
                                  onTap: _toggleDirectBypass,
                                ),
                                _ChromeToggleLever(
                                  label: 'PREV',
                                  active: false,
                                  onTap: () {
                                    widget.stage.tactile.trigger(
                                      TactileEvent.click,
                                    );
                                    unawaited(
                                      widget.stage.audioHandler
                                          .skipToPrevious(),
                                    );
                                  },
                                ),
                                _ChromeToggleLever(
                                  label: playback.isPlaying ? 'PAUSE' : 'PLAY',
                                  active: playback.isPlaying,
                                  onTap: _togglePlayPause,
                                ),
                                _ChromeToggleLever(
                                  label: 'NEXT',
                                  active: false,
                                  onTap: () {
                                    widget.stage.tactile.trigger(
                                      TactileEvent.click,
                                    );
                                    unawaited(
                                      widget.stage.audioHandler.skipToNext(),
                                    );
                                  },
                                ),
                                HardwareRotaryKnob(
                                  assetPath:
                                      AudioAmplifierMedium._volumeKnobAsset,
                                  value: playback.volume,
                                  size: 56,
                                  label: 'VOLUME',
                                  labelColor: const Color(0xFF1F2227),
                                  indicatorColor: const Color(0xFF1A1E24),
                                  onTap: _togglePlayPause,
                                  onChanged: (v) {
                                    widget.stage.audioEngine.setVolume(v);
                                    widget.stage.tactile.trigger(
                                      TactileEvent.wheelTick,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 13,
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

/// Recessed machined silver toggle bat switch styled to match 1970s Pioneer SA-series levers.
class _ChromeToggleLever extends StatelessWidget {
  const _ChromeToggleLever({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF2B2E33),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: const Color(0xFF5A6068), width: 1.2),
            ),
            alignment: active ? Alignment.topCenter : Alignment.bottomCenter,
            padding: const EdgeInsets.all(2),
            child: Container(
              width: 12,
              height: 16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFF9EA4AD),
                    Color(0xFFF2F5F9),
                    Color(0xFF838992),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 3,
                    offset: Offset(0, active ? 2 : -1),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (active) ...[
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFD96B18),
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF1F2227),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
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
