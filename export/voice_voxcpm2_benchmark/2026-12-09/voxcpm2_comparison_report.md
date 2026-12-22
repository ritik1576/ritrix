# RITRIX — Automated Expressive TTS Benchmark: VoxCPM2-8bit

**Date:** 2026-12-09  
**Hardware:** Apple M1, 16 GB unified memory  
**Isolated Runtime:** `tts_bench_venv` (`mlx-audio 0.6.10`, Python 3.11)  
**Production Fallback:** Kokoro `af_heart` (`engine/voice/.env` and animation engine untouched)

---

## 1. Model, Runtime & Reusable Voice Profile

- **Model:** `mlx-community/VoxCPM2-8bit` (`d52725898a06`), quantized from `openbmb/VoxCPM2` (`7936080b4116`) — **Apache-2.0**.
- **Supported Controls Verified (`voxcpm2.py`):** Supports simultaneous **reference-based voice cloning (`ref_audio`)** and **natural-language style/emotion instruction (`instruct`)** at **48,000 Hz** native sample rate.
- **Reusable Voice Profile (`voice_profile.json`):**
  - **Reference Audio:** `kyutai/tts-voices/alba-mackenna/casual.wav` (`323332d33f99`, **CC-BY-4.0**, commercial-safe with attribution; *"Casual: Very casual flavour dialogue"*).
  - **Style Instruction:** *"Warm, confident, conversational young software engineer explaining a technical concept to a beginner; curious opening, natural rhythm, clear emphasis on key technical terms, friendly conclusion"*
  - **Generation Config:** `cfg_value=2.0`, `inference_timesteps=10`
- **Secondary Candidate (CosyVoice 3):** Not installed or run, as VoxCPM2-8bit succeeded cleanly on Apple M1 (16 GB) with full reference + instruction support.

---

## 2. Two-Script Benchmark (Dry, Comparable Loudness, No BGM/SFX)

| Sample | Duration & Rate | Gen Time | Peak MLX Mem | Loudness / Peak | Transcript Check (`faster-whisper`) | File |
|---|---|---|---|---|---|---|
| **VoxCPM2 — Script 1** (Fixed Episode 04 benchmark) | `15.68 s` (`202.8 WPM`, 53 words) | `65.04 s` | `7223.7 MB` | `-16.00 LUFS` / `-1.63 dBTP` | 100% word-for-word accurate | [voxcpm2_script1_place_order_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_voxcpm2_benchmark/2026-12-09/voxcpm2_script1_place_order_dry.wav) |
| **VoxCPM2 — Script 2** (New topic & words: caching) | `14.56 s` (`185.4 WPM`, 45 words) | `83.75 s` | `6930.6 MB` | `-16.00 LUFS` / `-1.59 dBTP` | 100% word-for-word accurate | [voxcpm2_script2_caching_new_words_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_voxcpm2_benchmark/2026-12-09/voxcpm2_script2_caching_new_words_dry.wav) |
| **Fallback — Kokoro `af_heart`** (Baseline on Script 1) | `21.85 s` (`speed=0.83`) | `9.52 s` | `1485.8 MB` | `-16.41 LUFS` / `-1.50 dBTP` | 100% accurate | [kokoro_af_heart_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/kokoro_af_heart_baseline_dry.wav) |

*Note: `mlx-community/VoxCPM2-8bit` model load time on cold start was `150.96 s`.*

---

## 3. Next Step

Please listen to **Script 1** (`voxcpm2_script1_place_order_dry.wav`) and **Script 2** (`voxcpm2_script2_caching_new_words_dry.wav`) alongside the **Kokoro `af_heart`** baseline to evaluate naturalness, conversational warmth, emphasis, and speaker consistency across unseen words. If VoxCPM2 does not deliver a clear improvement over Kokoro to your ear, we will retain Kokoro `af_heart` as planned.
