# RITRIX — Human Speech Generation Research & Listening Comparison

**Date:** 2026-12-08  
**Hardware:** Apple M1, 16 GB unified memory  
**Runtime:** Isolated Python 3.11 + `mlx-audio 0.6.10` (`tts_bench_venv`; production `engine/`, `engine/voice/.env`, and VoiceStudio untouched)

---

## 1. Fixed Benchmark Script (Dry Narration Only)

> *"Wait. What actually happens when you tap Place Order?*  
> *Your phone sends a request to the server.*  
> *But here's the interesting part. Your phone doesn't process the entire order.*  
> *The server checks the details, saves your order, and sends a response back.*  
> *And that's how your app knows the order is confirmed."*

All samples are dry mono WAVs normalized only for comparable playback loudness (~`-16 LUFS`, `-1.5 dBTP` ceiling) with no BGM, SFX, EQ, or artificial pitch effects.

---

## 2. Verified Models, Revisions & Licenses

| Candidate | Checkpoint & Exact Revision | Upstream Repo & License | Voice / Usage Rights |
|---|---|---|---|
| **Fallback (Kokoro)** | `mlx-community/Kokoro-82M-bf16` (`a71e4d38b236d968966a2002c4c895dbd12b1c3c`) | Apache-2.0 | Built-in preset `af_heart` |
| **Candidate 1 (Ming-3.0)** | `mlx-community/Ming-3.0-tts-0.5B-bf16` (`283b3c342c6fb69a7a87832c97f9799567efe05d`) | `inclusionAI/Ming-3.0-tts-0.5B` (`ffd36ab5764c`, MIT) | Built-in English female preset `US_Emma` |
| **Candidate 2 (Chatterbox)** | `mlx-community/chatterbox-fp16` (`4923fcca09086356aeab5191a2348c5a17a23694`, `apache-2.0`) | `ResembleAI/chatterbox` (`5bb1f6ee58e5`, MIT) | Built-in default conditionals (`conds.safetensors`) |

### Verified Control Support in `mlx-audio 0.6.10`
- **Ming-3.0 (`bailingmm.py`):** Passing both `voice="US_Emma"` and `instruct=...` raises `ValueError("Pass either voice or instruct, not both")`. To keep the same speaker (`US_Emma`) while applying emotion, pass `voice=None`, `instruct=ming3_instruction(ip="US_Emma", emotion="高兴")`, and `use_zero_spk_emb=True`. Native output is `44100 Hz` (resampled to `48000 Hz` solely for BS.1770 LUFS metering).
- **Regular Chatterbox (`chatterbox.py`):** Native `exaggeration` and `cfg_weight` controls are supported on Apple Silicon MLX (`24000 Hz`).

---

## 3. Measured Benchmark Results

| Sample | Config | Duration | Load / Gen Time | Peak MLX Mem | Loudness / True Peak | Dry WAV |
|---|---|---|---|---|---|---|
| **Kokoro `af_heart` (fallback)** | `speed=0.83` | `21.85 s` | `0.50 s` / `9.88 s` | `1485.8 MB` | `-16.42 LUFS` / `-1.50 dBTP` | [kokoro_af_heart_baseline_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/kokoro_af_heart_baseline_dry.wav) |
| **Ming-3.0 Neutral** | `voice="US_Emma"`, `speed=1.0` | `17.70 s` | `7.59 s` / `45.91 s` | `3076.2 MB` | `-16.22 LUFS` / `-1.50 dBTP` | [ming3_US_Emma_neutral_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/ming3_US_Emma_neutral_dry.wav) |
| **Ming-3.0 Expressive** | `ip="US_Emma"`, `emotion="高兴"`, `use_zero_spk_emb=True` | `17.10 s` | (loaded) / `74.68 s` | `3062.6 MB` | `-16.42 LUFS` / `-1.50 dBTP` | [ming3_US_Emma_expressive_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/ming3_US_Emma_expressive_dry.wav) |
| **Chatterbox Neutral** | `exaggeration=0.5`, `cfg_weight=0.5`, `conds.safetensors` | `13.36 s` | `3.52 s` / `64.74 s` | `4743.3 MB` | `-16.80 LUFS` / `-1.50 dBTP` | [chatterbox_neutral_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/chatterbox_neutral_dry.wav) |
| **Chatterbox Conversational** | `exaggeration=0.65`, `cfg_weight=0.4`, `conds.safetensors` | `11.88 s` | (loaded) / `42.91 s` | `4690.8 MB` | `-16.70 LUFS` / `-1.50 dBTP` | [chatterbox_conversational_dry.wav](file:///Users/mindshine/Desktop/ritworkspace/test/export/voice_research_benchmark/2026-12-08/chatterbox_conversational_dry.wav) |

> **Human listening required:** Objective metrics confirm runtime stability, memory fit (both run well inside 16 GB unified memory), and matched loudness (`-16.2` to `-16.8 LUFS`). Subjective evaluation of naturalness, conversational rhythm, emphasis, pronunciation, speaker consistency, and audible artifacts requires listening to the five dry WAVs above.

---

## 4. Alternative Approach: Speech-to-Speech (`seed-vc`)

- **Repository & License:** `github.com/Plachtaa/seed-vc` — **GPL-3.0** (strong copyleft if bundled/redistributed; safe for internal offline asset generation if scripts/outputs remain separate, though legal review is advised for commercial pipelines).
- **Apple Silicon Support:** Supported via PyTorch **MPS** (`requirements-mac.txt`, `torch.backends.mps.is_available()`).
- **Prosody & Expression:** Zero-shot voice conversion transfers target timbre while preserving the source recording's **exact timing, pauses, emphasis, and emotional inflection**. A genuine human performance is required as input; use only an authorized target voice (e.g., an approved synthetic preset or a consented voice actor).
- **Minimal Local Recording Workflow (if chosen):**
  1. Record the script in a quiet room at `48 kHz` / `24-bit` mono WAV (natural educator delivery, ~6–12 in from mic).
  2. Trim leading/trailing room noise and normalize gently to `-18 LUFS` (no heavy processing).
  3. Run `seed-vc` offline on `mps` with an authorized target voice reference.
  4. Review converted output for phrasing preservation and conversion artifacts before mastering to `-16 LUFS`.

---

## 5. Candidate 3 (Pocket TTS)

Deferred per instructions (*"Start with Ming and regular Chatterbox. Proceed to Pocket TTS only if those are unsuitable"*). If neither Ming-3.0 nor Chatterbox meets your quality bar after listening, we can benchmark `pocket_tts` (already present in `mlx-audio 0.6.10`) with a commercially licensed voice reference next.
