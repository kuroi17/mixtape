import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 2 Medium 6: CRT Television (1990s Trinitron / PVM).
///
/// Authentic curved-glass cathode ray tube television featuring:
/// - Phosphor screen glow, real-time CRT scanlines & glass curvature simulation
/// - Classic 90s fluorescent green On-Screen Display (OSD) HUD (CH 03, AV1, VOL)
/// - Authentic power collapse / turn-on flash animation
/// - Channel switching (CH +/-) mapped to track queue with visual static flicker
/// - Interactive 90s tactile rubber-button remote control
/// - Boxy mid-focused CRT television speaker DSP
class CrtTvMedium extends MediumDefinition {
  const CrtTvMedium();

  @override
  String get id => 'crt_tv';

  @override
  String get name => 'CRT Television';

  @override
  String get eraLabel => '1990s Bedroom';

  @override
  String get shortDescription =>
      'Bulky curved-glass CRT set with scanlines, OSD stamp & retro visualizer.';

  @override
  String get audioCharacterLabel => 'Boxy CRT speaker · Focused mid-band';

  @override
  MediumWave get wave => MediumWave.wave2;

  @override
  IconData get icon => Icons.tv;

  @override
  Color get accentColor => const Color(0xFF6B8AFF);

  @override
  DspProfile get defaultDspProfile => DspPresets.crtTv;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _CrtTvStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _CrtTvStage(stage: stage, isLandscape: true);
  }
}

class _CrtTvStage extends StatefulWidget {
  const _CrtTvStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_CrtTvStage> createState() => _CrtTvStageState();
}

