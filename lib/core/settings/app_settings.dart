import 'dart:async';

import 'package:mixtape/core/audio/audio_engine.dart';
import 'package:mixtape/core/audio/sfx_haptics_service.dart';
import 'package:mixtape/mediums/medium_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.activeMediumId = MediumRegistry.defaultMediumId,
    this.dspBypassEnabled = false,
    this.ambientMasterScale = 1.0,
    this.hapticsEnabled = true,
    this.sfxEnabled = true,
  });

  final String activeMediumId;
  final bool dspBypassEnabled;
  final double ambientMasterScale;
  final bool hapticsEnabled;
  final bool sfxEnabled;

  AppSettings copyWith({
    String? activeMediumId,
    bool? dspBypassEnabled,
    double? ambientMasterScale,
    bool? hapticsEnabled,
    bool? sfxEnabled,
  }) {
    return AppSettings(
      activeMediumId: activeMediumId ?? this.activeMediumId,
      dspBypassEnabled: dspBypassEnabled ?? this.dspBypassEnabled,
      ambientMasterScale: (ambientMasterScale ?? this.ambientMasterScale).clamp(
        0.0,
        1.5,
      ),
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
    );
  }
}

/// Persists global shell/audio preferences in [SharedPreferences] and keeps
/// [AudioEngine] and [SfxHapticsService] synchronized.
class AppSettingsController {
  AppSettingsController({
    required this.prefs,
    required this.audioEngine,
    required this.tactile,
  });

  static const _kActiveMediumId = 'mixtape_active_medium_v1';
  static const _kDspBypass = 'mixtape_dsp_bypass_v1';
  static const _kAmbientScale = 'mixtape_ambient_scale_v1';
  static const _kHaptics = 'mixtape_haptics_enabled_v1';
  static const _kSfx = 'mixtape_sfx_enabled_v1';

  final SharedPreferences prefs;
  final AudioEngine audioEngine;
  final SfxHapticsService tactile;

  AppSettings _state = const AppSettings();
  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();

  AppSettings get state => _state;
  Stream<AppSettings> get stream => _controller.stream;

  void init() {
    final savedMediumId =
        prefs.getString(_kActiveMediumId) ?? MediumRegistry.defaultMediumId;
    final medium = MediumRegistry.byId(savedMediumId);

    final loaded = AppSettings(
      activeMediumId: medium.id,
      dspBypassEnabled: prefs.getBool(_kDspBypass) ?? false,
      ambientMasterScale: prefs.getDouble(_kAmbientScale) ?? 1.0,
      hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      sfxEnabled: prefs.getBool(_kSfx) ?? true,
    );

    _state = loaded;
    tactile.hapticsEnabled = loaded.hapticsEnabled;
    tactile.sfxEnabled = loaded.sfxEnabled;
    audioEngine.setAmbientMasterScale(loaded.ambientMasterScale);
    audioEngine.setBypass(loaded.dspBypassEnabled);
    audioEngine.applyDspProfile(medium.defaultDspProfile);
    _emit(loaded);
  }

  /// Switches the active medium and seamlessly updates real-time Bus 1/Bus 2
  /// DSP without interrupting playback.
  Future<void> selectMedium(String mediumId) async {
    final medium = MediumRegistry.byId(mediumId);
    audioEngine.applyDspProfile(medium.defaultDspProfile);
    final next = _state.copyWith(activeMediumId: medium.id);
    _emit(next);
    await prefs.setString(_kActiveMediumId, medium.id);
  }

  Future<void> setDspBypass(bool enabled) async {
    audioEngine.setBypass(enabled);
    final next = _state.copyWith(dspBypassEnabled: enabled);
    _emit(next);
    await prefs.setBool(_kDspBypass, enabled);
  }

  Future<void> setAmbientMasterScale(double scale) async {
    final clamped = scale.clamp(0.0, 1.5);
    audioEngine.setAmbientMasterScale(clamped);
    final next = _state.copyWith(ambientMasterScale: clamped);
    _emit(next);
    await prefs.setDouble(_kAmbientScale, clamped);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    tactile.hapticsEnabled = enabled;
    final next = _state.copyWith(hapticsEnabled: enabled);
    _emit(next);
    await prefs.setBool(_kHaptics, enabled);
  }

  Future<void> setSfxEnabled(bool enabled) async {
    tactile.sfxEnabled = enabled;
    final next = _state.copyWith(sfxEnabled: enabled);
    _emit(next);
    await prefs.setBool(_kSfx, enabled);
  }

  void _emit(AppSettings next) {
    _state = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}
