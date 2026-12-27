import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/hardware_knob.dart';

/// Wave 1 Medium 3: Cassette Deck (1970s–1990s Silver Open-Well Stereo Deck).
///
/// 100% Authentic Floating Hardware Cutouts (zero Flutter containers):
/// - `cassette_deck_cutout.png` (authentic Pioneer CT-F1000 brushed silver open-well
///   cassette deck with spinning dual reels, live swinging dual amber VU needles,
///   glowing PEAK/PLAY/CrO2 LEDs, live 3-digit counter, rotating ENHANCER/HISS/VOLUME
///   spun-aluminum knobs, and clickable/holdable chrome REW/FF/STOP/PLAY/EJECT keys)
/// - Portrait companion: Floating clear cassette shell (`cassette_shell.png`) with
///   large rotating 6-tooth spools (`tape_spool.png`) and handwritten track label
class CassettePlayerMedium extends MediumDefinition {
  const CassettePlayerMedium();

  static const String _deckChassisAsset =
      'assets/mediums/cassette_player/cassette_deck_cutout.png';
  static const String _shellAsset =
      'assets/mediums/cassette_player/cassette_shell.png';
  static const String _spoolAsset =
      'assets/mediums/cassette_player/tape_spool.png';
  static const String _volKnobAsset =
      'assets/mediums/audio_amplifier/amp_volume_knob.png';

  static const DspProfile chromeTapeProfile = DspProfile(
    id: 'cassette_chrome_type2',
    name: 'Cassette Type II CrO2',
    lowCutHz: 58,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 8800,
    biquadResonance: 0.85,
    biquadWet: 0.86,
    eqEnabled: true,
    eqBassGain: 1.24,
    eqMidGain: 1.14,
    eqTrebleGain: 0.88,
    saturationEnabled: true,
    saturationAmount: 0.22,
    saturationWet: 0.42,
    wowFlutterDepth: 0.0028,
    wowFlutterPeriodMs: 740,
    ambientTexture: AmbientTextureId.tapeHiss,
    ambientVolume: 0.14,
  );

  @override
  String get id => 'cassette_player';

  @override
  String get name => 'Cassette Deck';

  @override
  String get eraLabel => '1980s–1990s';

  @override
  String get shortDescription =>
      'Silver open-well stereo cassette deck with spinning reels, VU meters & chrome keys.';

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

  bool _chromeType2 = false;
  double _enhancerWarmth = 0.42;
  double _hissLevel = 0.26;
  int _scrubDirection = 0; // -1 = REW, 0 = none, +1 = FF
  Timer? _scrubTimer;
  DateTime? _scrubPressStart;
  bool _scrubDidSeek = false;
  String? _activeKey;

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

    final baseSpeed = _scrubDirection != 0 ? 14.5 * _scrubDirection : 2.6;
    final leftFactor = 0.72 + progress * 0.55;
    final rightFactor = 1.27 - progress * 0.55;

