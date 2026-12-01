#!/usr/bin/env python3
"""Generate narration, audio-derived word timings, scene timing, and SRT."""

from __future__ import annotations

import argparse
import difflib
import json
import os
import re
import textwrap
import tempfile
import urllib.error
import urllib.request
import wave
from pathlib import Path
from typing import Any

from elevenlabs_tts import build_paced_markup, request_audio, write_pcm24_wav
from voicestudio_tts import write_scene_audio


ROOT = Path(__file__).resolve().parents[2]
DEFAULT_CONTENT = ROOT / "engine/content/how_load_balancer_works.json"
DEFAULT_EXPORT = ROOT / "export"
DEFAULT_NARRATION_CONFIG = ROOT / "engine/voice/narration_guidelines.json"
KEYWORDS = {
    "load", "balancer", "request", "requests", "healthy", "health",
    "server", "servers", "round", "robin", "failure", "rotation",
    "traffic", "shared", "incoming",
}


def api_key_headers(key: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {key}"} if key else {}


def transcribe_words(audio_path: Path, endpoint: str, key: str, language: str, prompt: str) -> dict[str, Any]:
    boundary = "----ReelVoice" + os.urandom(12).hex()
    fields = {
        "model": os.environ.get("ASR_MODEL", "whisper-1"),
        "response_format": "verbose_json",
        "timestamp_granularities[]": "word",
    }
    if language:
        fields["language"] = language
    if prompt:
        fields["prompt"] = prompt
    parts: list[bytes] = []
    for name, value in fields.items():
        parts.append(
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n{value}\r\n".encode()
        )
    audio = audio_path.read_bytes()
    parts.append(
        f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"{audio_path.name}\"\r\n"
        f"Content-Type: {'audio/mpeg' if audio_path.suffix.lower() == '.mp3' else 'audio/wav'}\r\n\r\n".encode()
        + audio + b"\r\n"
    )
    parts.append(f"--{boundary}--\r\n".encode())
    request = urllib.request.Request(
        endpoint.rstrip("/") + "/audio/transcriptions",
        data=b"".join(parts),
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}", **api_key_headers(key)},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=900) as response:
            return json.loads(response.read())
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"ASR endpoint returned HTTP {error.code}: {detail}") from error


def norm_tokens(text: str) -> list[str]:
    return re.findall(r"[a-z0-9]+(?:'[a-z]+)?", text.lower())


def display_tokens(text: str) -> list[str]:
    return re.findall(r"[A-Za-z0-9]+(?:['’][A-Za-z]+)?[,.!?;:]*", text)


