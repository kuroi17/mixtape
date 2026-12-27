enum BiquadMode {
  lowPass(0.0),
  highPass(1.0),
  bandPass(2.0);

  const BiquadMode(this.soloudValue);
  final double soloudValue;
}

enum AmbientTextureId {
  none,
  vinylCrackle,
  tapeHiss,
  radioStatic;

  String? get assetPath => switch (this) {
    AmbientTextureId.none => null,
    AmbientTextureId.vinylCrackle => 'assets/textures/vinyl_crackle.ogg',
    AmbientTextureId.tapeHiss => 'assets/textures/tape_hiss.ogg',
    AmbientTextureId.radioStatic => 'assets/textures/radio_static.ogg',
  };
}

/// Immutable real-time DSP configuration applied to Bus 1 (Music) and Bus 2 (Texture).
class DspProfile {
  const DspProfile({
    required this.id,
    required this.name,
    this.lowCutHz = 0.0,
    this.biquadEnabled = false,
    this.biquadMode = BiquadMode.lowPass,
    this.biquadFrequencyHz = 12000.0,
    this.biquadResonance = 0.7,
    this.biquadWet = 1.0,
    this.eqEnabled = false,
    this.eqSubGain = 1.0,
    this.eqBassGain = 1.0,
    this.eqLowMidGain = 1.0,
    this.eqMidGain = 1.0,
    this.eqPresenceGain = 1.0,
    this.eqTrebleGain = 1.0,
    this.bassBoostEnabled = false,
    this.bassBoostAmount = 0.0,
    this.bassBoostWet = 0.0,
    this.saturationEnabled = false,
    this.saturationAmount = 0.0,
    this.saturationWet = 0.0,
    this.reverbEnabled = false,
    this.reverbRoomSize = 0.35,
    this.reverbDamp = 0.5,
    this.reverbWidth = 0.8,
    this.reverbWet = 0.0,
    this.echoEnabled = false,
    this.echoDelaySec = 0.22,
    this.echoDecay = 0.35,
    this.echoWet = 0.0,
    this.pitchShiftSemitones = 0.0,
    this.wowFlutterDepth = 0.0,
    this.wowFlutterPeriodMs = 700,
    this.limiterEnabled = true,
    this.limiterThresholdDb = -2.0,
    this.limiterCeilingDb = -0.5,
    this.ambientTexture = AmbientTextureId.none,
    this.ambientVolume = 0.0,
  });

  final String id;
  final String name;

  // Dedicated speaker cabinet low-frequency roll-off (Hz; <=25 = full range)
  final double lowCutHz;

  // Biquad resonant filter (LP / HP / BP) — keep wet=1.0 for zero dry bleed!
  final bool biquadEnabled;
  final BiquadMode biquadMode;
  final double biquadFrequencyHz;
  final double biquadResonance;
  final double biquadWet;

  // 6-band Sculpted Speaker Parametric EQ (linear gain 0.05..3.2; 1.0 = flat)
  // Center frequencies: 55Hz, 150Hz, 420Hz, 1.2kHz, 3.2kHz, 8.5kHz (Q=0.58)
  final bool eqEnabled;
  final double eqSubGain;
  final double eqBassGain;
  final double eqLowMidGain;
  final double eqMidGain;
  final double eqPresenceGain;
  final double eqTrebleGain;

  // Bass boost (amount 0..10)
  final bool bassBoostEnabled;
  final double bassBoostAmount;
  final double bassBoostWet;

  // WaveShaper warm analog/tape saturation (amount -1..1)
  final bool saturationEnabled;
  final double saturationAmount;
  final double saturationWet;

  // Freeverb room/cabin acoustics (wet 0..1)
  final bool reverbEnabled;
  final double reverbRoomSize;
  final double reverbDamp;
  final double reverbWidth;
  final double reverbWet;

  // Echo (Karaoke / slapback)
  final bool echoEnabled;
  final double echoDelaySec;
  final double echoDecay;
  final double echoWet;

  // Pitch shift (Karaoke key change -6..+6 semitones) + Cassette wow & flutter
  final double pitchShiftSemitones;
  final double wowFlutterDepth;
  final int wowFlutterPeriodMs;

