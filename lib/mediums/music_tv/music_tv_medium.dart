import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 9: 24/7 Music Television Broadcast Channel.
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `pvm_monitor_cutout.png` (authentic studio broadcast PVM monitor cutout)
/// - `smpte_color_bars.jpg` (authentic SMPTE broadcast color bar test pattern)
/// - Live ON-AIR red tally lamp overlaid on the real monitor tally glass
/// - Live broadcast lower-third chyron + scoped 24-band spectrum inside the 4:3 tube
/// - Interactive hitboxes mapped onto the real PVM front buttons & power key
class MusicTvMedium extends MediumDefinition {
  const MusicTvMedium();

  static const String _pvmChassisAsset =
      'assets/mediums/music_tv/pvm_monitor_cutout.png';
  static const String _smpteBarsAsset =
      'assets/mediums/music_tv/smpte_color_bars.jpg';

  @override
  String get id => 'music_tv';

  @override
  String get name => 'Music TV';

  @override
  String get eraLabel => '24/7 Broadcast';

  @override
  String get shortDescription =>
      'Studio PVM broadcast monitor with live lower-third chyron & color bars.';

  @override
  String get audioCharacterLabel => 'Broadcast punchy compressor · Wide stereo';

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
  static const List<String> _channels = [
    'CH 07 · MTV-FM',
    'CH 14 · VH-CLASSIC',
    'CH 22 · LATE NIGHT',
    'CH 31 · CLUB 2000',
  ];

  int _channelIndex = 0;
  bool _showColorBars = false;
  bool _channelStaticActive = false;
  Timer? _staticBurstTimer;

  void _switchChannel(int delta) {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() {
      _channelIndex = (_channelIndex + delta) % _channels.length;
      if (_channelIndex < 0) _channelIndex += _channels.length;
      _channelStaticActive = true;
    });

