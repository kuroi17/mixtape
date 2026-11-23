import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 8: Music TV Channel (MTV / MYX Cable Music Broadcast).
///
/// Authentic late-90s/2000s cable television music network featuring:
/// - Broadcast rack monitor with RED ON-AIR tally lamp
/// - SMPTE color bars calibration pattern when paused/idle
/// - Iconic animated MTV/MYX-style lower-third music video strap
/// - Station bug watermark ("MIXTAPE TV" logo)
/// - "UP NEXT" program guide ticker for upcoming queue tracks
/// - Interactive channel switcher with static zap bursts
/// - Punchy cable broadcast EQ & gentle limiter DSP
class MusicTvMedium extends MediumDefinition {
  const MusicTvMedium();

  static const String _smpteBarsAsset =
      'assets/mediums/music_tv/smpte_color_bars.jpg';

  @override
  String get id => 'music_tv';

  @override
  String get name => 'Music TV Channel';

  @override
  String get eraLabel => 'Cable Broadcast';

  @override
  String get shortDescription =>
      'Cable music broadcast HUD with animated lower-third track tickers.';

  @override
  String get audioCharacterLabel => 'Punchy TV broadcast EQ & gentle limiter';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.live_tv;

  @override
  Color get accentColor => const Color(0xFFFF5C8A);

  @override
  DspProfile get defaultDspProfile => DspPresets.musicTv;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _MusicTvStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _MusicTvStage(stage: stage, isLandscape: true);
  }
}

class _MusicTvStage extends StatefulWidget {
  const _MusicTvStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_MusicTvStage> createState() => _MusicTvStageState();
}

class _MusicTvStageState extends State<_MusicTvStage> {
  int _selectedChannelIndex = 0;
  static const List<String> _channels = [
    'CH 23 · POP TV',
    'CH 24 · ROCK TV',
    'CH 25 · RETRO TV',
  ];
  bool _showColorBars = false;
  Timer? _staticBurstTimer;

