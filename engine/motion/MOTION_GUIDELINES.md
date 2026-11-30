# Engineering Whiteboard Motion System Guidelines

These rules keep the approved Engineering Whiteboard visual system intact while
making voice-led technical explainers easier to follow. They add no changes to
the theme, typography, palette, isometric objects, animation engine, or
educational content.

## Narration identity and generation

- Generate narration through the configured ElevenLabs account and the exact
  approved voice ID in `ELEVENLABS_VOICE_ID`. Never infer an ID from an audio
  filename, select another voice, or silently fall back to another provider.
- Keep `ELEVENLABS_API_KEY` in the render environment. Do not commit API keys.
- Start with provider speed `0.85x`; do not slow existing audio with time
  stretching. Use a speed-capable model that also supports natural pause
  controls. The default `eleven_multilingual_v2` supports both settings.
- Measure the generated narration duration and report effective words per
  minute. Target 125–140 WPM, including the planned pauses. If the generated
  take is outside that range, adjust the provider speed and regenerate through
  ElevenLabs; do not alter playback speed after generation.

## Pauses and comprehension time

- Use a natural 400–600 ms pause between sentences (default 500 ms).
- Use a 700–1000 ms pause between major concepts (default 850 ms). A scene
  boundary is a major-concept boundary unless a scene explicitly overrides it.
- Send pause markup as provider instructions, not spoken text. Preserve the
  authored narration words exactly.
- Pause placement should leave enough time for viewers to read the relevant
  diagram state and observe its motion.

## Timing, subtitles, and duration

- Retiming starts from the measured generated audio and its word timestamps.
  Scene boundaries, animation events, subtitle cues, burned-in captions, and
  SRT export use those measured timestamps.
- Keep animation events tied to the phrase that explains them. Do not schedule
  scenes from a fixed estimated narration duration.
- Let total video length follow the generated narration plus the configured
  closing hold. Do not force a 30-second duration or time-stretch narration to
  fit a target length.
- Preserve the current audio normalization configuration in
  `engine/voice/audio_mastering.json`.
- Retain the current mobile subtitle rules: Excalifont, existing brand colors,
  short natural phrases, no more than two lines, restrained transitions, and
  timestamps derived from the generated audio.

## Configuration

`engine/voice/narration_guidelines.json` holds the provider speed, pace target,
pause ranges, and dynamic-duration rules. `engine/voice/.env.example` lists the
environment variables used by the generation pipeline. Keep all per-video
voiceover text in its existing content file; pacing markup is added only when
building the provider request.
