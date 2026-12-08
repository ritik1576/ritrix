# Final Voice Quality and Audio Artifact Investigation

**Date:** 2026-12-04
**Baseline:** Sample B (`sample_B_single_raw.wav`, OmniVoice `k2-fsa/OmniVoice`, profile `2d90f02a`, single 843-char request, `speed: 0.85`)

## 1. Root-Cause Findings

1. **60 Hz hum (+11.6–13.6 dB) and 120 Hz harmonic (+2.8–3.0 dB in quiet frames):**
   - **Origin:** Present in the **original root reference MP3** (`ElevenLabs_2026-11-25T06_59_16_Lyan - Female Genuine Casual Ads_pvc_s50_sim100_v4.mp3`, `+12.43 dB` 60 Hz excess in quiet frames) and in VoiceStudio profile **`2d90f02a.wav`** (`+13.55 dB` 60 Hz excess).
   - **Propagation:** OmniVoice cloned this 60 Hz hum into both Sample A (`+12.63 dB`) and Sample B (`+11.63 dB`). `normalize_audio.py` did not create it, only raised overall gain by `+3.50 dB`.
2. **Sharp transients (`22.94s`, `25.28s`, `37.03s`, `54.81s`):**
   - **Origin:** **OmniVoice's neural vocoder / internal synthesis** (`sample_A_raw` had `1,991` sample jumps `> 0.20`, `sample_B_raw` had `1,025`, whereas `2d90f02a.wav` had `0`). Mastering amplified peak `maxSampleDiff` from `0.5253` to `0.7221`.
3. **Inserted `"Do it."` phrases (5×) and internal segmentation:**
   - **Origin:** `openai_compat.py` (`/v1/audio/speech` with `response_format="wav"`) sends the entire 843-char string to `omnivoice`'s `model.generate()` in one call (bypassing `chunked_tts.py`). The five `"Do it."` insertions (confirmed audible by owner listening) and `PostgreSQL` / `Payment` mispronunciations originate inside OmniVoice's internal generation/reference conditioning.

## 2. Objective Comparison (Reference vs. Raw vs. Mastered vs. Refined)

| Asset | RMS (dBFS) | Peak (dBFS) | 5th-Pct Noise Floor (dBFS) | Quiet 60 Hz Excess (dB) | Quiet 120 Hz Excess (dB) | Speech 250–1k Hz (dB) | Speech 4–8 kHz (dB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Root Reference (24 kHz)** | -23.02 | -3.71 | -57.93 | +12.43 | +0.48 | -24.34 | -43.22 |
| **Cleaned Reference (60/120 Hz notch)** | -23.03 | -3.70 | -66.84 | +2.42 | -0.51 | -24.34 | -43.22 |
| **Profile `2d90f02a.wav` (44.1 kHz)** | -23.78 | -5.48 | -57.85 | +13.55 | -3.34 | -25.47 | -41.49 |
| **Sample A Raw (chunked)** | -19.75 | -1.91 | -57.24 | +12.63 | +2.95 | -21.05 | -37.85 |
| **Sample B Raw (single)** | -20.30 | -2.06 | -56.42 | +11.63 | +2.79 | -21.55 | -38.82 |
| **Sample B Mastered (uncleaned)** | -16.88 | -1.76 | -52.93 | +11.63 | +2.79 | -18.12 | -35.35 |
| **Sample B Refined Mastered (notch + de-click)** | -16.91 | -1.80 | -59.06 | +2.30 | -0.89 | -18.15 | -35.42 |

- **Loudness (`sample_B_refined_mastered.wav`):** `-16.38 LUFS`, `-1.50 dBTP` (within `-16 LUFS` / `<= -1 dBTP` target; limiter reduction dropped from `3.20 dB` to `1.89 dB`).
- **Artifacts NOT resolved by post-processing:** The five audible `"Do it."` insertions, `"Pommit"` / `"PostgreSQL"` pronunciation errors, and multi-sample vocoder transients (`25.28s`, `54.81s`) originate in OmniVoice and require either a cleaned/verified reference profile re-synthesis or an alternative TTS model.

## 3. Qwen3-TTS 0.6B Base MLX Status

- Per VoiceStudio's live `/engines/tts` and `VOICE_QUALITY_UPGRADE.md`, `mlx-community/Qwen3-TTS-12Hz-0.6B-Base-8bit` is **not installed** and its live license record remains `readiness: not_verified` (component closure, artifact manifest, terms, and upstream access unresolved). No provenance or licensing safeguard was bypassed.

## 4. Deliverables for Final Listening

- **Cleaned reference copy (original MP3 preserved untouched):** `reference_lyan_cleaned_60hz_notch.wav`
- **Refined Sample B comparison WAV:** `sample_B_refined_mastered.wav` (mastering report: `sample_B_refined_mastering.json`)
- **Baseline Sample B WAVs:** `sample_B_single_raw.wav`, `sample_B_single_mastered.wav`