  void _switchChannel(int index) {
    if (index == _selectedChannelIndex) return;
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _selectedChannelIndex = index;
    });

    // Trigger station switch static texture burst
    final currentProfile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      currentProfile.copyWith(
        ambientTexture: AmbientTextureId.radioStatic,
        ambientVolume: 0.28,
      ),
    );

    _staticBurstTimer?.cancel();
    _staticBurstTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        widget.stage.audioEngine.applyDspProfile(
          currentProfile.copyWith(
            ambientTexture: AmbientTextureId.none,
            ambientVolume: 0.0,
          ),
        );
      }
    });

    widget.stage.audioHandler.skipToNext();
  }

  void _toggleColorBars() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _showColorBars = !_showColorBars;
    });
  }

  @override
  void dispose() {
    if (_staticBurstTimer != null) {
      _staticBurstTimer?.cancel();
      final currentProfile = widget.stage.dsp.profile;
      widget.stage.audioEngine.applyDspProfile(
        currentProfile.copyWith(
          ambientTexture: AmbientTextureId.none,
          ambientVolume: 0.0,
        ),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0C0E13),
      child: SafeArea(
        child: Column(
          children: [
            _buildMusicTvHeader(),
            Expanded(
              child: widget.isLandscape
                  ? _buildLandscapeBroadcast()
                  : _buildPortraitBroadcast(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMusicTvHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFF1F2430), width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF8E95A5)),
            tooltip: 'Return to Hub',
            onPressed: widget.stage.openMediumHub,
          ),
          const SizedBox(width: 8),
          const Icon(Icons.live_tv, color: Color(0xFFFF5C8A), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _channels[_selectedChannelIndex],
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
          // ON-AIR Tally Lamp
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: widget.stage.playback.isPlaying
                  ? const Color(0xFFFF2E56)
                  : const Color(0xFF333B49),
              borderRadius: BorderRadius.circular(4),
              boxShadow: [
                if (widget.stage.playback.isPlaying)
                  BoxShadow(
                    color: const Color(0xFFFF2E56).withValues(alpha: 0.8),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'ON AIR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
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

  Widget _buildLandscapeBroadcast() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 290),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 480,
                    child: _buildBroadcastMonitor(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _buildChannelSwitcherColumn(compact: true),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitBroadcast() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          _buildBroadcastMonitor(),
          const SizedBox(height: 16),
          _buildChannelSwitcherColumn(compact: false),
          const SizedBox(height: 14),
          _buildUpNextGuide(),
        ],
      ),
    );
  }

  Widget _buildBroadcastMonitor() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14171E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2E3544), width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              // Background: Video feed or SMPTE color bars
              Positioned.fill(
                child: _showColorBars || !widget.stage.playback.isPlaying
                    ? Image.asset(
                        MusicTvMedium._smpteBarsAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(color: Colors.black),
                      )
                    : _buildLiveVideoVisuals(),
              ),
              // Channel Bug / Watermark in Top-Right
              Positioned(
                top: 10,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: const Color(0xFFFF5C8A).withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFF5C8A),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'MIXTAPE TV',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Classic MTV-style Lower Third Music Video Graphic Strap
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: _buildLowerThirdGraphicStrap(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveVideoVisuals() {
    final track = widget.stage.playback.currentTrack;
    final meter = widget.stage.meter;

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.4,
            child: TrackArtworkImage(
              track: track,
              fallbackIcon: Icons.live_tv,
              fallbackAccent: const Color(0xFFFF5C8A),
            ),
          ),
        ),
        // Live audio spectrum visualizer overlay
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _MusicTvSpectrumPainter(
                leftLevel: meter.leftLevel,
                rightLevel: meter.rightLevel,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLowerThirdGraphicStrap() {
    final track = widget.stage.playback.currentTrack;
    final title = track?.title ?? 'MUSIC VIDEO PREMIERE';
    final artist = track?.artist ?? 'BROADCAST ARTIST';
    final album = track?.album ?? 'MIXTAPE RECORDS';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(6),
        border: const Border(
          left: BorderSide(color: Color(0xFFFF5C8A), width: 4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            artist.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFFF5C8A),
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 1),
          Text(
            'ALBUM: ${album.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF909BB0),
              fontSize: 8,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelSwitcherColumn({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 14,
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF171A22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2E3646), width: 1.5),
      ),
      child: compact
          ? Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPlayPauseBtn(),
                _buildColorBarToggleBtn(),
                ...List.generate(_channels.length, (i) {
                  return _buildChannelBtn(
                    label: 'CH ${23 + i}',
                    isSelected: _selectedChannelIndex == i,
                    onTap: () => _switchChannel(i),
                  );
                }),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildPlayPauseBtn(),
                _buildColorBarToggleBtn(),
                ...List.generate(_channels.length, (i) {
                  return _buildChannelBtn(
                    label: _channels[i],
                    isSelected: _selectedChannelIndex == i,
                    onTap: () => _switchChannel(i),
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildPlayPauseBtn() {
    return InkWell(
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
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF222834),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF384254), width: 1),
        ),
        child: Icon(
          widget.stage.playback.isPlaying ? Icons.pause : Icons.play_arrow,
          color: const Color(0xFFFF5C8A),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildColorBarToggleBtn() {
    return InkWell(
      onTap: _toggleColorBars,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: _showColorBars
              ? const Color(0xFFFF5C8A).withValues(alpha: 0.25)
              : const Color(0xFF222834),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _showColorBars
                ? const Color(0xFFFF5C8A)
                : const Color(0xFF384254),
            width: 1,
          ),
        ),
        child: Icon(
          Icons.gradient,
          color: _showColorBars
              ? const Color(0xFFFF5C8A)
              : const Color(0xFF909BB0),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildChannelBtn({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFFF5C8A)
              : const Color(0xFF222834),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFF8BB0)
                : const Color(0xFF384254),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFFBAC4D4),
            fontSize: 9.5,
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }

  Widget _buildUpNextGuide() {
    final queue = widget.stage.playback.queue;
    final currentIndex = widget.stage.playback.currentIndex;
    final nextTrack = (currentIndex + 1 < queue.length)
        ? queue[currentIndex + 1]
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF161922),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2A3140), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.playlist_play, color: Color(0xFFFF5C8A), size: 20),
          const SizedBox(width: 8),
          const Text(
            'UP NEXT: ',
            style: TextStyle(
              color: Color(0xFFFF5C8A),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
          Expanded(
            child: Text(
              nextTrack != null
                  ? '${nextTrack.title} — ${nextTrack.artist}'.toUpperCase()
                  : 'END OF BROADCAST SCHEDULE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFC7D0E0),
                fontSize: 10,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicTvSpectrumPainter extends CustomPainter {
  const _MusicTvSpectrumPainter({
    required this.leftLevel,
    required this.rightLevel,
  });

  final double leftLevel;
  final double rightLevel;

  static final Paint _barPaint = Paint()
    ..color = const Color(0xFFFF5C8A).withValues(alpha: 0.3)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 24;
    final barWidth = size.width / bars;

    for (var i = 0; i < bars; i++) {
      final ratio = i / bars;
      final val = ratio < 0.5 ? leftLevel : rightLevel;
      final h = (val * size.height * 0.45).clamp(4.0, size.height * 0.6);
      final r = Rect.fromLTWH(
        i * barWidth + 2,
        size.height - h,
        barWidth - 4,
        h,
      );
      canvas.drawRect(r, _barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MusicTvSpectrumPainter oldDelegate) {
    return oldDelegate.leftLevel != leftLevel || oldDelegate.rightLevel != rightLevel;
  }
}
