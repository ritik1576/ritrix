# RITRIX — Final VoxCPM2 Narrator Selection Report

**Date:** 2026-12-09  
**Hardware:** Apple M1, 16 GB unified memory  
**Runtime:** `mlx-community/VoxCPM2-8bit` (`d52725898a06`, base `openbmb/VoxCPM2` `7936080b4116`, **Apache-2.0**) in isolated `tts_bench_venv` (`mlx-audio 0.6.10`)  
**Production Fallback:** Kokoro `af_heart` (`engine/voice/.env` and animation engine untouched)

---

## 1. Shared Benchmark Script (53 Words)

> *"Wait. What actually happens when you tap Place Order? Your phone sends a request to the server. But here's the interesting part — your phone doesn't process the entire order. The server checks the details, saves your order, and sends a response back. And that's how your app knows the order is confirmed."*

---

## 2. Three Final Narrator Candidates (Dry, 48 kHz, Comparable Loudness)

| Candidate | Reference & License | Attribution Required? | Duration & Rate | Median F0 | Gen Time / Peak MLX | Loudness / Peak | Transcript (`faster-whisper`) | File |
|---|---|---|---|---|---|---|---|---|
| **1. Alba Female (Paced)** | `kyutai/tts-voices/alba-mackenna/casual.wav` (`323332d33f99`), **CC-BY-4.0** | Yes (Alba MacKenna / Kyutai) | `18.08 s` (`175.9 WPM`) | `154.3 Hz` | `38.28 s` / `7858.9 MB` | `-16.07 LUFS` / `-1.50 dBTP` | 100% accurate | [voxcpm2_candidate1_alba_paced.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_voxcpm2_final/2026-12-09/voxcpm2_candidate1_alba_paced.wav) |
| **2. Warm Youthful Male Engineer** | `kyutai/tts-voices/vctk/p259_023_enhanced.wav` (`323332d33f99`), **CC-BY-4.0** | Yes (VCTK p259 / Kyutai) | `17.12 s` (`185.7 WPM`) | `140.8 Hz` | `62.77 s` / `7609.3 MB` | `-16.12 LUFS` / `-1.50 dBTP` | 100% accurate | [voxcpm2_candidate2_male_engineer.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_voxcpm2_final/2026-12-09/voxcpm2_candidate2_male_engineer.wav) |
| **3. Energetic Female Educator (Original Voice Design)** | Original synthetic Voice Design (`ref_audio=None`), **Apache-2.0** | **No** (no third-party voice ref) | `16.32 s` (`194.9 WPM`) | `199.9 Hz` | `57.44 s` / `7392.0 MB` | `-16.25 LUFS` / `-1.50 dBTP` | 100% accurate | [voxcpm2_candidate3_female_energetic.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_voxcpm2_final/2026-12-09/voxcpm2_candidate3_female_energetic.wav) |
| **Fallback: Kokoro `af_heart`** | `mlx-community/Kokoro-82M-bf16`, **Apache-2.0** (`speed=0.83`) | No | `21.85 s` (`145.5 WPM`) | — | `9.52 s` / `1485.8 MB` | `-16.41 LUFS` / `-1.50 dBTP` | 100% accurate | [kokoro_af_heart_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/kokoro_af_heart_baseline_dry.wav) |

---

## 3. Notes on Pacing & Attribution

- **Pacing:** Without inserting artificial fixed silences, native `instruct` pacing slowed Alba from `202.8 WPM` (`15.68 s`) to `175.9 WPM` (`18.08 s`), while Male Engineer (`185.7 WPM`) and Original Female Voice Design (`194.9 WPM`) deliver brisk, conversational short-form pacing.
- **Commercial Rights & Attribution:**
  - **Candidates 1 & 2** are commercial-safe under **CC-BY-4.0** (attribution in video description/credits).
  - **Candidate 3** uses VoxCPM2's **Apache-2.0** original Voice Design with zero third-party speaker reference, requiring no speaker attribution.

> **Final Selection:** Listen to Candidates 1, 2, 3, and the Kokoro `af_heart` baseline. If one clearly beats Kokoro in naturalness and engagement, we can lock its profile for Episode 04; otherwise, we retain Kokoro `af_heart`.
