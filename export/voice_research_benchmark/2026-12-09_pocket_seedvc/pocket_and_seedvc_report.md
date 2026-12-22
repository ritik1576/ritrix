# Pocket TTS Sample & Seed-VC Human-Performance Readiness

**Date:** 2026-12-09  
**Hardware:** Apple M1, 16 GB unified memory  
**Production Fallback:** Kokoro `af_heart` (`engine/voice/.env` untouched)

---

## 1. Pocket TTS (`kyutai-labs/pocket-tts`)

- **Model & License:** `mlx-community/pocket-tts` (`cbf71d5f6657`, base `kyutai/pocket-tts` `64d365c78d35`) — **CC-BY-4.0** (commercial-safe with attribution).
- **Voice Selection & License Verification (`kyutai/tts-voices` `323332d33f99`):**
  - Excluded `expresso/` (e.g. `cosette`) and `ears/` (e.g. `jean`) because both are **CC-BY-NC** (non-commercial only).
  - Selected **`alba`** (`alba-mackenna/casual.wav`) — **CC-BY-4.0**, documented as *"Casual: Very casual flavour dialogue"* (conversational female delivery, not announcer or audiobook).
- **Measured Result (Fixed 52-Word Script, Dry, Comparable Loudness):**
  - **Duration / Rate:** `16.08 s` (`194.0 WPM`)
  - **Sample Rate:** `24000 Hz`
  - **Load / Gen Time:** `18.19 s` / `18.12 s`
  - **Peak MLX Memory:** `794.9 MB`
  - **Loudness / True Peak:** `-16.07 LUFS` / `-1.50 dBTP`
  - **Transcript Check (`faster-whisper base.en`):** 52/52 words verified intact.
  - **Audio File:** [pocket_tts_alba_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-09_pocket_seedvc/pocket_tts_alba_dry.wav)

---

## 2. Seed-VC (`Plachtaa/seed-vc`, GPL-3.0, Apple Silicon MPS)

- **Status:** Isolated MPS environment (`seed_vc_venv`, `torch 2.10.0`, `mps: True`) and conversion script ([run_seedvc_human.py](file:///Users/mindshine/.gemini/antigravity/brain/19a926c5-d9e1-4af8-8993-2338e5ebe81b/scratch/run_seedvc_human.py)) are ready.
- **No synthetic TTS source used:** Per your instruction, no Seed-VC sample was generated from synthetic TTS.
- **To run the Seed-VC evaluation:** Supply:
  1. A dry **real human recording** of the 52-word benchmark script (`.wav` / `.m4a` / `.mp3`).
  2. An **authorized target speaker reference** (e.g., an MIT/Apache-2.0 or CC-BY-4.0/CC0 voice such as `alba-mackenna/casual.wav`, `voice-donations/` CC0, or your own studio clip).
  - `run_seedvc_human.py` converts both to 24 kHz mono, runs `seed-vc/inference.py` with `--length-adjust 1.0 --f0-condition False --fp16 True` on MPS, and loudness-matches the output to `-16 LUFS` / `-1.5 dBTP` for direct listening comparison against `pocket_tts_alba_dry.wav` and `kokoro_af_heart_baseline_dry.wav`.
