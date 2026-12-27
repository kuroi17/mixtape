import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 1 Medium 3: Cassette Deck (1980s–1990s).
///
/// Built from authentic brushed steel plates (`deck_dark_metal.jpg`,
/// `deck_silver_metal.jpg`), a real clear cassette shell (`cassette_shell.png`),
/// and dual rotating 6-tooth reel cogs (`tape_spool.png`) with dynamic
/// progress-linked magnetic tape pack shift, chunky mechanical piano keys,
/// hold-to-whir FF/REW scrubbing, and live Type I / Type II CrO2 tape EQ.
class CassettePlayerMedium extends MediumDefinition {
  const CassettePlayerMedium();

  static const String _shellAsset =
      'assets/mediums/cassette_player/cassette_shell.png';
  static const String _spoolAsset =
      'assets/mediums/cassette_player/tape_spool.png';
  static const String _darkMetalAsset =
      'assets/mediums/cassette_player/deck_dark_metal.jpg';
  static const String _silverMetalAsset =
      'assets/mediums/cassette_player/deck_silver_metal.jpg';
  static const String _volKnobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

  static const DspProfile chromeTapeProfile = DspProfile(
    id: 'cassette_chrome_type2',
    name: 'Cassette Type II CrO2',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 11200,
    biquadResonance: 0.8,
    biquadWet: 0.82,
    eqEnabled: true,
    eqBassGain: 1.12,
    eqMidGain: 1.08,
    eqTrebleGain: 0.94,
    saturationEnabled: true,
    saturationAmount: 0.16,
    saturationWet: 0.35,
    wowFlutterDepth: 0.0024,
    wowFlutterPeriodMs: 740,
    ambientTexture: AmbientTextureId.tapeHiss,
    ambientVolume: 0.10,
  );

  @override
  String get id => 'cassette_player';

  @override
  String get name => 'Cassette Deck';

  @override
  String get eraLabel => '1980s–1990s';

  @override
  String get shortDescription =>
      'Clear dual-reel cassette window with chunky mechanical piano keys.';

  @override
  String get audioCharacterLabel => 'Tape saturation · Wow/flutter · Soft hiss';

  @override
  MediumWave get wave => MediumWave.wave1;

  @override
  IconData get icon => Icons.voicemail;

  @override
  Color get accentColor => const Color(0xFFF2B632);

  @override
  DspProfile get defaultDspProfile => DspPresets.cassette;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _CassetteDeckStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _CassetteDeckStage(stage: stage, isLandscape: true);
  }
}

class _CassetteDeckStage extends StatefulWidget {
  const _CassetteDeckStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_CassetteDeckStage> createState() => _CassetteDeckStageState();
}

