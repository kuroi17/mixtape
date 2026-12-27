import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 2 Medium 5: 1980s Silver Twin-Speaker Radio Boombox.
///
/// 100% pure floating authentic boombox hardware (zero bottom Flutter box or
/// slider!): pulsing twin real `woofer_cone.png` drivers, draggable glowing red
/// tuning needle + live frequency readout right inside the radio scale glass,
/// real rotating TONE & VOLUME knobs mounted directly over the boombox dials,
/// clickable FM/AM switch, and depressing mechanical chrome piano keys.
class RadioBoomboxMedium extends MediumDefinition {
  const RadioBoomboxMedium();

  static const String _boomboxBodyAsset =
      'assets/mediums/radio_boombox/boombox_body_cutout.png';
  static const String _wooferAsset =
      'assets/mediums/radio_boombox/woofer_cone.png';
  static const String _knobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

  @override
  String get id => 'radio_boombox';

  @override
  String get name => 'Radio / Boombox';

  @override
  String get eraLabel => 'AM / FM Tuner';

  @override
  String get shortDescription =>
      'Authentic 1980s silver boombox with pulsing twin woofers & analog tuner.';

  @override
  String get audioCharacterLabel => 'FM twin-cone punch / AM narrow static';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.radio;

  @override
  Color get accentColor => const Color(0xFFE86452);

  @override
  DspProfile get defaultDspProfile => DspPresets.radioFm;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _RadioBoomboxStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _RadioBoomboxStage(stage: stage, isLandscape: true);
  }
}

class _RadioBoomboxStage extends StatefulWidget {
  const _RadioBoomboxStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_RadioBoomboxStage> createState() => _RadioBoomboxStageState();
}

class _RadioBoomboxStageState extends State<_RadioBoomboxStage> {
  bool _isAmMode = false;
  double _tuningPosition = 0.45;
  double _toneBright = 0.5;
  String? _pressedKey;
  Timer? _staticBurstTimer;

  void _flashKey(String id) {
    setState(() => _pressedKey = id);
    Timer(const Duration(milliseconds: 140), () {
      if (mounted && _pressedKey == id) setState(() => _pressedKey = null);
    });
  }

