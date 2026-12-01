import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/providers/settings_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_registry.dart';
import 'package:mixtape/mediums/medium_stage_host.dart';
import 'package:mixtape/shell/library/shared_library_sheet.dart';
import 'package:mixtape/shell/settings/settings_screen.dart';

/// Nocturnal Cassette Archive Hero Carousel — character-select style horizontal
/// swipe deck picker where each of the 10 authentic Pinterest hardware cutouts
/// takes center stage at 60fps while music stays live underneath.
class MediumHubScreen extends ConsumerStatefulWidget {
  const MediumHubScreen({super.key});

  @override
  ConsumerState<MediumHubScreen> createState() => _MediumHubScreenState();
}

class _MediumHubScreenState extends ConsumerState<MediumHubScreen> {
  PageController? _pageController;
  double _lastViewportFraction = -1;
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    final activeId =
        ref.read(appSettingsControllerProvider).state.activeMediumId;
    _focusedIndex = MediumRegistry.indexOfId(activeId);
  }

  PageController _ensureController(double viewportFraction) {
    if (_pageController == null ||
        (_lastViewportFraction - viewportFraction).abs() > 0.01) {
      _pageController?.dispose();
      _lastViewportFraction = viewportFraction;
      _pageController = PageController(
        initialPage: _focusedIndex,
        viewportFraction: viewportFraction,
      );
    }
    return _pageController!;
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _openMedium(MediumDefinition medium) async {
    final navigator = Navigator.of(context);
    ref.read(sfxHapticsProvider).trigger(TactileEvent.heavySwitch);
    await ref.read(appSettingsControllerProvider).selectMedium(medium.id);
    if (!mounted) return;
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => MediumStageHost(mediumId: medium.id),
      ),
    );
  }

  void _animateToIndex(int index) {
    final clamped = index.clamp(0, MediumRegistry.all.length - 1);
    if (clamped == _focusedIndex) return;
    ref.read(sfxHapticsProvider).trigger(TactileEvent.wheelTick);
    _pageController?.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(appSettingsProvider).asData?.value ??
        ref.read(appSettingsControllerProvider).state;
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        ref.read(audioEngineProvider).snapshot;
    final library =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;

    final activeMedium = MediumRegistry.byId(settings.activeMediumId);
    final focusedMedium = MediumRegistry.all[_focusedIndex];
    final tactile = ref.read(sfxHapticsProvider);
    final handler = ref.read(audioHandlerProvider);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.arrowRight) {
          _animateToIndex(_focusedIndex + 1);
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowLeft) {
          _animateToIndex(_focusedIndex - 1);
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter) {
          unawaited(_openMedium(focusedMedium));
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.space) {
          tactile.trigger(TactileEvent.heavySwitch);
          if (playback.isPlaying) {
            unawaited(handler.pause());
          } else {
            unawaited(handler.play());
          }
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.keyL) {
          tactile.trigger(TactileEvent.click);
          unawaited(SharedLibrarySheet.show(context));
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.keyD) {
          tactile.trigger(TactileEvent.click);
          unawaited(
            ref
                .read(appSettingsControllerProvider)
                .setDspBypass(!settings.dspBypassEnabled),
          );
          return KeyEventResult.handled;
        }

        final digitMap = <LogicalKeyboardKey, int>{
          LogicalKeyboardKey.digit1: 0,
          LogicalKeyboardKey.digit2: 1,
          LogicalKeyboardKey.digit3: 2,
          LogicalKeyboardKey.digit4: 3,
          LogicalKeyboardKey.digit5: 4,
          LogicalKeyboardKey.digit6: 5,
          LogicalKeyboardKey.digit7: 6,
          LogicalKeyboardKey.digit8: 7,
          LogicalKeyboardKey.digit9: 8,
          LogicalKeyboardKey.digit0: 9,
        };
        final idx = digitMap[key];
        if (idx != null && idx < MediumRegistry.all.length) {
          unawaited(_openMedium(MediumRegistry.all[idx]));
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: AeroMeshBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 680;
                final isCompactHeight = constraints.maxHeight < 520;
                final viewportFraction = isWide ? 0.42 : 0.74;
                final controller = _ensureController(viewportFraction);

                return Column(
                  children: [
                    // Minimal nocturnal masthead bar
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isCompactHeight ? 8 : 14,
                        16,
                        isCompactHeight ? 4 : 8,
                      ),
                      child: Row(
                        children: [
                          AeroSurface(
                            borderRadius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AeroLedDot(
                                  color: playback.isPlaying
                                      ? AeroColors.ledGreen
                                      : AeroColors.ledAmber,
                                  size: 7.5,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'MIXTAPE',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2.0,
                                    color: AeroColors.inkPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${(_focusedIndex + 1).toString().padLeft(2, '0')} / '
                                  '${MediumRegistry.all.length.toString().padLeft(2, '0')}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AeroColors.aquaDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          ChromePillButton(
                            compact: true,
                            icon: Icons.library_music,
                            label: isWide
                                ? 'Library (${library.tracks.length})'
                                : 'Library',
                            onPressed: () {
                              tactile.trigger(TactileEvent.click);
                              unawaited(SharedLibrarySheet.show(context));
                            },
                          ),
                          const SizedBox(width: 8),
                          ChromeIconButton(
                            size: 38,
                            tooltip: 'Settings & Local Folders',
                            icon: Icons.settings,
                            onPressed: () {
                              tactile.trigger(TactileEvent.click);
                              unawaited(
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const SettingsScreen(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    if (!isCompactHeight)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                          'SWIPE TO SELECT YOUR HARDWARE DECK',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.8,
                            color: AeroColors.inkSecondary,
                          ),
                        ),
                      ),

                    // Hero 3-card character-select carousel
                    Expanded(
                      child: PageView.builder(
                        controller: controller,
                        itemCount: MediumRegistry.all.length,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          if (_focusedIndex != index) {
                            tactile.trigger(TactileEvent.wheelTick);
                            setState(() => _focusedIndex = index);
                          }
                        },
                        itemBuilder: (context, index) {
                          final medium = MediumRegistry.all[index];
                          final isActiveDeck = medium.id == activeMedium.id;
                          final isPlayingOnThis =
                              isActiveDeck && playback.isPlaying;

                          return AnimatedBuilder(
                            animation: controller,
                            builder: (context, child) {
                              double page = _focusedIndex.toDouble();
                              if (controller.position.hasContentDimensions) {
                                page = controller.page ?? page;
                              }
                              final distance = (page - index).abs().clamp(
                                0.0,
                                1.5,
                              );
                              final scale = (1.0 - distance * 0.14).clamp(
                                0.82,
                                1.0,
                              );
                              final opacity = (1.0 - distance * 0.45).clamp(
                                0.48,
                                1.0,
                              );
                              final yOffset = distance * 14.0;

                              return Transform.translate(
                                offset: Offset(0, yOffset),
                                child: Transform.scale(
                                  scale: scale,
                                  child: Opacity(opacity: opacity, child: child),
                                ),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: isCompactHeight ? 6 : 12,
                              ),
                              child: RepaintBoundary(
                                child: _CarouselDeckCard(
                                  index: index,
                                  medium: medium,
                                  focused: index == _focusedIndex,
                                  isActiveDeck: isActiveDeck,
                                  isPlayingOnThis: isPlayingOnThis,
                                  compact: isCompactHeight,
                                  onTap: () {
                                    if (index == _focusedIndex) {
                                      unawaited(_openMedium(medium));
                                    } else {
                                      _animateToIndex(index);
                                    }
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Compact 10-deck progress indicator + Primary Enter Deck CTA
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isCompactHeight ? 2 : 6,
                        16,
                        isCompactHeight ? 6 : 10,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (
                                var i = 0;
                                i < MediumRegistry.all.length;
                                i++
                              )
                                GestureDetector(
                                  onTap: () => _animateToIndex(i),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: i == _focusedIndex ? 22 : 7,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color: i == _focusedIndex
                                          ? AeroColors.aquaDeep
                                          : AeroColors.borderOuter,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          SizedBox(height: isCompactHeight ? 8 : 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GlossyPillButton(
                                compact: isCompactHeight,
                                icon: Icons.play_arrow_rounded,
                                label: 'Play on ${focusedMedium.name}',
                                onPressed: () => _openMedium(focusedMedium),
                              ),
                              const SizedBox(width: 8),
                              ChromePillButton(
                                compact: true,
                                label: settings.dspBypassEnabled
                                    ? 'Clean'
                                    : 'DSP',
                                selected: !settings.dspBypassEnabled,
                                ledColor: settings.dspBypassEnabled
                                    ? AeroColors.ledOff
                                    : AeroColors.ledGreen,
                                onPressed: () {
                                  tactile.trigger(TactileEvent.click);
                                  unawaited(
                                    ref
                                        .read(appSettingsControllerProvider)
                                        .setDspBypass(
                                          !settings.dspBypassEnabled,
                                        ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Slim persistent Now-Playing mini-bar (audio stays live!)
                    if (playback.currentTrack != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          isCompactHeight ? 8 : 14,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: InsetWell(
                            darkLcd: true,
                            borderRadius: 14,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () => _openMedium(activeMedium),
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1A1E26),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AeroColors.borderOuter,
                                      ),
                                    ),
                                    child: Image.asset(
                                      MediumRegistry.heroCutoutAsset(
                                        activeMedium.id,
                                      ),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _openMedium(activeMedium),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          playback.currentTrack!.title,
                                          style: const TextStyle(
                                            color: AeroColors.inkPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${activeMedium.name} · '
                                          '${settings.dspBypassEnabled ? 'Clean' : 'DSP Live'}',
                                          style: const TextStyle(
                                            color: AeroColors.lcdCyan,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  color: AeroColors.inkPrimary,
                                  onPressed: () {
                                    tactile.trigger(TactileEvent.heavySwitch);
                                    if (playback.isPlaying) {
                                      unawaited(handler.pause());
                                    } else {
                                      unawaited(handler.play());
                                    }
                                  },
                                  icon: Icon(
                                    playback.isPlaying
                                        ? Icons.pause_circle_filled
                                        : Icons.play_circle_filled,
                                    size: 28,
                                    color: AeroColors.aquaDeep,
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
          ),
        ),
      ),
    );
  }
}

class _CarouselDeckCard extends StatelessWidget {
  const _CarouselDeckCard({
    required this.index,
    required this.medium,
    required this.focused,
    required this.isActiveDeck,
    required this.isPlayingOnThis,
    required this.compact,
    required this.onTap,
  });

  final int index;
  final MediumDefinition medium;
  final bool focused;
  final bool isActiveDeck;
  final bool isPlayingOnThis;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final catalogNo = (index + 1).toString().padLeft(2, '0');
    final cutoutAsset = MediumRegistry.heroCutoutAsset(medium.id);

    return GestureDetector(
      onTap: onTap,
      child: AeroSurface(
        borderRadius: 24,
        highlight: focused,
        padding: EdgeInsets.all(compact ? 12 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top catalog tag & hardware status LED
            Row(
              children: [
                InsetWell(
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  child: Text(
                    'DECK $catalogNo · ${medium.eraLabel.toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: AeroColors.inkSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                if (isActiveDeck) ...[
                  Text(
                    isPlayingOnThis ? 'ON AIR' : 'ACTIVE',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: isPlayingOnThis
                          ? AeroColors.ledGreen
                          : AeroColors.aquaDeep,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                AeroLedDot(
                  color: isPlayingOnThis
                      ? AeroColors.ledGreen
                      : isActiveDeck
                      ? AeroColors.ledAmber
                      : AeroColors.ledOff,
                  size: 8,
                ),
              ],
            ),

            // Authentic Pinterest photographic hardware cutout showcase
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: compact ? 8 : 14,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle warm stage spotlight halo (cheap radial gradient)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            radius: 0.65,
                            colors: [
                              medium.accentColor.withValues(
                                alpha: focused ? 0.22 : 0.08,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Image.asset(
                      cutoutAsset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ],
                ),
              ),
            ),

            // Bottom archival faceplate label
            Container(
              padding: EdgeInsets.only(top: compact ? 8 : 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AeroColors.borderSoft)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    medium.name,
                    style: TextStyle(
                      fontSize: compact ? 16 : 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                      color: AeroColors.inkPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    medium.audioCharacterLabel,
                    style: TextStyle(
                      fontSize: compact ? 11.5 : 12.5,
                      color: AeroColors.inkSecondary,
                      height: 1.3,
                    ),
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
