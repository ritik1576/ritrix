#!/usr/bin/env python3
"""Normalize mono PCM narration with BS.1770 K-weighted loudness and true-peak limiting."""

from __future__ import annotations

import argparse
import json
import math
import os
import struct
import wave
from collections import deque
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[2]
DEFAULT_CONFIG = ROOT / "engine/voice/audio_mastering.json"

# ITU-R BS.1770 K-weighting filter coefficients at 48 kHz.
SHELF = (1.53512485958697, -2.69169618940638, 1.19839281085285,
         -1.69065929318241, 0.73248077421585)
RLB = (1.0, -2.0, 1.0, -1.99004745483398, 0.99007225036621)


def sinc(value: float) -> float:
    if abs(value) < 1e-12:
        return 1.0
    angle = math.pi * value
    return math.sin(angle) / angle


def sinc_resample(samples: list[float], factor: int, radius: int) -> list[float]:
    """Band-limited integer upsample for K-weighting and true-peak metering."""
    if factor <= 1 or len(samples) < 2:
        return samples[:]
    kernels: list[list[tuple[int, float]]] = []
    for phase in range(factor):
        fraction = phase / factor
        weights = []
        for offset in range(-radius + 1, radius + 1):
            distance = fraction - offset
            if abs(distance) < radius:
                weights.append((offset, sinc(distance) * sinc(distance / radius)))
        total = sum(weight for _, weight in weights)
        kernels.append([(offset, weight / total) for offset, weight in weights])
    output: list[float] = []
    length = len(samples)
    for out_index in range(length * factor):
        center, phase = divmod(out_index, factor)
        weighted = 0.0
        weight_sum = 0.0
        for offset, weight in kernels[phase]:
            source_index = center + offset
            if 0 <= source_index < length:
                weighted += samples[source_index] * weight
                weight_sum += weight
        output.append(weighted / weight_sum if abs(weight_sum) > 1e-12 else samples[center])
    return output


def biquad(samples: list[float], coefficients: tuple[float, float, float, float, float]) -> list[float]:
    b0, b1, b2, a1, a2 = coefficients
    z1 = z2 = 0.0
    output = [0.0] * len(samples)
    for index, value in enumerate(samples):
        result = b0 * value + z1
        z1 = b1 * value - a1 * result + z2
        z2 = b2 * value - a2 * result
        output[index] = result
    return output


