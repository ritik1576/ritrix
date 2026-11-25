---
trigger: always_on
---

# Engineering Whiteboard — Design System

**Version:** 2.0  
**Scope:** Static technical social content, educational illustrations, LinkedIn posts and carousel pages, and static visual assets for Reels and Shorts.  
**Primary visual reference:** `why_redis_feels_so_fast.png` (approved design direction: hand-drawn Excalidraw-inspired engineering whiteboard).  
**Secondary style reference:** https://nimbalyst.com/skills/excalidraw/  
**Status:** Replaces the previous Editorial + Whiteboard design system. 3D, motion design and animation rules are intentionally deferred.

## 1. Core instruction to Antigravity

Treat this document as the single source of truth for the visual identity of all technical educational content in this workspace. Apply it without asking the user to repeat the design preference for each new topic. When the reference image is available, inspect it before designing or revising templates. Match its visual language, not its exact composition or its technical claims.

The goal is a colorful, hand-drawn engineering whiteboard that looks like an experienced software engineer explaining a concept with markers and a notebook. It must feel human, approachable, technically credible, and professionally composed. Prefer visual explanation over decorative graphic design.

Do not revert to the old dark terminal theme or the old minimalist editorial theme. Do not introduce 3D or motion effects until a separate motion system is approved.

## 2. Visual identity — fixed across all topics

- Warm, very light paper canvas; no dark theme by default.
- Black marker-like text, hand-drawn headings, rounded sketch boxes and imperfect arrows.
- Soft pastel fills for architecture nodes, with flat colors and dark outlines.
- Short handwritten side annotations, curved pointers, occasional yellow highlighter marks, and restrained orange-red underlines.
- Dashed outline boxes for optional notes or secondary components; do not wrap all content in cards.
- Natural spacing, a clear reading order and generous negative space. Aim for a whiteboard, not a dashboard or children's illustration.
- Use the same identity for Frontend, Backend, System Design, DSA, Databases, AI and DevOps. Change the diagram type and the node colors according to meaning, not the overall theme.

## 3. Color system

The core colors retain the warm-paper reference. Pastel values below are proposed implementation tokens visually matched to the reference, not exact color samples from every pixel of the generated image.

| Token | Hex | Usage |
|---|---|---|
| Paper | `#F4F1E8` | Main background; flat, with no artificial paper texture required |
| Ink | `#171717` | Main text, labels, outlines, arrows |
| Secondary | `#787872` | Short secondary annotations, nonessential metadata |
| Accent | `#D64B32` | Underlines, small emphasis strokes, takeaway emphasis |
| Pastel blue | `#A9D7F5` | Client, input, browser, request |
| Pastel green | `#BDEBB0` | Cache, completed step, successful path |
| Pastel yellow | `#FCE79B` | Processing, middleware, notes, highlighter |
| Pastel purple | `#D7C4F5` | Response, service, transformation |
| Pastel pink | `#F7C1C7` | Persistent database or a clearly labeled warning |
| Pastel mint | `#B7F0E1` | Auxiliary service, real-time connection, alternate path |

Color assignments are semantic defaults, not mandatory for every diagram. Keep identical components the same color throughout a post or carousel. Use only 2–4 pastel fills when possible; use more only when the concept needs more distinct nodes. Always pair colors with text labels, line styles or other explicit cues. Use Ink on pastel fills. Use Ink instead of Secondary or Accent for essential small text when contrast is insufficient. Avoid saturated rainbow palettes, gradients, neon and large solid accent backgrounds.

## 4. Typography

The approved typography uses **Excalifont** as the primary brand typeface across all headings, body text, diagram nodes, and takeaways. Reproduce the whiteboard feel with real font assets loaded locally (`.ttf` / `.woff2`), not AI-rendered text, synthetic bold, or artificial distortion.

Heading hierarchy is created through font size, spacing, color, and hand-drawn underlines rather than introducing a different font family. The headline has a rounded, upright, natural marker-style appearance matching the original reference. Brush lettering (e.g. Kalam Bold) is explicitly excluded.

### Approved Font Configuration

