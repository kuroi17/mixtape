import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 7: Vintage Hi-Fi Audio Amplifier (1970s Silver Face & Walnut).
///
/// Authentic studio integrated amplifier featuring:
/// - Brushed aluminum faceplate with warm oiled walnut wood veneer side cheeks
/// - Dual incandescent amber analog VU meters responding live to Left & Right RMS audio
/// - Live interactive rotary knobs for Volume, Bass, Mid, Treble, and Warmth
/// - Real-time Parametric 3-band EQ + Saturation driven directly by hardware potentiometers
/// - Tactile mechanical flip-toggle switches (Power, Loudness, EQ Direct, Stereo/Mono)
class AudioAmplifierMedium extends MediumDefinition {
  const AudioAmplifierMedium();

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
      'Brushed aluminum & walnut amp with analog VU meters and EQ knobs.';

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
  // Tone control values (1.0 = 0 dB flat center, 0.4 = -6 dB cut, 1.8 = +6 dB boost)
  double _bassGain = 1.0;
  double _midGain = 1.0;
  double _trebleGain = 1.0;
  double _warmthAmount = 0.15;

  bool _isPowerOn = true;
  bool _isLoudnessOn = false;
  bool _isEqDirectBypass = false;
  bool _isStereoMode = true;

  double _volKnobAngle = 0.0;
  double _lastVolPanAngle = 0.0;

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
    setState(() {
      _volKnobAngle += delta;
    });

    final currentVol = widget.stage.playback.volume;
    final newVol = (currentVol + delta / (2 * math.pi) * 0.4).clamp(0.0, 1.0);
    if ((newVol - currentVol).abs() > 0.02) {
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
    setState(() {
      _isPowerOn = !_isPowerOn;
    });
    if (!_isPowerOn && widget.stage.playback.isPlaying) {
      widget.stage.audioHandler.pause();
    } else if (_isPowerOn && !widget.stage.playback.isPlaying) {
      widget.stage.audioHandler.play();
    }
  }