def align_script_to_audio(script: str, actual_words: list[dict[str, Any]]) -> tuple[list[dict[str, Any]], int]:
    """Map known TTS input tokens onto real ASR word times, interpolating only
    within a Whisper replace/delete span when ASR misrecognizes the clone."""
    expected_display = display_tokens(script)
    expected = [norm_tokens(token)[0] for token in expected_display]
    audio_entries = [
        {"word": token, "start": float(item["start"]), "end": float(item["end"])}
        for item in actual_words
        for token in norm_tokens(str(item.get("word", "")))
    ]
    observed = [str(item["word"]) for item in audio_entries]
    mapped: list[dict[str, Any] | None] = [None] * len(expected)
    exact_count = 0
    matcher = difflib.SequenceMatcher(a=expected, b=observed, autojunk=False)
    for op, i1, i2, j1, j2 in matcher.get_opcodes():
        if op == "equal":
            for i, j in zip(range(i1, i2), range(j1, j2)):
                source = audio_entries[j]
                mapped[i] = {"word": expected_display[i], "start": float(source["start"]), "end": float(source["end"]), "source": "asr"}
                exact_count += 1
            continue
        if op == "insert":
            # A hallucinated ASR token has no caption because the submitted TTS
            # text is authoritative for what the synthesizer was asked to say.
            continue

        if j2 > j1:
            start = float(audio_entries[j1]["start"])
            end = float(audio_entries[j2 - 1]["end"])
        else:
            start = float(mapped[i1 - 1]["end"]) if i1 > 0 and mapped[i1 - 1] else 0.0
            end = float(audio_entries[j1]["start"]) if j1 < len(audio_entries) else start + 0.12
        start = max(0.0, start)
        end = max(start + 0.04, end)
        indexes = list(range(i1, i2))
        if not indexes:
            continue
        weights = [max(1, len(expected[index])) for index in indexes]
        total_weight = sum(weights)
        cursor = start
        for index, weight in zip(indexes, weights):
            next_cursor = cursor + (end - start) * weight / total_weight
            mapped[index] = {"word": expected_display[index], "start": cursor, "end": max(cursor + 0.025, next_cursor), "source": "interpolated"}
            cursor = next_cursor

    # If a run of expected words has no recognized token, interpolate it only
    # across the surrounding acoustic gap. This keeps subtitle timing tied to
    # the real recording rather than reverting to planned scene timestamps.
    index = 0
    while index < len(mapped):
        if mapped[index] is not None:
            index += 1
            continue
        start_index = index
        while index < len(mapped) and mapped[index] is None:
            index += 1
        left = float(mapped[start_index - 1]["end"]) if start_index > 0 and mapped[start_index - 1] else 0.0
        right = float(mapped[index]["start"]) if index < len(mapped) and mapped[index] else left + 0.16
        right = max(left + 0.06 * (index - start_index), right)
        count = index - start_index
        for offset, token_index in enumerate(range(start_index, index)):
            word_start = left + (right - left) * offset / count
            word_end = left + (right - left) * (offset + 1) / count
            mapped[token_index] = {"word": expected_display[token_index], "start": word_start, "end": max(word_start + 0.025, word_end), "source": "interpolated"}

    return [item for item in mapped if item is not None], exact_count


