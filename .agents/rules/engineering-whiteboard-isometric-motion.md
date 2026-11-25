---
trigger: always_on
---

# Engineering Whiteboard — Isometric Motion System

**Version:** 1.0 (approved motion direction for Engineering Whiteboard v2.0)
**Scope:** Instagram Reels, YouTube Shorts, and other animated technical explainers. Not a replacement for the static brand system.
**Companion rule:** `engineering-whiteboard-design-system.md`
**Static visual reference:** `references/why_redis_feels_so_fast.png`
**Primary motion reference:** `references/Screen Recording 2026-11-25 at 1.01.44 PM.mov` (rename the supplied recording to this filename if needed).
**Secondary motion reference:** https://designed-to-scale.vercel.app/#/request-lifecycle/10

## 1. Core instruction to Antigravity

Create premium, diagram-led technical animations in the existing Engineering Whiteboard identity. Use the supplied screen recording as the primary reference for the isometric scene construction, progressive state changes, moving requests and performance visualization. Use the Redis image and companion rule for brand colors, handwritten typography, sketch outlines and overall visual identity.

This document constitutes the separately approved motion system referenced in the static design rule. The previous ban on 3D/isometric graphics and motion remains applicable to static posts; for animated content only, this file supersedes that ban to the limited extent specified here. All other static brand rules continue to apply. Do not replace or delete the companion rule. User instructions take precedence over both files.

Do not copy the reference website's navigation, dashboard chrome, layout, logo, labels or content verbatim. Learn its animation language and build original scenes. If the URL is not accessible, use the supplied recording; do not claim to have inspected material you could not access.

The goal is an experienced engineer explaining a system with a living, interactive whiteboard: readable, understated, spatially coherent, responsive to the concept, and technically correct. A premium result is not defined by the quantity of effects.

## 2. Fixed visual identity

Use the same tokens as the static system; do not introduce a second brand palette.

| Token | Hex | Motion use |
|---|---|---|
| Paper | `#F4F1E8` | Warm, clean canvas |
| Ink | `#171717` | Outlines, primary labels, connection paths |
| Accent | `#D64B32` | Key insight, warning emphasis, selective highlights |
| Secondary | `#787872` | Annotations, inactive connections, optional grid |
| Pastel blue | `#A9D7F5` | Clients, input, requests |
| Pastel green | `#BDEBB0` | Cache, success, healthy state |
| Pastel yellow | `#FCE79B` | Processing, middleware, data packets |
| Pastel purple | `#D7C4F5` | Services, response, transformation |
| Pastel pink | `#F7C1C7` | Durable data or labeled warning |
| Pastel mint | `#B7F0E1` | Auxiliary or real-time service |

Derive side-face tints from the corresponding base color; these are lighting variations, not new brand colors. Keep dark marker outlines visible. Limit the number of competing accents. Pair color changes with labels, icons or other explicit state cues.

Typography (Approved Brand Standard):
- Main headings: **Excalifont** (Regular, 68–76px) — upright, rounded natural marker lettering. Hierarchy created via scale and hand-drawn underlines (brush lettering / Kalam Bold is replaced).
- Subheadings: **Excalifont** (Regular, 30–36px) — clean handwritten secondary rhythm.
- Diagram labels & isometric objects: **Excalifont** (Regular, 28–34px) — official Excalidraw architectural lettering; clean, upright, high mobile readability in isometric shapes.
- Body text & descriptions: **Excalifont** (Regular, 24–28px).
- Category labels: **Excalifont** (Regular, 20–24px).
- Takeaway conclusions: **Excalifont** (Regular, 44–50px) with hand-drawn red underline.
- Handwritten annotations, pointers & side notes: **Caveat Medium (500)** (24–28px).
- Technical metrics, code, counters & units: **JetBrains Mono**.

Rendering Standards (Shared Across Static & Animated Compositions):
- Reuse the project's shared deterministic vector components (`engine/renderer/text_layout_engine.js` and `engine/renderer/whiteboard_components.js`) in both static posts and Remotion/SVG video compositions.
- **OrganicShape (`createOrganicShape`)**: Single C1-continuous closed cubic Bezier path with deterministic periodic harmonic irregularity (`seed` pinned per element, zero frame-to-frame flicker, zero disconnected corners, zero overlapping border strokes).
- **TextLayout (`TextLayoutEngine`, `createAutoTextBox`)**: Measure real loaded `.ttf` glyph metrics, wrap text automatically, and derive container heights from content.
- **MarkerHighlight (`createMarkerHighlight`)**: Organic translucent chisel-tip marker polygon with slightly uneven edges (avoid pill capsules).
- **Subtle monochrome paper grain**: High-frequency grayscale `feTurbulence` (`baseFrequency="0.75"`, ~1.8% opacity) with zero chromatic/rainbow noise.
- **LayoutValidator**: Enforce ≥60px safe margins, container padding ≥18px, header/badge clearance, and zero text/connector collisions before exporting keyframes or static renders.

