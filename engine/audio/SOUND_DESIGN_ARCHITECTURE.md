# RITRIX — Event-Driven Sound Design Architecture

**Version:** 1.0  
**Module:** `engine/audio/event_sound_design.py`  
**Library Manifest:** `engine/audio/sound_library/manifest.json`  
**Event Mappings:** `engine/audio/event_mappings.json`

---

## 1. Reference Study (`media_1796811175992_8e934969.mp4`)

- **Measured Profile:** `13.16 s`, `-14.1 LUFS` integrated, `LRA 1.8 LU`, `-1.1 dBFS` true peak.
- **Key Techniques Adopted:** Every visual action is reinforced by a purposeful, short audio cue (hook bass impact, zoom whoosh, pop on text reveal, camera flash on scene transition, bell ding on CTA, keyboard typing *only* when text is actively typed) over a rhythmic, energetic instrumental bed that ducks cleanly under narration. No audio was extracted or reused from the reference.

---

## 2. Reusable Sound Library (`engine/audio/sound_library/`)

All 14 assets are normalized to `48,000 Hz` mono PCM and sourced from **Mixkit** under the **Mixkit Sound Effects Free License** (`https://mixkit.co/license/#sfxFree`) and **Mixkit Stock Music Free License** (`https://mixkit.co/license/#musicFree`) — commercial-safe, royalty-free, no attribution required:

| Asset ID | Category | Mixkit Title | Duration | Source URL |
|---|---|---|---|---|
| `opening_impact` | Hook | Cinematic whoosh deep impact | `1.40 s` | https://assets.mixkit.co/active_storage/sfx/1143/1143-preview.mp3 |
| `camera_whoosh` | Camera | Fast whoosh transition | `0.90 s` | https://assets.mixkit.co/active_storage/sfx/1490/1490-preview.mp3 |
| `button_tap` | UI Button | Select click | `0.35 s` | https://assets.mixkit.co/active_storage/sfx/1109/1109-preview.mp3 |
| `text_pop` | Text Reveal | Explainer video pops whoosh light pop | `0.17 s` | https://assets.mixkit.co/active_storage/sfx/3005/3005-preview.mp3 |
| `typing_burst` | Code/Text Typing | Typing on a laptop keyboard | `1.20 s` | https://assets.mixkit.co/active_storage/sfx/2531/2531-preview.mp3 |
| `packet_whoosh` | Data Packet | Air woosh | `0.80 s` | https://assets.mixkit.co/active_storage/sfx/1489/1489-preview.mp3 |
| `server_process` | Server | Software interface start | `1.10 s` | https://assets.mixkit.co/active_storage/sfx/2574/2574-preview.mp3 |
| `db_write` | Database | Sci fi click | `0.60 s` | https://assets.mixkit.co/active_storage/sfx/900/900-preview.mp3 |
| `scene_flash` | Transition | Camera digital shutter | `0.50 s` | https://assets.mixkit.co/active_storage/sfx/1432/1432-preview.mp3 |
| `concept_riser` | Concept Reveal | Fast small sweep transition | `0.72 s` | https://assets.mixkit.co/active_storage/sfx/166/166-preview.mp3 |
| `success_chime` | Success | Correct answer tone | `1.00 s` | https://assets.mixkit.co/active_storage/sfx/2870/2870-preview.mp3 |
| `error_buzz` | Failure | Wrong answer bass buzzer | `1.00 s` | https://assets.mixkit.co/active_storage/sfx/948/948-preview.mp3 |
| `cta_bell` | Follow CTA | Bell notification | `1.20 s` | https://assets.mixkit.co/active_storage/sfx/933/933-preview.mp3 |
| `bgm_tech_groove` | Rhythmic BGM | Digital Clouds | `101.02 s` | https://assets.mixkit.co/music/175/175.mp3 |

---

## 3. Mixing & Synchronization Configuration

- **Separate Stems:**
  - **Narration (`narration_48k.wav`):** Kept clean and unprocessed; word alignment (`ep04_word_alignment.json`) is generated strictly from the dry narration before mixing.
  - **Rhythmic BGM (`bgm_stem_48k.wav`):** `bgm_tech_groove.wav` at `-14.5 dB` with `0.25 s` fade-in, `0.60 s` fade-out, and `sidechaincompress` ducking (`threshold=0.025`, `ratio=4.5`, `attack=15 ms`, `release=260 ms`) driven by narration.
  - **Event SFX (`sfx_stem_48k.wav`):** Placed at exact frame/second timestamps from `episode04_events.json` via `event_mappings.json`. (`code_typing` is reserved strictly for actual typing animations.)
- **Mastering:** Normalized via `engine/voice/normalize_audio.py` -> `-16.12 LUFS`, `-1.50 dBTP`.

---

## 4. Episode 04 Preview Demonstration

- **Event Timeline:** `experimental/motion_poc/out/episode04_events.json` (13 frame-synced events across 420 frames @ 30 fps)
- **Word Alignment (clean narration):** `export/voice_voxcpm2_final/2026-12-09/ep04_sound_design/ep04_word_alignment.json` (40 words)
- **Final Sound-Designed MP4:** `experimental/motion_poc/out/episode04_poc_event_sound_designed.mp4` (`14.00 s`, H.264 `1080×1920` 30 fps + AAC `48000 Hz` mono `201 kb/s`)