| Role | Primary Font | Weight / Style | Purpose & Characteristics |
|---|---|---|---|
| **Main headings** | **Excalifont** | Regular (68–76px) | Upright, natural hand-drawn marker lettering. Hierarchy created through size, weight, and red underline. |
| **Subheadings** | **Excalifont** | Regular (30–36px) | Clean handwritten subtitle rhythm, secondary ink tone (`#787872`). |
| **Diagram labels** | **Excalifont** | Regular (28–34px) | Official Excalidraw architectural lettering; clean, upright, high mobile readability in shapes. |
| **Body text** | **Excalifont** | Regular (24–28px) | Structural explanations, lists, and node descriptions. |
| **Category labels** | **Excalifont** | Regular (20–24px) | Category badge pill (`SYSTEM DESIGN / 02`), letter-spacing 1.2px. |
| **Takeaways** | **Excalifont** | Regular (44–50px) | High-emphasis conclusion statement in Accent (`#D64B32`) with hand-drawn underline. |
| **Handwritten annotations** | **Caveat Medium** | 500 (Medium, 24–28px) | Fast, spontaneous whiteboard side-notes, pointers, and callouts (`#787872` Secondary or Ink). |
| **Code & technical syntax** | **JetBrains Mono** | Regular / Bold (20–26px) | Monospace code snippets, technical counters, units, and API signatures. |

Strict rule: Avoid synthetic bold (`font-weight: bold` applied to regular fonts without a real bold file), artificial text distortion, and generic sans-serif fonts for handwritten content. Always load actual local font files (`.ttf` / `.woff2`) installed in the project.

## 5. Diagram grammar & rendering standards (highest priority)

Use Excalidraw-inspired geometry:

- **Organic, continuous outlines**: Rounded rectangles with smooth, slightly irregular hand-drawn curvature (`roughness: 0.8–0.9`, `bowing: 0.8–0.95`). Eliminate mechanical roughness, broken corners, and overlapping double-stroke borders.
- **Single-pass dashed containers**: Use `disableMultiStroke: true` on dashed note boxes to prevent double-stroke jitter and overlapping dash artifacts.
- **Translucent marker fills**: Soft pastel fills (0.88–0.92 opacity) allowing subtle paper texture interaction. Flat fills; never heavy hatching over text.
- **Natural marker highlights**: Replace boxy, pill-shaped rectangles with genuine, slightly uneven chisel-tip highlighter strokes (`#FCE79B` at 65–75% opacity) placed directly behind text with rounded/organic ends.
- **Subtle paper grain**: Warm paper background (`#F4F1E8`) with extremely subtle paper grain (SVG `feTurbulence` fractal noise at 2.5–3.5% opacity). Keep texture minimal so the canvas remains clean and premium without dark noise.
- **Solid & dashed connectors**: Solid hand-drawn arrows with open-chevron sketched arrowheads for primary flow. Dashed arrows for optional, asynchronous or write-back paths. Curved pointers for annotations.
- **Consistent stroke hierarchy**: Node outlines 2.8–3.2px; connectors 2.6–3.0px; annotation pointers 2.0–2.4px; divider lines 2.0–2.4px; emphasis underlines 4.0–4.6px.
- **Safe margins & padding**: Maintain a strict minimum **60px safe margin** from all canvas edges (x: 60..1020, y: 60..1290 on 1080×1350). Every container must provide generous internal padding (minimum 18–32px) to prevent text crowding.
- **Automated layout validation**: Before exporting any post, automatically validate text boundaries, container overflow, element collisions, and canvas safe margins. Annotations must never overlap diagram nodes or connectors.
- **Mobile readability**: All labels and bullet points must remain sharp and easily readable at phone screen sizes (360×640 viewport preview).

## 6. Layout and composition — Six Reusable Layout Variants

To avoid structural repetition across posts while maintaining a consistent visual identity, select one of the following six layout variants based on the educational objective of the topic:

### 1. Architecture Flow Layout
- **Purpose**: Explaining multi-service communication, caching paths, request lifecycles, and data movement across systems.
- **Composition**: Primary system architecture diagram occupies 60–75% of canvas height. Sequential labeled hops (`1.`, `2a.`, `2b.`, `3.`), directional hand-drawn arrows, semantic node pastel fills, and a concise practical takeaway.
- **Rules**: Do not include a comparison card or redundant bottom tables. Reserve bottom area for an organic marker highlight and conclusion takeaway.

### 2. Step-by-Step Algorithm Layout
- **Purpose**: Explaining algorithmic state changes, data structure manipulations, pointer progressions, trees, and graphs.
- **Composition**: Dedicated visual state progression across iterations (e.g., Step 1 vs. Step 2) showing array memory cells, indices, pointer movements (`L`, `R`, `Mid`), and a concise monospace implementation snippet (`JetBrains Mono`).
- **Rules**: Allocate maximal vertical canvas space to memory and data representations. Do not force generic comparison cards.

