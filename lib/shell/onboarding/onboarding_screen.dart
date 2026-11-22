import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';

/// Y2K / Frutiger Aero 2-step offline onboarding:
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
    return Scaffold(
      body: AeroMeshBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Chrome emblem header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ChromeIconButton(
                          size: 36,
                          icon: Icons.album,
                          onPressed: null,
                          active: _step == 0,
                        ),
                        const SizedBox(width: 14),
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFFFFFFF),
                                Color(0xFFDCE2E9),
                                Color(0xFFC1C9D3),
                              ],
                            ),
                            border: Border.all(color: AeroColors.borderOuter),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.16),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.graphic_eq,
                            size: 30,
                            color: AeroColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        ChromeIconButton(
                          size: 36,
                          icon: Icons.library_music,
                          onPressed: null,
                          active: _step == 1,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    AeroSurface(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const AeroLedDot(color: AeroColors.ledAqua),
                              const SizedBox(width: 8),
                              const Text(
                                'MIXTAPE',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.2,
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
                                child: Text(
                                  'STEP ${_step + 1} / 2',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AeroColors.inkSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          if (_step == 0) ...[
                            Text(
                              'One library.\nAuthentic physical mediums.',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Listen to your local music through nostalgic '
                              'hardware setups—each with its own interface, '
                              'tactile feel, and real-time sound physics.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AeroColors.inkSecondary),
                            ),
                            const SizedBox(height: 18),
                            const InsetWell(
                              padding: EdgeInsets.all(14),
                              child: Column(
                                children: [
                                  _AeroBullet(
                                    icon: Icons.folder_copy_outlined,
                                    text: '100% local-first · You own your files',
                                  ),
                                  SizedBox(height: 10),
                                  _AeroBullet(
                                    icon: Icons.tune,
                                    text:
                                        'Real-time DSP · Switch devices seamlessly',
                                  ),
                                  SizedBox(height: 10),
                                  _AeroBullet(
                                    icon: Icons.verified_user_outlined,
                                    text:
                                        'No accounts · No ads · No subscriptions',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            GlossyPillButton(
                              label: 'Continue',
                              icon: Icons.arrow_forward,
                              onPressed: () {
                                ref
                                    .read(sfxHapticsProvider)
                                    .trigger(TactileEvent.click);
                                setState(() => _step = 1);
                              },
                            ),
                          ] else ...[
                            Text(
                              'Scan your local music',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Allow Mixtape to index local MP3, FLAC, WAV, '
                              'OGG, and M4A tracks in your Music and Downloads '
                              'folders. Everything stays offline on your phone.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: AeroColors.inkSecondary),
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
                                          ),
                                        ),
                                      ),
                                    Expanded(
                                      child: Text(
                                        _statusMessage!,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (_permanentlyDenied) ...[
                              const SizedBox(height: 10),
                              ChromePillButton(
                                label: 'Open Android App Settings',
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
                              label: 'Grant Permission & Scan',
                              icon: Icons.search,
                              onPressed: _working ? null : _grantAndScan,
                            ),
                            const SizedBox(height: 10),
                            ChromePillButton(
                              label: 'Skip for now — try with demo tracks',
                              onPressed: _working ? null : _skipWithDemos,
                            ),
                          ],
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

class _AeroBullet extends StatelessWidget {
  const _AeroBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AeroColors.aquaDeep),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AeroColors.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