Load actual local font assets (`.ttf` / `.woff2`) installed in the project. Avoid synthetic bold, artificial text distortion, and generic sans-serif fonts for handwritten content. Keep essential labels upright and readable rather than distorted by perspective.

## 3. Approved isometric art direction

The screen-recording reference shows a restrained isometric diagram canvas with a client/user platform, compact server and database objects, connecting paths, request activity, changing utilization and latency charts. Translate these qualities into the existing brand rather than recreating its interface.

- Prefer 2.5D isometric vector objects over generic full-3D models. Use an orthographic view: parallel lines remain parallel; no exaggerated perspective or wide-angle distortion.
- Use consistent projection (e.g. 30-degree axes as a starting point), shallow extrusion and clean, slightly rounded geometry. Keep related components on one shared spatial grid.
- Use a very subtle optional isometric grid only behind the technical scene; it must not compete with objects or resemble a futuristic dotted background. Use flat Paper elsewhere.
- Top and side faces use modestly lighter/darker tints; avoid glossy surfaces, gradients, glass, metallic reflections, hard highlights and heavy shadows.
- Thin, controlled black outlines, with subtle sketch variation. Preserve the Excalidraw feel without wobbly outlines, frame-to-frame flicker or cartoon caricatures.
- Objects should be compact technical abstractions: server, database cylinder, laptop, queue, memory block, worker, load balancer, user cluster. Do not add unnecessary hardware details.
- Use stable, clearly labeled connectors attached to meaningful ports. Show flow direction with arrowheads or packet direction. Avoid decorative crossing lines.
- Use subtle elevation or a restrained shadow only to make layers and spatial hierarchy understandable. Keep depth purposeful.
- Do not force 3D on every diagram. Arrays, trees, code, graphs and many frontend concepts remain 2D when that is clearer.

## 4. Motion grammar

Each animation should communicate a change in the system or guide attention to a technical relationship.

| Effect | Approved behavior |
|---|---|
| Progressive construction | Reveal nodes, then connections, then annotations in a logical order. |
| Request/response flow | Small packets follow actual connector paths, using consistent direction, speed and state. |
| User growth | Add users to a stable platform in deliberate increments; preserve positions of existing users. |
| Server utilization | Animate the metric, fill and status from one underlying simulation state. |
| Queue buildup | Enqueue, wait, process and dequeue visibly; reflect capacity and ordering. |
| Dynamic graphs | Reveal curves as the described state changes; use correct axes, units and synchronized markers. |
| Component highlighting | Emphasize the current object with a selective outline, muted surrounding nodes or a short underline. |
| 2D-to-2.5D transition | Preserve shape identity and labels when lifting/tilting a diagram into isometric view. Use only when useful. |
| Layer/exploded view | Separate meaningful internal layers with consistent alignment and labels; use only to explain structure. |
| Camera movement | Gentle pan or zoom toward the active detail. Hold the camera while viewers read. No arbitrary orbiting. |
| Scene transitions | Prefer a clean cut, continuity-preserving morph, or short crossfade. Avoid spins, bounces, wipes and flashy transitions. |

Suggested timing defaults (adapt to narration): 200–400 ms for a small highlight, 350–700 ms for component reveals, 500–1000 ms for a camera move or meaningful transition. Use smooth ease-in/ease-out without exaggerated overshoot. Use linear progress for constant-speed packet motion where appropriate. Allow a readable hold after important changes. These are creative starting values, not strict timing or performance requirements.

Do not start all motions simultaneously. Use foreground emphasis and restrained background motion. Keep stable anchors for the audience to track. Avoid perpetual idle animation or meaningless particles. Motion must not obscure labels or alter the meaning of arrows.

## 5. Storytelling and vertical composition

Default to 9:16, 1080 × 1920. Recompose rather than cropping a landscape dashboard. One central visual concept per scene. Establish the system, introduce a change, show its consequence, then explain the takeaway. Keep secondary labels and numerical metrics near the objects they describe.

Use a simple hierarchy: concise hook near the top; central technical scene; one short annotation or graph near the relevant area; optional subtitles in a dedicated unobstructed region. Preserve consistent anchor points between scenes. Avoid sidebars, web navigation, tiny dashboard cards and crowded status displays.

For a first pass, keep essential content approximately within x=90–900 and y=200–1500 on a 1080 × 1920 canvas. This is a conservative working guide, not an official safe-area specification; preview with the target platform overlays and adjust. Leave additional room for right-side actions, captions and bottom controls. Do not place essential content in obstructed areas.