### 3. Side-by-Side Comparison Layout
- **Purpose**: Used **only** when the primary educational goal is explicitly contrasting two technologies, architectures, or data structures (e.g., Redis vs. PostgreSQL, REST vs. GraphQL).
- **Composition**: Dual-path architecture or balanced split card with distinct column headers, semantic pills (`#BDEBB0` vs. `#F7C1C7`), and high-signal trade-off bullet points.
- **Rules**: Never force a comparison table onto non-comparison topics.

### 4. Code Walkthrough Layout
- **Purpose**: Explaining language runtime semantics, asynchronous execution order, SDK usage, or compiler behavior.
- **Composition**: Prominent clean monospace code block (`JetBrains Mono`) with numbered code lines or visual pointers, paired with an execution timeline, call stack trace, or runtime queue representation demonstrating exact evaluation order.
- **Rules**: Keep code snippet practical, minimal, and syntactically authentic. Highlight key lines with translucent marker highlights.

### 5. Concept Breakdown Layout
- **Purpose**: Deconstructing a protocol packet, token specification, memory segment, or complex composite data format (e.g., JWT Anatomy, HTTP/2 Frame, B-Tree Page structure).
- **Composition**: Exploded or layered diagram showing constituent parts with curved callout pointers, color-coded segments, validation checklists, and security/operational considerations.
- **Rules**: Directly annotate segments rather than relegating explanations to separate disconnected text boxes.

### 6. Problem and Solution Layout
- **Purpose**: Demonstrating an engineering failure state or bottleneck (e.g., Cache Stampede, Race Condition, C10K connection exhaustion) followed immediately by the architectural solution pattern (e.g., Single-Flight, Mutex, Event-Driven Non-blocking I/O).
- **Composition**: Two vertically stacked or split tiers: Top tier illustrates the failure state in warning tint (`#F7C1C7`); Bottom tier illustrates the resilient architecture in success tint (`#BDEBB0`) with practical design takeaways.

---

### Core Content & Design Rules across all variants:
- **No Forced Templates**: Do NOT force comparison cards or dashed explanation boxes into every post. Use comparison cards only for Side-by-Side Comparison layouts.
- **Primary Visual Focus**: Allocate 60–75% of canvas height to the core technical diagram, memory state, or code execution.
- **Zero Redundant Repetition**: Eliminate repeating identical information across headings, diagram labels, side boxes, and summary cards.
- **Text Density & Whitespace**: Keep text concise and actionable. Generous negative space gives technical whiteboard illustrations an uncluttered, authoritative feel.
- **Practical Code Snippets**: Where code clarifies behavior (frontend runtimes, algorithm implementations), include realistic, clean code in `JetBrains Mono`.
- **Canvas Safe Margins**: Strictly enforce $\ge 60\text{px}$ safe margins on all four sides ($x: 60..1020$, $y: 60..1290$).
- **Mobile Readability**: Ensure all code, labels, and annotations remain razor-sharp and legible at phone preview widths (360px).

## 7. Category-specific visualization — same theme

| Category | Diagram types | Example emphasis |
|---|---|---|
| System Design | Architecture flow, service maps, sequence diagrams | Request path, cache hit/miss, boundaries, scaling |
| Backend | Request lifecycle, middleware chain, queues, state machines | Data flow, validation, error/retry paths |
| Frontend | Browser wireframes, component trees, DOM, rendering timeline | Updated nodes, state changes, component boundaries |
| DSA | Arrays, pointers, trees, graphs, recursion stack, trace steps | Current index, comparisons, visited nodes, complexity |
| Databases | Index trees, table relations, query execution, memory/storage | Lookup path, transactions, trade-offs |
| AI Engineering | Retrieval pipelines, embeddings, model/context flow | Data sources, model boundaries, retrieval steps |
| DevOps / Cloud | Deployment pipelines, container/network maps | Environments, rollout, dependencies, failures |
| Programming concepts | Code snippets, call stacks, memory and execution flow | Changed lines, input/output, actual behavior |

Do not assign a different background or font to each category. The creator's visual identity stays constant. Use the category label and the subject-specific illustration to distinguish content.

## 8. Platform defaults (static design only)

