import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 4: Car Stereo Head Unit (Late-90s JDM).
///
/// Authentic single/double-DIN illuminated dashboard deck featuring:
/// - Cyan/Aqua dot-matrix VFD fluorescent display with scrolling marquee and spectrum bars
/// - Physical interactive rotary volume encoder with 360° rotational gesture physics
/// - 6 tactile station preset buttons with backlit illumination
/// - Cabin DSP toggles (LOUDNESS & BASS+ booster)
/// - Authentic brushed dark gunmetal fascia textures
class CarStereoMedium extends MediumDefinition {
  const CarStereoMedium();

  static const String _rotaryKnobAsset =
      'assets/mediums/car_stereo/rotary_knob.png';
  static const String _textureGunmetal =
      'assets/mediums/car_stereo/texture_dark_gunmetal_brushed.jpg';

  static const DspProfile loudCabinProfile = DspProfile(
    id: 'car_stereo_loud',
    name: 'Car Stereo · Loudness Active',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 14500,
    biquadResonance: 0.72,
    biquadWet: 0.9,
    eqEnabled: true,
    eqBassGain: 1.45,
    eqMidGain: 0.95,
    eqTrebleGain: 1.30,
    bassBoostEnabled: true,
    bassBoostAmount: 5.5,
    bassBoostWet: 0.65,
    reverbEnabled: true,
    reverbRoomSize: 0.18,
    reverbDamp: 0.75,
    reverbWidth: 0.60,
    reverbWet: 0.12,
  );

  @override
  String get id => 'car_stereo';

  @override
  String get name => 'Car Stereo Deck';

  @override
  String get eraLabel => 'Late-90s JDM';

  @override
  String get shortDescription =>
      'Illuminated VFD dashboard head unit with presets and rotary dial.';

  @override
  String get audioCharacterLabel => 'Car cabin acoustics · Punchy bassboost';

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
  double _knobAngle = 0.0;
  double _lastPanAngle = 0.0;
  bool _loudnessOn = false;
  bool _bassBoostOn = false;
  int _activePreset = 1;
  int _displayMode = 0; // 0 = Spectrum + Track, 1 = Large Clock + Meter

  void _onKnobPanStart(DragStartDetails details, Offset knobCenter) {
    final offset = details.localPosition - knobCenter;
    _lastPanAngle = math.atan2(offset.dy, offset.dx);
  }

  void _onKnobPanUpdate(DragUpdateDetails details, Offset knobCenter) {
    final offset = details.localPosition - knobCenter;
    final currentAngle = math.atan2(offset.dy, offset.dx);
    double delta = currentAngle - _lastPanAngle;

    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;

    _lastPanAngle = currentAngle;
    setState(() {
      _knobAngle += delta;
    });

    final currentVol = widget.stage.playback.volume;
    final newVol = (currentVol + delta / (2 * math.pi) * 0.4).clamp(0.0, 1.0);
    if ((newVol - currentVol).abs() > 0.02) {
      widget.stage.audioEngine.setVolume(newVol);
      widget.stage.tactile.trigger(TactileEvent.wheelTick);
    }
  }

