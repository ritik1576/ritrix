# Local voice quality audit

This is a read-only audit of the installed VoiceStudio and the project's
narration path. The production voice settings remain unchanged until a new
sample set passes one consolidated listening review.

## Audit findings

- Installed app: VoiceStudio **0.5.8**, bundled backend version **0.5.8**.
- Live backend build Git revision: **`c1050c16d`**, reported by the API on
  2026-12-01; version is **0.5.8**. The on-disk bundle helper alone does not
  reveal this field, so use `/system/info` for later installed-build audits.
- Hardware: Apple M1, 8 CPU cores, 16 GB unified memory. The installed MLX
  adapter is Apple Silicon-specific and sets the MLX random seed when one is
  supplied. VoiceStudio's UI most recently reported 6.9/16.0 GB RAM in use and
  Apple Silicon MPS available (5.7 GB reported by the engine panel).
- Saved profile: the selected profile is `Lyan (approved sample, clean
  reference)`, ID `2354abd1`. Its API record points to a local 15.76-second
  profile WAV and contains a transcript that disagrees at the final phrase
  (“external info” in audio versus “external influence” in text). Signal
  comparison did not verify that this profile WAV came from the root MP3.
  Profile metadata does not mark verified ownership or provide a consent
  basis. The speaker/reference link and public-use rights remain unconfirmed.
- Runtime status: after the user restarted VoiceStudio, the API passed health
  and synthesis checks. It later returned HTTP 500 for the complete-script
  benchmark request, then stopped accepting connections on port 3900. The app
  still showed “Local — Engine ready” and a backend shutdown warning; that UI
  state did not reflect API availability.
- Current project configuration: provider-independent scripts select local
  VoiceStudio through the OpenAI-compatible `tts-1` alias, an environment
  selected profile ID, speed 0.85, and a 300-character scene grouping limit.
  Existing Episode 01 production metadata identifies profile `2354abd1`. An
  ignored, mode-0600 `engine/voice/.env` now holds the local endpoint and
  provider settings; no API secret is needed for local requests. This file
  mirrors the existing configuration and does not change tracked production
  settings. The benchmark verified OmniVoice and `k2-fsa/OmniVoice` before
  requests while the API was available. Re-verify the active engine and exact
  model on every later request; when the API is offline, the active selection
  cannot be verified.
- Root reference file: `ElevenLabs_2026-11-25T06_59_16_Lyan - Female
  Genuine Casual Ads_pvc_s50_sim100_v4.mp3`, 30.511 seconds, mono, 44.1 kHz,
  128 kb/s. SHA-256:
  `475b5baa4b075c11f01298269d21e810f02246345ca81ebe8935cf0a515c004e`.
  The original was preserved. VoiceStudio Whisper produced a transcript saved
  as `export/voice_quality_benchmark/2026-12-01/reference_transcript.txt`.
  The `.filters` sidecar is an FFmpeg timed caption-filter graph; it contains
  captions for the full root narration and agrees with the root ASR. It is not
  a plain transcript file. The profile transcript is a shortened/mismatched
  version. The profile-to-root link and speaker authorization for public use
  have not been verified.
- Current generation is **not one provider call for the complete Episode 02
  script**: `write_scene_audio()` groups at scene boundaries under the 300
  character cap and inserts 300 ms zero-valued audio between groups. This is a
  possible source of audible joins, although no new Episode 02 audio exists to
  confirm it. VoiceStudio's internal long-text path can itself split at natural
  sentence boundaries and crossfade 50 ms by default. The client's small cap
  can therefore add an extra layer of joins and should be evaluated against a
  single continuous provider request before it is changed.
- Episode 01's earlier export used six independent scene requests and five
  exact 850 ms silences at 8.153–9.003, 17.775–18.625, 29.189–30.039,
  34.094–34.944, and 39.750–40.600 seconds. The subsequent approved render
  reduced this to three requests with two 300 ms digital-silence joins at
  17.036–17.336 and 37.533–37.833 seconds. Their surrounding 200 ms RMS
  changes were +2.11 dB and +6.22 dB. The archived report calls these the only
  remaining structural seams; waveform evidence cannot determine whether the
  speaker's pitch or timbre audibly shifts. This makes separate provider
  requests and silent joins the supported cause to investigate first, rather
  than normalization or AAC export. The final MP4 audio closely follows the
  normalized WAV (0.9983 envelope correlation; 1.3 ms AAC duration difference),
  has no clipped samples, and meets the approved loudness range (-16.44 LUFS,
  -1.26 dBTP). No time stretching was reported. Details are in
  `export/content/system-design-s01e01/production/audio_sync/audio_continuity_report.md`.

