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
import 'package:mixtape/mediums/medium_registry.dart';

/// Y2K / Frutiger Aero Settings screen for global DSP controls, tactile
/// haptics/SFX, local music folder management, and asset license provenance.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showAssetLicenses(BuildContext context) async {
    String text;
    try {
      text = await rootBundle.loadString('ASSET_LICENSES.md');
    } catch (_) {
      text = 'ASSET_LICENSES.md could not be loaded.';
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Asset Licenses & Provenance'),
        content: SizedBox(
          width: double.maxFinite,
          height: 380,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
        ),
        actions: [
          GlossyPillButton(
            compact: true,
            label: 'Close',
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).asData?.value ??
        ref.read(appSettingsControllerProvider).state;
    final lib =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;

    final settingsCtrl = ref.read(appSettingsControllerProvider);
    final libCtrl = ref.read(libraryControllerProvider);
    final tactile = ref.read(sfxHapticsProvider);
    final activeMedium = MediumRegistry.byId(settings.activeMediumId);

    return Scaffold(
      body: AeroMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: AeroSurface(
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      ChromeIconButton(
                        size: 36,
                        icon: Icons.arrow_back,
                        onPressed: () {
                          tactile.trigger(TactileEvent.click);
                          Navigator.of(context).pop();
                        },
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  children: [
                    // Audio & Real-Time DSP
                    AeroSurface(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.graphic_eq,
                            title: 'Audio & Real-Time DSP',
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Clean Playback (Bypass DSP)',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              settings.dspBypassEnabled
                                  ? 'Raw audio output · Medium filters bypassed'
                                  : 'Active medium: ${activeMedium.name}',
                            ),
                            value: settings.dspBypassEnabled,
                            onChanged: (v) {
                              tactile.trigger(TactileEvent.click);
                              unawaited(settingsCtrl.setDspBypass(v));
                            },
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Text(
                                'Ambient Hardware Noise',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${(settings.ambientMasterScale * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            min: 0.0,
                            max: 1.5,
                            value: settings.ambientMasterScale,
                            onChanged: (v) =>
                                unawaited(settingsCtrl.setAmbientMasterScale(v)),
                          ),
                          const Text(
                            'Controls vinyl crackle, cassette hiss, and radio static level without touching original audio files.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AeroColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tactile Feedback
                    AeroSurface(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.vibration,
                            title: 'Tactile Feedback',
                          ),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Hardware Haptics',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Calibrated vibration on switches, dials, and click-wheels',
                            ),
                            value: settings.hapticsEnabled,
                            onChanged: (v) {
                              unawaited(settingsCtrl.setHapticsEnabled(v));
                              if (v) tactile.trigger(TactileEvent.click);
                            },
                          ),
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Mechanical UI SFX',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: const Text(
                              'Dry clicks, cassette clunks, and needle drop sounds',
                            ),
                            value: settings.sfxEnabled,
                            onChanged: (v) {
                              unawaited(settingsCtrl.setSfxEnabled(v));
                              if (v) tactile.trigger(TactileEvent.click);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Local Music Library & Folders
                    AeroSurface(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.folder_outlined,
                            title: 'Local Music Library',
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Audio permission: '
                            '${lib.hasAudioPermission ? 'Granted' : 'Not granted'} · '
                            '${lib.tracks.length} indexed track(s)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AeroColors.inkSecondary,
                            ),
                          ),
                          if (lib.scanMessage != null) ...[
                            const SizedBox(height: 6),
                            InsetWell(
                              borderRadius: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Text(
                                lib.scanMessage!,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              GlossyPillButton(
                                compact: true,
                                icon: Icons.search,
                                label: 'Scan Device Folders',
                                onPressed: lib.isScanning
                                    ? null
                                    : () {
                                        tactile.trigger(TactileEvent.click);
                                        unawaited(
                                          libCtrl.requestPermissionAndScan(),
                                        );
                                      },
                              ),
                              ChromePillButton(
                                compact: true,
                                icon: Icons.audio_file,
                                label: 'Import Files',
                                onPressed: lib.isScanning
                                    ? null
                                    : () {
                                        tactile.trigger(TactileEvent.click);
                                        unawaited(
                                          libCtrl.importFilesManually(),
                                        );
                                      },
                              ),
                              ChromePillButton(
                                compact: true,
                                icon: Icons.create_new_folder_outlined,
                                label: 'Watch Folder',
                                onPressed: lib.isScanning
                                    ? null
                                    : () {
                                        tactile.trigger(TactileEvent.click);
                                        unawaited(
                                          libCtrl.addWatchedFolderViaPicker(),
                                        );
                                      },
                              ),
                            ],
                          ),
                          if (lib.watchedFolders.isNotEmpty) ...[
                            const Divider(height: 20),
                            const Text(
                              'Custom Watched Folders',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            for (final f in lib.watchedFolders)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.folder, size: 18),
                                title: Text(
                                  f.folderPath,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    tactile.trigger(TactileEvent.click);
                                    unawaited(
                                      libCtrl.removeWatchedFolder(f.folderPath),
                                    );
                                  },
                                ),
                              ),
                          ],
                          const Divider(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChromePillButton(
                                compact: true,
                                label: 'Restore CC0 Demos',
                                onPressed: () {
                                  tactile.trigger(TactileEvent.click);
                                  unawaited(libCtrl.restoreDemoTracks());
                                },
                              ),
                              ChromePillButton(
                                compact: true,
                                label: 'Remove Demos',
                                onPressed: () {
                                  tactile.trigger(TactileEvent.click);
                                  unawaited(libCtrl.removeDemoTracks());
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // About & Transparency
                    AeroSurface(
                      borderRadius: 18,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionHeader(
                            icon: Icons.verified_outlined,
                            title: 'About & Asset Provenance',
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Mixtape is 100% local-first: no user accounts, no '
                            'advertisements, no subscriptions, and zero AI-generated hardware art.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AeroColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChromePillButton(
                                compact: true,
                                icon: Icons.description_outlined,
                                label: 'Asset Licenses',
                                onPressed: () {
                                  tactile.trigger(TactileEvent.click);
                                  unawaited(_showAssetLicenses(context));
                                },
                              ),
                              ChromePillButton(
                                compact: true,
                                icon: Icons.replay,
                                label: 'Replay Onboarding',
                                onPressed: () async {
                                  tactile.trigger(TactileEvent.click);
                                  await libCtrl.resetOnboardingForTesting();
                                  if (!context.mounted) return;
                                  Navigator.of(
                                    context,
                                  ).popUntil((route) => route.isFirst);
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
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AeroColors.aquaDeep),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: AeroColors.inkPrimary,
          ),
        ),
      ],
    );
  }
}
