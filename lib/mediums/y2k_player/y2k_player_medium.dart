import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/shared/track_artwork.dart';

/// Wave 1 Medium 1: Y2K Portable MP3 Player (2002–2007).
///
/// Uses authentic brushed/anodized metal plates (`mp3_body.png`, `wheel_ring.png`,
/// `brushed_metal.jpg`), a dual-mode recessed LCD (Color Gloss Y2K vs. 2002
/// Monochrome Pixel LCD), real radial click-wheel gesture physics with haptic
/// piezo ticks, and live Earbuds / Tiny Speaker real-time DSP switching.
class Y2kPlayerMedium extends MediumDefinition {
  const Y2kPlayerMedium();

  static const String _bodyAsset = 'assets/mediums/y2k_player/mp3_body.png';
  static const String _wheelAsset = 'assets/mediums/y2k_player/wheel_ring.png';
  static const String _brushedAsset =
      'assets/mediums/y2k_player/brushed_metal.jpg';
  static const String _grainAsset =
      'assets/mediums/y2k_player/anodized_grain.jpg';

  static final Float32List _zeroBins = Float32List(32);

  static const DspProfile tinySpeakerProfile = DspProfile(
    id: 'y2k_tiny_speaker',
    name: 'Y2K Tiny Speaker',
    lowCutHz: 360,
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1650,
    biquadResonance: 1.65,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.04,
    eqBassGain: 0.08,
    eqLowMidGain: 0.65,
    eqMidGain: 1.95,
    eqPresenceGain: 2.15,
    eqTrebleGain: 0.28,
    saturationEnabled: true,
    saturationAmount: 0.30,
    saturationWet: 0.44,
    reverbEnabled: true,
    reverbRoomSize: 0.24,
    reverbDamp: 0.68,
    reverbWidth: 0.55,
    reverbWet: 0.16,
  );

  @override
  String get id => 'y2k_player';

  @override
  String get name => 'Y2K MP3 Player';

  @override
  String get eraLabel => '2002–2007';

  @override
  String get shortDescription =>
      'Brushed pocket music player with tactile click-wheel and dual-mode LCD.';

  @override
  String get audioCharacterLabel =>
      'Portable DAC · Crisp early-2000s roll-off';

  @override
  MediumWave get wave => MediumWave.wave1;

  @override
  IconData get icon => Icons.smartphone;

  @override
  Color get accentColor => const Color(0xFF39A7FF);

  @override
  DspProfile get defaultDspProfile => DspPresets.y2kPlayer;

  @override
  bool get hasCustomHardwareUi => true;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    return _Y2kPlayerStage(stage: stage, isLandscape: false);
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    return _Y2kPlayerStage(stage: stage, isLandscape: true);
  }
}

enum _WheelMode { volume, scrub }

class _Y2kPlayerStage extends StatefulWidget {
  const _Y2kPlayerStage({required this.stage, required this.isLandscape});

  final MediumStageContext stage;
  final bool isLandscape;

  @override
  State<_Y2kPlayerStage> createState() => _Y2kPlayerStageState();
}

