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
| `cassette_deck_cutout.png` | Silver open-well stereo cassette deck chassis with dual VU meters & piano keys (934x395) | Curated photo (Pinterest) — alpha-trimmed | PROVISIONAL (Replace w/ CC0 or original before Play Store) | No (vintage front panel) |
| `tape_spool.png` | Real 6-tooth cassette reel hub cog cutout | User-curated photo (Pinterest) — circular alpha-cut | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
| `deck_dark_metal.jpg` | Brushed dark gunmetal tape-deck faceplate texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |
| `deck_silver_metal.jpg` | Brushed silver aluminum tape-deck faceplate texture | User-curated texture (Pinterest) | PROVISIONAL (Replace w/ CC0 or original before Play Store) | Yes |

---

## Wave 2 Medium Hardware Visual Plates (`assets/mediums/`)

### Wave 2 — Car Stereo Head Unit (`assets/mediums/car_stereo/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `headunit_jdm_blue_dial.jpg` | Late-90s single-DIN JDM illuminated headunit | Chassis base option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_jdm_wide_vfd.jpg` | Wide dot-matrix VFD display & button row | Display & presets base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_alpine_green_presets.jpg` | Classic square tactile preset keys | Button row option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_pioneer_blue_ring.jpg` | Circular illuminated encoder bezel | Rotary dial halo | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_pioneer_dolphin_vfd.jpg` | Classic animated graphic VFD panel | VFD screen window option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_pioneer_dual_dial.jpg` | Twin-knob volume/balance layout | Dual rotary layout option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_panasonic_dotmatrix.jpg` | Matrix OLED/VFD track text area | Screen bezel option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `headunit_alpine_classic_black.jpg` | Matte black DIN plate with preset buttons | Chassis plate option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `rotary_knob_black_line.jpg` | Machined black volume dial with indicator groove | Modular rotating knob layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `rotary_knob_knurled_triangle.jpg` | Knurled perimeter dial with triangle notch | Modular rotating knob layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `rotary_knob_matte_stepped.webp` | Stepped cylindrical volume encoder | Modular rotating knob layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_dark_gunmetal_brushed.jpg` | Brushed dark metallic surface texture | Faceplate skin | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_radial_spun_metal_cap.jpg` | Spun radial aluminum dial cap | Knob center texture | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_satin_dark_aluminum.jpg` | Satin anodized chassis texture | Chassis bezel | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `car_remote_cutout.png` | Isolated unbranded wireless car stereo IR remote cutout (297x523 RGBA) | Interactive portrait car stereo remote | Curated photo (Pinterest) — alpha-masked | PROVISIONAL | Yes |

### Wave 2 — FM/AM Radio Boombox (`assets/mediums/radio_boombox/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `boombox_silver_classic_front.jpg` | Twin-speaker silver classic boombox | Full chassis base option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `boombox_silver_black_grilles.jpg` | Silver cabinet with circular mesh cutouts | Grille layout option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `boombox_silver_dual_vu_scale.jpg` | Front face with dual needle meters & tuner scale | Faceplate option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `boombox_silver_teal_dial.jpg` | Illuminated retro frequency dial | Tuner window option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tuner_scale_black_amber_needle.jpg` | Horizontal kHz/MHz scale with amber needle | Frequency scale base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tuner_scale_green_red_needle.jpg` | Backlit radio scale with red frequency needle | Moving needle / tuner scale | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tuner_scale_amber_cyan_hd.jpg` | High-res 5K retro glowing tuner scale | Ultra-crisp tuner window | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `speaker_woofer_cone_option1.jpg` | Paper cone woofer with dust cap | Pulsing bass driver layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `speaker_woofer_coaxial_option2.jpg` | Coaxial twin-cone speaker element | Pulsing bass driver layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `speaker_woofer_cone_hd_option3.jpg` | High-definition ribbed speaker cone | Pulsing bass driver layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_speaker_grille_black_mesh.jpg` | Micro-perforated acoustic steel mesh | Speaker overlay mask | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_speaker_grille_metal.jpg` | Machined wire grille pattern | Speaker overlay mask | Curated photo (Pinterest) | PROVISIONAL | Yes |

### Wave 2 — CRT Television (`assets/mediums/crt_tv/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `crt_body_90s_charcoal_front.jpg` | 90s curved glass CRT monitor casing | Bezel chassis base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `crt_body_90s_speaker_grille.png` | Bottom speaker grille & tactile power switch | Lower chin panel | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `crt_body_90s_trinitron_dark.jpg` | Dark cylindrical CRT housing with OSD badge | TV frame base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `crt_body_studio_pvm_knobs.jpg` | Broadcast PVM monitor with rotary controls | Studio TV frame option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_90s_silver_flatlay.jpg` | Tactile silver infrared TV remote control | Remote control accessory | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_90s_black_flatlay.jpg` | Classic 90s rubber-button remote | Remote control accessory | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_90s_black_cutout.png` | Clean transparent cutout of 90s remote | Interactive remote layer | Curated photo (Pinterest) | PROVISIONAL | Yes |

