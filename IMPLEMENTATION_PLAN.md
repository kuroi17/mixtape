# Mixtape — Master Implementation Plan

**Product:** Nostalgic Multi-Medium Local Music Player  
**Core Identity:** One shared local music library. Multiple authentic physical music mediums—each with its own hardware-inspired UI (Portrait & Landscape), tactile interactions, haptics, and real-time DSP sound character.  
**Stack:** Flutter (Dart) + `flutter_soloud` (C++ SoLoud DSP engine) + `audio_service` / `audio_session`  
**Platform Strategy:** Android-first → Google Play Store launch → GitHub Open Source → Desktop (Windows / macOS / Linux)  
**Source Documents:** [core philosophy.md](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/core%20philosophy.md) · [PRD.md](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/PRD.md) · [design inspiration](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration)

---

## 1. Locked Product & Engineering Decisions

Every phase below MUST strictly enforce these agreed rules:

1. **Android-First, Desktop-Ready:** Build and optimize for Android first, keeping audio DSP, library storage, and medium modules cleanly abstracted so Windows/macOS/Linux desktop support plugs in later without rewriting core logic.
2. **Engine First, Mediums in Waves:** Never rush visuals before playback, library, and real-time DSP are rock-solid. All **10 mediums** stay in scope (nothing dropped), delivered cleanly across 3 structured waves.
3. **Both Portrait & Landscape for Every Medium:** Users choose a medium first, and **every medium must have two intentional layouts** (Portrait and Landscape)—never a squished single layout and never forced orientation lock.
4. **Real-Time Audio DSP Always Maintained:** Switching mediums changes real-time audio character without interrupting playback, and effects continue working when the screen is locked/backgrounded. Always include a **Clean / Bypass** toggle and never destructively modify user files.
5. **Dual Visual Language (Intentional Split):**
   - **App Shell (Hub, Library, Playlists, Medium Picker, Settings):** Y2K Skeuomorphic / Frutiger Aero (inspired by [Screenshot 2026-11-22 144154.png](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/Screenshot%202026-11-22%20144154.png)—silver metallic surfaces, glossy pills, crisp legibility).
   - **Medium Stages:** Authentic to each physical device's real materials (wood/metal/glass photorealistic plates for analog gear; crisp skeuomorphic casings + pixel/dot-matrix/VFD displays for early digital gear).
6. **Real Assets Only (Zero AI-Generated Hardware):** Use only original photography, CC0/public-domain edited hardware plates, custom vector/raster craft, or hand-modeled renders. **Strip/replace all third-party brand trademarks** (`SONY`, `KENWOOD`, `ALPINE`, `Apple`, `Haier`, etc.) with original retro branding or clean unbranded faceplates. Track every asset license in `ASSET_LICENSES.md`.
7. **Tactile UX (Haptics + Mechanical SFX):** Hardware interactions (button presses, cassette clunks, vinyl needle drops, knob detents, click-wheel ticks) trigger calibrated Android haptics and low-latency dry mechanical SFX (toggleable in Settings).
8. **Zero Accounts, Zero Ads, Zero Subscriptions, Local-First:** Fully offline core. No backend server, no login walls, no telemetry/tracking.
9. **Play Store & Legal Compliance (Onboarding & Spotify Boundary):**
   - **Onboarding:** Auto-scan local Android audio + manual folder/file import + **2–3 bundled CC0 demo tracks** so zero-file users can immediately experience the mediums on first launch.
   - **No Unauthorized Downloading / Stream Ripping:** Do NOT build Spotify/YouTube audio rippers into the app (prevents Google Play rejection/ban and GitHub DMCA takedowns). Optional post-core Spotify integration is strictly **metadata playlist import → local file matching**.
10. **Anti-Overengineering Guardrail:** No custom plugin marketplace, no cloud sync, no social feed, no heavy live 3D game engine (use lightweight layered plates + 60fps Flutter `CustomPainter`/animations), no unnecessary codegen bloat.

---

## 2. Architecture & Tech Stack Blueprint

### 2.1 Chosen Flutter Stack (Verified Packages)
| Concern | Package / Approach | Why |
|---|---|---|
| **UI & Rendering** | Flutter (Material/Cupertino base + custom Y2K shell + `CustomPainter` / Fragment Shaders) | 60fps custom skeuomorphic UI, single codebase for Android → Desktop. |
| **Audio + Real-Time DSP + FFT** | `flutter_soloud` (C++ SoLoud engine) | Native Android (AAudio) & Desktop support; real-time filters (Biquad LP/HP/BP, Parametric EQ, Bassboost, Reverb, Echo, Flanger, Pitch Shift, Limiter, LFO); multi-bus mixing; live FFT/waveform data; supports MP3, FLAC, WAV, OGG, M4A. |
| **Background & Lock Screen** | `audio_service` + `audio_session` | Android `mediaPlayback` Foreground Service, lock screen & notification controls, Bluetooth/headset buttons, audio focus (calls/unplug). |
| **Local Metadata Parsing** | `audio_metadata_reader` | Pure Dart (Android + Desktop), reads ID3/FLAC/OGG/M4A tags & embedded album art. |
| **Local Database** | `sqflite` (Android) → `sqflite_common_ffi` (Desktop later) | Lightweight, reliable local SQLite index for tracks, playlists, and cached artwork paths. |
| **File / Folder Access** | `file_picker` + `permission_handler` | Android `READ_MEDIA_AUDIO` (API 33+) / `READ_EXTERNAL_STORAGE` (API ≤32) + manual folder/file import. |
| **Settings Persistence** | `shared_preferences` | Stores active medium, DSP bypass, per-medium effect parameters, haptics/SFX toggles. |
| **State Management** | `flutter_riverpod` (manual providers, no codegen) | Clean reactive separation of Playback, DSP, Library, and Medium state with zero `build_runner` overhead. |
| **Haptics** | Flutter `HapticFeedback` + `vibration` | Calibrated Android `VibrationEffect` patterns (light wheel ticks vs. heavy mechanical switches). |

