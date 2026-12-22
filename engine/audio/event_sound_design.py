#!/usr/bin/env python3
"""Reusable 48 kHz stereo event-driven sound design and mixing pipeline for RITRIX episodes."""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import wave
from pathlib import Path
from typing import Any

import numpy as np

AUDIO_DIR = Path(__file__).resolve().parent
SOUND_LIB_DIR = AUDIO_DIR / "sound_library"
MAPPINGS_PATH = AUDIO_DIR / "event_mappings.json"
DEFAULT_FFMPEG = "/Users/mindshine/Library/Application Support/VoiceStudio/runtime/project/.venv/lib/python3.11/site-packages/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1"
SAMPLE_RATE = 48000


def read_wav_stereo_48k(path: Path, ffmpeg_bin: str) -> np.ndarray:
    """Return float32 (N, 2) array at 48 kHz; mono sources are centered into stereo."""
    with wave.open(str(path), "rb") as w:
        sr = w.getframerate()
        ch = w.getnchannels()
    if sr == SAMPLE_RATE and ch in (1, 2):
        with wave.open(str(path), "rb") as w:
            raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        if ch == 1:
            return np.stack([raw, raw], axis=-1)
        return raw.reshape(-1, 2)

    tmp = path.with_name(f"_tmp_48k_st_{path.stem}.wav")
    subprocess.run(
        [ffmpeg_bin, "-y", "-i", str(path), "-ac", "2", "-ar", str(SAMPLE_RATE), "-sample_fmt", "s16", str(tmp)],
        check=True,
        capture_output=True,
    )
    try:
        with wave.open(str(tmp), "rb") as w:
            raw = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        return raw.reshape(-1, 2)
    finally:
        tmp.unlink(missing_ok=True)