def integrated_lufs(samples: list[float], sample_rate: int, config: dict[str, Any]) -> float:
    meter_rate = int(config["k_weighting_rate_hz"])
    if sample_rate != meter_rate:
        if meter_rate % sample_rate:
            raise ValueError(f"Cannot meter {sample_rate} Hz at {meter_rate} Hz with integer resampling")
        samples = sinc_resample(samples, meter_rate // sample_rate, 24)
    weighted = biquad(biquad(samples, SHELF), RLB)
    block_size = max(1, round(sample_rate * config["measurement_block_ms"] / 1000))
    step = max(1, round(sample_rate * config["measurement_step_ms"] / 1000))
    absolute_gate = float(config["loudness_gate_absolute_lufs"])
    relative_gate = float(config["loudness_gate_relative_lu"])

    def loudness(power: float) -> float:
        return -0.691 + 10 * math.log10(max(power, 1e-30))

    powers = []
    for start in range(0, len(weighted) - block_size + 1, step):
        block = weighted[start:start + block_size]
        power = sum(value * value for value in block) / block_size
        if loudness(power) >= absolute_gate:
            powers.append(power)
    if not powers:
        return float("-inf")
    ungated = loudness(sum(powers) / len(powers))
    relative_threshold = ungated - relative_gate
    gated = [power for power in powers if loudness(power) >= max(absolute_gate, relative_threshold)]
    return loudness(sum(gated) / len(gated)) if gated else ungated


def true_peak_dbtp(samples: list[float], factor: int, radius: int) -> float:
    oversampled = sinc_resample(samples, factor, radius)
    peak = max((abs(value) for value in oversampled), default=0.0)
    return 20 * math.log10(max(peak, 1e-30))


def limit_peaks(
    samples: list[float], sample_rate: int, ceiling_dbfs: float,
    lookahead_ms: float, release_ms: float,
) -> tuple[list[float], float]:
    ceiling = 10 ** (ceiling_dbfs / 20)
    lookahead = max(1, round(sample_rate * lookahead_ms / 1000))
    release = max(1.0, release_ms * sample_rate / 1000)
    release_coefficient = math.exp(-1.0 / release)
    peak_indexes: deque[int] = deque()
    right = -1
    gain = 1.0
    output = [0.0] * len(samples)
    maximum_reduction_db = 0.0
    for index, value in enumerate(samples):
        end = min(len(samples) - 1, index + lookahead)
        while right < end:
            right += 1
            magnitude = abs(samples[right])
            while peak_indexes and abs(samples[peak_indexes[-1]]) <= magnitude:
                peak_indexes.pop()
            peak_indexes.append(right)
        while peak_indexes and peak_indexes[0] < index:
            peak_indexes.popleft()
        window_peak = abs(samples[peak_indexes[0]]) if peak_indexes else abs(value)
        target_gain = min(1.0, ceiling / max(window_peak, 1e-12))
        if target_gain < gain:
            gain = target_gain
        else:
            gain = 1.0 - (1.0 - gain) * release_coefficient
        output[index] = value * gain
        maximum_reduction_db = max(maximum_reduction_db, -20 * math.log10(max(gain, 1e-12)))
    return output, maximum_reduction_db


def measure(samples: list[float], sample_rate: int, config: dict[str, Any]) -> dict[str, float]:
    return {
        "integrated_loudness_lufs": integrated_lufs(samples, sample_rate, config),
        "true_peak_dbtp": true_peak_dbtp(
            samples,
            int(config["true_peak_oversample_factor"]),
            int(config["true_peak_sinc_radius"]),
        ),
        "sample_peak_dbfs": 20 * math.log10(max(max((abs(x) for x in samples), default=0.0), 1e-30)),
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    args = parser.parse_args()
    config = json.loads(args.config.read_text())
    target_lufs = float(os.environ.get("AUDIO_TARGET_LUFS", config["integrated_loudness_lufs"]))
    maximum_tp = float(os.environ.get("AUDIO_MAX_TRUE_PEAK_DBTP", config["maximum_true_peak_dbtp"]))
    safety_margin = float(config["true_peak_safety_margin_db"])
    limiter_ceiling = min(maximum_tp - safety_margin, -1.2)

    with wave.open(str(args.input), "rb") as source:
        channels = source.getnchannels()
        sample_rate = source.getframerate()
        sample_width = source.getsampwidth()
        compression = source.getcomptype()
        frames = source.readframes(source.getnframes())
    if channels != 1 or sample_width != 2 or compression != "NONE":
        raise SystemExit("Narration normalizer expects mono, uncompressed 16-bit PCM WAV.")
    integers = struct.unpack(f"<{len(frames) // 2}h", frames)
    source_samples = [value / 32768.0 for value in integers]
    duration = len(source_samples) / sample_rate
    before = measure(source_samples, sample_rate, config)
    if not math.isfinite(before["integrated_loudness_lufs"]):
        raise SystemExit("Narration is silent; refusing to normalize it.")

    gain_db = target_lufs - before["integrated_loudness_lufs"]
    gain = 10 ** (gain_db / 20)
    candidate_gain_db = gain_db
    max_reduction = 0.0
    after: dict[str, float] = {}
    normalized: list[float] = []
    for _ in range(4):
        boosted = [value * (10 ** (candidate_gain_db / 20)) for value in source_samples]
        normalized, max_reduction = limit_peaks(
            boosted,
            sample_rate,
            limiter_ceiling,
            float(config["limiter_lookahead_ms"]),
            float(config["limiter_release_ms"]),
        )
        output_lufs = integrated_lufs(normalized, sample_rate, config)
        error = target_lufs - output_lufs
        if abs(error) <= 0.10:
            break
        if error > 0:
            candidate_gain_db += min(error, 1.0)
        else:
            candidate_gain_db += max(error, -1.0)

    target_tp = maximum_tp - safety_margin
    output_lufs = integrated_lufs(normalized, sample_rate, config)
    output_tp = true_peak_dbtp(
        normalized,
        int(config["true_peak_oversample_factor"]),
        int(config["true_peak_sinc_radius"]),
    )
    if output_tp > target_tp:
        reduction = target_tp - output_tp
        normalized = [value * (10 ** (reduction / 20)) for value in normalized]
        candidate_gain_db += reduction

    pcm = []
    for value in normalized:
        value = max(-1.0, min(32767 / 32768, value))
        pcm.append(round(value * 32768))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(args.output), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(sample_rate)
        output.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))

    # Re-measure the actual PCM file that will be muxed, including integer quantization.
    actual_samples = [value / 32768.0 for value in pcm]
    after = measure(actual_samples, sample_rate, config)
    if after["true_peak_dbtp"] >= maximum_tp:
        raise RuntimeError(f"True peak {after['true_peak_dbtp']:.2f} dBTP did not clear the {maximum_tp:.2f} dBTP ceiling")
    report = {
        "input": str(args.input),
        "output": str(args.output),
        "duration_seconds": duration,
        "sample_rate_hz": sample_rate,
        "channels": channels,
        "target_lufs": target_lufs,
        "maximum_true_peak_dbtp": maximum_tp,
        "limiter_ceiling_dbfs": limiter_ceiling,
        "applied_gain_db": candidate_gain_db,
        "maximum_limiter_reduction_db": max_reduction,
        "meter": "ITU-R BS.1770 K-weighting, 400 ms blocks, 100 ms step, absolute and relative gates",
        "true_peak_meter": f"Lanczos-windowed sinc {int(config['true_peak_oversample_factor'])}x oversampling",
        "before": before,
        "after": after,
    }
    report_path = args.report or args.output.with_suffix(".mastering.json")
    report_path.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
