import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 3 Medium 8: Flat-Screen Widescreen HDTV (2006–2010).
///
/// Built via true paper layering on authentic Pinterest cutouts:
/// - `hdtv_chassis_cutout.png` (glossy black widescreen HDTV frame with transparent screen & stand)
/// - `hdtv_remote_cutout.png` (vertical minimalist black HDTV remote cutout)
/// - Live 16:9 screen behind the real HDTV bezel with translucent OSD HUD and
///   scoped `ValueListenableBuilder` + `RepaintBoundary` sinusoidal audio wave
/// - Direct invisible touch hitboxes mapped onto the real photographed remote keys
class FlatScreenTvMedium extends MediumDefinition {
  const FlatScreenTvMedium();

  static const String _chassisAsset =
      'assets/mediums/flat_screen_tv/hdtv_chassis_cutout.png';
  static const String _remoteAsset =
      'assets/mediums/flat_screen_tv/hdtv_remote_cutout.png';

  @override
  String get id => 'flat_screen_tv';

  @override
  String get name => 'Flat-Screen TV';

  @override
  String get eraLabel => '2006–2010 HDTV';

  @override
  String get shortDescription =>
      'Glossy black widescreen HDTV cutout with live 1080p OSD & sleek IR remote.';

  @override
  String get audioCharacterLabel => 'Thin flat-panel stereo speakers · Living room';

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
  bool _isTvPowerOn = true;
  bool _showOsd = true;
  String _inputSource = 'HDMI 1 · 1080p';

  void _togglePower() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    setState(() => _isTvPowerOn = !_isTvPowerOn);
    if (!_isTvPowerOn && widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else if (_isTvPowerOn && !widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _cycleInput() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() {
      _inputSource = switch (_inputSource) {
        'HDMI 1 · 1080p' => 'HDMI 2 · OPTICAL',
        'HDMI 2 · OPTICAL' => 'COMPONENT · HD',
        _ => 'HDMI 1 · 1080p',
      };
    });
  }

