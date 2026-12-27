import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mixtape/app/providers/audio_providers.dart';
import 'package:mixtape/app/providers/library_providers.dart';
import 'package:mixtape/app/providers/settings_providers.dart';
import 'package:mixtape/app/theme/aero_theme.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/background_handler.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/core/library/db/library_database.dart';
import 'package:mixtape/core/library/db/library_repository.dart';
import 'package:mixtape/core/library/demo_seeder.dart';
import 'package:mixtape/core/library/library_controller.dart';
import 'package:mixtape/core/library/scanner/audio_permission_service.dart';
import 'package:mixtape/core/library/scanner/library_scanner.dart';
import 'package:mixtape/core/settings/app_settings.dart';
import 'package:mixtape/mediums/medium_stage_host.dart';
import 'package:mixtape/shell/hub/medium_hub_screen.dart';
import 'package:mixtape/shell/onboarding/onboarding_screen.dart';
import 'package:mixtape/shell/start/starting_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final database = LibraryDatabase();
  final repository = LibraryRepository(database);
  final scanner = LibraryScanner(repository);
  final demoSeeder = DemoSeeder(repository: repository, prefs: prefs);
  const permissionService = AudioPermissionService();

  final engine = AudioEngine();
  await engine.init();
  final audioHandler = await initMixtapeAudioService(engine);
  final tactile = SfxHapticsService(onPlaySfx: engine.playSfxAsset);
  unawaited(tactile.init());

  final settingsController = AppSettingsController(
    prefs: prefs,
    audioEngine: engine,
    tactile: tactile,
  )..init();

  final libraryController = LibraryController(
    repository: repository,
    scanner: scanner,
    demoSeeder: demoSeeder,
    permissionService: permissionService,
    prefs: prefs,
    audioEngine: engine,
  );
  await libraryController.init();

  runApp(
    ProviderScope(
      overrides: [
        audioEngineProvider.overrideWithValue(engine),
        audioHandlerProvider.overrideWithValue(audioHandler),
        sfxHapticsProvider.overrideWithValue(tactile),
        appSettingsControllerProvider.overrideWithValue(settingsController),
        libraryControllerProvider.overrideWithValue(libraryController),
      ],
      child: const MixtapeApp(),
    ),
  );
}

class MixtapeApp extends ConsumerStatefulWidget {
  const MixtapeApp({super.key});

  @override
  ConsumerState<MixtapeApp> createState() => _MixtapeAppState();
}

class _MixtapeAppState extends ConsumerState<MixtapeApp>
    with WidgetsBindingObserver {
  late final bool _resumeLastDeckOnLaunch;
  bool _enteredFromStartScreen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resumeLastDeckOnLaunch =
        ref.read(libraryControllerProvider).state.onboardingCompleted;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause FFT visualization polling when backgrounded; audio + DSP stay live.
    ref
        .read(audioEngineProvider)
        .setVisualizationActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final libraryState =
        ref.watch(libraryStateProvider).asData?.value ??
        ref.read(libraryControllerProvider).state;
    final activeMediumId =
        ref.read(appSettingsControllerProvider).state.activeMediumId;

    final Widget home;
    if (!_enteredFromStartScreen) {
      home = StartingScreen(
        onStart: () => setState(() => _enteredFromStartScreen = true),
      );
    } else if (!libraryState.onboardingCompleted) {
      home = const OnboardingScreen();
    } else if (_resumeLastDeckOnLaunch) {
      home = MediumStageHost(mediumId: activeMediumId);
    } else {
      home = const MediumHubScreen();
    }

    return MaterialApp(
      title: 'Mixtape',
      debugShowCheckedModeBanner: false,
      theme: AeroTheme.build(),
      home: home,
    );
  }
}
