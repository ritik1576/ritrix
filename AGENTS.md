# Engineering Content Studio

Read and follow these project rules for relevant content work:

- `.agents/rules/engineering-whiteboard-design-system.md`
- `.agents/rules/engineering-whiteboard-isometric-motion.md`
- `engine/motion/MOTION_GUIDELINES.md`
- `engine/motion/VOICE_LED_STORYTELLING.md`
- `PRODUCTION_QUALITY_STANDARD.md`

Preserve approved scripts, curriculum, voice identity, static assets and reusable visual components. Work on an experimental branch until a validated release checkpoint is made. Keep publishing manual.

For every production video, execute the quality gate against the final encoded MP4. Use complete component layers, actual audio-aligned events, measured text and explicit safe regions. Inspect decoded frames across the whole timeline and around transitions/events. Do not claim subjective listening was performed using waveform measurements alone. Record unavailable checks and final human approvals explicitly. A stale report or successful render command is not production approval.

## Frozen production baseline

`engineering-content-production-v1` is the approved production baseline. Its shared implementation hashes are in `engine/content_pipeline/production_baseline.json`. Do not redesign or modify the engine for routine episode production. Change episode content/configuration and approved asset inputs only. Use `produce_final.py` for every episode so approval checks, frozen-input checks and the existing quality gate run automatically.

Prepare one consolidated final review package after automated validation and agent decoded-frame review/correction. Retain the existing script/storyboard approval step; do not fabricate human approvals to reduce review count. Final listening and publishing require explicit human confirmation, separately from visual approval. Avoid presenting intermediate correction renders unless a genuine editorial decision is needed. Episode 02 starts from its curriculum-derived production brief.

- Follow `CONTENT_GUIDELINES.md` for all RITRIX scripts, Reels, captions and LinkedIn drafts. Educational Reels must include a short hook (question/problem/scenario) + spoken/visual series, part number and topic intro, simple developer-to-developer explanation (targeting 35–50s where appropriate without rushing), meaningful visual demonstration, short takeaway, next-part teaser and one rotating CTA (`follow`, `save`, `like`, or `comment`) synchronized with narration and visuals.
- **Pinned narration voice:** Use Kokoro `af_heart` (`mlx-audio` / `mlx-community/Kokoro-82M-bf16`, `af_bella` alternative) via `engine/voice/.env` for continuous narration (~125–140 WPM, normalized once to ~`-16 LUFS`, true peak `<= -1 dBTP`) without unnecessary stitching or aggressive audio filters.
- For client diagrams, distinguish the human from the device. Use `IsometricMobileApp` for mobile-first app journeys and `IsometricClient` when a laptop/browser is the right subject. Validate fully visible screen and recognizable UI at phone viewing size.