### Wave 2 — Vintage Hi-Fi Audio Amplifier (`assets/mediums/audio_amplifier/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `amp_front_pioneer_sa8500_4k.jpg` | 4K silver brushed aluminum faceplate | Amplifier chassis base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `amp_front_pioneer_sa8800_4k.jpg` | 4K dual VU meter silver amplifier faceplate | Amplifier chassis base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `amp_front_marantz_1180dc_4k.jpg` | 4K symmetrical Marantz layout with sliders/dials | Amplifier chassis base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `amp_front_walnut_cheeks.jpg` | Warm walnut wood case & cheeks | Wooden outer cabinet | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `amp_detail_blue_vu_knobs_walnut.jpg` | Close-up lighted meters with tone controls | Visual reference | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `vu_meter_warm_amber_single.jpg` | Backlit incandescent amber VU meter dial | Dynamic meter face | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `vu_meter_silver_dual_amber.jpg` | Dual stereo L/R analog VU meter pair | Dual meter face | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `vu_meter_dark_watts_amber.jpg` | Black watt-scale meter with illuminated needle | Watt-meter face option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `part_silver_knob_and_toggle_front.jpg` | Machined aluminum knob and bat-toggle | Modular switch layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `part_pioneer_knobs_toggles_hd.jpg` | Fluted tone knobs & metal flip levers | Modular switch layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `part_pioneer_power_toggle_eq_hd.jpg` | High-res paddle switch & tone potentiometers | Modular switch layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `part_pioneer_toggle_row_front.jpg` | Straight-on row of metal audio levers | Modular switch row | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_walnut_wood_natural.jpg` | Natural grain American walnut wood veneer | Side cheek texture | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `texture_walnut_wood_dark_hd.jpg` | Oiled dark walnut grain texture | Cabinet texture | Curated photo (Pinterest) | PROVISIONAL | Yes |

### Wave 3 — Flat-Screen TV (`assets/mediums/flat_screen_tv/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `tv_hdtv_body.jpg` | Late-2000s glossy widescreen HDTV panel | TV casing base plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_display_panel.jpg` | Active 16:9 LCD display area plate | Screen canvas plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_hdtv.jpg` | Infrared HDTV remote control | Remote control flatlay | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_white.jpg` | White tactile media remote control | Remote option | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_black_cutout.png` | Transparent cutout of black TV remote | Interactive remote layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `tv_remote_white_cutout.png` | Transparent cutout of white TV remote | Interactive remote layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `hdtv_chassis_cutout.png` | High-res 900x579 glossy black flat-screen HDTV frame with punched 16:9 screen aperture | Interactive HDTV cutout | Curated photo (Pinterest) — alpha-masked | PROVISIONAL | No |
| `hdtv_remote_cutout.png` | High-res 296x1350 sleek black vertical HDTV remote cutout | Interactive remote layer | Curated photo (Pinterest) — alpha-masked | PROVISIONAL | Yes |

### Wave 3 — Music TV Channel (`assets/mediums/music_tv/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `smpte_color_bars.jpg` | Authentic SMPTE broadcast calibration bars | Broadcast standby signal | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `pvm_broadcast_monitor.jpg` | Studio CRT broadcast video monitor | Monitor chassis base | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `sony_pvm_frame.jpg` | Production monitor chassis with control buttons | Front bezel plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `music_tv_broadcast_plate.jpg` | High-definition music broadcast frame | Screen presentation plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `retro_pop_tv.jpg` | Vintage pop music television graphic plate | Screen graphic backdrop | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `mtv_retro_plate.jpg` | Classic music television broadcast plate | Broadcast aesthetic plate | Curated photo (Pinterest) | PROVISIONAL | Yes |

### Wave 3 — Karaoke System (`assets/mediums/karaoke_system/`)

| File | Description | Layer Role | Source / Provenance | License Status | Unbranded |
|---|---|---|---|---|---|
| `shure_mic_authentic.jpg` | Authentic Shure SM58 dynamic microphone | Stage microphone asset | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `mic_cutout_clean.png` | High-definition transparent dynamic vocal mic | Foreground mic layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `retro_mic_stand.png` | Vintage metal microphone on desk stand | Desk mic stand layer | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `karaoke_party_deck.jpg` | Home karaoke party unit with speaker & dual mics | Chassis base plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `karaoke_cube_unit.jpg` | Tabletop compact karaoke party box | Party box base plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `echo_knob_plate.jpg` | Knurled aluminum audio mixer potentiometer dial | Knob texture plate | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `echo_rotary_knob.png` | Antialiased transparent cutout of rotary echo knob | Interactive rotary dial | Curated photo (Pinterest) | PROVISIONAL | Yes |
| `karaoke_tv_cutout.png` | High-res 800x759 2000s silver DVD/VCR combo karaoke TV with punched screen aperture | Dedicated karaoke CD+G monitor | Curated photo (Pinterest) — alpha-masked | PROVISIONAL | No |


---

## Shell Redesign — Nocturnal Cassette Archive & Hero Carousel Cutouts

| File | Description | Source / Provenance | License Status |
|---|---|---|---|
| `assets/textures/cassette_wall_bg.jpg` | Pre-baked dark-vignetted aligned vintage cassette grid backdrop | User-compiled photo (`design inspiration/redesign assets/6e0198...jpg`) | PROVISIONAL (Pinterest-sourced) |
| `assets/textures/welcome_cassette_wall.jpg` | Pre-baked dark-vignetted colorful scattered cassette backdrop for Welcome | User-compiled photo (`design inspiration/redesign assets/b8259c...jpg`) | PROVISIONAL (Pinterest-sourced) |
| `assets/mediums/y2k_player/hero_mp3_cutout.png` | Isolated front-facing classic click-wheel MP3 cutout for Hero Carousel | Curated photo (Pinterest) — alpha-masked | PROVISIONAL |
| `assets/mediums/vinyl_player/hero_turntable_cutout.png` | Isolated walnut top-down turntable cutout for Hero Carousel | Curated photo (Pinterest) — alpha-masked | PROVISIONAL |
| `assets/mediums/cassette_player/hero_walkman_cutout.png` | Isolated vintage red portable cassette player & headphones cutout | Curated photo (Pinterest) — alpha-masked | PROVISIONAL |
| `assets/mediums/audio_amplifier/hero_amp_cutout.png` | Isolated vintage dual-VU silver stereo amplifier cutout | Curated photo (Pinterest) — alpha-masked | PROVISIONAL |
