import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_key_cue.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 2 Medium 4: Single-DIN Car Stereo Head Unit (Late 1990s / Early 2000s).
///
/// Solo Hero Authentic Hardware (zero redundant remote or lower Flutter box):
/// - Full-width authentic Pioneer VFD headunit (`chassis_pioneer_vfd.png`)
/// - Overflow-proof CustomPainter cyan dot-matrix VFD (`TRK`, spectrum, marquee)
/// - Large rotating `HardwareRotaryKnob` (`knob_car_dial.png`) on the real center dial
/// - Clearly emphasized backlit cyan LED keys directly over the headunit buttons
class CarStereoMedium extends MediumDefinition {
  const CarStereoMedium();

  static const String _chassisAsset =
      'assets/mediums/car_stereo/chassis_pioneer_vfd.png';
  static const String _knobAsset =
      'assets/mediums/car_stereo/knob_car_dial.png';

  @override
  String get id => 'car_stereo';

  @override
  String get name => 'Car Stereo';

  @override
  String get eraLabel => '1999 Single-DIN';

  @override
  String get shortDescription =>
      'Blue-ring single-DIN headunit with live cyan VFD & direct backlit keys.';

  @override
  String get audioCharacterLabel => 'Punchy V-curve cabin bass & bright highs';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.directions_car;

  @override
  Color get accentColor => const Color(0xFF39F5FF);

  @override
  DspProfile get defaultDspProfile => DspPresets.carStereo;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _CarStereoStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _CarStereoStage(stage: stage, isLandscape: true);
  }
}

class _CarStereoStage extends StatefulWidget {
  const _CarStereoStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_CarStereoStage> createState() => _CarStereoStageState();
}

