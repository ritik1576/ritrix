# Technical education content architecture

```mermaid
flowchart TD
    A[Topic request JSON] --> B[Research brief with sourced claims]
    B --> C[Content package generator]
    D[Existing motion component registry] --> C
    E[Narration guidelines] --> C
    C --> F[Script + renderer-independent storyboard]
    C --> G[Platform assets]
    F --> H[Human script/storyboard approval]
    G --> I[Content CMS ledger]
    H --> J[VoiceStudio generation or manual import]
    J --> K[Normalize, transcribe, align subtitles and events]
    K --> L[Renderer adapter using existing motion library]
    I --> M[Manual approval, calendar, publication record, metrics]
    L --> I
```

## Separation of concerns

- `engine/content_pipeline/schemas/` defines topic requests, sourced research,
  renderer-independent scripts/storyboards, platform assets, and approval
  packages.
- `engine/content_pipeline/generate_content.py` turns the request and research
  into drafts. It selects existing components through `components.json`; it
  does not add or redraw components or choose a rendering engine.
- `engine/content_pipeline/manage_content.py` records human script and
  storyboard approval against SHA-256 hashes. A changed script or storyboard
  invalidates the approval.
- `engine/voice/generate_reel_voiceover.py` uses provider-independent
  configuration with local VoiceStudio as the default, optional ElevenLabs,
  and manual audio import as a fallback.
- `engine/content_pipeline/import_audio.py` accepts provider-generated or
  manually supplied narration after approval, then uses the current
  normalization, transcription, subtitle, and scene/event timing pipeline.
  Measured audio duration sets the actual timeline; estimated duration is never
  treated as measured audio.
- `engine/content_cms/` stores platform-specific drafts, versions, assets,
  approvals, independent calendar dates, manual publication records, and
  metrics in SQLite. It makes no network calls to social platforms.
- The current renderers remain the rendering adapters. Content JSON identifies
  existing motion components and events; a renderer must support the selected
  storyboard before a production render can be made.

## Platform strategy

Instagram and LinkedIn use the same topic, research brief, and claims, then
receive independent platform assets and schedules. Instagram assets retain a
series/episode sequence. LinkedIn supports independent or episode-linked items
and four formats: text, Engineering Whiteboard infographic, PDF carousel, and
technical video. The LinkedIn strategy mix targets 40% technical education,
30% engineering insights/architecture decisions, 20% professional experience/
engineering practices, and 10% build in public.

Professional experience and build-in-public requests require explicit
`experienceEvidence` supplied by the user. Without it, generation fails rather
than inventing personal work, accomplishments, metrics, or stories.

Publishing is manual. The ledger can prepare records for future authorized
platform adapters, but automatic posting, commenting, liking, and messaging are
disabled.

## Source of truth

The package JSON files are the reviewable production input. SQLite is the
operational ledger for versions, approvals, calendar entries, publication
status, URLs, and performance metrics. The Engineering Whiteboard theme,
Excalifont typography, palette, motion components, and rendering pipeline stay
in their existing `engine/motion/`, `engine/renderer/`, and
`style-reference/` locations.