def refine_scene_timestamps(
    audio_path: Path,
    scenes: list[dict[str, Any]],
    scene_texts: list[str],
    mapped_words: list[dict[str, Any]],
    endpoint: str,
    key: str,
    language: str,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Re-run only scenes where full-track ASR missed script words. Short,
    scene-specific prompts improve Whisper recognition without changing audio."""
    if os.environ.get("ASR_REFINE_SCENES", "1").lower() in {"0", "false", "no"}:
        return mapped_words, []
    try:
        with wave.open(str(audio_path), "rb") as source:
            params = source.getparams()
            frames = source.readframes(source.getnframes())
    except wave.Error:
        return mapped_words, []
    bytes_per_frame = params.sampwidth * params.nchannels
    duration = len(frames) / bytes_per_frame / params.framerate
    diagnostics: list[dict[str, Any]] = []
    cursor = 0
    for scene_index, scene_text in enumerate(scene_texts):
        count = len(norm_tokens(scene_text))
        end_index = cursor + count
        segment = mapped_words[cursor:end_index]
        base_exact = sum(1 for item in segment if item.get("source") == "asr")
        if base_exact < count and segment:
            start = max(0.0, float(segment[0]["start"]) - 0.18)
            end = min(duration, float(segment[-1]["end"]) + 0.25)
            if end - start > 0.45:
                with tempfile.TemporaryDirectory(prefix="reel-asr-") as temporary:
                    clip_path = Path(temporary) / f"scene_{scene_index + 1:02}.wav"
                    first_frame = int(start * params.framerate)
                    last_frame = int(end * params.framerate)
                    with wave.open(str(clip_path), "wb") as clip:
                        clip.setparams(params)
                        clip.writeframes(frames[first_frame * bytes_per_frame:last_frame * bytes_per_frame])
                    refined = transcribe_words(clip_path, endpoint, key, language, scene_text)
                actual = refined.get("words") or []
                if actual:
                    mapped_scene, refined_exact = align_script_to_audio(scene_text, actual)
                    diagnostics.append({
                        "sceneIndex": scene_index,
                        "transcript": refined.get("text", ""),
                        "exactMatches": refined_exact,
                        "wordCount": count,
                    })
                    if refined_exact >= base_exact and len(mapped_scene) == count:
                        for item in mapped_scene:
                            item["start"] += start
                            item["end"] += start
                        mapped_words[cursor:end_index] = mapped_scene
        cursor = end_index
    return mapped_words, diagnostics


def read_wav_duration(path: Path) -> float:
    try:
        with wave.open(str(path), "rb") as audio:
            if audio.getnframes() == 0 or audio.getframerate() == 0:
                raise RuntimeError("Generated WAV has no audio frames")
            return audio.getnframes() / audio.getframerate()
    except wave.Error as error:
        raise RuntimeError("TTS must return a PCM WAV file (response_format=wav)") from error


def split_phrases(words: list[dict[str, Any]], min_words: int, max_words: int) -> list[list[dict[str, Any]]]:
    units: list[list[dict[str, Any]]] = []
    current: list[dict[str, Any]] = []
    for word in words:
        current.append(word)
        token = str(word["word"]).strip()
        sentence_stop = bool(re.search(r"[.!?][\"')\]]*$", token))
        clause_stop = bool(re.search(r"[,;:][\"')\]]*$", token))
        if sentence_stop or (clause_stop and len(current) >= min_words):
            units.append(current)
            current = []
    if current:
        units.append(current)

    groups: list[list[dict[str, Any]]] = []
    for unit in units:
        cursor = 0
        while len(unit) - cursor > max_words:
            chunk_size = max_words
            remainder = len(unit) - cursor - chunk_size
            if 0 < remainder < min_words:
                chunk_size = max(min_words, (len(unit) - cursor + 1) // 2)
            if chunk_size < min_words:
                chunk_size = min(max_words, len(unit) - cursor)
            groups.append(unit[cursor:cursor + chunk_size])
            cursor += chunk_size
        if cursor < len(unit):
            groups.append(unit[cursor:])
    return groups


def caption_lines(tokens: list[str], width: int, max_lines: int) -> list[str]:
    text = " ".join(tokens)
    lines = textwrap.wrap(text, width=width, break_long_words=False, break_on_hyphens=False)
    if len(lines) <= max_lines:
        return lines
    # Split overlong clauses into readable phrase captions instead of emitting
    # more than two lines. The normal 6-word cap usually keeps this unreachable.
    midpoint = len(tokens) // 2
    return [" ".join(tokens[:midpoint]), " ".join(tokens[midpoint:])][:max_lines]


def srt_timestamp(seconds: float) -> str:
    ms = max(0, round(seconds * 1000))
    hours, ms = divmod(ms, 3_600_000)
    minutes, ms = divmod(ms, 60_000)
    secs, ms = divmod(ms, 1000)
    return f"{hours:02}:{minutes:02}:{secs:02},{ms:03}"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--content", type=Path, default=DEFAULT_CONTENT)
    parser.add_argument("--export-dir", type=Path, default=DEFAULT_EXPORT)
    parser.add_argument("--narration-config", type=Path, default=DEFAULT_NARRATION_CONFIG)
    parser.add_argument("--reuse-audio", type=Path, help="Align an existing WAV without calling TTS")
    parser.add_argument("--reuse-transcription", type=Path, help="Reuse a saved verbose_json word alignment")
    parser.add_argument("--audio-output", type=Path, help="Optional generated WAV output path")
    parser.add_argument("--generate-only", action="store_true", help="Generate the provider WAV without ASR/timing (for the import pipeline)")
    args = parser.parse_args()

    content = json.loads(args.content.read_text())
    narration_config = json.loads(args.narration_config.read_text())
    scenes = content["scenes"]
    file_slug = re.sub(r"[^a-z0-9_-]+", "_", str(content.get("slug") or content["title"].lower())).strip("_")
    scene_texts = [scene["voiceover"].strip() for scene in scenes]
    script = "\n\n".join(scene_texts)
    args.export_dir.mkdir(parents=True, exist_ok=True)
    audio_path = args.audio_output.resolve() if args.audio_output else args.export_dir / f"{file_slug}_voiceover.wav"
    narration_path = args.export_dir / f"{file_slug}_narration.txt"
    narration_path.write_text("\n\n".join(
        f"SCENE {index + 1}: {scene['scene']}\n{scene_texts[index]}"
        for index, scene in enumerate(scenes)
    ) + "\n")

    provider = os.environ.get("TTS_PROVIDER", narration_config["provider"]).lower()
    if provider not in {"voicestudio", "elevenlabs"}:
        raise SystemExit("TTS_PROVIDER must be 'voicestudio' or 'elevenlabs'.")
    asr_base = os.environ.get("ASR_BASE_URL", "http://127.0.0.1:3900/v1").rstrip("/")
    voice_config = narration_config["providers"][provider]
    voice_id = os.environ.get(voice_config["voiceIdEnvironmentVariable"], voice_config.get("voiceId", "")).strip()
    model = os.environ.get(voice_config["modelEnvironmentVariable"], voice_config["model"])
    language = os.environ.get("TTS_LANGUAGE", "en")
    speed = float(os.environ.get("TTS_SPEED", str(narration_config["speed"])))
    tts_key = os.environ.get(voice_config.get("apiKeyEnvironmentVariable", ""), "") if voice_config.get("apiKeyEnvironmentVariable") else ""
    instructions = os.environ.get("TTS_INSTRUCTIONS", narration_config["styleInstructions"])
    asr_key = os.environ.get("ASR_API_KEY", "")
    sentence_pause_ms = int(os.environ.get(
        "NARRATION_SENTENCE_PAUSE_MS", str(narration_config["pausesMs"]["sentenceDefault"])
    ))
    concept_pause_ms = int(os.environ.get(
        "NARRATION_CONCEPT_PAUSE_MS", str(narration_config["pausesMs"]["conceptDefault"])
    ))
    join_pause_ms = int(os.environ.get(
        "NARRATION_JOIN_PAUSE_MS", str(narration_config.get("audioContinuity", {}).get("groupJoinPauseMs", 300))
    ))
    wpm_min = int(os.environ.get(
        "NARRATION_WPM_MIN", str(narration_config["targetWordsPerMinute"]["minimum"])
    ))
    wpm_max = int(os.environ.get(
        "NARRATION_WPM_MAX", str(narration_config["targetWordsPerMinute"]["maximum"])
    ))

    if args.reuse_audio:
        audio_path = args.reuse_audio.resolve()
    else:
        if not voice_id:
            raise SystemExit(f"Set {voice_config['voiceIdEnvironmentVariable']} to the selected provider voice.")
        print(
            f"Generating with {provider}, approved voice={voice_id}, model={model}, "
            f"speed={speed:.2f}x; continuous scene narration",
            flush=True,
        )
        if provider == "voicestudio":
            write_scene_audio(
                scenes, audio_path, voice_id=voice_id, model=model, speed=speed,
                language=language, instructions=instructions, join_pause_ms=join_pause_ms,
            )
        else:
            paced_markup = build_paced_markup(scenes, sentence_pause_ms, concept_pause_ms)
            pcm = request_audio(voice_id, tts_key, model, speed, paced_markup, "pcm_24000")
            write_pcm24_wav(audio_path, pcm)

    audio_duration = read_wav_duration(audio_path)
    print(f"Audio duration: {audio_duration:.3f}s ({audio_path})", flush=True)
    if args.generate_only:
        if args.reuse_audio:
            raise SystemExit("--generate-only cannot be combined with --reuse-audio.")
        return
    if args.reuse_transcription:
        transcript = json.loads(args.reuse_transcription.read_text())
    else:
        transcript = transcribe_words(audio_path, asr_base, asr_key, language, os.environ.get("ASR_PROMPT", ""))
        (args.export_dir / f"{file_slug}_voiceover_transcription.json").write_text(
            json.dumps(transcript, ensure_ascii=False, indent=2) + "\n"
        )
    aligned = transcript.get("words") or []
    if not aligned:
        raise RuntimeError("ASR returned no word timestamps; refusing to create unsynchronized captions.")

    aligned, _ = align_script_to_audio(script, aligned)
    expected_count = len(norm_tokens(script))
    if len(aligned) != expected_count:
        raise RuntimeError(f"Could not map all script words to actual audio timing: {len(aligned)} of {expected_count}")
    aligned, scene_refinements = refine_scene_timestamps(
        audio_path, scenes, scene_texts, aligned, asr_base, asr_key, language
    )
    exact_words = sum(1 for item in aligned if item.get("source") == "asr")
    transcript["sceneRefinements"] = scene_refinements
    (args.export_dir / f"{file_slug}_voiceover_transcription.json").write_text(
        json.dumps(transcript, ensure_ascii=False, indent=2) + "\n"
    )

    baseline_duration = float(content["duration_seconds"])
    final_hold = float(os.environ.get("FINAL_HOLD_SECONDS", "2.4"))
    if not 2.0 <= final_hold <= 3.0:
        raise SystemExit("FINAL_HOLD_SECONDS must be between 2.0 and 3.0 for the closing hold.")

    # Audio times define each scene boundary. The existing composition is
    # retimed piecewise into these intervals, keeping its motion intact.
    scene_records: list[dict[str, Any]] = []
    word_timings: list[dict[str, Any]] = []
    cursor = 0
    for index, scene in enumerate(scenes):
        count = len(norm_tokens(scene_texts[index]))
        segment_words = aligned[cursor:cursor + count]
        if len(segment_words) != count:
            raise RuntimeError(f"Could not align all words for scene {index + 1}")
        start = 0.0 if index == 0 else float(segment_words[0]["start"])
        end = float(aligned[cursor + count]["start"]) if index + 1 < len(scenes) else audio_duration
        scene_records.append({
            "sceneIndex": index,
            "scene": scene["scene"],
            "start": start,
            "end": max(start + 0.01, end),
            "narrationStart": float(segment_words[0]["start"]),
            "narrationEnd": float(segment_words[-1]["end"]),
            "baselineStart": float(scene["start"]),
            "baselineEnd": float(scene["end"]),
        })
        word_timings.extend({
            "word": str(word["word"]),
            "start": float(word["start"]),
            "end": float(word["end"]),
            "sceneIndex": index,
            "alignmentSource": str(word.get("source", "aligned_audio")),
        } for word in segment_words)
        cursor += count

    # Word-aligned phrase captions stay within their scene, and all subtitle
    # cards are capped at two short lines for portrait viewing.
    subtitle_cues: list[dict[str, Any]] = []
    srt_blocks: list[str] = []
    cue_number = 1
    cursor = 0
    for scene_index, scene in enumerate(scenes):
        count = len(norm_tokens(scene_texts[scene_index]))
        scene_words = aligned[cursor:cursor + count]
        cursor += count
        max_phrase_words = int(os.environ.get("SUBTITLE_MAX_WORDS", "6"))
        min_phrase_words = int(os.environ.get("SUBTITLE_MIN_WORDS", "3"))
        max_lines = int(os.environ.get("SUBTITLE_MAX_LINES", "2"))
        wrap_chars = int(os.environ.get("SUBTITLE_WRAP_CHARS", "42"))
        for phrase in split_phrases(scene_words, min_phrase_words, max_phrase_words):
            text_tokens = [str(word["word"]).strip() for word in phrase]
            lines = caption_lines(text_tokens, wrap_chars, max_lines)
            start = max(0.0, float(phrase[0]["start"]) - 0.04)
            end = min(audio_duration, float(phrase[-1]["end"]) + 0.12)
            # Keep neighboring captions from overlapping during their fade.
            if subtitle_cues:
                previous = subtitle_cues[-1]
                if start < float(previous["end"]):
                    previous["end"] = max(float(previous["start"]) + 0.04, start - 0.02)
                    previous["end"] = max(float(previous["start"]) + 0.04, previous["end"])
                    srt_blocks[-1] = (
                        f"{cue_number - 1}\n{srt_timestamp(previous['start'])} --> {srt_timestamp(previous['end'])}\n"
                        + "\n".join(previous["lines"])
                    )
            configured_keywords = {str(word).lower() for word in scenes[scene_index].get("key_terms", [])}
            configured_keywords |= KEYWORDS
            keywords = [token.strip(".,!?;:").lower() for token in text_tokens]
            keywords = list(dict.fromkeys(token for token in keywords if token in configured_keywords))[:2]
            cue = {
                "start": start,
                "end": max(start + 0.08, end),
                "lines": lines,
                "keywords": keywords,
                "sceneIndex": scene_index,
            }
            subtitle_cues.append(cue)
            srt_blocks.append(
                f"{cue_number}\n{srt_timestamp(cue['start'])} --> {srt_timestamp(cue['end'])}\n"
                + "\n".join(lines)
            )
            cue_number += 1

    timing = {
        "title": content["title"],
        "provider": provider,
        "model": model,
        "voiceId": voice_id,
        "language": language,
        "speed": speed,
        "audioFile": audio_path.name,
        "audioDuration": audio_duration,
        "finalHoldSeconds": final_hold,
        "videoDuration": audio_duration + final_hold,
        "frameRate": int(content["frame_rate"]),
        "resolution": content["resolution"],
        "subtitleStyle": {
            "fontSize": float(os.environ.get("SUBTITLE_FONT_SIZE", "38")),
            "maxLines": int(os.environ.get("SUBTITLE_MAX_LINES", "2")),
            "maxPhraseWords": int(os.environ.get("SUBTITLE_MAX_WORDS", "6")),
            "minPhraseWords": int(os.environ.get("SUBTITLE_MIN_WORDS", "3")),
            "wrapCharacters": int(os.environ.get("SUBTITLE_WRAP_CHARS", "42")),
            "fadeSeconds": float(os.environ.get("SUBTITLE_FADE_SECONDS", "0.12")),
        },
        "sceneTimings": scene_records,
        "wordTimings": word_timings,
        "subtitleCues": subtitle_cues,
        "alignment": "Configured ASR word timestamps mapped to the approved narration input",
        "narrationPacing": {
            "targetWordsPerMinute": {"minimum": wpm_min, "maximum": wpm_max},
            "measuredWordsPerMinute": round(expected_count * 60 / audio_duration, 1),
            "sentencePauseMs": sentence_pause_ms if provider == "elevenlabs" and not args.reuse_audio else None,
            "sentencePauseStrategy": "provider-native punctuation" if provider == "voicestudio" and not args.reuse_audio else "provider markup" if not args.reuse_audio else None,
            "conceptPauseMs": concept_pause_ms if not args.reuse_audio else None,
            "providerGeneratedAtSpeed": speed if not args.reuse_audio else None,
            "measuredDurationSeconds": audio_duration,
        },
        "wordAlignment": {"scriptWords": expected_count, "exactASRMatches": exact_words,
                           "interpolatedASRReplacements": expected_count - exact_words,
                           "asrTranscript": transcript.get("text", "")},
    }
    timing_path = args.export_dir / f"{file_slug}_scene_timing.json"
    srt_path = args.export_dir / f"{file_slug}_reel_voiceover.srt"
    timing_path.write_text(json.dumps(timing, ensure_ascii=False, indent=2) + "\n")
    srt_path.write_text("\n\n".join(srt_blocks) + "\n")
    print(f"Word-aligned phrases: {len(subtitle_cues)} (SRT: {srt_path})")
    print(f"Scene timing: {timing_path}; video duration: {timing['videoDuration']:.3f}s")
    measured_wpm = timing["narrationPacing"]["measuredWordsPerMinute"]
    if not wpm_min <= measured_wpm <= wpm_max:
        print(
            f"Pacing check: {measured_wpm:.1f} WPM is outside {wpm_min}–{wpm_max}; "
            "adjust TTS_SPEED and regenerate through the selected provider.",
            flush=True,
        )
    else:
        print(f"Pacing check: {measured_wpm:.1f} WPM is within {wpm_min}–{wpm_max}.", flush=True)


if __name__ == "__main__":
    main()
