import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 7: Flat-Screen TV (Late-2000s Living Room HDTV).
///
/// Authentic piano-black glossy widescreen panel featuring:
/// - 16:9 widescreen HD panel with ambient living-room back-glow
/// - Dynamic audio-reactive fluid visualizer & track art reflection
/// - Floating translucent OSD HUD (HDMI 1, 1080p HD, Aspect ratio)
/// - Glowing cobalt blue power LED indicator
/// - Tactile infrared media remote control deck
/// - Clean wide living-room stereo DSP profile
class FlatScreenTvMedium extends MediumDefinition {
  const FlatScreenTvMedium();

  @override
  String get id => 'flat_screen_tv';

  @override
  String get name => 'Flat-Screen TV';

  @override
  String get eraLabel => 'Late-2000s HD';

  @override
  String get shortDescription =>
      'Glossy living-room widescreen panel with fluid ambient wave visuals.';

  @override
  String get audioCharacterLabel => 'Clean wide living-room stereo acoustics';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.desktop_windows;

  @override
  Color get accentColor => const Color(0xFF4BB8FF);

  @override
  DspProfile get defaultDspProfile => DspPresets.flatScreenTv;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _FlatScreenTvStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _FlatScreenTvStage(stage: stage, isLandscape: true);
  }
}

class _FlatScreenTvStage extends StatefulWidget {
  const _FlatScreenTvStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_FlatScreenTvStage> createState() => _FlatScreenTvStageState();
}

class _FlatScreenTvStageState extends State<_FlatScreenTvStage> {
  bool _isPowerOn = true;
  bool _isMuted = false;
  int _aspectMode = 0; // 0: 16:9 WIDE, 1: CINEMA 21:9, 2: ZOOM
  static const List<String> _aspectLabels = ['16:9 WIDE', 'CINEMA', 'FIT'];

