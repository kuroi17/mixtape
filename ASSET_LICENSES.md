# Asset Licenses & Provenance Log

Every bundled audio, texture, SFX, and hardware visual asset in **Mixtape** must be documented here before shipping.

## Asset Policy (Mandatory)
1. **Zero AI-generated hardware artwork:** All medium visuals must be original photography, CC0/public-domain edited hardware plates, hand-crafted vector/raster layers, or custom-modeled renders.
2. **Zero third-party trademarks:** Remove or replace all real manufacturer logos (`SONY`, `KENWOOD`, `ALPINE`, `Apple`, `Haier`, etc.) with clean unbranded faceplates or original retro house markings.
3. **Permissive, Play Store & Open-Source safe licenses only:** Original works, CC0 1.0 Public Domain, or properly attributed CC-BY 4.0 assets.

---

## Bundled Demo Tracks (`assets/demo_tracks/`)

| File | Title | Author / Source | License | Notes |
|---|---|---|---|---|
| `midnight_tape_loop.ogg` | Midnight Tape Loop | Mixtape Project (Original procedural synthesis) | CC0 1.0 | 16s warm electric-piano chord progression + sub-bass for immediate demo playback |
| `y2k_skyline.ogg` | Y2K Skyline | Mixtape Project (Original procedural synthesis) | CC0 1.0 | 16s retro synth arpeggio + bassline for testing crisp digital mediums |

## Mechanical Tactile SFX (`assets/sfx/`)

| File | Description | Author / Source | License | Notes |
|---|---|---|---|---|
| `click.wav` | Tactile micro-switch button click | Mixtape Project (Original synthesis) | CC0 1.0 | Dry UI click routed to SFX bus |
| `wheel_tick.wav` | Piezoelectric click-wheel tick | Mixtape Project (Original synthesis) | CC0 1.0 | Short 18ms tick for radial wheel & dial detents |
| `clunk.wav` | Heavy cassette transport latch clunk | Mixtape Project (Original synthesis) | CC0 1.0 | 160ms mechanical deck switch transient |
| `needle_drop.wav` | Turntable stylus touchdown + groove settle | Mixtape Project (Original synthesis) | CC0 1.0 | 380ms low-frequency cartridge contact transient |

## Ambient Hardware Textures (`assets/textures/`)

| File | Description | Author / Source | License | Notes |
|---|---|---|---|---|
| `vinyl_crackle.ogg` | Seamless 4s vinyl surface noise & soft dust pops | Mixtape Project (Original synthesis) | CC0 1.0 | Routed to Texture bus, synced to play/pause |
| `tape_hiss.ogg` | Seamless 4s warm analog cassette hiss | Mixtape Project (Original synthesis) | CC0 1.0 | Stereo bias-shaped noise loop |
| `radio_static.ogg` | Seamless 4s FM/AM carrier tuning static | Mixtape Project (Original synthesis) | CC0 1.0 | Used during tuning sweep & AM bandwidth mode |

## Medium Hardware Visual Plates (`assets/mediums/`)

> [!IMPORTANT]
> Wave 1 hardware photographic plates currently marked **PROVISIONAL (Pinterest-sourced)** are strictly for local engineering and UI validation during development. Before **Phase 8 (Google Play Store)** and **Phase 9 (Public GitHub Open Source)**, every provisional file must be swapped 1-to-1 with a verified CC0 / Public Domain / Wikimedia Commons / original photograph. All real-world brand logos (`Apple`, `Technics`, `Audio-Technica`, `SONY`, etc.) have been stripped/excluded.

### Wave 1 — Y2K MP3 Player (`assets/mediums/y2k_player/`)

| File | Description | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|
| `mp3_body.png` | Straight-on brushed/bead-blasted pocket MP3 player chassis cutout | User-curated photo (Pinterest) — alpha-trimmed | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `wheel_ring.png` | Tactile white/silver click-wheel circular cutout for landscape dock | User-curated photo (Pinterest) — circular alpha-cut | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `brushed_metal.jpg` | Real brushed aluminum metallic plate texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
| `anodized_grain.jpg` | Bead-blasted anodized aluminum finish texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |

### Wave 1 — Vinyl Turntable (`assets/mediums/vinyl_player/`)

| File | Description | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|
| `plinth_wood.jpg` | Top-down walnut wood turntable plinth surface | User-curated photo (Pinterest) — cropped unbranded | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `plinth_silver.png` | Top-down machined brushed-aluminum studio turntable chassis | User-curated photo (Pinterest) — alpha-trimmed | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `vinyl_disc.png` | Top-down grooved black vinyl record circular cutout | User-curated photo (Pinterest) — circular alpha-cut | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (dynamic album art center) |
| `tonearm_wood.png` | Top-down matte carbon straight tonearm cutout | User-curated photo (Pinterest) — true RGBA cutout | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `tonearm_silver.png` | Top-down chrome S-shaped studio tonearm cutout | User-curated photo (Pinterest) — true RGBA cutout | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |

### Wave 1 — Cassette Deck (`assets/mediums/cassette_player/`)

| File | Description | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|
| `cassette_shell.png` | Straight-on clear plastic audio cassette shell with punched spool windows | User-curated photo (Pinterest) — alpha-cutout | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes (zero logos) |
| `tape_spool.png` | Real 6-tooth cassette reel hub cog cutout | User-curated photo (Pinterest) — circular alpha-cut | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
| `deck_dark_metal.jpg` | Brushed dark gunmetal tape-deck faceplate texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
| `deck_silver_metal.jpg` | Brushed silver aluminum tape-deck faceplate texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