  void _toggleLoudness() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _loudnessOn = !_loudnessOn;
    });
    if (_loudnessOn) {
      widget.stage.audioEngine.applyDspProfile(CarStereoMedium.loudCabinProfile);
    } else {
      widget.stage.audioEngine.applyDspProfile(DspPresets.carStereo);
    }
  }

  void _toggleBass() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _bassBoostOn = !_bassBoostOn;
    });
    final current = widget.stage.dsp.profile;
    final updated = current.copyWith(
      bassBoostEnabled: _bassBoostOn,
      bassBoostAmount: _bassBoostOn ? 7.0 : 2.5,
      bassBoostWet: _bassBoostOn ? 0.75 : 0.35,
    );
    widget.stage.audioEngine.applyDspProfile(updated);
  }

  void _selectPreset(int presetNum) {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _activePreset = presetNum;
    });
    final queue = widget.stage.playback.queue;
    if (queue.isNotEmpty) {
      final targetIndex = (presetNum - 1) % queue.length;
      widget.stage.audioHandler.skipToQueueItem(targetIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D0F12),
      child: SafeArea(
        child: Column(
          children: [
            _buildCarHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeDeck()
                  : _buildPortraitConsole(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1E2229), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.directions_car_filled,
              color: Color(0xFF28D8A3), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'ALPINE / KENWOOD PRO-DECK',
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

  Widget _buildLandscapeDeck() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 360),
        decoration: BoxDecoration(
          color: const Color(0xFF16191F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2D333F), width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.8),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Image.asset(
                  CarStereoMedium._textureGunmetal,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: const Color(0xFF14171E),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  _buildRotaryKnobSection(size: 110),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: _buildVfdDisplay()),
                        const SizedBox(height: 10),
                        _buildPresetButtonsRow(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  _buildRightTransportKeys(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitConsole() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: const Color(0xFF16191F),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF2D333F), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.7),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      CarStereoMedium._textureGunmetal,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: const Color(0xFF14171E)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildCdSlot(),
                      const SizedBox(height: 10),
                      Expanded(child: _buildVfdDisplay()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPresetButtonsRow(),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF12151B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF232834), width: 1.5),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        _buildCarToggleBtn(
                          label: 'LOUD',
                          isActive: _loudnessOn,
                          onTap: _toggleLoudness,
                        ),
                        const SizedBox(height: 12),
                        _buildCarToggleBtn(
                          label: 'BASS+',
                          isActive: _bassBoostOn,
                          onTap: _toggleBass,
                        ),
                      ],
                    ),
                    _buildRotaryKnobSection(size: 130),
                    Column(
                      children: [
                        _buildCarToggleBtn(
                          label: 'SRC',
                          isActive: true,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            widget.stage.openLibrary();
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildCarToggleBtn(
                          label: 'DISP',
                          isActive: _displayMode == 1,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            setState(() {
                              _displayMode = (_displayMode + 1) % 2;
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildCarTransportBtn(
                      icon: Icons.skip_previous,
                      label: 'SEEK -',
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        widget.stage.audioHandler.skipToPrevious();
                      },
                    ),
                    _buildCarTransportBtn(
                      icon: widget.stage.playback.isPlaying
                          ? Icons.pause
                          : Icons.play_arrow,
                      label: widget.stage.playback.isPlaying ? 'PAUSE' : 'PLAY',
                      isProminent: true,
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.heavySwitch);
                        if (widget.stage.playback.isPlaying) {
                          widget.stage.audioHandler.pause();
                        } else {
                          widget.stage.audioHandler.play();
                        }
                      },
                    ),
                    _buildCarTransportBtn(
                      icon: Icons.skip_next,
                      label: 'SEEK +',
                      onTap: () {
                        widget.stage.tactile.trigger(TactileEvent.click);
                        widget.stage.audioHandler.skipToNext();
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

  Widget _buildCdSlot() {
    return Container(
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF090A0D),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF262C38), width: 1),
      ),
      child: Center(
        child: Container(
          height: 3,
          width: 140,
          color: const Color(0xFF1B202A),
        ),
      ),
    );
  }

  Widget _buildVfdDisplay() {
    final track = widget.stage.playback.currentTrack;
    final title = track?.title ?? 'NO DISC / IDLE';
    final artist = track?.artist ?? 'INSERT CD';
    final elapsed = widget.stage.playback.position;
    final total = widget.stage.playback.duration;
    final isPlaying = widget.stage.playback.isPlaying;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF040A08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF19382F), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28D8A3).withValues(alpha: 0.15),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF28D8A3).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  'TR-${(_activePreset).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Color(0xFF28D8A3),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isPlaying) ...[
                const Icon(Icons.album, color: Color(0xFF28D8A3), size: 12),
                const SizedBox(width: 4),
                const Text(
                  'COMPACT DISC',
                  style: TextStyle(
                    color: Color(0xFF28D8A3),
                    fontSize: 9,
                    fontFamily: 'monospace',
                    letterSpacing: 1.0,
                  ),
                ),
              ],
              const Spacer(),
              const Text(
                'ST / DSP',
                style: TextStyle(
                  color: Color(0xFF1C9E76),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatHardwareTime(elapsed)} / ${formatHardwareTime(total)}',
                style: const TextStyle(
                  color: Color(0xFF4FFFD0),
                  fontSize: 11,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: TrackArtworkImage(
                    track: track,
                    fallbackIcon: Icons.directions_car,
                    fallbackAccent: const Color(0xFF28D8A3),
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
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF55FFD8),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        fontFamily: 'monospace',
                        shadows: [
                          Shadow(
                            color: Color(0xFF28D8A3),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      artist.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF1E9B76),
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          SizedBox(
            height: 24,
            child: _buildVfdSpectrumBars(),
          ),
        ],
      ),
    );
  }

  Widget _buildVfdSpectrumBars() {
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;
    final leftLevel = isPlaying ? meter.leftLevel : 0.05;
    final rightLevel = isPlaying ? meter.rightLevel : 0.05;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(16, (i) {
        final t = i / 15.0;
        final baseLevel = leftLevel * (1.0 - t * 0.4) + rightLevel * (t * 0.4);
        final jitter = (math.sin(i * 1.8 + DateTime.now().millisecond / 80) *
                0.2 *
                (isPlaying ? 1 : 0))
            .clamp(0.0, 0.4);
        final heightPct = (baseLevel * 0.8 + jitter).clamp(0.08, 1.0);

        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            height: 24 * heightPct,
            decoration: BoxDecoration(
              color: i > 12
                  ? const Color(0xFFFF5252)
                  : i > 8
                      ? const Color(0xFFFFD740)
                      : const Color(0xFF28D8A3),
              borderRadius: BorderRadius.circular(1),
              boxShadow: [
                BoxShadow(
                  color: (i > 12
                          ? const Color(0xFFFF5252)
                          : const Color(0xFF28D8A3))
                      .withValues(alpha: 0.6),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPresetButtonsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (index) {
        final num = index + 1;
        final isSelected = _activePreset == num;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              onTap: () => _selectPreset(num),
              borderRadius: BorderRadius.circular(4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                height: 34,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1A382F)
                      : const Color(0xFF161A22),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF28D8A3)
                        : const Color(0xFF2B3342),
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color:
                                const Color(0xFF28D8A3).withValues(alpha: 0.4),
                            blurRadius: 6,
                          )
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    '$num',
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF55FFD8)
                          : const Color(0xFF8B94A7),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRotaryKnobSection({required double size}) {
    final knobCenter = Offset(size / 2, size / 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onPanStart: (d) => _onKnobPanStart(d, knobCenter),
          onPanUpdate: (d) => _onKnobPanUpdate(d, knobCenter),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.7),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: const Color(0xFF28D8A3).withValues(alpha: 0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Transform.rotate(
              angle: _knobAngle,
              child: Image.asset(
                CarStereoMedium._rotaryKnobAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF242934),
                  ),
                  child: const Center(
                    child: Icon(Icons.radio_button_checked,
                        color: Color(0xFF28D8A3)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'VOL ${(widget.stage.playback.volume * 100).toInt()}%',
          style: const TextStyle(
            color: Color(0xFF8B95A8),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildRightTransportKeys() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildCarToggleBtn(
          label: 'LOUD',
          isActive: _loudnessOn,
          onTap: _toggleLoudness,
        ),
        const SizedBox(height: 8),
        _buildCarToggleBtn(
          label: 'EJECT',
          isActive: false,
          onTap: () {
            widget.stage.tactile.trigger(TactileEvent.heavySwitch);
            widget.stage.openLibrary();
          },
        ),
        const SizedBox(height: 8),
        IconButton(
          icon: Icon(
            widget.stage.playback.isPlaying ? Icons.pause : Icons.play_arrow,
            color: const Color(0xFF28D8A3),
          ),
          onPressed: () {
            widget.stage.tactile.trigger(TactileEvent.heavySwitch);
            if (widget.stage.playback.isPlaying) {
              widget.stage.audioHandler.pause();
            } else {
              widget.stage.audioHandler.play();
            }
          },
        ),
      ],
    );
  }

  Widget _buildCarToggleBtn({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF1E382E) : const Color(0xFF1A1E26),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isActive ? const Color(0xFF28D8A3) : const Color(0xFF2A313E),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? const Color(0xFF4FFFD0) : const Color(0xFF848E9F),
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }

  Widget _buildCarTransportBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isProminent = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: isProminent ? 84 : 70,
        height: 52,
        decoration: BoxDecoration(
          color: isProminent
              ? const Color(0xFF1C3C32)
              : const Color(0xFF161A22),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isProminent
                ? const Color(0xFF28D8A3)
                : const Color(0xFF282F3D),
            width: isProminent ? 2 : 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isProminent
                  ? const Color(0xFF4FFFD0)
                  : const Color(0xFF9EA7B8),
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isProminent
                    ? const Color(0xFF4FFFD0)
                    : const Color(0xFF808B9F),
                fontSize: 8,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
