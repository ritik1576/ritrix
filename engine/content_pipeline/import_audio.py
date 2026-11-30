#!/usr/bin/env python3
"""Import a human-recorded narration and derive word, scene, and event timings."""

from __future__ import annotations

import argparse
import hashlib
import json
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


def normalized_text(value: str) -> str:
    return " ".join(re.findall(r"[a-z0-9]+(?:['’][a-z]+)?", value.lower()))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--package", type=Path, required=True)
    parser.add_argument("--audio", type=Path, required=True, help="Manually supplied WAV, MP3, or other afconvert-supported voiceover")
    args = parser.parse_args()
    package_dir = args.package.resolve()
    package = require_approved(package_dir)
    audio_source = args.audio.resolve()
    if not audio_source.is_file():
        raise SystemExit(f"Voiceover file not found: {audio_source}")

    production_dir = package_dir / "production"
    sync_dir = production_dir / "audio_sync"
    sync_dir.mkdir(parents=True, exist_ok=True)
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
    aligned_events = []
    for scene in storyboard["scenes"]:
        scene_cues = [cue for cue in cues if cue["sceneIndex"] == scene["sceneIndex"]]
        for event in scene["visualEvents"]:
            anchor = normalized_text(event["anchorPhrase"])
            match = next((cue for cue in scene_cues if anchor and anchor in normalized_text(" ".join(cue["lines"]))), None)
            if match is None:
                raise SystemExit(
                    f"Could not align storyboard event phrase to generated audio: "
                    f"scene={scene['scene']} phrase={event['anchorPhrase']!r}"
                )
            aligned_events.append({
                **event,
                "sceneIndex": scene["sceneIndex"],
                "startSeconds": match["start"],
                "endSeconds": match["end"],
                "timingSource": "phrase cue aligned to imported narration"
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
    package["manualVoiceover"] = {
        "source": str(source_copy.relative_to(package_dir)),
        "normalized": str(normalized.relative_to(package_dir)),
        "timingManifest": str((sync_dir / "animation_timeline.json").relative_to(package_dir))
    }
    package_path = package_dir / "content_package.json"
    package_path.write_text(json.dumps(package, ensure_ascii=False, indent=2) + "\n")
    print(f"Imported voiceover synchronized: {sync_dir}")
    print(f"Actual narration/video duration: {timing['audioDuration']:.2f}s / {timing['videoDuration']:.2f}s")


if __name__ == "__main__":
    main()