- LinkedIn single image: 1080 × 1350 px (4:5), PNG. Keep text and labels readable on a phone.
- LinkedIn carousel: consistent 1080 × 1350 px pages, PNG previews and PDF export if requested. One main idea per page; use as many pages as the explanation requires. Opening hook, visual explanation, then a practical takeaway.
- Reels / Shorts static scene assets: 1080 × 1920 px (9:16). Recompose the diagram vertically rather than stretching or cropping the LinkedIn layout. Keep important labels, branding and text clear of platform controls; preview against the intended platform overlay. Keep each scene to one visual idea. Do not implement animations, 3D, or motion effects under this document.
- Do not export an Excalidraw editor screenshot. Export the designed illustration itself, without UI chrome, toolbars, menus or zoom controls.

## 9. Recommended implementation in Antigravity

Prefer deterministic, editable vector graphics over generating a new raster infographic for every topic. Keep the content data separate from layout and styles. Reuse the shared rendering engine across both static posts and animated video compositions:

- **Shared Engine Modules (`engine/renderer/`)**:
  - `text_layout_engine.js` (`TextLayoutEngine`, `TTFFontMetrics`): Parses actual loaded `.ttf` glyph metrics (`Excalifont-Regular.ttf`, `Caveat-Medium.ttf`, `JetBrainsMono-Regular.ttf`) directly from disk, wraps text to container width, and computes exact container height and internal padding.
  - `whiteboard_components.js`:
    - `createOrganicShape` (`OrganicShape`): Deterministic C1-continuous closed cubic Bezier paths with periodic harmonic irregularity—zero disconnected corners, zero overlapping border strokes, and single-pass dashed strokes.
    - `createMarkerHighlight` (`MarkerHighlight`): Organic translucent chisel-tip highlighter polygons with slightly uneven edges (no pill-shaped capsules).
    - `createAutoTextBox`: Composes `TextLayoutEngine` + `createOrganicShape` so containers automatically size to fit wrapped content without overflow.
    - `createHandwrittenArrow`, `createCurvedPointer`, `createHandUnderline`, `createHandLine`, `createAccentBurst`, `createSideAccent`: Deterministic hand-drawn connectors and accents.
    - `LayoutValidator`: Pre-export validation gate enforcing ≥60px safe margins, container padding (≥18px X / ≥8px Y), TTF text overflow checks, header/badge spacing (≥18px), and bounding-box/connector collision checks. Halts export on critical violations.
- Prefer real, selectable text and vector shapes. Export PNG at the final dimensions; preserve editable SVG and validation report alongside renders.
- Keep each technical diagram's content and layout editable; avoid using the reference PNG as a background template or tracing its pixels.
- For animated reels/shorts, use the locked `stable-whiteboard-motion-v1` renderers (`engine/renderer/render_preview1_whiteboard.swift`, `render_preview2_isometric.swift`, `render_preview3_traffic.swift`) documented in `engineering-whiteboard-isometric-motion.md`, without modifying the static design system.
- If a reference image is stored alongside the project rules, use it as the appearance benchmark. In case of conflict, follow the explicit user request, then this document, then the reference image for visual details.

## 10. Technical accuracy

Design must not override engineering correctness. Validate every relationship, label, claim, unit and code sample. Do not fabricate benchmarks, performance ratios, test outputs or episode numbers. Use qualifiers and assumptions where needed. Cite real benchmark conditions when publishing measurements.

### Cache-Aside Pattern Rules
For caching topics (including Redis), demonstrate the true Cache-Aside (Lazy Loading) architecture rather than isolated independent paths:
- Show Redis lookup (`Client → App Server → 1. check Redis`) **before** branching into cache hit and cache miss paths.
- **Cache Hit**: `2a. HIT (RAM)` returns from Redis → `App Server` → `Response` to Client without querying PostgreSQL.
- **Cache Miss**: `2b. MISS` → `App Server` queries `PostgreSQL` → `3. populate Redis` (dashed write-back) and returns `4. response` via `App Server` to Client.
- Explicitly note that **PostgreSQL also uses memory caching** (shared buffers / OS page cache for hot pages) alongside disk + indexes.
- Avoid unsupported performance claims or fixed multiplier guarantees (e.g. "100x faster"); describe access characteristics qualitatively (`~ sub-ms` RAM lookup vs `usually slower on disk reads`).