class _CassetteDeckStageState extends State<_CassetteDeckStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _reelTicker;
  Duration _lastTick = Duration.zero;
  final ValueNotifier<({double left, double right})> _reelAngles =
      ValueNotifier<({double left, double right})>((left: 0.0, right: 0.0));

  bool _silverDeck = false;
  bool _chromeType2 = false;
  int _scrubDirection = 0; // -1 = REW, 0 = none, +1 = FF
  Timer? _scrubTimer;
  DateTime? _scrubPressStart;
  bool _scrubDidSeek = false;

  @override
  void initState() {
    super.initState();
    _chromeType2 =
        widget.stage.dsp.profile.id ==
        CassettePlayerMedium.chromeTapeProfile.id;
    _reelTicker = createTicker(_onReelTick)..start();
  }

  @override
  void dispose() {
    _scrubTimer?.cancel();
    _reelTicker.dispose();
    _reelAngles.dispose();
    super.dispose();
  }

  void _onReelTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = elapsed;

    final playback = widget.stage.playback;
    if (!playback.isPlaying && _scrubDirection == 0) return;

    final totalMs = math.max(1, playback.duration.inMilliseconds);
    final progress =
        (widget.stage.positionListenable.value.inMilliseconds / totalMs).clamp(
          0.0,
          1.0,
        );

    // Authentic cassette physics: smaller tape pack spins faster for constant linear tape speed
    final baseSpeed = _scrubDirection != 0 ? 14.5 * _scrubDirection : 2.6;
    final leftFactor = 0.72 + progress * 0.55;
    final rightFactor = 1.27 - progress * 0.55;

    final cur = _reelAngles.value;
    _reelAngles.value = (
      left: (cur.left - baseSpeed * leftFactor * dt) % (math.pi * 2),
      right: (cur.right - baseSpeed * rightFactor * dt) % (math.pi * 2),
    );
  }

  void _startScrub(int direction) {
    _scrubTimer?.cancel();
    _scrubPressStart = DateTime.now();
    _scrubDidSeek = false;
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    setState(() => _scrubDirection = direction);

    void stepSeek() {
      _scrubDidSeek = true;
      final playback = widget.stage.playback;
      final totalMs = playback.duration.inMilliseconds;
      if (totalMs <= 0) return;
      final nextMs =
          (widget.stage.positionListenable.value.inMilliseconds +
                  direction * 1500)
              .clamp(0, totalMs);
      widget.stage.tactile.trigger(TactileEvent.wheelTick, volumeOverride: 0.35);
      unawaited(widget.stage.audioHandler.seek(Duration(milliseconds: nextMs)));
    }

    _scrubTimer = Timer.periodic(
      const Duration(milliseconds: 220),
      (_) => stepSeek(),
    );
  }

  void _stopScrub() {
    if (_scrubDirection == 0) return;
    final dir = _scrubDirection;
    final elapsedMs = _scrubPressStart == null
        ? 999
        : DateTime.now().difference(_scrubPressStart!).inMilliseconds;
    _scrubTimer?.cancel();
    setState(() => _scrubDirection = 0);

    // Quick tap on REW / FF skips track; hold whir-scrubs tape!
    if (!_scrubDidSeek && elapsedMs < 240) {
      if (dir < 0) {
        unawaited(widget.stage.audioHandler.skipToPrevious());
      } else {
        unawaited(widget.stage.audioHandler.skipToNext());
      }
    } else {
      widget.stage.tactile.trigger(TactileEvent.click);
    }
  }

  void _pressPlay() {
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    unawaited(widget.stage.audioHandler.play());
  }

  void _pressPause() {
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _pressStop() {
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    unawaited(widget.stage.audioHandler.pause());
    unawaited(widget.stage.audioHandler.seek(Duration.zero));
  }

  void _pressEject() {
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    widget.stage.openLibrary();
  }

  void _toggleTapeType() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    final next = !_chromeType2;
    setState(() => _chromeType2 = next);
    widget.stage.audioEngine.applyDspProfile(
      next ? CassettePlayerMedium.chromeTapeProfile : DspPresets.cassette,
    );
  }

  void _toggleDeckFinish() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _silverDeck = !_silverDeck);
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape
        ? _buildLandscape(context)
        : _buildPortrait(context);
  }

  Widget _buildPortrait(BuildContext context) {
    final playback = widget.stage.playback;
    final totalMs = math.max(1, playback.duration.inMilliseconds);
    final progress =
        (widget.stage.positionListenable.value.inMilliseconds / totalMs).clamp(
          0.0,
          1.0,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: _CassetteMetalHousing(
        silverDeck: _silverDeck,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              // Top badge row: Tape Counter + Tape Type + Finish toggle
              Row(
                children: [
                  _TapeCounterReadout(
                    positionListenable: widget.stage.positionListenable,
                    isPlaying: playback.isPlaying,
                    scrubDirection: _scrubDirection,
                  ),
                  const Spacer(),
                  _DeckMiniSwitch(
                    label: _chromeType2 ? 'CrO2 II' : 'NORM I',
                    active: _chromeType2,
                    onTap: _toggleTapeType,
                  ),
                  const SizedBox(width: 6),
                  _DeckMiniSwitch(
                    label: _silverDeck ? 'SILVER' : 'STEEL',
                    active: _silverDeck,
                    onTap: _toggleDeckFinish,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Main Cassette Window Bay
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1116),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _AnimatedCassetteUnit(
                      stage: widget.stage,
                      reelAngles: _reelAngles,
                      progress: progress,
                      chromeType2: _chromeType2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Live L/R amber peak LED meter + track prev/next quick strip
              _CassettePeakStrip(stage: widget.stage, silverDeck: _silverDeck),
              const SizedBox(height: 12),

              // Chunky bottom mechanical piano-key transport deck
              _PianoKeyTransportDeck(
                isPlaying: playback.isPlaying,
                scrubDirection: _scrubDirection,
                silverDeck: _silverDeck,
                onRewDown: () => _startScrub(-1),
                onRewUp: _stopScrub,
                onPlay: _pressPlay,
                onFfDown: () => _startScrub(1),
                onFfUp: _stopScrub,
                onPause: _pressPause,
                onStop: _pressStop,
                onEject: _pressEject,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandscape(BuildContext context) {
    final playback = widget.stage.playback;
    final totalMs = math.max(1, playback.duration.inMilliseconds);
    final progress =
        (widget.stage.positionListenable.value.inMilliseconds / totalMs).clamp(
          0.0,
          1.0,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: _CassetteMetalHousing(
        silverDeck: _silverDeck,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            children: [
              // Upper ~66%: Wide illuminated cassette window + side counter & switches
              Expanded(
                flex: 65,
                child: Row(
                  children: [
                    // Left bay: Wide Cassette Window
                    Expanded(
                      flex: 7,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1116),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 1.4,
                          ),
                        ),
                        child: Center(
                          child: _AnimatedCassetteUnit(
                            stage: widget.stage,
                            reelAngles: _reelAngles,
                            progress: progress,
                            chromeType2: _chromeType2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Right bay: Counter, Live Peak Meter, Track Skip, Type I/II
                    Expanded(
                      flex: 4,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _TapeCounterReadout(
                                  positionListenable:
                                      widget.stage.positionListenable,
                                  isPlaying: playback.isPlaying,
                                  scrubDirection: _scrubDirection,
                                ),
                              ),
                            ],
                          ),
                          _CassettePeakStrip(
                            stage: widget.stage,
                            silverDeck: _silverDeck,
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _DeckMiniSwitch(
                                label: _chromeType2 ? 'TYPE II CrO2' : 'TYPE I',
                                active: _chromeType2,
                                onTap: _toggleTapeType,
                              ),
                              _DeckMiniSwitch(
                                label: _silverDeck ? 'SILVER' : 'STEEL',
                                active: _silverDeck,
                                onTap: _toggleDeckFinish,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Lower ~34%: Full-width chunky mechanical piano keys
              _PianoKeyTransportDeck(
                isPlaying: playback.isPlaying,
                scrubDirection: _scrubDirection,
                silverDeck: _silverDeck,
                compactHeight: true,
                onRewDown: () => _startScrub(-1),
                onRewUp: _stopScrub,
                onPlay: _pressPlay,
                onFfDown: () => _startScrub(1),
                onFfUp: _stopScrub,
                onPause: _pressPause,
                onStop: _pressStop,
                onEject: _pressEject,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CassetteMetalHousing extends StatelessWidget {
  const _CassetteMetalHousing({required this.silverDeck, required this.child});

  final bool silverDeck;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: silverDeck ? const Color(0xFF7B848E) : const Color(0xFF454B53),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              silverDeck
                  ? CassettePlayerMedium._silverMetalAsset
                  : CassettePlayerMedium._darkMetalAsset,
              fit: BoxFit.cover,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: silverDeck ? 0.22 : 0.08),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.26),
                  ],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Renders the authentic transparent cassette (`cassette_shell.png`), dynamic
/// left/right magnetic tape pack thickness, dual spinning 6-tooth cogs
/// (`tape_spool.png`), and classic handwritten-style mixtape label strip.
class _AnimatedCassetteUnit extends StatelessWidget {
  const _AnimatedCassetteUnit({
    required this.stage,
    required this.reelAngles,
    required this.progress,
    required this.chromeType2,
  });

  final MediumStageContext stage;
  final ValueListenable<({double left, double right})> reelAngles;
  final double progress;
  final bool chromeType2;

  @override
  Widget build(BuildContext context) {
    final track = stage.playback.currentTrack;

    return AspectRatio(
      aspectRatio: 1200.0 / 801.0,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          // Measured exact spool hub centers on cassette_shell.png (1200x801)
          final leftCenter = Offset(w * 0.2880, h * 0.4765);
          final rightCenter = Offset(w * 0.7120, h * 0.4817);
          final cogDiameter = w * 0.232;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // 1. Dark recessed magnetic tape-well interior & dynamic tape pack shift
              Positioned.fill(
                child: CustomPaint(
                  painter: _TapePackPainter(
                    leftCenter: leftCenter,
                    rightCenter: rightCenter,
                    hubRadius: cogDiameter * 0.5,
                    progress: progress,
                  ),
                ),
              ),

              // 2. Left spinning 6-tooth cassette cog (exact alignment)
              Positioned(
                left: leftCenter.dx - cogDiameter / 2,
                top: leftCenter.dy - cogDiameter / 2,
                width: cogDiameter,
                height: cogDiameter,
                child: RepaintBoundary(
                  child: ValueListenableBuilder<({double left, double right})>(
                    valueListenable: reelAngles,
                    builder: (context, angles, spoolChild) =>
                        Transform.rotate(angle: angles.left, child: spoolChild),
                    child: Image.asset(
                      CassettePlayerMedium._spoolAsset,
                      fit: BoxFit.contain,
                      cacheWidth: 256,
                    ),
                  ),
                ),
              ),

              // 3. Right spinning 6-tooth cassette cog (exact alignment)
              Positioned(
                left: rightCenter.dx - cogDiameter / 2,
                top: rightCenter.dy - cogDiameter / 2,
                width: cogDiameter,
                height: cogDiameter,
                child: RepaintBoundary(
                  child: ValueListenableBuilder<({double left, double right})>(
                    valueListenable: reelAngles,
                    builder: (context, angles, spoolChild) => Transform.rotate(
                      angle: angles.right,
                      child: spoolChild,
                    ),
                    child: Image.asset(
                      CassettePlayerMedium._spoolAsset,
                      fit: BoxFit.contain,
                      cacheWidth: 256,
                    ),
                  ),
                ),
              ),

              // 4. Authentic clear plastic cassette shell overlay
              Positioned.fill(
                child: IgnorePointer(
                  child: Image.asset(
                    CassettePlayerMedium._shellAsset,
                    fit: BoxFit.fill,
                    cacheWidth: 800,
                  ),
                ),
              ),

              // 5. Classic top mixtape sticker strip (keeps spool windows unobstructed)
              Positioned(
                left: w * 0.09,
                right: w * 0.09,
                top: h * 0.085,
                height: h * 0.20,
                child: GestureDetector(
                  onTap: stage.openLibrary,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: w * 0.032,
                      vertical: h * 0.014,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3EBD9).withValues(alpha: 0.93),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFFB5A48B),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.24),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: chromeType2
                                ? const Color(0xFF1F3B5C)
                                : const Color(0xFFB74523),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                          child: Text(
                            'A',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: math.max(9.0, h * 0.055),
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track?.title ?? 'UNTITLED MIXTAPE',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: math.max(9.5, h * 0.056),
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1E1A16),
                                  height: 1.05,
                                ),
                              ),
                              Text(
                                track?.artist ?? 'Tap sticker to load tape',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: math.max(8.0, h * 0.044),
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF5A5045),
                                  height: 1.05,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          chromeType2 ? 'C-60 CrO2' : 'C-60 LN',
                          style: TextStyle(
                            fontSize: math.max(7.5, h * 0.038),
                            fontWeight: FontWeight.w800,
                            fontFamily: 'monospace',
                            color: const Color(0xFF6B5D4D),
                          ),
                        ),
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
}

class _TapePackPainter extends CustomPainter {
  const _TapePackPainter({
    required this.leftCenter,
    required this.rightCenter,
    required this.hubRadius,
    required this.progress,
  });

  final Offset leftCenter;
  final Offset rightCenter;
  final double hubRadius;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Magnetic oxide tape pack shrinks on left supply reel and grows on right take-up reel
    final maxExtra = hubRadius * 0.85;
    final minExtra = hubRadius * 0.14;
    final leftOuterR = hubRadius + minExtra + (1.0 - progress) * (maxExtra - minExtra);
    final rightOuterR = hubRadius + minExtra + progress * (maxExtra - minExtra);

    final packPaint = Paint()..color = const Color(0xFF1A1412);
    final sheenPaint = Paint()
      ..color = const Color(0xFF3E3028).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Draw dark deck spindles behind hub holes
    final spindleBg = Paint()..color = const Color(0xFF101318);
    canvas.drawCircle(leftCenter, leftOuterR, packPaint);
    canvas.drawCircle(rightCenter, rightOuterR, packPaint);

    // Subtle concentric tape winding lines
    for (double f = 0.25; f <= 0.9; f += 0.32) {
      canvas.drawCircle(
        leftCenter,
        hubRadius + (leftOuterR - hubRadius) * f,
        sheenPaint,
      );
      canvas.drawCircle(
        rightCenter,
        hubRadius + (rightOuterR - hubRadius) * f,
        sheenPaint,
      );
    }

    canvas.drawCircle(leftCenter, hubRadius * 0.72, spindleBg);
    canvas.drawCircle(rightCenter, hubRadius * 0.72, spindleBg);
  }

  @override
  bool shouldRepaint(covariant _TapePackPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _TapeCounterReadout extends StatelessWidget {
  const _TapeCounterReadout({
    required this.positionListenable,
    required this.isPlaying,
    required this.scrubDirection,
  });

  final ValueListenable<Duration> positionListenable;
  final bool isPlaying;
  final int scrubDirection;

  @override
  Widget build(BuildContext context) {
    final status = scrubDirection < 0
        ? 'REW <<'
        : scrubDirection > 0
        ? 'FF >>'
        : isPlaying
        ? 'PLAY'
        : 'STOP';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1216),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scrubDirection != 0
                  ? const Color(0xFFF2B632)
                  : isPlaying
                  ? const Color(0xFF34E57A)
                  : const Color(0xFF565E68),
            ),
          ),
          const SizedBox(width: 7),
          ValueListenableBuilder<Duration>(
            valueListenable: positionListenable,
            builder: (context, pos, _) => Text(
              formatHardwareTime(pos),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: Color(0xFFFFC65C),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            status,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF9EB0C4),
            ),
          ),
        ],
      ),
    );
  }
}

class _CassettePeakStrip extends StatelessWidget {
  const _CassettePeakStrip({required this.stage, required this.silverDeck});

  final MediumStageContext stage;
  final bool silverDeck;

  @override
  Widget build(BuildContext context) {
    final playing = stage.playback.isPlaying;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF101419),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24),
            ),
            child: RepaintBoundary(
              child: ValueListenableBuilder(
                valueListenable: stage.meterListenable,
                builder: (context, meter, _) {
                  final left = playing ? meter.leftLevel : 0.0;
                  final right = playing ? meter.rightLevel : 0.0;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LedMeterRow(label: 'L', level: left),
                      const SizedBox(height: 5),
                      _LedMeterRow(label: 'R', level: right),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        HardwareRotaryKnob(
          assetPath: CassettePlayerMedium._volKnobAsset,
          value: stage.playback.volume,
          size: 46,
          label: 'OUTPUT',
          labelColor: silverDeck
              ? const Color(0xFF28303A)
              : const Color(0xFFD6CEC2),
          onChanged: (v) {
            stage.tactile.trigger(TactileEvent.wheelTick);
            stage.audioEngine.setVolume(v);
          },
        ),
      ],
    );
  }
}

class _LedMeterRow extends StatelessWidget {
  const _LedMeterRow({required this.label, required this.level});

  final String label;
  final double level;

  @override
  Widget build(BuildContext context) {
    const segments = 12;
    final lit = (level.clamp(0.0, 1.0) * segments).round();

    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w800,
            color: Color(0xFF9FB0C2),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Row(
            children: List.generate(segments, (i) {
              final active = i < lit;
              final segColor = i >= 10
                  ? const Color(0xFFFF4D4D)
                  : i >= 7
                  ? const Color(0xFFF2B632)
                  : const Color(0xFF34E57A);
              return Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(1.5),
                    color: active ? segColor : const Color(0xFF252D36),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _PianoKeyTransportDeck extends StatelessWidget {
  const _PianoKeyTransportDeck({
    required this.isPlaying,
    required this.scrubDirection,
    required this.silverDeck,
    required this.onRewDown,
    required this.onRewUp,
    required this.onPlay,
    required this.onFfDown,
    required this.onFfUp,
    required this.onPause,
    required this.onStop,
    required this.onEject,
    this.compactHeight = false,
  });

  final bool isPlaying;
  final int scrubDirection;
  final bool silverDeck;
  final VoidCallback onRewDown;
  final VoidCallback onRewUp;
  final VoidCallback onPlay;
  final VoidCallback onFfDown;
  final VoidCallback onFfUp;
  final VoidCallback onPause;
  final VoidCallback onStop;
  final VoidCallback onEject;
  final bool compactHeight;

  @override
  Widget build(BuildContext context) {
    final keyHeight = compactHeight ? 48.0 : 58.0;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MechanicalPianoKey(
              icon: Icons.fast_rewind,
              label: 'REW',
              height: keyHeight,
              latched: scrubDirection < 0,
              silverDeck: silverDeck,
              onTapDown: onRewDown,
              onTapUp: onRewUp,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 2,
            child: _MechanicalPianoKey(
              icon: Icons.play_arrow,
              label: 'PLAY',
              height: keyHeight,
              latched: isPlaying && scrubDirection == 0,
              accentLed: const Color(0xFF34E57A),
              silverDeck: silverDeck,
              onTap: onPlay,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _MechanicalPianoKey(
              icon: Icons.fast_forward,
              label: 'FF',
              height: keyHeight,
              latched: scrubDirection > 0,
              silverDeck: silverDeck,
              onTapDown: onFfDown,
              onTapUp: onFfUp,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _MechanicalPianoKey(
              icon: Icons.pause,
              label: 'PAUSE',
              height: keyHeight,
              latched: !isPlaying && scrubDirection == 0,
              accentLed: const Color(0xFFF2B632),
              silverDeck: silverDeck,
              onTap: onPause,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _MechanicalPianoKey(
              icon: Icons.stop,
              label: 'STOP',
              height: keyHeight,
              latched: false,
              silverDeck: silverDeck,
              onTap: onStop,
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _MechanicalPianoKey(
              icon: Icons.eject,
              label: 'EJECT',
              height: keyHeight,
              latched: false,
              silverDeck: silverDeck,
              onTap: onEject,
            ),
          ),
        ],
      ),
    );
  }
}

class _MechanicalPianoKey extends StatefulWidget {
  const _MechanicalPianoKey({
    required this.icon,
    required this.label,
    required this.height,
    required this.latched,
    required this.silverDeck,
    this.accentLed,
    this.onTap,
    this.onTapDown,
    this.onTapUp,
  });

  final IconData icon;
  final String label;
  final double height;
  final bool latched;
  final bool silverDeck;
  final Color? accentLed;
  final VoidCallback? onTap;
  final VoidCallback? onTapDown;
  final VoidCallback? onTapUp;

  @override
  State<_MechanicalPianoKey> createState() => _MechanicalPianoKeyState();
}

class _MechanicalPianoKeyState extends State<_MechanicalPianoKey> {
  bool _pressing = false;

  @override
  Widget build(BuildContext context) {
    final depressed = _pressing || widget.latched;
    final colors = widget.silverDeck
        ? (depressed
              ? const [Color(0xFFB7C0CB), Color(0xFFD5DCE4)]
              : const [Color(0xFFF2F5F9), Color(0xFFC2CBD6)])
        : (depressed
              ? const [Color(0xFF20252C), Color(0xFF2E343D)]
              : const [Color(0xFF454C56), Color(0xFF262B32)]);

    final fgColor = widget.silverDeck
        ? const Color(0xFF1E2630)
        : const Color(0xFFE7EDF4);

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) {
        setState(() => _pressing = true);
        widget.onTapDown?.call();
      },
      onTapUp: (_) {
        setState(() => _pressing = false);
        widget.onTapUp?.call();
      },
      onTapCancel: () {
        setState(() => _pressing = false);
        widget.onTapUp?.call();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        height: widget.height,
        transform: Matrix4.translationValues(0, depressed ? 2.5 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
          border: Border.all(
            color: depressed && widget.accentLed != null
                ? widget.accentLed!.withValues(alpha: 0.85)
                : Colors.black.withValues(alpha: 0.55),
          ),
          boxShadow: depressed
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 4,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: 18,
              color: depressed && widget.accentLed != null
                  ? widget.accentLed
                  : fgColor,
            ),
            const SizedBox(height: 2),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: fgColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeckMiniSwitch extends StatelessWidget {
  const _DeckMiniSwitch({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: active
              ? const Color(0xFFF2B632).withValues(alpha: 0.22)
              : Colors.black.withValues(alpha: 0.35),
          border: Border.all(
            color: active ? const Color(0xFFF2B632) : Colors.white24,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: active ? const Color(0xFFFFD67A) : const Color(0xFFD5DDE6),
          ),
        ),
      ),
    );
  }
}
