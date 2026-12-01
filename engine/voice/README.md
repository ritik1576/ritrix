# Narration and subtitle pipeline

`generate_reel_voiceover.py` reads the approved scene narration, generates audio
through the configured provider, measures the actual WAV, obtains word-level
timestamps from the configured ASR endpoint, and writes synchronized scene
timings and SRT captions. Provider choice does not change the script, visual
composition, or renderer.

## Providers and voice identity

VoiceStudio is the default local provider. It needs no account, paid
subscription, or API key when accessed at `http://127.0.0.1:3900/v1`. The
project's approved reference clone is selected with `VOICESTUDIO_VOICE_ID`;
keep the same profile ID across episodes for voice continuity. The generator
tries one provider request for the full script. If VoiceStudio's per-request
compute limit requires it, it groups complete scenes into requests no longer
than the configured character cap, then adds a short 300 ms join pause. This
keeps the number of synthesized takes low; it never adds the previous 850 ms
pause after every scene. Sentence cadence within each request comes from
natural provider prosody. The old
Load Balancer MP3 may be used only as voice-reference material; it is never
used as Episode 01 narration audio.

ElevenLabs remains an optional provider. To use it in a future run, set
`TTS_PROVIDER=elevenlabs`, `ELEVENLABS_API_KEY`, and the exact approved
`ELEVENLABS_VOICE_ID` in the private environment. The pipeline never chooses a
voice automatically. Manual audio import remains available when no provider is
reachable.

Configuration lives in `narration_guidelines.json`; private values belong in
the ignored `engine/voice/.env` file or shell environment, not source code.
Copy `.env.example` once, keep it private, then load it for a local session:

```sh
cp engine/voice/.env.example engine/voice/.env
set -a
source engine/voice/.env
set +a
```

VoiceStudio's `tts-1` alias uses the active local engine and supports profile
voice IDs, provider-native speed, WAV output, and style instructions. Start the
VoiceStudio desktop app before generating. The approved starting speed is
0.85x; measured speaking pace should be 125–140 words per minute. If the
generated audio falls outside that range, adjust `TTS_SPEED` and regenerate
through the provider. Never time-stretch narration to fit a preset video
duration.

## Generate and synchronize a Reel

```sh
python3 engine/voice/generate_reel_voiceover.py \
  --content export/content/system-design-s01e01/video_content.json \
  --export-dir export/content/system-design-s01e01/production/audio_sync
```

The command writes a new provider-generated WAV, transcription JSON, actual
word-aligned SRT and timing JSON. Scene changes use the actual voiceover
timestamps. Sentence and concept cadence comes from natural provider
punctuation and paragraph prosody. The final visual
hold defaults to 2.4 seconds, so total Reel duration follows the narration.

For a manually recorded or externally generated track, use the existing import
path instead:

```sh
python3 engine/content_pipeline/import_audio.py \
  --package export/content/system-design-s01e01 \
  --audio /path/to/approved_voiceover.wav
```

Import canonicalizes and normalizes audio, obtains real word-level ASR
timestamps, aligns storyboard anchor phrases and creates subtitles and the
animation event timeline. Audio-mastering targets remain -16 LUFS with true
peak below -1 dBTP. Captions use Excalifont, brand colors, short phrase groups,
and no more than two lines.

## Evaluate a local model or narration change

Keep the approved VoiceStudio model and profile in production until the owner
approves side-by-side samples. Follow `VOICE_QUALITY_UPGRADE.md`; it records
the installed-app audit, known chunk seams, model limitations and license
checks. Use the fixed script and raw-WAV benchmark helper under
`quality_upgrade/` for every candidate. Do not treat waveform or loudness
results as a naturalness score, and do not replace the selected model based on
an unreviewed checkpoint or one synthetic sample. Store listening decisions
in `quality_upgrade/comparison_template.json` after the files have been heard.

Run continuity checks on the provider WAV, normalized WAV, and a decoded WAV
export of the final MP4 audio. The validator reports exact-silence runs,
silence-edge levels, clipping, duration, and (when comparing files) similarity
of their 10 ms loudness envelopes. It does not alter audio or treat ordinary
speech pauses as errors:

```sh
python3 engine/voice/validate_audio_continuity.py /path/to/narration.wav \
  --report /path/to/narration_continuity.json
python3 engine/voice/validate_audio_continuity.py /path/to/normalized.wav \
  --compare /path/to/final_mp4_audio_decoded.wav \
  --report /path/to/final_continuity.json
```

## Existing Load Balancer integration renderer

The same timing generator supports `engine/content/how_load_balancer_works.json`.
Compile and render with its current adapter, then mux audio as documented in
the project's content production workflow. The Episode 01 renderer uses the
existing whiteboard composition and voice timing adapter; no rendering engine
or visual component is introduced here.
