# Episode 01 audio continuity report

## Finding in the previous export

The previous narration source was synthesized as six separate VoiceStudio scene requests and joined with five exact 850 ms digital-silence inserts. The spans were:

- 8.153–9.003 s
- 17.775–18.625 s
- 29.189–30.039 s
- 34.094–34.944 s
- 39.750–40.600 s

These are the scene handoffs where independent TTS prosody could change. The hard edges themselves were quiet (−56 to −62 dBFS); waveform inspection did not show clicks or pops. The previous normalized audio retained the same 55.488 s duration and showed no clipping or time-stretching. Its decoded MP4 audio had a 0.9983 10 ms RMS-envelope correlation and only 0.000125 s duration difference, so MP4 encoding was not the source of the perceived seams.

## Revised generation and render

The approved script and Lyan / VoiceStudio profile `2354abd1` were retained at 0.85x. A single 115-word request exceeded VoiceStudio's 305-second per-job compute budget and returned HTTP 503. To finish without changing providers, the script was regenerated in three contiguous groups divided only at scene boundaries. The five former 850 ms gaps were reduced to two 300 ms joins:

- 17.036–17.336 s (200 ms RMS change across the join: +2.11 dB)
- 37.533–37.833 s (200 ms RMS change across the join: +6.22 dB)

Join-edge levels are below −58 dBFS. The file contains no clipped PCM samples. The narration measures 52.713 s / 130.9 words per minute. The two remaining join transitions are the only structural seams in the regenerated source; no additional pitch/tone change is asserted by waveform-only checks.

Normalization stayed at −16 LUFS / −1.5 dBFS limiter ceiling. Measured normalized output: -16.32 LUFS, -1.50 dBTP. Decoded final MP4: −16.44 LUFS, −1.26 dBTP, no clipped samples. The MP4 audio envelope matches the normalized WAV at 0.9983 correlation; duration differs by -0.0013 s from AAC encoding. No background music or time-stretching was used.

The revised final video is 1080 × 1920 at 30 fps, 55.13 s total (52.71 s narration plus a 2.4 s closing hold). Word timestamps were taken from the generated audio (114 direct ASR matches, one interpolated token); all 17 storyboard events were phrase-aligned. Nine actual final MP4 frames were extracted at 1.2, 10.5, 24.1, 28.5, 34.0, 38.2, 45.2, 50.0, and 53.5 seconds for visual confirmation.

The source and prior export are preserved in `continuity_baseline/`. Machine-readable before/after checks are `continuity_baseline/original_continuity_report.json` and `final_audio_continuity_validation.json`.
