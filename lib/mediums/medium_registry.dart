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

  static const Map<String, String> heroCutoutAssets = {
    'y2k_player': 'assets/mediums/y2k_player/hero_mp3_cutout.png',
    'vinyl_player': 'assets/mediums/vinyl_player/hero_turntable_cutout.png',
    'cassette_player': 'assets/mediums/cassette_player/hero_walkman_cutout.png',
    'car_stereo': 'assets/mediums/car_stereo/chassis_pioneer_vfd.png',
    'radio_boombox': 'assets/mediums/radio_boombox/boombox_body_cutout.png',
    'crt_tv': 'assets/mediums/crt_tv/crt_chassis_cutout.png',
    'audio_amplifier': 'assets/mediums/audio_amplifier/hero_amp_cutout.png',
    'flat_screen_tv': 'assets/mediums/flat_screen_tv/hdtv_chassis_cutout.png',
    'music_tv': 'assets/mediums/music_tv/pvm_monitor_cutout.png',
    'karaoke_system': 'assets/mediums/karaoke_system/karaoke_mixer_cutout.png',
  };

  static String heroCutoutAsset(String id) {
    return heroCutoutAssets[id] ?? heroCutoutAssets[defaultMediumId]!;
  }

  static int indexOfId(String id) {
    final idx = all.indexWhere((m) => m.id == id);
    return idx < 0 ? 0 : idx;
  }

  static List<MediumDefinition> byWave(MediumWave wave) {
    return all.where((m) => m.wave == wave).toList(growable: false);
  }
}