class _Y2kPlayerStageState extends State<_Y2kPlayerStage> {
  bool _monochrome2002 = false;
  bool _tinySpeakerMode = false;
  bool _menuOpen = false;
  int _menuIndex = 0;
  _WheelMode _wheelMode = _WheelMode.volume;
  String? _hudToast;
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    _tinySpeakerMode =
        widget.stage.dsp.profile.id == Y2kPlayerMedium.tinySpeakerProfile.id;
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showToast(String label) {
    _toastTimer?.cancel();
    setState(() => _hudToast = label);
    _toastTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _hudToast = null);
    });
  }

  void _toggleSpeakerMode() {
    widget.stage.tactile.trigger(TactileEvent.heavySwitch);
    final next = !_tinySpeakerMode;
    setState(() => _tinySpeakerMode = next);
    widget.stage.audioEngine.applyDspProfile(
      next ? Y2kPlayerMedium.tinySpeakerProfile : DspPresets.y2kPlayer,
    );
    _showToast(next ? 'OUT: TINY SPEAKER' : 'OUT: WIRED EARBUDS');
  }

  void _toggleLcdMode() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _monochrome2002 = !_monochrome2002);
    _showToast(_monochrome2002 ? 'LCD: 2002 PIXEL' : 'LCD: COLOR GLOSS');
  }

  void _toggleWheelMode() {
    widget.stage.tactile.trigger(TactileEvent.click);
    final next = _wheelMode == _WheelMode.volume
        ? _WheelMode.scrub
        : _WheelMode.volume;
    setState(() => _wheelMode = next);
    _showToast(next == _WheelMode.volume ? 'WHEEL: VOLUME' : 'WHEEL: SCRUB');
  }

  void _handleWheelStep(int step) {
    widget.stage.tactile.trigger(TactileEvent.wheelTick);
    if (_menuOpen) {
      setState(() => _menuIndex = (_menuIndex + step) % 4);
      if (_menuIndex < 0) setState(() => _menuIndex += 4);
      return;
    }
    final playback = widget.stage.playback;
    if (_wheelMode == _WheelMode.volume) {
      final nextVol = (playback.volume + step * 0.035).clamp(0.0, 1.0);
      widget.stage.audioEngine.setVolume(nextVol);
      _showToast('VOL ${(nextVol * 100).round()}%');
    } else {
      final totalMs = playback.duration.inMilliseconds;
      if (totalMs <= 0) return;
      final deltaMs = step * math.max(1000, totalMs ~/ 40);
      final targetMs =
          (widget.stage.positionListenable.value.inMilliseconds + deltaMs)
              .clamp(0, totalMs)
              .toInt();
      final target = Duration(milliseconds: targetMs);
      unawaited(widget.stage.audioHandler.seek(target));
      _showToast('SEEK ${formatHardwareTime(target)}');
    }
  }

  void _handleCenterTap() {
    if (_menuOpen) {
      switch (_menuIndex) {
        case 0:
          _toggleSpeakerMode();
        case 1:
          _toggleWheelMode();
        case 2:
          _toggleLcdMode();
        case 3:
          setState(() => _menuOpen = false);
          widget.stage.openLibrary();
      }
      return;
    }
    _toggleWheelMode();
  }

  void _handlePlayPause() {
    widget.stage.tactile.trigger(TactileEvent.click);
    if (widget.stage.playback.isPlaying) {
      unawaited(widget.stage.audioHandler.pause());
    } else {
      unawaited(widget.stage.audioHandler.play());
    }
  }

  void _handlePrev() {
    widget.stage.tactile.trigger(TactileEvent.click);
    unawaited(widget.stage.audioHandler.skipToPrevious());
  }

  void _handleNext() {
    widget.stage.tactile.trigger(TactileEvent.click);
    unawaited(widget.stage.audioHandler.skipToNext());
  }

  void _handleMenu() {
    widget.stage.tactile.trigger(TactileEvent.click);
    setState(() => _menuOpen = !_menuOpen);
  }

  @override
  Widget build(BuildContext context) {
    return widget.isLandscape
        ? _buildLandscape(context)
        : _buildPortrait(context);
  }

  Widget _buildPortrait(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Authentic mp3_body.png ratio: 832 / 1400
            const bodyAspect = 832.0 / 1400.0;
            final maxH = constraints.maxHeight;
            final maxW = constraints.maxWidth;
            double deviceW = maxH * bodyAspect;
            double deviceH = maxH;
            if (deviceW > maxW) {
              deviceW = maxW;
              deviceH = deviceW / bodyAspect;
            }

            // Exact measured rects on mp3_body.png (832x1400)
            final screenLeft = deviceW * 0.084;
            final screenTop = deviceH * 0.051;
            final screenWidth = deviceW * 0.832;
            final screenHeight = deviceH * 0.459;

            final wheelSize = deviceW * 0.635;
            final wheelLeft = (deviceW - wheelSize) / 2;
            final wheelTop = deviceH * 0.706 - (wheelSize / 2);

            return Container(
              width: deviceW,
              height: deviceH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(deviceW * 0.09),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // 1. Authentic anodized pocket MP3 chassis photo
                  Positioned.fill(
                    child: Image.asset(
                      Y2kPlayerMedium._bodyAsset,
                      fit: BoxFit.fill,
                      cacheWidth: 720,
                    ),
                  ),

                  // 2. Live Y2K LCD mounted precisely inside the recessed glass bezel
                  Positioned(
                    left: screenLeft,
                    top: screenTop,
                    width: screenWidth,
                    height: screenHeight,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: _Y2kLcdDisplay(
                        stage: widget.stage,
                        monochrome2002: _monochrome2002,
                        tinySpeakerMode: _tinySpeakerMode,
                        wheelMode: _wheelMode,
                        menuOpen: _menuOpen,
                        menuIndex: _menuIndex,
                        toast: _hudToast,
                        isWide: false,
                      ),
                    ),
                  ),

                  // 3. Tactile click-wheel overlay aligned dead-center on physical wheel
                  Positioned(
                    left: wheelLeft,
                    top: wheelTop,
                    width: wheelSize,
                    height: wheelSize,
                    child: _ClickWheelTouchLayer(
                      showWheelImage: false,
                      onStep: _handleWheelStep,
                      onMenu: _handleMenu,
                      onPrev: _handlePrev,
                      onNext: _handleNext,
                      onPlayPause: _handlePlayPause,
                      onCenterTap: _handleCenterTap,
                      onCenterLongPress: _toggleLcdMode,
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

  Widget _buildLandscape(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Center(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final deckW = math.min(constraints.maxWidth, 820.0);
            final deckH = math.min(constraints.maxHeight, 360.0);
            final wheelDiameter = math.min(deckH * 0.72, deckW * 0.28);

            return Container(
              width: deckW,
              height: deckH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: const Color(0xFF7B8591), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.34),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24.5),
                child: Stack(
                  children: [
                    // Real brushed aluminum faceplate
                    Positioned.fill(
                      child: Image.asset(
                        Y2kPlayerMedium._brushedAsset,
                        fit: BoxFit.cover,
                      ),
                    ),
                    // Subtle bead-blasted specular overlay
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.22,
                        child: Image.asset(
                          Y2kPlayerMedium._grainAsset,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    // Top metallic highlight rim
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24.5),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.55),
                            width: 1.2,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.24),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.16),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          // Left 60%: Expanded widescreen LCD + hardware mode bar
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF151920),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFF535D69),
                                        width: 1.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.45,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: _Y2kLcdDisplay(
                                        stage: widget.stage,
                                        monochrome2002: _monochrome2002,
                                        tinySpeakerMode: _tinySpeakerMode,
                                        wheelMode: _wheelMode,
                                        menuOpen: _menuOpen,
                                        menuIndex: _menuIndex,
                                        toast: _hudToast,
                                        isWide: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Right 40%: Real wheel_ring.png mounted in recessed chrome bezel
                          Expanded(
                            flex: 4,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _TinyHardwareLed(
                                      label: 'PWR',
                                      lit: widget.stage.playback.isPlaying,
                                      color: const Color(0xFF32E875),
                                    ),
                                    const SizedBox(width: 12),
                                    _TinyHardwareLed(
                                      label: _wheelMode == _WheelMode.volume
                                          ? 'VOL'
                                          : 'SEEK',
                                      lit: true,
                                      color: const Color(0xFF39B4FF),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  width: wheelDiameter + 10,
                                  height: wheelDiameter + 10,
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.16),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),
                                  child: _ClickWheelTouchLayer(
                                    showWheelImage: true,
                                    onStep: _handleWheelStep,
                                    onMenu: _handleMenu,
                                    onPrev: _handlePrev,
                                    onNext: _handleNext,
                                    onPlayPause: _handlePlayPause,
                                    onCenterTap: _handleCenterTap,
                                    onCenterLongPress: _toggleLcdMode,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Y2kLcdDisplay extends StatelessWidget {
  const _Y2kLcdDisplay({
    required this.stage,
    required this.monochrome2002,
    required this.tinySpeakerMode,
    required this.wheelMode,
    required this.menuOpen,
    required this.menuIndex,
    required this.toast,
    required this.isWide,
  });

  final MediumStageContext stage;
  final bool monochrome2002;
  final bool tinySpeakerMode;
  final _WheelMode wheelMode;
  final bool menuOpen;
  final int menuIndex;
  final String? toast;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final playback = stage.playback;
    final track = playback.currentTrack;
    final trackIdx = playback.queue.isEmpty ? 0 : playback.currentIndex + 1;

    final bgDecoration = monochrome2002
        ? const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF9AC5C0), Color(0xFF7FAEA8), Color(0xFF72A09A)],
            ),
          )
        : const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF6F9FD), Color(0xFFE7EFF8), Color(0xFFDCE6F2)],
            ),
          );

    final inkMain = monochrome2002
        ? const Color(0xFF102422)
        : const Color(0xFF111822);
    final inkSub = monochrome2002
        ? const Color(0xFF1D3D39)
        : const Color(0xFF475769);
    final barColor = monochrome2002
        ? const Color(0xFF142D2B)
        : const Color(0xFF1B78E5);

    return DecoratedBox(
      decoration: bgDecoration,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Classic Y2K glossy status bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: monochrome2002
                      ? const LinearGradient(
                          colors: [Color(0xFF1B3A37), Color(0xFF132C29)],
                        )
                      : const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFF3F7FC),
                            Color(0xFFD5E1EE),
                            Color(0xFFC0D0E2),
                          ],
                        ),
                  border: Border(
                    bottom: BorderSide(
                      color: monochrome2002
                          ? const Color(0xFF0E211F)
                          : const Color(0xFF95A8BE),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      playback.isPlaying ? Icons.play_arrow : Icons.pause,
                      size: 13,
                      color: monochrome2002
                          ? const Color(0xFFB5E3DD)
                          : const Color(0xFF1A6ED8),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        playback.queue.isEmpty
                            ? 'Now Playing'
                            : '$trackIdx of ${playback.queue.length}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          fontFamily: monochrome2002 ? 'monospace' : null,
                          color: monochrome2002
                              ? const Color(0xFFC2ECE7)
                              : const Color(0xFF202D3B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      tinySpeakerMode ? 'SPKR' : 'DAC',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: monochrome2002
                            ? const Color(0xFF9CD3CC)
                            : const Color(0xFF3E5268),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Retro battery icon
                    _PixelBatteryIcon(monochrome: monochrome2002),
                  ],
                ),
              ),

              // Main LCD body: either In-LCD Hardware Settings Menu OR Now Playing
              Expanded(
                child: menuOpen
                    ? Padding(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final entry in [
                              (
                                0,
                                'Output',
                                tinySpeakerMode ? 'Tiny Speaker' : 'Earbuds',
                              ),
                              (
                                1,
                                'Click Wheel',
                                wheelMode == _WheelMode.volume
                                    ? 'Volume'
                                    : 'Scrub',
                              ),
                              (
                                2,
                                'LCD Screen',
                                monochrome2002 ? '2002 Pixel' : 'Color',
                              ),
                              (3, 'Library', 'Open >'),
                            ])
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 1.5,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: menuIndex == entry.$1
                                        ? barColor
                                        : Colors.transparent,
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        entry.$2,
                                        style: TextStyle(
                                          fontSize: isWide ? 12 : 11,
                                          fontWeight: FontWeight.w800,
                                          fontFamily: monochrome2002
                                              ? 'monospace'
                                              : null,
                                          color: menuIndex == entry.$1
                                              ? Colors.white
                                              : inkMain,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        entry.$3,
                                        style: TextStyle(
                                          fontSize: isWide ? 11 : 10,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: monochrome2002
                                              ? 'monospace'
                                              : null,
                                          color: menuIndex == entry.$1
                                              ? Colors.white.withValues(
                                                  alpha: 0.92,
                                                )
                                              : inkSub,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    : Padding(
                  padding: EdgeInsets.fromLTRB(8, isWide ? 8 : 6, 8, 5),
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            // Album artwork with glossy Y2K bevel
                            AspectRatio(
                              aspectRatio: 1,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: monochrome2002
                                        ? const Color(0xFF173431)
                                        : const Color(0xFF8EA1B6),
                                  ),
                                  boxShadow: [
                                    if (!monochrome2002)
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.16,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: ColorFiltered(
                                    colorFilter: monochrome2002
                                        ? const ColorFilter.mode(
                                            Color(0xFF7CAFA9),
                                            BlendMode.color,
                                          )
                                        : const ColorFilter.mode(
                                            Colors.transparent,
                                            BlendMode.dst,
                                          ),
                                    child: TrackArtworkImage(
                                      track: track,
                                      fallbackIcon: Icons.music_note,
                                      fallbackAccent: monochrome2002
                                          ? const Color(0xFF163532)
                                          : const Color(0xFF2B84E8),
                                      darkFallback: !monochrome2002,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Track metadata
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track?.title ?? 'No Track Loaded',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isWide ? 14 : 12.5,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                      fontFamily: monochrome2002
                                          ? 'monospace'
                                          : null,
                                      color: inkMain,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    track?.artist ?? 'Open Library (MENU)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isWide ? 11.5 : 10.5,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: monochrome2002
                                          ? 'monospace'
                                          : null,
                                      color: inkSub,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${track?.album ?? 'Local Library'} · '
                                    '${(track?.format.isNotEmpty ?? false) ? track!.format : 'PCM'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: monochrome2002
                                          ? 'monospace'
                                          : null,
                                      color: inkSub.withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Live pixel spectrum analyzer (pauses cleanly when not playing)
                      SizedBox(
                        height: isWide ? 34 : 24,
                        child: RepaintBoundary(
                          child: ValueListenableBuilder(
                            valueListenable: stage.meterListenable,
                            builder: (context, meter, _) {
                              return CustomPaint(
                                painter: _PixelFftPainter(
                                  bins: playback.isPlaying
                                      ? meter.fftBins
                                      : Y2kPlayerMedium._zeroBins,
                                  barCount: isWide ? 22 : 16,
                                  barColor: barColor,
                                  gridColor: inkMain.withValues(alpha: 0.12),
                                ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      // Classic glossy blue / pixel progress bar + timers (scoped to positionListenable)
                      ValueListenableBuilder<Duration>(
                        valueListenable: stage.positionListenable,
                        builder: (context, pos, _) {
                          final liveTotalMs = math.max(
                            1,
                            playback.duration.inMilliseconds,
                          );
                          final livePosMs = pos.inMilliseconds.clamp(
                            0,
                            liveTotalMs,
                          );
                          final liveProgress = livePosMs / liveTotalMs;
                          final liveRem = Duration(
                            milliseconds: math.max(0, liveTotalMs - livePosMs),
                          );
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: monochrome2002
                                      ? const Color(0xFF6B9993)
                                      : const Color(0xFFCEDAE7),
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(
                                    color: inkMain.withValues(alpha: 0.25),
                                    width: 0.8,
                                  ),
                                ),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: liveProgress.clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      gradient: monochrome2002
                                          ? const LinearGradient(
                                              colors: [
                                                Color(0xFF15322F),
                                                Color(0xFF1F4541),
                                              ],
                                            )
                                          : const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFF70C2FF),
                                                Color(0xFF1672E0),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Text(
                                    formatHardwareTime(pos),
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'monospace',
                                      color: inkMain,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    wheelMode == _WheelMode.volume
                                        ? 'VOL ${(playback.volume * 100).round()}%'
                                        : 'SCRUB MODE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'monospace',
                                      color: inkSub,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '-${formatHardwareTime(liveRem)}',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'monospace',
                                      color: inkMain,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Subtle diagonal glass glare overlay
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0.0, 0.38, 0.42, 1.0],
                  colors: [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.04),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.06),
                  ],
                ),
              ),
            ),
          ),

          // Floating hardware OSD toast when rotating wheel or toggling modes
          if (toast != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1722).withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: const Color(0xFF4FB3FF).withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    toast!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PixelBatteryIcon extends StatelessWidget {
  const _PixelBatteryIcon({required this.monochrome});

  final bool monochrome;

  @override
  Widget build(BuildContext context) {
    final border = monochrome
        ? const Color(0xFFB5E3DD)
        : const Color(0xFF3A4A5B);
    final fill = monochrome ? const Color(0xFFB5E3DD) : const Color(0xFF39B54A);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 17,
          height: 9,
          padding: const EdgeInsets.all(1.2),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: 1),
            borderRadius: BorderRadius.circular(1.5),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.82,
              child: Container(color: fill),
            ),
          ),
        ),
        Container(width: 2, height: 4.5, color: border),
      ],
    );
  }
}

class _PixelFftPainter extends CustomPainter {
  const _PixelFftPainter({
    required this.bins,
    required this.barCount,
    required this.barColor,
    required this.gridColor,
  });

  final Float32List bins;
  final int barCount;
  final Color barColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = gridColor;
    final fgPaint = Paint()..color = barColor;
    final barGap = 2.0;
    final barW = (size.width - (barCount - 1) * barGap) / barCount;
    const segments = 6;
    const segGap = 1.6;
    final segH = (size.height - (segments - 1) * segGap) / segments;

    for (var i = 0; i < barCount; i++) {
      final binIndex = (i * bins.length / barCount).floor().clamp(
        0,
        bins.length - 1,
      );
      final raw = bins.isEmpty ? 0.0 : bins[binIndex];
      final level = (math.sqrt(raw.clamp(0.0, 1.0)) * 1.15).clamp(0.0, 1.0);
      final litSegs = (level * segments).round();
      final x = i * (barW + barGap);

      for (var s = 0; s < segments; s++) {
        final y = size.height - (s + 1) * segH - s * segGap;
        final rect = Rect.fromLTWH(x, y, barW, segH);
        canvas.drawRect(rect, s < litSegs ? fgPaint : bgPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelFftPainter oldDelegate) => true;
}

/// Interactive radial click-wheel supporting both circular drag gestures (with
/// 14-degree piezo tick detents) and cardinal button taps (MENU, Prev, Next,
/// Play/Pause, Center Select).
class _ClickWheelTouchLayer extends StatefulWidget {
  const _ClickWheelTouchLayer({
    required this.showWheelImage,
    required this.onStep,
    required this.onMenu,
    required this.onPrev,
    required this.onNext,
    required this.onPlayPause,
    required this.onCenterTap,
    required this.onCenterLongPress,
  });

  final bool showWheelImage;
  final ValueChanged<int> onStep;
  final VoidCallback onMenu;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPlayPause;
  final VoidCallback onCenterTap;
  final VoidCallback onCenterLongPress;

  @override
  State<_ClickWheelTouchLayer> createState() => _ClickWheelTouchLayerState();
}

class _ClickWheelTouchLayerState extends State<_ClickWheelTouchLayer> {
  double? _lastAngle;
  double _accumulatedRad = 0.0;
  String? _pressedZone;

  static const double _radPerTick = 0.24; // ~13.7 degrees per click-wheel tick

  String _hitZone(Offset pos, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final delta = pos - center;
    final dist = delta.distance;
    final r = size.width / 2;
    if (dist > r * 1.04) return 'outside';
    if (dist < r * 0.36) return 'center';

    final angle = math.atan2(delta.dy, delta.dx); // -pi..pi
    if (angle >= -math.pi * 0.75 && angle < -math.pi * 0.25) return 'menu';
    if (angle >= -math.pi * 0.25 && angle < math.pi * 0.25) return 'next';
    if (angle >= math.pi * 0.25 && angle < math.pi * 0.75) return 'play';
    return 'prev';
  }

  void _dispatchZoneTap(String zone) {
    switch (zone) {
      case 'menu':
        widget.onMenu();
      case 'prev':
        widget.onPrev();
      case 'next':
        widget.onNext();
      case 'play':
        widget.onPlayPause();
      case 'center':
        widget.onCenterTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final center = Offset(size.width / 2, size.height / 2);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final zone = _hitZone(d.localPosition, size);
            if (zone != 'outside') {
              setState(() => _pressedZone = zone);
            }
          },
          onTapUp: (d) {
            final zone = _hitZone(d.localPosition, size);
            setState(() => _pressedZone = null);
            _dispatchZoneTap(zone);
          },
          onTapCancel: () => setState(() => _pressedZone = null),
          onLongPressStart: (d) {
            final zone = _hitZone(d.localPosition, size);
            if (zone == 'center') {
              widget.onCenterLongPress();
            }
          },
          onPanStart: (d) {
            final delta = d.localPosition - center;
            if (delta.distance > size.width * 0.16) {
              setState(() => _lastAngle = math.atan2(delta.dy, delta.dx));
              _accumulatedRad = 0.0;
            } else {
              setState(() => _lastAngle = null);
            }
          },
          onPanUpdate: (d) {
            final delta = d.localPosition - center;
            if (delta.distance < size.width * 0.14) return;
            final angle = math.atan2(delta.dy, delta.dx);
            final prev = _lastAngle;
            setState(() => _lastAngle = angle);
            if (prev == null) return;

            var diff = angle - prev;
            if (diff > math.pi) diff -= 2 * math.pi;
            if (diff < -math.pi) diff += 2 * math.pi;
            _accumulatedRad += diff;

            while (_accumulatedRad >= _radPerTick) {
              _accumulatedRad -= _radPerTick;
              widget.onStep(1);
            }
            while (_accumulatedRad <= -_radPerTick) {
              _accumulatedRad += _radPerTick;
              widget.onStep(-1);
            }
          },
          onPanEnd: (_) {
            setState(() {
              _lastAngle = null;
              _pressedZone = null;
            });
            _accumulatedRad = 0.0;
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.showWheelImage)
                Image.asset(Y2kPlayerMedium._wheelAsset, fit: BoxFit.contain),
              if (_pressedZone != null)
                CustomPaint(
                  painter: _WheelPressFeedbackPainter(zone: _pressedZone!),
                ),
            if (_lastAngle != null)
              CustomPaint(
                painter: _WheelThumbGlowPainter(angle: _lastAngle!),
              ),
          ],
        ),
      );
    },
  );
}
}

