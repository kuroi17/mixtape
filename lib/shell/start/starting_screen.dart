import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/app/theme/aero_widgets.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_registry.dart';

/// Classic vintage cold-start title screen — pure floating hardware over the
/// authentic cassette wall with zero container boxes.
class StartingScreen extends ConsumerStatefulWidget {
  const StartingScreen({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  ConsumerState<StartingScreen> createState() => _StartingScreenState();
}

class _StartingScreenState extends ConsumerState<StartingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _enterApp() {
    if (_exiting) return;
    _exiting = true;
    ref.read(sfxHapticsProvider).trigger(TactileEvent.cassetteClunk);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 110), () {
        if (mounted) widget.onStart();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space)) {
          _enterApp();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _enterApp,
        child: Scaffold(
          body: AeroMeshBackground(
            welcomeVariant: true,
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(flex: 2),
                      // Gently levitating authentic Pinterest Walkman cutout
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (context, child) {
                          final dy = (_pulseCtrl.value - 0.5) * 10.0;
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: child,
                          );
                        },
                        child: SizedBox(
                          height: 210,
                          child: Image.asset(
                            MediumRegistry.heroCutoutAsset('cassette_player'),
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'MIXTAPE',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 8.0,
                          color: AeroColors.inkPrimary,
                          shadows: [
                            Shadow(
                              color: Colors.black87,
                              blurRadius: 18,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'TEN PHYSICAL AUDIO DECKS · REAL-TIME DSP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                          color: AeroColors.inkSecondary,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 10),
                          ],
                        ),
                      ),
                      const Spacer(flex: 3),
                      // Classic blinking "TAP TO START" arcade/handheld prompt
                      AnimatedBuilder(
                        animation: _pulseCtrl,
                        builder: (context, child) {
                          final opacity = 0.35 + _pulseCtrl.value * 0.65;
                          return Opacity(opacity: opacity, child: child);
                        },
                        child: const Text(
                          'TAP ANYWHERE TO START',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3.0,
                            color: AeroColors.aquaDeep,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 12),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