    final cur = _reelAngles.value;
    _reelAngles.value = (
      left: (cur.left - baseSpeed * leftFactor * dt) % (math.pi * 2),
      right: (cur.right - baseSpeed * rightFactor * dt) % (math.pi * 2),
    );
  }

  void _applyTapeDsp() {
    final base = _chromeType2
        ? CassettePlayerMedium.chromeTapeProfile
        : DspPresets.cassette;
    widget.stage.audioEngine.applyDspProfile(
      base.copyWith(
        saturationAmount: _enhancerWarmth.clamp(0.05, 0.65),
        saturationWet: (_enhancerWarmth * 1.35).clamp(0.10, 0.85),
        ambientVolume: _hissLevel.clamp(0.0, 0.65),
      ),
    );
  }

  void _startScrub(int direction) {
    _scrubTimer?.cancel();
    _scrubPressStart = DateTime.now();
    _scrubDidSeek = false;
    widget.stage.tactile.trigger(TactileEvent.cassetteClunk);
    setState(() {
      _scrubDirection = direction;
      _activeKey = direction < 0 ? 'rew' : 'ff';
    });

    void stepSeek() {
      _scrubDidSeek = true;
      final playback = widget.stage.playback;
      final totalMs = playback.duration.inMilliseconds;
      if (totalMs <= 0) return;
      final nextMs =
          (widget.stage.positionListenable.value.inMilliseconds +
                  direction * 1500)
              .clamp(0, totalMs);
      widget.stage.tactile.trigger(
        TactileEvent.wheelTick,
        volumeOverride: 0.35,
      );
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
    setState(() {
      _scrubDirection = 0;
      _activeKey = null;
    });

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
    setState(() {
      _chromeType2 = !_chromeType2;
      _hissLevel = _chromeType2 ? 0.14 : 0.26;
      _enhancerWarmth = _chromeType2 ? 0.22 : 0.42;
    });
    _applyTapeDsp();
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape ? _buildLandscape() : _buildPortrait();
  }

  Widget _buildLandscape() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Center(child: _buildAuthenticStereoDeck(maxWidth: 940)),
    );
  }

  Widget _buildPortrait() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Top: Authentic Floating Clear Cassette Shell with Spinning Spools & Handwritten Label
          Expanded(
            flex: 5,
            child: Center(child: _buildFloatingCassetteShell()),
          ),
          const SizedBox(height: 14),
          // Bottom: Authentic Silver Open-Well Stereo Cassette Deck (VU meters, knobs & chrome keys)
          Expanded(
            flex: 5,
            child: Center(child: _buildAuthenticStereoDeck(maxWidth: 560)),
          ),
        ],
      ),
    );
  }

  /// Authentic Open-Well Silver Stereo Cassette Deck (`cassette_deck_cutout.png`, 934x395)
  /// with spinning exposed reels, live dual amber VU needles, glowing status LEDs,
  /// live 3-digit counter, 3 rotating spun-aluminum knobs, and real chrome transport keys.
  Widget _buildAuthenticStereoDeck({required double maxWidth}) {
    final playback = widget.stage.playback;
    final isPlaying = playback.isPlaying;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.60),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: AspectRatio(
            aspectRatio: 934.0 / 395.0,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final spoolDia = h * 0.150;
                final knobDia = h * 0.185;

                return Stack(
                  children: [
                    // Layer 1: Authentic Pioneer CT-F1000 Silver Cassette Deck Photo
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: Image.asset(
                          CassettePlayerMedium._deckChassisAsset,
                          fit: BoxFit.fill,
                          cacheWidth: 960,
                        ),
                      ),
                    ),

                    // Layer 2: Spinning Cassette Spool Hubs inside the open cassette well
                    Positioned(
                      left: w * 0.222 - spoolDia / 2,
                      top: h * 0.365 - spoolDia / 2,
                      width: spoolDia,
                      height: spoolDia,
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<
                              ({double left, double right})>(
                            valueListenable: _reelAngles,
                            builder: (context, angles, child) =>
                                Transform.rotate(
                                  angle: angles.left,
                                  child: child,
                                ),
                            child: Image.asset(
                              CassettePlayerMedium._spoolAsset,
                              fit: BoxFit.contain,
                              cacheWidth: 120,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * 0.324 - spoolDia / 2,
                      top: h * 0.365 - spoolDia / 2,
                      width: spoolDia,
                      height: spoolDia,
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<
                              ({double left, double right})>(
                            valueListenable: _reelAngles,
                            builder: (context, angles, child) =>
                                Transform.rotate(
                                  angle: angles.right,
                                  child: child,
                                ),
                            child: Image.asset(
                              CassettePlayerMedium._spoolAsset,
                              fit: BoxFit.contain,
                              cacheWidth: 120,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Layer 3: Live Swinging Analog VU Needles over BOTH Amber VU Bays
                    Positioned(
                      left: w * 0.494,
                      top: h * 0.120,
                      width: w * 0.180,
                      height: h * 0.226,
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder(
                            valueListenable: widget.stage.meterListenable,
                            builder: (context, meter, _) => CustomPaint(
                              painter: _SingleVuNeedlePainter(
                                level: isPlaying ? meter.leftLevel : 0.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * 0.730,
                      top: h * 0.120,
                      width: w * 0.180,
                      height: h * 0.226,
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder(
                            valueListenable: widget.stage.meterListenable,
                            builder: (context, meter, _) => CustomPaint(
                              painter: _SingleVuNeedlePainter(
                                level: isPlaying ? meter.rightLevel : 0.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Layer 4: Live Glowing PEAK / PLAY / CrO2 LEDs
                    Positioned(
                      left: w * 0.695,
                      top: h * 0.126,
                      child: IgnorePointer(
                        child: ValueListenableBuilder(
                          valueListenable: widget.stage.meterListenable,
                          builder: (context, meter, _) {
                            final peak =
                                isPlaying &&
                                (meter.leftLevel > 0.72 ||
                                    meter.rightLevel > 0.72);
                            return _deckLed(
                              size: h * 0.032,
                              color: const Color(0xFFFF3646),
                              lit: peak,
                            );
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * 0.695,
                      top: h * 0.216,
                      child: IgnorePointer(
                        child: _deckLed(
                          size: h * 0.032,
                          color: const Color(0xFFFF3646),
                          lit: isPlaying,
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * 0.695,
                      top: h * 0.312,
                      child: IgnorePointer(
                        child: _deckLed(
                          size: h * 0.032,
                          color: const Color(0xFF39FF6E),
                          lit: _chromeType2,
                        ),
                      ),
                    ),

                    // Layer 5: Live 3-Digit Mechanical Tape Counter
                    Positioned(
                      left: w * 0.476,
                      top: h * 0.526,
                      width: w * 0.060,
                      height: h * 0.074,
                      child: IgnorePointer(
                        child: Container(
                          color: const Color(0xFF141517),
                          alignment: Alignment.center,
                          child: ValueListenableBuilder<Duration>(
                            valueListenable: widget.stage.positionListenable,
                            builder: (context, pos, _) {
                              final digits = (pos.inSeconds % 1000)
                                  .toString()
                                  .padLeft(3, '0');
                              return FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  digits,
                                  style: const TextStyle(
                                    color: Color(0xFFEBE8DE),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 2.2,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),

                    // Layer 6: Three Real Rotating Spun-Aluminum Knobs
                    // ENHANCER (Tape Warmth / Saturation)
                    Positioned(
                      left: w * 0.648 - knobDia / 2,
                      top: h * 0.564 - knobDia / 2,
                      child: HardwareRotaryKnob(
                        assetPath: CassettePlayerMedium._volKnobAsset,
                        value: _enhancerWarmth,
                        min: 0.05,
                        max: 0.65,
                        size: knobDia,
                        indicatorColor: const Color(0xFFD9362C),
                        onChanged: (v) {
                          setState(() => _enhancerWarmth = v);
                          _applyTapeDsp();
                          widget.stage.tactile.trigger(TactileEvent.wheelTick);
                        },
                      ),
                    ),
                    // BALANCE -> Tape Hiss Depth (tap = toggle CrO2)
                    Positioned(
                      left: w * 0.757 - knobDia / 2,
                      top: h * 0.564 - knobDia / 2,
                      child: HardwareRotaryKnob(
                        assetPath: CassettePlayerMedium._volKnobAsset,
                        value: _hissLevel,
                        min: 0.0,
                        max: 0.60,
                        size: knobDia,
                        indicatorColor: const Color(0xFFD9362C),
                        onTap: _toggleTapeType,
                        onChanged: (v) {
                          setState(() => _hissLevel = v);
                          _applyTapeDsp();
                          widget.stage.tactile.trigger(TactileEvent.wheelTick);
                        },
                      ),
                    ),
                    // VOLUME (Master Output, tap = Play/Pause)
                    Positioned(
                      left: w * 0.865 - knobDia / 2,
                      top: h * 0.564 - knobDia / 2,
                      child: HardwareRotaryKnob(
                        assetPath: CassettePlayerMedium._volKnobAsset,
                        value: playback.volume,
                        size: knobDia,
                        indicatorColor: const Color(0xFFD9362C),
                        onTap: _pressPause,
                        onChanged: (v) {
                          widget.stage.audioEngine.setVolume(v);
                          widget.stage.tactile.trigger(TactileEvent.wheelTick);
                        },
                      ),
                    ),

                    // Layer 7: Real Chrome Piano Transport Keys (REW | FF | STOP | PLAY | EJECT/LIB)
                    // REW (tap = Prev, hold = whir rewind)
                    Positioned(
                      left: w * 0.135,
                      top: h * 0.755,
                      width: w * 0.054,
                      height: h * 0.140,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => _startScrub(-1),
                        onTapUp: (_) => _stopScrub(),
                        onTapCancel: _stopScrub,
                        child: _pianoKeyOverlay(pressed: _activeKey == 'rew'),
                      ),
                    ),
                    // FF (tap = Next, hold = whir fast-forward)
                    Positioned(
                      left: w * 0.190,
                      top: h * 0.755,
                      width: w * 0.054,
                      height: h * 0.140,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => _startScrub(1),
                        onTapUp: (_) => _stopScrub(),
                        onTapCancel: _stopScrub,
                        child: _pianoKeyOverlay(pressed: _activeKey == 'ff'),
                      ),
                    ),
                    // STOP
                    Positioned(
                      left: w * 0.246,
                      top: h * 0.755,
                      width: w * 0.060,
                      height: h * 0.140,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pressStop,
                        child: _pianoKeyOverlay(pressed: !isPlaying),
                      ),
                    ),
                    // PLAY
                    Positioned(
                      left: w * 0.308,
                      top: h * 0.755,
                      width: w * 0.058,
                      height: h * 0.140,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pressPlay,
                        child: _pianoKeyOverlay(
                          pressed: isPlaying,
                          tint: const Color(0xFFF2B632),
                        ),
                      ),
                    ),
                    // REC / EJECT -> Library
                    Positioned(
                      left: w * 0.368,
                      top: h * 0.755,
                      width: w * 0.056,
                      height: h * 0.140,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pressEject,
                        child: _pianoKeyOverlay(pressed: false),
                      ),
                    ),

                    // Layer 8: Metal Lever Switches (POWER, PAUSE, TAPE CrO2 BIAS)
                    Positioned(
                      left: w * 0.042,
                      top: h * 0.74,
                      width: w * 0.048,
                      height: h * 0.18,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pressPause,
                      ),
                    ),
                    Positioned(
                      left: w * 0.472,
                      top: h * 0.74,
                      width: w * 0.042,
                      height: h * 0.18,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pressPause,
                      ),
                    ),
                    Positioned(
                      left: w * 0.650,
                      top: h * 0.71,
                      width: w * 0.062,
                      height: h * 0.20,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _toggleTapeType,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Authentic Floating Clear Cassette Shell (`cassette_shell.png`) for Portrait,
  /// displaying handwritten J-card title + large spinning 6-tooth spools.
  Widget _buildFloatingCassetteShell() {
    final track = widget.stage.playback.currentTrack;

    return GestureDetector(
      onTap: _pressEject,
      child: AspectRatio(
        aspectRatio: 1.58,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final spoolDia = h * 0.255;

            return Stack(
              children: [
                // Spinning 6-tooth cogs positioned cleanly behind the punched shell windows
                Positioned(
                  left: w * 0.295 - spoolDia / 2,
                  top: h * 0.465 - spoolDia / 2,
                  width: spoolDia,
                  height: spoolDia,
                  child: RepaintBoundary(
                    child: ValueListenableBuilder<({double left, double right})>(
                      valueListenable: _reelAngles,
                      builder: (context, angles, child) =>
                          Transform.rotate(angle: angles.left, child: child),
                      child: Image.asset(
                        CassettePlayerMedium._spoolAsset,
                        fit: BoxFit.contain,
                        cacheWidth: 160,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: w * 0.705 - spoolDia / 2,
                  top: h * 0.465 - spoolDia / 2,
                  width: spoolDia,
                  height: spoolDia,
                  child: RepaintBoundary(
                    child: ValueListenableBuilder<({double left, double right})>(
                      valueListenable: _reelAngles,
                      builder: (context, angles, child) =>
                          Transform.rotate(angle: angles.right, child: child),
                      child: Image.asset(
                        CassettePlayerMedium._spoolAsset,
                        fit: BoxFit.contain,
                        cacheWidth: 160,
                      ),
                    ),
                  ),
                ),
                // Authentic Transparent Clear Cassette Shell Cutout
                Positioned.fill(
                  child: RepaintBoundary(
                    child: Image.asset(
                      CassettePlayerMedium._shellAsset,
                      fit: BoxFit.fill,
                      cacheWidth: 720,
                    ),
                  ),
                ),
                // Handwritten archival label stamped on the cassette paper strip
                Positioned(
                  left: w * 0.14,
                  right: w * 0.14,
                  top: h * 0.125,
                  height: h * 0.155,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        (track?.title ?? 'SIDE A · TAP TO LOAD TAPE')
                            .toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF1D1B18),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                          fontFamily: 'monospace',
                        ),
                      ),
                      Text(
                        '${track?.artist ?? 'Mixtape Archive'} · ${_chromeType2 ? 'CrO2 70μs' : 'FERRIC 120μs'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF4A453D),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'monospace',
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

  Widget _deckLed({required double size, required Color color, required bool lit}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: lit ? color : Colors.transparent,
        boxShadow: lit
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.9),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }

  Widget _pianoKeyOverlay({required bool pressed, Color tint = Colors.black}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      transform: Matrix4.translationValues(0, pressed ? 2.5 : 0, 0),
      decoration: BoxDecoration(
        color: pressed ? tint.withValues(alpha: 0.22) : Colors.transparent,
        borderRadius: BorderRadius.circular(2),
        border: pressed
            ? Border.all(color: tint.withValues(alpha: 0.55), width: 1)
            : null,
      ),
    );
  }
}

class _SingleVuNeedlePainter extends CustomPainter {
  const _SingleVuNeedlePainter({required this.level});

  final double level;

  static final Paint _needlePaint = Paint()
    ..color = const Color(0xFF141312)
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.50;
    final pivotY = size.height * 0.92;
    final angle = -0.68 + level.clamp(0.0, 1.0) * 1.36;
    final len = size.height * 0.78;
    canvas.drawLine(
      Offset(cx, pivotY),
      Offset(cx + math.sin(angle) * len, pivotY - math.cos(angle) * len),
      _needlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SingleVuNeedlePainter oldDelegate) =>
      oldDelegate.level != level;
}
