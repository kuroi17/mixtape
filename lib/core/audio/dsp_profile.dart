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
    this.eqBassGain = 1.0,
    this.eqMidGain = 1.0,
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

  // Biquad resonant filter (LP / HP / BP)
  final bool biquadEnabled;
  final BiquadMode biquadMode;
  final double biquadFrequencyHz;
  final double biquadResonance;
  final double biquadWet;

  // 3-band Parametric EQ (1.0 = flat, < 1.0 cut, > 1.0 boost; range 0.2..2.4)
  final bool eqEnabled;
  final double eqBassGain;
  final double eqMidGain;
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
  final double wowFlutterDepth; // e.g. 0.004 = ±0.4% pitch wobble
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
    double? eqBassGain,
    double? eqMidGain,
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
      eqBassGain: (eqBassGain ?? this.eqBassGain).clamp(0.2, 2.5),
      eqMidGain: (eqMidGain ?? this.eqMidGain).clamp(0.2, 2.5),
      eqTrebleGain: (eqTrebleGain ?? this.eqTrebleGain).clamp(0.2, 2.5),
      bassBoostEnabled: bassBoostEnabled ?? this.bassBoostEnabled,
      bassBoostAmount: (bassBoostAmount ?? this.bassBoostAmount).clamp(
        0.0,
        8.0,
      ),
      bassBoostWet: (bassBoostWet ?? this.bassBoostWet).clamp(0.0, 1.0),
      saturationEnabled: saturationEnabled ?? this.saturationEnabled,
      saturationAmount: (saturationAmount ?? this.saturationAmount).clamp(
        -0.9,
        0.9,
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

/// Curated real-time DSP presets mapped to Mixtape's hardware mediums.
class DspPresets {
  const DspPresets._();

  static const DspProfile clean = DspProfile(
    id: 'clean',
    name: 'Clean (Flat)',
    limiterEnabled: true,
  );

  static const DspProfile y2kPlayer = DspProfile(
    id: 'y2k_player',
    name: 'Y2K MP3 Player',
    lowCutHz: 120,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 12500,
    biquadResonance: 0.9,
    biquadWet: 0.85,
    eqEnabled: true,
    eqBassGain: 0.64,
    eqMidGain: 1.24,
    eqTrebleGain: 1.22,
    saturationEnabled: true,
    saturationAmount: 0.10,
    saturationWet: 0.20,
  );

  static const DspProfile vinyl = DspProfile(
    id: 'vinyl_player',
    name: 'Vinyl Turntable',
    lowCutHz: 55,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 5400,
    biquadResonance: 0.82,
    biquadWet: 0.94,
    eqEnabled: true,
    eqBassGain: 1.18,
    eqMidGain: 1.24,
    eqTrebleGain: 0.62,
    saturationEnabled: true,
    saturationAmount: 0.28,
    saturationWet: 0.48,
    ambientTexture: AmbientTextureId.vinylCrackle,
    ambientVolume: 0.34,
  );

  static const DspProfile cassette = DspProfile(
    id: 'cassette_player',
    name: 'Cassette Deck',
    lowCutHz: 68,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 3900,
    biquadResonance: 0.95,
    biquadWet: 0.96,
    eqEnabled: true,
    eqBassGain: 1.38,
    eqMidGain: 1.28,
    eqTrebleGain: 0.44,
    saturationEnabled: true,
    saturationAmount: 0.42,
    saturationWet: 0.62,
    wowFlutterDepth: 0.0055,
    wowFlutterPeriodMs: 680,
    ambientTexture: AmbientTextureId.tapeHiss,
    ambientVolume: 0.26,
  );

  static const DspProfile carStereo = DspProfile(
    id: 'car_stereo',
    name: 'Car Stereo',
    lowCutHz: 38,
    eqEnabled: true,
    eqBassGain: 1.78,
    eqMidGain: 0.72,
    eqTrebleGain: 1.48,
    bassBoostEnabled: true,
    bassBoostAmount: 5.2,
    bassBoostWet: 0.78,
    reverbEnabled: true,
    reverbRoomSize: 0.18,
    reverbDamp: 0.86,
    reverbWidth: 0.88,
    reverbWet: 0.20,
    echoEnabled: true,
    echoDelaySec: 0.028,
    echoDecay: 0.16,
    echoWet: 0.14,
  );

  static const DspProfile radioFm = DspProfile(
    id: 'radio_fm',
    name: 'FM Boombox',
    lowCutHz: 85,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 7200,
    biquadResonance: 1.12,
    biquadWet: 0.90,
    eqEnabled: true,
    eqBassGain: 1.42,
    eqMidGain: 1.36,
    eqTrebleGain: 0.72,
    bassBoostEnabled: true,
    bassBoostAmount: 2.2,
    bassBoostWet: 0.45,
    saturationEnabled: true,
    saturationAmount: 0.24,
    saturationWet: 0.36,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.08,
  );

  static const DspProfile radioAm = DspProfile(
    id: 'radio_am',
    name: 'AM Radio',
    lowCutHz: 380,
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1250,
    biquadResonance: 1.95,
    biquadWet: 0.98,
    eqEnabled: true,
    eqBassGain: 0.28,
    eqMidGain: 1.75,
    eqTrebleGain: 0.35,
    saturationEnabled: true,
    saturationAmount: 0.46,
    saturationWet: 0.58,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.28,
  );

  static const DspProfile crtTv = DspProfile(
    id: 'crt_tv',
    name: 'CRT Television',
    lowCutHz: 155,
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1450,
    biquadResonance: 1.35,
    biquadWet: 0.92,
    eqEnabled: true,
    eqBassGain: 0.45,
    eqMidGain: 1.62,
    eqTrebleGain: 0.52,
    saturationEnabled: true,
    saturationAmount: 0.22,
    saturationWet: 0.34,
    limiterEnabled: true,
    limiterThresholdDb: -10.0,
    limiterCeilingDb: -0.5,
  );

  static const DspProfile audioAmp = DspProfile(
    id: 'audio_amplifier',
    name: 'Hi-Fi Amplifier',
    lowCutHz: 0,
    eqEnabled: true,
    eqBassGain: 1.46,
    eqMidGain: 1.06,
    eqTrebleGain: 1.18,
    bassBoostEnabled: true,
    bassBoostAmount: 2.8,
    bassBoostWet: 0.55,
    saturationEnabled: true,
    saturationAmount: 0.24,
    saturationWet: 0.38,
    reverbEnabled: true,
    reverbRoomSize: 0.32,
    reverbDamp: 0.52,
    reverbWidth: 1.0,
    reverbWet: 0.12,
  );

  static const DspProfile flatScreenTv = DspProfile(
    id: 'flat_screen_tv',
    name: 'Flat-Screen TV',
    lowCutHz: 250,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 11200,
    biquadResonance: 0.85,
    biquadWet: 0.88,
    eqEnabled: true,
    eqBassGain: 0.46,
    eqMidGain: 1.32,
    eqTrebleGain: 1.38,
    reverbEnabled: true,
    reverbRoomSize: 0.52,
    reverbDamp: 0.54,
    reverbWidth: 0.98,
    reverbWet: 0.32,
    echoEnabled: true,
    echoDelaySec: 0.048,
    echoDecay: 0.24,
    echoWet: 0.20,
  );

  static const DspProfile musicTv = DspProfile(
    id: 'music_tv',
    name: 'Music TV Broadcast',
    lowCutHz: 65,
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 6200,
    biquadResonance: 0.9,
    biquadWet: 0.88,
    eqEnabled: true,
    eqBassGain: 1.34,
    eqMidGain: 1.18,
    eqTrebleGain: 0.82,
    saturationEnabled: true,
    saturationAmount: 0.26,
    saturationWet: 0.36,
    limiterEnabled: true,
    limiterThresholdDb: -12.0,
    limiterCeilingDb: -0.5,
  );

  static const DspProfile karaoke = DspProfile(
    id: 'karaoke_system',
    name: 'Karaoke Machine',
    lowCutHz: 75,
    eqEnabled: true,
    eqBassGain: 1.06,
    eqMidGain: 1.36,
    eqTrebleGain: 1.18,
    echoEnabled: true,
    echoDelaySec: 0.27,
    echoDecay: 0.48,
    echoWet: 0.46,
    reverbEnabled: true,
    reverbRoomSize: 0.72,
    reverbDamp: 0.36,
    reverbWidth: 0.95,
    reverbWet: 0.40,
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