class _CrtTvStageState extends State<_CrtTvStage>
    with SingleTickerProviderStateMixin {
  bool _isTvPowerOn = true;
  final bool _showOsd = true;
  int _currentChannel = 3;
  late AnimationController _collapseAnim;

  @override
  void initState() {
    super.initState();
    _collapseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _collapseAnim.dispose();
    super.dispose();
  }

  void _toggleTvPower() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (_isTvPowerOn) {
      _collapseAnim.reverse().then((_) {
        setState(() {
          _isTvPowerOn = false;
        });
      });
      if (widget.stage.playback.isPlaying) {
        widget.stage.audioHandler.pause();
      }
    } else {
      setState(() {
        _isTvPowerOn = true;
      });
      _collapseAnim.forward();
      widget.stage.audioHandler.play();
    }
  }

  void _changeChannel(int delta) {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _currentChannel = ((_currentChannel + delta - 1) % 99) + 1;
    });

    if (delta > 0) {
      widget.stage.audioHandler.skipToNext();
    } else {
      widget.stage.audioHandler.skipToPrevious();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF090B0E),
      child: SafeArea(
        child: Column(
          children: [
            _buildCrtHeader(),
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

  Widget _buildCrtHeader() {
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
          const Icon(Icons.tv, color: Color(0xFF6B8AFF), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'TRINITRON COLOR TV / PVM-20',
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
              color: _isTvPowerOn
                  ? const Color(0xFF28D8A3)
                  : const Color(0xFFFF5252),
            ),
            tooltip: 'TV Power',
            onPressed: _toggleTvPower,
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
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 295),
        decoration: BoxDecoration(
          color: const Color(0xFF1E2129),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF353C4B), width: 5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.9),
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
                  borderRadius: BorderRadius.circular(15),
                  gradient: const RadialGradient(
                    center: Alignment.center,
                    radius: 1.2,
                    colors: [
                      Color(0xFF262C38),
                      Color(0xFF151821),
                      Color(0xFF0D0F14),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: _buildCurvedScreenBay(),
                    ),
                  ),
                  const SizedBox(width: 14),
                  _buildTvFrontPanelControls(compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitTvAndRemote() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C2028),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF313847), width: 5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.7),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: _buildCurvedScreenBay(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFF12141A),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                              color: const Color(0xFF252B37), width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                              20,
                              (_) => Container(
                                  width: 2,
                                  height: 8,
                                  color: const Color(0xFF2C3444))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isTvPowerOn
                            ? const Color(0xFF28D8A3)
                            : const Color(0xFFFF5252),
                        boxShadow: [
                          BoxShadow(
                            color: (_isTvPowerOn
                                    ? const Color(0xFF28D8A3)
                                    : const Color(0xFFFF5252))
                                .withValues(alpha: 0.8),
                            blurRadius: 6,
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildTactileTvRemote(),
        ],
      ),
    );
  }

  Widget _buildCurvedScreenBay() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: Colors.black,
        child: AnimatedBuilder(
          animation: _collapseAnim,
          builder: (context, child) {
            final val = _collapseAnim.value;
            if (val <= 0.01) {
              return Container(color: const Color(0xFF050608));
            }
            final scaleY = (val * 1.5).clamp(0.005, 1.0);
            final scaleX = val > 0.4 ? 1.0 : (val / 0.4).clamp(0.01, 1.0);

            return Transform.scale(
              scaleX: scaleX,
              scaleY: scaleY,
              child: Stack(
                children: [
                  Positioned.fill(child: _buildCrtScreenContent()),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _CrtScanlinesPainter(),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.12),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.45),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_showOsd && _isTvPowerOn)
                    Positioned(
                      top: 14,
                      left: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CH ${_currentChannel.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: Color(0xFF38FF68),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                              shadows: [
                                Shadow(
                                    color: Color(0xFF28D8A3), blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'AV1 STEREO',
                            style: TextStyle(
                              color: Color(0xFF38FF68),
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCrtScreenContent() {
    final track = widget.stage.playback.currentTrack;
    final meter = widget.stage.meter;
    final isPlaying = widget.stage.playback.isPlaying;

    return Container(
      color: const Color(0xFF070B10),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.35,
              child: TrackArtworkImage(
                track: track,
                fallbackIcon: Icons.tv,
                fallbackAccent: const Color(0xFF6B8AFF),
              ),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CrtOscilloscopePainter(
                  meterLevel: isPlaying ? meter.leftLevel : 0.05,
                  isPlaying: isPlaying,
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.black.withValues(alpha: 0.65),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (track?.title ?? 'MIXTAPE BROADCAST').toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF52FF8B),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (track?.artist ?? 'INSERT MEDIA').toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF8BEFB2),
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTvFrontPanelControls({bool compact = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildTvRoundBtn(
          icon: Icons.power_settings_new,
          label: 'POWER',
          color: _isTvPowerOn ? const Color(0xFF28D8A3) : const Color(0xFFFF5252),
          compact: compact,
          onTap: _toggleTvPower,
        ),
        SizedBox(height: compact ? 6 : 10),
        _buildTvRoundBtn(
          icon: Icons.keyboard_arrow_up,
          label: 'CH +',
          color: const Color(0xFF9AA7BE),
          compact: compact,
          onTap: () => _changeChannel(1),
        ),
        _buildTvRoundBtn(
          icon: Icons.keyboard_arrow_down,
          label: 'CH -',
          color: const Color(0xFF9AA7BE),
          compact: compact,
          onTap: () => _changeChannel(-1),
        ),
        SizedBox(height: compact ? 6 : 10),
        _buildTvRoundBtn(
          icon: Icons.volume_up,
          label: 'VOL +',
          color: const Color(0xFF9AA7BE),
          compact: compact,
          onTap: () {
            widget.stage.tactile.trigger(TactileEvent.click);
            final v = (widget.stage.playback.volume + 0.1).clamp(0.0, 1.0);
            widget.stage.audioEngine.setVolume(v);
          },
        ),
        _buildTvRoundBtn(
          icon: Icons.volume_down,
          label: 'VOL -',
          color: const Color(0xFF9AA7BE),
          compact: compact,
          onTap: () {
            widget.stage.tactile.trigger(TactileEvent.click);
            final v = (widget.stage.playback.volume - 0.1).clamp(0.0, 1.0);
            widget.stage.audioEngine.setVolume(v);
          },
        ),
      ],
    );
  }

  Widget _buildTvRoundBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    final btnSize = compact ? 36.0 : 44.0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(btnSize / 2),
      child: Container(
        width: btnSize,
        height: btnSize,
        decoration: BoxDecoration(
          color: const Color(0xFF161A22),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF333B49), width: 1.5),
        ),
        child: Center(
          child: Icon(icon, color: color, size: compact ? 16 : 20),
        ),
      ),
    );
  }

  Widget _buildTactileTvRemote() {
    return Container(
      width: 240,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF14171E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF2C3443), width: 2),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('CRT-90 / MIXTAPE',
                  style: TextStyle(
                      color: Color(0xFF586377),
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      fontFamily: 'monospace')),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.power_settings_new,
                    color: Color(0xFFFF5252), size: 18),
                onPressed: _toggleTvPower,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  _buildRemoteBtn('CH ▲', () => _changeChannel(1)),
                  const SizedBox(height: 6),
                  _buildRemoteBtn('CH ▼', () => _changeChannel(-1)),
                ],
              ),
              InkWell(
                onTap: () {
                  widget.stage.tactile.trigger(TactileEvent.heavySwitch);
                  if (widget.stage.playback.isPlaying) {
                    widget.stage.audioHandler.pause();
                  } else {
                    widget.stage.audioHandler.play();
                  }
                },
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF28D8A3),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF28D8A3).withValues(alpha: 0.4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.stage.playback.isPlaying
                        ? Icons.pause
                        : Icons.play_arrow,
                    color: const Color(0xFF091410),
                    size: 28,
                  ),
                ),
              ),
              Column(
                children: [
                  _buildRemoteBtn('VOL +', () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    final v = (widget.stage.playback.volume + 0.1).clamp(0.0, 1.0);
                    widget.stage.audioEngine.setVolume(v);
                  }),
                  const SizedBox(height: 6),
                  _buildRemoteBtn('VOL -', () {
                    widget.stage.tactile.trigger(TactileEvent.click);
                    final v = (widget.stage.playback.volume - 0.1).clamp(0.0, 1.0);
                    widget.stage.audioEngine.setVolume(v);
                  }),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildRemoteNumberKey('1'),
              _buildRemoteNumberKey('2'),
              _buildRemoteNumberKey('3'),
              _buildRemoteNumberKey('AV'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteBtn(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 52,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFF222834),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF3B4659), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFD3DAE8),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteNumberKey(String label) {
    return InkWell(
      onTap: () {
        widget.stage.tactile.trigger(TactileEvent.click);
        final queue = widget.stage.playback.queue;
        if (queue.isNotEmpty && int.tryParse(label) != null) {
          final idx = (int.parse(label) - 1) % queue.length;
          widget.stage.audioHandler.skipToQueueItem(idx);
        }
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 38,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFF1B202A),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFF2D3646), width: 1),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8A96AC),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }
}

class _CrtScanlinesPainter extends CustomPainter {
  static final Paint _linePaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.28)
    ..strokeWidth = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    for (double y = 0; y < size.height; y += 3.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CrtOscilloscopePainter extends CustomPainter {
  _CrtOscilloscopePainter({
    required this.meterLevel,
    required this.isPlaying,
  });

  final double meterLevel;
  final bool isPlaying;

  static final Paint _scopePaint = Paint()
    ..color = const Color(0xFF38FF68).withValues(alpha: 0.8)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final midY = size.height / 2;
    path.moveTo(0, midY);

    const points = 80;
    for (int i = 0; i < points; i++) {
      final x = (i / (points - 1)) * size.width;
      final wave = isPlaying
          ? math.sin(i * 0.35 + DateTime.now().millisecond / 50) *
              meterLevel *
              size.height *
              0.3
          : 0.0;
      path.lineTo(x, midY + wave);
    }

    canvas.drawPath(path, _scopePaint);
  }

  @override
  bool shouldRepaint(covariant _CrtOscilloscopePainter oldDelegate) =>
      oldDelegate.meterLevel != meterLevel || oldDelegate.isPlaying != isPlaying;
}
