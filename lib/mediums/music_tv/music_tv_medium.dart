import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 9: 24/7 Music Television Broadcast Channel.
///
/// Pure floating authentic studio broadcast monitor (`pvm_monitor_cutout.png`)
/// with ZERO external Flutter control boxes:
/// - Glowing red ON-AIR tally lamp overlaid on the real top tally glass
/// - Live 4:3 broadcast picture tube with lower-third chyron, 24-band live
///   spectrum, SMPTE color bars, tap-to-play/pause, and horizontal channel swipe
/// - Every real front-bezel control wired directly on the PVM chin:
///   left studio keys (`CH -`, `CH +`, `BARS`, `LIB`), rotating `CHROMA` &
///   `VOLUME` rotary pots (`HardwareRotaryKnob`), and right square `POWER` key
class MusicTvMedium extends MediumDefinition {
  const MusicTvMedium();

  static const String _pvmChassisAsset =
      'assets/mediums/music_tv/pvm_monitor_cutout.png';
  static const String _smpteBarsAsset =
      'assets/mediums/music_tv/smpte_color_bars.jpg';
  static const String _knobAsset =
      'assets/mediums/car_stereo/knob_car_dial.png';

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
  double _broadcastPunch = 0.55;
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

    _staticBurstTimer = Timer(const Duration(milliseconds: 340), () {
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

  void _setBroadcastPunch(double value) {
    final next = value.clamp(0.0, 1.0);
    setState(() => _broadcastPunch = next);
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    final profile = widget.stage.dsp.profile;
    widget.stage.audioEngine.applyDspProfile(
      profile.copyWith(
        eqEnabled: true,
        eqBassGain: 1.0 + next * 0.45,
        eqTrebleGain: 1.0 + next * 0.45,
        saturationEnabled: next > 0.15,
        saturationAmount: 0.12 + next * 0.22,
        saturationWet: 0.18 + next * 0.26,
      ),
    );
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        widget.isLandscape ? 16 : 10,
        6,
        widget.isLandscape ? 16 : 10,
        widget.isLandscape ? 10 : 14,
      ),
      child: Center(child: _buildAuthenticPvmMonitor()),
    );
  }

  /// Authentic Studio Broadcast PVM Monitor (`pvm_monitor_cutout.png`, 695x758)
  /// with glowing tally lamp, live 4:3 tube, rotating PVM pots, and real bezel keys.
  Widget _buildAuthenticPvmMonitor() {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;

    return AspectRatio(
      aspectRatio: 695.0 / 758.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final knobDia = w * 0.068;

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
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF2E4C).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFFF2E4C),
                            blurRadius: 14,
                            spreadRadius: 1.5,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Layer 3: Live 4:3 Broadcast Tube (tap = Play/Pause, swipe = Change Channel)
              Positioned(
                left: w * 0.138,
                top: h * 0.278,
                width: w * 0.722,
                height: h * 0.478,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GestureDetector(
                    onTap: _togglePlayPause,
                    onHorizontalDragEnd: (d) {
                      final vx = d.primaryVelocity ?? 0.0;
                      if (vx < -140) {
                        _switchChannel(1);
                      } else if (vx > 140) {
                        _switchChannel(-1);
                      }
                    },
                    child: _buildBroadcastScreen(),
                  ),
                ),
              ),

              // Layer 4: Left 6 Studio Push-Keys on real PVM bezel
              // Top row: CH- | CH+ | SMPTE BARS
              Positioned(
                left: w * 0.085,
                top: h * 0.875,
                width: w * 0.155,
                height: h * 0.042,
                child: Row(
                  children: [
                    Expanded(
                      child: _pvmKey(onTap: () => _switchChannel(-1)),
                    ),
                    Expanded(
                      child: _pvmKey(onTap: () => _switchChannel(1)),
                    ),
                    Expanded(
                      child: _pvmKey(
                        active: _showColorBars,
                        onTap: _toggleColorBars,
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom row: Open Library
              Positioned(
                left: w * 0.085,
                top: h * 0.922,
                width: w * 0.155,
                height: h * 0.042,
                child: _pvmKey(
                  onTap: () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    widget.stage.openLibrary();
                  },
                ),
              ),

              // Layer 5: Real Rotating CHROMA (Broadcast Punch) & VOLUME Knobs on PVM bezel
              Positioned(
                left: w * 0.550 - knobDia / 2,
                top: h * 0.918 - knobDia / 2,
                child: HardwareRotaryKnob(
                  assetPath: MusicTvMedium._knobAsset,
                  value: _broadcastPunch,
                  size: knobDia,
                  indicatorColor: const Color(0xFFFF5C8A),
                  onChanged: _setBroadcastPunch,
                ),
              ),
              Positioned(
                left: w * 0.758 - knobDia / 2,
                top: h * 0.918 - knobDia / 2,
                child: HardwareRotaryKnob(
                  assetPath: MusicTvMedium._knobAsset,
                  value: playback.volume,
                  size: knobDia,
                  indicatorColor: const Color(0xFFFFFFFF),
                  onTap: _togglePlayPause,
                  onChanged: (v) {
                    widget.stage.audioEngine.setVolume(v);
                    widget.stage.tactile.trigger(TactileEvent.wheelTick);
                  },
                ),
              ),

              // Layer 6: Bottom-right square POWER key -> Play / Pause + ON AIR
              Positioned(
                left: w * 0.845,
                top: h * 0.885,
                width: w * 0.075,
                height: h * 0.075,
                child: _pvmKey(active: isPlaying, onTap: _togglePlayPause),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pvmKey({required VoidCallback onTap, bool active = false}) {
    return Material(
      color: active
          ? const Color(0xFFFF5C8A).withValues(alpha: 0.28)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        splashColor: const Color(0xFFFF5C8A).withValues(alpha: 0.35),
        highlightColor: Colors.white.withValues(alpha: 0.16),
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
                Colors.black.withValues(alpha: 0.86),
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

        // Top-left Live ON-AIR / VOL badge
        Positioned(
          top: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: Colors.black.withValues(alpha: 0.65),
            child: Text(
              '${isPlaying ? '● ON AIR' : '❚❚ STANDBY'} · VOL ${(playback.volume * 100).round()}',
              style: TextStyle(
                color: isPlaying ? const Color(0xFFFF5C8A) : Colors.white60,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ),

        // Top-right Broadcast Channel Bug
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFF5C8A).withValues(alpha: 0.90),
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
              color: Colors.black.withValues(alpha: 0.80),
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
