import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/lrc_parser.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_key_cue.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 3 Medium 10: Studio Karaoke System.
///
/// 100% Authentic Floating Hardware Cutouts (zero purple Flutter boxes or bottom bars):
/// - Authentic CRT Karaoke CD+G Monitor (`crt_chassis_cutout.png`) running live
///   synchronized `.lrc` lyrics teleprompter inside the glass tube
/// - Authentic vintage chrome dynamic vocal mic (`mic_cutout_clean.png`, tap = Library)
/// - Authentic multi-channel studio karaoke mixer (`karaoke_mixer_cutout.png`) with
///   live red 7-segment `KEY`/`FX` readout, real rotating `ECHO`, `KEY` (-3..+3), and
///   `MIC` potentiometers (`HardwareRotaryKnob`), live 8-LED meter bay, draggable
///   yellow FX fader, draggable/tappable twin red MAIN volume/play faders, and
///   direct channel `PREV`/`NEXT` buttons
class KaraokeSystemMedium extends MediumDefinition {
  const KaraokeSystemMedium();

  static const String _mixerAsset =
      'assets/mediums/karaoke_system/karaoke_mixer_cutout.png';
  static const String _micAsset =
      'assets/mediums/karaoke_system/mic_cutout_clean.png';
  static const String _monitorAsset =
      'assets/mediums/karaoke_system/karaoke_tv_cutout.png';
  static const String _knobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

  @override
  String get id => 'karaoke_system';

  @override
  String get name => 'Karaoke System';

  @override
  String get eraLabel => 'Live Sing-Along';

  @override
  String get shortDescription =>
      'Studio karaoke mixer deck with chrome mic, synced LRC lyrics, echo & key shift.';

  @override
  String get audioCharacterLabel => 'Vocal echo & reverb · Live key shift';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.mic;

  @override
  Color get accentColor => const Color(0xFFB36BFF);

  @override
  DspProfile get defaultDspProfile => DspPresets.karaoke;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _KaraokeStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _KaraokeStage(stage: stage, isLandscape: true);
  }
}

class _KaraokeStage extends StatefulWidget {
  const _KaraokeStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_KaraokeStage> createState() => _KaraokeStageState();
}

class _KaraokeStageState extends State<_KaraokeStage> {
  double _echoLevel = 0.34;
  double _micGain = 0.72;
  int _keyShiftSemitones = 0;

  String? _loadedTrackId;
  List<LrcLine> _lrcLines = const [];

  @override
  void initState() {
    super.initState();
    _syncLyricsForCurrentTrack();
  }

  @override
  void didUpdateWidget(covariant _KaraokeStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLyricsForCurrentTrack();
  }

  @override
  void dispose() {
    if (_keyShiftSemitones != 0) {
      final profile = widget.stage.dsp.profile;
      widget.stage.audioEngine.applyDspProfile(
        profile.copyWith(pitchShiftSemitones: 0.0),
      );
    }
    super.dispose();
  }

  void _syncLyricsForCurrentTrack() {
    final track = widget.stage.playback.currentTrack;
    if (track?.id == _loadedTrackId) return;
    _loadedTrackId = track?.id;
    _lrcLines = LrcParser.loadForTrack(track);
  }

