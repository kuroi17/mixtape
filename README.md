# Mixtape — Multi-Medium Tactile Music Player & Real-Time Hardware DSP

> **Same local music library. Ten distinct physical hardware mediums. Real-time C++ audio DSP.**

**Mixtape** is an open-source, offline-first music player for **Android** and **Desktop (Windows / macOS / Linux)** built with Flutter and `flutter_soloud`. Instead of treating music playback as a flat list of rows, Mixtape lets you experience your local audio collection through **10 iconic physical hardware mediums**—each with its own authentic paper-layered photographic controls, dedicated **Portrait & Landscape** layouts, tactile mechanical SFX/haptics, and real-time 3-bus audio DSP character.

---

## Core Highlights

- **10 Authentic Hardware Mediums (Zero AI Slop):** Every medium is built from curated photographic hardware plates and transparent paper-layered cutouts (rotating platters, pivoting tonearms, spinning tape spools, 360° rotary machined knobs, VFD dot-matrix displays, and tactile remote decks).
- **Real-Time 3-Bus C++ DSP Engine (`flutter_soloud`):**
  - **Bus 1 (Music Stream):** Real-time biquad/parametric EQ, bassboost, echo/delay, freeverb room acoustics, limiter, and LFO pitch/key-shift modulation.
  - **Bus 2 (Ambient Hardware Texture Loop):** Optional continuous vinyl surface crackle, analog tape hiss, or AM/FM radio static mixed smoothly underneath playback.
  - **Bus 3 (Tactile Mechanical SFX):** Zero-latency mechanical deck switches, rotary wheel detents, and button clicks paired with hardware haptics.
  - **1-Tap Clean Bypass:** Prefer bit-clean audio while keeping the visual hardware medium? Toggle **Clean / DSP** at any time from the stage chrome bar.
- **Built-In Direct Audio & Cloud Link Downloader:** Paste a Google Drive, Dropbox, Internet Archive, or direct `.mp3` / `.flac` / `.wav` / `.ogg` / `.m4a` link in **Shared Library → URL / Cloud** to download tracks directly into your local library.
- **Spotify Playlist Metadata Bridge:** Paste a public Spotify playlist URL or tracklist in **Shared Library → Playlists → Spotify / Tracklist Match** to fuzzy-match against your local library and build the playlist automatically.
- **Desktop Keyboard Shortcuts & SQLite FFI:** Full keyboard transport and medium hotkeys (`Space`, `←/→`, `↑/↓`, `1–0`, `D`, `L`) plus `sqflite_common_ffi` desktop persistence.

---

## All 10 Physical Music Mediums

| # | Medium | Wave | Primary Hardware Interaction | Real-Time DSP Character |
|---|---|---|---|---|
| 1 | **Y2K MP3 Player** | Wave 1 | Tactile click-wheel & pixel LCD | Portable DAC crisp early-2000s response |
| 2 | **Vinyl Turntable** | Wave 1 | Pivoting tonearm, 33/45 RPM spinning platter | Warm analog low-mid boost + vinyl crackle |
| 3 | **Cassette Deck** | Wave 1 | Mechanical piano keys, dual spinning tape reels | Tape saturation EQ + wow/flutter LFO + tape hiss |
| 4 | **Car Stereo Deck** | Wave 2 | Glowing dot-matrix VFD, presets `1–6`, rotary volume | Car cabin acoustics + punchy `LOUD` bassboost |
| 5 | **Radio / Boombox** | Wave 2 | Sliding red tuning needle, `FM/AM` band switch | FM warm stereo compression / AM narrow bandpass + static |
| 6 | **CRT Television** | Wave 2 | Curved phosphor glass, scanlines, power beam collapse | Boxy bedroom CRT speaker mid-focused bandpass |
| 7 | **Audio Amplifier** | Wave 2 | Dual live analog VU meters + rotary Bass/Mid/Treble/Warmth | User-sculpted real-time Parametric EQ + Limiter |
| 8 | **Flat-Screen TV** | Wave 3 | 16:9 widescreen panel, ambient wall glow, remote wand | Clean wide living-room stereo acoustics |
| 9 | **Music TV Channel** | Wave 3 | SMPTE bars, `ON AIR` tally, lower-third strap, channel zap | Punchy cable broadcast EQ + gentle limiter |
| 10 | **Karaoke System** | Wave 3 | Synced `.lrc` `CD+G` monitor, rotary Echo/Mic knobs, Key `-3..+3` | Adjustable vocal echo reverb + real-time key pitch shift |

---

## Emulator Verification Gallery (`emu_screenshot/`)

| Wave 1 Flagship | Wave 2 Console & Hi-Fi | Wave 3 Broadcast & Karaoke |
|---|---|---|
| ![Cassette Portrait](emu_screenshot/phase4_cassette_portrait.png) | ![Car Stereo Landscape](emu_screenshot/phase5_car_stereo_landscape.png) | ![Flat-Screen TV Landscape](emu_screenshot/phase6_flat_tv_landscape.png) |
| ![Vinyl Landscape](emu_screenshot/phase4_vinyl_landscape.png) | ![Audio Amplifier Landscape](emu_screenshot/phase5_amp_landscape.png) | ![Music TV Landscape](emu_screenshot/phase6_music_tv_landscape.png) |
| ![Y2K Landscape](emu_screenshot/phase4_y2k_landscape.png) | ![Radio Boombox Landscape](emu_screenshot/phase5_boombox_landscape.png) | ![Karaoke Landscape](emu_screenshot/phase6_karaoke_landscape.png) |

---

## Desktop Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `Space` | Play / Pause |
| `←` / `→` | Previous / Next Track |
| `↑` / `↓` | Volume Up / Volume Down |
| `D` | Toggle Real-Time DSP / Clean Bypass |
| `L` | Open Shared Library & Queue Sheet |
| `1` – `9`, `0` | Quick-Switch directly to Mediums `1` through `10` |

---

## Getting Started & Building from Source

### Prerequisites
- Flutter SDK `^3.13.1`
- Android Studio / Android SDK (for Android APK/AAB builds) or Visual Studio / Xcode / Clang (for Desktop builds)

### Install & Run
```bash
flutter pub get

# Run on connected Android device or emulator
flutter run -d emulator-5554

# Run on Windows / macOS / Linux desktop
flutter run -d windows

# Run static analysis & unit tests
flutter analyze
flutter test
```

---

## Documentation & Governance

- [PRD.md](docs/PRD.md) — Product Requirements Document
- [IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md) — Phase 0 to Phase 10 Engineering Plan
- [ASSET_LICENSES.md](ASSET_LICENSES.md) — Provenance & Licenses for All Hardware Plates, Cutouts, SFX, and Demo Tracks
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md) — Offline-First Zero-Telemetry Privacy Policy
- [CONTRIBUTING.md](CONTRIBUTING.md) — Contributor Guide & *"How to Build a New Medium"*
- [LICENSE](LICENSE) — MIT License
