# Voice-led visual storytelling

This is the reusable scene-direction standard for Engineering Whiteboard Reels.
It uses the approved motion components and the existing manual audio import
pipeline. Storyboards describe *what* changes; imported narration word timings
determine *when* it changes.

## Scene direction

- Start on one strong visual question or one recognizable object. Reveal the
  rest of the scene as the narration introduces it.
- Keep a deliberate initial state. Do not show every diagram, label, route, and
  annotation on the first frame.
- Give each scene one distinct visual purpose and a composition that changes
  with that purpose. Use the available canvas for the main diagram while
  keeping labels and objects inside the platform safe area.
- Match the physical action to the spoken concept: a request travels to the
  receiver, a confirmation returns, a metric is drawn when a constraint is
  named, and a failure is followed by an explicitly unresolved recovery
  decision when the narration poses a question.
- Use changes in diagram state, component emphasis, handwritten reveals,
  connector drawing, marker highlights, and metric development. Packet motion
  can support these actions; it cannot carry the entire scene by itself.
- Keep the resolved architecture visible during the takeaway. Reveal a series
  mark or next-part teaser at the phrase that introduces it.
- Maintain the approved theme, fonts, palette, component geometry, and camera
  boundaries. Do not create new visual components to solve a pacing issue.

## Event contract and timing

Every timed storyboard event has an `anchorPhrase` copied exactly from that
scene's approved narration, a semantic `targetId`, an `action`, a sequence
number, and a concise `motionCue`. `transitionDurationMs` describes the motion
length after its trigger; it is not an absolute scene time.

After manual audio import, `generate_reel_voiceover.py` stores actual aligned
word timestamps. `import_audio.py` resolves each anchor phrase to its first and
last matching aligned word in that scene, then writes the exact start/end into
`production/audio_sync/animation_timeline.json`. If an event phrase cannot be
matched, import stops instead of estimating an event time from a scene length
or subtitle card. Subtitle cues continue to use their own word-aligned times.

Use the existing progress-driven motion primitives for their matching visual
tasks:

- `HandwrittenReveal` and `AnimatedUnderline` for written labels and headings.
- `AnimatedConnector.drawProgress` for paths and
  `AnimatedConnector.packetProgress` for a request in flight.
- `MarkerHighlightWipe.progress` for a restrained emphasis sweep.
- `DynamicGraph.progress` and `DynamicMetricPill` for evolving constraints.
- Existing isometric objects for architecture, revealed by sequence and
  receiver focus; do not rebuild them.

## Export modes

- Contact sheets are for human review and can show explanatory frame labels.
- Silent visual previews are explicitly previews. Keep their silence and
  estimated-timing label clear; never treat them as final production exports.
- Final Reels use the imported audio's actual duration and event timestamps.
  Strip preview/development labels and estimated-timing indicators from the
  final export. Preserve subtitles and any narration-led final hold.
- Never use an unrelated voice sample or another episode's audio.

Episode 01's `storyboard.json` demonstrates ordered hooks, a three-stage food
delivery journey, peak workload and response-time development, a failure and
recovery branch, and a phrase-anchored Part 02 teaser without changing its
narration or curriculum.

Every educational Reel starts with a concise hook, then briefly names the series and part in speech and on canvas. It explains one practical learning goal, demonstrates it visually, states a plain takeaway, teases the next part and ends with one natural CTA. Rotate among follow, like, save and comment prompts. Keep everyday English, explain terminology once in plain words, avoid generic filler and retain enough narration time to understand the diagram.
