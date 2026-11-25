import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';

/// Wave 2 Medium 5: 1980s Silver Twin-Speaker Radio Boombox.
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `boombox_body_cutout.png` (authentic 1980s silver dual-woofer boombox)
/// - `woofer_cone.png` (pulsing left/right woofers driven via scoped ValueListenableBuilder)
/// - Live draggable glowing amber needle over the real frequency tuning glass
/// - Direct hardware touch hitboxes over the real mechanical chrome piano keys
class RadioBoomboxMedium extends MediumDefinition {
  const RadioBoomboxMedium();

  static const String _boomboxBodyAsset =
      'assets/mediums/radio_boombox/boombox_body_cutout.png';
  static const String _wooferAsset =
      'assets/mediums/radio_boombox/woofer_cone.png';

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
  String get audioCharacterLabel => 'FM radio warmth / AM narrow bandpass';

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
  Timer? _staticBurstTimer;

  void _toggleBand(bool amMode) {
    if (_isAmMode == amMode) return;
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() => _isAmMode = amMode);
    widget.stage.audioEngine.applyDspProfile(
      _isAmMode ? DspPresets.radioAm : DspPresets.radioFm,
    );
  }

  void _onTuningDrag(double newPos) {
    final clamped = newPos.clamp(0.0, 1.0);
    setState(() => _tuningPosition = clamped);
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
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
        ambientVolume: 0.24,
      ),
    );

    _staticBurstTimer = Timer(const Duration(milliseconds: 350), () {
      _staticBurstTimer = null;
      if (mounted) {
        final profile = widget.stage.dsp.profile;
        widget.stage.audioEngine.applyDspProfile(
          profile.copyWith(
            ambientTexture: _isAmMode
                ? AmbientTextureId.radioStatic
                : AmbientTextureId.none,
            ambientVolume: _isAmMode ? 0.08 : 0.0,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    if (_staticBurstTimer != null) {
      _staticBurstTimer?.cancel();
      final profile = widget.stage.dsp.profile;
      widget.stage.audioEngine.applyDspProfile(
        profile.copyWith(
          ambientTexture: _isAmMode
              ? AmbientTextureId.radioStatic
              : AmbientTextureId.none,
          ambientVolume: _isAmMode ? 0.08 : 0.0,
        ),
      );
    }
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
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Center(child: _buildAuthenticBoombox(maxWidth: 820)),
    );
  }

  Widget _buildPortrait() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top centerpiece: Authentic 1980s Silver Boombox Cutout
          Expanded(
            flex: 6,
            child: Center(child: _buildAuthenticBoombox(maxWidth: 520)),
          ),
          const SizedBox(height: 12),
          // Lower Tactile Tuner & Band Strip for comfortable one-thumb phone control
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF171A21),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF333946)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0D12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE86452)),
                      ),
                      child: Text(
                        _frequencyReadout,
                        style: const TextStyle(
                          color: Color(0xFFFFA552),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        track?.title ?? 'Slide dial to tune station',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _BandChip(
                      label: 'FM',
                      active: !_isAmMode,
                      onTap: () => _toggleBand(false),
                    ),
                    const SizedBox(width: 4),
                    _BandChip(
                      label: 'AM',
                      active: _isAmMode,
                      onTap: () => _toggleBand(true),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: const Color(0xFFE86452),
                    inactiveTrackColor: const Color(0xFF2D3340),
                    thumbColor: const Color(0xFFFFB74D),
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: _tuningPosition,
                    onChanged: _onTuningDrag,
                  ),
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
                        backgroundColor: const Color(0xFFE86452),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        widget.stage.tactile.trigger(TactileEvent.heavySwitch);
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
        ],
      ),
    );
  }

  /// Authentic 1980s Silver Boombox (`boombox_body_cutout.png`, 786x504)
  /// with paper-layered live pulsing woofer cones, draggable analog tuner needle,
  /// and hardware key hitboxes.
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

            return Stack(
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

                // Layer 2: Left & Right Bass-Pulsing Real Woofer Cones (scoped meter listener)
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

                // Layer 3: Draggable Analog Red/Amber Needle right over real tuner glass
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
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // Layer 4: Hardware Touch Hitboxes on Real FM/AM Switches & Chrome Piano Keys
                // FM / AM Mode switch hitbox
                Positioned(
                  left: w * 0.585,
                  top: h * 0.34,
                  width: w * 0.09,
                  height: h * 0.09,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _toggleBand(!_isAmMode),
                  ),
                ),
                // Center cassette bay tap -> open library
                Positioned(
                  left: w * 0.34,
                  top: h * 0.55,
                  width: w * 0.26,
                  height: h * 0.24,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
                      widget.stage.openLibrary();
                    },
                  ),
                ),
                // Mechanical Chrome Piano Keys row (PLAY, REW, FFWD, STOP/EJECT, PAUSE)
                Positioned(
                  left: w * 0.335,
                  top: h * 0.855,
                  width: w * 0.265,
                  height: h * 0.125,
                  child: Row(
                    children: [
                      // REC/PLAY
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(
                              TactileEvent.cassetteClunk,
                            );
                            unawaited(widget.stage.audioHandler.play());
                          },
                        ),
                      ),
                      // REW -> Prev
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(
                              widget.stage.audioHandler.skipToPrevious(),
                            );
                          },
                        ),
                      ),
                      // FFWD -> Next
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(widget.stage.audioHandler.skipToNext());
                          },
                        ),
                      ),
                      // STOP/EJECT -> Library
                      Expanded(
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
                      // PAUSE
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(
                              TactileEvent.heavySwitch,
                            );
                            unawaited(widget.stage.audioHandler.pause());
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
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
        builder: (context, meter, coneChild) {
          final raw = isPlaying
              ? (isRight ? meter.rightLevel : meter.leftLevel)
              : 0.0;
          final scale = 1.0 + (raw.clamp(0.0, 1.0) * 0.065);
          return Transform.scale(scale: scale, child: coneChild);
        },
        child: Opacity(
          opacity: 0.72,
          child: ClipOval(
            child: Image.asset(
              RadioBoomboxMedium._wooferAsset,
              fit: BoxFit.cover,
              cacheWidth: 256,
            ),
          ),
        ),
      ),
    );
  }
}

class _BandChip extends StatelessWidget {
  const _BandChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFE86452) : const Color(0xFF262B36),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFF9EA6B5),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