  // Output protection limiter
  final bool limiterEnabled;
  final double limiterThresholdDb;
  final double limiterCeilingDb;

  // Bus 2 ambient hardware texture loop
  final AmbientTextureId ambientTexture;
  final double ambientVolume;

  bool get needsPitchFilter =>
      pitchShiftSemitones.abs() > 0.01 || wowFlutterDepth > 0.0001;

  DspProfile copyWith({
    String? id,
    String? name,
    double? lowCutHz,
    bool? biquadEnabled,
    BiquadMode? biquadMode,
    double? biquadFrequencyHz,
    double? biquadResonance,
    double? biquadWet,
    bool? eqEnabled,
    double? eqSubGain,
    double? eqBassGain,
    double? eqLowMidGain,
    double? eqMidGain,
    double? eqPresenceGain,
    double? eqTrebleGain,
    bool? bassBoostEnabled,
    double? bassBoostAmount,
    double? bassBoostWet,
    bool? saturationEnabled,
    double? saturationAmount,
    double? saturationWet,
    bool? reverbEnabled,
    double? reverbRoomSize,
    double? reverbDamp,
    double? reverbWidth,
    double? reverbWet,
    bool? echoEnabled,
    double? echoDelaySec,
    double? echoDecay,
    double? echoWet,
    double? pitchShiftSemitones,
    double? wowFlutterDepth,
    int? wowFlutterPeriodMs,
    bool? limiterEnabled,
    double? limiterThresholdDb,
    double? limiterCeilingDb,
    AmbientTextureId? ambientTexture,
    double? ambientVolume,
  }) {
    return DspProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      lowCutHz: (lowCutHz ?? this.lowCutHz).clamp(0.0, 600.0),
      biquadEnabled: biquadEnabled ?? this.biquadEnabled,
      biquadMode: biquadMode ?? this.biquadMode,
      biquadFrequencyHz: (biquadFrequencyHz ?? this.biquadFrequencyHz).clamp(
        40.0,
        16000.0,
      ),
      biquadResonance: (biquadResonance ?? this.biquadResonance).clamp(
        0.1,
        12.0,
      ),
      biquadWet: (biquadWet ?? this.biquadWet).clamp(0.0, 1.0),
      eqEnabled: eqEnabled ?? this.eqEnabled,
      eqSubGain: (eqSubGain ?? this.eqSubGain).clamp(0.04, 3.2),
      eqBassGain: (eqBassGain ?? this.eqBassGain).clamp(0.04, 3.2),
      eqLowMidGain: (eqLowMidGain ?? this.eqLowMidGain).clamp(0.04, 3.2),
      eqMidGain: (eqMidGain ?? this.eqMidGain).clamp(0.04, 3.2),
      eqPresenceGain: (eqPresenceGain ?? this.eqPresenceGain).clamp(0.04, 3.2),
      eqTrebleGain: (eqTrebleGain ?? this.eqTrebleGain).clamp(0.04, 3.2),
      bassBoostEnabled: bassBoostEnabled ?? this.bassBoostEnabled,
      bassBoostAmount: (bassBoostAmount ?? this.bassBoostAmount).clamp(
        0.0,
        10.0,
      ),
      bassBoostWet: (bassBoostWet ?? this.bassBoostWet).clamp(0.0, 1.0),
      saturationEnabled: saturationEnabled ?? this.saturationEnabled,
      saturationAmount: (saturationAmount ?? this.saturationAmount).clamp(
        -0.95,
        0.95,
      ),
      saturationWet: (saturationWet ?? this.saturationWet).clamp(0.0, 1.0),
      reverbEnabled: reverbEnabled ?? this.reverbEnabled,
      reverbRoomSize: (reverbRoomSize ?? this.reverbRoomSize).clamp(0.0, 1.0),
      reverbDamp: (reverbDamp ?? this.reverbDamp).clamp(0.0, 1.0),
      reverbWidth: (reverbWidth ?? this.reverbWidth).clamp(0.0, 1.0),
      reverbWet: (reverbWet ?? this.reverbWet).clamp(0.0, 1.0),
      echoEnabled: echoEnabled ?? this.echoEnabled,
      echoDelaySec: (echoDelaySec ?? this.echoDelaySec).clamp(0.02, 1.5),
      echoDecay: (echoDecay ?? this.echoDecay).clamp(0.05, 0.85),
      echoWet: (echoWet ?? this.echoWet).clamp(0.0, 1.0),
      pitchShiftSemitones: (pitchShiftSemitones ?? this.pitchShiftSemitones)
          .clamp(-6.0, 6.0),
      wowFlutterDepth: (wowFlutterDepth ?? this.wowFlutterDepth).clamp(
        0.0,
        0.02,
      ),
      wowFlutterPeriodMs: (wowFlutterPeriodMs ?? this.wowFlutterPeriodMs).clamp(
        200,
        3000,
      ),
      limiterEnabled: limiterEnabled ?? this.limiterEnabled,
      limiterThresholdDb: (limiterThresholdDb ?? this.limiterThresholdDb).clamp(
        -24.0,
        0.0,
      ),
      limiterCeilingDb: (limiterCeilingDb ?? this.limiterCeilingDb).clamp(
        -12.0,
        0.0,
      ),
      ambientTexture: ambientTexture ?? this.ambientTexture,
      ambientVolume: (ambientVolume ?? this.ambientVolume).clamp(0.0, 1.0),
    );
  }
}

