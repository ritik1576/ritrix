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
  supplied. VoiceStudio's UI reports 6.0/16.0 GB RAM in use and Apple Silicon
  MPS available (6.6 GB reported by the engine panel).
- Saved profile: the open VoiceStudio UI contains and has selected
  `Lyan (approved sample, clean reference)`. Its profile editor shows a
  reference transcript matching the available `.filters` sidecar. The
  profile's audio control is disabled and shows 0:00 / 0:00, so its underlying
  audio file cannot be verified in the current app state. The profile exists;
  the link between that profile and the root MP3 is not independently
  confirmed.
- Runtime status on the first check: the UI showed “Local — Engine ready” plus
  a prior backend shutdown warning, while port 3900 refused connections. After
  the user restarted VoiceStudio, the API became available and passed the
  health and synthesis checks below.
- Current project configuration: provider-independent scripts select local
  VoiceStudio through the OpenAI-compatible `tts-1` alias, an environment
  selected profile ID, speed 0.85, and a 300-character scene grouping limit.
  Existing Episode 01 production metadata identifies the approved profile as
  `2354abd1`; the current shell environment has no `VOICESTUDIO_*` variables
  and `engine/voice/.env` is absent, so the command-line workflow cannot
  authenticate to the profile until the private environment file is loaded.
  `tts-1` resolves to the server's *active* engine, so the actual engine,
  selected checkpoint, profile row/seed, and loaded model are unknown while
  the API is offline. The example files are defaults, not evidence of the
  running app configuration.
- Approved root reference: `ElevenLabs_2026-11-25T06_59_16_Lyan - Female
  Genuine Casual Ads_pvc_s50_sim100_v4.mp3`, 30.511 seconds, mono, 44.1 kHz,
  128 kb/s. SHA-256:
  `475b5baa4b075c11f01298269d21e810f02246345ca81ebe8935cf0a515c004e`.
  The original was preserved. The available `.filters` sidecar is a render
  filter string, not a clean reference transcript. No verified transcript was
  found alongside the MP3. Use the saved VoiceStudio profile only if it points
  to this authorized voice and carries a verified transcript; otherwise
  transcribe and owner-check the reference before creating a new profile.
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

One seven-word smoke sample was generated with the approved saved profile ID
`2354abd1`, current active-engine alias `tts-1`, speed 0.85, and English. It is
not a candidate comparison take and has not been listened to:

- WAV: `/tmp/ritrix-voicestudio-smoke/active-omnivoice-smoke.wav`
- Duration: 3.267 s; measured duration-inclusive rate: 128.55 WPM
- First-request elapsed time: 76.792 s (includes cold model load)
- PCM: mono, 24 kHz, 16-bit; sample peak -1.974 dBFS; RMS -17.8 dBFS
- SHA-256: `ede46a0a9d31d886d878ad0331e18b1644864882faa04c0bb043fd0dcab8da0a`

The saved reference profile resolved well enough for a successful generation.
No ASR comparison, integrated LUFS/true-peak calculation, peak-memory
measurement, or subjective listening was performed. The later status query
shows the app idle and the model unloaded again.

The fixed-script side-by-side comparison remains pending: the current engine
works, but Qwen Base is not installed and its live license record remains
`readiness: not_verified`; no model provenance safeguard was bypassed. VoxCPM2
is unavailable as a voice-matched candidate in this installation. Do not
change the production configuration until a candidate has passed review and
listening approval.

After it is online:

1. Confirm `/v1/models` and the reported build commit; verify the active engine
   and exact checkpoint in the VoiceStudio model catalogue.
2. Confirm the saved profile ID points to the approved reference, with an
   accurate transcript and a fixed seed. Do not print the profile database or
   private environment values into logs.
3. Review and accept the candidate model and dependent license evidence through
   VoiceStudio's normal license UI. Do not bypass acceptance.
4. Generate two short WAVs from the same script, at the same 0.85 speed, with
   the same approved reference profile and style settings. Start with the
   current engine and the Qwen3-TTS 0.6B Base MLX adapter. Do not include
   VoiceDesign or preset voices as if they were reference clones.
5. Compare speech rate, duration, clipping, silence, ASR omissions/repeats, and
   loudness objectively. Then listen for pronunciation, Indian-English
   character, warmth, pacing, timbre continuity, joins, and artifacts. Metrics
   do not establish naturalness.
6. Only after owner approval, pin the selected model revision/settings and
   change the production provider configuration. Keep the current configuration
   until then.

Use `quality_upgrade/benchmark_script.txt` as the fixed comparison text,
`quality_upgrade/run_sample.py` to save raw WAVs and objective measurements,
and `quality_upgrade/comparison_template.json` for ASR results and the human
listening decision. Retain raw provider WAVs. Apply the project's -16 LUFS /
-1 dBTP mastering once to a separate delivery copy; do not benchmark
normalized copies as if they were raw model output.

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