### 2.2 Three-Bus Audio Engine Topology (`flutter_soloud`)
```text
[Local Audio File] ──► Bus 1: MUSIC BUS (Active Medium DSP Chain: EQ / Biquad / Reverb / Pitch LFO / Limiter) ──┐
                                                                                                                ├──► Master Output (Android AAudio / Foreground Service)
[Ambient Loop]     ──► Bus 2: TEXTURE BUS (Vinyl Crackle / Tape Hiss / Radio Static — synced to Play/Pause)  ───┤
                                                                                                                │
[UI Interaction]   ──► Bus 3: SFX BUS (Dry Mechanical Clicks / Clunks / Needle Drop — bypasses music DSP)    ───┘
```
- **Playback Continuity Rule:** Switching mediums ONLY swaps the DSP preset on **Bus 1** and crossfades the ambient loop on **Bus 2**. The track voice on Bus 1 never stops or resets position.

### 2.3 Modular Folder Structure
```text
lib/
├── main.dart
├── app/
│   ├── theme/                 # Y2K / Frutiger Aero shell tokens & widgets
│   ├── router/                # Shell <-> Active Medium navigation
│   └── providers/             # Riverpod providers (playback, dsp, library, settings)
├── core/
│   ├── audio/
│   │   ├── audio_engine.dart          # flutter_soloud 3-bus wrapper + FFT reader
│   │   ├── background_handler.dart    # audio_service BaseAudioHandler bridge
│   │   ├── dsp_profile.dart           # DSP preset model & real-time param updater
│   │   └── sfx_haptics_service.dart   # Mechanical SFX + Android VibrationEffect
│   ├── library/
│   │   ├── db/                        # SQLite schema & DAOs (tracks, playlists)
│   │   ├── scanner/                   # Android audio scanner + metadata extractor
│   │   └── demo_seeder.dart           # Bundles 2-3 CC0 demo tracks on first launch
│   └── lyrics/
│       └── lrc_parser.dart            # Local .lrc parser for Karaoke medium
├── shell/
│   ├── onboarding/            # First-launch flow (permissions, scan, demo tracks)
│   ├── hub/                   # Medium selector deck (Y2K / Frutiger Aero)
│   ├── library/               # Shared Tracks / Albums / Artists / Playlists drawer & screen
│   └── settings/              # Global DSP bypass, haptics, SFX, folder management
└── mediums/
    ├── medium_contract.dart   # MediumDefinition interface (id, meta, dsp, portrait/landscape builders)
    ├── medium_registry.dart   # Central registry of all enabled mediums
    ├── y2k_player/            # Wave 1
    ├── vinyl_player/          # Wave 1
    ├── cassette_player/       # Wave 1
    ├── car_stereo/            # Wave 2
    ├── radio_boombox/         # Wave 2
    ├── crt_tv/                # Wave 2
    ├── audio_amplifier/       # Wave 2
    ├── flat_screen_tv/        # Wave 3
    ├── music_tv/              # Wave 3
    └── karaoke_system/        # Wave 3
```

---

## 3. Step-by-Step Implementation Phases

---

### Phase 0: Project Setup, Legal Hygiene & Asset Pipeline
**Objective:** Establish a clean Flutter Android workspace, verify native audio compilation on a real Android device/emulator, and set up the real-asset pipeline before writing features.

