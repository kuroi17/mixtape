# Contributing to Mixtape

Thank you for your interest in contributing to **Mixtape**! Whether you are fixing a bug, tuning a DSP profile, or designing a brand-new physical hardware medium, this guide covers the architecture and rules every contribution must follow.

---

## Core Design & Asset Rules

1. **Zero AI-Generated Visual Slop:** All hardware plates, knobs, buttons, and cutouts must come from authentic photographic textures or precision code-rendered skeuomorphic layers. Never submit AI-generated images.
2. **Zero Third-Party Trademarks in UI:** Do not include copyrighted brand logos or trademarked manufacturer names in the UI or hardware plates. Use authentic generic model designations (e.g., `KDL-46 HD WIDESCREEN`, `SA-8800 SILVER HI-FI AMP`, `JDM VFD-900 PRO-DECK`).
3. **Paper Layering & Real Motion:** Interactive hardware parts (platters, tonearms, tape reels, rotary knobs, tuning needles, remote wands) must be isolated into distinct transparent layers (`assets/mediums/<medium_id>/`) so they rotate, pivot, or react to live FFT audio metering.
4. **Dedicated Portrait & Landscape Layouts:** Every medium must implement both `buildPortrait` and `buildLandscape` with zero flex overflows on compact screens.
5. **Document Every Asset:** Log every new texture, cutout, or sound effect in [ASSET_LICENSES.md](ASSET_LICENSES.md).

---

## How to Create a New Medium

Every medium implements the `MediumDefinition` contract in [lib/mediums/medium_contract.dart](lib/mediums/medium_contract.dart):

### Step 1: Prepare Paper-Layered Hardware Assets
Place your base chassis plate and transparent PNG cutouts in `assets/mediums/<your_medium_id>/` and register the folder in `pubspec.yaml`.

### Step 2: Define a Real-Time DSP Profile
In [lib/core/audio/dsp_profile.dart](lib/core/audio/dsp_profile.dart), define a `DspProfile` preset combining:
- `eqBands` / biquad filter curve
- `bassBoostEnabled` / `bassBoostAmount`
- `echoEnabled` / `reverbWet`
- `pitchShiftSemitones` / `wowFlutterDepth`
- `ambientTexture` (`AmbientTextureId.vinylCrackle`, `tapeHiss`, `radioStatic`, or `none`)

### Step 3: Implement `MediumDefinition`
Create `lib/mediums/<your_medium_id>/<your_medium_id>_medium.dart`:
```dart
class MyCustomMedium extends MediumDefinition {
  const MyCustomMedium();

  @override
  String get id => 'my_custom_medium';

  @override
  String get name => 'Custom Hardware Deck';

  @override
  String get eraLabel => '1980s Hi-Fi';

  @override
  String get shortDescription => 'Short description of the hardware & visuals.';

  @override
  String get audioCharacterLabel => 'Warm analog saturation + room acoustics';

  @override
  MediumWave get wave => MediumWave.wave3;

  @override
  IconData get icon => Icons.speaker;

  @override
  Color get accentColor => const Color(0xFF4BB8FF);

  @override
  DspProfile get defaultDspProfile => DspPresets.myCustomMedium;

  @override
  Widget buildPortrait(BuildContext context, MediumStageContext stage) {
    // Portrait hardware UI using stage.playback, stage.meter, stage.tactile
  }

  @override
  Widget buildLandscape(BuildContext context, MediumStageContext stage) {
    // Widescreen landscape hardware UI
  }
}
```

### Step 4: Register in `MediumRegistry`
Add your medium instance to `MediumRegistry.all` in [lib/mediums/medium_registry.dart](lib/mediums/medium_registry.dart).

---

## Pre-PR Verification Checklist

Before opening a Pull Request, run:
```bash
flutter analyze
flutter test
```
Both commands must pass with **zero issues**.