  void _togglePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _adjustVolume(double delta) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    final next = (widget.stage.playback.volume + delta).clamp(0.0, 1.0);
    widget.stage.audioEngine.setVolume(next);
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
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
            flex: 8,
            child: Center(child: _buildAuthenticHdtv(maxWidth: 740)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Center(child: _buildAuthenticHdtvRemote(maxHeight: 330)),
          ),
        ],
      ),
    );
  }

  Widget _buildPortrait() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          // Top: Real Widescreen Black HDTV Cutout with Live 16:9 Screen Layer
          Expanded(
            flex: 5,
            child: Center(child: _buildAuthenticHdtv(maxWidth: 540)),
          ),
          const SizedBox(height: 12),
          // Bottom: Authentic Minimalist Black Vertical Remote Cutout + Status Card
          Expanded(
            flex: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  flex: 4,
                  child: Center(
                    child: _buildAuthenticHdtvRemote(maxHeight: 280),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 6,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF12161E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF283042)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isTvPowerOn
                                    ? const Color(0xFF4BB8FF)
                                    : const Color(0xFFFF4D4D),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _inputSource,
                              style: const TextStyle(
                                color: Color(0xFF4BB8FF),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          track?.title ?? 'No Media Loaded',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track?.artist ?? 'Press Source on remote',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF98A3B8),
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ValueListenableBuilder<Duration>(
                          valueListenable: widget.stage.positionListenable,
                          builder: (context, pos, _) => Text(
                            '${_fmtDuration(pos)} / ${_fmtDuration(playback.duration)}  ·  VOL ${(playback.volume * 100).round()}%',
                            style: const TextStyle(
                              color: Color(0xFF7B879E),
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tap remote: Power · D-Pad (Play/Prev/Next) · Vol & Ch rockers',
                          style: TextStyle(
                            color: Color(0xFF5D687D),
                            fontSize: 9.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Authentic Glossy Black HDTV (`hdtv_chassis_cutout.png`, 600x423)
  /// with punched transparent 16:9 screen aperture `(0.0650, 0.0922) -> (0.9367, 0.7872)`
  /// layered cleanly OVER the live display canvas!
  Widget _buildAuthenticHdtv({required double maxWidth}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: 600.0 / 423.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                // Layer 1 (Back): Live 16:9 HDTV Screen sitting right behind the bezel cutout
                Positioned(
                  left: w * 0.058,
                  top: h * 0.085,
                  width: w * 0.884,
                  height: h * 0.708,
                  child: Container(
                    color: const Color(0xFF04070C),
                    child: _isTvPowerOn
                        ? _buildLiveHdtvScreen()
                        : const Center(
                            child: Text(
                              'STANDBY',
                              style: TextStyle(
                                color: Color(0xFF343B49),
                                fontSize: 11,
                                letterSpacing: 3,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                  ),
                ),

                // Layer 2 (Front): Authentic Transparent-Aperture Glossy HDTV Bezel + Stand Cutout
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Image.asset(
                        FlatScreenTvMedium._chassisAsset,
                        fit: BoxFit.fill,
                        cacheWidth: 800,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLiveHdtvScreen() {
    final playback = widget.stage.playback;
    final track = playback.currentTrack;
    final isPlaying = playback.isPlaying;
    final totalMs = math.max(1, playback.duration.inMilliseconds);

    return GestureDetector(
      onTap: () {
        widget.stage.tactile.trigger(TactileEvent.click);
        setState(() => _showOsd = !_showOsd);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ambient dimly lit album backdrop
          Opacity(
            opacity: 0.30,
            child: TrackArtworkImage(
              track: track,
              fallbackIcon: Icons.desktop_windows,
              fallbackAccent: const Color(0xFF4BB8FF),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF06101E).withValues(alpha: 0.62),
                  const Color(0xFF03060B).withValues(alpha: 0.86),
                ],
              ),
            ),
          ),

          // Scoped Real-Time Sinusoidal Audio Wave Visualizer (never rebuilds TV bezel!)
          RepaintBoundary(
            child: ValueListenableBuilder(
              valueListenable: widget.stage.meterListenable,
              builder: (context, meter, _) {
                return CustomPaint(
                  painter: _FlatTvWaveVisualizerPainter(
                    level: isPlaying ? meter.leftLevel : 0.04,
                    rightLevel: isPlaying ? meter.rightLevel : 0.04,
                    isPlaying: isPlaying,
                  ),
                );
              },
            ),
          ),

          // Center Media Presentation
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 22),
            child: Row(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TrackArtworkImage(
                      track: track,
                      fallbackIcon: Icons.music_note,
                      fallbackAccent: const Color(0xFF4BB8FF),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track?.title ?? 'Select a Song',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        track?.artist ?? 'Mixtape HD Audio',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF9AC8E8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Top Translucent 2008 HDTV On-Screen Display (OSD)
          if (_showOsd)
            Positioned(
              top: 8,
              left: 10,
              right: 10,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A192A).withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF4BB8FF).withValues(alpha: 0.55),
                      ),
                    ),
                    child: Text(
                      _inputSource,
                      style: const TextStyle(
                        color: Color(0xFF8CD5FF),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    isPlaying ? '● PLAYING' : '❚❚ PAUSED',
                    style: const TextStyle(
                      color: Color(0xFF4BB8FF),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),

          // Bottom Slim HD Progress Bar (scoped to positionListenable)
          Positioned(
            left: 12,
            right: 12,
            bottom: 8,
            child: ValueListenableBuilder<Duration>(
              valueListenable: widget.stage.positionListenable,
              builder: (context, pos, _) {
                final liveProgress = (pos.inMilliseconds / totalMs).clamp(
                  0.0,
                  1.0,
                );
                return ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: liveProgress,
                    minHeight: 3,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF4BB8FF),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Authentic Minimalist Black Vertical HDTV Remote (`hdtv_remote_cutout.png`, 143x640)
  /// with direct invisible hitboxes aligned over its photographed buttons.
  Widget _buildAuthenticHdtvRemote({required double maxHeight}) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: AspectRatio(
        aspectRatio: 143.0 / 640.0,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: Image.asset(
                      FlatScreenTvMedium._remoteAsset,
                      fit: BoxFit.fill,
                      cacheWidth: 220,
                    ),
                  ),
                ),

                // Top-left Red POWER button
                Positioned(
                  left: w * 0.08,
                  top: h * 0.03,
                  width: w * 0.34,
                  height: h * 0.08,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _togglePower,
                  ),
                ),

                // Top-right INPUT / SOURCE button -> cycle HDMI / open library on long press
                Positioned(
                  left: w * 0.62,
                  top: h * 0.14,
                  width: w * 0.30,
                  height: h * 0.075,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _cycleInput,
                    onLongPress: widget.stage.openLibrary,
                  ),
                ),

                // Circular D-Pad: Left (Prev), Center (Play/Pause), Right (Next)
                Positioned(
                  left: w * 0.08,
                  top: h * 0.22,
                  width: w * 0.84,
                  height: h * 0.17,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(
                              widget.stage.audioHandler.skipToPrevious(),
                            );
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _togglePlayPause,
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(widget.stage.audioHandler.skipToNext());
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Back (left -> Library) | Home (center -> Hub) | Play/Pause (right)
                Positioned(
                  left: w * 0.06,
                  top: h * 0.40,
                  width: w * 0.88,
                  height: h * 0.09,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            widget.stage.openLibrary();
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            setState(() => _showOsd = !_showOsd);
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _togglePlayPause,
                        ),
                      ),
                    ],
                  ),
                ),

                // Metallic VOL +/- Rocker (left)
                Positioned(
                  left: w * 0.08,
                  top: h * 0.49,
                  width: w * 0.40,
                  height: h * 0.11,
                  child: Column(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _adjustVolume(0.1),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _adjustVolume(-0.1),
                        ),
                      ),
                    ],
                  ),
                ),

                // Metallic CH ^/v Rocker (right -> Next / Prev track)
                Positioned(
                  left: w * 0.52,
                  top: h * 0.49,
                  width: w * 0.40,
                  height: h * 0.11,
                  child: Column(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(widget.stage.audioHandler.skipToNext());
                          },
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            widget.stage.tactile.trigger(TactileEvent.click);
                            unawaited(
                              widget.stage.audioHandler.skipToPrevious(),
                            );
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
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.42)
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  static final Paint _glowPaint = Paint()
    ..color = const Color(0xFF4BB8FF).withValues(alpha: 0.14)
    ..strokeWidth = 6.0
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (!isPlaying) return;

    final centerY = size.height * 0.78;
    final path = Path();
    const points = 32;
    final dx = size.width / points;
    final phase = DateTime.now().millisecondsSinceEpoch / 120.0;

    for (var i = 0; i <= points; i++) {
      final x = i * dx;
      final harmonic = math.sin((i / points) * math.pi * 4 + phase);
      final amp = ((level + rightLevel) * 0.5) * 26.0;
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
    return oldDelegate.level != level ||
        oldDelegate.rightLevel != rightLevel ||
        oldDelegate.isPlaying != isPlaying;
  }
}
