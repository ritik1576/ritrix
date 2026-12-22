# RITRIX — Human Speech Generation Research & Benchmark

**Date:** 2026-12-08  
**Hardware:** Apple M1, 16 GB unified memory  
**Isolated Runtime:** `mlx-audio 0.6.10` (`tts_bench_venv`, Python 3.11) — existing production environment and `engine/voice/.env` untouched.

---

## 1. Fixed Benchmark Script

> *"Wait. What actually happens when you tap Place Order?*  
> *Your phone sends a request to the server.*  
> *But here's the interesting part. Your phone doesn't process the entire order.*  
> *The server checks the details, saves your order, and sends a response back.*  
> *And that's how your app knows the order is confirmed."*

---

## 2. Verified Models, Revisions, Licenses & Controls

| Candidate | Official / MLX Repo & Revision | License | Controls Verified in `mlx-audio 0.6.10` | Voice / Rights |
|---|---|---|---|---|
| **Production Fallback: Kokoro** | `mlx-community/Kokoro-82M-bf16` | Apache-2.0 | `voice="af_heart"`, `speed=0.83` | Built-in `af_heart` |
| **Candidate 1: Ming-3.0 TTS** | `inclusionAI/Ming-3.0-tts-0.5B` (`ffd36ab5764c`) / `mlx-community/Ming-3.0-tts-0.5B-bf16` (`283b3c342c6f`) | MIT | `bailingmm.py`: `voice="US_Emma"` works for neutral (`ming3_instruction(ip="US_Emma")` + `use_zero_spk_emb=True`). Passing both `voice` and `instruct` raises `ValueError`; to keep `US_Emma` + emotion, pass `voice=None`, `instruct=ming3_instruction(ip="US_Emma", emotion="高兴")`, `use_zero_spk_emb=True`. | Built-in English female `US_Emma` |
| **Candidate 2: Chatterbox (Regular)** | `ResembleAI/chatterbox` (`5bb1f6ee58e5`) / `mlx-community/chatterbox-fp16` (`4923fcca0908`) | MIT (upstream) / Apache-2.0 (HF card) | `chatterbox.py` (NOT Turbo): supports `exaggeration` and `cfg_weight` natively on MLX. | Built-in authorized default (`conds.safetensors`) |

---

## 3. Dry Narration Samples & Measured Performance

All samples are dry (no music, no SFX, no noise reduction or EQ/expressive filters), loudness-matched only via `engine/voice/normalize_audio.py` (Ming-3.0 44.1 kHz resampled to 48 kHz for integer-ratio ITU-R BS.1770 metering):

| Sample | Config | Duration | Sample Rate | Load / Gen Time | Peak MLX Mem | Loudness / Peak | File |
|---|---|---|---|---|---|---|---|
| **Kokoro Baseline** | `af_heart`, `speed=0.83` | `21.85 s` | `24000 Hz` | `0.38 s` / `9.52 s` | `1485.8 MB` | `-16.41 LUFS` / `-1.50 dBTP` | [kokoro_af_heart_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/kokoro_af_heart_baseline_dry.wav) |
| **Ming-3.0 Neutral** | `US_Emma`, `speed=1.0` | `17.70 s` | `48000 Hz` (44.1k native) | `7.59 s` / `45.91 s` | `3076.2 MB` | `-16.22 LUFS` / `-1.50 dBTP` | [ming3_US_Emma_neutral_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/ming3_US_Emma_neutral_dry.wav) |
| **Ming-3.0 Expressive** | `US_Emma` + `emotion="高兴"` | `17.10 s` | `48000 Hz` (44.1k native) | — / `74.68 s` | `3062.6 MB` | `-16.42 LUFS` / `-1.50 dBTP` | [ming3_US_Emma_expressive_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/ming3_US_Emma_expressive_dry.wav) |
| **Chatterbox Neutral** | `exaggeration=0.5`, `cfg_weight=0.5` | `13.36 s` | `24000 Hz` | `3.52 s` / `64.74 s` | `4743.3 MB` | `-16.80 LUFS` / `-1.50 dBTP` | [chatterbox_neutral_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/chatterbox_neutral_dry.wav) |
| **Chatterbox Conversational** | `exaggeration=0.65`, `cfg_weight=0.4` | `11.88 s` | `24000 Hz` | `3.52 s` / `42.91 s` | `4690.8 MB` | `-16.70 LUFS` / `-1.50 dBTP` | [chatterbox_conversational_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/chatterbox_conversational_dry.wav) |

---

## 4. Alternative Approach: Speech-to-Speech (`Plachtaa/seed-vc`)

- **License:** **GPL-3.0** (`github.com/Plachtaa/seed-vc`).
- **Apple Silicon Compatibility:** Supported via PyTorch **MPS** (`requirements-mac.txt`, recommended Python 3.10). Runs offline without paid APIs, though slower than CUDA.
- **Behavior:** Preserves genuine human timing, emphasis, curiosity, and sentence transitions from a real human recording while converting vocal timbre to an authorized target voice.
- **Minimal Human Recording Workflow (if TTS still lacks human expression):**
  1. Record a clean, dry take in a quiet room (15–20 cm off-axis, natural conversational emphasis).
  2. Convert to mono 24 kHz WAV (`ffmpeg -i take.m4a -ac 1 -ar 24000 take_dry.wav`).
  3. Run `seed-vc` offline (`device=mps`) using only an **authorized** target voice reference (e.g., an MIT/Apache-2.0 voice or your own studio reference).

---

## 5. Next Step

- **Pocket TTS (`kyutai-labs/pocket-tts`):** Deferred per instructions until you review the Ming-3.0 and Chatterbox samples above.
- Please listen to the 5 dry WAVs to evaluate naturalness, conversational rhythm, emphasis, pronunciation, and artifacts. Based on your listening verdict, we will either adopt the winner, evaluate Pocket TTS next, or test `seed-vc` with a real human take.