## Issue #3730 check

The upstream report describes a per-chunk seed increment and inconsistent seed
forwarding across pause spans. The installed `generation.py` source was
inspected directly. Both native OmniVoice and adapter paths call the seed helper
with the same `used_seed` for every chunk/span; the adapter forwards it on each
call. This matches upstream commit `3a8b3c6` and the maintainer's stated fix in
VoiceStudio `0.5.8-beta.4`, so the bundled 0.5.8 source includes the fix.
This confirms code presence, not the identity quality of any generated take.

## Model fit on this Mac

| Candidate | Installed adapter evidence | Voice match and licensing status | Decision |
| --- | --- | --- | --- |
| Qwen3-TTS 0.6B Base, MLX | Present in `models.yaml` as `mlx-community/Qwen3-TTS-12Hz-0.6B-Base-8bit`; the live `/engines/tts` response reports MLX available, but `/models` says this checkpoint is not installed. The bundled adapter recognizes Qwen Base reference audio and transcript. | The live license endpoint says `acceptance: not_required`, but also `readiness: not_verified`, with component closure, artifact manifest, terms, and upstream access blockers. | Candidate for later internal comparison after provenance review. Do not treat the no-acceptance-needed response as production clearance or install/use it to produce published content yet. |
| Qwen3-TTS 1.7B Base | The upstream model exists, but neither installed catalog nor live model list contains 1.7B Base; they contain 1.7B VoiceDesign instead. | VoiceDesign is a different model and is not a substitute for reference cloning. | Not benchmarkable in the current installation without an explicit supported Base checkpoint. |
| VoxCPM2 | Live `/engines/tts` reports the CUDA-oriented `voxcpm2` package unavailable. The 8-bit MLX checkpoint is not installed and its VoiceStudio catalog note says it does not clone/design a voice. VoiceStudio 0.5.8 also has a reported issue where the MLX VoxCPM2 cloning screen ignores the selected profile; that issue is listed as fixed in 0.5.9-beta.8. | Live license review remains unverified with incomplete component/provenance evidence. | Not a valid same-voice comparison on this M1 installation. Do not use the MLX catalog entry for this voice-matching benchmark. |

The upstream Qwen documentation distinguishes Base voice-cloning models from
VoiceDesign and CustomVoice. VoiceStudio's own current MLX guide appears stale
about Qwen cloning, but the *installed adapter source* explicitly contains a
Qwen Base reference-cloning path. Always trust the installed code and selected
checkpoint over the older guide. Upstream model licenses do not by themselves
clear a converted checkpoint, its dependent components, or a reference voice
for this production use.

## Live recheck: 2026-12-01

The local API now responds with HTTP 200 on `/health`, `/v1/models`, and
`/openapi.json`. `/system/info` reports build `c1050c16d`, VoiceStudio 0.5.8,
Apple M1, 16 GB RAM, and MPS. `/engines/tts` confirms the active engine is
`omnivoice`, active model `k2-fsa/OmniVoice`, with accelerated MPS routing and
no environment override. The model was unloaded before synthesis; the short
request below loaded and ran it successfully.

One seven-word smoke sample was generated with the saved profile ID
`2354abd1`, current active-engine alias `tts-1`, speed 0.85, and English. It is
not a candidate comparison take and has not been listened to:

- WAV: `/tmp/ritrix-voicestudio-smoke/active-omnivoice-smoke.wav`
- Duration: 3.267 s; measured duration-inclusive rate: 128.55 WPM
- First-request elapsed time: 76.792 s (includes cold model load)
- PCM: mono, 24 kHz, 16-bit; sample peak -1.974 dBFS; RMS -17.8 dBFS
- SHA-256: `ede46a0a9d31d886d878ad0331e18b1644864882faa04c0bb043fd0dcab8da0a`

The fixed-script benchmark was subsequently run in
`export/voice_quality_benchmark/2026-12-01/`. Sample A completed using four
OmniVoice calls under the current application grouping/join rules. It is
60.269 seconds for 124 words (123.45 WPM), with three expected 300 ms exact
silence joins and no clipped samples. The raw WAV measures −19.18 LUFS and
−1.56 dBTP. The mastered listening copy measures −16.46 LUFS and −1.50 dBTP.
An Accurate-mode Whisper large-v3 MLX ASR pass completed on Sample A. After
normalizing punctuation and the common “back end/backend” spelling, WER was
2.4% (one substitution, no deletions, two insertions): the first
“PostgreSQL” was recognized as “Bosb Skræskræl,” while the later occurrence
was correct; “Fluence” appeared twice as an ASR insertion. Those extra words
may be ASR hallucinations or audible artifacts and require human listening to
resolve. ASR does not establish subjective naturalness or voice consistency.