def write_wav_stereo_48k(path: Path, samples: np.ndarray) -> None:
    pcm = (np.clip(samples, -1.0, 1.0) * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(pcm.tobytes())


def build_sfx_stem(events: list[dict[str, Any]], duration_s: float, mappings: dict[str, Any], ffmpeg_bin: str) -> np.ndarray:
    total_samples = int(round(duration_s * SAMPLE_RATE))
    stem = np.zeros((total_samples, 2), dtype=np.float32)
    cache: dict[str, np.ndarray] = {}

    for ev in events:
        ev_type = ev["event"]
        if ev_type not in mappings:
            raise KeyError(f"Unknown sound event '{ev_type}' (check {MAPPINGS_PATH})")
        cfg = mappings[ev_type]
        asset_id = cfg["asset"]
        if asset_id not in cache:
            asset_path = SOUND_LIB_DIR / f"{asset_id}.wav"
            cache[asset_id] = read_wav_stereo_48k(asset_path, ffmpeg_bin)

        time_s = float(ev["time_s"]) if "time_s" in ev else float(ev["frame"]) / float(ev.get("fps", 30.0))
        gain_db = float(cfg["gain_db"]) + float(ev.get("gain_db_offset", 0.0))
        gain_lin = 10.0 ** (gain_db / 20.0)

        start = max(0, int(round(time_s * SAMPLE_RATE)))
        if start >= total_samples:
            continue
        clip = cache[asset_id] * gain_lin
        end = min(total_samples, start + len(clip))
        stem[start:end] += clip[: end - start]

    return np.clip(stem, -0.98, 0.98)


def measure_ebur128(wav_path: Path, ffmpeg_bin: str) -> dict[str, float]:
    res = subprocess.run(
        [ffmpeg_bin, "-i", str(wav_path), "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True,
        text=True,
        check=True,
    )
    txt = res.stderr
    i_m = re.findall(r"I:\s*([-\d.]+)\s*LUFS", txt)
    tp_m = re.findall(r"Peak:\s*([-\d.]+)\s*dBFS", txt)
    lra_m = re.findall(r"LRA:\s*([-\d.]+)\s*LU", txt)
    return {
        "integrated_lufs": float(i_m[-1]) if i_m else -16.0,
        "true_peak_dbfs": float(tp_m[-1]) if tp_m else -1.5,
        "lra_lu": float(lra_m[-1]) if lra_m else 0.0,
    }


def mix_episode_audio(
    *,
    narration_path: Path,
    events: list[dict[str, Any]],
    duration_s: float,
    out_dir: Path,
    bgm_id: str = "bgm_tech_groove",
    bgm_gain_db: float = -10.0,
    duck_ratio: float = 2.2,
    duck_attack_ms: float = 25.0,
    duck_release_ms: float = 350.0,
    ffmpeg_bin: str = DEFAULT_FFMPEG,
    video_in: Path | None = None,
    video_out: Path | None = None,
) -> dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    mappings = json.loads(MAPPINGS_PATH.read_text(encoding="utf-8"))["mappings"]
    total_samples = int(round(duration_s * SAMPLE_RATE))

    narr = read_wav_stereo_48k(narration_path, ffmpeg_bin)
    if len(narr) < total_samples:
        narr = np.pad(narr, ((0, total_samples - len(narr)), (0, 0)))
    else:
        narr = narr[:total_samples]
    narr_48k_path = out_dir / "narration_stereo_48k.wav"
    write_wav_stereo_48k(narr_48k_path, narr)

    sfx_samples = build_sfx_stem(events, duration_s, mappings, ffmpeg_bin)
    sfx_path = out_dir / "sfx_stem_stereo_48k.wav"
    write_wav_stereo_48k(sfx_path, sfx_samples)

    bgm_src = SOUND_LIB_DIR / f"{bgm_id}.wav"
    bgm = read_wav_stereo_48k(bgm_src, ffmpeg_bin)
    if len(bgm) < total_samples:
        reps = int(np.ceil(total_samples / len(bgm)))
        bgm = np.tile(bgm, (reps, 1))
    bgm = bgm[:total_samples]
    bgm_path = out_dir / "bgm_stem_stereo_48k.wav"
    write_wav_stereo_48k(bgm_path, bgm)

    mixed_raw = out_dir / "mixed_raw_stereo_48k.wav"
    # Keep musical energy strong through final payoff/CTA; short 0.35s tail fade at the very end only
    fade_out_st = max(0.2, duration_s - 0.35)
    filter_complex = (
        f"[1:a]volume={bgm_gain_db}dB,stereotools=mlev=0.92:slev=1.25,afade=t=in:st=0:d=0.20,afade=t=out:st={fade_out_st}:d=0.35[bgm_lvl];"
        f"[0:a]asplit=2[narr_sc][narr_mix];"
        f"[bgm_lvl][narr_sc]sidechaincompress=threshold=0.04:ratio={duck_ratio}:attack={duck_attack_ms}:release={duck_release_ms}:makeup=1[bgm_ducked];"
        f"[narr_mix][bgm_ducked][2:a]amix=inputs=3:duration=first:normalize=0[out]"
    )
    subprocess.run(
        [
            ffmpeg_bin, "-y",
            "-i", str(narr_48k_path),
            "-i", str(bgm_path),
            "-i", str(sfx_path),
            "-filter_complex", filter_complex,
            "-map", "[out]",
            "-ac", "2", "-ar", str(SAMPLE_RATE), "-sample_fmt", "s16",
            str(mixed_raw),
        ],
        check=True,
        capture_output=True,
    )

    mixed_mastered = out_dir / "mixed_mastered_stereo_48k.wav"
    # Master stereo mix to -16.0 LUFS, -1.5 dBTP ceiling
    subprocess.run(
        [
            ffmpeg_bin, "-y",
            "-i", str(mixed_raw),
            "-af", "loudnorm=I=-16.0:TP=-1.5:LRA=7:linear=true",
            "-ac", "2", "-ar", str(SAMPLE_RATE), "-sample_fmt", "s16",
            str(mixed_mastered),
        ],
        check=True,
        capture_output=True,
    )
    meter = measure_ebur128(mixed_mastered, ffmpeg_bin)

    if video_in is not None and video_out is not None:
        subprocess.run(
            [
                ffmpeg_bin, "-y",
                "-i", str(video_in),
                "-i", str(mixed_mastered),
                "-c:v", "copy",
                "-c:a", "aac", "-b:a", "192k", "-ac", "2", "-ar", str(SAMPLE_RATE),
                "-map", "0:v:0", "-map", "1:a:0",
                "-shortest",
                str(video_out),
            ],
            check=True,
            capture_output=True,
        )

    return {
        "narration": str(narr_48k_path),
        "sfx_stem": str(sfx_path),
        "bgm_stem": str(bgm_path),
        "mixed_mastered": str(mixed_mastered),
        "channels": 2,
        "sample_rate_hz": SAMPLE_RATE,
        "bgm_gain_db": bgm_gain_db,
        "ducking": {"ratio": duck_ratio, "attack_ms": duck_attack_ms, "release_ms": duck_release_ms},
        **meter,
        "video_out": str(video_out) if video_out else None,
    }


def main() -> None:
    p = argparse.ArgumentParser(description="Mix RITRIX stereo narration, rhythmic BGM, and event-driven SFX.")
    p.add_argument("--narration", required=True)
    p.add_argument("--events", required=True)
    p.add_argument("--duration", type=float, required=True)
    p.add_argument("--out-dir", required=True)
    p.add_argument("--bgm-id", default="bgm_tech_groove")
    p.add_argument("--bgm-gain-db", type=float, default=-11.5)
    p.add_argument("--duck-ratio", type=float, default=2.5)
    p.add_argument("--duck-attack-ms", type=float, default=25.0)
    p.add_argument("--duck-release-ms", type=float, default=350.0)
    p.add_argument("--video-in", default=None)
    p.add_argument("--video-out", default=None)
    args = p.parse_args()

    events = json.loads(Path(args.events).read_text(encoding="utf-8"))
    res = mix_episode_audio(
        narration_path=Path(args.narration),
        events=events,
        duration_s=args.duration,
        out_dir=Path(args.out_dir),
        bgm_id=args.bgm_id,
        bgm_gain_db=args.bgm_gain_db,
        duck_ratio=args.duck_ratio,
        duck_attack_ms=args.duck_attack_ms,
        duck_release_ms=args.duck_release_ms,
        video_in=Path(args.video_in) if args.video_in else None,
        video_out=Path(args.video_out) if args.video_out else None,
    )
    print(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