Suggested initial pacing for a 30–45 second explainer: hook 2–4 s; baseline architecture 4–8 s; progressive technical explanation 15–25 s; takeaway 3–5 s. Let the script dictate scene durations. Use short readable captions when voiceover is used, and synchronize each reveal with the corresponding narration. Use the actual creator handle only if supplied.

## 6. Example storyboard — Latency vs Throughput

This is an original demonstration of the approved motion language, inspired by the reference recording. Values below are not measured benchmark data.

1. **Baseline:** Draw the isometric user platform and app server. Show a small group of users and a few requests on the connection. Display clearly labeled baseline metrics if needed.
2. **More traffic:** Increase users progressively and animate more packets along the same path. Keep the server and camera position stable.
3. **Near capacity:** Show a queue forming and utilization increasing. Introduce a small latency-versus-load graph with correctly labeled axes. Synchronize the marker and the queue.
4. **Overload:** Use a restrained warning state, not a dramatic explosion. Explain that response time can rise sharply near capacity under the illustrated queueing assumptions.
5. **Mitigation:** Introduce a relevant technique (e.g. additional capacity, backpressure or caching) only if the script explains its effect and limitations. Visualize how the same workload behaves under the changed assumptions.
6. **Takeaway:** Return attention to the core relationship: latency measures response time; throughput measures completed work per unit time. More load does not automatically mean proportionally more throughput.

If metrics are needed, use a documented illustrative model or actual benchmark results with conditions. Do not invent production statistics or equate a user count directly to requests per second without specifying the assumed request rate. If using a simplified M/M/1 model, state its assumptions and avoid extrapolating its steady-state formulas at or above capacity. A qualitative schematic is acceptable and often preferable.

## 7. Category adaptations

| Category | Preferred approach |
|---|---|
| System Design | Isometric service topology, network packets, scaling, failure paths and live metrics |
| Backend | Request lifecycle, middleware stages, queues, retry/response transitions |
| Frontend | Browser layers, DOM/component trees, render changes and event timelines; primarily 2D |
| DSA | 2D arrays, pointers, graph traversal and recursion traces; depth only if clarifying |
| Databases | Index traversal, buffer pages, transactions, cache and storage layers |
| AI Engineering | Retrieval pipeline, embeddings, context flow and model boundaries |
| DevOps/Cloud | Isometric infrastructure, containers, deployments and traffic distribution |

Core colors, typography and illustration grammar remain constant. Choose the visualization according to the subject, not the desire to use more effects.

## 8. Implementation strategy

Prefer React + Remotion + SVG for deterministic, reusable, frame-based video composition. Use Rough.js for stable sketch outlines when useful. Existing project tooling may be reused if it meets these rules. Do not install a full 3D stack just for an isometric look. Three.js / React Three Fiber are optional for genuine spatial transformations, detailed cutaways or scenes that cannot be represented clearly with SVG. If used with Remotion, ensure frame-driven animation, loaded assets, fixed camera/light setup and reliable rendering in the selected environment. Avoid requiring both 2D and 3D libraries for simple scenes.

Architecture recommendations:

- Centralize brand tokens, font loading (`TextLayoutEngine`), isometric projection utilities, camera coordinates and timing presets; reuse `engine/renderer/text_layout_engine.js` and `engine/renderer/whiteboard_components.js` across both static and motion outputs.
- Separate technical content/scene state, visual components and composition/timing. Derive the graphics and counters from a single source of truth.
- Use `useCurrentFrame`, `useVideoConfig`, `interpolate`, `spring` (with controlled damping), and `Sequence` as appropriate. Avoid wall-clock time, CSS transitions that depend on playback state, non-seeded randomness, and manual timers for exported motion.
- Use SVG paths with explicit direction and progress. For curved paths, derive packet positions from path length or an equivalent deterministic function. Keep packet positions correct when objects move or a camera transform is applied.
- Use fixed deterministic `seed` values per object in `createOrganicShape` / `createHandwrittenArrow` / `createMarkerHighlight` so outlines never flicker across frames. Animate transforms, progress and opacity rather than regenerating random sketches each frame.
- For metrics and charts, compute a state timeline from explicit events or a documented model, rather than animating unrelated counters independently.
- Keep editable scene data, components and source files; export a rendered video in addition to preview when requested. Do not turn the reference recording into a video background or reuse its footage without permission.

### Stable Baseline (`stable-whiteboard-motion-v1`)