/// Curated, unmistakably distinct real-time DSP presets calibrated for both
/// Android (`flutter_soloud` 6-band EQ + 100% wet Biquad) and Web Audio API.
class DspPresets {
  const DspPresets._();

  static const DspProfile clean = DspProfile(
    id: 'clean',
    name: 'Original (Flat)',
    limiterEnabled: true,
  );

  /// 1. Y2K MP3 Player (2004 open-back iPod earbuds):
  /// Steep open-back sub-bass drop + intimate 2–6kHz crisp clarity + 11.5kHz MP3 roll-off.
  static const DspProfile y2kPlayer = DspProfile(
    id: 'y2k_player',
    name: 'Y2K MP3 Earbuds',
    lowCutHz: 145,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 11200,
    biquadResonance: 0.95,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.16,
    eqBassGain: 0.52,
    eqLowMidGain: 0.96,
    eqMidGain: 1.38,
    eqPresenceGain: 1.85,
    eqTrebleGain: 1.52,
    saturationEnabled: true,
    saturationAmount: 0.14,
    saturationWet: 0.24,
  );

  /// 2. Vinyl Turntable:
  /// Warm thick lower-mid bloom + silky 4.6kHz cartridge ceiling + organic crackle & pops.
  static const DspProfile vinyl = DspProfile(
    id: 'vinyl_player',
    name: 'Vinyl Turntable',
    lowCutHz: 55,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 4600,
    biquadResonance: 0.85,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.78,
    eqBassGain: 1.58,
    eqLowMidGain: 1.52,
    eqMidGain: 1.18,
    eqPresenceGain: 0.52,
    eqTrebleGain: 0.18,
    saturationEnabled: true,
    saturationAmount: 0.36,
    saturationWet: 0.58,
    ambientTexture: AmbientTextureId.vinylCrackle,
    ambientVolume: 0.42,
  );

  /// 3. Cassette Deck (Type I Ferric):
  /// Pillowy 150-450Hz warmth + dark 3.0kHz ferric ceiling + tape drive + pitch wobble + hiss.
  static const DspProfile cassette = DspProfile(
    id: 'cassette_player',
    name: 'Cassette Deck',
    lowCutHz: 70,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 3000,
    biquadResonance: 1.05,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.65,
    eqBassGain: 1.72,
    eqLowMidGain: 1.62,
    eqMidGain: 1.24,
    eqPresenceGain: 0.32,
    eqTrebleGain: 0.08,
    saturationEnabled: true,
    saturationAmount: 0.54,
    saturationWet: 0.72,
    wowFlutterDepth: 0.0085,
    wowFlutterPeriodMs: 620,
    ambientTexture: AmbientTextureId.tapeHiss,
    ambientVolume: 0.34,
  );