  void _toggleLoudness() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _isLoudnessOn = !_isLoudnessOn;
    });
    _applyEqToEngine();
  }

  void _toggleDirectBypass() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _isEqDirectBypass = !_isEqDirectBypass;
    });
    _applyEqToEngine();
  }

  void _toggleStereo() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _isStereoMode = !_isStereoMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F1115),
      child: SafeArea(
        child: Column(
          children: [
            _buildAmpHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeAmplifier()
                  : _buildPortraitAmpRack(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmpHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF222834), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.tune, color: Color(0xFFD49A4A), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'SA-8800 SILVER HI-FI AMP',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Color(0xFFE1E5EE),
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.queue_music, color: Color(0xFF8E95A5)),
            tooltip: 'Audio Library',
            onPressed: widget.stage.openLibrary,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Color(0xFF8E95A5)),
            tooltip: 'Settings',
            onPressed: widget.stage.openSettings,
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeAmplifier() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 300),
        decoration: BoxDecoration(
          color: const Color(0xFF2B1F17), // Walnut cheek base
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.85),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildWalnutCheek(),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFE4E9F2),
                      Color(0xFFCCD4E2),
                      Color(0xFFB4BDD0),
                    ],
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildDualVuMeterBay(height: 84)),
                        const SizedBox(width: 14),
                        Expanded(child: _buildAmpTrackDisplay()),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildVolumeKnob(size: 64),
                        _buildToneKnob(
                          label: 'BASS',
                          value: _bassGain,
                          min: 0.4,
                          max: 1.8,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _bassGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'MID',
                          value: _midGain,
                          min: 0.4,
                          max: 1.8,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _midGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'TREBLE',
                          value: _trebleGain,
                          min: 0.4,
                          max: 1.8,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _trebleGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'WARMTH',
                          value: _warmthAmount,
                          min: 0.0,
                          max: 0.45,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _warmthAmount = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildAmpToggle(
                          label: 'LOUDNESS',
                          isOn: _isLoudnessOn,
                          onToggle: _toggleLoudness,
                        ),
                        _buildAmpToggle(
                          label: 'DIRECT',
                          isOn: _isEqDirectBypass,
                          onToggle: _toggleDirectBypass,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _buildWalnutCheek(),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitAmpRack() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2B1F17),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.7),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildWalnutCheek(width: 14),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFE6EBF5),
                      Color(0xFFCCD4E2),
                      Color(0xFFB4BDD0),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    _buildDualVuMeterBay(height: 120),
                    const SizedBox(height: 14),
                    _buildAmpTrackDisplay(),
                    const SizedBox(height: 18),
                    _buildVolumeKnob(size: 110),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildToneKnob(
                          label: 'BASS',
                          value: _bassGain,
                          min: 0.4,
                          max: 1.8,
                          onChanged: (v) {
                            setState(() => _bassGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'MID',
                          value: _midGain,
                          min: 0.4,
                          max: 1.8,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _midGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'TREBLE',
                          value: _trebleGain,
                          min: 0.4,
                          max: 1.8,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _trebleGain = v);
                            _applyEqToEngine();
                          },
                        ),
                        _buildToneKnob(
                          label: 'WARMTH',
                          value: _warmthAmount,
                          min: 0.0,
                          max: 0.45,
                          knobSize: 38,
                          onChanged: (v) {
                            setState(() => _warmthAmount = v);
                            _applyEqToEngine();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E232C),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildAmpToggle(
                            label: 'POWER',
                            isOn: _isPowerOn,
                            onToggle: _togglePower,
                          ),
                          _buildAmpToggle(
                            label: 'LOUDNESS',
                            isOn: _isLoudnessOn,
                            onToggle: _toggleLoudness,
                          ),
                          _buildAmpToggle(
                            label: 'DIRECT',
                            isOn: _isEqDirectBypass,
                            onToggle: _toggleDirectBypass,
                          ),
                          _buildAmpToggle(
                            label: 'STEREO',
                            isOn: _isStereoMode,
                            onToggle: _toggleStereo,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildWalnutCheek(width: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildWalnutCheek({double width = 16}) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: const Color(0xFF3B281B),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 4,
          )
        ],
      ),
    );
  }

  Widget _buildDualVuMeterBay({required double height}) {
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying && _isPowerOn;
    final leftLevel = isPlaying ? meter.leftLevel : 0.0;
    final rightLevel = isPlaying ? meter.rightLevel : 0.0;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF16191E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF3D4554), width: 2),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                AudioAmplifierMedium._vuMeterAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: const Color(0xFF261D13),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _DualVuNeedlesPainter(
                  leftLevel: leftLevel,
                  rightLevel: rightLevel,
                  isPowerOn: _isPowerOn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmpTrackDisplay() {
    final track = widget.stage.playback.currentTrack;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1218),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF282F3E), width: 1.5),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              width: 36,
              height: 36,
              child: TrackArtworkImage(
                track: track,
                fallbackIcon: Icons.tune,
                fallbackAccent: const Color(0xFFD49A4A),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (track?.title ?? 'MIXTAPE HI-FI AMPLIFIER').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD6DFEF),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (track?.artist ?? 'READY FOR AUDIOPHILE PLAYBACK').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD49A4A),
                    fontSize: 10,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeKnob({required double size}) {
    final knobCenter = Offset(size / 2, size / 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onPanStart: (d) => _onVolPanStart(d, knobCenter),
          onPanUpdate: (d) => _onVolPanUpdate(d, knobCenter),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Transform.rotate(
              angle: _volKnobAngle,
              child: Image.asset(
                AudioAmplifierMedium._volumeKnobAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFCCD4E2),
                  ),
                  child: const Center(
                    child: Icon(Icons.volume_up, color: Color(0xFF333D4F)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'VOLUME ${(widget.stage.playback.volume * 100).toInt()}%',
          style: const TextStyle(
            color: Color(0xFF323B4B),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildToneKnob({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    double knobSize = 50,
  }) {
    final pct = (value - min) / (max - min);
    final angle = (pct - 0.5) * 2.35;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onVerticalDragUpdate: (details) {
            final delta = -details.primaryDelta! / 80.0;
            final newVal = (value + delta * (max - min)).clamp(min, max);
            onChanged(newVal);
            widget.stage.tactile.trigger(TactileEvent.wheelTick);
          },
          child: Container(
            width: knobSize,
            height: knobSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFFE5EBF5), Color(0xFFA5B0C2)],
              ),
              border: Border.all(color: const Color(0xFF6B7588), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Transform.rotate(
              angle: angle,
              child: Center(
                child: Container(
                  width: 3,
                  height: knobSize * 0.36,
                  margin: EdgeInsets.only(bottom: knobSize * 0.4),
                  color: const Color(0xFF1E232E),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF2C3443),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildAmpToggle({
    required String label,
    required bool isOn,
    required VoidCallback onToggle,
  }) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF11141A),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFF384254), width: 1),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 100),
              alignment: isOn ? Alignment.topCenter : Alignment.bottomCenter,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE0E6F0), Color(0xFF8F9BB0)],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isOn ? const Color(0xFFD49A4A) : const Color(0xFF606D82),
              fontSize: 8,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _DualVuNeedlesPainter extends CustomPainter {
  _DualVuNeedlesPainter({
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

    // Left Meter
    final leftCenterX = size.width * 0.25;
    final pivotY = size.height * 0.82;
    final leftAngle = -0.45 + (leftLevel.clamp(0.0, 1.0) * 0.9);
    final needleLen = size.height * 0.55;

    final leftTipX = leftCenterX + math.sin(leftAngle) * needleLen;
    final leftTipY = pivotY - math.cos(leftAngle) * needleLen;
    canvas.drawLine(
        Offset(leftCenterX, pivotY), Offset(leftTipX, leftTipY), _needlePaint);
    canvas.drawCircle(Offset(leftCenterX, pivotY), 3.5, _hubPaint);

    // Right Meter
    final rightCenterX = size.width * 0.74;
    final rightAngle = -0.45 + (rightLevel.clamp(0.0, 1.0) * 0.9);
    final rightTipX = rightCenterX + math.sin(rightAngle) * needleLen;
    final rightTipY = pivotY - math.cos(rightAngle) * needleLen;
    canvas.drawLine(Offset(rightCenterX, pivotY), Offset(rightTipX, rightTipY),
        _needlePaint);
    canvas.drawCircle(Offset(rightCenterX, pivotY), 3.5, _hubPaint);
  }

  @override
  bool shouldRepaint(covariant _DualVuNeedlesPainter oldDelegate) =>
      oldDelegate.leftLevel != leftLevel ||
      oldDelegate.rightLevel != rightLevel ||
      oldDelegate.isPowerOn != isPowerOn;
}
