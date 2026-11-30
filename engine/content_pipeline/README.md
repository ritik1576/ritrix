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

Until approved ElevenLabs credentials are configured, import a human-recorded
voiceover after script/storyboard approval:

```sh
python3 engine/content_pipeline/import_audio.py \
  --package export/content/<slug> --audio /path/to/voiceover.wav
```

The importer retains the source, applies existing audio normalization, measures
audio duration, derives actual phrase/scene subtitle timestamps, and writes
`production/audio_sync/animation_timeline.json`. It uses the current
voiceover/subtitle pipeline and does not synthesize silent audio. The timeline
is renderer-independent; select an existing renderer that supports the
storyboard's component set before rendering. Review the actual exported video
and subtitles after render.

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
