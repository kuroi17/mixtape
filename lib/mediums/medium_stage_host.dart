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
import 'package:mixtape/shell/hub/medium_hub_screen.dart';
import 'package:mixtape/shell/library/shared_library_sheet.dart';
import 'package:mixtape/shell/settings/settings_screen.dart';

/// Hosts the active [MediumDefinition] cleanly over the cassette wall with
/// minimal floating corner icon triggers (zero pill bar container, zero
/// RenderFlex overflow).
class MediumStageHost extends ConsumerStatefulWidget {
  const MediumStageHost({super.key, required this.mediumId});

  final String mediumId;

  @override
  ConsumerState<MediumStageHost> createState() => _MediumStageHostState();
}

class _MediumStageHostState extends ConsumerState<MediumStageHost> {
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
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      unawaited(
        nav.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const MediumHubScreen()),
        ),
      );
    }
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
    final engine = ref.read(audioEngineProvider);

    final stageContext = MediumStageContext(
      playback: playback,
      dsp: dsp,
      meterListenable: engine.meterNotifier,
      positionListenable: engine.positionNotifier,
      audioEngine: engine,
      audioHandler: ref.read(audioHandlerProvider),
      tactile: tactile,
      openLibrary: _openLibrarySheet,
      openMediumHub: _returnToHub,
      openSettings: _openSettings,
    );

    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: AeroMeshBackground(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape = constraints.maxWidth > constraints.maxHeight;
                final isTiny = constraints.maxHeight < 120;

                return Column(
                  children: [
                    if (!isTiny)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          12,
                          isLandscape ? 4 : 8,
                          12,
                          2,
                        ),
                        child: Row(
                          children: [
                            FloatingIconTrigger(
                              icon: Icons.arrow_back_rounded,
                              tooltip: 'Switch Deck',
                              onPressed: _returnToHub,
                            ),
                            const Spacer(),
                            FloatingIconTrigger(
                              icon: Icons.library_music_rounded,
                              tooltip: 'Library & Playlists',
                              onPressed: _openLibrarySheet,
                            ),
                            const SizedBox(width: 8),
                            // Instant 1-tap A/B compare: Hardware Medium Sound vs Original Flat
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                tactile.trigger(TactileEvent.click);
                                unawaited(
                                  settingsCtrl.setDspBypass(
                                    !settings.dspBypassEnabled,
                                  ),
                                );
                              },
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: settings.dspBypassEnabled
                                        ? Colors.white24
                                        : AeroColors.ledGreen.withValues(
                                            alpha: 0.7,
                                          ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: settings.dspBypassEnabled
                                            ? Colors.white38
                                            : AeroColors.ledGreen,
                                        boxShadow: settings.dspBypassEnabled
                                            ? null
                                            : [
                                                BoxShadow(
                                                  color: AeroColors.ledGreen
                                                      .withValues(alpha: 0.8),
                                                  blurRadius: 6,
                                                ),
                                              ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      settings.dspBypassEnabled
                                          ? 'ORIG'
                                          : 'FX ON',
                                      style: TextStyle(
                                        color: settings.dspBypassEnabled
                                            ? Colors.white70
                                            : AeroColors.ledGreen,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FloatingIconTrigger(
                              icon: Icons.settings_rounded,
                              tooltip: 'Settings',
                              onPressed: _openSettings,
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: isLandscape
                          ? medium.buildLandscape(context, stageContext)
                          : medium.buildPortrait(context, stageContext),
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
