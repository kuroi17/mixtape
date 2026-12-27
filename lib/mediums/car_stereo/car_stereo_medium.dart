import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 2 Medium 4: JDM Car Stereo Pro-Deck (Late 1990s / Early 2000s).
///
/// 100% pure floating authentic hardware (zero fake lower dashboard boxes, zero
/// VFD overflow):
/// - `chassis_pioneer_vfd.png` with overflow-proof CustomPainter dot-matrix VFD,
///   real rotating `knob_car_dial.png` overlaid directly on the circular dial,
///   and backlit interactive hitboxes on every real headunit key.
/// - Portrait pairs cleanly with the authentic Pinterest Pioneer wireless car
///   remote cutout (`car_remote_cutout.png`) for comfortable vertical thumb use.
class CarStereoMedium extends MediumDefinition {
  const CarStereoMedium();

  static const String _chassisAsset =
      'assets/mediums/car_stereo/chassis_pioneer_vfd.png';
  static const String _knobAsset =
      'assets/mediums/car_stereo/knob_car_dial.png';
  static const String _remoteAsset =
      'assets/mediums/car_stereo/car_remote_cutout.png';

  static const DspProfile loudCabinProfile = DspProfile(
    id: 'car_stereo_loud',
    name: 'Car Stereo Cabin Loudness',
    eqEnabled: true,
    eqBassGain: 1.95,
    eqMidGain: 0.70,
    eqTrebleGain: 1.42,
    bassBoostEnabled: true,
    bassBoostAmount: 6.5,
    bassBoostWet: 0.85,
    reverbEnabled: true,
    reverbRoomSize: 0.24,
    reverbDamp: 0.78,
    reverbWidth: 0.90,
    reverbWet: 0.24,
    echoEnabled: true,
    echoDelaySec: 0.032,
    echoDecay: 0.18,
    echoWet: 0.16,
    saturationEnabled: true,
    saturationAmount: 0.20,
    saturationWet: 0.34,
  );

  @override
  String get id => 'car_stereo';

  @override
  String get name => 'Car Stereo';

  @override
  String get eraLabel => '1990s–2000s Dash';

  @override
  String get shortDescription =>
      'Authentic JDM head unit with live VFD spectrum, rotary volume dial & cabin EQ.';

  @override
  String get audioCharacterLabel => 'Deep cabin sub-bass · Crisp dash tweeters';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.directions_car_filled;

  @override
  Color get accentColor => const Color(0xFF28D8A3);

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
  bool _loudnessOn = false;
  bool _bassBoostOn = false;
  bool _attenuated = false;
  double _preAttVolume = 0.85;
  int _displayMode = 0; // 0 = VFD Spectrum + Track, 1 = Large Time
  String? _pressedKey;

