import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 5: FM/AM Radio Boombox (1980s).
///
/// Authentic silver twin-speaker boombox featuring:
/// - Real-time bass-pulsing dual woofer cones responding dynamically to audio transients
/// - Interactive horizontal FM/AM tuning scale with draggable amber needle
/// - Station seek sweep with real-time analog carrier static transitions
/// - Live FM (wide stereo warmth) vs AM (narrow bandpass) DSP toggle
/// - Heavy chrome mechanical push-keys and telescopic antenna
class RadioBoomboxMedium extends MediumDefinition {
  const RadioBoomboxMedium();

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
      'Dual-speaker silver boombox with illuminated tuning dial & static.';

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
  double _tuningPosition = 0.45; // 0.0 to 1.0 along frequency rail
  bool _isAntennaExtended = true;
  Timer? _staticBurstTimer;

  void _toggleBand(bool amMode) {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() {
      _isAmMode = amMode;
    });
    if (_isAmMode) {
      widget.stage.audioEngine.applyDspProfile(DspPresets.radioAm);
    } else {
      widget.stage.audioEngine.applyDspProfile(DspPresets.radioFm);
    }
  }

  void _onTuningDrag(double newPos) {
    final clamped = newPos.clamp(0.0, 1.0);
    setState(() {
      _tuningPosition = clamped;
    });
    widget.stage.tactile.trigger(TactileEvent.wheelTick);

    // Trigger brief radio static texture burst during sweep
    _triggerTuningStatic();

    // Map frequency position to track index in playlist
    final queue = widget.stage.playback.queue;
    if (queue.isNotEmpty) {
      final targetIndex = ((clamped * queue.length).floor()).clamp(0, queue.length - 1);
      if (targetIndex != widget.stage.playback.currentIndex) {
        widget.stage.audioHandler.skipToQueueItem(targetIndex);
      }
    }
  }

  void _triggerTuningStatic() {
    _staticBurstTimer?.cancel();
    final currentProfile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      currentProfile.copyWith(
        ambientTexture: AmbientTextureId.radioStatic,
        ambientVolume: 0.25,
      ),
    );

    _staticBurstTimer = Timer(const Duration(milliseconds: 350), () {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF111317),
      child: SafeArea(
        child: Column(
          children: [
            _buildBoomboxHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeBoombox()
                  : _buildPortraitRadio(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoomboxHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF222731), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.radio, color: Color(0xFFE86452), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _isAmMode ? 'AM 550–1600 kHz' : 'FM 88–108 MHz BOOMBOX',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE1E5EE),
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isAntennaExtended ? Icons.network_cell : Icons.signal_cellular_0_bar,
              color: const Color(0xFFE86452),
              size: 20,
            ),
            tooltip: 'Telescopic Antenna',
            onPressed: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              setState(() {
                _isAntennaExtended = !_isAntennaExtended;
              });
            },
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

  Widget _buildLandscapeBoombox() {
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;
    final leftBass = isPlaying ? meter.leftLevel : 0.0;
    final rightBass = isPlaying ? meter.rightLevel : 0.0;

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 295),
        decoration: BoxDecoration(
          color: const Color(0xFFD6DBE4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF9EA7B8), width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.8),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFEAEFF7),
                      Color(0xFFCFD5E2),
                      Color(0xFFB0B8C8),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTuningSection(compact: true),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildWooferSpeaker(
                          size: 76,
                          bassLevel: leftBass,
                          label: 'LEFT CH',
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: _buildCenterMediaBay(compact: true)),
                        const SizedBox(width: 10),
                        _buildWooferSpeaker(
                          size: 76,
                          bassLevel: rightBass,
                          label: 'RIGHT CH',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildPianoButtonsRow(compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitRadio() {
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFCFD6E2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF95A0B2), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildTuningSection(),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildWooferSpeaker(
                      size: 125,
                      bassLevel: isPlaying ? meter.leftLevel : 0.0,
                      label: 'L',
                    ),
                    _buildWooferSpeaker(
                      size: 125,
                      bassLevel: isPlaying ? meter.rightLevel : 0.0,
                      label: 'R',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildStationReadout(),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildPianoButtonsRow(),
          const SizedBox(height: 16),
          _buildRadioKnobControls(),
        ],
      ),
    );
  }

  Widget _buildTuningSection({bool compact = false}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final railWidth = constraints.maxWidth;
        final needleX = (_tuningPosition * (railWidth - 30)).clamp(0.0, railWidth - 30);

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            final localX = details.localPosition.dx;
            final pos = (localX / railWidth).clamp(0.0, 1.0);
            _onTuningDrag(pos);
          },
          child: Container(
            height: compact ? 46 : 60,
            decoration: BoxDecoration(
              color: const Color(0xFF0C1014),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF333B48), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE86452).withValues(alpha: 0.15),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: compact ? 3 : 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('FM',
                                style: TextStyle(
                                    color: !_isAmMode
                                        ? const Color(0xFFFF5A43)
                                        : const Color(0xFF555F70),
                                    fontSize: compact ? 9 : 10,
                                    fontWeight: FontWeight.bold)),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('88   92   96  100  104  108',
                                      style: TextStyle(
                                          color: const Color(0xFF28D8A3),
                                          fontSize: compact ? 9 : 11,
                                          letterSpacing: 1.0,
                                          fontFamily: 'monospace')),
                                ),
                              ),
                            ),
                            Text('MHz',
                                style: TextStyle(
                                    color: const Color(0xFF28D8A3),
                                    fontSize: compact ? 9 : 10)),
                          ],
                        ),
                        if (!compact)
                          Row(
                            children: List.generate(40, (i) {
                              final isMajor = i % 5 == 0;
                              return Expanded(
                                child: Container(
                                  height: isMajor ? 12 : 6,
                                  color: isMajor
                                      ? const Color(0xFF8B9BB2)
                                      : const Color(0xFF3E4756),
                                ),
                              );
                            }),
                          ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('AM',
                                style: TextStyle(
                                    color: _isAmMode
                                        ? const Color(0xFFFF5A43)
                                        : const Color(0xFF555F70),
                                    fontSize: compact ? 9 : 10,
                                    fontWeight: FontWeight.bold)),
                            Expanded(
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('550  700  900 1200 1400 1600',
                                      style: TextStyle(
                                          color: const Color(0xFFFFC043),
                                          fontSize: compact ? 9 : 11,
                                          letterSpacing: 1.0,
                                          fontFamily: 'monospace')),
                                ),
                              ),
                            ),
                            Text('kHz',
                                style: TextStyle(
                                    color: const Color(0xFFFFC043),
                                    fontSize: compact ? 9 : 10)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: needleX,
                  top: 0,
                  bottom: 0,
                  width: 30,
                  child: Center(
                    child: Container(
                      width: 4,
                      height: compact ? 42 : 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4830),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF4830).withValues(alpha: 0.8),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWooferSpeaker({
    required double size,
    required double bassLevel,
    required String label,
  }) {
    final pulseScale = 1.0 + (bassLevel * 0.12).clamp(0.0, 0.15);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF16191E),
            border: Border.all(color: const Color(0xFF4A5260), width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: pulseScale,
                child: Image.asset(
                  RadioBoomboxMedium._wooferAsset,
                  width: size * 0.9,
                  height: size * 0.9,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF20252F),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF6B7588).withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF4C5565),
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }

  Widget _buildCenterMediaBay({bool compact = false}) {
    final track = widget.stage.playback.currentTrack;
    final title = track?.title ?? 'TUNING FREQUENCY...';
    final artist = track?.artist ?? 'STATION SEARCH';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 6 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1E232C),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF414B5C), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  width: compact ? 34 : 44,
                  height: compact ? 34 : 44,
                  child: TrackArtworkImage(
                    track: track,
                    fallbackIcon: Icons.radio,
                    fallbackAccent: const Color(0xFFE86452),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFFE2E7F2),
                        fontSize: compact ? 11 : 13,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      artist.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFF8B96AB),
                        fontSize: compact ? 9 : 10,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 4 : 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildBandPill('FM STEREO', !_isAmMode, () => _toggleBand(false)),
              const SizedBox(width: 12),
              _buildBandPill('AM MONO', _isAmMode, () => _toggleBand(true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStationReadout() {
    final track = widget.stage.playback.currentTrack;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF181C24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.graphic_eq,
              color: widget.stage.playback.isPlaying
                  ? const Color(0xFFE86452)
                  : const Color(0xFF6B7588),
              size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              track?.title ?? 'SEARCHING RADIO STATIONS...',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFDEE3EE),
                fontSize: 12,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _buildBandPill('FM', !_isAmMode, () => _toggleBand(false)),
          const SizedBox(width: 6),
          _buildBandPill('AM', _isAmMode, () => _toggleBand(true)),
        ],
      ),
    );
  }

  Widget _buildBandPill(String label, bool isActive, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFE86452) : const Color(0xFF282F3B),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : const Color(0xFF8B97AA),
            fontSize: 9,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }

  Widget _buildPianoButtonsRow({bool compact = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 4 : 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF282E3A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF454E60), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildPianoKey(
            icon: Icons.fast_rewind,
            label: 'REW',
            compact: compact,
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              widget.stage.audioHandler.skipToPrevious();
            },
          ),
          _buildPianoKey(
            icon: widget.stage.playback.isPlaying
                ? Icons.pause
                : Icons.play_arrow,
            label: widget.stage.playback.isPlaying ? 'PAUSE' : 'PLAY',
            isHighlighted: widget.stage.playback.isPlaying,
            compact: compact,
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
              if (widget.stage.playback.isPlaying) {
                widget.stage.audioHandler.pause();
              } else {
                widget.stage.audioHandler.play();
              }
            },
          ),
          _buildPianoKey(
            icon: Icons.stop,
            label: 'STOP',
            compact: compact,
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
              widget.stage.audioHandler.pause();
            },
          ),
          _buildPianoKey(
            icon: Icons.fast_forward,
            label: 'FF',
            compact: compact,
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              widget.stage.audioHandler.skipToNext();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPianoKey({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isHighlighted = false,
    bool compact = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: compact ? 56 : 68,
        height: compact ? 34 : 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isHighlighted
                ? [const Color(0xFFFF6D58), const Color(0xFFC73D2C)]
                : [const Color(0xFFE5EBF5), const Color(0xFFA7B2C4)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF5E687A), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 4,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: compact ? 16 : 20,
              color: isHighlighted ? Colors.white : const Color(0xFF2C3240),
            ),
            if (!compact) ...[
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: isHighlighted ? Colors.white : const Color(0xFF384050),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRadioKnobControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E232B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3B4454), width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                const Text('VOLUME',
                    style: TextStyle(
                        color: Color(0xFF8B97AA),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace')),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: widget.stage.playback.volume,
                    min: 0.0,
                    max: 1.0,
                    activeColor: const Color(0xFFE86452),
                    inactiveColor: const Color(0xFF3A4252),
                    onChanged: (v) {
                      widget.stage.audioEngine.setVolume(v);
                      widget.stage.tactile.trigger(TactileEvent.wheelTick);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                const Text('TUNING SWEEP',
                    style: TextStyle(
                        color: Color(0xFF8B97AA),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace')),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: _tuningPosition,
                    min: 0.0,
                    max: 1.0,
                    activeColor: const Color(0xFFFFB834),
                    inactiveColor: const Color(0xFF3A4252),
                    onChanged: _onTuningDrag,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
