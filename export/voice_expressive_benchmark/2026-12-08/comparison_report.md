# Episode 04 — Voice Expression & Sound Design Comparison Report

**Date:** 2026-12-08  
**Hardware:** Apple M1, 16 GB unified memory  
**VoiceStudio Backend:** `http://127.0.0.1:3900` (`engine: "omnivoice"`, `version: "0.5.8"`, `device: "mps (Apple Silicon (MPS))"`)

---

## 1. Expressive Local TTS Evaluation

| Model | Status | License / Provenance | Notes |
|---|---|---|---|
| **Kokoro `af_heart` (`mlx-audio`)** | **Active** | Verified / Installed | Used via VoiceStudio MLX (`TTS_SPEED=0.83` in `engine/voice/.env`, untouched). |
| **Qwen3-TTS 1.7B VoiceDesign 4-bit** (`mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit`) | **Blocked** | `readiness: "not_verified"`, `review_status: "unreviewed"`, `commercial_inference/outputs/redistribution/voice_rights: "unknown"` | `MLXAudioBackend` (`tts_backend.py` lines 3286–3377) forwards `instruct`, but `installed: false` and blockers are `["component_closure_incomplete", "artifact_manifest_unverified", "terms_unverified", "upstream_access_unverified"]`. |
| **Qwen3-TTS 1.7B CustomVoice** | **Unsupported** | N/A | Not present in VoiceStudio `CURATED_MODELS` / `/models`. |

---

## 2. Reusable Narration Direction Format

`voice_direction.json` separates `persona` and `directionBeats` (`id`, `intent`, `paceHint`, `pauseAfterMs`, `spokenText`) from the text sent to TTS so performance notes are never read aloud.

---

## 3. Controlled Benchmark: Sample A vs. Sample B (Kokoro `af_heart`)

Both samples use the exact same spoken words (~15.8–15.9s) and are mastered to ~`-16 LUFS` / `<= -1 dBTP`:

| Sample | Duration | Gen Time | Integrated Loudness | True Peak | File |
|---|---|---|---|---|---|
| `A_kokoro_baseline` | 15.80 s | 10.346 s | `-16.17 LUFS` | `-1.5 dBTP` | `sample_A_kokoro_baseline_mastered.wav` |
| `B_kokoro_directed` (conversational punctuation) | 15.88 s | 3.927 s | `-16.32 LUFS` | `-1.5 dBTP` | `sample_B_kokoro_directed_mastered.wav` |

---

## 4. Reusable Local SFX & Ambient Music Library

Stored in `experimental/motion_poc/sfx/` (100% original locally synthesized DSP assets, CC0 / royalty-free, 24 kHz mono PCM, indexed in `manifest.json`):

- `tap.wav` — UI button tap
- `packet_whoosh.wav` — request/response packet travel
- `transition.wav` — layout / scene transition
- `db_insert.wav` — database record write
- `success.wav` — HTTP 201 confirmation payoff
- `error.wav` — warning / error cue
- `ambient_bed.wav` — 15s subtle warm ambient bed

---

## 5. Sound-Designed 14s Episode 04 PoC Preview

Built on top of the untouched `experimental/motion_poc/out/episode04_poc_preview.mp4` (1080×1920, 30 fps H.264) with separate tracks and automatic `sidechaincompress` ducking of `ambient_bed.wav` during speech:

- **Dry narration (14s padded):** `poc_dry_narration_14s.wav` (`-16.12 LUFS`, `-1.5 dBTP`)
- **Synced SFX stem (14s):** `poc_sfx_track_14s.wav`
- **Mixed & mastered audio:** `poc_mixed_mastered.wav` (`-16.13 LUFS`, `-1.5 dBTP`)
- **Final sound-designed MP4:** `experimental/motion_poc/out/episode04_poc_sound_designed.mp4` (`14.00s`, H.264 1080×1920 30fps + AAC 24 kHz mono 99 kb/s)

> **Human review required:** Loudness and true-peak measurements confirm technical compliance only. Subjective listening approval is required before adopting the voice phrasing, ducking depth, or SFX balance for full Episode 04 production.
