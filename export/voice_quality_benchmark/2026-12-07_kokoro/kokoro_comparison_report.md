# Kokoro-82M-bf16 Voice Evaluation Report

**Date:** 2026-12-07
**Engine / Checkpoint:** `mlx-audio` (`mlx-community/Kokoro-82M-bf16`, `speed: 0.95`, `language: en`, `seed: 42`)
**Script:** `export/voice_quality_benchmark/2026-12-01/narration.txt` (843 chars, 124 words)

## 1. Model & License Verification
- **Checkpoint:** `mlx-community/Kokoro-82M-bf16` (0.15 GB, Apple Silicon `darwin-arm64`, `mlx 0.32.4`).
- **License:** Upstream Apache 2.0 (`license_acceptance.required: false`); VoiceStudio's draft registry (`2026-10-09.draft1`) marks `readiness: "not_verified"` (`enforcement: "disclosure_only"`).
- **Voice Rights:** Built-in Kokoro preset packs (`af_heart`, `af_bella`, `af_nicole`, `bf_emma`); no third-party voice cloning reference used.

## 2. Objective Comparison (Target: 125–140 WPM, ~-16 LUFS, <= -1 dBTP)

| Voice | Gen Time | Duration | WPM | Noise Floor (5th pct) | 60 Hz Excess | Joins / Clips | Mastered LUFS / dBTP | ASR Highlights |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| **`af_heart`** | 10.35s | 56.99s | **130.56** | -77.97 dBFS | +0.91 dB | 0 / 0 | -16.34 / -1.50 | Zero hallucinations; `PostgreSQL` (2/2), `idempotency`, `SLI`, `SLO` exact; `Redis speeds` -> `Redespeeds` |
| **`af_bella`** | 11.32s | 59.20s | **125.68** | -78.61 dBFS | -0.47 dB | 0 / 0 | -16.43 / -1.50 | Zero hallucinations; `PostgreSQL` (2/2), `idempotency`, `SLI`, `SLO` exact; `Redis speeds` -> `Reduce speeds` |
| **`af_nicole`** | 20.10s | 89.93s | 82.73 | -78.73 dBFS | -2.90 dB | 0 / 0 | -17.69 / -1.50 | Too slow (82.73 WPM); missed `Payment` in ASR; `Redis speeds` -> `RIDI speeds` |
| **`bf_emma`** | 10.84s | 52.43s | 141.89 | -82.00 dBFS | -0.03 dB | 0 / 0 | -16.49 / -1.50 | Slightly fast (would hit ~134 WPM at `0.90`); `PostgreSQL` (2/2) exact; `Redis speeds` -> `Redespeeds` |

## 3. Mastered Listening Copies
- `kokoro_af_heart_mastered.wav` (`kokoro_af_heart_raw.wav`)
- `kokoro_af_bella_mastered.wav` (`kokoro_af_bella_raw.wav`)
- `kokoro_af_nicole_mastered.wav` (`kokoro_af_nicole_raw.wav`)
- `kokoro_bf_emma_mastered.wav` (`kokoro_bf_emma_raw.wav`)

*Note: Objective metrics and Whisper ASR do not replace human listening. Please listen to the mastered WAVs above (especially `af_heart`, `af_bella`, and `bf_emma`) to select your preferred voice—or let me know if you want to proceed to the secondary Qwen3-TTS VoiceDesign evaluation.*
