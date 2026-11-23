import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/lrc_parser.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 9: Karaoke System (Y2K Home Party Unit).
///
/// Authentic tabletop karaoke machine featuring:
/// - Lyrics display screen with synchronized highlighted lyrics
/// - Interactive 360° rotary Echo knob & Mic Volume dial with gesture physics
/// - Real-time Key Transpose / Pitch Shift controls (-3 .. +3 semitones)
/// - Authentic Shure SM58 style dynamic vocal microphone cutout layer
/// - Adjustable vocal echo reverb & key shift DSP
class KaraokeSystemMedium extends MediumDefinition {
  const KaraokeSystemMedium();

  static const String _micAsset =
      'assets/mediums/karaoke_system/mic_cutout_clean.png';
  static const String _knobAsset =
      'assets/mediums/karaoke_system/echo_rotary_knob.png';

  @override
  String get id => 'karaoke_system';

  @override
  String get name => 'Karaoke System';

  @override
  String get eraLabel => 'Y2K Home Unit';

  @override
  String get shortDescription =>
      'Tabletop karaoke deck with synced .lrc lyrics, echo & live key shift.';

  @override
  String get audioCharacterLabel =>
      'Adjustable echo reverb + real-time key shift';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.mic;

  @override
  Color get accentColor => const Color(0xFFA77BFF);

  @override
  DspProfile get defaultDspProfile => DspPresets.karaoke;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _KaraokeSystemStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _KaraokeSystemStage(stage: stage, isLandscape: true);
  }
}

class _KaraokeSystemStage extends StatefulWidget {
  const _KaraokeSystemStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_KaraokeSystemStage> createState() => _KaraokeSystemStageState();
}

class _KaraokeSystemStageState extends State<_KaraokeSystemStage> {
  double _echoAmount = 0.5; // 0.0 to 1.0
  double _micVolume = 0.8; // 0.0 to 1.0
  int _keyShiftSemitones = 0; // -3 to +3 semitones
  String? _loadedLrcTrackId;
  List<LrcLine> _cachedLrcLines = const [];

  List<LrcLine> _getLrcLinesForCurrentTrack() {
    final track = widget.stage.playback.currentTrack;
    final trackId = track?.id;
    if (trackId != _loadedLrcTrackId) {
      _loadedLrcTrackId = trackId;
      _cachedLrcLines = LrcParser.loadForTrack(track);
    }
    return _cachedLrcLines;
  }

  void _onEchoKnobRotate(double delta) {
    final next = (_echoAmount + delta).clamp(0.0, 1.0);
    if ((next - _echoAmount).abs() > 0.01) {
      setState(() {
        _echoAmount = next;
      });
      widget.stage.tactile.trigger(TactileEvent.wheelTick);
      final currentProfile = widget.stage.dsp.profile;
      widget.stage.audioEngine.applyDspProfile(
        currentProfile.copyWith(
          echoEnabled: _echoAmount > 0.05,
          echoWet: _echoAmount * 0.45,
          reverbWet: (_echoAmount * 0.35).clamp(0.0, 0.4),
        ),
      );
    }
  }

  void _onMicVolumeRotate(double delta) {
    final next = (_micVolume + delta).clamp(0.0, 1.0);
    if ((next - _micVolume).abs() > 0.01) {
      setState(() {
        _micVolume = next;
      });
      widget.stage.tactile.trigger(TactileEvent.wheelTick);
    }
  }

  void _setKeyShift(int delta) {
    final next = (_keyShiftSemitones + delta).clamp(-3, 3);
    if (next != _keyShiftSemitones) {
      widget.stage.tactile.trigger(TactileEvent.click);
      setState(() {
        _keyShiftSemitones = next;
      });
      final currentProfile = widget.stage.dsp.profile;
      widget.stage.audioEngine.applyDspProfile(
        currentProfile.copyWith(
          pitchShiftSemitones: _keyShiftSemitones.toDouble(),
        ),
      );
    }
  }