class _CarStereoStageState extends State<_CarStereoStage> {
  bool _loudnessOn = true;
  bool _bassBoostOn = true;
  int _displayMode = 0; // 0: Track + Spectrum, 1: Time + Status

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _toggleLoudness() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _loudnessOn = !_loudnessOn);
    final current = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      current.copyWith(
        eqEnabled: true,
        eqBassGain: _loudnessOn ? 2.15 : 1.55,
        eqMidGain: _loudnessOn ? 0.68 : 0.95,
        eqTrebleGain: _loudnessOn ? 2.05 : 1.35,
      ),
    );
  }

  void _toggleBass() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _bassBoostOn = !_bassBoostOn);
    final current = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      current.copyWith(
        bassBoostEnabled: true,
        bassBoostAmount: _bassBoostOn ? 7.5 : 3.5,
        bassBoostWet: _bassBoostOn ? 0.90 : 0.55,
      ),
    );
  }

  void _stepTrack(int delta) {
    widget.stage.tactile.trigger(TactileEvent.click);
    if (delta > 0) {
      unawaited(widget.stage.audioHandler.skipToNext());
    } else {
      unawaited(widget.stage.audioHandler.skipToPrevious());
    }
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
        horizontal: widget.isLandscape ? 14 : 4,
        vertical: 8,
      ),
      child: Center(
        child: _buildAuthenticHeadunit(
          maxWidth: widget.isLandscape ? 940 : 620,
        ),
      ),
    );
  }

  /// Solo Hero JDM Car Stereo Headunit (`chassis_pioneer_vfd.png`, 697x218)
  /// with overflow-proof VFD, rotating center dial, and bold backlit direct keys.
  Widget _buildAuthenticHeadunit({required double maxWidth}) {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;
    const cyan = Color(0xFF39F5FF);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 697.0 / 218.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final dialSize = h * 0.58;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.64),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // 1. Authentic Pioneer VFD Headunit Cutout
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: Image.asset(
                        CarStereoMedium._chassisAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 960,
                      ),
                    ),
                  ),

                  // 2. Overflow-Proof Live Dot-Matrix VFD Window (tap to cycle display)
                  Positioned(
                    left: w * 0.530,
                    top: h * 0.312,
                    width: w * 0.370,
                    height: h * 0.348,
                    child: GestureDetector(
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        setState(() => _displayMode = (_displayMode + 1) % 2);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: _buildLiveVfdWindow(),
                      ),
                    ),
                  ),

                  // 3. Large Real Rotating Volume Dial (drag = Vol, tap = Play/Pause)
                  Positioned(
                    left: w * 0.382 - dialSize / 2,
                    top: h * 0.485 - dialSize / 2,
                    width: dialSize,
                    height: dialSize,
                    child: HardwareRotaryKnob(
                      assetPath: CarStereoMedium._knobAsset,
                      value: playback.volume,
                      size: dialSize,
                      indicatorColor: cyan,
                      onTap: _togglePlayPause,
                      onChanged: (v) {
                        widget.stage.audioEngine.setVolume(v);
                        widget.stage.tactile.trigger(
                          TactileEvent.wheelTick,
                          volumeOverride: 0.35,
                        );
                      },
                    ),
                  ),

                  // 4. Clearly Emphasized Direct Hardware Keys on the Headunit Faceplate
                  // Left SRC -> Library
                  Positioned(
                    left: w * 0.044,
                    top: h * 0.58,
                    width: w * 0.078,
                    height: h * 0.22,
                    child: HardwareKeyCue(
                      label: 'LIB',
                      accent: cyan,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        widget.stage.openLibrary();
                      },
                    ),
                  ),
                  // Left 3 round blue buttons -> PREV | PLAY/PAUSE | NEXT
                  Positioned(
                    left: w * 0.128,
                    top: h * 0.36,
                    width: w * 0.056,
                    height: h * 0.24,
                    child: HardwareKeyCue(
                      icon: Icons.skip_previous_rounded,
                      accent: cyan,
                      borderRadius: 12,
                      onTap: () => _stepTrack(-1),
                    ),
                  ),
                  Positioned(
                    left: w * 0.188,
                    top: h * 0.36,
                    width: w * 0.058,
                    height: h * 0.24,
                    child: HardwareKeyCue(
                      icon: isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      accent: cyan,
                      active: isPlaying,
                      borderRadius: 12,
                      onTap: _togglePlayPause,
                    ),
                  ),
                  Positioned(
                    left: w * 0.248,
                    top: h * 0.36,
                    width: w * 0.056,
                    height: h * 0.24,
                    child: HardwareKeyCue(
                      icon: Icons.skip_next_rounded,
                      accent: cyan,
                      borderRadius: 12,
                      onTap: () => _stepTrack(1),
                    ),
                  ),

                  // Bottom VFD Function Row: PREV | PLAY | LOUD | BASS | NEXT
                  Positioned(
                    left: w * 0.532,
                    top: h * 0.68,
                    width: w * 0.072,
                    height: h * 0.20,
                    child: HardwareKeyCue(
                      icon: Icons.skip_previous_rounded,
                      accent: cyan,
                      onTap: () => _stepTrack(-1),
                    ),
                  ),
                  Positioned(
                    left: w * 0.608,
                    top: h * 0.68,
                    width: w * 0.074,
                    height: h * 0.20,
                    child: HardwareKeyCue(
                      icon: isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      accent: cyan,
                      active: isPlaying,
                      onTap: _togglePlayPause,
                    ),
                  ),
                  Positioned(
                    left: w * 0.686,
                    top: h * 0.68,
                    width: w * 0.074,
                    height: h * 0.20,
                    child: HardwareKeyCue(
                      label: 'LOUD',
                      accent: cyan,
                      active: _loudnessOn,
                      onTap: _toggleLoudness,
                    ),
                  ),
                  Positioned(
                    left: w * 0.764,
                    top: h * 0.68,
                    width: w * 0.074,
                    height: h * 0.20,
                    child: HardwareKeyCue(
                      label: 'BASS',
                      accent: cyan,
                      active: _bassBoostOn,
                      onTap: _toggleBass,
                    ),
                  ),
                  Positioned(
                    left: w * 0.842,
                    top: h * 0.68,
                    width: w * 0.072,
                    height: h * 0.20,
                    child: HardwareKeyCue(
                      icon: Icons.skip_next_rounded,
                      accent: cyan,
                      onTap: () => _stepTrack(1),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLiveVfdWindow() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;

    return Container(
      color: const Color(0xFF040D15),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isPlaying ? 'PLAY' : 'PAUSE',
                style: const TextStyle(
                  color: Color(0xFF4CF8FF),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 4),
              if (_loudnessOn)
                const Text(
                  'LD',
                  style: TextStyle(
                    color: Color(0xFFFFC14D),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                ),
              if (_bassBoostOn) ...[
                const SizedBox(width: 3),
                const Text(
                  'B+',
                  style: TextStyle(
                    color: Color(0xFF56FF9A),
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
              const Spacer(),
              Text(
                'VOL ${(playback.volume * 100).round()}',
                style: const TextStyle(
                  color: Color(0xFF4CF8FF),
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Expanded(
            child: _displayMode == 0
                ? RepaintBoundary(
                    child: ValueListenableBuilder(
                      valueListenable: widget.stage.meterListenable,
                      builder: (context, meter, _) {
                        return CustomPaint(
                          painter: _CarVfdSpectrumPainter(
                            bins: meter.fftBins,
                            isPlaying: isPlaying,
                          ),
                          child: const SizedBox.expand(),
                        );
                      },
                    ),
                  )
                : Center(
                    child: ValueListenableBuilder<Duration>(
                      valueListenable: widget.stage.positionListenable,
                      builder: (context, pos, _) {
                        return FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_fmtDuration(pos)} / ${_fmtDuration(playback.duration)}',
                            style: const TextStyle(
                              color: Color(0xFF5CF9FF),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                              fontFamily: 'monospace',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            (track?.title ?? 'NO DISC · TAP LIB').toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF9DFBFF),
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _CarVfdSpectrumPainter extends CustomPainter {
  const _CarVfdSpectrumPainter({required this.bins, required this.isPlaying});

  final List<double> bins;
  final bool isPlaying;

  static final Paint _dimPaint = Paint()..color = const Color(0xFF0E2936);
  static final Paint _litCyan = Paint()..color = const Color(0xFF39F5FF);
  static final Paint _litPeak = Paint()..color = const Color(0xFF58FF9A);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    const cols = 12;
    const rows = 5;
    final colW = size.width / cols;
    final rowH = size.height / rows;
    final gapX = math.max(1.2, colW * 0.18);
    final gapY = math.max(1.0, rowH * 0.22);

    for (var c = 0; c < cols; c++) {
      final raw = isPlaying && bins.isNotEmpty
          ? bins[(c * 2).clamp(0, bins.length - 1)]
          : 0.0;
      final level = (raw * 1.4).clamp(0.0, 1.0);
      final activeRows = (level * rows).round().clamp(0, rows);
      final x = c * colW + gapX * 0.5;
      final w = math.max(1.0, colW - gapX);

      for (var r = 0; r < rows; r++) {
        final fromBottom = rows - 1 - r;
        final lit = fromBottom < activeRows;
        final y = r * rowH + gapY * 0.5;
        final h = math.max(1.0, rowH - gapY);
        final paint = lit
            ? (fromBottom == rows - 1 ? _litPeak : _litCyan)
            : _dimPaint;
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CarVfdSpectrumPainter oldDelegate) =>
      oldDelegate.isPlaying != isPlaying || oldDelegate.bins != bins;
}