  void _setEcho(double value) {
    final next = value.clamp(0.0, 0.75);
    setState(() => _echoLevel = next);
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    final profile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      profile.copyWith(echoEnabled: next > 0.02, echoWet: next),
    );
  }

  void _setMicGain(double value) {
    final next = value.clamp(0.0, 1.0);
    setState(() => _micGain = next);
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
  }

  void _setKeyShiftAbsolute(int nextSemitones) {
    final clamped = nextSemitones.clamp(-3, 3);
    if (clamped == _keyShiftSemitones) return;
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _keyShiftSemitones = clamped);
    final profile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      profile.copyWith(pitchShiftSemitones: clamped.toDouble()),
    );
  }

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Row(
        children: [
          // Left: Authentic Karaoke CRT Monitor running synced CD+G Lyrics
          Expanded(
            flex: 5,
            child: Center(child: _buildKaraokeCrtMonitor()),
          ),
          const SizedBox(width: 8),
          // Center: Floating Vintage Chrome Dynamic Mic (tap -> Library)
          SizedBox(width: 66, child: Center(child: _buildFloatingChromeMic())),
          const SizedBox(width: 8),
          // Right: Authentic Multi-Channel Studio Mixer with Direct Rotating Knobs & Faders
          Expanded(
            flex: 5,
            child: Center(child: _buildAuthenticMixerPlate()),
          ),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Column(
        children: [
          // Top: Full-Width Karaoke DVD/VCR Combo TV (much bigger!) with corner floating chrome mic
          Expanded(
            flex: 6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                _buildKaraokeCrtMonitor(),
                Positioned(
                  right: 2,
                  bottom: 2,
                  height: 118,
                  child: _buildFloatingChromeMic(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Bottom: Full-Width Multi-Channel Karaoke Mixer Cutout with clearly emphasized controls
          Expanded(
            flex: 4,
            child: Center(child: _buildAuthenticMixerPlate()),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingChromeMic() {
    return GestureDetector(
      onTap: () {
        widget.stage.tactile.trigger(TactileEvent.click);
        widget.stage.openLibrary();
      },
      child: RepaintBoundary(
        child: Image.asset(
          KaraokeSystemMedium._micAsset,
          fit: BoxFit.contain,
          cacheWidth: 260,
        ),
      ),
    );
  }

  /// Authentic 2000s Silver DVD/VCR Karaoke Combo TV (`karaoke_tv_cutout.png`, 800x759)
  /// with punched screen aperture layered OVER the live CD+G synced `.lrc` lyrics display.
  Widget _buildKaraokeCrtMonitor() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return AspectRatio(
      aspectRatio: 800.0 / 759.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            children: [
              // Layer 1 (Back): Glowing Blue/Indigo CD+G Synced Lyrics Screen
              Positioned(
                left: w * 0.098,
                top: h * 0.074,
                width: w * 0.804,
                height: h * 0.658,
                child: GestureDetector(
                  onTap: _togglePlayPause,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF0A0A28), Color(0xFF14092E)],
                      ),
                    ),
                    child: ValueListenableBuilder<Duration>(
                      valueListenable: widget.stage.positionListenable,
                      builder: (context, pos, _) {
                        final frame = LrcParser.resolveFrame(
                          lines: _lrcLines,
                          position: pos,
                          isPlaying: playback.isPlaying,
                          track: track,
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  frame.hasRealLrc ? 'CD+G LRC' : 'KARAOKE',
                                  style: TextStyle(
                                    color: frame.hasRealLrc
                                        ? const Color(0xFF56FF9A)
                                        : const Color(0xFFD5A6FF),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    track?.title ?? 'TAP MIC FOR SONG',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFC8BCE6),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                                Text(
                                  'KEY ${_keyShiftSemitones >= 0 ? '+$_keyShiftSemitones' : '$_keyShiftSemitones'}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD166),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              frame.currentLine,
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFFFE566),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                height: 1.22,
                                shadows: [
                                  Shadow(
                                    color: Color(0xFFB36BFF),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              frame.nextLine,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9E92C2),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              // Layer 2 (Front): Authentic Punched Silver DVD/VCR Combo TV Cutout
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: Image.asset(
                      KaraokeSystemMedium._monitorAsset,
                      fit: BoxFit.fill,
                      cacheWidth: 760,
                    ),
                  ),
                ),
              ),
              // Layer 3: Emphasized Front Chin DVD/VCR Transport Buttons on Karaoke TV
              Positioned(
                left: w * 0.16,
                top: h * 0.89,
                width: w * 0.42,
                height: h * 0.085,
                child: Row(
                  children: [
                    Expanded(
                      child: HardwareKeyCue(
                        icon: Icons.skip_previous_rounded,
                        accent: const Color(0xFFB36BFF),
                        onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(
                            widget.stage.audioHandler.skipToPrevious(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      flex: 2,
                      child: HardwareKeyCue(
                        icon: playback.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        label: playback.isPlaying ? 'PAUSE' : 'PLAY',
                        accent: const Color(0xFFB36BFF),
                        active: playback.isPlaying,
                        onTap: _togglePlayPause,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: HardwareKeyCue(
                        icon: Icons.skip_next_rounded,
                        accent: const Color(0xFFB36BFF),
                        onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToNext());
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
    );
  }

  /// Authentic Studio Multi-Channel Karaoke Mixer Console (`karaoke_mixer_cutout.png`, 900x497)
  /// with live LED readout, rotating ECHO / KEY / MIC knobs, live 8-LED meter,
  /// draggable yellow FX fader, and twin red MAIN Volume/Play faders.
  Widget _buildAuthenticMixerPlate() {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;

    return AspectRatio(
      aspectRatio: 900.0 / 497.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final knobDia = h * 0.125;

          return Stack(
            children: [
              // Layer 1: Authentic Multi-Channel Mixer Cutout
              Positioned.fill(
                child: RepaintBoundary(
                  child: Image.asset(
                    KaraokeSystemMedium._mixerAsset,
                    fit: BoxFit.fill,
                    cacheWidth: 800,
                  ),
                ),
              ),

              // Layer 2: Live Red 7-Segment LED Readout inside the real mixer display window
              Positioned(
                left: w * 0.712,
                top: h * 0.215,
                width: w * 0.152,
                height: h * 0.068,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    color: const Color(0xFF0A0608).withValues(alpha: 0.72),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'K${_keyShiftSemitones >= 0 ? '+$_keyShiftSemitones' : '$_keyShiftSemitones'} FX${(_echoLevel * 100).round().toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: Color(0xFFFF4258),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                          letterSpacing: 0.8,
                          shadows: [
                            Shadow(color: Color(0xFFFF2A44), blurRadius: 6),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Layer 3: Real Rotating ECHO, KEY (-3..+3), and MIC Knobs on mixer right bay
              Positioned(
                left: w * 0.748 - knobDia / 2,
                top: h * 0.345 - knobDia / 2,
                child: HardwareRotaryKnob(
                  assetPath: KaraokeSystemMedium._knobAsset,
                  value: _echoLevel,
                  min: 0.0,
                  max: 0.75,
                  size: knobDia,
                  indicatorColor: const Color(0xFFFFC933),
                  onChanged: _setEcho,
                ),
              ),
              Positioned(
                left: w * 0.816 - knobDia / 2,
                top: h * 0.345 - knobDia / 2,
                child: HardwareRotaryKnob(
                  assetPath: KaraokeSystemMedium._knobAsset,
                  value: _keyShiftSemitones.toDouble(),
                  min: -3.0,
                  max: 3.0,
                  size: knobDia,
                  indicatorColor: const Color(0xFFB36BFF),
                  onChanged: (v) => _setKeyShiftAbsolute(v.round()),
                ),
              ),
              Positioned(
                left: w * 0.816 - knobDia / 2,
                top: h * 0.485 - knobDia / 2,
                child: HardwareRotaryKnob(
                  assetPath: KaraokeSystemMedium._knobAsset,
                  value: _micGain,
                  min: 0.0,
                  max: 1.0,
                  size: knobDia,
                  indicatorColor: const Color(0xFF4BB8FF),
                  onChanged: _setMicGain,
                ),
              ),

              // Layer 4: Live glowing 8-LED master level bar over the real mixer LED bay
              Positioned(
                left: w * 0.855,
                top: h * 0.375,
                width: w * 0.048,
                height: h * 0.205,
                child: RepaintBoundary(
                  child: ValueListenableBuilder(
                    valueListenable: widget.stage.meterListenable,
                    builder: (context, meter, _) {
                      final lvl = isPlaying
                          ? (((meter.leftLevel + meter.rightLevel) * 0.5) *
                                    (0.55 + _micGain * 0.45))
                                .clamp(0.0, 1.0)
                          : 0.0;
                      final activeDots = (lvl * 8).round().clamp(0, 8);
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(8, (i) {
                          final idx = 7 - i;
                          final lit = idx < activeDots;
                          return Container(
                            height: 2.5,
                            color: lit
                                ? (idx >= 6
                                      ? const Color(0xFFFF3B5C)
                                      : idx >= 4
                                      ? const Color(0xFFFFC933)
                                      : const Color(0xFF39FF88))
                                : Colors.transparent,
                          );
                        }),
                      );
                    },
                  ),
                ),
              ),

              // Layer 5: Emphasized Channel 1-4 Keys -> KEY-, KEY+, PREV, NEXT
              Positioned(
                left: w * 0.085,
                top: h * 0.495,
                width: w * 0.28,
                height: h * 0.095,
                child: Row(
                  children: [
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'KEY-',
                        accent: const Color(0xFFB36BFF),
                        onTap: () => _setKeyShiftAbsolute(_keyShiftSemitones - 1),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: HardwareKeyCue(
                        label: 'KEY+',
                        accent: const Color(0xFFB36BFF),
                        onTap: () => _setKeyShiftAbsolute(_keyShiftSemitones + 1),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: HardwareKeyCue(
                        icon: Icons.skip_previous_rounded,
                        accent: const Color(0xFFFFC933),
                        onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(
                            widget.stage.audioHandler.skipToPrevious(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: HardwareKeyCue(
                        icon: Icons.skip_next_rounded,
                        accent: const Color(0xFFFFC933),
                        onTap: () {
                          widget.stage.tactile.trigger(TactileEvent.click);
                          unawaited(widget.stage.audioHandler.skipToNext());
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Layer 6: Draggable Yellow FX Fader (Echo depth)
              Positioned(
                left: w * 0.725,
                top: h * 0.61,
                width: w * 0.058,
                height: h * 0.28,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (d) {
                    final delta = -d.delta.dy / (h * 0.25) * 0.75;
                    _setEcho(_echoLevel + delta);
                  },
                  child: Align(
                    alignment: Alignment(
                      0,
                      1.0 - ((_echoLevel / 0.75).clamp(0.0, 1.0) * 2.0),
                    ),
                    child: Container(
                      width: w * 0.044,
                      height: h * 0.065,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFC933).withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: Colors.black54, width: 1),
                      ),
                    ),
                  ),
                ),
              ),

              // Layer 7: Twin Red MAIN L/R Faders (Tap = Play/Pause, Vertical Drag = Master Volume)
              Positioned(
                left: w * 0.815,
                top: h * 0.61,
                width: w * 0.105,
                height: h * 0.28,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePlayPause,
                  onVerticalDragUpdate: (d) {
                    final next =
                        (playback.volume - d.delta.dy / (h * 0.25)).clamp(
                          0.0,
                          1.0,
                        );
                    if ((next - playback.volume).abs() > 0.015) {
                      widget.stage.audioEngine.setVolume(next);
                      widget.stage.tactile.trigger(TactileEvent.wheelTick);
                    }
                  },
                  child: Align(
                    alignment: Alignment(
                      0,
                      1.0 - (playback.volume.clamp(0.0, 1.0) * 2.0),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _redFaderCap(w * 0.036, h * 0.068, isPlaying),
                        _redFaderCap(w * 0.036, h * 0.068, isPlaying),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _redFaderCap(double width, double height, bool lit) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: lit ? const Color(0xFFFF3B5C) : const Color(0xFF8C2536),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: Colors.black54, width: 1),
        boxShadow: lit
            ? const [BoxShadow(color: Color(0x88FF3B5C), blurRadius: 6)]
            : null,
      ),
    );
  }
}