  void _resetKeyShift() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _keyShiftSemitones = 0;
    });
    final currentProfile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      currentProfile.copyWith(
        pitchShiftSemitones: 0.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F1117),
      child: SafeArea(
        child: Column(
          children: [
            _buildKaraokeHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeKaraoke()
                  : _buildPortraitKaraoke(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKaraokeHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF222837), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.mic, color: Color(0xFFA77BFF), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'SINGING MACHINE · Y2K PARTY BOX',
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

  Widget _buildLandscapeKaraoke() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 290),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 440,
                    child: _buildLyricsMonitorScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: _buildSideControlBay(compact: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitKaraoke() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          _buildLyricsMonitorScreen(),
          const SizedBox(height: 16),
          _buildSideControlBay(compact: false),
          const SizedBox(height: 14),
          _buildMicrophoneDeckBanner(),
        ],
      ),
    );
  }

  Widget _buildLyricsMonitorScreen() {
    final track = widget.stage.playback.currentTrack;
    final isPlaying = widget.stage.playback.isPlaying;
    final position = widget.stage.playback.position;
    final meter = widget.stage.meter;
    final lyricFrame = LrcParser.resolveFrame(
      lines: _getLrcLinesForCurrentTrack(),
      position: position,
      isPlaying: isPlaying,
      track: track,
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF181B26),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF384054), width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            children: [
              // Screen background & artwork opacity
              Positioned.fill(
                child: Opacity(
                  opacity: 0.28,
                  child: TrackArtworkImage(
                    track: track,
                    fallbackIcon: Icons.mic,
                    fallbackAccent: const Color(0xFFA77BFF),
                  ),
                ),
              ),
              // CRT Scanlines & glowing phosphor background
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF1A1230).withValues(alpha: 0.7),
                        const Color(0xFF0E0C18).withValues(alpha: 0.9),
                      ],
                    ),
                  ),
                ),
              ),
              // Top HUD (CD+G Karaoke Graphic)
              Positioned(
                top: 8,
                left: 10,
                right: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFA77BFF).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color: const Color(0xFFA77BFF), width: 1),
                      ),
                      child: const Text(
                        'CD+G KARAOKE',
                        style: TextStyle(
                          color: Color(0xFFE4D5FF),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    Text(
                      _keyShiftSemitones == 0
                          ? 'KEY: NORMAL'
                          : 'KEY: ${_keyShiftSemitones > 0 ? "+$_keyShiftSemitones" : "$_keyShiftSemitones"}b',
                      style: const TextStyle(
                        color: Color(0xFFFFD13B),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              // Centered Synced Lyrics presentation
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.music_note,
                            color: const Color(0xFFFFD13B),
                            size: 14 + (isPlaying ? meter.leftLevel * 8 : 0.0),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              (track?.title ?? 'READY TO SING').toUpperCase(),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF4FFFB0),
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                                fontFamily: 'monospace',
                                shadows: [
                                  Shadow(
                                      color: Color(0xFF4FFFB0), blurRadius: 10),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (track?.artist ?? 'SELECT SONG IN LIBRARY').toUpperCase(),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFF8BE6),
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Active synchronized .lrc lyric phrase + upcoming line
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              lyricFrame.currentLine,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isPlaying
                                    ? const Color(0xFFFFEE55)
                                    : const Color(0xFF8E99AF),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              lyricFrame.nextLine,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF7B88A1),
                                fontSize: 7.5,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                              ),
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
        ),
      ),
    );
  }

  Widget _buildSideControlBay({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 6 : 14,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1E29),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF333B4E), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Rotary Dials: Echo Reverb & Mic Volume
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRotaryDial(
                label: 'ECHO',
                value: _echoAmount,
                color: const Color(0xFFA77BFF),
                onRotate: _onEchoKnobRotate,
                compact: compact,
              ),
              _buildRotaryDial(
                label: 'MIC VOL',
                value: _micVolume,
                color: const Color(0xFF4FFFB0),
                onRotate: _onMicVolumeRotate,
                compact: compact,
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 12),
          // Key Transpose Pitch Shift Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeyButton(
                label: 'KEY -',
                icon: Icons.exposure_minus_1,
                onTap: () => _setKeyShift(-1),
                compact: compact,
              ),
              _buildKeyButton(
                label: 'RESET',
                icon: Icons.refresh,
                onTap: _resetKeyShift,
                compact: compact,
                isReset: true,
              ),
              _buildKeyButton(
                label: 'KEY +',
                icon: Icons.exposure_plus_1,
                onTap: () => _setKeyShift(1),
                compact: compact,
              ),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          // Play / Pause Transport Button
          InkWell(
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              if (widget.stage.playback.isPlaying) {
                widget.stage.audioHandler.pause();
              } else {
                widget.stage.audioHandler.play();
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: compact ? 32 : 40,
              decoration: BoxDecoration(
                color: const Color(0xFFA77BFF),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFA77BFF).withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.stage.playback.isPlaying
                          ? Icons.pause
                          : Icons.play_arrow,
                      color: Colors.black,
                      size: compact ? 18 : 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.stage.playback.isPlaying ? 'PAUSE' : 'PLAY KARAOKE',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: compact ? 9 : 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRotaryDial({
    required String label,
    required double value,
    required Color color,
    required void Function(double) onRotate,
    required bool compact,
  }) {
    final dialSize = compact ? 44.0 : 54.0;
    final angle = (value * 270.0 - 135.0) * (math.pi / 180.0);

    return GestureDetector(
      onVerticalDragUpdate: (details) {
        onRotate(-details.primaryDelta! * 0.012);
      },
      child: Column(
        children: [
          Container(
            width: dialSize,
            height: dialSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF141720),
              border: Border.all(color: const Color(0xFF3B445A), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Rotary knob cutout texture
                Transform.rotate(
                  angle: angle,
                  child: Image.asset(
                    KaraokeSystemMedium._knobAsset,
                    width: dialSize * 0.85,
                    height: dialSize * 0.85,
                    errorBuilder: (_, _, _) => Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF282F3E),
                      ),
                    ),
                  ),
                ),
                // Indicator pointer notch
                Transform.rotate(
                  angle: angle,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 3,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$label ${(value * 100).round()}%',
            style: TextStyle(
              color: const Color(0xFF8F9BB2),
              fontSize: compact ? 7.5 : 8.5,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required bool compact,
    bool isReset = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: isReset
              ? const Color(0xFF242A38)
              : const Color(0xFF202532),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isReset
                ? const Color(0xFFFFD13B).withValues(alpha: 0.5)
                : const Color(0xFF3A4458),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: compact ? 12 : 14,
              color: isReset ? const Color(0xFFFFD13B) : const Color(0xFFC3CEE0),
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: isReset ? const Color(0xFFFFD13B) : const Color(0xFFBAC5D6),
                fontSize: compact ? 8 : 9,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicrophoneDeckBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF141720),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF282F3E), width: 1.5),
      ),
      child: Row(
        children: [
          Image.asset(
            KaraokeSystemMedium._micAsset,
            width: 32,
            height: 32,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.mic,
              color: Color(0xFFA77BFF),
              size: 28,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DYNAMIC VOCAL MIC INPUT 1',
                  style: TextStyle(
                    color: Color(0xFFE2E7F5),
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '6.35mm JACK ACTIVE · LOW NOISE VOCAL REVERB',
                  style: TextStyle(
                    color: Color(0xFF758198),
                    fontSize: 7.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF4FFFB0).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: const Color(0xFF4FFFB0), width: 1),
            ),
            child: const Text(
              'READY',
              style: TextStyle(
                color: Color(0xFF4FFFB0),
                fontSize: 8,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
