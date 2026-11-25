import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';

/// Wave 2 Medium 4: JDM Car Stereo Pro-Deck (Late 1990s / Early 2000s).
///
/// Built via true paper layering on top of authentic Pinterest hardware cutouts:
/// - `chassis_pioneer_vfd.png` (front-facing headunit bezel, glowing blue dial & keys)
/// - `knob_car_dial.png` (machined black knurled rotary potentiometer)
/// - `texture_dark_gunmetal_brushed.jpg` (dashboard console mounting plate)
/// - Live 12-band VFD spectrum driven via scoped `ValueListenableBuilder` + `RepaintBoundary`
class CarStereoMedium extends MediumDefinition {
  const CarStereoMedium();

  static const String _chassisAsset =
      'assets/mediums/car_stereo/chassis_pioneer_vfd.png';
  static const String _knobAsset =
      'assets/mediums/car_stereo/knob_car_dial.png';
  static const String _dashTexture =
      'assets/mediums/car_stereo/texture_dark_gunmetal_brushed.jpg';

  static const DspProfile loudCabinProfile = DspProfile(
    id: 'car_stereo_loud',
    name: 'Car Stereo Cabin Loudness',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 14500,
    biquadResonance: 0.72,
    biquadWet: 0.35,
    eqEnabled: true,
    eqBassGain: 1.48,
    eqMidGain: 0.90,
    eqTrebleGain: 1.32,
    bassBoostEnabled: true,
    bassBoostAmount: 5.5,
    bassBoostWet: 0.65,
    reverbEnabled: true,
    reverbRoomSize: 0.25,
    reverbDamp: 0.78,
    reverbWidth: 0.90,
    reverbWet: 0.20,
    saturationEnabled: true,
    saturationAmount: 0.14,
    saturationWet: 0.28,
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
  String get audioCharacterLabel => 'Cabin acoustics · Punchy dash EQ';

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
  final ValueNotifier<double> _knobAngle = ValueNotifier<double>(0.0);
  double _lastPanAngle = 0.0;
  bool _loudnessOn = false;
  bool _bassBoostOn = false;
  int _activePreset = 1;
  int _displayMode = 0; // 0 = VFD Spectrum + Track, 1 = Large Time + Meter

  @override
  void dispose() {
    _knobAngle.dispose();
    super.dispose();
  }

  void _onKnobPanStart(DragStartDetails details, Offset center) {
    final offset = details.localPosition - center;
    _lastPanAngle = math.atan2(offset.dy, offset.dx);
  }

  void _onKnobPanUpdate(DragUpdateDetails details, Offset center) {
    final offset = details.localPosition - center;
    final currentAngle = math.atan2(offset.dy, offset.dx);
    double delta = currentAngle - _lastPanAngle;

    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    _lastPanAngle = currentAngle;
    _knobAngle.value += delta;

    final currentVol = widget.stage.playback.volume;
    final newVol = (currentVol + delta / (2 * math.pi) * 0.45).clamp(0.0, 1.0);
    if ((newVol - currentVol).abs() > 0.015) {
      widget.stage.audioEngine.setVolume(newVol);
      widget.stage.tactile.trigger(TactileEvent.wheelTick);
    }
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
        bassBoostEnabled: _bassBoostOn,
        bassBoostAmount: _bassBoostOn ? 7.0 : 2.5,
        bassBoostWet: _bassBoostOn ? 0.75 : 0.35,
      ),
    );
  }

  void _selectPreset(int presetNum) {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _activePreset = presetNum);
    final queue = widget.stage.playback.queue;
    if (queue.isNotEmpty) {
      final targetIndex = (presetNum - 1) % queue.length;
      unawaited(widget.stage.audioHandler.skipToQueueItem(targetIndex));
    }
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape
        ? _buildLandscapeLayout()
        : _buildPortraitLayout();
  }

  Widget _buildLandscapeLayout() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: _buildAuthenticHeadunit(maxWidth: 880),
            ),
          ),
          const SizedBox(height: 8),
          _buildPresetStrip(compact: true),
        ],
      ),
    );
  }

  Widget _buildPortraitLayout() {
    final isPlaying = widget.stage.playback.isPlaying;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top: Real JDM Headunit Plate with Live Paper-Layered VFD & Dial
          _buildAuthenticHeadunit(maxWidth: 520),
          const SizedBox(height: 12),
          _buildPresetStrip(compact: false),
          const SizedBox(height: 12),
          // Lower Dash Console: Real Knurled Rotary Potentiometer Cutout + Tactile Controls
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    CarStereoMedium._dashTexture,
                    fit: BoxFit.cover,
                    cacheWidth: 640,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DashPillSwitch(
                                  label: 'LOUD',
                                  active: _loudnessOn,
                                  onTap: _toggleLoudness,
                                ),
                                const SizedBox(height: 10),
                                _DashPillSwitch(
                                  label: 'BASS+',
                                  active: _bassBoostOn,
                                  onTap: _toggleBass,
                                ),
                              ],
                            ),
                            _buildRotaryKnobCutout(size: 118),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DashPillSwitch(
                                  label: 'SRC',
                                  active: true,
                                  onTap: () {
                                    widget.stage.tactile.trigger(
                                      TactileEvent.click,
                                    );
                                    widget.stage.openLibrary();
                                  },
                                ),
                                const SizedBox(height: 10),
                                _DashPillSwitch(
                                  label: 'DISP',
                                  active: _displayMode == 1,
                                  onTap: () {
                                    widget.stage.tactile.trigger(
                                      TactileEvent.click,
                                    );
                                    setState(
                                      () => _displayMode = (_displayMode + 1) % 2,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _DashTransportKey(
                              icon: Icons.skip_previous,
                              label: 'SEEK -',
                              onTap: () {
                                widget.stage.tactile.trigger(
                                  TactileEvent.click,
                                );
                                unawaited(
                                  widget.stage.audioHandler.skipToPrevious(),
                                );
                              },
                            ),
                            _DashTransportKey(
                              icon: isPlaying ? Icons.pause : Icons.play_arrow,
                              label: isPlaying ? 'PAUSE' : 'PLAY',
                              prominent: true,
                              onTap: _togglePlayPause,
                            ),
                            _DashTransportKey(
                              icon: Icons.skip_next,
                              label: 'SEEK +',
                              onTap: () {
                                widget.stage.tactile.trigger(
                                  TactileEvent.click,
                                );
                                unawaited(
                                  widget.stage.audioHandler.skipToNext(),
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
          ),
        ],
      ),
    );
  }

  /// Authentic JDM Car Stereo Headunit (`chassis_pioneer_vfd.png`, 697x218)
  /// with paper-layered live VFD display, interactive glowing blue rotary dial,
  /// and hardware button hitboxes mapped directly onto the photographed chassis.
  Widget _buildAuthenticHeadunit({required double maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 697.0 / 218.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final dialSize = h * 0.64;

            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Layer 1: Authentic Pinterest Car Stereo Headunit Cutout
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: Image.asset(
                        CarStereoMedium._chassisAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 960,
                      ),
                    ),
                  ),

                  // Layer 2: Live VFD Display mounted cleanly inside the real VFD window
                  Positioned(
                    left: w * 0.530,
                    top: h * 0.315,
                    width: w * 0.370,
                    height: h * 0.340,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: _buildLiveVfdWindow(),
                    ),
                  ),

                  // Layer 3: Interactive Rotary Dial over the real blue-ringed spun dial
                  Positioned(
                    left: w * 0.382 - dialSize / 2,
                    top: h * 0.485 - dialSize / 2,
                    width: dialSize,
                    height: dialSize,
                    child: GestureDetector(
                      onTap: _togglePlayPause,
                      onPanStart: (d) => _onKnobPanStart(
                        d,
                        Offset(dialSize / 2, dialSize / 2),
                      ),
                      onPanUpdate: (d) => _onKnobPanUpdate(
                        d,
                        Offset(dialSize / 2, dialSize / 2),
                      ),
                      child: RepaintBoundary(
                        child: ValueListenableBuilder<double>(
                          valueListenable: _knobAngle,
                          builder: (context, angle, _) => Transform.rotate(
                            angle: angle,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                margin: EdgeInsets.only(top: dialSize * 0.12),
                                width: 3,
                                height: dialSize * 0.18,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF39D5FF),
                                  borderRadius: BorderRadius.circular(2),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFF39D5FF),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Layer 4: Hardware Touch Hitboxes directly over real photographed buttons
                  // SRC button (bottom left blue key)
                  Positioned(
                    left: w * 0.055,
                    top: h * 0.62,
                    width: w * 0.048,
                    height: h * 0.16,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        widget.stage.openLibrary();
                      },
                    ),
                  ),
                  // DISP button (middle left round blue key)
                  Positioned(
                    left: w * 0.155,
                    top: h * 0.40,
                    width: w * 0.052,
                    height: h * 0.18,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        setState(() => _displayMode = (_displayMode + 1) % 2);
                      },
                    ),
                  ),
                  // BAND (Prev) / ENT (Play-Pause) / EQ (Loudness) / EQ-EX (Bass+) / OPEN (Next)
                  Positioned(
                    left: w * 0.545,
                    top: h * 0.71,
                    width: w * 0.055,
                    height: h * 0.15,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        unawaited(widget.stage.audioHandler.skipToPrevious());
                      },
                    ),
                  ),
                  Positioned(
                    left: w * 0.622,
                    top: h * 0.71,
                    width: w * 0.055,
                    height: h * 0.15,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _togglePlayPause,
                    ),
                  ),
                  Positioned(
                    left: w * 0.695,
                    top: h * 0.71,
                    width: w * 0.055,
                    height: h * 0.15,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleLoudness,
                    ),
                  ),
                  Positioned(
                    left: w * 0.768,
                    top: h * 0.71,
                    width: w * 0.058,
                    height: h * 0.15,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleBass,
                    ),
                  ),
                  Positioned(
                    left: w * 0.840,
                    top: h * 0.71,
                    width: w * 0.055,
                    height: h * 0.15,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        unawaited(widget.stage.audioHandler.skipToNext());
                      },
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
    final volPct = (playback.volume * 100).round();

    return Container(
      color: const Color(0xFF040A12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                isPlaying ? 'PLAY' : 'PAUS',
                style: const TextStyle(
                  color: Color(0xFF39F5FF),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 5),
              if (_loudnessOn)
                const Text(
                  'LOUD',
                  style: TextStyle(
                    color: Color(0xFFFFB84D),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              const Spacer(),
              Text(
                'VOL $volPct',
                style: const TextStyle(
                  color: Color(0xFF7BE8FF),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Expanded(
            child: _displayMode == 1
                ? Center(
                    child: ValueListenableBuilder<Duration>(
                      valueListenable: widget.stage.positionListenable,
                      builder: (context, pos, _) => Text(
                        _fmtDuration(pos),
                        style: const TextStyle(
                          color: Color(0xFF39F5FF),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  )
                : RepaintBoundary(
                    child: ValueListenableBuilder(
                      valueListenable: widget.stage.meterListenable,
                      builder: (context, meter, _) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(12, (i) {
                            final binVal = isPlaying
                                ? meter.fftBins[(i * 2).clamp(0, 31)]
                                : 0.08;
                            final segs = (binVal * 6).round().clamp(1, 6);
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 0.8,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: List.generate(6, (s) {
                                    final idx = 5 - s;
                                    final lit = idx < segs;
                                    return Container(
                                      height: 2.2,
                                      margin: const EdgeInsets.only(top: 1),
                                      color: lit
                                          ? (idx >= 4
                                                ? const Color(0xFFFF5C8A)
                                                : const Color(0xFF28E7FF))
                                          : const Color(0xFF0E2333),
                                    );
                                  }),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            (track?.title ?? 'LOAD TRACK').toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF9DF6FF),
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRotaryKnobCutout({required double size}) {
    final volPct = (widget.stage.playback.volume * 100).round();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _togglePlayPause,
          onPanStart: (d) => _onKnobPanStart(d, Offset(size / 2, size / 2)),
          onPanUpdate: (d) => _onKnobPanUpdate(d, Offset(size / 2, size / 2)),
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF28D8A3).withValues(alpha: 0.45),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF28D8A3).withValues(alpha: 0.2),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
                RepaintBoundary(
                  child: ValueListenableBuilder<double>(
                    valueListenable: _knobAngle,
                    builder: (context, angle, knobChild) =>
                        Transform.rotate(angle: angle, child: knobChild),
                    child: ClipOval(
                      child: Image.asset(
                        CarStereoMedium._knobAsset,
                        width: size * 0.90,
                        height: size * 0.90,
                        fit: BoxFit.cover,
                        cacheWidth: 256,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'VOL $volPct%',
          style: const TextStyle(
            color: Color(0xFF9BE7FF),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _buildPresetStrip({required bool compact}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (idx) {
        final preset = idx + 1;
        final active = _activePreset == preset;
        return Expanded(
          child: GestureDetector(
            onTap: () => _selectPreset(preset),
            child: Container(
              height: compact ? 28 : 34,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF143140)
                    : const Color(0xFF1A1E25),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: active
                      ? const Color(0xFF28E7FF)
                      : const Color(0xFF343B47),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '$preset',
                style: TextStyle(
                  color: active
                      ? const Color(0xFF7BE8FF)
                      : const Color(0xFF8C94A3),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _DashPillSwitch extends StatelessWidget {
  const _DashPillSwitch({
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
      onTap: onTap,
      child: Container(
        width: 72,
        height: 32,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF12303D) : const Color(0xFF181C22),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF28E7FF) : const Color(0xFF3A414E),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF7BE8FF) : const Color(0xFF9EA6B5),
            fontSize: 10,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}

class _DashTransportKey extends StatelessWidget {
  const _DashTransportKey({
    required this.icon,
    required this.label,
    required this.onTap,
    this.prominent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: prominent ? 22 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: prominent ? const Color(0xFF133642) : const Color(0xFF1A1F27),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: prominent
                ? const Color(0xFF28E7FF)
                : const Color(0xFF38404D),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: prominent
                  ? const Color(0xFF7BE8FF)
                  : const Color(0xFFD1D7E2),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: prominent
                    ? const Color(0xFF9DF6FF)
                    : const Color(0xFFAEB6C5),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
