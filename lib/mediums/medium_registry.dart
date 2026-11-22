import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_stage_stub.dart';

/// Central registry for all 10 physical music mediums in Mixtape.
/// Every medium shares the same local library and 3-bus DSP engine while
/// owning its own Portrait/Landscape UI and sound character.
class MediumRegistry {
  const MediumRegistry._();

  static const String defaultMediumId = 'y2k_player';

  static const List<MediumDefinition> all = [
    // Wave 1 — Flagship Validation (Phase 4)
    BlueprintMediumDefinition(
      id: 'y2k_player',
      name: 'Y2K MP3 Player',
      eraLabel: '2002–2007',
      shortDescription:
          'Brushed pocket music player with click-wheel and dot-matrix LCD.',
      audioCharacterLabel: 'Portable DAC · Crisp early-2000s roll-off',
      wave: MediumWave.wave1,
      icon: Icons.smartphone,
      accentColor: Color(0xFF39A7FF),
      defaultDspProfile: DspPresets.y2kPlayer,
      portraitLayoutHint: 'Upright click-wheel & pocket LCD',
      landscapeLayoutHint: 'Docked wide spectrum & thumb wheel',
    ),
    BlueprintMediumDefinition(
      id: 'vinyl_player',
      name: 'Vinyl Turntable',
      eraLabel: 'Analog Hi-Fi',
      shortDescription:
          'Top-down wood-plinth turntable with spinning platter and tonearm.',
      audioCharacterLabel: 'Warm analog low-mid · Gentle crackle',
      wave: MediumWave.wave1,
      icon: Icons.album,
      accentColor: Color(0xFFE08A3C),
      defaultDspProfile: DspPresets.vinyl,
      portraitLayoutHint: 'Platter centerpiece & sleeve strip',
      landscapeLayoutHint: 'Full studio turntable deck & pitch fader',
    ),
    BlueprintMediumDefinition(
      id: 'cassette_player',
      name: 'Cassette Deck',
      eraLabel: '1980s–1990s',
      shortDescription:
          'Dual-reel magnetic tape window with chunky mechanical transport keys.',
      audioCharacterLabel: 'Tape saturation · Wow/flutter · Soft hiss',
      wave: MediumWave.wave1,
      icon: Icons.voicemail,
      accentColor: Color(0xFFF2B632),
      defaultDspProfile: DspPresets.cassette,
      portraitLayoutHint: 'Vertical Walkman window & piano keys',
      landscapeLayoutHint: 'Full-width tape window & counter deck',
    ),

    // Wave 2 — Console, Radio, CRT & Hi-Fi (Phase 5)
    BlueprintMediumDefinition(
      id: 'car_stereo',
      name: 'Car Stereo Deck',
      eraLabel: 'Late-90s JDM',
      shortDescription:
          'Illuminated VFD dashboard head unit with presets and rotary dial.',
      audioCharacterLabel: 'Car cabin acoustics · Punchy bassboost',
      wave: MediumWave.wave2,
      icon: Icons.directions_car_filled,
      accentColor: Color(0xFF28D8A3),
      defaultDspProfile: DspPresets.carStereo,
      portraitLayoutHint: 'Stacked center-console VFD & presets',
      landscapeLayoutHint: 'Wide double-DIN dashboard head unit',
    ),
    BlueprintMediumDefinition(
      id: 'radio_boombox',
      name: 'Radio / Boombox',
      eraLabel: 'AM / FM Tuner',
      shortDescription:
          'Dual-speaker silver boombox with illuminated tuning dial & static.',
      audioCharacterLabel: 'FM radio warmth / AM narrow bandpass',
      wave: MediumWave.wave2,
      icon: Icons.radio,
      accentColor: Color(0xFFE86452),
      defaultDspProfile: DspPresets.radioFm,
      portraitLayoutHint: 'Vertical FM/AM dial & speaker grille',
      landscapeLayoutHint: 'Wide dual-woofer silver boombox',
    ),
    BlueprintMediumDefinition(
      id: 'crt_tv',
      name: 'CRT Television',
      eraLabel: '1990s Bedroom',
      shortDescription:
          'Bulky curved-glass CRT set with scanlines, OSD stamp & retro visualizer.',
      audioCharacterLabel: 'Boxy CRT speaker · Focused mid-band',
      wave: MediumWave.wave2,
      icon: Icons.tv,
      accentColor: Color(0xFF6B8AFF),
      defaultDspProfile: DspPresets.crtTv,
      portraitLayoutHint: 'Desk CRT bezel + compact TV remote',
      landscapeLayoutHint: 'Full curved-glass CRT television frame',
    ),
    BlueprintMediumDefinition(
      id: 'audio_amplifier',
      name: 'Audio Amplifier',
      eraLabel: '1970s Silver Face',
      shortDescription:
          'Brushed aluminum & walnut amp with analog VU meters and EQ knobs.',
      audioCharacterLabel: 'Live rotary Bass / Mid / Treble + warmth',
      wave: MediumWave.wave2,
      icon: Icons.tune,
      accentColor: Color(0xFFD49A4A),
      defaultDspProfile: DspPresets.audioAmp,
      portraitLayoutHint: 'Dual VU bay over 2-row rotary knobs',
      landscapeLayoutHint: 'Wide walnut-trim faceplate & VU meters',
    ),

    // Wave 3 — Entertainment Systems & Karaoke (Phase 6)
    BlueprintMediumDefinition(
      id: 'flat_screen_tv',
      name: 'Flat-Screen TV',
      eraLabel: 'Late-2000s HD',
      shortDescription:
          'Glossy living-room widescreen panel with fluid ambient wave visuals.',
      audioCharacterLabel: 'Clean wide living-room stereo acoustics',
      wave: MediumWave.wave3,
      icon: Icons.desktop_windows,
      accentColor: Color(0xFF4BB8FF),
      defaultDspProfile: DspPresets.flatScreenTv,
      portraitLayoutHint: 'Widescreen preview + glossy TV remote',
      landscapeLayoutHint: 'Edge-to-edge living-room HD panel',
    ),
    BlueprintMediumDefinition(
      id: 'music_tv',
      name: 'Music TV Channel',
      eraLabel: 'Cable Broadcast',
      shortDescription:
          'MTV / MYX style broadcast HUD with animated lower-third track tickers.',
      audioCharacterLabel: 'Punchy TV broadcast EQ & gentle limiter',
      wave: MediumWave.wave3,
      icon: Icons.live_tv,
      accentColor: Color(0xFFFF5C8A),
      defaultDspProfile: DspPresets.musicTv,
      portraitLayoutHint: '16:9 broadcast feed + Up Next TV guide',
      landscapeLayoutHint: 'Full-screen cable music channel monitor',
    ),
    BlueprintMediumDefinition(
      id: 'karaoke_system',
      name: 'Karaoke System',
      eraLabel: 'Y2K Home Unit',
      shortDescription:
          'Tabletop karaoke deck with synced .lrc lyrics, echo & live key shift.',
      audioCharacterLabel: 'Adjustable echo reverb + real-time key shift',
      wave: MediumWave.wave3,
      icon: Icons.mic,
      accentColor: Color(0xFFA77BFF),
      defaultDspProfile: DspPresets.karaoke,
      portraitLayoutHint: 'Top lyrics CRT monitor + echo/key dials',
      landscapeLayoutHint: 'Widescreen lyrics monitor + side controls',
    ),
  ];

  static MediumDefinition byId(String id) {
    for (final m in all) {
      if (m.id == id) return m;
    }
    return all.first;
  }

  static List<MediumDefinition> byWave(MediumWave wave) {
    return all.where((m) => m.wave == wave).toList(growable: false);
  }
}
