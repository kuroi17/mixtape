import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/settings_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_registry.dart';
import 'package:mixtape/mediums/medium_stage_host.dart';
import 'package:mixtape/shell/library/shared_library_sheet.dart';
import 'package:mixtape/shell/settings/settings_screen.dart';

/// Pure float-only Hero Carousel — zero container boxes, zero redundant pills.
/// Raw authentic Pinterest hardware cutouts float directly over the vintage
/// cassette wall; swipe to browse and tap the centered hardware to enter.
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
                final isCompactHeight = constraints.maxHeight < 480;
                final viewportFraction = isWide ? 0.44 : 0.76;
                final controller = _ensureController(viewportFraction);

                return Column(
                  children: [
                    // Minimal floating top-right utility triggers only (zero box bar)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Row(
                        children: [
                          const Spacer(),
                          FloatingIconTrigger(
                            icon: Icons.library_music_rounded,
                            tooltip: 'Library & Playlists',
                            onPressed: () {
                              tactile.trigger(TactileEvent.click);
                              unawaited(SharedLibrarySheet.show(context));
                            },
                          ),
                          const SizedBox(width: 8),
                          FloatingIconTrigger(
                            icon: Icons.settings_rounded,
                            tooltip: 'Settings',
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

                    // Pure floating 3-card hardware cutout carousel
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
                          final cutout = MediumRegistry.heroCutoutAsset(
                            medium.id,
                          );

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
                              final scale = (1.0 - distance * 0.22).clamp(
                                0.72,
                                1.0,
                              );
                              final opacity = (1.0 - distance * 0.52).clamp(
                                0.42,
                                1.0,
                              );

                              return Transform.scale(
                                scale: scale,
                                child: Opacity(opacity: opacity, child: child),
                              );
                            },
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () {
                                if (index == _focusedIndex) {
                                  unawaited(_openMedium(medium));
                                } else {
                                  _animateToIndex(index);
                                }
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: isCompactHeight ? 8 : 22,
                                ),
                                child: RepaintBoundary(
                                  child: Center(
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Subtle grounded shadow directly behind cutout
                                        Positioned(
                                          bottom: 8,
                                          child: Container(
                                            width: isWide ? 220 : 180,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.rectangle,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.75),
                                                  blurRadius: 34,
                                                  spreadRadius: 8,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Image.asset(
                                          cutout,
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.medium,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Clean floating title + sound tag directly over cassette wall
                    GestureDetector(
                      onTap: () => unawaited(_openMedium(focusedMedium)),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          0,
                          24,
                          isCompactHeight ? 12 : 26,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              focusedMedium.name,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: isCompactHeight ? 20 : 25,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                                color: AeroColors.inkPrimary,
                                shadows: const [
                                  Shadow(
                                    color: Colors.black,
                                    blurRadius: 16,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              focusedMedium.audioCharacterLabel,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AeroColors.inkSecondary,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 12),
                                ],
                              ),
                            ),
                            SizedBox(height: isCompactHeight ? 10 : 16),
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
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      width: i == _focusedIndex ? 18 : 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        color: i == _focusedIndex
                                            ? AeroColors.aquaDeep
                                            : Colors.white.withValues(
                                                alpha: 0.28,
                                              ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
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
