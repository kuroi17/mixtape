import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_registry.dart';

/// Minimal float-only first-launch library setup (zero card container boxes).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _working = false;
  String? _statusMessage;
  bool _permanentlyDenied = false;

  Future<void> _grantAndScan() async {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.heavySwitch);
    setState(() {
      _working = true;
      _statusMessage = 'Scanning local audio folders...';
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
            ? 'Permission permanently denied. Open Android settings or start with demo tracks.'
            : 'Permission declined. You can start with demo tracks or import files anytime.';
      });
      return;
    }

    await controller.completeOnboarding();
  }

  Future<void> _startWithDemos() async {
    ref.read(sfxHapticsProvider).trigger(TactileEvent.click);
    setState(() => _working = true);
    await ref.read(libraryControllerProvider).completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AeroMeshBackground(
        welcomeVariant: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 156,
                      child: Image.asset(
                        MediumRegistry.heroCutoutAsset('vinyl_player'),
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Load your music.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: AeroColors.inkPrimary,
                        shadows: [Shadow(color: Colors.black, blurRadius: 14)],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '100% offline. Scan local audio files or jump straight in with bundled demo tracks.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AeroColors.inkSecondary,
                        shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                      ),
                    ),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_working)
                            const Padding(
                              padding: EdgeInsets.only(right: 10),
                              child: SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AeroColors.aquaDeep,
                                ),
                              ),
                            ),
                          Flexible(
                            child: Text(
                              _statusMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AeroColors.inkPrimary,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_permanentlyDenied) ...[
                      const SizedBox(height: 12),
                      ChromePillButton(
                        label: 'Open Android Settings',
                        icon: Icons.settings,
                        onPressed: () {
                          unawaited(
                            ref
                                .read(libraryControllerProvider)
                                .permissionService
                                .openSystemSettings(),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 26),
                    GlossyPillButton(
                      label: 'Scan Local Music',
                      icon: Icons.folder_open_rounded,
                      onPressed: _working ? null : _grantAndScan,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _working ? null : _startWithDemos,
                      child: const Text(
                        'Start with Demo Tracks',
                        style: TextStyle(
                          color: AeroColors.inkPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
