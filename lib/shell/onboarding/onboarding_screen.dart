import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';

/// Simple 2-step offline onboarding:
/// Step 1: Core philosophy (local-first, no accounts, no ads, real hardware DSP).
/// Step 2: Grant audio permission & scan local music OR skip to demo tracks.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _working = false;
  String? _statusMessage;
  bool _permanentlyDenied = false;

  Future<void> _grantAndScan() async {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.heavySwitch);
    setState(() {
      _working = true;
      _statusMessage = 'Requesting audio permission...';
      _permanentlyDenied = false;
    });

    final controller = ref.read(libraryControllerProvider);
    final outcome = await controller.requestPermissionAndScan();

    if (!mounted) return;
    if (!outcome.granted) {
      setState(() {
        _working = false;
        _permanentlyDenied = outcome.permanentlyDenied;
        _statusMessage = outcome.permanentlyDenied
            ? 'Audio permission was permanently denied. Open Android settings '
                  'or continue with bundled demo tracks.'
            : 'Audio permission denied. You can still try Mixtape with '
                  'bundled demo tracks or import files manually.';
      });
      return;
    }

    await controller.completeOnboarding();
  }

  Future<void> _skipWithDemos() async {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    setState(() => _working = true);
    await ref.read(libraryControllerProvider).completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'MIXTAPE',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      letterSpacing: 3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Step ${_step + 1} of 2',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const Spacer(),
              if (_step == 0) ...[
                Icon(Icons.album_outlined, size: 68, color: scheme.primary),
                const SizedBox(height: 20),
                Text(
                  'One library.\nAuthentic physical mediums.',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Experience your own local music through nostalgic hardware '
                  'setups—with real-time sound physics, tactile haptics, and '
                  'zero accounts, ads, or subscriptions.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                const _PhilosophyBullet(
                  icon: Icons.folder_copy_outlined,
                  text: '100% local-first · You keep full ownership of your files',
                ),
                const _PhilosophyBullet(
                  icon: Icons.graphic_eq,
                  text: 'Real-time medium DSP · Switch devices without pausing',
                ),
                const _PhilosophyBullet(
                  icon: Icons.block,
                  text: 'No login · No ads · No subscriptions',
                ),
              ] else ...[
                Icon(Icons.library_music, size: 68, color: scheme.primary),
                const SizedBox(height: 20),
                Text(
                  'Scan your local music',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Allow Mixtape to read local MP3, FLAC, WAV, OGG, and M4A '
                  'files in your Music and Downloads folders. Everything stays '
                  'offline on your device.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          if (_working)
                            const Padding(
                              padding: EdgeInsets.only(right: 12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          Expanded(child: Text(_statusMessage!)),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_permanentlyDenied) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      unawaited(
                        ref
                            .read(libraryControllerProvider)
                            .permissionService
                            .openSystemSettings(),
                      );
                    },
                    icon: const Icon(Icons.settings),
                    label: const Text('Open Android App Settings'),
                  ),
                ],
              ],
              const Spacer(),
              if (_step == 0)
                FilledButton.icon(
                  onPressed: () {
                    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
                    setState(() => _step = 1);
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continue'),
                )
              else ...[
                FilledButton.icon(
                  onPressed: _working ? null : _grantAndScan,
                  icon: const Icon(Icons.search),
                  label: const Text('Grant Permission & Scan Device'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _working ? null : _skipWithDemos,
                  child: const Text('Skip for now — try with demo tracks'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhilosophyBullet extends StatelessWidget {
  const _PhilosophyBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
