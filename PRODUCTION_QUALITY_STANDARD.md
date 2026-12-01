# Production quality standard

The Engineering Whiteboard design and motion rules remain authoritative. This standard governs composition, export verification, and the publishing gate. It applies to every episode, including manual voice imports. Publishing stays manual.

## Composition rules

- Keep headings in x=60..1020, y=120..330; illustrations in x=60..1020, y=360..1520; subtitles in x=72..1008, y=1580..1760; branding in x=120..960, y=1800..1880.
- Fit complete components into an assigned rectangle with a uniform scale. Preserve the approved geometry, palette, font and projection. Separate labels from geometry and keep them with their component's visibility state.
- Favor a large central illustration or a readable journey across the available vertical area. Do not enlarge a finished screenshot by cropping off its edges.
- Measure text after the actual embedded font has loaded. Wrap at word boundaries, then reduce size only within the approved range. Fail when text still cannot fit. Never truncate, overlap, or shrink essential labels below 28 px. Use 38–46 px subtitles, with at most two lines.
- Render each phrase-controlled component as a complete transparent layer. A hidden object is not drawn. Do not erase fragments of an opaque scene screenshot with rectangular masks.
- Draw routes behind components and outside label regions. Packet positions depend on video time, never wall clock or render speed.
- Scene transitions must have exactly one scene owner per frame. Fade the outgoing scene to paper, then introduce the incoming scene. Do not blend two complete sets of headings and architecture.
- The ending retains architecture and has separate takeaway, series introduction, and teaser stages; preserve a final branding hold after narration.
- Production layers contain no preview labels, keyframe labels, timing estimates, or development instructions. Review contact sheets may have timestamp metadata outside their video tiles.

## Phrase timing and audio

The approved narration and actual imported word timestamps determine scene length and event times. Every target must resolve to an aligned phrase; missing events fail rendering. Hidden layers cannot appear during another scene's transition. A reveal starts on the first frame at or after its event timestamp.

Keep the approved voice and normalized source intact unless a specific audio defect is established. Target −16 LUFS (gate tolerance −17..−15 LUFS) and true peak ≤−1 dBTP. Decode and measure the actual final AAC track. Compare it with the normalized source for duration, 10 ms loudness-envelope similarity, clipping and silence. Do not normalize again merely to move within that accepted tolerance. No time stretching or background music is needed.

Source pauses and generation joins must be listed with timestamps. An automated waveform check cannot approve timbre, pronunciation, perceived tone or naturalness. Final subjective listening and publishing approval remain explicit human steps. Existing Episode 01 source joins are at 17.036–17.336 s and 37.533–37.833 s; no new silence is inserted during rendering.

## Automated gate and evidence

`engine/content_pipeline/production_quality_gate.py` validates:

1. Actual encoded resolution, FPS, duration and audio track presence; complete audio/video decode.
2. Integrated loudness, true peak, clipped samples, source-to-final envelope correlation and duration difference.
3. Measured font loading, text rectangles, component safe bounds and subtitle line/width limits.
4. Every frame's scene ownership and layer visibility against aligned events, plus coverage of all events.
5. Actual decoded opening targets before and after reveal using their alpha masks; OCR of sampled decoded frames for development labels.
6. Input hashes for the layer manifest, every raster layer and approved normalized audio, to detect stale renders.
7. Required platform assets, dimensions, episode identity, script/storyboard approval and protected asset hashes.
8. Architecture, teaser and branding retained in the final hold.

Sample the whole timeline at one-second intervals. Add immediately-before, first-trigger and settled frames for every event, plus before/during/after every scene handoff. Store decoded QA frames in `tmp/render-cache/production-quality/`; retain a timestamped contact sheet and the report alongside the final MP4.

A passing automated gate is necessary but does not certify subjective animation quality or audio naturalness. Record which contact sheets/full-resolution frames were visually reviewed. If OCR or a measurement fails to run, record a failed or unavailable check; never silently mark it passed. Reports must be tied to the final file's SHA-256. Any output change invalidates the previous review.

## Commands

Use the existing FFmpeg executable; set `FFMPEG_BINARY` when it is not on PATH. The local Chrome SVG renderer measures the embedded fonts. No provider credentials or paid subscriptions are needed for an approved imported narration.

```sh
export FFMPEG_BINARY=/path/to/ffmpeg
python3 engine/content_pipeline/produce_final.py --package export/content/system-design-s01e01
python3 -m unittest discover -s engine/content_pipeline/tests -p 'test_production_quality.py'
```

The command prepares complete layers from the Episode 01 composition adapter, compiles the existing Swift renderer, renders and muxes actual narration, and runs the gate. The prior event-driven export is retained for comparison. It creates one canonical `_publishing.mp4`, overwriting that candidate during corrections. It does not mark the episode Published.

For future episodes, use the existing research/script/storyboard approval and audio import workflow. Supply `production/scene_layer_plan.json` and the aligned timing package. The plan contains layers with existing component names/props, fit rectangles, text boxes, event IDs, routes and a quality profile (visibility probes, branding layer IDs and required assets). The builder consumes this plan without editing application code; it only seeds the default plan for Episode 01. Reuse the same complete-layer execution, safe regions, text fitting and gate; authoring a new scene layout must not change shared geometry or renderer logic. Episode 01's six-scene adapter is a concrete content recipe, not a universal layout for unrelated topics.

## Release checkpoint

Preserve approved cover/infographic/narration/curriculum hashes, review the decoded evidence, and make a Git checkpoint containing the sources, quality standards, episode records, approved platform assets and validated final MP4. Keep temporary frames, compiler caches and intermediate renders out of Git. Final listening and publishing decisions must be recorded separately from automated results.

## Approved baseline and routine production

The user approved Episode 01 visuals and accepted the technical export checks. The stable baseline is `engineering-content-production-v1`; the original validated MP4 hash remains unchanged. Listening and publishing are still pending human confirmation.

Every `produce_final.py --package ...` invocation now checks recorded script/storyboard approval hashes and verifies the shared implementation against `engine/content_pipeline/production_baseline.json` before rendering. It automatically loads a package's `production/protected_inputs.json` when present, merges any additional protected inputs without allowing overrides, and passes the combined snapshot to the existing mandatory final quality gate. Frozen-file changes fail before rendering; ordinary episode scripts, storyboards, narration and scene plans belong in episode packages, outside the frozen shared implementation. A deliberately approved engine revision requires a new baseline checkpoint and full export validation, not silent hash refreshes.

Routine production ends with one consolidated final human review of the video, listening quality and platform copy. Existing pre-production script/storyboard approval is retained. Agent self-review and corrections occur before delivery; no repetitive approval requests for technical fixes. Do not mark anything published automatically. See `PRODUCTION_WORKFLOW.md` for the operating procedure and Episode 02 handoff.