class _WheelThumbGlowPainter extends CustomPainter {
  const _WheelThumbGlowPainter({required this.angle});

  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 * 0.68;
    final pos = Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );
    final glow = Paint()
      ..color = const Color(0xFF1D84F2).withValues(alpha: 0.36)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(pos, size.width * 0.085, glow);
    final dot = Paint()..color = const Color(0xFF39A7FF).withValues(alpha: 0.85);
    canvas.drawCircle(pos, size.width * 0.032, dot);
  }

  @override
  bool shouldRepaint(covariant _WheelThumbGlowPainter oldDelegate) =>
      (oldDelegate.angle - angle).abs() > 0.02;
}

class _WheelPressFeedbackPainter extends CustomPainter {
  const _WheelPressFeedbackPainter({required this.zone});

  final String zone;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()
      ..color = const Color(0xFF1D84F2).withValues(alpha: 0.22);

    if (zone == 'center') {
      canvas.drawCircle(center, r * 0.34, paint);
      return;
    }

    final startAngle = switch (zone) {
      'menu' => -math.pi * 0.72,
      'next' => -math.pi * 0.22,
      'play' => math.pi * 0.28,
      'prev' => math.pi * 0.78,
      _ => 0.0,
    };

    final ringPaint = Paint()
      ..color = const Color(0xFF1D84F2).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.52;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.68),
      startAngle,
      math.pi * 0.44,
      false,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPressFeedbackPainter oldDelegate) =>
      oldDelegate.zone != zone;
}

class _TinyHardwareLed extends StatelessWidget {
  const _TinyHardwareLed({
    required this.label,
    required this.lit,
    required this.color,
  });

  final String label;
  final bool lit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: lit ? color : const Color(0xFF5A636E),
            boxShadow: lit
                ? [BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 5)]
                : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: Color(0xFF2A333E),
          ),
        ),
      ],
    );
  }
}
