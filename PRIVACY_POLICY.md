# Privacy Policy for Mixtape

**Effective Date:** November 23, 2026  
**Application Name:** Mixtape (`com.mixtape.player.mixtape`)

Mixtape is an open-source, offline-first nostalgic multi-medium local music player with real-time hardware DSP. We believe your music library and listening habits belong strictly to you.

---

## 1. Zero Personal Data Collection
- **No Accounts or Sign-Ins:** Mixtape does not require or offer user accounts, sign-ups, or cloud profiles.
- **No Telemetry or Analytics:** Mixtape does not bundle any third-party analytics SDKs, crash trackers, advertising identifiers, or behavioral tracking scripts.
- **No Ads:** Mixtape contains zero advertisements.

---

## 2. Device Permissions & How They Are Used

### Local Audio / Storage Access (`READ_MEDIA_AUDIO` / `READ_EXTERNAL_STORAGE`)
- **Purpose:** Used solely on-device to scan your local music folders (`.mp3`, `.flac`, `.wav`, `.ogg`, `.m4a`, `.aac`, `.opus`) and sidecar `.lrc` lyrics files, extract embedded track metadata and album artwork, and index them into an on-device SQLite database (`mixtape_library.db`).
- **Data Residency:** Your audio files, playlists, and library index never leave your device.

### Foreground Audio Playback (`FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` / `WAKE_LOCK`)
- **Purpose:** Allows continuous audio playback and real-time SoLoud DSP processing when your screen is turned off or while you use other apps, and exposes standard Android lock-screen / notification transport controls.

### Internet Access (`INTERNET`)
- **Purpose:** Used exclusively when you explicitly invoke the optional **Direct Audio & Cloud Link Downloader** (to download an audio file from a user-provided direct URL, Google Drive, Dropbox, or Internet Archive link directly into your local device storage) or the **Spotify Playlist Metadata Bridge** (to read public playlist track titles for matching against your existing local files).
- **No Background Network Traffic:** Mixtape makes zero background network requests when you are not actively using the URL importer.

### Haptic Feedback (`VIBRATE`)
- **Purpose:** Provides optional tactile click-wheel, mechanical deck switch, and rotary knob detents on supported devices. Can be disabled at any time in Settings.

---

## 3. Third-Party Services & Trademarks
- Mixtape is an independent open-source audio player and is not affiliated with, endorsed by, or sponsored by any hardware manufacturer or streaming service.
- All bundled hardware textures, sound effects, and factory demo tracks are documented with their licenses in [ASSET_LICENSES.md](ASSET_LICENSES.md).

---

## 4. Children's Privacy
Mixtape does not collect personal information from anyone, including children under the age of 13.

---

## 5. Contact & Open Source Verification
Because Mixtape is open source, anyone can inspect the complete source code to verify these privacy guarantees at:  
https://github.com/kuroi17/mixtape
