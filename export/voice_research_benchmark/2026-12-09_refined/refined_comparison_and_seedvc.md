# RITRIX — Refined Ming-3.0, Chatterbox Validation & Seed-VC Workflow

**Date:** 2026-12-09  
**Hardware:** Apple M1, 16 GB unified memory  
**Production Fallback:** Kokoro `af_heart` (`engine/voice/.env` unchanged)

---

## 1. Chatterbox Transcript & Pacing Investigation

- **Transcript verification (`faster-whisper base.en`):** Both prior Chatterbox samples (`13.36 s` at `cfg_weight=0.5 / exaggeration=0.5` and `11.88 s` at `cfg_weight=0.4 / exaggeration=0.65`) contained **all 52 words** of the benchmark script — no sentences were skipped or truncated.
- **Why it was so fast (234–263 WPM):**
  1. `mlx_audio/tts/models/chatterbox/chatterbox.py` (line 800) explicitly ignores `speed` (`speed: Ignored (Chatterbox doesn't support speed adjustment)`).
  2. Line 73 collapses `\n\n` paragraph breaks into single spaces (`" ".join(text.split())`), eliminating natural paragraph pauses.
  3. Lowering `cfg_weight` to `0.4` while raising `exaggeration` to `0.65` accelerates speaking cadence.
- **Mitigation tested:** Raising `cfg_weight=0.75` (`exaggeration=0.55`) and generating per paragraph with `250 ms` transition pauses slowed delivery to `15.76 s` (`198.0 WPM` overall), with all 52 words verified intact.

---

## 2. Two Additional Dry Comparison Samples

Both samples use the exact same 52-word benchmark script, dry output (no BGM, no SFX, no audio effects), normalized to comparable loudness (~`-16 LUFS`, `-1.50 dBTP`) via `engine/voice/normalize_audio.py`:

| Sample | Model & Config | Duration & Rate | Gen Time & Peak MLX | Loudness / Peak | Transcript Check | File |
|---|---|---|---|---|---|---|
| **1. Ming-3.0 `US_Emma` Conversational Slow** | `mlx-community/Ming-3.0-tts-0.5B-bf16`, `US_Emma`, `style="warm, curious, friendly software engineer teaching a beginner, conversational rhythm, clear word emphasis"`, `speed="慢速"`, `220 ms` paragraph pauses | `19.88 s` (`156.9 WPM`) | `30.38 s` / `3050.9 MB` | `-16.12 LUFS` / `-1.50 dBTP` | 52/52 words verified (`faster-whisper`) | [ming3_US_Emma_conversational_slow_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-09_refined/ming3_US_Emma_conversational_slow_dry.wav) |
| **2. Chatterbox Paced** | `mlx-community/chatterbox-fp16`, default authorized voice (`conds.safetensors`), `exaggeration=0.55`, `cfg_weight=0.75`, `250 ms` paragraph pauses | `15.76 s` (`198.0 WPM`) | `37.36 s` / `3836.5 MB` | `-16.44 LUFS` / `-1.50 dBTP` | 52/52 words verified (`faster-whisper`) | [chatterbox_paced_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-09_refined/chatterbox_paced_dry.wav) |

---

## 3. Isolated Seed-VC Environment & Human-Performance Workflow (Apple Silicon)

- **Environment verified:**
  - Repo: `/Users/mindshine/.gemini/antigravity/brain/19a926c5-d9e1-4af8-8993-2338e5ebe81b/scratch/seed_vc_repo` (`Plachtaa/seed-vc`, GPL-3.0)
  - Venv: `/Users/mindshine/.gemini/antigravity/brain/19a926c5-d9e1-4af8-8993-2338e5ebe81b/scratch/seed_vc_venv` (`torch 2.10.0`, `mps: True`, `inference.py --help` verified)
- **Minimal Human Recording -> Seed-VC Workflow:**
  1. **Record dry human performance:** Speak naturally in a quiet room (15–20 cm off-axis) with real curiosity, pauses, and word emphasis; save as WAV/M4A.
  2. **Prepare 24 kHz mono source & authorized target reference** (e.g., an MIT/Apache-2.0 voice such as Ming `US_Emma`, Chatterbox default, or your own clean voice clip — never an unauthorized speaker):
     ```bash
     ffmpeg -i human_take.m4a -ac 1 -ar 24000 source_human.wav
     ```
  3. **Run offline Seed-VC conversion on MPS** (preserves source rhythm, pauses, and intonation via `--length-adjust 1.0`, `--f0-condition False` for speech):
     ```bash
     HF_HUB_DISABLE_XET=1 /Users/mindshine/.gemini/antigravity/brain/19a926c5-d9e1-4af8-8993-2338e5ebe81b/scratch/seed_vc_venv/bin/python \
       /Users/mindshine/.gemini/antigravity/brain/19a926c5-d9e1-4af8-8993-2338e5ebe81b/scratch/seed_vc_repo/inference.py \
       --source source_human.wav \
       --target authorized_target_ref.wav \
       --output ./seedvc_out \
       --diffusion-steps 25 \
       --length-adjust 1.0 \
       --inference-cfg-rate 0.7 \
       --f0-condition False \
       --fp16 True
     ```
  4. **Loudness match** with `engine/voice/normalize_audio.py` before listening comparison.

---

## 4. Next Step

Please listen to the two refined samples above. If neither feels sufficiently human, record a quick 15–20s natural human take of the benchmark script and we can run the **Seed-VC** comparison immediately using an authorized target voice.
