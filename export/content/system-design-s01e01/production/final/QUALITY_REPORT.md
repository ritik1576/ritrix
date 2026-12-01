# Episode 01 — final production quality report

Validated deliverable: [system_design_s01e01_publishing.mp4](system_design_s01e01_publishing.mp4), 1080 × 1920, 30 FPS, 55.134 seconds, H.264 video and AAC narration.

SHA-256: `b06e646507b65c9f1a217a9260d73fcef936c646ee77526c472aef6b41c75099`.
Previous event-driven export: `88de74955ea9032f1b65875032f1cfc8f0de1d2dc8197ac7cdb65a3db685181c`. The new file is different.

## Corrections verified in the exported frames

The previous composition used rectangular masks over opaque scene screenshots. Those masks cut through complete objects and labels; crossfading screenshots superimposed two headings and sets of geometry. The final composition uses separately rendered, complete transparent layers, driven by the existing phrase events. Transitions fade through paper with one scene owner per frame.

- Larger opening illustration; technology choices remain absent until 5.083s, 6.169s and 7.517s. “Not yet” begins at 8.892s. Decoded before/after pixel checks pass for all four targets.
- Clean scene handoff around 9.6–10s, with no overlapping scene headings.
- Sequential order, confirmation and tracking reveals; connector routes clear their labels.
- Complete server geometry and readable labels at 20–24s. No partial components around 34s; technology components reveal whole at their aligned event.
- Teaser automatically wraps within its container at 48–55s. Takeaway, series introduction and Part 02 teaser have distinct stages; architecture and creator branding remain during the 2.4-second final hold.
- Dedicated subtitle region, Excalifont at 46px for this episode, no more than two lines. No development metadata found in 147 decoded frames or the production-layer source strings.

The [timestamped contact sheet](production_contact_sheet.png) comes from the final MP4. Detailed sampling covers the entire timeline every second and brackets all 17 events and five scene handoffs. Visual inspection included contact sheets and full-resolution checks of the known defects. This is sampled visual review, not a claim of manual inspection of every frame.

## Automated evidence

All **17 quality checks pass**. All **1,654 frame states** were checked for event visibility and scene ownership. All 37 complete layers and measured text boxes fit their assigned safe regions. Input hashes match the rendered layers and audio. The entire encoded audio/video stream decodes without errors. Eleven regression tests pass, including approval-lifecycle and approved-file hash regressions.

Final encoded audio measures **−16.85 LUFS** integrated and **−1.54 dBTP**, with zero clipped samples. Compared with the approved normalized narration, its 10ms RMS envelope correlation is **0.9999969**, with a **23ms** duration difference from AAC encoding. No narration regeneration, new stitching, time stretching, additional normalization, compression or music was applied in this pass.

Existing source joins/pauses at **17.036–17.336s** and **37.533–37.833s** remain. Automated comparisons show that they were not introduced by this render. Word timing has 114 direct ASR matches and one interpolated word out of 115; all 17 visual event starts match aligned word starts within 2ms before frame quantization. Subtitles retain the actual audio timing.

The 19 protected script, curriculum, narration, cover, infographic and component hashes are unchanged. The [machine-readable report](production_quality_report.json) contains measurements, input checks and decoded-frame sampling. [Render evidence](render_evidence.json) records per-frame state.

## Remaining human decisions

Final subjective listening is still required for pronunciation, tone and perceived naturalness; waveform analysis cannot certify these. No final listening approval or publication is claimed. Publishing remains manual. The platform safe regions were checked geometrically; current Instagram application overlays were not simulated.

## Reproduce

Executed rendering command (the existing local FFmpeg path was used):

```sh
FFMPEG_BINARY=/private/tmp/ffmpeg-npm/package/ffmpeg \
python3 engine/content_pipeline/produce_final.py \
  --package export/content/system-design-s01e01 \
  --protected-hashes tmp/render-cache/production-quality/protected_hashes.json
```

The protected hash snapshot is now versioned at `export/content/system-design-s01e01/production/protected_inputs.json`; use that path for future runs. Set `FFMPEG_BINARY` to your installed executable if the temporary executable no longer exists. Local Chrome, Swift/AVFoundation and Apple Vision are used; no new library or paid voice service is required. The final command regenerates layers, renders, validates and exports the contact sheet. Any rerender requires a new visual/listening review tied to its hash.

Reusable rules: [PRODUCTION_QUALITY_STANDARD.md](../../../../../PRODUCTION_QUALITY_STANDARD.md), referenced by root `AGENTS.md`. Composition comes from `production/scene_layer_plan.json`; approved component geometry is reused.

## Approved publishing assets (unchanged)

- [Instagram cover PNG](../instagram_reel_cover.png), 1080 × 1920; [editable SVG](../instagram_reel_cover.svg).
- [Instagram caption and hashtags](../instagram_caption.md).
- [LinkedIn infographic PNG](../linkedin/episode01_requirements_before_architecture.png), 1080 × 1350; [editable SVG](../linkedin/episode01_requirements_before_architecture.svg).
- [LinkedIn post](../linkedin/episode01_text_post.md).
- [Approved narration script](../episode01_narration.txt) and [subtitle SRT](../audio_sync/system-design-s01e01_reel_voiceover.srt).
