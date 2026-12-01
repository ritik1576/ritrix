# Content research and generation

The pipeline keeps research and content separate from rendering. Make one topic
request and one research brief, generate a review package, and wait for human
approval of both the narration and storyboard before importing audio or
producing video.

## Create a new topic

1. Copy `requests/dns_resolution_request.json` and
   `requests/dns_resolution_research.json` to a new slug under `requests/`.
2. Update audience, difficulty, platform list, hook, takeaway, claims, sources,
   visual tags, and claim order. Use reliable primary technical sources where
   available. Every research claim must cite source IDs from the same brief.
3. Use existing component tags from `components.json`. Do not introduce a new
   component or effect to fit a topic. LinkedIn supports `episode_linked` and
   `independent` modes; a professional-experience or build-in-public category
   also requires `experienceEvidence.userProvided: true` and actual details
   supplied by Ritik.
4. Generate the review package:

   ```sh
   python3 engine/content_pipeline/generate_content.py \
     --request engine/content_pipeline/requests/<slug>_request.json \
     --research engine/content_pipeline/requests/<slug>_research.json \
     --output export/content/<slug>
   ```

5. Review `review.md`, `video_content.json`, `storyboard.json`, and
   `platform_assets.json`. Make edits in the source request/research files and
   regenerate as needed. The package stays pending until the reviewer records
   approval of both script and storyboard:

   ```sh
   python3 engine/content_pipeline/manage_content.py approve \
     --package export/content/<slug> --approver "Reviewer Name" \
     --approve-script --approve-storyboard
   ```

## Narration and render handoff

VoiceStudio is the default local narration provider and needs no paid account or
API key. Set the approved `VOICESTUDIO_VOICE_ID`, start VoiceStudio, and import
provider-generated audio through the same synchronization workflow:

```sh
set -a
source engine/voice/.env
set +a
python3 engine/content_pipeline/import_audio.py \
  --package export/content/<slug> --generate-with-provider
```

Alternatively, manually import an approved narration recording:

```sh
python3 engine/content_pipeline/import_audio.py \
  --package export/content/<slug> --audio /path/to/voiceover.wav
```

The importer retains the generated or manually supplied source, applies
existing audio normalization, measures audio duration, derives actual
word-level subtitle timestamps, aligns storyboard events to spoken phrases,
and writes `production/audio_sync/animation_timeline.json`. The timeline is
renderer-independent; select an existing renderer that supports the
storyboard's component set before rendering. Review the actual exported video
and subtitles after render. ElevenLabs remains optional by setting
`TTS_PROVIDER=elevenlabs` and configuring its key and exact voice ID in the
private environment; manual import remains available without either provider.

The estimated timeline in `video_content.json` is a planning aid only. Imported
audio duration and measured phrase alignment determine production timing.

## Output package

- `content_package.json`: package identity, output references, and approval
  state.
- `research.json`: sourced claims shared by all selected platforms.
- `video_content.json`: narration, scene headings, annotations, and estimated
  timing.
- `storyboard.json`: visual templates, existing component IDs, source IDs, and
  narration-anchored events.
- `platform_assets.json`: LinkedIn post formats and separate Instagram/Shorts
  content.
- `review.md`: human-readable research, script, storyboard, and LinkedIn draft.

See `engine/content_cms/README.md` for versioning, per-platform approval,
manual schedules, publishing records, and performance metrics.

## Production asset exports and validation

Each active episode keeps editable SVG sources next to its platform PNGs. Use
`production_export_rules.json` as the reusable export contract. The local
Chrome rasterizer verifies that the SVGs embed Excalifont, Caveat, and
JetBrains Mono, load those faces, contain no remote dependencies, fit all text
inside the canvas, and produce the required pixel dimensions. The cover copy
also stays within its profile-grid safe area. The contact sheet places all six
scene frames, headings, and estimated ranges in one review PNG.

The silent MP4 is a clearly labelled preview generated from estimated scene
timings. The export report records video dimensions, frame rate, duration,
sampled scene frames, and audio-track count. It never supplies audio. A final
Reel remains gated on human script/storyboard approval and import of the
matching approved voiceover. Import actual Episode narration through the
existing manual audio importer; never use a different episode's narration.
Phrase-anchored scene actions use word-level timestamps from the imported
narration. See `engine/motion/VOICE_LED_STORYTELLING.md` for the event contract
and reusable reveal guidance.

