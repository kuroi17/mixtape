import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_registry.dart';

/// First-launch Welcome screen over the authentic vintage scattered cassette
/// wall. Single-screen, zero-fluff setup that hands users straight into the
/// Hero Carousel to pick their first physical audio deck.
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
            ? 'Audio permission is permanently denied. Open Android settings '
                  'or start immediately with bundled demo tracks.'
            : 'Audio permission declined. You can still start with demo '
                  'tracks or import files manually later.';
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Authentic Pinterest hardware hero centerpiece
                    SizedBox(
                      height: 148,
                      child: Image.asset(
                        MediumRegistry.heroCutoutAsset('cassette_player'),
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AeroSurface(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const AeroLedDot(color: AeroColors.ledAmber),
                              const SizedBox(width: 8),
                              const Text(
                                'MIXTAPE',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.6,
                                  fontSize: 13,
                                  color: AeroColors.inkPrimary,
                                ),
                              ),
                              const Spacer(),
                              InsetWell(
                                borderRadius: 999,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                child: const Text(
                                  '10 DECKS · OFFLINE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                    color: AeroColors.aquaDeep,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'One local library.\nTen physical audio decks.',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(height: 1.15),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Swipe authentic hardware mediums and hear your '
                            'local songs through real-time C++ audio DSP — '
                            'zero accounts, zero ads, 100% offline.',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: AeroColors.inkSecondary,
                            ),
                          ),
                          if (_statusMessage != null) ...[
                            const SizedBox(height: 14),
                            InsetWell(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  if (_working)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 10),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AeroColors.aquaDeep,
                                        ),
                                      ),
                                    ),
                                  Expanded(
                                    child: Text(
                                      _statusMessage!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AeroColors.inkPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_permanentlyDenied) ...[
                            const SizedBox(height: 10),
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
                          const SizedBox(height: 20),
                          GlossyPillButton(
                            label: 'Scan Local Music',
                            icon: Icons.folder_open_rounded,
                            onPressed: _working ? null : _grantAndScan,
                          ),
                          const SizedBox(height: 10),
                          ChromePillButton(
                            label: 'Start with Demo Tracks',
                            icon: Icons.play_arrow_rounded,
                            onPressed: _working ? null : _startWithDemos,
                          ),
                        ],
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
