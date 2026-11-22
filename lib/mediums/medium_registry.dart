import 'package:mixtape/mediums/audio_amplifier/audio_amplifier_medium.dart';
import 'package:mixtape/mediums/car_stereo/car_stereo_medium.dart';
import 'package:mixtape/mediums/cassette_player/cassette_player_medium.dart';
import 'package:mixtape/mediums/crt_tv/crt_tv_medium.dart';
import 'package:mixtape/mediums/flat_screen_tv/flat_screen_tv_medium.dart';
import 'package:mixtape/mediums/karaoke_system/karaoke_system_medium.dart';
import 'package:mixtape/mediums/medium_contract.dart';
import 'package:mixtape/mediums/music_tv/music_tv_medium.dart';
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

    // Wave 3 — Entertainment Systems & Karaoke (Phase 6 — Full Real-Asset Hardware UIs)
    FlatScreenTvMedium(),
    MusicTvMedium(),
    KaraokeSystemMedium(),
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