#### Steps
1. **Scaffold Flutter Project:**
   - Initialize Flutter project (Android target first; keep `windows/`, `macos/`, `linux/` desktop readiness clean).
   - Configure `android/app/build.gradle` (`minSdk` compatible with `flutter_soloud` & Android `VibrationEffect`—minimum API 24+, target latest Play Store required API 35).
   - Set up `AndroidManifest.xml` permissions: `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `VIBRATE`, `READ_MEDIA_AUDIO` (API 33+), `READ_EXTERNAL_STORAGE` (`maxSdkVersion="32"`).
   - Declare `AudioService` foreground service (`mediaPlayback`) and `MediaButtonReceiver`.
2. **Core Dependency Verification Spike:**
   - Add `flutter_soloud`, `audio_service`, `audio_session`, `sqflite`, `audio_metadata_reader`, `file_picker`, `permission_handler`, `shared_preferences`, `flutter_riverpod`, `vibration`.
   - Build a minimal smoke test verifying `flutter_soloud` initializes, plays a local MP3/FLAC, applies a Biquad filter in real time, and outputs FFT data without crashing on Android.
3. **Asset & Licensing Foundation:**
   - Create `assets/` structure: `assets/demo_tracks/`, `assets/sfx/`, `assets/textures/`, `assets/mediums/<medium_id>/`.
   - Create `ASSET_LICENSES.md` at project root to log source URL, license (CC0 / Original / CC-BY), and modifications for every photo, texture, SFX, and demo track.
   - Source and add **2–3 royalty-free/CC0 demo tracks** + initial mechanical SFX (`click.wav`, `clunk.wav`, `wheel_tick.wav`, `needle_drop.wav`) + ambient loops (`vinyl_crackle.ogg`, `tape_hiss.ogg`, `radio_static.ogg`).
   - Establish asset branding rule: **zero real-world logos** on hardware plates; prepare an original retro house mark (e.g., clean wordmark or unbranded bezels).

#### Verification Gate (Phase 0 Done When)
- [ ] `flutter build apk --debug` succeeds cleanly with all core dependencies.
- [ ] Smoke test plays audio on Android with a live Biquad filter toggled on/off with zero glitches.
- [ ] `ASSET_LICENSES.md` exists and covers all initial demo audio, SFX, and ambient textures.

---

### Phase 1: Core Audio, Real-Time DSP & Background Engine
**Objective:** Build the bulletproof playback and real-time DSP foundation that powers every medium identically. **No fancy medium UIs yet**—only a bare engineering debug screen to test every audio behavior.

#### Steps
1. **3-Bus `AudioEngine` (`flutter_soloud`):**
   - Initialize `SoLoud` with disk-streaming/file loading (`LoadMode.disk` for music files to keep RAM low on mobile; `LoadMode.memory` for short SFX & ambient loops).
   - Implement transport controls: `loadTrack`, `play`, `pause`, `seek`, `next`, `previous`, `setVolume`, `setPlaybackSpeed` (for turntable 33/45 RPM or cassette effects), plus queue management (order, shuffle, repeat one/all).
   - Enable real-time visualization (`setVisualizationEnabled(true)`) and expose throttled 60fps FFT + RMS amplitude streams for VU meters and visualizers.
2. **Real-Time DSP Preset System (`DspProfile`):**
   - Define immutable `DspProfile` model covering:
     - Biquad Resonant Filter (type: LP/HP/BP, cutoff frequency, resonance)
     - Parametric EQ bands (Bass / Mid / Treble gains)
     - Bassboost wet/boost
     - Reverb / Echo (room size, damp, wet—for Car Cabin / Karaoke / Living Room)
     - Subtle Pitch LFO modulation (for Cassette wow & flutter)
     - Limiter (prevents clipping when users crank bass/EQ)
     - Ambient texture loop ID + mix volume (Bus 2)
   - Implement **zero-interruption profile switching**: crossfade/update Bus 1 filter parameters and Bus 2 ambient texture while track playback continues uninterrupted.
   - Implement global **Clean / Bypass DSP** toggle + per-medium live parameter overrides (e.g., turning Amp Bass/Treble knobs updates Bus 1 in real time).
3. **Background Service & Audio Focus (`audio_service` + `audio_session`):**
   - Wrap `AudioEngine` in `MixtapeAudioHandler extends BaseAudioHandler with SeekHandler`.
   - Sync track metadata (`MediaItem` with title, artist, album, duration, artwork URI) and `PlaybackState` to Android system media notification and lock screen.
   - Configure `audio_session` for music playback: pause on phone calls, duck/pause on audio focus loss, pause on Bluetooth/headphone disconnect (`becomingNoisyEventStream`).
   - Verify real-time DSP stays active when screen is locked or app is minimized.
4. **Tactile Feedback Service (`SfxHapticsService`):**
   - Preload dry mechanical SFX on Bus 3 (`click`, `heavySwitch`, `cassetteClunk`, `needleDrop`, `wheelTick`, `dialDetent`).
   - Pair each event with calibrated Android `VibrationEffect` duration/amplitude.
   - Respect global `hapticsEnabled` and `sfxEnabled` user settings.

#### Verification Gate (Phase 1 Done When)
- [ ] Plays MP3, FLAC, WAV, OGG, and M4A local files smoothly on Android.
- [ ] Switching DSP presets mid-song changes sound audibly in real time with **zero audio restart or stutter**.
- [ ] Locking the phone screen keeps music + real-time DSP + ambient texture playing; lock screen Play/Pause/Next/Prev/Seek all work.
- [ ] Unplugging headphones pauses playback automatically.
- [ ] Unit tests pass for queue logic, repeat/shuffle, and `DspProfile` state transitions.

---

### Phase 2: Shared Local Music Library, Database & Onboarding
**Objective:** Build the local-first library engine so all mediums read from one fast, persistent, user-owned music collection.

#### Steps
1. **SQLite Schema & Repository (`sqflite`):**
   - Tables:
     - `tracks` (`id`, `file_path` UNIQUE, `title`, `artist`, `album`, `duration_ms`, `artwork_cache_path`, `format`, `date_added`, `is_demo`)
     - `playlists` (`id`, `name`, `created_at`, `updated_at`)
     - `playlist_tracks` (`playlist_id`, `track_id`, `position`)
     - `watched_folders` (`id`, `folder_path` UNIQUE)
   - Cache extracted album art thumbnails to app cache directory (resized/compressed so scrolling 1,000+ tracks stays 60fps and low-RAM).
2. **Local Scanner & Importer:**
   - Implement Android permission handling (`READ_MEDIA_AUDIO` / `READ_EXTERNAL_STORAGE`) with clear, honest explanation.
   - Scan common Android music folders (`Music/`, `Download/`, user-picked directories) on a background isolate so the UI never freezes.
   - Extract tags via `audio_metadata_reader`; gracefully fall back to cleaned filename when tags or artwork are missing (per PRD reliability requirement).
   - Detect removed/moved files on rescan and clean stale entries without breaking existing playlists.
   - Support manual single-file or folder import via `file_picker`.
3. **Demo Track Seeder:**
   - On first launch, copy/register the 2–3 bundled CC0 demo tracks into the library (flagged `is_demo = 1`, removable by user anytime) so the app is immediately playable even on an empty phone.
4. **Playlist CRUD:**
   - Create, rename, delete playlists; add/remove/reorder tracks.
5. **Onboarding Flow:**
   - Simple 2-step Y2K-styled onboarding (no account creation, no ads):
     1. Welcome + philosophy ("One library. Authentic nostalgic devices. 100% local.").
     2. Grant audio permission & scan local music (with "Skip for now — try with demo tracks" option).

#### Verification Gate (Phase 2 Done When)
- [ ] App scans a folder of 200+ mixed MP3/FLAC/M4A files in the background without UI jank.
- [ ] Tracks with missing ID3 tags or missing album art still import and play cleanly.
- [ ] Creating/editing playlists persists across app restarts.
- [ ] Fresh install with zero local music still plays demo tracks immediately.

---

### Phase 3: Y2K / Frutiger Aero App Shell & Medium Architecture
**Objective:** Build the shared shell, navigation, library drawer, settings, and the reusable `MediumModule` plugin contract so every medium snaps in cleanly.

#### Steps
1. **Y2K / Frutiger Aero Design System (`lib/app/theme/`):**
   - Visual tokens inspired by [Screenshot 2026-11-22 144154.png](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/Screenshot%202026-11-22%20144154.png): brushed metallic silver gradients, subtle fine dot/grid canvas texture, glossy aqua/blue primary pills, soft bevel highlights, inset control wells, crisp typography.
   - Reusable shell primitives: `AeroSurface`, `GlossyPillButton`, `ChromeIconButton`, `BevelCard`.
2. **Medium Module Contract (`MediumDefinition`):**
   - Define a strict interface every medium must implement:
     - `id`, `name`, `eraLabel`, `shortDescription`, `previewAsset`
     - `defaultDspProfile` (plus optional interactive medium-specific DSP controls)
     - `Widget buildPortrait(BuildContext, MediumController)`
     - `Widget buildLandscape(BuildContext, MediumController)`
   - Build `MediumStageHost` wrapper:
     - Automatically switches between `buildPortrait` and `buildLandscape` on `OrientationBuilder` change with zero audio interruption.
     - Provides a subtle, non-intrusive edge/corner overlay bar (auto-hides or minimal chrome pill) for: **Switch Medium**, **Open Quick Library/Queue Drawer**, **DSP Clean/Bypass Toggle**, and **Settings**.
     - *Why:* Solves the "Toy vs. Daily Driver" UX risk—users get 100% immersive hardware without fighting tiny device menus just to search 300 songs.
3. **App Shell Screens:**
   - **Medium Selector Hub:** Visual device shelf/grid where users pick their medium first (matching the agreed user flow). Shows currently playing indicator so users can switch devices live.
   - **Shared Library & Queue Sheet/Screen:** Fast search, All Songs, Albums, Artists, Playlists, Import Folder button, and live Now Playing Queue.
   - **Settings Screen:** Global DSP Bypass toggle, Ambient Noise Level slider, Haptics toggle, Mechanical SFX toggle, Rescan/Manage Local Folders, About & Asset Licenses viewer.

#### Verification Gate (Phase 3 Done When)
- [ ] User can pick a medium from the Y2K Hub, rotate between Portrait & Landscape seamlessly, open the quick Library drawer, pick any song, and switch mediums without playback pausing.
- [ ] Adding a new medium requires ONLY creating one folder under `lib/mediums/` and registering it in `medium_registry.dart`—zero edits to audio engine or library code.

---

### Phase 4: Wave 1 Mediums (Flagship Validation — 3 Mediums)
**Objective:** Build the first 3 mediums to full production craft (real non-AI assets, both Portrait & Landscape layouts, custom DSP, tactile haptics/SFX, playback-synced animation).

#### Medium 1: Y2K Mobile / Portable MP3 Player
- **Visual Refs:** [c5a97361215bd361408a79a501314a94.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/c5a97361215bd361408a79a501314a94.jpg) (click-wheel Nano) + [i-have-returned-to-2002-with-an-mp3-player-and-i-am-thriving-v0-amxrgmob54lc1.webp](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/i-have-returned-to-2002-with-an-mp3-player-and-i-am-thriving-v0-amxrgmob54lc1.webp) (2002 pixel LCD MP3).
- **Portrait Layout:** Brushed anodized metal/gloss casing, top recessed color/LCD screen (album art, scrolling title, bitrate, mini FFT equalizer bars, battery/status icons), lower interactive circular click-wheel (`MENU`, `Prev`, `Next`, `Play/Pause`, center select, circular drag gesture for volume/scrub with tick haptics).
- **Landscape Layout:** Wide docked handheld view—left side expanded LCD screen (album art + live pixel spectrum analyzer + track info), right side ergonomic click-wheel & hardware status LEDs.
- **Audio DSP:** Subtle compact portable-DAC / early-MP3 brightness roll-off + optional "Tiny Speaker" vs. "Wired Earbuds" toggle.
- **Tactile SFX/Haptics:** Crisp wheel ticks on radial drag + sharp tactile button click.

#### Medium 2: Vinyl Record Player
- **Visual Ref:** [804880826e87e12a80c001b95725e257.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/804880826e87e12a80c001b95725e257.jpg).
- **Portrait Layout:** Wood-plinth & brushed-aluminum top-down turntable centerpiece (spinning vinyl disc with track's album art mapped cleanly to the center record label, articulated animated tonearm that swings onto the groove when playing and rests when paused), physical Start/Stop switch, 33/45 RPM selector, pitch slider, and record-sleeve strip below for next/prev track browsing.
- **Landscape Layout:** Full wide studio turntable deck (platter left, tonearm + strobe light + RPM/pitch/crackle controls right), closely mirroring the real hardware proportions.
- **Interactions:** Tapping/dragging tonearm drops/lifts the needle (starts/pauses music with real `needle_drop.wav` SFX + soft thud haptic); spinning slows smoothly to a stop on pause (never abruptly freezes).
- **Audio DSP:** Warm low-mid analog boost, gentle high-frequency roll-off (~14–16 kHz), subtle warm saturation/limiting + Bus 2 vinyl crackle loop (adjustable dust/crackle slider).

#### Medium 3: Cassette Player
- **Visual Ref:** [360_F_33943034_EX0mDf6EPCYMcRORC7uVUDvwIq0BACQF.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/360_F_33943034_EX0mDf6EPCYMcRORC7uVUDvwIq0BACQF.jpg).
- **Portrait Layout:** Vertical portable tape player casing with clear cassette window showing real-time rotating left/right spools (reel tape thickness shifts visually with track progress!), printed/handwritten-style cassette sticker showing current playlist/track, chunky bottom mechanical piano-key buttons (`PLAY`, `PAUSE`, `REW`, `FF`, `STOP`, `EJECT` → opens library).
- **Landscape Layout:** Classic horizontal full-width tape deck window filling upper 65%, brushed metal transport deck + tape counter (`00:00`) + Side A/B indicator along bottom.
- **Interactions:** Holding `FF`/`REW` plays fast tape-whir SFX while scrubbing smoothly; pressing `PLAY`/`STOP` triggers heavy mechanical `clunk` SFX + strong haptic thud.
- **Audio DSP:** Tape EQ curve (warm mid emphasis, gentle low/high roll-off), subtle LFO pitch modulation (wow & flutter), plus Bus 2 soft analog tape hiss loop.

#### Verification Gate (Phase 4 Done When)
- [x] All 3 mediums use real/non-AI unbranded assets logged in `ASSET_LICENSES.md`.
- [x] Every medium renders cleanly without overflow on small Android phones (360×800), tall phones, and tablets in **both Portrait and Landscape**.
- [x] All animations (vinyl rotation, tonearm, cassette reels, MP3 FFT bars) stop accurately on pause and resume smoothly on play.
- [x] Switching live between Y2K Player → Vinyl → Cassette produces clearly distinct sound characters with zero playback drop.

---

### Phase 5: Wave 2 Mediums (Car, Radio, CRT & Hi-Fi Amp — 4 Mediums)
**Objective:** Expand into wide iconic hardware that showcases the Portrait/Landscape dual-layout system and interactive DSP controls.

#### Medium 4: Car Music Player
- **Visual Refs:** [2b9000b0762ba73e8d2496b675b719a5.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/2b9000b0762ba73e8d2496b675b719a5.jpg) (metallic VFD deck) + [af20688dff9b955517fd6c46a9708550.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/af20688dff9b955517fd6c46a9708550.jpg) (green-backlit stack).
- **Landscape Layout:** Full double-DIN dashboard head unit—glowing cyan/green dot-matrix VFD screen with live spectrum bars & scrolling marquee track title, preset buttons (`1`–`6` mapped to favorite playlists/tracks), `SRC` button, rotary volume knob.
- **Portrait Layout:** Stacked center-console layout—top glowing VFD display unit, middle preset & EQ strip, lower tactile playback buttons + large thumb-friendly rotary volume dial.
- **Audio DSP:** Cabin acoustics (tight short reverb + warm bassboost + optional "LOUD" loudness button toggle).

#### Medium 5: Radio / Boombox
- **Visual Refs:** [a857bb70509df946efad468d3d66648a.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/a857bb70509df946efad468d3d66648a.jpg) + [images.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/images.jpg).
- **Landscape Layout:** Classic dual-speaker silver boombox with illuminated AM/FM tuning rail across the top, red moving needle, signal strength LED, and rotary tuning knob on the side.
- **Portrait Layout:** Compact vertical vintage radio faceplate—upper illuminated FM/AM dial + signal meter, middle speaker grille (subtly pulses with bass FFT), lower tuning wheel & band switch (`FM` / `AM`).
- **Interactions:** Dragging the tuning dial sweeps between tracks/playlists with brief real-time static burst (`radio_static.ogg`) snapping cleanly into the next track!
- **Audio DSP:** FM mode (gentle stereo radio compression + slight high cutoff) vs. AM mode (narrow bandpass 300 Hz–3.5 kHz + subtle static).

#### Medium 6: CRT / Bulky Television
- **Visual Refs:** [5003875d948917a1d121145f714a83ce.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/5003875d948917a1d121145f714a83ce.jpg) + [images (1).jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/images%20(1).jpg).
- **Landscape Layout:** Classic bulky silver/dark CRT television chassis filling the viewport—curved glass glare overlay, subtle scanline shader, OSD green channel/time stamp (`AV1 / 01:24`), retro audio-reactive visualizer + album art on screen, front hardware power/volume/channel buttons.
- **Portrait Layout:** Bedroom desk framing—CRT monitor upper-center with curved glass screen, physical TV front-panel button bar & speaker vents + mini remote control deck below for effortless thumb control.
- **Interactions:** Power button triggers classic CRT collapse/turn-on flash animation; Channel +/- switches tracks or visualizer modes.
- **Audio DSP:** Boxy CRT television speaker EQ (mid-focused bandpass, trimmed sub-bass and harsh treble, slight mono-narrowing).

#### Medium 7: Audio Amplifier
- **Visual Refs:** [images (4).jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/images%20(4).jpg) (silver & wood Sony-style amp) + [Tuner & Amplifier - front.jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/Tuner%20%26%20Amplifier%20-%20front.jpg).
- **Landscape Layout:** Brushed aluminum faceplate with warm walnut side panels—dual backlit analog VU meter needles driven live by L/R RMS audio data, interactive rotary knobs (**Volume**, **Bass**, **Mid**, **Treble**, **Warmth**), physical metallic toggle switches (Loudness, Direct/Bypass, Mono).
- **Portrait Layout:** Stacked hi-fi rack—top dual analog VU meter bay + track LED strip, lower 2-row precision machined knob & toggle-switch panel.
- **Audio DSP:** User-sculpted real-time Parametric EQ + Bassboost + Limiter directly driven by the interactive rotary knobs (with haptic detents at center `0 dB`).

#### Verification Gate (Phase 5 Done When)
- [x] All 4 Wave 2 mediums pass Portrait + Landscape layout checks with real unbranded assets.
- [x] Amplifier rotary knobs audibly adjust Bass/Mid/Treble in real time and VU meters respond accurately at 60fps.
- [x] Radio tuning dial smoothly transitions tracks with static feedback; CRT power/channel interactions feel responsive.

---

### Phase 6: Wave 3 Mediums (TV Entertainment & Karaoke — 3 Mediums)
**Objective:** Complete the full 10-medium roster with clearly differentiated visual and audio identities.

#### Medium 8: Flat-Screen Television
- **Differentiation vs. CRT:** Late-2000s sleek glossy black/silver living-room flat-panel TV aesthetic (inspired by PS3 XMB / early Bravia wave visualizers, crisp HD OSD, modern glass stand).
- **Landscape Layout:** Edge-to-edge widescreen bezel with sleek bottom indicator LED, fluid audio-reactive silk/wave `CustomPainter` backdrop, crisp floating album cover & track HUD, slim remote control bar on tap.
- **Portrait Layout:** Upper widescreen flat-panel preview + lower minimalist glossy TV remote deck (D-pad, Play/Pause, Volume rocker, Visualizer Theme button).
- **Audio DSP:** Living-room stereo widening / light room acoustics (clean, open sound vs. CRT's boxy speaker).

#### Medium 9: Music Television System
- **Differentiation vs. Flat/CRT TV:** Classic MTV / MYX cable music channel broadcast experience.
- **Landscape Layout:** Broadcast monitor frame with channel bug watermark (top-right), beat-reactive album-art visual stage, authentic **lower-third broadcast ticker** (animates in on track start showing Artist / Title / Album, fades out cleanly, plus "UP NEXT" bumper near track end).
- **Portrait Layout:** Top 16:9 broadcast feed with full lower-third ticker + lower broadcast deck showing "Now Airing / Up Next" TV-guide style playlist queue and quick channel-flip controls.
- **Audio DSP:** Broadcast radio/TV multiband-style punchy EQ + subtle limiter for that lively TV music channel feel.

#### Medium 10: Karaoke System
- **Visual Refs:** [images (2).jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/images%20(2).jpg) + [images (3).jpg](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/design%20inspiration/images%20(3).jpg).
- **Portrait Layout:** Authentic Y2K tabletop karaoke machine—curved top CRT/LCD lyrics monitor displaying live synchronized `.lrc` lyrics (auto-detects sidecar `<song>.lrc` file or embedded lyrics; graceful fallback to album + track title + beat bar if no lyrics exist), lower speaker grille & rotary Echo/Key/Volume dials.
- **Landscape Layout:** Widescreen karaoke lyrics screen on left (large readable dual-line highlighted lyrics with animated sweep), tactile karaoke hardware control panel (Echo dial, Pitch/Key shift `-4..+4`, Play/Skip) on right.
- **Audio DSP:** Adjustable Karaoke Echo/Reverb + real-time **Key / Pitch Shift** via `flutter_soloud` pitch filter (huge genuine karaoke utility!).

#### Verification Gate (Phase 6 Done When)
- [x] All 10 mediums from [PRD.md](file:///c:/Users/HP%20LAPTOP%2015s/mixtape/PRD.md) are live, selectable, and genuinely distinct in UI, interaction, and audio profile.
- [x] Karaoke `.lrc` parser accurately highlights synchronized lines and real-time Key/Pitch Shift works cleanly without distorting tempo excessively.

---

### Phase 7: Polish, `.lrc` Sidecar Parser, Built-In Direct Audio/Cloud Downloader & Spotify Metadata Bridge
**Objective:** Harden the app for real-world daily Android use and provide built-in direct audio/cloud downloading + Spotify playlist metadata matching before Play Store submission.

#### Steps
1. **Karaoke `.lrc` Sidecar Lyrics Parser & Real-Time Sync:**
   - Auto-detect sidecar `<track_path>.lrc` files (or bundled demo `.lrc` lyrics) and parse `[mm:ss.xx]` timestamps.
   - Synchronize active and upcoming lyric lines in real time with `playback.position` on the Karaoke System's `CD+G` monitor, with a graceful fallback to time-cycled karaoke phrases when no `.lrc` file exists.
2. **Built-In Direct Audio & Cloud Link Downloader (100% Play Store Compliant):**
   - Provide an in-app **Direct Audio & Cloud Link Downloader** inside the Shared Library sheet.
   - Support pasting direct audio URLs (`.mp3`, `.flac`, `.wav`, `.ogg`, `.m4a`), **Google Drive** shared links (auto-converted to direct download `uc?export=download&id=...`), **Dropbox** links (`dl=1`), and **Internet Archive** links.
   - Download the audio file directly into the local app music storage (`mixtape_downloads/`), extract metadata/title, index it immediately into SQLite, and make it playable across all 10 mediums.
   - Explicitly reject DRM/unauthorized streaming domains (YouTube/Spotify audio streams) with a clear notice to keep the app 100% Google Play Store compliant.
3. **Built-In Spotify Playlist Metadata Bridge:**
   - Allow pasting a public Spotify playlist/track URL (or raw track list) → fetch public embed/oEmbed track titles & artists (metadata only) → fuzzy-match against the user's local library to auto-create the playlist and show a clean checklist of matched vs. missing local tracks.
4. **Performance, Battery & Reliability Hardening:**
   - Ensure FFT polling & animations pause immediately when app enters background (`AppLifecycleState.paused`) while audio + DSP continues cleanly via `audio_service`.
   - Handle corrupted audio files, missing files, and rapid medium switching gracefully.

#### Verification Gate (Phase 7 Done When)
- [x] Karaoke `.lrc` parser accurately highlights synchronized lines in real time.
- [x] Built-in Direct Audio & Cloud Link Downloader downloads valid audio links into the local SQLite library.
- [x] Spotify Playlist Metadata Bridge matches local tracks and builds playlists automatically.
- [x] Zero analyzer issues and all unit tests pass.

---

### Phase 8: Google Play Store Publishing (First Release)
**Objective:** Ship cleanly to Google Play with zero policy violations.

#### Steps
1. **Play Store Compliance Check:**
   - Confirm zero copyrighted third-party brand logos in app UI or store screenshots.
   - Confirm zero unauthorized media downloading features.
   - Publish a clear, static **Privacy Policy** (stating: 100% local offline operation, no account, no personal data collected, no ads, audio storage permission used solely for local playback).
   - Complete Google Play Data Safety form & Content Rating questionnaire.
2. **Release Assets & Signing:**
   - Generate release keystore (stored securely outside git!).
   - Build signed App Bundle (`flutter build appbundle --release`).
   - Prepare Play Store listing: app icon (Y2K glossy skeuomorphic style), feature graphic, real screenshots showcasing Portrait & Landscape across flagship mediums.
3. **Play Store Rollout:**
   - Internal Testing track → Closed Testing track (meet Google Play personal account testing requirement if applicable) → Production Release.

#### Verification Gate (Phase 8 Done When)
- [x] Zero third-party brand trademarks in UI strings and [PRIVACY_POLICY.md](PRIVACY_POLICY.md) published.
- [x] App is Play Store compliant with zero unauthorized streaming rippers.

---

### Phase 9: GitHub Open Source Release
**Objective:** Open-source the codebase cleanly after Play Store launch so the community can inspect, contribute mediums, and build trust.

#### Steps
1. **Pre-Public Repo Hygiene:**
   - Audit git history to ensure **zero secrets** (no `.jks` keystores, `key.properties`, or API keys ever committed).
   - Choose and add `LICENSE` (e.g., **GPL-3.0** to keep community forks open, or **MIT / Apache-2.0** for permissive reuse).
   - Verify `ASSET_LICENSES.md` cleanly documents every bundled image, texture, SFX, and demo track.
2. **Documentation & Contributor Experience:**
   - Write crisp `README.md` (vision, screenshots/GIFs of mediums, Play Store link, build instructions, roadmap).
   - Write `CONTRIBUTING.md` + **"How to Create a New Medium" guide** documenting `MediumDefinition` (Portrait/Landscape rules, DSP profile setup, real-asset / no-AI / no-trademark rules).
   - Add GitHub Issue templates (Bug Report, New Medium Proposal) and a basic GitHub Actions CI workflow (`flutter analyze` + `flutter test` + debug APK build check).

#### Verification Gate (Phase 9 Done When)
- [x] Fresh clone builds cleanly via `flutter pub get && flutter test && flutter build apk --debug`.
- [x] CI workflow (`.github/workflows/ci.yml`), `README.md`, `CONTRIBUTING.md`, and `LICENSE` are complete on `main` with zero secrets exposed.

---

### Phase 10: Desktop Expansion (Windows / macOS / Linux)
**Objective:** Bring the exact same experience to Desktop with minimal rewrite, leveraging the shared Flutter + `flutter_soloud` architecture.

#### Steps
1. **Desktop Storage & Library Adapter:**
   - Switch SQLite factory to `sqflite_common_ffi` on desktop targets.
   - Add desktop drag-and-drop file/folder import + recursive folder watcher.
2. **Desktop Windowing & Controls:**
   - Support resizable/compact "Desk Companion" window sizes (great for a second monitor) using lightweight desktop window controls.
   - Add full keyboard shortcuts (`Space` Play/Pause, `←/→` Seek/Skip, `↑/↓` Volume, `1–0` quick-switch mediums, `L` Library drawer, `D` DSP Bypass).
   - Wire desktop OS media keys (Windows SMTC / macOS Now Playing / Linux MPRIS).
3. **Desktop Audio Polish:**
   - Verify `flutter_soloud` DSP chains and FFT meters run identically across Windows, macOS, and Linux audio outputs.
   - Package installers (`.exe`/MSIX for Windows, `.dmg` for macOS, AppImage/Flatpak for Linux) via GitHub Releases.

#### Verification Gate (Phase 10 Done When)
- [x] Desktop build supports full keyboard shortcuts (`Space`, `←/→`, `↑/↓`, `1–0` quick-switch mediums, `L` Library drawer, `D` DSP Bypass) and plays the same local library across all 10 mediums.

---

## 4. Quick Reference: All 10 Mediums Summary

| # | Medium | Wave | Primary Interaction | Real-Time DSP Character |
|---|---|---|---|---|
| 1 | **Y2K Mobile / MP3** | 1 | Click-wheel / compact keypad + pixel LCD | Portable DAC / optional tiny-speaker EQ |
| 2 | **Vinyl Player** | 1 | Tonearm drop/lift, spinning platter, 33/45 RPM | Warm analog low-mid boost, HF roll-off, crackle |
| 3 | **Cassette Player** | 1 | Chunky deck keys, dual reels, FF/REW whir | Tape EQ, subtle wow/flutter LFO, tape hiss |
| 4 | **Car Stereo** | 2 | VFD marquee, preset keys `1–6`, rotary dial | Cabin acoustics reverb, bassboost, `LOUD` |
| 5 | **Radio / Boombox** | 2 | Analog frequency dial + static tune-in | FM warm compression / AM narrow bandpass |
| 6 | **CRT / Bulky TV** | 2 | Power flash, channel buttons, curved glass | Boxy TV speaker EQ, subtle mono-narrow |
| 7 | **Audio Amplifier** | 2 | Live rotary Bass/Mid/Treble/Vol + VU meters | Interactive real-time Parametric EQ + Limiter |
| 8 | **Flat-Screen TV** | 3 | Sleek remote deck + wave/ambient visualizer | Clean wide living-room stereo acoustics |
| 9 | **Music TV System** | 3 | Broadcast channel HUD + animated lower-third | Punchy TV broadcast EQ + gentle limiter |
| 10 | **Karaoke System** | 3 | Synced `.lrc` lyrics + Echo & Key/Pitch dials | Adjustable karaoke echo + real-time pitch shift |