  void _toggleBand(bool amMode) {
    if (_isAmMode == amMode) return;
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() => _isAmMode = amMode);
    widget.stage.audioEngine.applyDspProfile(
      _isAmMode ? DspPresets.radioAm : DspPresets.radioFm,
    );
  }

  void _setTone(double val) {
    setState(() => _toneBright = val);
    widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.28);
    widget.stage.audioEngine.updateLiveDsp(
      (current) => current.copyWith(
        eqEnabled: true,
        eqTrebleGain: 0.5 + val * 1.0,
        eqBassGain: 1.4 - val * 0.45,
      ),
    );
  }

  void _onTuningDrag(double newPos) {
    final clamped = newPos.clamp(0.0, 1.0);
    setState(() => _tuningPosition = clamped);
    widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.35);
    _triggerTuningStatic();

    final queue = widget.stage.playback.queue;
    if (queue.isNotEmpty) {
      final targetIndex = (clamped * queue.length).floor().clamp(
        0,
        queue.length - 1,
      );
      if (targetIndex != widget.stage.playback.currentIndex) {
        unawaited(widget.stage.audioHandler.skipToQueueItem(targetIndex));
      }
    }
  }

  void _triggerTuningStatic() {
    _staticBurstTimer?.cancel();
    final currentProfile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      currentProfile.copyWith(
        ambientTexture: AmbientTextureId.radioStatic,
        ambientVolume: 0.32,
      ),
    );

    _staticBurstTimer = Timer(const Duration(milliseconds: 350), () {
      _staticBurstTimer = null;
      if (mounted) {
        final profile = widget.stage.dsp.profile;
        widget.stage.audioEngine.applyDspProfile(
          profile.copyWith(
            ambientTexture: AmbientTextureId.radioStatic,
            ambientVolume: _isAmMode ? 0.24 : 0.08,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _staticBurstTimer?.cancel();
    super.dispose();
  }

  String get _frequencyReadout {
    if (_isAmMode) {
      final khz = (550 + _tuningPosition * 1050).round();
      return 'AM $khz kHz';
    }
    final mhz = (88.0 + _tuningPosition * 20.0).toStringAsFixed(1);
    return 'FM $mhz MHz';
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.stage.playback.currentTrack;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        10,
        widget.isLandscape ? 4 : 8,
        10,
        widget.isLandscape ? 8 : 16,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: _buildAuthenticBoombox(
                maxWidth: widget.isLandscape ? 840 : 540,
              ),
            ),
            if (!widget.isLandscape) ...[
              const SizedBox(height: 16),
              // Clean floating station + track caption directly on cassette wall (no box!)
              Text(
                '$_frequencyReadout  ·  ${track?.title ?? 'Slide red needle to tune'}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFF2ECE1),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  shadows: [Shadow(color: Colors.black, blurRadius: 12)],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Authentic 1980s Silver Boombox (`boombox_body_cutout.png`, 786x504)
  Widget _buildAuthenticBoombox({required double maxWidth}) {
    final isPlaying = widget.stage.playback.isPlaying;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 786.0 / 504.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final wooferDia = w * 0.285;
            final dialSize = h * 0.105;

            return Container(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.52),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Layer 1: Authentic Pinterest Boombox Transparent Cutout
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: Image.asset(
                        RadioBoomboxMedium._boomboxBodyAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 960,
                      ),
                    ),
                  ),

                  // Layer 2: Live Bass-Pulsing Twin Real Woofer Cones
                  Positioned(
                    left: w * 0.024,
                    top: h * 0.492,
                    width: wooferDia,
                    height: wooferDia,
                    child: _PulsingWooferLayer(
                      meterListenable: widget.stage.meterListenable,
                      isPlaying: isPlaying,
                      isRight: false,
                    ),
                  ),
                  Positioned(
                    left: w * 0.631,
                    top: h * 0.492,
                    width: wooferDia,
                    height: wooferDia,
                    child: _PulsingWooferLayer(
                      meterListenable: widget.stage.meterListenable,
                      isPlaying: isPlaying,
                      isRight: true,
                    ),
                  ),

                  // Layer 3: Draggable Red/Amber Tuning Needle + Band Glow inside real tuner glass
                  Positioned(
                    left: w * 0.080,
                    top: h * 0.190,
                    width: w * 0.785,
                    height: h * 0.115,
                    child: LayoutBuilder(
                      builder: (context, rail) {
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onHorizontalDragUpdate: (d) {
                            _onTuningDrag(d.localPosition.dx / rail.maxWidth);
                          },
                          onTapDown: (d) {
                            _onTuningDrag(d.localPosition.dx / rail.maxWidth);
                          },
                          child: Stack(
                            children: [
                              Positioned(
                                left: (_tuningPosition * (rail.maxWidth - 4))
                                    .clamp(0.0, rail.maxWidth - 4),
                                top: 0,
                                bottom: 0,
                                width: 3.5,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF3B2F),
                                    borderRadius: BorderRadius.circular(2),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFFFF6D3A),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 6,
                                top: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Text(
                                    _isAmMode ? 'AM' : 'FM STEREO',
                                    style: TextStyle(
                                      color: _isAmMode
                                          ? const Color(0xFFFFB84D)
                                          : const Color(0xFF4BFF8C),
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Layer 4: Real Rotating TONE & VOLUME Knobs overlaid on boombox dials!
                  Positioned(
                    left: w * 0.343 - dialSize / 2,
                    top: h * 0.390 - dialSize / 2,
                    width: dialSize,
                    height: dialSize,
                    child: HardwareRotaryKnob(
                      assetPath: RadioBoomboxMedium._knobAsset,
                      value: _toneBright,
                      size: dialSize,
                      indicatorColor: const Color(0xFFFF6D3A),
                      onChanged: _setTone,
                    ),
                  ),
                  Positioned(
                    left: w * 0.474 - dialSize / 2,
                    top: h * 0.390 - dialSize / 2,
                    width: dialSize,
                    height: dialSize,
                    child: HardwareRotaryKnob(
                      assetPath: RadioBoomboxMedium._knobAsset,
                      value: widget.stage.playback.volume,
                      size: dialSize,
                      indicatorColor: const Color(0xFF34E57A),
                      onChanged: (v) {
                        widget.stage.audioEngine.setVolume(v);
                        widget.stage.tactile.trigger(
                          TactileEvent.wheelTick,
                          volumeOverride: 0.3,
                        );
                      },
                    ),
                  ),

                  // Layer 5: Clickable FM / AM Mode Toggle Switch on real boombox faceplate
                  Positioned(
                    left: w * 0.585,
                    top: h * 0.34,
                    width: w * 0.10,
                    height: h * 0.11,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _toggleBand(!_isAmMode),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isAmMode
                                ? const Color(0xFFFFA826)
                                : const Color(0xFF34E57A),
                            boxShadow: [
                              BoxShadow(
                                color: _isAmMode
                                    ? const Color(0xFFFFA826)
                                    : const Color(0xFF34E57A),
                                blurRadius: 5,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Center Cassette Door tap -> Library
                  Positioned(
                    left: w * 0.34,
                    top: h * 0.55,
                    width: w * 0.26,
                    height: h * 0.24,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.stage.tactile.trigger(
                          TactileEvent.cassetteClunk,
                        );
                        widget.stage.openLibrary();
                      },
                    ),
                  ),

                  // Mechanical Chrome Piano Keys row with visible depressed press feedback
                  Positioned(
                    left: w * 0.335,
                    top: h * 0.855,
                    width: w * 0.265,
                    height: h * 0.125,
                    child: Row(
                      children: [
                        _pianoHit('play', flex: 2, active: isPlaying, onTap: () {
                          widget.stage.tactile.trigger(
                            TactileEvent.cassetteClunk,
                          );
                          unawaited(widget.stage.audioHandler.play());
                        }),
                        _pianoHit('rew', onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToPrevious());
                        }),
                        _pianoHit('ff', onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToNext());
                        }),
                        _pianoHit('eject', onTap: () {
                          widget.stage.tactile.trigger(
                            TactileEvent.cassetteClunk,
                          );
                          widget.stage.openLibrary();
                        }),
                        _pianoHit('pause', active: !isPlaying, onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          if (isPlaying) {
                            unawaited(widget.stage.audioHandler.pause());
                          } else {
                            unawaited(widget.stage.audioHandler.play());
                          }
                        }),
                      ],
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

  Widget _pianoHit(
    String id, {
    int flex = 1,
    bool active = false,
    required VoidCallback onTap,
  }) {
    final pressed = _pressedKey == id || active;
    return Expanded(
      flex: flex,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _flashKey(id);
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: pressed
                ? Colors.black.withValues(alpha: 0.32)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class _PulsingWooferLayer extends StatelessWidget {
  const _PulsingWooferLayer({
    required this.meterListenable,
    required this.isPlaying,
    required this.isRight,
  });

  final ValueListenable<AudioMeterSnapshot> meterListenable;
  final bool isPlaying;
  final bool isRight;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<AudioMeterSnapshot>(
        valueListenable: meterListenable,
        builder: (context, meter, wooferChild) {
          final bassEnergy = isPlaying
              ? ((isRight ? meter.rightLevel : meter.leftLevel) * 0.55 +
                        (meter.fftBins.isNotEmpty ? meter.fftBins[0] : 0.0) *
                            0.45)
                    .clamp(0.0, 1.0)
              : 0.0;
          final scale = 1.0 + bassEnergy * 0.075;
          return Transform.scale(scale: scale, child: wooferChild);
        },
        child: ClipOval(
          child: Opacity(
            opacity: 0.88,
            child: Image.asset(
              RadioBoomboxMedium._wooferAsset,
              fit: BoxFit.cover,
              cacheWidth: 280,
            ),
          ),
        ),
      ),
    );
  }
}