  /// 4. Car Stereo (Late-90s Door Woofers + Dash Tweeters + Closed Cabin):
  /// Heavy sub/mid-bass punch + deeply scooped lower-mids + bright tweeters + tight cabin bounce.
  static const DspProfile carStereo = DspProfile(
    id: 'car_stereo',
    name: 'Car Stereo',
    lowCutHz: 38,
    eqEnabled: true,
    eqSubGain: 2.35,
    eqBassGain: 2.05,
    eqLowMidGain: 0.48,
    eqMidGain: 0.72,
    eqPresenceGain: 1.38,
    eqTrebleGain: 1.95,
    bassBoostEnabled: true,
    bassBoostAmount: 6.5,
    bassBoostWet: 0.85,
    reverbEnabled: true,
    reverbRoomSize: 0.22,
    reverbDamp: 0.86,
    reverbWidth: 0.88,
    reverbWet: 0.26,
    echoEnabled: true,
    echoDelaySec: 0.026,
    echoDecay: 0.18,
    echoWet: 0.16,
  );

  /// 5a. FM Boombox (1980s Twin-Woofer Portable):
  /// Punchy upper-bass thump + forward papery 1.2kHz mid + 5.6kHz FM roll-off + light static.
  static const DspProfile radioFm = DspProfile(
    id: 'radio_fm',
    name: 'FM Boombox',
    lowCutHz: 90,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 5600,
    biquadResonance: 1.22,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.35,
    eqBassGain: 1.88,
    eqLowMidGain: 1.48,
    eqMidGain: 1.62,
    eqPresenceGain: 0.82,
    eqTrebleGain: 0.26,
    bassBoostEnabled: true,
    bassBoostAmount: 2.8,
    bassBoostWet: 0.55,
    saturationEnabled: true,
    saturationAmount: 0.30,
    saturationWet: 0.44,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.12,
  );

  /// 5b. AM Radio:
  /// Extreme narrowband 1.15kHz tube bandpass + heavy crunch + strong carrier static.
  static const DspProfile radioAm = DspProfile(
    id: 'radio_am',
    name: 'AM Radio',
    lowCutHz: 400,
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1150,
    biquadResonance: 2.2,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.05,
    eqBassGain: 0.12,
    eqLowMidGain: 0.65,
    eqMidGain: 2.45,
    eqPresenceGain: 0.45,
    eqTrebleGain: 0.06,
    saturationEnabled: true,
    saturationAmount: 0.58,
    saturationWet: 0.68,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.36,
  );

  /// 6. CRT Television (1990s Hollow Plastic Box):
  /// Unmistakable hollow 1.35kHz cabinet bandpass + nasal 420-1.5kHz resonance + heavy AGC limiter.
  static const DspProfile crtTv = DspProfile(
    id: 'crt_tv',
    name: 'CRT Television',
    lowCutHz: 175,
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1350,
    biquadResonance: 1.40,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.06,
    eqBassGain: 0.36,
    eqLowMidGain: 1.72,
    eqMidGain: 2.15,
    eqPresenceGain: 0.72,
    eqTrebleGain: 0.14,
    saturationEnabled: true,
    saturationAmount: 0.28,
    saturationWet: 0.42,
    limiterEnabled: true,
    limiterThresholdDb: -13.0,
    limiterCeilingDb: -0.5,
  );

  /// 7. Hi-Fi Amplifier (1970s Silver Face Class-AB):
  /// Deep authoritative full-range bass + airy shimmering treble + warm harmonic glow.
  static const DspProfile audioAmp = DspProfile(
    id: 'audio_amplifier',
    name: 'Hi-Fi Amplifier',
    lowCutHz: 0,
    eqEnabled: true,
    eqSubGain: 1.78,
    eqBassGain: 1.54,
    eqLowMidGain: 1.14,
    eqMidGain: 0.98,
    eqPresenceGain: 1.24,
    eqTrebleGain: 1.55,
    bassBoostEnabled: true,
    bassBoostAmount: 3.4,
    bassBoostWet: 0.62,
    saturationEnabled: true,
    saturationAmount: 0.28,
    saturationWet: 0.42,
    reverbEnabled: true,
    reverbRoomSize: 0.34,
    reverbDamp: 0.48,
    reverbWidth: 1.0,
    reverbWet: 0.15,
  );

