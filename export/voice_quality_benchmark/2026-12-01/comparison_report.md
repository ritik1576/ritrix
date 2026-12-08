# Voice quality benchmark — 2026-12-01

Private evaluation only. No production voice settings were changed. No video was rendered.

## Outcome

| Sample | Result | Raw audio | Mastered copy | Notes |
|---|---|---|---|---|
| A — OmniVoice, existing 300-character application chunking and 300 ms joins | Complete | `sample_A_chunked_raw.wav` | `sample_A_chunked_mastered.wav` | Four provider calls; 124 words; 60.269 s; measured 123.45 WPM. Three exact 300 ms zero runs at 18.386, 37.032, and 46.749 s. No clipped samples. |
| B — OmniVoice, full script in one request | Not recovered | No WAV saved | Not produced | The request returned HTTP 500. A VoiceStudio log trace around that request reports one synthesis call completing in 103.83 s, zero synthesis-stage failures, and overall outcome `complete`, but no audio was returned or saved. After one app restart, the UI says “Engine ready,” while `/health` on port 3900 still refuses connections. |
| C — Qwen3-TTS 0.6B Base MLX | Not run | Not produced | Not produced | Checkpoint is not installed; live license/provenance readiness was `not_verified` with artifact manifest, component closure, terms, and upstream access unresolved. No installation or safeguard bypass was attempted. |

## Source and authorization checks

- The preserved root MP3 was transcribed locally through VoiceStudio Whisper. Its transcript is in `reference_transcript.txt`; the `.filters` sidecar is a timed FFmpeg caption-filter graph, not a plain transcript. Its captions correspond to the root narration.
- The selected saved VoiceStudio profile has its own 15.76-second WAV and stored transcript. That transcript is not exact at its ending (“external info” in the profile audio versus “external influence” in the stored text). The profile WAV did not match the beginning of the root MP3 in the available signal comparison. The profile-to-root reference link is therefore **not verified**.
- The profile record has no verified-ownership flag or consent-basis value. The profile label “approved sample” is not proof of the speaker's authorization for public content. **Publication rights remain unconfirmed.** A/B use was private evaluation only.
- Sample A received an Accurate-mode Whisper large-v3 MLX transcript through the VoiceStudio UI. After removing the export timestamp and normalizing punctuation and “back end/backend,” the comparison found 1 substitution, 0 deletions, and 2 insertions over 125 reference tokens (2.4% WER). Whisper heard the first “PostgreSQL” as “Bosb Skræskræl,” heard the later occurrence correctly, and inserted “Fluence” twice. Those insertions may be ASR errors or audible artifacts; listening is required to distinguish them. Full raw ASR text is in `sample_A_asr_raw.txt`; metrics are in `sample_A_asr_metrics.json`.
- No generated sample received human listening approval. Objective measurements and ASR do not establish naturalness, speaker identity, or subjective continuity.

## Sample A measurements

- Script: 843 characters, 124 whitespace-delimited words. This is approximately 55 seconds at 135 WPM, before inserted joins.
- Raw WAV: mono PCM16, 24 kHz, 60.269 s; SHA-256 `6c062c23bf8a61777467e41d9a2ec1c73ad25ab80d672885eeb99ee4032bd349`.
- Raw measured loudness: −19.18 LUFS; true peak −1.56 dBTP; sample peak −1.91 dBFS; zero clipped samples.
- Existing mastering pipeline copy: −16.46 LUFS; −1.50 dBTP; SHA-256 `714f0e39670702374f9ac66ad5ff188aa2a60451d739b744555000c87f13f06a`. The limiter reduced gain by up to 2.88 dB; raw WAV remains preserved.
- Continuity diagnostics found three inserted exact-silence joins. RMS changes across the 200 ms windows around those joins were −0.42 dB, −2.47 dB, and +1.43 dB. These are diagnostics only; no listening judgment was made.
- Per-call generation measurements reported by the runner: 118.8 s, 223.5 s, 170.8 s, and 195.4 s. These include model/request time as reported by VoiceStudio; only the first call was identified as cold. Warm model-load time was not separately measurable. The times are not comparable with B because B did not complete.
- ASR found no reference-word deletions or repeated runs after text normalization. It found one technical-term substitution on the first “PostgreSQL” and two possible stray “Fluence” insertions. The second PostgreSQL was recognized correctly. Listen to these specific sections before judging whether the voice model mispronounced or added words; ASR alone is not decisive.

## Recommended next step

Keep the existing production provider, voice, speed, normalization, and silence configuration unchanged. The API request appears to have completed synthesis but failed to return its WAV. After VoiceStudio serves `/health` again, retry Sample B once with the same text, reference profile, seed, speed, language, and style, and capture the response body/artifact. The UI speed slider only exposes 0.1 increments and its visible controls do not expose the benchmark seed, so a UI-generated substitute would not be an equivalent B sample. Review Sample A's PostgreSQL and “Fluence” spans by listening before deciding whether the issues are model errors. Confirm speaker rights and resolve the profile/reference mismatch before public use.

## Files

- `narration.txt` — fixed comparison script
- `sample_A_chunked_raw.wav` — untouched provider output assembled with current app rules
- `sample_A_chunked_mastered.wav` — equal-purpose listening copy from the existing loudness master
- `sample_A_mastering.json` — loudness and true-peak measurements
- `sample_A_continuity.json` — silence and join diagnostics
- `sample_A_asr_raw.txt` — Accurate-mode generated-audio transcription
- `sample_A_asr_metrics.json` — normalized ASR comparison results
- `reference_transcript.txt` — ASR transcript of the root MP3
- `reference_verification.json` — profile, reference, and authorization observations