The restored Swift CoreGraphics + AVFoundation renderers represent the locked stable motion baseline (`stable-whiteboard-motion-v1`):
- `engine/renderer/render_preview1_whiteboard.swift` — Organic whiteboard construction & request flow
- `engine/renderer/render_preview2_isometric.swift` — Isometric 2.5D architecture & animated data packets
- `engine/renderer/render_preview3_traffic.swift` — Live traffic, server utilization & latency simulation
- Export pipeline: `1080 × 1920`, `30 FPS`, `kCVPixelFormatType_32BGRA` pixel buffer format with top-left CoreGraphics coordinate transform (`translateBy(0, height)` + `scaleBy(1, -1)`).

**Reuse & Branching Policy:**
- For future content generation, reuse the existing approved components and animation styles from this baseline. Only adapt content, diagrams, scene composition, and animation sequence according to the topic.
- Do not refactor, redesign, or replace the rendering engine or introduce new animation libraries/effects on the stable branch.
- Any future experimental animation improvements must be developed in a separate Git branch without affecting `stable-whiteboard-motion-v1`.

### Reusable component library (build incrementally)

| Component | Responsibility |
|---|---|
| `WhiteboardMotionCanvas` | Brand background, safe area, optional isometric grid |
| `IsoPlatform` | Stable spatial base for users, services or infrastructure |
| `IsometricServer` | Server state, utilization and processing indicator |
| `IsometricDatabase` | Storage, read/write state and optional layers |
| `ClientDevice`, `UserCluster` | Client and workload representation |
| `ConnectionPath`, `DataPacket` | Routed connection and directional movement |
| `RequestQueue`, `LoadBalancer` | Waiting, processing and request distribution |
| `LiveMetric`, `LiveGraph` | State-driven, labeled counters and charts |
| `MemoryBlock`, `LayerStack` | Internal data layout and meaningful cutaways |
| `SketchAnnotation`, `FocusHighlight` | Handwritten labels, attention and emphasis |
| `CameraRig`, `SceneTransition` | Deterministic composition and controlled camera movement |
| `CaptionTrack`, `Takeaway` | Readable narration captions and conclusion |

Build only components needed for the first example, then extend. Do not implement a large speculative library before the visual proof of concept is approved.

## 9. Render and approval workflow

1. Read both rules and inspect the supplied still-image and motion references when available.
2. Develop a short storyboard/script and check technical accuracy.
3. For a new animation component or first motion implementation, render a representative 8–12 second proof of concept: baseline -> rising load -> corresponding queue/metric/graph change. Keep it in the approved whiteboard theme. Show an actual MP4 or equivalent moving preview, not just a storyboard or an image described as a video. If rendering is unavailable, say so and provide the runnable source or preview instructions instead.
4. Review full-size and mobile-size frames, especially first, middle, final and transition frames. Confirm smoothness, readability and visual continuity before expanding into a complete video. Do not claim validation was performed if it was not.
5. Export at 1080 × 1920, 30 FPS by default (60 FPS only when justified), MP4 H.264 with widely supported pixel format, and AAC audio if audio is included. Keep source editable. Verify the output's duration, resolution, frame rate and audio sync when relevant. Use FFmpeg or the existing render pipeline as appropriate.

## 10. Explicit anti-patterns

No dark terminal aesthetic, gaming-style HUD, glossy toy-like servers, plastic 3D boxes, exaggerated extrusion, heavy shadows, random camera rotations, gratuitous 3D, neon, unrelated particles, artificial paper noise, animation-induced outline flicker, tiny labels, excessive cards, copied dashboard UI, or invented performance metrics. Do not use an AI-generated raster image as a substitute for reusable technical animation. Do not recreate the previous cartoonish 3D direction. Premium means coherent geometry, accurate behavior, deliberate timing, legibility and restraint.

## 11. Mandatory quality gate

- [ ] The static visual identity is retained: warm paper, Ink outlines, handwritten labels and pastel semantic colors.
- [ ] The isometric geometry and motion language match the approved direction without copying the reference interface.
- [ ] Every moving element has an explanatory purpose; the camera is steady when viewers need to read.
- [ ] Objects and connectors maintain continuity; packets follow correct paths and direction; no flickering outlines or unintended clipping.
- [ ] Metrics, graph values, queue length and visual status agree with the same underlying state; illustrative data is identified as such.
- [ ] Technical claims are verified or qualified; no false benchmark numbers or misleading simplifications.
- [ ] Text, captions and essential objects remain mobile-readable and clear of platform overlays.
- [ ] Rendered video has the intended dimensions, timing and audio synchronization; preview checked when possible.
- [ ] Static posts continue to follow the separate static design rule; motion rules do not change the brand palette.

If a check fails, revise before presenting the output. If a tool, asset or reference is unavailable, disclose the limitation and do not pretend it was inspected or rendered.
