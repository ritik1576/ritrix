# Technical Education Content Studio

This repository contains the approved Engineering Whiteboard motion system,
voiceover/subtitle pipeline, renderers, and a source-linked content production
workflow. Content generation is data-driven and separate from visual rendering.

## Project map

- `style-reference/`: approved design references and style configuration.
- `engine/motion/`: Engineering Whiteboard theme, Excalifont-based visual
  components, and motion guidelines.
- `engine/renderer/`: existing video and whiteboard rendering implementations.
- `engine/voice/`: provider-independent narration with VoiceStudio as the local
  default, optional ElevenLabs, audio normalization, transcription, subtitle
  timing, and narration guidelines.
- `engine/content_pipeline/`: topic/research schemas, component selection,
  platform draft generation, review approval, and manual narration import.
- `engine/content_cms/`: SQLite content ledger for per-platform versions,
  approvals, schedules, manual publishing records, and metrics.
- `export/`: generated content packages and rendered deliverables.
- `tmp/previews/`: disposable experimental frame grabs and preview renders.
- `tmp/render-cache/`: disposable renderer intermediates and caches.

## Generate a review package

Copy the DNS request and research brief in
`engine/content_pipeline/requests/`, replace them with a topic and sourced
claims, then run:

```sh
python3 engine/content_pipeline/generate_content.py \
  --request engine/content_pipeline/requests/<slug>_request.json \
  --research engine/content_pipeline/requests/<slug>_research.json \
  --output export/content/<slug>
```

Review the script and storyboard. Production requires approval of both:

```sh
python3 engine/content_pipeline/manage_content.py approve \
  --package export/content/<slug> --approver "Reviewer Name" \
  --approve-script --approve-storyboard
```

After approval, import manually supplied narration with
`engine/content_pipeline/import_audio.py`. This uses the existing normalization,
timing, and subtitle pipeline. The audio duration sets production scene timing.
ElevenLabs credentials are not required for manual imports.

## Platform content and publishing

Instagram and LinkedIn share the research package but generate independent
platform drafts and schedules. LinkedIn supports episode-linked or independent
posts in four formats; its content mix and evidence policy are documented in
`engine/content_cms/README.md`. Personal experience and build-in-public drafts
require experience details supplied by Ritik.

Publishing is manual. The CMS does not post, comment, like, or message. See
`engine/content_pipeline/README.md`, `engine/content_cms/README.md`, and
`engine/ARCHITECTURE.md` for the production flow and CLI.

The first sequential series curriculum is
`engine/content/series/system-design-from-zero-to-scale/season-01/curriculum.json`.
Episode 01 review assets are in `export/content/system-design-s01e01/`; its
script and storyboard are pending human approval.

## Design and rendering

The approved Engineering Whiteboard theme, type, palette, existing isometric
objects, motion components, and rendering infrastructure remain the source of
truth. Generated storyboards refer to those existing assets and are renderer
independent; the chosen renderer must support their component set.

## Asset placement

- Approved recordings, illustrations, and samples stay in `references/` or
  `style-reference/`; do not put experiments there.
- Active scripts, curriculum, and reusable content records stay under
  `engine/content/`, `engine/content_pipeline/`, and `engine/content_cms/`.
- New approved production deliverables go in `export/final/<project-slug>/`.
  Older root-level exports remain in place when documentation or active code
  references them.
- Experimental previews and intermediate render files go under `tmp/previews/`
  and `tmp/render-cache/`; both are Git-ignored. Retired preview renderers may
  still write to legacy `export/preview*` directories, which are retained
  until those output references are migrated deliberately.
