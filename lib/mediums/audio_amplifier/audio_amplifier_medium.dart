import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';

/// Wave 2 Medium 7: Vintage Hi-Fi Audio Amplifier (1970s Silver Face & Walnut).
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `amp_faceplate.jpg` (1970s brushed silver integrated amplifier front faceplate)
/// - `texture_walnut_wood_dark_hd.jpg` (real oiled walnut wood side cheeks)
/// - `vu_meter_silver_dual_amber.jpg` (incandescent amber analog VU meter face)
/// - `amp_volume_knob.png` (machined spun-aluminum rotary potentiometers)
/// - Scoped `ValueListenableBuilder` + `RepaintBoundary` for zero-lag VU needles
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
  double _bassGain = 1.0;
  double _midGain = 1.0;
  double _trebleGain = 1.0;
  double _warmthAmount = 0.15;

  bool _isPowerOn = true;
  bool _isLoudnessOn = false;
  bool _isEqDirectBypass = false;

  final ValueNotifier<double> _volKnobAngle = ValueNotifier<double>(0.0);
  double _lastVolPanAngle = 0.0;

  @override
  void dispose() {
    _volKnobAngle.dispose();
    super.dispose();
  }

  void _onVolPanStart(DragStartDetails details, Offset center) {
    final offset = details.localPosition - center;
    _lastVolPanAngle = math.atan2(offset.dy, offset.dx);
  }

  void _onVolPanUpdate(DragUpdateDetails details, Offset center) {
    final offset = details.localPosition - center;
    final currentAngle = math.atan2(offset.dy, offset.dx);
    double delta = currentAngle - _lastVolPanAngle;

    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    _lastVolPanAngle = currentAngle;
    _volKnobAngle.value += delta;

    final currentVol = widget.stage.playback.volume;
    final newVol = (currentVol + delta / (2 * math.pi) * 0.42).clamp(0.0, 1.0);
    if ((newVol - currentVol).abs() > 0.015) {
      widget.stage.audioEngine.setVolume(newVol);
      widget.stage.tactile.trigger(TactileEvent.wheelTick);
    }
  }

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
      saturationWet: (_warmthAmount * 2.0).clamp(0.0, 0.8),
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
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        children: [
          Expanded(
            child: Center(child: _buildAuthenticAmpChassis(maxWidth: 900)),
          ),
          const SizedBox(height: 8),
          _buildToneControlStrip(compact: true),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top: Authentic 1970s Walnut-Cheeked Silver Faceplate with Live Amber VU Meters
          _buildAuthenticAmpChassis(maxWidth: 540),
          const SizedBox(height: 10),
          // Middle: Real Spun-Aluminum Tone Potentiometers (Bass / Mid / Treble / Warmth)
          _buildToneControlStrip(compact: false),
          const SizedBox(height: 10),
          // Bottom: Big Spun-Aluminum Volume Dial + Hardware Switches + Transport
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF171A20),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF343A46)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track?.title ?? 'Select a Track',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              track?.artist ?? 'SA-8800 Integrated Stereo',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9EA6B5),
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _AmpSwitchTag(
                                  label: 'POWER',
                                  active: _isPowerOn,
                                  accent: const Color(0xFFFF5959),
                                  onTap: _togglePower,
                                ),
                                _AmpSwitchTag(
                                  label: 'LOUD',
                                  active: _isLoudnessOn,
                                  accent: const Color(0xFFD49A4A),
                                  onTap: _toggleLoudness,
                                ),
                                _AmpSwitchTag(
                                  label: 'DIRECT',
                                  active: _isEqDirectBypass,
                                  accent: const Color(0xFF4BB8FF),
                                  onTap: _toggleDirectBypass,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildStandaloneVolumeKnob(size: 88),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.skip_previous,
                          color: Color(0xFFD5DCE8),
                        ),
                        onPressed: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToPrevious());
                        },
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD49A4A),
                          foregroundColor: const Color(0xFF1A140A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          widget.stage.tactile.trigger(
                            TactileEvent.heavySwitch,
                          );
                          if (playback.isPlaying) {
                            unawaited(widget.stage.audioHandler.pause());
                          } else {
                            unawaited(widget.stage.audioHandler.play());
                          }
                        },
                        icon: Icon(
                          playback.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                        label: Text(playback.isPlaying ? 'PAUSE' : 'PLAY'),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next,
                          color: Color(0xFFD5DCE8),
                        ),
                        onPressed: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToNext());
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Authentic 1970s Silver-Face Integrated Amplifier (`amp_faceplate.jpg`, 1080x363)
  /// flanked by real oiled walnut wood side cheeks, with paper-layered incandescent
  /// dual analog VU meters, interactive master volume dial, and toggle switch hitboxes.
  Widget _buildAuthenticAmpChassis({required double maxWidth}) {
    final isPlaying = widget.stage.playback.isPlaying;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Real Oiled Walnut Left Cheek
              SizedBox(
                width: 14,
                child: AspectRatio(
                  aspectRatio: 14 / 150,
                  child: Image.asset(
                    AudioAmplifierMedium._walnutAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 64,
                  ),
                ),
              ),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1080.0 / 363.0,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final h = constraints.maxHeight;
                      final masterKnobDia = h * 0.44;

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

                          // Layer 2: Live Dual Amber Analog VU Meter Bay (replaces static blue meter)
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
                                    opacity: _isPowerOn ? 1.0 : 0.28,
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

                          // Layer 3: Real Rotating Master Volume Knob overlaid on the Volume Dial
                          Positioned(
                            left: w * 0.631 - masterKnobDia / 2,
                            top: h * 0.345 - masterKnobDia / 2,
                            width: masterKnobDia,
                            height: masterKnobDia,
                            child: GestureDetector(
                              onPanStart: (d) => _onVolPanStart(
                                d,
                                Offset(masterKnobDia / 2, masterKnobDia / 2),
                              ),
                              onPanUpdate: (d) => _onVolPanUpdate(
                                d,
                                Offset(masterKnobDia / 2, masterKnobDia / 2),
                              ),
                              child: RepaintBoundary(
                                child: ValueListenableBuilder<double>(
                                  valueListenable: _volKnobAngle,
                                  builder: (context, angle, knobChild) =>
                                      Transform.rotate(
                                        angle: angle,
                                        child: knobChild,
                                      ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      ClipOval(
                                        child: Image.asset(
                                          AudioAmplifierMedium._volumeKnobAsset,
                                          fit: BoxFit.cover,
                                          cacheWidth: 220,
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.topCenter,
                                        child: Container(
                                          margin: const EdgeInsets.only(top: 4),
                                          width: 2.5,
                                          height: masterKnobDia * 0.22,
                                          color: const Color(0xFF1A1E24),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Layer 4: Direct Hitboxes over Real Power, Tone & Loudness Toggles
                          // Power toggle (bottom-left)
                          Positioned(
                            left: w * 0.045,
                            top: h * 0.56,
                            width: w * 0.075,
                            height: h * 0.30,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _togglePower,
                            ),
                          ),
                          // Tone Direct Bypass toggle
                          Positioned(
                            left: w * 0.415,
                            top: h * 0.60,
                            width: w * 0.065,
                            height: h * 0.28,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _toggleDirectBypass,
                            ),
                          ),
                          // Loudness toggle
                          Positioned(
                            left: w * 0.575,
                            top: h * 0.60,
                            width: w * 0.065,
                            height: h * 0.28,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _toggleLoudness,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              // Real Oiled Walnut Right Cheek
              SizedBox(
                width: 14,
                child: AspectRatio(
                  aspectRatio: 14 / 150,
                  child: Image.asset(
                    AudioAmplifierMedium._walnutAsset,
                    fit: BoxFit.cover,
                    cacheWidth: 64,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStandaloneVolumeKnob({required double size}) {
    final volPct = (widget.stage.playback.volume * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onPanStart: (d) => _onVolPanStart(d, Offset(size / 2, size / 2)),
          onPanUpdate: (d) => _onVolPanUpdate(d, Offset(size / 2, size / 2)),
          child: SizedBox(
            width: size,
            height: size,
            child: RepaintBoundary(
              child: ValueListenableBuilder<double>(
                valueListenable: _volKnobAngle,
                builder: (context, angle, knobChild) =>
                    Transform.rotate(angle: angle, child: knobChild),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipOval(
                      child: Image.asset(
                        AudioAmplifierMedium._volumeKnobAsset,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        cacheWidth: 220,
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        margin: const EdgeInsets.only(top: 6),
                        width: 3,
                        height: size * 0.22,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2329),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'VOL $volPct%',
          style: const TextStyle(
            color: Color(0xFFD49A4A),
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildToneControlStrip({required bool compact}) {
    final knobSize = compact ? 42.0 : 52.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 6 : 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1E26),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF343B48)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _SpunAluminumToneKnob(
            label: 'BASS',
            value: _bassGain,
            min: 0.4,
            max: 1.8,
            size: knobSize,
            onChanged: (v) {
              setState(() => _bassGain = v);
              _applyEqToEngine();
              widget.stage.tactile.trigger(TactileEvent.wheelTick);
            },
          ),
          _SpunAluminumToneKnob(
            label: 'MID',
            value: _midGain,
            min: 0.4,
            max: 1.8,
            size: knobSize,
            onChanged: (v) {
              setState(() => _midGain = v);
              _applyEqToEngine();
              widget.stage.tactile.trigger(TactileEvent.wheelTick);
            },
          ),
          _SpunAluminumToneKnob(
            label: 'TREBLE',
            value: _trebleGain,
            min: 0.4,
            max: 1.8,
            size: knobSize,
            onChanged: (v) {
              setState(() => _trebleGain = v);
              _applyEqToEngine();
              widget.stage.tactile.trigger(TactileEvent.wheelTick);
            },
          ),
          _SpunAluminumToneKnob(
            label: 'WARMTH',
            value: _warmthAmount,
            min: 0.0,
            max: 0.5,
            size: knobSize,
            onChanged: (v) {
              setState(() => _warmthAmount = v);
              _applyEqToEngine();
              widget.stage.tactile.trigger(TactileEvent.wheelTick);
            },
          ),
        ],
      ),
    );
  }
}

class _SpunAluminumToneKnob extends StatelessWidget {
  const _SpunAluminumToneKnob({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.size,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double size;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final norm = ((value - min) / (max - min)).clamp(0.0, 1.0);
    final angle = -2.2 + norm * 4.4;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onVerticalDragUpdate: (d) {
            final next = (value - d.delta.dy * 0.008 * (max - min)).clamp(
              min,
              max,
            );
            if ((next - value).abs() > 0.01) onChanged(next);
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Transform.rotate(
              angle: angle,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipOval(
                    child: Image.asset(
                      AudioAmplifierMedium._volumeKnobAsset,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 2.2,
                      height: size * 0.24,
                      color: const Color(0xFF1A1E24),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFD0D7E3),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

class _AmpSwitchTag extends StatelessWidget {
  const _AmpSwitchTag({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.22) : const Color(0xFF232833),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: active ? accent : const Color(0xFF3E4554)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? accent : const Color(0xFF9AA3B3),
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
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
