#!/usr/bin/env python3
"""Import a human-recorded narration and derive word, scene, and event timings."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import wave
from pathlib import Path

from manage_content import require_approved


ROOT = Path(__file__).resolve().parents[2]


def canonical_wav(source: Path, destination: Path) -> None:
    try:
        with wave.open(str(source), "rb") as wav:
            if wav.getnchannels() == 1 and wav.getsampwidth() == 2 and wav.getframerate() == 24000:
                shutil.copy2(source, destination)
                return
    except (wave.Error, OSError):
        pass
    afconvert = shutil.which("afconvert")
    ffmpeg = shutil.which("ffmpeg")
    if afconvert:
        command = [afconvert, "-f", "WAVE", "-d", "LEI16@24000", "-c", "1", str(source), str(destination)]
    elif ffmpeg:
        command = [ffmpeg, "-y", "-i", str(source), "-ac", "1", "-ar", "24000", "-c:a", "pcm_s16le", str(destination)]
    else:
        raise SystemExit("Import needs afconvert or ffmpeg to convert the voiceover to mono 24 kHz PCM WAV.")
    subprocess.run(command, check=True, capture_output=True, text=True)


def normalized_tokens(value: str) -> list[str]:
    return re.findall(r"[a-z0-9]+(?:['’][a-z]+)?", value.lower())


def find_phrase_words(words: list[dict], phrase: str) -> list[dict] | None:
    target = normalized_tokens(phrase)
    tokens = [normalized_tokens(str(word.get("word", ""))) for word in words]
    flattened = [(token, index) for index, group in enumerate(tokens) for token in group]
    flat_tokens = [token for token, _ in flattened]
    for start in range(len(flat_tokens) - len(target) + 1):
        if flat_tokens[start:start + len(target)] == target:
            first = flattened[start][1]
            last = flattened[start + len(target) - 1][1]
            return words[first:last + 1]
    return None


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package", type=Path, required=True)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--audio", type=Path, help="Manually supplied WAV, MP3, or other afconvert-supported voiceover")
    source.add_argument("--generate-with-provider", action="store_true", help="Generate narration using TTS_PROVIDER and the approved voice profile")
    parser.add_argument("--source-provider", choices=["manual_import", "voicestudio", "elevenlabs"], default="manual_import", help="Provider used for an already generated input WAV")
    args = parser.parse_args()
    package_dir = args.package.resolve()
    package = require_approved(package_dir)
    production_dir = package_dir / "production"
    sync_dir = production_dir / "audio_sync"
    sync_dir.mkdir(parents=True, exist_ok=True)
    if args.generate_with_provider:
        video_content = package_dir / package["files"]["videoContent"]
        source_copy = sync_dir / f"{package.get('episodeId', package['packageId'])}_provider_generated.wav"
        subprocess.run([
            sys.executable, str(ROOT / "engine/voice/generate_reel_voiceover.py"),
            "--content", str(video_content), "--export-dir", str(sync_dir),
            "--audio-output", str(source_copy), "--generate-only"
        ], check=True)
    else:
        audio_source = args.audio.resolve()
        if not audio_source.is_file():
            raise SystemExit(f"Voiceover file not found: {audio_source}")
        if audio_source.parent == sync_dir:
            source_copy = audio_source
        else:
            source_copy = sync_dir / ("imported_voiceover" + audio_source.suffix.lower())
            shutil.copy2(audio_source, source_copy)
    converted = sync_dir / "imported_voiceover_24k_mono.wav"
    canonical_wav(source_copy, converted)
    normalized = sync_dir / "voiceover_normalized.wav"
    report = sync_dir / "audio_mastering.json"
    subprocess.run([
        sys.executable, str(ROOT / "engine/voice/normalize_audio.py"),
        "--input", str(converted), "--output", str(normalized), "--report", str(report)
    ], check=True)
    video_content = package_dir / package["files"]["videoContent"]
    subprocess.run([
        sys.executable, str(ROOT / "engine/voice/generate_reel_voiceover.py"),
        "--content", str(video_content),
        "--export-dir", str(sync_dir),
        "--reuse-audio", str(normalized)
    ], check=True)

    file_slug = str(json.loads(video_content.read_text()).get("slug", package["packageId"]))
    timing_path = sync_dir / f"{file_slug}_scene_timing.json"
    timing = json.loads(timing_path.read_text())
    storyboard_path = package_dir / package["files"]["storyboard"]
    storyboard = json.loads(storyboard_path.read_text())
    cues = timing["subtitleCues"]
    word_timings = timing.get("wordTimings", [])
    if not word_timings:
        raise SystemExit("Narration timing has no aligned words; refusing to approximate visual event timestamps from subtitle phrases.")
    aligned_events = []
    for scene in storyboard["scenes"]:
        scene_cues = [cue for cue in cues if cue["sceneIndex"] == scene["sceneIndex"]]
        scene_words = [word for word in word_timings if word["sceneIndex"] == scene["sceneIndex"]]
        for event in scene["visualEvents"]:
            phrase_words = find_phrase_words(scene_words, event["anchorPhrase"])
            if phrase_words is None:
                raise SystemExit(
                    f"Could not align storyboard event phrase to generated audio: "
                    f"scene={scene['scene']} phrase={event['anchorPhrase']!r}"
                )
            event_start = float(phrase_words[0]["start"])
            event_end = float(phrase_words[-1]["end"])
            matched_cue = next((cue for cue in scene_cues if float(cue["start"]) <= event_start <= float(cue["end"])), None)
            aligned_events.append({
                **event,
                "sceneIndex": scene["sceneIndex"],
                "startSeconds": event_start,
                "endSeconds": event_end,
                "timingSource": "actual word timestamps aligned to imported narration",
                "subtitleCueStartSeconds": float(matched_cue["start"]) if matched_cue else None,
            })
    animation_timeline = {
        "packageId": package["packageId"],
        "audioSource": source_copy.name,
        "normalizedAudio": normalized.name,
        "audioDurationSeconds": timing["audioDuration"],
        "videoDurationSeconds": timing["videoDuration"],
        "frameRate": timing["frameRate"],
        "animationEvents": aligned_events,
        "subtitleSrt": f"{file_slug}_reel_voiceover.srt",
        "sceneTiming": timing_path.name,
        "sha256": hashlib.sha256(source_copy.read_bytes()).hexdigest()
    }
    (sync_dir / "animation_timeline.json").write_text(json.dumps(animation_timeline, ensure_ascii=False, indent=2) + "\n")
    package["actualVideoDurationSeconds"] = timing["videoDuration"]
    if args.generate_with_provider:
        voice_provider = os.environ.get("TTS_PROVIDER", "voicestudio").lower()
    else:
        voice_provider = args.source_provider
    voice_config = json.loads((ROOT / "engine/voice/narration_guidelines.json").read_text())
    voice_id = ""
    if voice_provider in voice_config.get("providers", {}):
        provider_config = voice_config["providers"][voice_provider]
        voice_id = os.environ.get(provider_config["voiceIdEnvironmentVariable"], provider_config.get("voiceId", ""))
    voice_identity = voice_config.get("voiceIdentity", "configured provider voice") if voice_provider == voice_config.get("provider") else voice_provider
    package["manualVoiceover"] = {
        "source": str(source_copy.relative_to(package_dir)),
        "normalized": str(normalized.relative_to(package_dir)),
        "timingManifest": str((sync_dir / "animation_timeline.json").relative_to(package_dir)),
        "provider": voice_provider,
        "voiceIdentity": "manual audio import" if voice_provider == "manual_import" else voice_identity,
        "voiceId": voice_id or None
    }
    package_path = package_dir / "content_package.json"
    package_path.write_text(json.dumps(package, ensure_ascii=False, indent=2) + "\n")
    print(f"Imported voiceover synchronized: {sync_dir}")
    print(f"Actual narration/video duration: {timing['audioDuration']:.2f}s / {timing['videoDuration']:.2f}s")


if __name__ == "__main__":
    main()