LinkedIn PDF carousels export only when `pdf_carousel` is in
`linkedin.productionSelection.selectedFormats`. For a selected carousel, put
each slide's self-contained 1080 × 1350 editable SVG path in
`linkedin.formats.pdf_carousel.slides[].sourceSvg`. The export command writes
page PNGs and a multi-page PDF; selecting an empty carousel or omitting a slide
source stops the export. Episode 01 selects a single infographic, so no PDF is
generated for it.

On macOS, run the episode export and verification commands from the repository
root (the Chrome and Swift steps need local desktop rendering support):

```sh
node engine/content_pipeline/render_reel_cover.js export/content/<episode>/assets/reel_cover.svg
node engine/content_pipeline/render_linkedin_infographic.js export/content/<episode>/production/linkedin/infographic.svg
node engine/content_pipeline/render_storyboard_preview.js export/content/<episode>/storyboard.json export/content/<episode>/production/visual_preview
node engine/content_pipeline/rasterize_episode_svgs.js export/content/<episode>
swiftc -swift-version 5 -module-cache-path /private/tmp/system-design-swift-cache engine/content_pipeline/export_episode_assets.swift -o /private/tmp/export_episode_assets
EPISODE_SVGS_PRE_RASTERIZED=1 /private/tmp/export_episode_assets export/content/<episode>
python3 engine/content_pipeline/validate_episode_exports.py --package export/content/<episode>
```

Captions and post copy remain editable Markdown/TXT assets. The validator
checks the PNG dimensions, canvas text bounds, six-scene sheet, silent preview
format/audio status, and any selected carousel PDF before the package can be
marked ready for review.

## Produce a sequential series episode

Store the series curriculum under `engine/content/series/<series-id>/season-<nn>/`.
Run the stdlib validator before importing the curriculum into the CMS:

    python3 engine/content_pipeline/validate_series.py --curriculum engine/content/series/<series-id>/season-<nn>/curriculum.json
    python3 engine/content_cms/manage.py import-curriculum --curriculum engine/content/series/<series-id>/season-<nn>/curriculum.json

Prepare only the next episode's topic request and source-linked research brief.
Generate a review package, add its cover asset, and validate required files and
episode links. Keep the episode lifecycle at `Script Ready` until the human
approves its script and storyboard. Do not synthesize voice or render before
that approval. After approval, import a matching manual voiceover and use the
existing subtitle/audio timing and renderer handoff documented above. Import
platform drafts to the CMS to track versions, generated assets, and independent
platform publishing states.

    python3 engine/content_pipeline/generate_content.py --request engine/content_pipeline/requests/<series>_s<nn>e<nn>_request.json --research engine/content_pipeline/requests/<series>_s<nn>e<nn>_research.json --output export/content/<episode-id>
    python3 engine/content_pipeline/validate_series.py --curriculum engine/content/series/<series-id>/season-<nn>/curriculum.json --episode-package export/content/<episode-id>

`validate_series.py` checks episode numbering and sequence links, duplicate
titles/content fingerprints, package file presence, approval state, and required
Instagram/LinkedIn assets. The CMS uniqueness constraints provide the persistent
duplicate-number/content guard.

For the first series, the curriculum and Episode 01 review package are in
`engine/content/series/system-design-from-zero-to-scale/season-01/` and
`export/content/system-design-s01e01/`. Episode 01 stays at `Script Ready`;
the review package is pending until a human approves both script and storyboard.

## Final production quality pass

Follow [PRODUCTION_QUALITY_STANDARD.md](../../PRODUCTION_QUALITY_STANDARD.md). Run `FFMPEG_BINARY=/path/to/ffmpeg python3 engine/content_pipeline/produce_final.py --package export/content/system-design-s01e01` to build complete layers, render actual narration, validate the encoded output and create a decoded-frame contact sheet. Composition is stored in `production/scene_layer_plan.json`; the same layer execution and gate serve future approved episodes. A passing gate still requires final subjective listening and manual publishing approval.

## Stable operating workflow

Use the root `PRODUCTION_WORKFLOW.md` for routine production. `produce_final.py` automatically enforces approval hashes, the frozen shared implementation and the existing final MP4 quality gate. Episode 01's approved publishing handoff is `export/content/system-design-s01e01/publishing/README.md`. Episode 02 has a curriculum-derived planned brief; research/script/audio are not yet generated. One consolidated final human review follows internal corrections; publishing remains manual.
