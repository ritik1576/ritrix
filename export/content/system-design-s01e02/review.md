# Episode 02 — consolidated review

**RITRIX · @ritrrix · Season 01 · Part 02**
**Turn Product Requests into Requirements**
Status: Script Ready; script/storyboard approval pending. Instagram and LinkedIn remain unpublished and independently tracked.

[Storyboard contact sheet](production/visual_preview/storyboard_contact_sheet.png) · [Reel cover PNG](production/instagram_reel_cover.png) · [Narration TXT](production/episode02_narration.txt) · [Instagram caption](production/instagram_caption.md) · [LinkedIn post](production/linkedin/post.md)

## Review together

Approve the narration, six scene purposes/reveals, cover, and independent LinkedIn text post in one response. These are rendered static storyboard review frames, not a finished animated Reel. No audio, forced word alignment, subtitles or final MP4 is claimed at this stage. The existing approval gate remains intact.

The teaching flow continues Episode 01's food delivery example. The 99% / two-second / rolling 30-day target is explicitly illustrative and needs stakeholder agreement in a real product. Payment retries specify desired behavior; this is not a complete payments implementation. SLI/SLO get a focused scene rather than a rushed mention. Estimated speech is 87.4 seconds at the configured 132.5 WPM; allow natural pauses (roughly 90–105 seconds for planning). Actual approved narration determines duration.

## Narration and visual storyboard

### 1. “Fast” is not a requirement.

Make our food delivery app fast and reliable. Sounds reasonable. But what would you actually build, measure, and test?

**Visual purpose:** Challenge vague goals with a large app illustration.

- At “fast and reliable”: reveal `fast-reliable` as a complete layer.
- At “what would you actually build”: reveal `hook-test` as a complete layer.

[Full-size scene 1](production/visual_preview/scene_01.png)

### 2. What must it do?

Start with what the app must do: place an order, show its confirmation, and track delivery. These are functional requirements. They describe behavior.

**Visual purpose:** Build the three user-visible behaviors sequentially.

- At “place an order”: reveal `place-order` as a complete layer.
- At “show its confirmation”: reveal `confirm-order` as a complete layer.
- At “track delivery”: reveal `track-delivery` as a complete layer.

[Full-size scene 2](production/visual_preview/scene_02.png)

### 3. What does “fast” mean?

Next, define how well it should work. For teaching, imagine a target: ninety-nine percent of valid checkout attempts show confirmation within two seconds, over a rolling thirty days. The measured percentage is a service level indicator, or SLI. The target is a service level objective, or SLO. Agree these numbers with stakeholders; they're not universal defaults.

**Visual purpose:** Separate measurement from its agreed target; label numbers illustrative.

- At “ninety-nine percent”: reveal `example-goal` as a complete layer.
- At “service level indicator”: reveal `show-sli` as a complete layer.
- At “service level objective”: reveal `show-slo` as a complete layer.

[Full-size scene 3](production/visual_preview/scene_03.png)

### 4. What should a retry do?

Make failure behavior testable too. If payment succeeds but the response is lost, retrying the same checkout should not create a second charge. That's an acceptance criterion: an observable result you can test.

**Visual purpose:** Show success, lost response and safe retry as distinct states.

- At “payment succeeds”: reveal `paid` as a complete layer.
- At “response is lost”: reveal `lost-response` as a complete layer.
- At “should not create a second charge”: reveal `safe-retry` as a complete layer.

[Full-size scene 4](production/visual_preview/scene_04.png)

### 5. Clarify the boundaries.

Then clarify the boundaries. Are we launching in one city? What traffic must we support at dinner time? What budget and dependencies constrain us? Record unknowns instead of guessing.

**Visual purpose:** Reveal scope, workload and constraints before architecture.

- At “one city”: reveal `city-scope` as a complete layer.
- At “dinner time”: reveal `peak-scope` as a complete layer.
- At “budget and dependencies”: reveal `constraints` as a complete layer.

[Full-size scene 5](production/visual_preview/scene_05.png)

### 6. Make the goal testable.

Write down the behavior, the measurable goal, and the constraints. Now you have requirements you can design against. In Part 3, we'll estimate the traffic and storage our food delivery app needs.

**Visual purpose:** Retain the app while recapping the requirement and revealing Part 03.

- At “behavior”: reveal `requirements-recap` as a complete layer.
- At “In Part 3”: reveal `next-part` as a complete layer.

[Full-size scene 6](production/visual_preview/scene_06.png)

## Instagram publishing draft

“Make it fast” leaves the hard questions unanswered.

For our food delivery app, separate what it must do from how well it must work. Then define failure behavior and the constraints that shape the design.

The 99% / two-second / 30-day goal in this episode is an illustrative teaching target, not a universal recommendation.

System Design — From Zero to Scale · Season 01 · Part 02
Next: estimate traffic and storage.

Save this checklist before your next architecture sketch.
RITRIX · @ritrrix

#SystemDesign #SoftwareArchitecture #BackendEngineering #SoftwareEngineering #RITRIX

## LinkedIn — independently written, text-only

A checkout requirement can pass an API test and still fail the customer.

“Return a successful response within two seconds” leaves several decisions open:

• Does confirmation mean payment accepted, order stored, or restaurant acceptance?
• Where does the clock start and stop: the server, or the customer's screen?
• Which attempts count in the measurement, and over what window?
• If payment succeeds but the response is lost, what must a retry do?

For a food delivery app, I would write three separate statements:

Behavior: the customer can submit an order and see its status.
Quality goal: define a confirmation-time threshold, a target proportion and a measurement window. Agree the values with product stakeholders.
Acceptance criterion: retrying the same checkout after a lost response must not create a second charge.

That last statement is a requirement. Idempotency keys are one implementation mechanism; choosing the key, its scope and retention still needs design work.

These distinctions make architecture decisions reviewable. A diagram cannot resolve a product question that the team has not answered.

Which ambiguity would you resolve first: confirmation semantics, retry behavior, or peak workload?

RITRIX
#SystemDesign #SoftwareArchitecture #BackendEngineering #EngineeringPractices

Text-only is selected because the value is in clarifying a concrete engineering decision. A carousel or infographic would repeat this short argument. No personal experiences or achievements are claimed.

## Research and technical notes

- [Non-Functional Requirements Capture](https://microsoft.github.io/code-with-engineering-playbook/design/design-patterns/non-functional-requirements-capture-guide/) — Microsoft Engineering Fundamentals Playbook.
- [Implementing SLOs](https://sre.google/workbook/implementing-slos/) — Google SRE.
- [Idempotent requests](https://docs.stripe.com/api/idempotent_requests) — Stripe.

The food delivery scenario and numerical target are original teaching examples. Research supports the underlying definitions and retry mechanism, not measured RITRIX production results.

## Production handoff after this approval

Use the unchanged configured approved voice with VoiceStudio or import new Episode 02 narration. Never reuse Episode 01 audio. Existing normalization, actual word alignment, two-line subtitles and final encoded-output quality checks apply. The source plan is `production/scene_layer_plan.json`; all events remain phrase-anchored with no invented word timestamps. Retain dedicated subtitle/branding regions, complete objects and the final hold. The cover reuses approved art and fonts; only episode copy and supplied RITRIX identity changed.

After approval, generate/import audio, render through the stable engine, run the mandatory quality gate and inspect decoded frames before one final listening/publishing review. No engine redesign is needed. Do not publish automatically.
