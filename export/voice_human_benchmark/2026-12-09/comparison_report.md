# RITRIX — Human Performance & Voice Identity Benchmark Report

**Date:** 2026-12-09  
**Hardware:** Apple M1, 16 GB unified memory  
**Isolated Runtime:** `seed_vc_venv` (`torch 2.10.0`, `mps: True`), `Plachtaa/seed-vc` (GPL-3.0)  
**Production Fallback:** Kokoro `af_heart` (`engine/voice/.env` and animation engine untouched)

---

## 1. Target Voice Selection & License Verification

All target references were selected from `kyutai/tts-voices` (`323332d33f99`) with verified commercial and voice-conditioning permissions (explicitly avoiding CC-BY-NC datasets such as `expresso/` and `ears/`):

- **Female Target (Sample B):** `alba-mackenna/casual.wav` — **CC-BY-4.0** (*"Casual: Very casual flavour dialogue"*, `9.98 s`, median F0 `127.8 Hz`). Warm, youthful, conversational delivery.
- **Male Target (Sample C):** `vctk/p259_023_enhanced.wav` — **CC-BY-4.0** (`11.21 s`, median F0 `114.3 Hz`). Selected over deeper 80–85 Hz voices (`p254` at `80.1 Hz`, `Butter` at `84.8 Hz`) to match a youthful, approachable software-engineer tone close to the original human pitch (`122.8 Hz`).

---

## 2. F0-Conditioned vs. Non-F0-Conditioned Conversion

Per `seed_vc_repo/inference.py` and `README.md`:
- **`--f0-condition False`** (`DiT_seed_v2_uvit_whisper_small_wavenet_bigvgan_pruned.pth`, 22.05 kHz) is Seed-VC's recommended speech-to-speech mode: it extracts Whisper semantic/prosodic features and synthesizes natural target-speaker F0 contours while preserving exact timing (`--length-adjust 1.0`), pauses, and emphasis, avoiding RMVPE F0-shift metallic artifacts.
- **`--f0-condition True`** (`DiT_seed_v2_uvit_whisper_base_f0_44k_bigvgan_pruned_ft_ema_v2.pth` + `RMVPE`) is intended primarily for singing voice conversion.
- **Settings used for Samples B & C:** `--f0-condition False --diffusion-steps 35 --length-adjust 1.0 --inference-cfg-rate 0.7 --fp16 True`.

---

## 3. Comparison Samples (Dry, Comparable Loudness, No BGM/SFX)

| Sample | Source / Target & License | Duration | Gen Time | Loudness / Peak | File |
|---|---|---|---|---|---|
| **Sample A — Original Human** | `uploaded_media_1796804929986.m4a` (`4.30s–28.50s` trim, `80 Hz` high-pass, BS.1770 norm) | `24.149 s` | — | `-17.30 LUFS` / `-1.50 dBTP` | [sample_A_original_human.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_human_benchmark/2026-12-09/sample_A_original_human.wav) |
| **Sample B — Female Converted** | Seed-VC -> `alba-mackenna/casual.wav` (`CC-BY-4.0`) | `24.149 s` | `208.81 s` | `-16.30 LUFS` / `-1.50 dBTP` | [sample_B_female_converted.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_human_benchmark/2026-12-09/sample_B_female_converted.wav) |
| **Sample C — Male Converted** | Seed-VC -> `vctk/p259_023_enhanced.wav` (`CC-BY-4.0`) | `24.149 s` | `213.50 s` | `-16.45 LUFS` / `-1.50 dBTP` | [sample_C_male_converted.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_human_benchmark/2026-12-09/sample_C_male_converted.wav) |
| **Baseline — Kokoro `af_heart`** | `mlx-community/Kokoro-82M-bf16` (`Apache-2.0`), `speed=0.83` | `21.85 s` | `9.52 s` | `-16.41 LUFS` / `-1.50 dBTP` | [kokoro_af_heart_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/kokoro_af_heart_baseline_dry.wav) |

---

## 4. Transcript Verification (`faster-whisper base.en`)

All three human/converted samples preserved the full performance from `"Wait, what actually happens..."` through `"confirmed"` with identical `24.149 s` timing. Note that Whisper transcribed `sample_C_male_converted.wav` (`"checks the details... send the response back"`) slightly more cleanly than `sample_B_female_converted.wav` (`"seeks the details... send the response bell"`), likely due to cross-gender phonetic shift.

> **Human listening required:** Please listen to Samples A, B, C, and the Kokoro baseline to select the final RITRIX narrator identity based on naturalness, warmth, engagement, and brand fit.
