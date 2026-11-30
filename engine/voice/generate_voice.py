#!/usr/bin/env python3
"""Generate one ElevenLabs narration track and audio-aligned VTT captions."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from elevenlabs_tts import build_paced_text_markup, request_audio, write_pcm24_wav
from generate_reel_voiceover import (
    align_script_to_audio,
    caption_lines,
    display_tokens,
    norm_tokens,
    read_wav_duration,
    srt_timestamp,
    split_phrases,
    transcribe_words,
)


ROOT = Path(__file__).resolve().parents[2]
CONFIG = json.loads((ROOT / "engine/voice/narration_guidelines.json").read_text())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--text", required=True, help="Approved narration text; blank lines divide major concepts")
    parser.add_argument("--out", required=True, help="Output narration WAV path")
    args = parser.parse_args()

    text = args.text.strip()
    if not text:
        raise SystemExit("Narration text cannot be empty.")
    output_path = Path(args.out).resolve()
    if output_path.suffix.lower() != ".wav":
        raise SystemExit("Use a .wav output path; ElevenLabs PCM is wrapped without changing playback speed.")
    output_path.parent.mkdir(parents=True, exist_ok=True)

    api_key = os.environ.get("ELEVENLABS_API_KEY", "")
    voice_id = os.environ.get("ELEVENLABS_VOICE_ID", "")
    model = os.environ.get("ELEVENLABS_MODEL", CONFIG["model"])
    speed = float(os.environ.get("TTS_SPEED", str(CONFIG["speed"])))
    sentence_pause = int(os.environ.get(
        "NARRATION_SENTENCE_PAUSE_MS", str(CONFIG["pausesMs"]["sentenceDefault"])
    ))
    concept_pause = int(os.environ.get(
        "NARRATION_CONCEPT_PAUSE_MS", str(CONFIG["pausesMs"]["conceptDefault"])
    ))
    language = os.environ.get("TTS_LANGUAGE", "en")
    asr_url = os.environ.get("ASR_BASE_URL", "http://127.0.0.1:3900/v1").rstrip("/")
    asr_key = os.environ.get("ASR_API_KEY", "")

    concepts = [{"voiceover": part.strip()} for part in re.split(r"\n\s*\n", text) if part.strip()]
    paced_markup = build_paced_text_markup(text, sentence_pause, concept_pause)
    pcm = request_audio(voice_id, api_key, model, speed, paced_markup, "pcm_24000")
    with tempfile.NamedTemporaryFile(prefix="technical_voice_", suffix=".wav", dir=output_path.parent, delete=False) as raw_file:
        raw_path = Path(raw_file.name)
    try:
        write_pcm24_wav(raw_path, pcm)
        mastering_report = output_path.with_name(output_path.stem + "_mastering.json")
        normalize_script = ROOT / "engine/voice/normalize_audio.py"
        subprocess.run([
            sys.executable,
            str(normalize_script),
            "--input", str(raw_path),
            "--output", str(output_path),
            "--report", str(mastering_report),
        ], check=True)
    finally:
        raw_path.unlink(missing_ok=True)
    duration = read_wav_duration(output_path)
    print(f"Narration generated and normalized: {output_path} ({duration:.3f}s at {speed:.2f}x)")

    transcript = transcribe_words(output_path, asr_url, asr_key, language, text)
    observed = transcript.get("words") or []
    if not observed:
        raise RuntimeError("ASR returned no word timestamps; refusing to write unsynchronized captions.")
    aligned, exact_count = align_script_to_audio(text, observed)
    if len(aligned) != len(display_tokens(text)):
        raise RuntimeError("Could not map the full narration to generated audio timestamps.")

    subtitle_blocks = []
    cue_index = 1
    word_cursor = 0
    for concept in concepts:
        word_count = len(norm_tokens(concept["voiceover"]))
        concept_words = aligned[word_cursor:word_cursor + word_count]
        word_cursor += word_count
        for phrase in split_phrases(concept_words, min_words=3, max_words=6):
            tokens = [str(item["word"]).strip() for item in phrase]
            lines = caption_lines(tokens, width=42, max_lines=2)
            start = max(0.0, float(phrase[0]["start"]) - 0.04)
            end = min(duration, float(phrase[-1]["end"]) + 0.12)
            subtitle_blocks.append(
                f"{cue_index}\n{srt_timestamp(start).replace(',', '.')} --> "
                f"{srt_timestamp(max(start + 0.08, end)).replace(',', '.')}\n"
                + "\n".join(lines)
            )
            cue_index += 1

    vtt_path = output_path.with_suffix(".vtt")
    vtt_path.write_text("WEBVTT\n\n" + "\n\n".join(subtitle_blocks) + "\n")
    wpm = len(norm_tokens(text)) * 60 / duration
    wpm_min = int(os.environ.get(
        "NARRATION_WPM_MIN", str(CONFIG["targetWordsPerMinute"]["minimum"])
    ))
    wpm_max = int(os.environ.get(
        "NARRATION_WPM_MAX", str(CONFIG["targetWordsPerMinute"]["maximum"])
    ))
    print(f"Subtitles: {vtt_path} ({cue_index - 1} phrases; {exact_count} direct ASR word matches)")
    print(f"Measured narration pace: {wpm:.1f} WPM (target {wpm_min}–{wpm_max})")


if __name__ == "__main__":
    main()
