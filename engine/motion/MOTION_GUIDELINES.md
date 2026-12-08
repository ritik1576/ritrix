# Engineering Whiteboard Motion System Guidelines

These rules keep the approved Engineering Whiteboard visual system intact while
making voice-led technical explainers easier to follow. They add no changes to
the theme, typography, palette, isometric objects, animation engine, or
educational content.

## Narration identity and generation

- Use VoiceStudio as the local default with the approved voice profile ID in
  `VOICESTUDIO_VOICE_ID`. Keep that profile consistent across episodes. Never
  infer an ID from a filename, choose another voice, or reuse unrelated
  narration as a new video's audio.
- VoiceStudio's local endpoint requires no paid subscription or API key.
  ElevenLabs remains optional; when selected, keep its API key and exact
  approved voice ID in environment variables.
- Start with provider speed `0.85x`; do not slow existing audio with time
  stretching. Measure actual duration and effective words per minute after
  each generated take.
- Measure the generated narration duration and report effective words per
  minute. Target 125–140 WPM, including planned pauses. If a take is outside
  that range, adjust the selected provider's native speed and regenerate; do
  not alter playback speed after generation.

## Pauses and comprehension time

- Preserve natural sentence pauses. VoiceStudio uses provider-native
  punctuation; providers that support explicit pause controls use 400–600 ms
  between sentences (default 500 ms).
- Use a 700–1000 ms pause between major concepts (default 850 ms). A scene
  boundary is a major-concept boundary unless a scene explicitly overrides it.
- Apply pauses as provider settings or silence between scene requests, never
  as spoken text. Preserve the authored narration words exactly.
- Pause placement should leave enough time for viewers to read the relevant
  diagram state and observe its motion.

## Timing, subtitles, and duration

- Retiming starts from the measured generated audio and its word timestamps.
  Scene boundaries, animation events, subtitle cues, burned-in captions, and
  SRT export use those measured timestamps.
- Keep animation events tied to the phrase that explains them. Do not schedule
  scenes from a fixed estimated narration duration.
- Let total video length follow the generated narration plus the configured
  closing hold. Do not force a 30-second duration or time-stretch narration to
  fit a target length.
- Preserve the current audio normalization configuration in
  `engine/voice/audio_mastering.json`.
- Retain the current mobile subtitle rules: Excalifont, existing brand colors,
  short natural phrases, no more than two lines, restrained transitions, and
  timestamps derived from the generated audio.

## Configuration

`engine/voice/narration_guidelines.json` holds the provider speed, pace target,
pause ranges, and dynamic-duration rules. `engine/voice/.env.example` lists the
environment variables used by the generation pipeline. Keep all per-video
voiceover text in its existing content file; pacing markup is added only when
building the provider request.

For scene composition, phrase-anchored visual events, and production export
labels, follow [`VOICE_LED_STORYTELLING.md`](VOICE_LED_STORYTELLING.md). Event
times come from imported narration word timestamps; do not substitute estimated
scene timing in a final video.

### Client, application and human subjects

Choose the client illustration that matches the system boundary. `IsometricClient` represents a laptop/browser and must show a complete screen, a visible app interface, connected hinge/base and readable keyboard. Keep the display at the far edge of the base so the keyboard cannot obscure it. `IsometricMobileApp` represents a phone UI for mobile-first services such as food delivery. `IsometricHuman` represents the person separately from either device. Use labels to make those roles explicit. Check the final vector at a 270-pixel-wide 9:16 preview; interface marks must remain legible as a recognizable app UI without pretending to show readable small text.

## Approved Remotion + GSAP + D3 Motion Primitives (`experimental/motion_poc/`)

The following deterministic, frame-driven primitives are verified for vertical-first (`1080×1920`, `30 FPS`) educational animations on Apple Silicon M1:

- **Libraries:** `remotion@4.0.286` (`useCurrentFrame`, `spring`, `interpolate`), `gsap@3.13.0` (`MotionPathPlugin`, `CustomEase` via paused deterministic timelines `useGsapSeek`), `d3-shape@3.2.0` (`line`, `curveCatmullRom`), `d3-scale@4.0.2`, `roughjs@4.6.6`, `react@18.3.1`.
- **Reusable Primitives (`experimental/motion_poc/src/primitives/MotionPrimitives.jsx`):**
  - `ProgressiveRoute`: D3 smooth Catmull-Rom paths + GSAP `MotionPathPlugin` exact packet travel (`POST /orders`, `INSERT #4821`, `201 Created`).
  - `MobileAppInteractive`: Upright smartphone with tactile button press scale, tap ripple, order-card-to-packet morph, loading spinner, and `Order Confirmed!` payoff.
  - `ServerRackNode`: Multi-stage server data transformation (`IN` → `CALC` → `OUT`) with status LED and gear indicator.
  - `DatabaseCylinderNode`: Animated order record insertion into `Orders DB` table rows.
  - `ConnectedHuman`, `KineticTitle`, `AnimatedCounter`, `MiniTrafficChart`.
- **Safe-Area & Overlap Validation (`experimental/motion_poc/validate_bounds.mjs`):** Validates every visible component across every frame against explicit content safe bounds (`[48..1032, 310..1530]`) and zero pair-wise overlap.
