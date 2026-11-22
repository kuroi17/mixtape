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
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 14500,
    biquadResonance: 0.9,
    biquadWet: 0.55,
    eqEnabled: true,
    eqBassGain: 0.95,
    eqMidGain: 1.12,
    eqTrebleGain: 1.08,
  );

  static const DspProfile vinyl = DspProfile(
    id: 'vinyl_player',
    name: 'Vinyl Turntable',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 11500,
    biquadResonance: 0.75,
    biquadWet: 0.85,
    eqEnabled: true,
    eqBassGain: 1.24,
    eqMidGain: 1.08,
    eqTrebleGain: 0.84,
    saturationEnabled: true,
    saturationAmount: 0.16,
    saturationWet: 0.35,
    ambientTexture: AmbientTextureId.vinylCrackle,
    ambientVolume: 0.24,
  );

  static const DspProfile cassette = DspProfile(
    id: 'cassette_player',
    name: 'Cassette Deck',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 7800,
    biquadResonance: 0.85,
    biquadWet: 0.9,
    eqEnabled: true,
    eqBassGain: 1.15,
    eqMidGain: 1.18,
    eqTrebleGain: 0.72,
    saturationEnabled: true,
    saturationAmount: 0.24,
    saturationWet: 0.45,
    wowFlutterDepth: 0.0038,
    wowFlutterPeriodMs: 680,
    ambientTexture: AmbientTextureId.tapeHiss,
    ambientVolume: 0.18,
  );

  static const DspProfile carStereo = DspProfile(
    id: 'car_stereo',
    name: 'Car Stereo',
    eqEnabled: true,
    eqBassGain: 1.32,
    eqMidGain: 0.92,
    eqTrebleGain: 1.12,
    bassBoostEnabled: true,
    bassBoostAmount: 2.2,
    bassBoostWet: 0.55,
    reverbEnabled: true,
    reverbRoomSize: 0.24,
    reverbDamp: 0.78,
    reverbWidth: 0.85,
    reverbWet: 0.16,
  );

  static const DspProfile radioFm = DspProfile(
    id: 'radio_fm',
    name: 'FM Boombox',
    biquadEnabled: true,
    biquadMode: BiquadMode.lowPass,
    biquadFrequencyHz: 9500,
    biquadResonance: 0.9,
    biquadWet: 0.8,
    eqEnabled: true,
    eqBassGain: 1.08,
    eqMidGain: 1.22,
    eqTrebleGain: 0.88,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.07,
  );

  static const DspProfile radioAm = DspProfile(
    id: 'radio_am',
    name: 'AM Radio',
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1450,
    biquadResonance: 1.4,
    biquadWet: 0.95,
    saturationEnabled: true,
    saturationAmount: 0.28,
    saturationWet: 0.4,
    ambientTexture: AmbientTextureId.radioStatic,
    ambientVolume: 0.2,
  );

  static const DspProfile crtTv = DspProfile(
    id: 'crt_tv',
    name: 'CRT Television',
    biquadEnabled: true,
    biquadMode: BiquadMode.bandPass,
    biquadFrequencyHz: 1850,
    biquadResonance: 0.95,
    biquadWet: 0.82,
    eqEnabled: true,
    eqBassGain: 0.65,
    eqMidGain: 1.28,
    eqTrebleGain: 0.78,
  );

  static const DspProfile audioAmp = DspProfile(
    id: 'audio_amplifier',
    name: 'Hi-Fi Amplifier',
    eqEnabled: true,
    eqBassGain: 1.1,
    eqMidGain: 1.0,
    eqTrebleGain: 1.08,
    saturationEnabled: true,
    saturationAmount: 0.08,
    saturationWet: 0.2,
  );

  static const DspProfile flatScreenTv = DspProfile(
    id: 'flat_screen_tv',
    name: 'Flat-Screen TV',
    eqEnabled: true,
    eqBassGain: 0.94,
    eqMidGain: 1.05,
    eqTrebleGain: 1.08,
    reverbEnabled: true,
    reverbRoomSize: 0.36,
    reverbDamp: 0.65,
    reverbWidth: 0.95,
    reverbWet: 0.14,
  );

  static const DspProfile musicTv = DspProfile(
    id: 'music_tv',
    name: 'Music TV Broadcast',
    eqEnabled: true,
    eqBassGain: 1.16,
    eqMidGain: 1.12,
    eqTrebleGain: 1.14,
    limiterEnabled: true,
    limiterThresholdDb: -5.0,
    limiterCeilingDb: -0.6,
  );

  static const DspProfile karaoke = DspProfile(
    id: 'karaoke_system',
    name: 'Karaoke Machine',
    eqEnabled: true,
    eqBassGain: 1.05,
    eqMidGain: 1.14,
    eqTrebleGain: 1.05,
    echoEnabled: true,
    echoDelaySec: 0.24,
    echoDecay: 0.32,
    echoWet: 0.22,
    reverbEnabled: true,
    reverbRoomSize: 0.52,
    reverbDamp: 0.45,
    reverbWidth: 0.9,
    reverbWet: 0.24,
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
