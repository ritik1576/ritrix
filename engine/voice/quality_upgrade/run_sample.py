#!/usr/bin/env python3
"""Generate one unmastered, measured VoiceStudio benchmark WAV."""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import re
import struct
import sys
import time
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "engine" / "voice"))

from voicestudio_tts import request_audio  # noqa: E402


def slug(value: str) -> str:
    value = re.sub(r"[^A-Za-z0-9._-]+", "_", value).strip("._-")
    return value or "voice-sample"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--label", required=True, help="Human-readable candidate label.")
    parser.add_argument("--checkpoint", required=True, help="Exact checkpoint name and revision being tested.")
    parser.add_argument("--model", default="tts-1", help="VoiceStudio API model/backend ID (default: active engine alias tts-1).")
    parser.add_argument("--voice-id", default=os.environ.get("VOICESTUDIO_VOICE_ID", ""))
    parser.add_argument("--script", type=Path, default=Path(__file__).with_name("benchmark_script.txt"))
    parser.add_argument("--out-dir", type=Path, default=Path(__file__).with_name("samples"))
    parser.add_argument("--speed", type=float, default=0.85)
    parser.add_argument("--language", default="English")
    parser.add_argument("--instructions", default=(
        "Calm, conversational technical teaching. Preserve the approved reference "
        "voice identity and natural English pronunciation. Speak clearly without "
        "announcer delivery or exaggerated emphasis."
    ))
    args = parser.parse_args()
    if not args.voice_id:
        parser.error("Set VOICESTUDIO_VOICE_ID to the saved approved profile ID or pass --voice-id.")
    text = args.script.read_text(encoding="utf-8").strip()
    if not text:
        parser.error("Benchmark script is empty.")

    started = time.monotonic()
    raw = request_audio(
        text,
        voice_id=args.voice_id,
        model=args.model,
        speed=args.speed,
        language=args.language,
        instructions=args.instructions,
    )
    elapsed = time.monotonic() - started
    args.out_dir.mkdir(parents=True, exist_ok=True)
    wav_path = args.out_dir / f"{slug(args.label)}.wav"
    wav_path.write_bytes(raw)
    with wave.open(str(wav_path), "rb") as audio:
        params = audio.getparams()
        if params.comptype != "NONE" or params.sampwidth != 2:
            raise SystemExit("Expected uncompressed 16-bit PCM WAV for objective sample measurements.")
        frames = audio.readframes(params.nframes)
    count = len(frames) // 2
    peak = 0
    sum_squares = 0
    for (sample,) in struct.iter_unpack("<h", frames[:count * 2]):
        peak = max(peak, abs(sample))
        sum_squares += sample * sample
    peak_dbfs = 20 * math.log10(peak / 32768) if peak else float("-inf")
    rms = math.sqrt(sum_squares / count) if count else 0
    rms_dbfs = 20 * math.log10(rms / 32768) if rms else float("-inf")
    duration = params.nframes / params.framerate if params.framerate else 0
    words = len(re.findall(r"\b[\w'-]+\b", text))
    manifest = {
        "label": args.label,
        "checkpoint": args.checkpoint,
        "apiModelOrBackendId": args.model,
        "checkpointSelectionVerifiedBy": "operator; VoiceStudio may expose only the backend ID, not its MLX checkpoint",
        "voiceProfileId": "redacted",
        "speed": args.speed,
        "language": args.language,
        "sample": str(wav_path),
        "sampleSha256": hashlib.sha256(raw).hexdigest(),
        "sampleRate": params.framerate,
        "channels": params.nchannels,
        "durationSeconds": round(duration, 4),
        "generationSeconds": round(elapsed, 3),
        "scriptWords": words,
        "measuredWordsPerMinuteIncludingPauses": round(words * 60 / duration, 2) if duration else None,
        "samplePeakDbfs": round(peak_dbfs, 3),
        "sampleRmsDbfs": round(rms_dbfs, 3),
        "integratedLufs": None,
        "truePeakDbtp": None,
        "asrText": None,
        "missingOrRepeatedWords": None,
        "peakMemoryMb": None,
        "subjectiveListening": None,
    }
    manifest_path = wav_path.with_suffix(".json")
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote raw sample: {wav_path}")
    print(f"Wrote measurements: {manifest_path}")
    print(f"Duration {duration:.2f}s | {manifest['measuredWordsPerMinuteIncludingPauses']} WPM | {elapsed:.2f}s generation")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