### JavaScript Event Loop Rules
Per the HTML Living Standard and ECMAScript specifications:
- **Scheduling Order**:
  1. **Run Current Script**: Synchronous call stack runs to completion (e.g. initial script evaluation).
  2. **Microtask Checkpoint**: Drain the entire Microtask Queue completely (`Promise` callbacks, `queueMicrotask`, `MutationObserver`), including microtasks scheduled while draining, before yielding.
  3. **Rendering Opportunity**: In browser environments, style recalculations, layout, and painting occur if needed.
  4. **Task (Macrotask) Execution**: Select and execute **exactly one** task from the Task Queue (e.g. `setTimeout`, `setInterval`, I/O, user interaction callbacks).
  5. Repeat the cycle starting with a microtask checkpoint after every task.
- Show code evaluation order explicitly using a standard multi-source snippet (e.g., sync code + `setTimeout` + `Promise.resolve().then`).

### JWT Authentication Rules
Per RFC 7519 and modern web security practices:
- **Token Anatomy**: Explicitly show `Header.Payload.Signature` (Base64URL encoded).
- **Two-Step Verification**:
  1. **Cryptographic Signature Verification**: Calculate hash using shared secret (HMAC-SHA256) or verify with public key (RSA/ECDSA). Confirms payload integrity and authenticity.
  2. **Claims Validation**: Check standard claims: `exp` (expiration timestamp), `nbf` (not before), `iss` (issuer), and `aud` (audience).
- **Nuanced State & Revocation**:
  - Do NOT make absolute claims that session stores are exclusively Redis or that JWTs "cannot be revoked".
  - Explain that stateless tokens verify without central database lookups, but instant revocation typically requires state (short access token TTLs + refresh token rotation, or a server-side token denylist/blocklist).
  - Acknowledge that traditional server sessions (stored in Redis, databases, or memory caches) allow instant session invalidation at the cost of a lookup per authenticated request.

### Binary Search Rules
Per algorithmic and computer architecture principles:
- **Preconditions**: Requires a sorted collection with $O(1)$ random index access (arrays).
- **Asymptotic Complexity**: $O(\log n)$ time complexity vs $O(n)$ linear scan; $O(1)$ auxiliary space for iterative implementations.
- **No Arbitrary Thresholds**: Do NOT state fixed rules of thumb like "use linear search when $N < 20$".
- **Practical Trade-Offs**: Explain real architectural factors:
  - Binary search dramatically cuts comparisons for large datasets ($1{,}000{,}000 \rightarrow \sim 20$ comparisons).
  - Linear search benefits from CPU cache line prefetching (spatial locality) for tiny in-cache arrays, whereas binary search incurs non-contiguous memory branch jumps.
  - Binary search applies beyond arrays to any monotonic predicate/answer space.

### Automated Layout Validation
Before exporting any post or carousel, run `LayoutValidator.assertValid()` to enforce:
1. **Safe Margins**: Confirm all visual elements, accents, and text sit within the canvas safe bounds (minimum 60px margin on all sides).
2. **Container Padding & Overflow**: Confirm actual TTF-measured text never overflows container borders and retains ≥18px horizontal padding.
3. **Collision Checks**: Confirm annotations, edge labels, highlights, nodes, and connector curves never collide or cross.
4. **Header Spacing**: Confirm ≥18px vertical gap between category badge and main headline.
5. **Mobile Readability**: Verify contrast and label clarity at 360px phone viewport width.

## 11. Explicit anti-patterns

No dark terminal/dashboard aesthetic, neon, dotted futuristic backgrounds, glossy effects, glassmorphism, heavy drop shadows, 3D/isometric illustrations, cartoon server icons, gradients, generic stock illustrations, excessive cards, overly perfect corporate UI boxes, unnecessary stickers, fake handwriting distortion, tiny text, invented handles or unsupported technical claims. Avoid copying another creator's branding. The result should be recognizable as Engineering Whiteboard, not a generic AI infographic.

## 12. Mandatory final quality gate

Before delivering, render a preview and check:

- [ ] The result resembles the generated whiteboard reference: warm paper, black marker lines, handwritten lettering, pastel nodes and purposeful annotations.
- [ ] Diagram is the focal point and teaches one clear idea; arrow direction and labels are correct.
- [ ] Fonts are available and readable at mobile size; no text clipping, overlap, illegible handwriting or fallback surprises.
- [ ] Colors have a purpose and remain consistent; no unnecessary decoration or theme drift.
- [ ] Technical claims, code and examples are accurate and appropriately qualified.
- [ ] Correct aspect ratio, safe margins, and actual handle or no handle.
- [ ] No editor UI, dark theme, 3D or unapproved motion effects.
- [ ] Editable source and final export are provided when requested.

If a check fails, revise before presenting the output. Do not claim a preview, test or export was completed unless it actually was.
