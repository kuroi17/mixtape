# Mixtape 1.0.0 - Initial Production Release

Mixtape is an offline-first local audio player featuring authentic physical medium skins and real-time hardware digital signal processing (DSP).

## Physical Hardware Mediums

The player includes ten distinct physical audio mediums, each with authentic photographic textures, paper layering, and dedicated portrait and landscape layouts:

1. Y2K Portable MP3 Player (2002-2007)
   - Brushed metal faceplate with radial click-wheel physics.
   - Dual-mode LCD supporting modern color gloss and early-2000s monochrome pixel modes.
   - Live earbud DAC roll-off and tiny internal speaker DSP profiles.

2. Vinyl Turntable (Analog Hi-Fi)
   - Real platter inertia physics with 33 RPM and 45 RPM speeds.
   - Articulated tonearm with needle drop audio cues.
   - Live +/-8% pitch fader and independent surface crackle volume control.
   - Walnut veneer and brushed silver finishes.

3. Compact Cassette Player (1980s-1990s)
   - Dual-spool mechanical transport with magnetic tape head audio clunk.
   - Normal Bias (Type I) and High Bias Chrome (Type II) tape profiles.
   - Real-time tape hiss and subtle wow and flutter pitch modulation.

4. JDM Car Stereo Pro-Deck (Late 1990s)
   - Dual-DIN head unit with motorized CD eject slot.
   - 12-segment vacuum fluorescent display (VFD) spectrum analyzer.
   - Rotary volume potentiometer, loudness cabin acoustics, and bass boost.

5. FM/AM Radio Boombox (1980s)
   - Silver dual-speaker boombox with pulsing woofer cones.
   - Illuminated analog tuning rail with live carrier static sweep.
   - FM wide stereo and AM narrow bandpass filter modes.

6. Trinitron Color CRT TV (1990s)
   - Authentic 4:3 cathode-ray tube with phosphor glow and scanline overlays.
   - Live oscilloscope waveform visualizer.
   - Infrared remote control for channel switching and power collapse animations.

7. SA-8800 Silver Hi-Fi Amplifier (1970s)
   - Brushed aluminum faceplate with oiled walnut side cheeks.
   - Dual amber analog VU meters tracking Left and Right audio peaks.
   - Interactive rotary knobs for 3-band parametric EQ and saturation warmth.

8. KDL-46 Flat-Screen Widescreen TV (2006-2010)
   - Piano-black bezel with bottom speaker grille and blue LED indicator.
   - Real-time sinusoidal audio wave visualizer.
   - Top translucent On-Screen Display HUD.

9. 24/7 Music Television Broadcast Channel
   - Retro broadcast lower-third chyron with track title, artist, and album tags.
   - Live 24-band spectrum visualizer overlay.
   - SMPTE color bars test pattern toggle and channel static transitions.

10. Studio Karaoke System
    - Dual microphone inputs with live echo, room reverb, and mic volume controls.
    - Real-time pitch shift (+/-3 semitones) for vocal range matching.
    - Synchronized timestamped lyrics display powered by the built-in LRC engine.

## Audio Processing & Architecture

- 3-Bus Audio Topology: Dedicated buses for primary music, looping ambient hardware textures, and dry mechanical sound effects.
- Real-Time DSP Chain: Parametric 3-band EQ, biquad resonant filtering, warm waveshaper saturation, Freeverb room acoustics, tape wow/flutter pitch modulation, and a brickwall output limiter.
- Zero-Interruption Switching: Switch between hardware mediums during playback without stopping or restarting audio.
- Cross-Platform Compatibility: Native C++ audio engine on Android with HTML5 audio playback on Web.

## Library & Tools

- Local Library Database: SQLite persistence with automatic indexing of local music folders.
- Background Metadata Extractor: Non-blocking isolate tag and album artwork extraction.
- Synchronized LRC Engine: Automatic detection of sidecar .lrc files with intro and instrumental break handling.
- Direct Audio Downloader: Built-in downloader for Google Drive, Dropbox, Internet Archive, and direct audio files.
- Spotify Playlist Bridge: Metadata extractor for public Spotify playlist links matching against local tracks.

## Android Installation

Download the attached app-release.apk file and install it on any device running Android 8.0 (API level 26) or newer.
