import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/background_handler.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';

enum MediumWave {
  wave1('Wave 1 · Flagship'),
  wave2('Wave 2 · Console & Hi-Fi'),
  wave3('Wave 3 · Broadcast & Karaoke');

  const MediumWave(this.label);
  final String label;
}

/// Live runtime context injected into every medium's Portrait & Landscape views.
class MediumStageContext {
  const MediumStageContext({
    required this.playback,
    required this.dsp,
    required this.meterListenable,
    required this.positionListenable,
    required this.audioEngine,
    required this.audioHandler,
    required this.tactile,
    required this.openLibrary,
    required this.openMediumHub,
    required this.openSettings,
  });

  final PlaybackSnapshot playback;
  final DspState dsp;
  final ValueListenable<AudioMeterSnapshot> meterListenable;
  final ValueListenable<Duration> positionListenable;
  final AudioEngine audioEngine;
  final MixtapeAudioHandler audioHandler;
  final SfxHapticsService tactile;
  final VoidCallback openLibrary;
  final VoidCallback openMediumHub;
  final VoidCallback openSettings;
}

/// Plugin contract every physical music medium must implement.
///
/// Adding a new medium in Phases 4-6 requires only implementing this contract
/// inside `lib/mediums/<id>/` and registering it in [MediumRegistry]—zero
/// modifications to audio engine, library, or shell code.
abstract class MediumDefinition {
  const MediumDefinition();

  String get id;
  String get name;
  String get eraLabel;
  String get shortDescription;
  String get audioCharacterLabel;
  MediumWave get wave;
  IconData get icon;
  Color get accentColor;
  DspProfile get defaultDspProfile;

  /// False until the medium's dedicated real-asset hardware UI lands in
  /// Phases 4-6 (until then, it runs through the interactive blueprint stage
  /// with its full real-time DSP profile active).
  bool get hasCustomHardwareUi => false;

  /// Intentional Portrait layout designed specifically for vertical phone use.
  Widget buildPortrait(BuildContext context, MediumStageContext stage);

  /// Intentional Landscape layout designed specifically for wide horizontal use.
  Widget buildLandscape(BuildContext context, MediumStageContext stage);
}
