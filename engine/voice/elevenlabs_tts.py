"""Provider-native ElevenLabs synthesis helpers for technical narration."""

from __future__ import annotations

import html
import json
import re
import urllib.error
import urllib.parse
import urllib.request
import wave
from pathlib import Path
from typing import Any


def request_audio(
    voice_id: str,
    api_key: str,
    model: str,
    speed: float,
    paced_text: str,
    output_format: str = "pcm_24000",
) -> bytes:
    """Call ElevenLabs with the exact voice ID and provider-native controls."""
    if not api_key:
        raise RuntimeError("Set ELEVENLABS_API_KEY in the render environment.")
    if not voice_id:
        raise RuntimeError("Set ELEVENLABS_VOICE_ID to the exact approved voice ID.")
    if model.lower() in {"eleven_v3", "eleven_v4", "eleven_v4_turbo"}:
        raise RuntimeError(
            f"{model} does not support the required speed and SSML break controls. "
            "Choose a speed-capable ElevenLabs model such as eleven_multilingual_v2."
        )
    if not 0.7 <= speed <= 1.2:
        raise RuntimeError("ElevenLabs TTS speed must be between 0.7x and 1.2x.")
    url = (
        "https://api.elevenlabs.io/v1/text-to-speech/"
        + urllib.parse.quote(voice_id, safe="")
        + "?"
        + urllib.parse.urlencode({"output_format": output_format})
    )
    body = json.dumps({
        "text": paced_text,
        "model_id": model,
        "voice_settings": {"speed": speed},
    }).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json", "xi-api-key": api_key},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=900) as response:
            result = response.read()
            content_type = response.headers.get("Content-Type", "")
    except urllib.error.HTTPError as error:
        detail = error.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"ElevenLabs TTS returned HTTP {error.code}: {detail}") from error
    if "json" in content_type or result.lstrip().startswith(b"{"):
        raise RuntimeError("ElevenLabs returned an error payload instead of audio.")
    if not result:
        raise RuntimeError("ElevenLabs returned an empty audio payload.")
    if output_format == "pcm_24000" and len(result) % 2:
        raise RuntimeError("ElevenLabs returned invalid 24 kHz PCM audio.")
    return result


def build_paced_markup(
    scenes: list[dict[str, Any]], sentence_pause_ms: int, concept_pause_ms: int
) -> str:
    """Insert SSML break instructions without changing any spoken words."""
    if not 400 <= sentence_pause_ms <= 600:
        raise ValueError("Sentence pauses must be 400–600 ms.")
    if not 700 <= concept_pause_ms <= 1000:
        raise ValueError("Major-concept pauses must be 700–1000 ms.")
    paced: list[str] = []
    for scene_index, scene in enumerate(scenes):
        sentences = [
            part.strip()
            for part in re.split(r"(?<=[.!?])\s+", scene["voiceover"].strip())
            if part.strip()
        ]
        for sentence_index, sentence in enumerate(sentences):
            paced.append(html.escape(sentence, quote=False))
            last_sentence = sentence_index == len(sentences) - 1
            last_scene = scene_index == len(scenes) - 1
            if last_sentence and last_scene:
                continue
            pause_ms = concept_pause_ms if last_sentence else sentence_pause_ms
            paced.append(f'<break time="{pause_ms / 1000:.2f}s" />')
    return " ".join(paced)


def build_paced_text_markup(text: str, sentence_pause_ms: int, concept_pause_ms: int) -> str:
    """Treat blank-line separated paragraphs as major concepts."""
    scenes = [
        {"voiceover": paragraph.strip()}
        for paragraph in re.split(r"\n\s*\n", text.strip())
        if paragraph.strip()
    ]
    return build_paced_markup(scenes, sentence_pause_ms, concept_pause_ms)


def write_pcm24_wav(path: Path, pcm: bytes) -> None:
    """Wrap mono signed 16-bit 24 kHz PCM in the pipeline WAV container."""
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(24000)
        output.writeframes(pcm)
