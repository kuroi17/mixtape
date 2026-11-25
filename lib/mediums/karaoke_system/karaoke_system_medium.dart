import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/lrc_parser.dart';
import 'package:mixtape/mediums/medium_contract.dart';

/// Wave 3 Medium 10: Studio Karaoke System.
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `karaoke_mixer_cutout.png` (authentic multi-channel silver/black karaoke mixer console)
/// - `mic_cutout_clean.png` (cleaned transparent vintage chrome dynamic microphone cutout)
/// - `amp_volume_knob.png` (authentic spun-aluminum rotary echo & mic gain dials)
/// - Real-time synchronized `.lrc` lyrics teleprompter + live +/-3 semitone key shift
/// - Scoped `ValueListenableBuilder` + `RepaintBoundary` for zero-lag vocal VU meter
class KaraokeSystemMedium extends MediumDefinition {
  const KaraokeSystemMedium();

  static const String _mixerAsset =
      'assets/mediums/karaoke_system/karaoke_mixer_cutout.png';
  static const String _micAsset =
      'assets/mediums/karaoke_system/mic_cutout_clean.png';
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
  double _echoLevel = 0.24;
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

  void _setKeyShift(int delta) {
    final next = (_keyShiftSemitones + delta).clamp(-3, 3);
    if (next == _keyShiftSemitones) return;
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _keyShiftSemitones = next);
    final profile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      profile.copyWith(pitchShiftSemitones: next.toDouble()),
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
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        children: [
          // Left: Synced Lyrics Teleprompter Screen
          Expanded(flex: 5, child: _buildLyricsMonitor()),
          const SizedBox(width: 12),
          // Center: Authentic Studio Karaoke Mixer Console Cutout + Rotary Controls
          Expanded(
            flex: 5,
            child: Column(
              children: [
                Expanded(child: Center(child: _buildAuthenticMixerPlate())),
                const SizedBox(height: 8),
                _buildHardwareControlBar(compact: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top: Live Synchronized Karaoke Teleprompter + Authentic Vintage Chrome Mic Cutout
          Expanded(
            flex: 5,
            child: Row(
              children: [
                Expanded(flex: 7, child: _buildLyricsMonitor()),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: RepaintBoundary(
                          child: Image.asset(
                            KaraokeSystemMedium._micAsset,
                            fit: BoxFit.contain,
                            cacheWidth: 260,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      _buildVocalVuBar(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Middle: Authentic Pinterest Multi-Channel Karaoke Mixing Console Cutout
          Expanded(
            flex: 4,
            child: Center(child: _buildAuthenticMixerPlate()),
          ),
          const SizedBox(height: 10),
          // Bottom: Real Spun-Aluminum Echo & Mic Knobs + Key Shift + Transport
          _buildHardwareControlBar(compact: false),
        ],
      ),
    );
  }

  Widget _buildLyricsMonitor() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return ValueListenableBuilder<Duration>(
      valueListenable: widget.stage.positionListenable,
      builder: (context, pos, _) {
        final frame = LrcParser.resolveFrame(
          lines: _lrcLines,
          position: pos,
          isPlaying: playback.isPlaying,
          track: track,
        );

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF0A0814),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFB36BFF).withValues(alpha: 0.55),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB36BFF).withValues(alpha: 0.16),
                blurRadius: 12,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: frame.hasRealLrc
                          ? const Color(0xFF1E402D)
                          : const Color(0xFF281F3D),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      frame.hasRealLrc ? 'LRC SYNC' : 'KARAOKE',
                      style: TextStyle(
                        color: frame.hasRealLrc
                            ? const Color(0xFF56FF9A)
                            : const Color(0xFFD5A6FF),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      track?.title ?? 'Select a Song',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD0C5E8),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    'KEY ${_keyShiftSemitones >= 0 ? '+$_keyShiftSemitones' : '$_keyShiftSemitones'}',
                    style: const TextStyle(
                      color: Color(0xFFFFC14D),
                      fontSize: 9.5,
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
                  color: Color(0xFFFFE066),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                  shadows: [Shadow(color: Color(0xFFB36BFF), blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                frame.nextLine,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF8F83AD),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      },
    );
  }

  /// Authentic Studio Multi-Channel Karaoke Mixer Console (`karaoke_mixer_cutout.png`)
  /// with live paper-layered LED master meter overlaid on its real right-hand meter bay.
  Widget _buildAuthenticMixerPlate() {
    final isPlaying = widget.stage.playback.isPlaying;

    return AspectRatio(
      aspectRatio: 900.0 / 497.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: Image.asset(
                    KaraokeSystemMedium._mixerAsset,
                    fit: BoxFit.fill,
                    cacheWidth: 800,
                  ),
                ),
              ),
              // Live glowing LED master level bar over the real mixer right-side LED bay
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
                          ? ((meter.leftLevel + meter.rightLevel) * 0.5).clamp(
                              0.0,
                              1.0,
                            )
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
              // Interactive tap on FX fader / main master red faders -> Play/Pause
              Positioned(
                left: w * 0.72,
                top: h * 0.62,
                width: w * 0.20,
                height: h * 0.30,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _togglePlayPause,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildVocalVuBar() {
    final isPlaying = widget.stage.playback.isPlaying;
    return RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: widget.stage.meterListenable,
        builder: (context, meter, _) {
          final lvl = isPlaying
              ? (meter.leftLevel * _micGain).clamp(0.0, 1.0)
              : 0.04;
          return ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: lvl,
              minHeight: 6,
              backgroundColor: const Color(0xFF201A30),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFB36BFF),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHardwareControlBar({required bool compact}) {
    final isPlaying = widget.stage.playback.isPlaying;
    final knobSize = compact ? 38.0 : 44.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF151221),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF33294D)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _KaraokeMetalKnob(
            label: 'ECHO',
            value: _echoLevel,
            min: 0.0,
            max: 0.75,
            size: knobSize,
            onChanged: _setEcho,
          ),
          _KaraokeMetalKnob(
            label: 'MIC',
            value: _micGain,
            min: 0.0,
            max: 1.0,
            size: knobSize,
            onChanged: _setMicGain,
          ),
          // Key Shift - / +
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniKeyButton(label: '♭', onTap: () => _setKeyShift(-1)),
                  const SizedBox(width: 4),
                  _MiniKeyButton(label: '♯', onTap: () => _setKeyShift(1)),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'KEY ${_keyShiftSemitones >= 0 ? '+$_keyShiftSemitones' : '$_keyShiftSemitones'}',
                style: const TextStyle(
                  color: Color(0xFFD5A6FF),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          // Play / Next
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isPlaying ? Icons.pause_circle : Icons.play_circle,
                  color: const Color(0xFFB36BFF),
                  size: 32,
                ),
                onPressed: _togglePlayPause,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.skip_next, color: Colors.white70),
                onPressed: () {
                  widget.stage.tactile.trigger(TactileEvent.click);
                  unawaited(widget.stage.audioHandler.skipToNext());
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KaraokeMetalKnob extends StatelessWidget {
  const _KaraokeMetalKnob({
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
    final norm = ((value - min) / math.max(0.001, max - min)).clamp(0.0, 1.0);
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
                      KaraokeSystemMedium._knobAsset,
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
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFD5A6FF),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

class _MiniKeyButton extends StatelessWidget {
  const _MiniKeyButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFF261E3C),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFB36BFF)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
