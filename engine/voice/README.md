# Reel narration pipeline

`generate_reel_voiceover.py` reads scene narration from
`engine/content/how_load_balancer_works.json`, generates speech with ElevenLabs
using the exact configured `ELEVENLABS_VOICE_ID`, measures the returned audio,
and asks the configured ASR endpoint for word timestamps. VoiceStudio is used
for local transcription only. The generation pipeline will not select a
fallback provider or voice.

The reusable voice, speed, pause, and duration policy is documented in
`engine/voice/narration_guidelines.json` and
`engine/motion/MOTION_GUIDELINES.md`. The starting speed is 0.85x. Sentence
breaks default to 500 ms and major-concept/scene breaks to 850 ms. Generated
effective pace is measured against the 125–140 WPM target. Total video length
follows the actual narration duration plus its closing hold; it is not fixed at
30 seconds. Pacing markup is added to the provider request only, so spoken
content stays as authored.

The pipeline writes the narration script, voiceover WAV, scene timing JSON,
word-derived phrase cues, and SRT into `export/`. If the full-track transcript
misses a line, that line is re-transcribed with its own scene text as context.
Only missing words are interpolated across the recognized audio span. Set
`ASR_REFINE_SCENES=0` to turn off the extra scene passes.

`audio_mastering.json` defines the reusable mastering target (-16 LUFS and
below -1 dBTP). `normalize_audio.py` writes a separate normalized WAV and a
measurement report, leaving the generated source WAV intact. Subtitle rules
are configured in the same timing JSON (font size, phrase word limits, wrap
width, and two-line cap).

## Run the Load Balancer integration

Set `ELEVENLABS_API_KEY` and the exact approved `ELEVENLABS_VOICE_ID` in the
render environment. Do not store the API key in the repository. Start
VoiceStudio locally for word-level transcription. Copy `.env.example` to the
git-ignored `.env`, fill the key and exact Voice ID there, then source `.env`
and generate the first 0.85x take:

```sh
cp engine/voice/.env.example engine/voice/.env
# One-time setup: edit engine/voice/.env with the exact Voice ID and API key.
# On later runs, skip the copy so your private values remain in place.
set -a
source engine/voice/.env
set +a
python3 engine/voice/generate_reel_voiceover.py
python3 engine/voice/normalize_audio.py \
  --input export/how_load_balancer_works_voiceover.wav \
  --output export/how_load_balancer_works_voiceover_normalized.wav \
  --report export/how_load_balancer_works_audio_mastering.json
python3 engine/voice/generate_reel_voiceover.py \
  --reuse-audio export/how_load_balancer_works_voiceover_normalized.wav
```

Render the existing composition with its audio-derived timing and mix the
generated voiceover into the MP4:

```sh
swiftc -module-cache-path /private/tmp/swift-module-cache \
  engine/renderer/render_load_balancer_reel.swift \
  -o /private/tmp/render_load_balancer_reel_refined

LOAD_BALANCER_TIMING_JSON=export/how_load_balancer_works_scene_timing.json \
LOAD_BALANCER_OUTPUT_PATH=export/how_load_balancer_works_reel_voiceover_refined_visual.mp4 \
/private/tmp/render_load_balancer_reel_refined

swiftc -module-cache-path /private/tmp/swift-module-cache \
  engine/renderer/mux_reel_audio.swift \
  -o /private/tmp/mux_reel_audio_refined

LOAD_BALANCER_TIMING_JSON=export/how_load_balancer_works_scene_timing.json \
MUX_VIDEO_PATH=export/how_load_balancer_works_reel_voiceover_refined_visual.mp4 \
VOICEOVER_AUDIO_PATH=export/how_load_balancer_works_voiceover_normalized.wav \
MUX_OUTPUT_PATH=export/how_load_balancer_works_reel_voiceover_refined.mp4 \
/private/tmp/mux_reel_audio_refined
```

Optional music is off by default. Set `BACKGROUND_MUSIC_PATH` and adjust
`BACKGROUND_MUSIC_VOLUME` and `BACKGROUND_MUSIC_DUCKED_VOLUME` to enable it.
`ELEVENLABS_MODEL` defaults to `eleven_multilingual_v2`, which supports the
configured speed and SSML breaks. Keep the ElevenLabs key and exact voice ID in
environment variables; `ASR_BASE_URL` can remain pointed at local VoiceStudio.
