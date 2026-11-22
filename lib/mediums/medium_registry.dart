import 'package:flutter/material.dart';
import 'package:mixtape/core/audio/dsp_profile.dart';
import 'package:mixtape/mediums/audio_amplifier/audio_amplifier_medium.dart';
import 'package:mixtape/mediums/car_stereo/car_stereo_medium.dart';
import 'package:mixtape/mediums/cassette_player/cassette_player_medium.dart';
import 'package:mixtape/mediums/crt_tv/crt_tv_medium.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/medium_stage_stub.dart';
import 'package:mixtape/mediums/radio_boombox/radio_boombox_medium.dart';
import 'package:mixtape/mediums/vinyl_player/vinyl_player_medium.dart';
import 'package:mixtape/mediums/y2k_player/y2k_player_medium.dart';

/// Central registry for all 10 physical music mediums in Mixtape.
/// Every medium shares the same local library and 3-bus DSP engine while
/// owning its own Portrait/Landscape UI and sound character.
class MediumRegistry {
  const MediumRegistry._();

  static const String defaultMediumId = 'y2k_player';

  static const List<MediumDefinition> all = [
    // Wave 1 — Flagship Validation (Phase 4 — Full Real-Asset Hardware UIs)
    Y2kPlayerMedium(),
    VinylPlayerMedium(),
    CassettePlayerMedium(),

    // Wave 2 — Console, Radio, CRT & Hi-Fi (Phase 5 — Full Real-Asset Hardware UIs)
    CarStereoMedium(),
    RadioBoomboxMedium(),
    CrtTvMedium(),
    AudioAmplifierMedium(),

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