    _staticBurstTimer?.cancel();
    final currentProfile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      currentProfile.copyWith(
        ambientTexture: AmbientTextureId.radioStatic,
        ambientVolume: 0.22,
      ),
    );

    _staticBurstTimer = Timer(const Duration(milliseconds: 360), () {
      _staticBurstTimer = null;
      if (mounted) {
        setState(() => _channelStaticActive = false);
        widget.stage.audioEngine.applyDspProfile(
          currentProfile.copyWith(
            ambientTexture: AmbientTextureId.none,
            ambientVolume: 0.0,
          ),
        );
      }
    });

    if (delta >= 0) {
      unawaited(widget.stage.audioHandler.skipToNext());
    } else {
      unawaited(widget.stage.audioHandler.skipToPrevious());
    }
  }

  void _toggleColorBars() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _showColorBars = !_showColorBars);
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
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Center(child: _buildAuthenticPvmMonitor()),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 4,
            child: _buildBroadcastControlPanel(compact: true),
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
          Expanded(
            flex: 7,
            child: Center(child: _buildAuthenticPvmMonitor()),
          ),
          const SizedBox(height: 10),
          _buildBroadcastControlPanel(compact: false),
        ],
      ),
    );
  }

  /// Authentic Studio Broadcast PVM Monitor (`pvm_monitor_cutout.png`, 695x758)
  /// with live glowing tally light, embedded 4:3 broadcast picture, and real front buttons.
  Widget _buildAuthenticPvmMonitor() {
    final isPlaying = widget.stage.playback.isPlaying;

    return AspectRatio(
      aspectRatio: 695.0 / 758.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            children: [
              // Layer 1: Authentic Pinterest Broadcast PVM Monitor Cutout
              Positioned.fill(
                child: RepaintBoundary(
                  child: Image.asset(
                    MusicTvMedium._pvmChassisAsset,
                    fit: BoxFit.fill,
                    cacheWidth: 720,
                  ),
                ),
              ),

              // Layer 2: Glowing ON-AIR Red Tally Lamp over the real top tally glass
              if (isPlaying)
                Positioned(
                  left: w * 0.448,
                  top: h * 0.174,
                  width: w * 0.098,
                  height: h * 0.062,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2E4C).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFFF2E4C),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),

              // Layer 3: Live 4:3 Broadcast Tube mounted cleanly inside the PVM glass bezel
              Positioned(
                left: w * 0.138,
                top: h * 0.278,
                width: w * 0.722,
                height: h * 0.478,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _buildBroadcastScreen(),
                ),
              ),

              // Layer 4: Direct Hitboxes over Real Bottom PVM Buttons & Power Switch
              // Left 6 studio keys -> toggle SMPTE color bars
              Positioned(
                left: w * 0.08,
                top: h * 0.85,
                width: w * 0.18,
                height: h * 0.11,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleColorBars,
                ),
              ),
              // Bottom-right square POWER key -> Play / Pause
              Positioned(
                left: w * 0.82,
                top: h * 0.85,
                width: w * 0.12,
                height: h * 0.11,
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

  Widget _buildBroadcastScreen() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;

    if (_channelStaticActive) {
      return Container(
        color: const Color(0xFF1A1D24),
        alignment: Alignment.center,
        child: const Text(
          'TUNING BROADCAST...',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            letterSpacing: 2,
            fontWeight: FontWeight.w800,
            fontFamily: 'monospace',
          ),
        ),
      );
    }

    if (_showColorBars) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            MusicTvMedium._smpteBarsAsset,
            fit: BoxFit.cover,
            cacheWidth: 512,
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              color: Colors.black87,
              child: Text(
                '${_channels[_channelIndex]} · SMPTE TEST',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        TrackArtworkImage(
          track: track,
          fallbackIcon: Icons.live_tv,
          fallbackAccent: const Color(0xFFFF5C8A),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.42),
                Colors.transparent,
                Colors.black.withValues(alpha: 0.84),
              ],
            ),
          ),
        ),

        // Scoped 24-Band Live Broadcast Spectrum (zero chassis rebuilds!)
        RepaintBoundary(
          child: ValueListenableBuilder(
            valueListenable: widget.stage.meterListenable,
            builder: (context, meter, _) {
              return CustomPaint(
                painter: _MusicTvSpectrumPainter(
                  leftLevel: isPlaying ? meter.leftLevel : 0.05,
                  rightLevel: isPlaying ? meter.rightLevel : 0.05,
                ),
              );
            },
          ),
        ),

        // Top-right Broadcast Channel Bug
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFF5C8A).withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              _channels[_channelIndex],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),

        // Authentic Retro Lower-Third Broadcast Chyron
        Positioned(
          left: 8,
          right: 8,
          bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.78),
              border: const Border(
                left: BorderSide(color: Color(0xFFFF5C8A), width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (track?.title ?? 'NO BROADCAST').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  '${track?.artist ?? 'Unknown Artist'} · ${track?.album ?? 'Music TV'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFFB5C9),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBroadcastControlPanel({required bool compact}) {
    final isPlaying = widget.stage.playback.isPlaying;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: const Color(0xFF151821),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D3342)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.live_tv, size: 16, color: Color(0xFFFF5C8A)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _channels[_channelIndex],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              GestureDetector(
                onTap: _toggleColorBars,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _showColorBars
                        ? const Color(0xFFFF5C8A)
                        : const Color(0xFF252A36),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _showColorBars ? 'BARS ON' : 'SMPTE BARS',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.skip_previous, color: Colors.white70),
                onPressed: () => _switchChannel(-1),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5C8A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _togglePlayPause,
                icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                label: Text(isPlaying ? 'ON AIR' : 'PLAY'),
              ),
              IconButton(
                icon: const Icon(Icons.skip_next, color: Colors.white70),
                onPressed: () => _switchChannel(1),
              ),
            ],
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
    ..color = const Color(0xFFFF5C8A).withValues(alpha: 0.34)
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    const bars = 24;
    final barWidth = size.width / bars;

    for (var i = 0; i < bars; i++) {
      final ratio = i / bars;
      final val = ratio < 0.5 ? leftLevel : rightLevel;
      final h = (val * size.height * 0.42).clamp(4.0, size.height * 0.55);
      canvas.drawRect(
        Rect.fromLTWH(i * barWidth + 1.5, size.height - h, barWidth - 3, h),
        _barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MusicTvSpectrumPainter oldDelegate) {
    return oldDelegate.leftLevel != leftLevel ||
        oldDelegate.rightLevel != rightLevel;
  }
}