  void _togglePower() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _isPowerOn = !_isPowerOn;
    });
    if (!_isPowerOn) {
      if (widget.stage.playback.isPlaying) {
        widget.stage.audioHandler.pause();
      }
    } else {
      widget.stage.audioHandler.play();
    }
  }

  void _cycleAspect() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _aspectMode = (_aspectMode + 1) % _aspectLabels.length;
    });
  }

  void _toggleMute() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _isMuted = !_isMuted;
    });
    if (_isMuted) {
      widget.stage.audioEngine.setVolume(0.0);
    } else {
      widget.stage.audioEngine.setVolume(1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0C10),
      child: SafeArea(
        child: Column(
          children: [
            _buildTvHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeTv()
                  : _buildPortraitTvAndRemote(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTvHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1B202A), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.desktop_windows, color: Color(0xFF4BB8FF), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'KDL-46 HD WIDESCREEN',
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
            icon: Icon(
              Icons.power_settings_new,
              color: _isPowerOn
                  ? const Color(0xFF4BB8FF)
                  : const Color(0xFFFF4830),
            ),
            tooltip: 'TV Power',
            onPressed: _togglePower,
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

  Widget _buildLandscapeTv() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        constraints: const BoxConstraints(maxWidth: 860, maxHeight: 290),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 480,
                    child: _buildTelevisionFrame(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            _buildLandscapeRemoteStrip(),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitTvAndRemote() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          _buildTelevisionFrame(),
          const SizedBox(height: 18),
          _buildTactileRemoteDeck(),
        ],
      ),
    );
  }

  Widget _buildTelevisionFrame() {
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;
    final level = isPlaying && _isPowerOn ? meter.leftLevel : 0.0;

    return Center(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            // Ambient wall glow behind the TV
            BoxShadow(
              color: _isPowerOn
                  ? const Color(0xFF4BB8FF).withValues(alpha: 0.15 + (level * 0.15))
                  : Colors.transparent,
              blurRadius: 36,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Glossy black HDTV bezel
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              decoration: BoxDecoration(
                color: const Color(0xFF14171D),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF2C323E), width: 4),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF262C38),
                    Color(0xFF12141A),
                    Color(0xFF0B0D12),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.8),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        color: Colors.black,
                        child: _isPowerOn
                            ? _buildActiveScreen()
                            : Container(color: const Color(0xFF06070A)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Lower bezel chin with logo and glowing LED
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'MIXTAPE HD',
                        style: TextStyle(
                          color: Color(0xFF6E7A8E),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                          fontFamily: 'monospace',
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isPowerOn
                                  ? const Color(0xFF3892FF)
                                  : const Color(0xFFFF3B30),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isPowerOn
                                          ? const Color(0xFF3892FF)
                                          : const Color(0xFFFF3B30))
                                      .withValues(alpha: 0.9),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _isPowerOn ? 'STANDBY' : 'OFF',
                            style: TextStyle(
                              color: _isPowerOn
                                  ? const Color(0xFF4BB8FF)
                                  : const Color(0xFF752B28),
                              fontSize: 7,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Stand / Base neck mount
            Container(
              width: 90,
              height: 12,
              decoration: const BoxDecoration(
                color: Color(0xFF1E222A),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(4)),
              ),
            ),
            Container(
              width: 140,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFF2C3340),
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveScreen() {
    final track = widget.stage.playback.currentTrack;
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;

    return Stack(
      children: [
        // Artwork backdrop with cinematic darkness
        Positioned.fill(
          child: Opacity(
            opacity: 0.45,
            child: TrackArtworkImage(
              track: track,
              fallbackIcon: Icons.desktop_windows,
              fallbackAccent: const Color(0xFF4BB8FF),
            ),
          ),
        ),
        // Real-time audio wave visualizer
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _FlatTvWaveVisualizerPainter(
                level: isPlaying ? meter.leftLevel : 0.05,
                rightLevel: isPlaying ? meter.rightLevel : 0.05,
                isPlaying: isPlaying,
              ),
            ),
          ),
        ),
        // Translucent On-Screen Display HUD
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: const Color(0xFF4BB8FF).withValues(alpha: 0.4),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hd, color: Color(0xFF4BB8FF), size: 14),
                    SizedBox(width: 4),
                    Text(
                      'HDMI 1 · 1080p 60Hz',
                      style: TextStyle(
                        color: Color(0xFFE1E8F5),
                        fontSize: 9,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _aspectLabels[_aspectMode],
                  style: const TextStyle(
                    color: Color(0xFF4BB8FF),
                    fontSize: 9,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Center Media Card
        Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF323B4A), width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (track?.title ?? 'MIXTAPE HD BROADCAST').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (track?.artist ?? 'LIVING ROOM CINEMA').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF8BA2C4),
                    fontSize: 10,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ),
        // Screen gloss reflection overlay
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.25),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTactileRemoteDeck() {
    return Container(
      width: 290,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF161A22),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF2C3342), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.7),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Remote top header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RM-ED011 · REMOTE',
                style: TextStyle(
                  color: Color(0xFF5F6C82),
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  fontFamily: 'monospace',
                ),
              ),
              _buildRemoteRoundBtn(
                icon: Icons.power_settings_new,
                color: const Color(0xFFFF4830),
                onTap: _togglePower,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Directional Navigation pad
          Container(
            width: 130,
            height: 130,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF11141A),
              border: Border.all(color: const Color(0xFF2A3140), width: 2),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 4,
                  child: _buildDpadBtn(
                    icon: Icons.keyboard_arrow_up,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      final v = (widget.stage.playback.volume + 0.1).clamp(0.0, 1.0);
                      widget.stage.audioEngine.setVolume(v);
                    },
                  ),
                ),
                Positioned(
                  bottom: 4,
                  child: _buildDpadBtn(
                    icon: Icons.keyboard_arrow_down,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      final v = (widget.stage.playback.volume - 0.1).clamp(0.0, 1.0);
                      widget.stage.audioEngine.setVolume(v);
                    },
                  ),
                ),
                Positioned(
                  left: 4,
                  child: _buildDpadBtn(
                    icon: Icons.keyboard_arrow_left,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      widget.stage.audioHandler.skipToPrevious();
                    },
                  ),
                ),
                Positioned(
                  right: 4,
                  child: _buildDpadBtn(
                    icon: Icons.keyboard_arrow_right,
                    onTap: () {
                      widget.stage.tactile.trigger(TactileEvent.click);
                      widget.stage.audioHandler.skipToNext();
                    },
                  ),
                ),
                // Center OK / Play button
                InkWell(
                  onTap: () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    if (widget.stage.playback.isPlaying) {
                      widget.stage.audioHandler.pause();
                    } else {
                      widget.stage.audioHandler.play();
                    }
                  },
                  borderRadius: BorderRadius.circular(22),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF4BB8FF),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4BB8FF).withValues(alpha: 0.4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        widget.stage.playback.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.black,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Remote function keys
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRemoteRectBtn(
                label: 'ASPECT',
                icon: Icons.aspect_ratio,
                onTap: _cycleAspect,
              ),
              _buildRemoteRectBtn(
                label: _isMuted ? 'UNMUTE' : 'MUTE',
                icon: _isMuted ? Icons.volume_off : Icons.volume_up,
                isAccent: _isMuted,
                onTap: _toggleMute,
              ),
              _buildRemoteRectBtn(
                label: 'QUEUE',
                icon: Icons.queue_music,
                onTap: widget.stage.openLibrary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeRemoteStrip() {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF161A22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2C3342), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildRemoteRoundBtn(
            icon: Icons.power_settings_new,
            color: const Color(0xFFFF4830),
            onTap: _togglePower,
          ),
          IconButton(
            icon: Icon(
              widget.stage.playback.isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_filled,
              color: const Color(0xFF4BB8FF),
              size: 28,
            ),
            onPressed: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              if (widget.stage.playback.isPlaying) {
                widget.stage.audioHandler.pause();
              } else {
                widget.stage.audioHandler.play();
              }
            },
          ),
          _buildRemoteRoundBtn(
            icon: Icons.skip_next,
            color: const Color(0xFF8E95A5),
            onTap: () {
              widget.stage.tactile.trigger(TactileEvent.click);
              widget.stage.audioHandler.skipToNext();
            },
          ),
          _buildRemoteRoundBtn(
            icon: Icons.aspect_ratio,
            color: const Color(0xFF8E95A5),
            onTap: _cycleAspect,
          ),
        ],
      ),
    );
  }

  Widget _buildDpadBtn({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        child: Icon(icon, color: const Color(0xFFA6B2C6), size: 20),
      ),
    );
  }

  Widget _buildRemoteRoundBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFF1E2430),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF333D4F), width: 1),
        ),
        child: Center(
          child: Icon(icon, color: color, size: 16),
        ),
      ),
    );
  }

  Widget _buildRemoteRectBtn({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool isAccent = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isAccent
              ? const Color(0xFFFF4830).withValues(alpha: 0.2)
              : const Color(0xFF1E2430),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isAccent ? const Color(0xFFFF4830) : const Color(0xFF333D4F),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 16,
              color: isAccent ? const Color(0xFFFF7A6B) : const Color(0xFF9AA7BC),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isAccent
                    ? const Color(0xFFFF7A6B)
                    : const Color(0xFF7E8B9E),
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

class _FlatTvWaveVisualizerPainter extends CustomPainter {
  const _FlatTvWaveVisualizerPainter({
    required this.level,
    required this.rightLevel,
    required this.isPlaying,
  });

  final double level;
  final double rightLevel;
  final bool isPlaying;

  static final Paint _wavePaint = Paint()
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.35)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _glowPaint = Paint()
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.12)
    ..strokeWidth = 6.0
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPlaying) return;

    final centerY = size.height * 0.75;
    final path = Path();
    final points = 32;
    final dx = size.width / points;

    for (var i = 0; i <= points; i++) {
      final x = i * dx;
      final harmonic = math.sin((i / points) * math.pi * 4);
      final amp = level * 28.0;
      final y = centerY + (harmonic * amp);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, _glowPaint);
    canvas.drawPath(path, _wavePaint);
  }

  @override
  bool shouldRepaint(covariant _FlatTvWaveVisualizerPainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.isPlaying != isPlaying;
  }
}
