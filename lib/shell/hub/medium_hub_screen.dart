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

/// Primary Y2K / Frutiger Aero landing hub where users choose a physical music
/// medium first, inspect live playback status, and jump into any device in
/// Portrait or Landscape without interrupting audio.
class MediumHubScreen extends ConsumerWidget {
  const MediumHubScreen({super.key});

  Future<void> _openMedium(
    BuildContext context,
    WidgetRef ref,
    MediumDefinition medium,
  ) async {
    final navigator = Navigator.of(context);
    ref.read(sfxHapticsProvider).trigger(TactileEvent.heavySwitch);
    await ref.read(appSettingsControllerProvider).selectMedium(medium.id);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => MediumStageHost(mediumId: medium.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    final tactile = ref.read(sfxHapticsProvider);
    final handler = ref.read(audioHandlerProvider);

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;
        if (key == LogicalKeyboardKey.space) {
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
          unawaited(_openMedium(context, ref, MediumRegistry.all[idx]));
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: AeroMeshBackground(
        child: SafeArea(
          child: OrientationBuilder(
            builder: (context, orientation) {
              final isLandscape = orientation == Orientation.landscape;
              final crossAxisCount = isLandscape ? 3 : 2;

              return CustomScrollView(
                slivers: [
                  // Top Resonance-inspired floating chrome orb masthead
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ChromeIconButton(
                                size: 40,
                                tooltip: 'Shared Music Library & Queue',
                                icon: Icons.library_music,
                                onPressed: () {
                                  tactile.trigger(TactileEvent.click);
                                  unawaited(SharedLibrarySheet.show(context));
                                },
                              ),
                              const SizedBox(width: 14),
                              GestureDetector(
                                onTap: () =>
                                    _openMedium(context, ref, activeMedium),
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFFFFFFF),
                                        Color(0xFFDEE3E9),
                                        Color(0xFFC1C8D2),
                                      ],
                                    ),
                                    border: Border.all(
                                      color: AeroColors.borderOuter,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.16,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.album,
                                    size: 28,
                                    color: AeroColors.inkPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              ChromeIconButton(
                                size: 40,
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
                          const SizedBox(height: 12),
                          AeroSurface(
                            borderRadius: 20,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    AeroLedDot(
                                      color: playback.isPlaying
                                          ? AeroColors.ledGreen
                                          : AeroColors.ledAqua,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Mixtape',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AeroColors.inkPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${library.tracks.length} local track(s)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AeroColors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Choose a physical music medium. Same local library, distinct hardware & sound.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AeroColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                InsetWell(
                                  darkLcd: true,
                                  borderRadius: 12,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        activeMedium.icon,
                                        color: AeroColors.lcdCyan,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              playback.currentTrack?.title ??
                                                  'Select a song in Library',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              '${activeMedium.name} · '
                                              '${settings.dspBypassEnabled ? 'Clean Bypass' : 'Real-Time DSP'}',
                                              style: const TextStyle(
                                                color: Color(0xFFA9C3DA),
                                                fontSize: 11,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        color: Colors.white,
                                        onPressed: () {
                                          tactile.trigger(
                                            TactileEvent.heavySwitch,
                                          );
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
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    GlossyPillButton(
                                      compact: true,
                                      icon: activeMedium.icon,
                                      label: 'Open ${activeMedium.name}',
                                      onPressed: () => _openMedium(
                                        context,
                                        ref,
                                        activeMedium,
                                      ),
                                    ),
                                    ChromePillButton(
                                      compact: true,
                                      icon: Icons.queue_music,
                                      label: 'Library & Queue',
                                      onPressed: () {
                                        tactile.trigger(TactileEvent.click);
                                        unawaited(
                                          SharedLibrarySheet.show(context),
                                        );
                                      },
                                    ),
                                    ChromePillButton(
                                      compact: true,
                                      label: settings.dspBypassEnabled
                                          ? 'DSP: Bypass'
                                          : 'DSP: Active',
                                      selected: !settings.dspBypassEnabled,
                                      ledColor: settings.dspBypassEnabled
                                          ? AeroColors.ledOff
                                          : AeroColors.ledGreen,
                                      onPressed: () {
                                        tactile.trigger(TactileEvent.click);
                                        unawaited(
                                          ref
                                              .read(
                                                appSettingsControllerProvider,
                                              )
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
                        ],
                      ),
                    ),
                  ),

                  // All 10 mediums grouped cleanly by wave
                  for (final wave in MediumWave.values) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                        child: Text(
                          wave.label.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AeroColors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: isLandscape ? 1.38 : 1.02,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) {
                            final medium = MediumRegistry.byWave(wave)[idx];
                            final isSelected = medium.id == activeMedium.id;
                            return RepaintBoundary(
                              child: _MediumDeviceCard(
                                medium: medium,
                                selected: isSelected,
                                isPlayingOnThis: isSelected && playback.isPlaying,
                                onTap: () => _openMedium(context, ref, medium),
                              ),
                            );
                          },
                          childCount: MediumRegistry.byWave(wave).length,
                        ),
                      ),
                    ),
                  ],

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

class _MediumDeviceCard extends StatelessWidget {
  const _MediumDeviceCard({
    required this.medium,
    required this.selected,
    required this.isPlayingOnThis,
    required this.onTap,
  });

  final MediumDefinition medium;
  final bool selected;
  final bool isPlayingOnThis;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AeroSurface(
        borderRadius: 18,
        highlight: selected,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        medium.accentColor.withValues(alpha: 0.92),
                        Color.lerp(medium.accentColor, Colors.black, 0.35)!,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: medium.accentColor.withValues(alpha: 0.28),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(medium.icon, color: Colors.white, size: 21),
                ),
                const Spacer(),
                AeroLedDot(
                  color: isPlayingOnThis
                      ? AeroColors.ledGreen
                      : selected
                      ? AeroColors.ledAqua
                      : AeroColors.ledOff,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              medium.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AeroColors.inkPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              medium.eraLabel,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AeroColors.aquaDeep,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Text(
              medium.audioCharacterLabel,
              style: const TextStyle(
                fontSize: 11,
                color: AeroColors.inkSecondary,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
