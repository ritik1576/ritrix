#!/usr/bin/env python3
"""Report audible-risk indicators in PCM narration and rendered audio.

Accepts WAV files only; decode lossy tracks to mono PCM WAV first. The report
is diagnostic: normal speech pauses are listed for review, never removed.
"""

from __future__ import annotations

import argparse
import array
import json
import math
import wave
from pathlib import Path
from typing import Any


def load_wav(path: Path) -> tuple[list[int], int, dict[str, Any]]:
    with wave.open(str(path), "rb") as source:
        channels, width, rate = source.getnchannels(), source.getsampwidth(), source.getframerate()
        if channels != 1 or width != 2 or source.getcomptype() != "NONE":
            raise ValueError(f"{path} must be uncompressed mono PCM16 WAV (got {channels} ch, {width * 8} bit).")
        samples = array.array("h")
        samples.frombytes(source.readframes(source.getnframes()))
        if samples.itemsize != 2:
            raise ValueError("Unsupported host PCM sample width.")
        return list(samples), rate, {"channels": channels, "bitsPerSample": width * 8}


def rms(samples: list[int]) -> float:
    return math.sqrt(sum(value * value for value in samples) / len(samples)) if samples else 0.0


def zero_runs(samples: list[int], rate: int, minimum_seconds: float) -> list[dict[str, float]]:
    minimum = max(1, round(rate * minimum_seconds))
    result = []
    start: int | None = None
    for index, value in enumerate(samples):
        if value == 0 and start is None:
            start = index
        elif value != 0 and start is not None:
            if index - start >= minimum:
                result.append({"start": start / rate, "end": index / rate, "duration": (index - start) / rate})
            start = None
    if start is not None and len(samples) - start >= minimum:
        result.append({"start": start / rate, "end": len(samples) / rate, "duration": (len(samples) - start) / rate})
    return result


def analyze(path: Path, min_silence: float) -> tuple[dict[str, Any], list[int], int]:
    samples, rate, fmt = load_wav(path)
    duration = len(samples) / rate
    peak = max((abs(value) for value in samples), default=0)
    silence = zero_runs(samples, rate, min_silence)
    silence_edges = []
    for run in silence:
        start = round(run["start"] * rate)
        end = round(run["end"] * rate)
        edge_samples = [samples[i] for i in (max(0, start - 1), min(len(samples) - 1, end))]
        edge_peak_dbfs = 20 * math.log10(max(1, *(abs(value) for value in edge_samples)) / 32767)
        window = round(rate * 0.2)
        before_rms = rms(samples[max(0, start - window):start])
        after_rms = rms(samples[end:min(len(samples), end + window)])
        silence_edges.append({
            **run,
            "edgePeakDbfs": edge_peak_dbfs,
            "rms200msBeforeDbfs": 20 * math.log10(max(1, before_rms) / 32767),
            "rms200msAfterDbfs": 20 * math.log10(max(1, after_rms) / 32767),
            "rmsChangeDb": 20 * math.log10((after_rms + 1) / (before_rms + 1)),
        })
    report = {
        "file": str(path), "durationSeconds": duration, "sampleRate": rate, **fmt,
        "peakDbfs": 20 * math.log10(max(1, peak) / 32767),
        "rmsDbfs": 20 * math.log10(max(1, rms(samples)) / 32767),
        "exactSilenceRunsOverThreshold": silence_edges,
        "clippedSampleCount": sum(1 for value in samples if abs(value) >= 32760),
        "silenceThresholdSeconds": min_silence,
    }
    return report, samples, rate


def envelope(samples: list[int], rate: int, window_ms: int = 10) -> list[float]:
    size = max(1, round(rate * window_ms / 1000))
    return [rms(samples[i:i + size]) for i in range(0, len(samples) - size + 1, size)]


def compare_envelopes(a: list[float], b: list[float], duration_a: float, duration_b: float) -> dict[str, Any]:
    count = min(len(a), len(b))
    if count == 0:
        return {"error": "No matching audio windows."}
    aa, bb = a[:count], b[:count]
    mean_a, mean_b = sum(aa) / count, sum(bb) / count
    cov = sum((x - mean_a) * (y - mean_b) for x, y in zip(aa, bb))
    var_a = sum((x - mean_a) ** 2 for x in aa)
    var_b = sum((y - mean_b) ** 2 for y in bb)
    corr = cov / math.sqrt(var_a * var_b) if var_a and var_b else None
    db_deltas = [20 * math.log10((y + 1) / (x + 1)) for x, y in zip(aa, bb)]
    return {
        "windowMs": 10, "windowsCompared": count,
        "durationDifferenceSeconds": duration_b - duration_a,
        "rmsEnvelopeCorrelation": corr,
        "medianEnvelopeDifferenceDb": sorted(db_deltas)[count // 2],
        "p95AbsoluteEnvelopeDifferenceDb": sorted(abs(value) for value in db_deltas)[min(count - 1, round((count - 1) * 0.95))],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("audio", type=Path, help="Narration WAV or decoded final audio WAV")
    parser.add_argument("--compare", type=Path, help="Optional second PCM WAV for source/final envelope comparison")
    parser.add_argument("--minimum-silence", type=float, default=0.30, help="List exact-zero runs at least this long")
    parser.add_argument("--report", type=Path, help="Optional JSON report path")
    args = parser.parse_args()
    report, samples, rate = analyze(args.audio, args.minimum_silence)
    if args.compare:
        other, other_samples, other_rate = analyze(args.compare, args.minimum_silence)
        report["comparison"] = other
        if rate != other_rate:
            report["comparisonResult"] = {"error": f"Sample rates differ: {rate} vs {other_rate}."}
        else:
            report["comparisonResult"] = compare_envelopes(
                envelope(samples, rate), envelope(other_samples, other_rate),
                report["durationSeconds"], other["durationSeconds"],
            )
    rendered = json.dumps(report, indent=2) + "\n"
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(rendered)
    print(rendered, end="")


if __name__ == "__main__":
    main()