Sample B used the same script, OmniVoice model, reference profile, seed,
language, speed, and narration style in one provider request. The request
returned HTTP 500, but the VoiceStudio render trace around it reports one
synthesis call completing in 103.83 seconds, no synthesis-stage failures, and
overall outcome `complete`. No WAV was returned or recovered from history.
After one app restart, port 3900 still refused connections despite the UI
showing “Engine ready.” The UI's own speed slider only supports 0.1 steps and
does not expose the benchmark seed, so a GUI-generated take would not be an
equivalent replacement. See the benchmark folder report for details.

Sample C was not installed or run. The Qwen 0.6B Base MLX candidate's live
license record remained `readiness: not_verified`, with artifact manifest,
component closure, terms, and upstream-access checks unresolved. VoxCPM2 is
not a valid voice-matched candidate in this installation. No model provenance
safeguard was bypassed.

Do not change the production configuration until Sample B (or a documented
provider-supported alternative) completes, generated audio receives ASR and
human listening review, and the profile/reference link and speaker rights are
confirmed. No human naturalness judgment has been made.

After VoiceStudio is serving again:

1. Confirm `/v1/models` and the reported build commit; verify the active engine
   and exact checkpoint in the VoiceStudio model catalogue.
2. Confirm the saved profile ID points to the approved reference, with an
   accurate transcript and a fixed seed. Do not print the profile database or
   private environment values into logs.
3. Retry Sample B once with the benchmark's identical parameters and full
   narration. If it fails again, capture the VoiceStudio backend error log;
   do not silently fall back to additional chunking.
4. Compare ASR transcript omissions/repeats, speech rate, duration, clipping,
   silence, and loudness. Then listen to equally loud copies for pronunciation,
   pacing, timbre continuity, joins, and artifacts. Metrics do not establish
   naturalness.
5. Only after owner approval, rights confirmation, and the consolidated
   listening review, pin the selected model revision/settings and change the
   production provider configuration. Keep the current configuration until
   then.

The completed benchmark uses the fixed script and files listed in
`export/voice_quality_benchmark/2026-12-01/comparison_report.md`. Retain raw
provider WAVs. Apply the project's −16 LUFS / −1 dBTP mastering once to a
separate listening/delivery copy; do not benchmark normalized copies as if
they were raw model output.

Example after the API is serving and VoiceStudio is configured for the exact
checkpoint under test:

```sh
export VOICESTUDIO_VOICE_ID='<approved saved profile ID>'
python3 engine/voice/quality_upgrade/run_sample.py \
  --label current-approved \
  --checkpoint '<active engine and pinned checkpoint>' \
  --model tts-1
python3 engine/voice/quality_upgrade/run_sample.py \
  --label qwen3-tts-06b-base-mlx \
  --checkpoint 'mlx-community/Qwen3-TTS-12Hz-0.6B-Base-8bit@50f45ef0047cde7e84c2ef04326acb8ada2436a7' \
  --model mlx-audio
```

For the MLX run, first select and verify that checkpoint in VoiceStudio's model
catalogue. The API's `mlx-audio` ID selects an engine, not necessarily a unique
checkpoint. The benchmark tool labels the chosen checkpoint as operator
verified and never claims the backend independently attested it. Its built-in
measurements are duration, generation time, word rate, PCM peak, and RMS; fill
integrated LUFS, true peak, ASR omissions, server peak memory, and listening
judgment only with measurements from the relevant tools.

## Pronunciation notes

`pronunciation_dictionary.json` separates display spelling from spoken hints.
VoiceStudio's generic speech request has no documented cross-engine lexicon
field; the Qwen Base adapter also does not accept generic delivery instructions.
The file is therefore an approved-reference aid, not an automatic text rewrite.
Keep subtitles and scripts in their proper spelling. Add engine-specific
pronunciation support only after the selected adapter's API is verified and
alignment can map spoken aliases back to the written terms.

## Sources checked

- [VoiceStudio issue #3730](https://github.com/debpalash/VoiceStudio/issues/3730)
  and [VoiceStudio issue #4344](https://github.com/debpalash/VoiceStudio/issues/4344)
- [Qwen3-TTS upstream repository and model-family guide](https://github.com/QwenLM/Qwen3-TTS)
- [VoiceStudio MLX engine guide](https://github.com/debpalash/VoiceStudio/blob/main/docs/engines/mlx-audio.md)
- [Installed Qwen3-TTS 0.6B Base MLX model card](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-0.6B-Base-8bit)
- [OpenBMB VoxCPM repository](https://github.com/OpenBMB/VoxCPM)
