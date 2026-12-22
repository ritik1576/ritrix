# Episode 04 — Dry Voice Performance Comparison (A vs. B vs. C)

**Date:** 2026-12-08  
**Hardware:** Apple M1, 16 GB unified memory  
**VoiceStudio Backend:** `http://127.0.0.1:3900` (`mlx-audio`, `omnivoice` v0.5.8)

---

## 1. Model & License Verification

- **Kokoro 82M (`mlx-community/Kokoro-82M-bf16`):** Apache-2.0, installed, Apple Silicon (`darwin-arm64`).
- **Qwen3-TTS 1.7B VoiceDesign 4-bit (`mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit`):** Apache-2.0 (`cardData.license: apache-2.0`), Apple Silicon (`darwin-arm64`, 1.4 GB 4-bit quantized), installed and verified on this machine. VoiceStudio's static registry marks `readiness: "not_verified"` with `enforcement: "disclosure_only"` (not a runtime block).

---

## 2. Shared Spoken Script (44 Words)

> *"Ever wonder what actually happens when you tap Place Order? Your app sends an API request to the server. The server validates your cart, saves the order in the database, and sends back an HTTP 201 Created response — turning your tap into a confirmed order."*

Covers all four stages: **request** -> **processing + database** -> **response** -> **confirmation**.

---

## 3. Dry Narration Comparison (No Music, No SFX, No Artificial Pitch/Effects)

All three samples are normalized only for comparable loudness (~`-16 LUFS`, `-1.5 dBTP` ceiling) via `engine/voice/normalize_audio.py`:

| Sample | Model & Config | Duration | Gen Time | Loudness | True Peak | File |
|---|---|---|---|---|---|---|
| **A. Kokoro Baseline** | `mlx-community/Kokoro-82M-bf16`, `voice="af_heart"`, `speed=0.83`, plain punctuation | `19.62 s` | `4.48 s` | `-16.20 LUFS` | `-1.50 dBTP` | [sample_A_kokoro_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_expressive_benchmark/2026-12-08/abc_comparison/sample_A_kokoro_baseline_dry.wav) |
| **B. Kokoro Optimized** | `mlx-community/Kokoro-82M-bf16`, `voice="af_heart"`, beat speeds `[0.90, 0.88, 0.88]`, 220 ms beat pauses, `A-P-I` / `H-T-T-P two-oh-one` pronunciation + ellipsis/comma/dash phrasing | `18.35 s` | `3.70 s` | `-16.39 LUFS` | `-1.50 dBTP` | [sample_B_kokoro_optimized_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_expressive_benchmark/2026-12-08/abc_comparison/sample_B_kokoro_optimized_dry.wav) |
| **C. Qwen3-TTS VoiceDesign** | `mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit`, `speed=1.0`, expressive `instruct` (warm, confident, curious software engineer teaching a beginner) | `20.24 s` | `20.92 s` | `-16.08 LUFS` | `-1.50 dBTP` | [sample_C_qwen3_voicedesign_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_expressive_benchmark/2026-12-08/abc_comparison/sample_C_qwen3_voicedesign_dry.wav) |

---

## 4. Next Steps After Selection

1. **Human listening review:** Listen to Samples A, B, and C dry WAVs to select the most natural, warm, human-like delivery (loudness metrics alone do not measure expression).
2. **Animation sync & word alignment:** Once you select the preferred model/direction, we will tighten the script/pacing to match the 14s Episode 04 animation events cleanly (without dead silence) and generate actual word alignment from the selected narration.
