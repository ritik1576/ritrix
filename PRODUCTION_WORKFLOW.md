# Production workflow — approved baseline

The approved baseline is `engineering-content-production-v1`. Design, isometric geometry, motion, narration configuration, subtitles, content generation and validation are frozen. The Episode 01 video remains byte-for-byte unchanged. No new voice, effect or rendering library is needed for the next episode.

## Episode 01 handoff

Open [publishing/README.md](export/content/system-design-s01e01/publishing/README.md). Instagram and LinkedIn assets are organized separately through relative links to the approved originals. `publishing/manifest.json` records their hashes. Visual approval and technical acceptance are recorded; final listening and publishing approval remain pending. Keep the existing creator identity and manual platform publishing. Update URLs/status only after actual publication.

## Episode 02 preparation

The [production brief](engine/content/series/system-design-from-zero-to-scale/season-01/episode-02/production_brief.json) copies the approved curriculum entry: **Turn Product Requests into Requirements**. Continue the food delivery example. Teach functional requirements, quality attributes and measurable goals, and clarifying questions; introduce SLI/SLO through this context. Preserve the transition from Episode 01 and lead into Episode 03's estimates. Do not invent traffic targets or present illustrative numbers as real observations. Research and script production are the next actions; this handoff does not claim they are complete.

Use the existing six-scene composition adapter and reusable components when they fit the approved storyboard. Split the lesson into parts when necessary; do not rush narration or change the renderer to force a fixed duration. Author scene layers in package JSON. Episode 01's content-specific plan is a structural reference, not an Episode 02 script or asset source.

## Produce subsequent episodes

1. Select the existing curriculum record and research reliable primary technical sources. Author `engine/content_pipeline/requests/<slug>_request.json` and `<slug>_research.json` using their existing schemas. Keep Instagram sequential; draft LinkedIn independently for professional engineering insight. Choose its format based on the explanation. Personal stories require user-supplied evidence.
2. Generate one package, review technical accuracy and distinct scene purposes, and obtain the existing combined script/storyboard approval. Never record an approval the user has not given.

   ```sh
   python3 engine/content_pipeline/generate_content.py --request engine/content_pipeline/requests/<slug>_request.json --research engine/content_pipeline/requests/<slug>_research.json --output export/content/<slug>
   python3 engine/content_pipeline/manage_content.py approve --package export/content/<slug> --approver "Actual reviewer" --approve-script --approve-storyboard
   ```

3. Generate narration through the currently configured approved voice or import an actual episode-specific recording. Keep provider credentials private. No unrelated narration reuse. The importer measures duration, normalizes audio and obtains actual word timestamps.

   ```sh
   python3 engine/content_pipeline/import_audio.py --package export/content/<slug> --audio /path/to/episode_narration.wav
   # Or use the existing configured provider:
   python3 engine/content_pipeline/import_audio.py --package export/content/<slug> --generate-with-provider
   ```

4. Prepare episode-specific cover/platform copy, selected LinkedIn asset and `production/scene_layer_plan.json` with existing component IDs, phrase events and the quality profile. Keep a hash snapshot of approved episode assets in `production/protected_inputs.json`. Do not update shared geometry or frozen code.
5. Use the production command; approval and baseline checks run first, and the encoded-output quality gate and contact sheet always run afterwards.

   ```sh
   FFMPEG_BINARY=/path/to/ffmpeg python3 engine/content_pipeline/produce_final.py --package export/content/<slug>
   ```

6. Inspect decoded frames across the timeline, transitions and phrase events. Correct content/layout configuration internally and rerun checks before delivery. Deliver one canonical final candidate, its report/contact sheet, and platform publishing assets. Keep one consolidated **final** human review for listening, final video/copy and publishing permission; the earlier editorial approval remains. Do not request approval for each minor correction.
7. Publish manually only after explicit confirmation; record separate platform dates, URLs and subsequent metrics in the existing content records. No automatic posting or engagement.

The baseline checker is deliberately strict: a changed shared source file is a maintenance decision requiring a new approved baseline, not a reason to bypass the check. Routine new content remains data and asset changes in its own package. See [quality standards](PRODUCTION_QUALITY_STANDARD.md) for metrics and review limitations.