  void _flashKey(String id) {
    setState(() => _pressedKey = id);
    Timer(const Duration(milliseconds: 140), () {
      if (mounted && _pressedKey == id) setState(() => _pressedKey = null);
    });
  }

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
    widget.stage.audioEngine.applyDspProfile(
      _loudnessOn ? CarStereoMedium.loudCabinProfile : DspPresets.carStereo,
    );
  }

  void _toggleBass() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _bassBoostOn = !_bassBoostOn);
    final current = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      current.copyWith(
        bassBoostEnabled: true,
        bassBoostAmount: _bassBoostOn ? 7.5 : 4.5,
        bassBoostWet: _bassBoostOn ? 0.90 : 0.72,
      ),
    );
  }

  void _toggleAttenuate() {
    widget.stage.tactile.trigger(TactileEvent.click);
    if (_attenuated) {
      setState(() => _attenuated = false);
      widget.stage.audioEngine.setVolume(_preAttVolume);
    } else {
      _preAttVolume = widget.stage.playback.volume.clamp(0.2, 1.0);
      setState(() => _attenuated = true);
      widget.stage.audioEngine.setVolume(0.15);
    }
  }

  void _adjustVolume(double delta) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    setState(() => _attenuated = false);
    final next = (widget.stage.playback.volume + delta).clamp(0.0, 1.0);
    widget.stage.audioEngine.setVolume(next);
  }

  void _stepPreset(int delta) {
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
    if (widget.isLandscape) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Center(child: _buildAuthenticHeadunit(maxWidth: 920)),
      );
    }

    // Vertical (Portrait): Floating full-width Headunit + Authentic Pioneer IR Remote below
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: Column(
        children: [
          _buildAuthenticHeadunit(maxWidth: 540),
          const SizedBox(height: 18),
          Expanded(
            child: Center(child: _buildAuthenticCarRemote()),
          ),
        ],
      ),
    );
  }

  /// Authentic JDM Car Stereo Headunit (`chassis_pioneer_vfd.png`, 697x218)
  /// with overflow-proof CustomPainter VFD, real rotating knob directly on the
  /// circular dial, and interactive touch zones over every real headunit button.
  Widget _buildAuthenticHeadunit({required double maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 697.0 / 218.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final dialSize = h * 0.56;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.60),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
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

                  // 2. Overflow-Proof Live Dot-Matrix VFD Window
                  Positioned(
                    left: w * 0.530,
                    top: h * 0.312,
                    width: w * 0.370,
                    height: h * 0.348,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: _buildLiveVfdWindow(),
                    ),
                  ),

                  // 3. Real Rotating Knob Cutout mounted dead-center on the headunit dial
                  Positioned(
                    left: w * 0.382 - dialSize / 2,
                    top: h * 0.485 - dialSize / 2,
                    width: dialSize,
                    height: dialSize,
                    child: HardwareRotaryKnob(
                      assetPath: CarStereoMedium._knobAsset,
                      value: widget.stage.playback.volume,
                      size: dialSize,
                      indicatorColor: const Color(0xFF39F5FF),
                      onTap: _togglePlayPause,
                      onChanged: (v) {
                        setState(() => _attenuated = false);
                        widget.stage.audioEngine.setVolume(v);
                        widget.stage.tactile.trigger(
                          TactileEvent.wheelTick,
                          volumeOverride: 0.35,
                        );
                      },
                    ),
                  ),

                  // 4. Direct Hardware Button Hitboxes with subtle cyan LED press flash
                  _headunitHit(
                    id: 'src',
                    left: w * 0.050,
                    top: h * 0.60,
                    width: w * 0.058,
                    height: h * 0.19,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      widget.stage.openLibrary();
                    },
                  ),
                  _headunitHit(
                    id: 'disp',
                    left: w * 0.148,
                    top: h * 0.38,
                    width: w * 0.062,
                    height: h * 0.21,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      setState(() => _displayMode = (_displayMode + 1) % 2);
                    },
                  ),
                  _headunitHit(
                    id: 'band',
                    left: w * 0.540,
                    top: h * 0.69,
                    width: w * 0.064,
                    height: h * 0.18,
                    onTap: () => _stepPreset(-1),
                  ),
                  _headunitHit(
                    id: 'ent',
                    left: w * 0.618,
                    top: h * 0.69,
                    width: w * 0.064,
                    height: h * 0.18,
                    onTap: _togglePlayPause,
                  ),
                  _headunitHit(
                    id: 'eq',
                    left: w * 0.692,
                    top: h * 0.69,
                    width: w * 0.064,
                    height: h * 0.18,
                    active: _loudnessOn,
                    onTap: _toggleLoudness,
                  ),
                  _headunitHit(
                    id: 'eqex',
                    left: w * 0.764,
                    top: h * 0.69,
                    width: w * 0.066,
                    height: h * 0.18,
                    active: _bassBoostOn,
                    onTap: _toggleBass,
                  ),
                  _headunitHit(
                    id: 'open',
                    left: w * 0.836,
                    top: h * 0.69,
                    width: w * 0.064,
                    height: h * 0.18,
                    onTap: () => _stepPreset(1),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _headunitHit({
    required String id,
    required double left,
    required double top,
    required double width,
    required double height,
    required VoidCallback onTap,
    bool active = false,
  }) {
    final lit = _pressedKey == id || active;
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _flashKey(id);
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: lit
                ? const Color(0xFF39F5FF).withValues(alpha: 0.22)
                : Colors.transparent,
            border: lit
                ? Border.all(
                    color: const Color(0xFF39F5FF).withValues(alpha: 0.65),
                    width: 1,
                  )
                : null,
          ),
        ),
      ),
    );
  }

  /// Authentic Pioneer CXC5719 Wireless Car Remote Cutout (`297x523`) with
  /// direct tactile button mapping for vertical phone control.
  Widget _buildAuthenticCarRemote() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 340),
      child: AspectRatio(
        aspectRatio: 297.0 / 523.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: Image.asset(
                        CarStereoMedium._remoteAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 420,
                      ),
                    ),
                  ),
                  // VOLUME - / +
                  _remoteHit('vol-', w * 0.12, h * 0.12, w * 0.26, h * 0.11, () => _adjustVolume(-0.08)),
                  _remoteHit('vol+', w * 0.62, h * 0.12, w * 0.26, h * 0.11, () => _adjustVolume(0.08)),
                  // B (ESCAPE -> Clean/DSP) & ATT (Mute/Dim)
                  _remoteHit('att', w * 0.64, h * 0.26, w * 0.22, h * 0.10, _toggleAttenuate),
                  // D-Pad: UP / DOWN / PREV / NEXT / SELECT (Play/Pause)
                  _remoteHit('up', w * 0.38, h * 0.26, w * 0.24, h * 0.10, () => _stepPreset(-1)),
                  _remoteHit('prev', w * 0.13, h * 0.38, w * 0.25, h * 0.10, () => _stepPreset(-1)),
                  _remoteHit('sel', w * 0.38, h * 0.38, w * 0.24, h * 0.10, _togglePlayPause),
                  _remoteHit('next', w * 0.62, h * 0.38, w * 0.25, h * 0.10, () => _stepPreset(1)),
                  _remoteHit('dn', w * 0.38, h * 0.50, w * 0.24, h * 0.10, () => _stepPreset(1)),
                  // F (FUNCTION -> BASS+) & A (AUDIO -> LOUD)
                  _remoteHit('func', w * 0.13, h * 0.51, w * 0.23, h * 0.10, _toggleBass),
                  _remoteHit('audio', w * 0.64, h * 0.51, w * 0.23, h * 0.10, _toggleLoudness),
                  // Bottom Row: SRC (Library), PAUSE/PLAY, DISP
                  _remoteHit('rsrc', w * 0.11, h * 0.63, w * 0.25, h * 0.12, () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    widget.stage.openLibrary();
                  }),
                  _remoteHit('rplay', w * 0.38, h * 0.63, w * 0.24, h * 0.12, _togglePlayPause),
                  _remoteHit('rdisp', w * 0.64, h * 0.63, w * 0.25, h * 0.12, () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    setState(() => _displayMode = (_displayMode + 1) % 2);
                  }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _remoteHit(
    String id,
    double left,
    double top,
    double width,
    double height,
    VoidCallback onTap,
  ) {
    final pressed = _pressedKey == id;
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _flashKey(id);
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: pressed
                ? const Color(0xFF39F5FF).withValues(alpha: 0.28)
                : Colors.transparent,
          ),
        ),
      ),
    );
  }

  /// Overflow-proof VFD Display rendered with FittedBox + CustomPainter spectrum.
  Widget _buildLiveVfdWindow() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;
    final volPct = (playback.volume * 100).round();

    return Container(
      color: const Color(0xFF040A12),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      child: LayoutBuilder(
        builder: (context, box) {
          final tiny = box.maxHeight < 44;
          final headerFs = tiny ? 6.5 : 8.5;
          final titleFs = tiny ? 7.0 : 9.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    isPlaying ? 'PLAY' : 'PAUS',
                    style: TextStyle(
                      color: const Color(0xFF39F5FF),
                      fontSize: headerFs,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                      height: 1.0,
                    ),
                  ),
                  if (_loudnessOn || _bassBoostOn || _attenuated) ...[
                    const SizedBox(width: 4),
                    Text(
                      _attenuated
                          ? 'ATT'
                          : _loudnessOn
                          ? 'LOUD'
                          : 'BASS+',
                      style: TextStyle(
                        color: const Color(0xFFFFB84D),
                        fontSize: headerFs,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                        height: 1.0,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    'VOL $volPct',
                    style: TextStyle(
                      color: const Color(0xFF7BE8FF),
                      fontSize: headerFs,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Expanded(
                child: _displayMode == 1
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ValueListenableBuilder<Duration>(
                          valueListenable: widget.stage.positionListenable,
                          builder: (context, pos, _) => Text(
                            _fmtDuration(pos),
                            style: const TextStyle(
                              color: Color(0xFF39F5FF),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              fontFamily: 'monospace',
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      )
                    : RepaintBoundary(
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
                      ),
              ),
              const SizedBox(height: 1),
              Text(
                (track?.title ?? 'LOAD TRACK').toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFF9DF6FF),
                  fontSize: titleFs,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                  height: 1.05,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CarVfdSpectrumPainter extends CustomPainter {
  const _CarVfdSpectrumPainter({required this.bins, required this.isPlaying});

  final Float32List bins;
  final bool isPlaying;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const cols = 12;
    const rows = 5;
    final colW = size.width / cols;
    final rowH = size.height / rows;
    final cyan = Paint()..color = const Color(0xFF28E7FF);
    final peak = Paint()..color = const Color(0xFFFF5C8A);
    final dim = Paint()..color = const Color(0xFF0E2333);

    for (var c = 0; c < cols; c++) {
      final raw = isPlaying ? bins[(c * 2).clamp(0, bins.length - 1)] : 0.08;
      final lit = (raw * rows).round().clamp(isPlaying ? 1 : 0, rows);
      for (var r = 0; r < rows; r++) {
        final idx = rows - 1 - r;
        final rect = Rect.fromLTWH(
          c * colW + 1,
          r * rowH + 0.8,
          (colW - 2).clamp(1.0, colW),
          (rowH - 1.4).clamp(1.0, rowH),
        );
        final isLit = idx < lit;
        canvas.drawRect(rect, isLit ? (idx >= rows - 1 ? peak : cyan) : dim);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CarVfdSpectrumPainter oldDelegate) => true;
}