  /// 8. Flat-Screen HDTV (2008 Thin Down-Firing Speakers):
  /// Zero bass below 310Hz + bright tinny 3.2kHz presence + hollow living-room rear-wall reflection.
  static const DspProfile flatScreenTv = DspProfile(
    id: 'flat_screen_tv',
    name: 'Flat-Screen TV',
    lowCutHz: 310,
    biquadEnabled: true,
    biquadMode: BiquadMode.highPass,
    biquadFrequencyHz: 310,
    biquadResonance: 0.95,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.05,
    eqBassGain: 0.14,
    eqLowMidGain: 0.72,
    eqMidGain: 1.55,
    eqPresenceGain: 2.05,
    eqTrebleGain: 1.32,
    reverbEnabled: true,
    reverbRoomSize: 0.56,
    reverbDamp: 0.52,
    reverbWidth: 0.98,
    reverbWet: 0.38,
    echoEnabled: true,
    echoDelaySec: 0.052,
    echoDecay: 0.26,
    echoWet: 0.24,
  );

  /// 9. Music TV Broadcast (90s Cable / VHS Feed):
  /// Slammed broadcast limiter + brickwall 5.0kHz analog TV audio ceiling + warm punchy mid-bass.
  static const DspProfile musicTv = DspProfile(
    id: 'music_tv',
    name: 'Music TV Broadcast',
    lowCutHz: 75,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 5000,
    biquadResonance: 1.0,
    biquadWet: 1.0,
    eqEnabled: true,
    eqSubGain: 0.75,
    eqBassGain: 1.62,
    eqLowMidGain: 1.28,
    eqMidGain: 1.44,
    eqPresenceGain: 0.85,
    eqTrebleGain: 0.16,
    saturationEnabled: true,
    saturationAmount: 0.34,
    saturationWet: 0.46,
    limiterEnabled: true,
    limiterThresholdDb: -14.0,
    limiterCeilingDb: -0.5,
  );

  /// 10. Karaoke System (KTV Echo Chamber):
  /// Forward sing-along vocal band + unmistakable rhythmic 280ms KTV echo + big hall reverb.
  static const DspProfile karaoke = DspProfile(
    id: 'karaoke_system',
    name: 'Karaoke Machine',
    lowCutHz: 80,
    eqEnabled: true,
    eqSubGain: 0.88,
    eqBassGain: 1.12,
    eqLowMidGain: 1.05,
    eqMidGain: 1.68,
    eqPresenceGain: 1.58,
    eqTrebleGain: 1.18,
    echoEnabled: true,
    echoDelaySec: 0.28,
    echoDecay: 0.54,
    echoWet: 0.58,
    reverbEnabled: true,
    reverbRoomSize: 0.78,
    reverbDamp: 0.32,
    reverbWidth: 0.96,
    reverbWet: 0.48,
  );

  static const List<DspProfile> all = [
    clean,
    y2kPlayer,
    vinyl,
    cassette,
    carStereo,
    radioFm,
    radioAm,
    crtTv,
    audioAmp,
    flatScreenTv,
    musicTv,
    karaoke,
  ];
}

/// Reactive DSP runtime state combining the active preset, global bypass, and
/// ambient texture gain scaling.
class DspState {
  const DspState({
    required this.profile,
    this.bypassEnabled = false,
    this.ambientMasterScale = 1.0,
  });

  final DspProfile profile;
  final bool bypassEnabled;
  final double ambientMasterScale;

  DspProfile get effectiveProfile => bypassEnabled ? DspPresets.clean : profile;

  double get effectiveAmbientVolume => bypassEnabled
      ? 0.0
      : (profile.ambientVolume * ambientMasterScale).clamp(0.0, 1.0);

  DspState copyWith({
    DspProfile? profile,
    bool? bypassEnabled,
    double? ambientMasterScale,
  }) {
    return DspState(
      profile: profile ?? this.profile,
      bypassEnabled: bypassEnabled ?? this.bypassEnabled,
      ambientMasterScale: (ambientMasterScale ?? this.ambientMasterScale).clamp(
        0.0,
        1.5,
      ),
    );
  }
}
