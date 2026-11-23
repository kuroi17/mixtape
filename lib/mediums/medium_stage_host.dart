import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/settings_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_registry.dart';
import 'package:mixtape/shell/library/shared_library_sheet.dart';
import 'package:mixtape/shell/settings/settings_screen.dart';

/// Hosts the active [MediumDefinition], automatically switching between its
/// dedicated Portrait and Landscape layouts with zero audio interruption while
/// providing a subtle, non-intrusive Y2K chrome edge dock for fast navigation.
class MediumStageHost extends ConsumerStatefulWidget {
  const MediumStageHost({super.key, required this.mediumId});

  final String mediumId;

  @override
  ConsumerState<MediumStageHost> createState() => _MediumStageHostState();
}

class _MediumStageHostState extends ConsumerState<MediumStageHost> {
  bool _dockExpanded = true;
  late String _activeMediumId = widget.mediumId;
  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void didUpdateWidget(covariant MediumStageHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediumId != widget.mediumId) {
      _activeMediumId = widget.mediumId;
    }
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final engine = ref.read(audioEngineProvider);
    final handler = ref.read(audioHandlerProvider);
    final settingsCtrl = ref.read(appSettingsControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    if (key == LogicalKeyboardKey.space) {
      tactile.trigger(TactileEvent.heavySwitch);
      if (engine.snapshot.isPlaying) {
        unawaited(handler.pause());
      } else {
        unawaited(handler.play());
      }
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      tactile.trigger(TactileEvent.click);
      unawaited(handler.skipToNext());
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      tactile.trigger(TactileEvent.click);
      unawaited(handler.skipToPrevious());
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      tactile.trigger(TactileEvent.wheelTick);
      final nextVol = (engine.snapshot.volume + 0.1).clamp(0.0, 1.0);
      engine.setVolume(nextVol);
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      tactile.trigger(TactileEvent.wheelTick);
      final nextVol = (engine.snapshot.volume - 0.1).clamp(0.0, 1.0);
      engine.setVolume(nextVol);
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.keyD) {
      tactile.trigger(TactileEvent.click);
      unawaited(
        settingsCtrl.setDspBypass(!settingsCtrl.state.dspBypassEnabled),
      );
      return KeyEventResult.handled;
    } else if (key == LogicalKeyboardKey.keyL) {
      _openLibrarySheet();
      return KeyEventResult.handled;
    }

    // Quick-switch mediums 1..9, 0 -> index 0..9
    final digitIndex = _digitKeyToMediumIndex(key);
    if (digitIndex != null && digitIndex < MediumRegistry.all.length) {
      final target = MediumRegistry.all[digitIndex];
      tactile.trigger(TactileEvent.heavySwitch);
      setState(() => _activeMediumId = target.id);
      unawaited(settingsCtrl.selectMedium(target.id));
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  int? _digitKeyToMediumIndex(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit1) return 0;
    if (key == LogicalKeyboardKey.digit2) return 1;
    if (key == LogicalKeyboardKey.digit3) return 2;
    if (key == LogicalKeyboardKey.digit4) return 3;
    if (key == LogicalKeyboardKey.digit5) return 4;
    if (key == LogicalKeyboardKey.digit6) return 5;
    if (key == LogicalKeyboardKey.digit7) return 6;
    if (key == LogicalKeyboardKey.digit8) return 7;
    if (key == LogicalKeyboardKey.digit9) return 8;
    if (key == LogicalKeyboardKey.digit0) return 9;
    return null;
  }

  void _openLibrarySheet() {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    unawaited(SharedLibrarySheet.show(context));
  }

  void _openSettings() {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      ),
    );
  }

  void _returnToHub() {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(appSettingsProvider).asData?.value ??
        ref.read(appSettingsControllerProvider).state;
    final playback =
        ref.watch(playbackSnapshotProvider).asData?.value ??
        ref.read(audioEngineProvider).snapshot;
    final dsp =
        ref.watch(dspStateProvider).asData?.value ??
        ref.read(audioEngineProvider).dspState;

    final medium = MediumRegistry.byId(_activeMediumId);
    final settingsCtrl = ref.read(appSettingsControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: AeroMeshBackground(
          child: SafeArea(
            child: OrientationBuilder(
              builder: (context, orientation) {
                final isLandscape = orientation == Orientation.landscape;

                return Column(
                  children: [
                    _StageEdgeChromeBar(
                      medium: medium,
                      dspBypass: settings.dspBypassEnabled,
                      expanded: _dockExpanded,
                      isLandscape: isLandscape,
                      onToggleExpanded: () {
                        tactile.trigger(TactileEvent.wheelTick);
                        setState(() => _dockExpanded = !_dockExpanded);
                      },
                      onBackToHub: _returnToHub,
                      onOpenLibrary: _openLibrarySheet,
                      onToggleBypass: () {
                        tactile.trigger(TactileEvent.click);
                        unawaited(
                          settingsCtrl.setDspBypass(!settings.dspBypassEnabled),
                        );
                      },
                      onOpenSettings: _openSettings,
                    ),
                    Expanded(
                      child: Consumer(
                        builder: (context, ref, _) {
                          final meter =
                              ref.watch(audioMeterProvider).asData?.value ??
                              AudioMeterSnapshot.zero();
                          final stageContext = MediumStageContext(
                            playback: playback,
                            dsp: dsp,
                            meter: meter,
                            audioEngine: ref.read(audioEngineProvider),
                            audioHandler: ref.read(audioHandlerProvider),
                            tactile: tactile,
                            openLibrary: _openLibrarySheet,
                            openMediumHub: _returnToHub,
                            openSettings: _openSettings,
                          );
                          return isLandscape
                              ? medium.buildLandscape(context, stageContext)
                              : medium.buildPortrait(context, stageContext);
                        },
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

class _StageEdgeChromeBar extends StatelessWidget {
  const _StageEdgeChromeBar({
    required this.medium,
    required this.dspBypass,
    required this.expanded,
    required this.isLandscape,
    required this.onToggleExpanded,
    required this.onBackToHub,
    required this.onOpenLibrary,
    required this.onToggleBypass,
    required this.onOpenSettings,
  });

  final MediumDefinition medium;
  final bool dspBypass;
  final bool expanded;
  final bool isLandscape;
  final VoidCallback onToggleExpanded;
  final VoidCallback onBackToHub;
  final VoidCallback onOpenLibrary;
  final VoidCallback onToggleBypass;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
        child: Row(
          children: [
            ChromePillButton(
              compact: true,
              icon: Icons.grid_view_rounded,
              label: medium.name,
              ledColor: dspBypass ? AeroColors.ledOff : AeroColors.ledGreen,
              onPressed: onToggleExpanded,
            ),
            const Spacer(),
            ChromeIconButton(
              size: 34,
              tooltip: 'Open Library & Queue',
              icon: Icons.library_music,
              onPressed: onOpenLibrary,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(12, isLandscape ? 4 : 8, 12, 4),
      child: AeroSurface(
        borderRadius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(
          children: [
            ChromePillButton(
              compact: true,
              icon: Icons.apps_rounded,
              label: 'Devices',
              onPressed: onBackToHub,
            ),
            const SizedBox(width: 6),
            ChromePillButton(
              compact: true,
              icon: Icons.library_music,
              label: 'Library',
              onPressed: onOpenLibrary,
            ),
            const Spacer(),
            ChromePillButton(
              compact: true,
              label: dspBypass ? 'Clean' : 'DSP',
              selected: !dspBypass,
              ledColor: dspBypass ? AeroColors.ledOff : AeroColors.ledGreen,
              onPressed: onToggleBypass,
            ),
            const SizedBox(width: 6),
            ChromeIconButton(
              size: 34,
              tooltip: 'Settings',
              icon: Icons.settings,
              onPressed: onOpenSettings,
            ),
            const SizedBox(width: 4),
            ChromeIconButton(
              size: 34,
              tooltip: 'Minimize HUD',
              icon: Icons.expand_less,
              onPressed: onToggleExpanded,
            ),
          ],
        ),
      ),
    );
  }
}
