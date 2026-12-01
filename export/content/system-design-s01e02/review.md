# Episode 02 — consolidated review

**RITRIX · @ritrrix · Season 01 · Part 02**
**Turn Product Requests into Requirements**
Status: Script Ready; script/storyboard approval pending. Instagram and LinkedIn remain unpublished and independently tracked.

[Storyboard contact sheet](production/visual_preview/storyboard_contact_sheet.png) · [Reel cover PNG](production/instagram_reel_cover.png) · [Narration TXT](production/episode02_narration.txt) · [Instagram caption](production/instagram_caption.md) · [LinkedIn post](production/linkedin/post.md)

## Review together

Approve the narration, six scene purposes/reveals, cover, and independent LinkedIn text post in one response. These are rendered static storyboard review frames, not a finished animated Reel. No audio, forced word alignment, subtitles or final MP4 is claimed at this stage. The existing approval gate remains intact.

The teaching flow continues Episode 01's food delivery example. The 99% / two-second / rolling 30-day target is explicitly illustrative and needs stakeholder agreement in a real product. Payment retries specify desired behavior; this is not a complete payments implementation. SLI/SLO get a focused scene rather than a rushed mention. Estimated speech is 87.4 seconds at the configured 132.5 WPM; allow natural pauses (roughly 90–105 seconds for planning). Actual approved narration determines duration.

## Narration and visual storyboard

### 1. How fast is fast?

Your client says, "Make the app fast and reliable." But how fast is fast? Welcome to Part 2 of our System Design series. Let's continue with our food delivery app.

**Visual purpose:** Introduce the food-delivery scenario and series/part after the short hook.

- Reveal fast-reliable at “fast and reliable”.
- Reveal series-intro at “Welcome to Part 2”.
- Reveal app-intro at “food delivery app”.

### 2. What should the app do?

Users should be able to place an order, get a confirmation, and track their delivery. These are functional requirements. They tell us what the app should do.

**Visual purpose:** Separate customer, mobile app and order service; reveal the journey in order.

- Reveal place-order at “place an order”.
- Reveal confirm-order at “get a confirmation”.
- Reveal track-delivery at “track their delivery”.
- Reveal functional-label at “functional requirements”.

### 3. How quickly should it work?

Now, how quickly should the app confirm an order? Let's use an example: ninety-nine percent of valid checkout attempts should show confirmation within two seconds, measured over the last thirty days. This is a non-functional requirement. It tells us how well the app should work.

**Visual purpose:** Build the illustrative percentage, latency threshold and rolling window one at a time.

- Reveal example-goal at “ninety-nine percent”.
- Reveal latency-goal at “two seconds”.
- Reveal measurement-window at “last thirty days”.
- Reveal quality-label at “non-functional requirement”.

### 4. Measure it. Set a target.

The percentage we actually measure is called a service level indicator, or SLI. The target we want to achieve is called a service level objective, or SLO. Our numbers are a teaching example. Agree the real target with your team.

**Visual purpose:** Contrast the measured result with the agreed target, with plain definitions.

- Reveal show-sli at “service level indicator”.
- Reveal show-slo at “service level objective”.
- Reveal illustrative-note at “teaching example”.

### 5. What if the response is lost?

Now imagine the payment succeeds, but the customer doesn't get a response. If they try the same checkout again, they shouldn't be charged twice. That's an acceptance criterion: a clear result we can test.

**Visual purpose:** Show successful payment, lost response, same-operation retry and one charge.

- Reveal paid at “payment succeeds”.
- Reveal lost-response at “doesn't get a response”.
- Reveal retry at “try the same checkout again”.
- Reveal safe-retry at “shouldn't be charged twice”.
- Reveal acceptance at “acceptance criterion”.

### 6. Start with clear requirements.

Before designing a system, understand what it should do, how well it should work, and what happens when something goes wrong. In Part 3, we'll learn how to estimate traffic and storage. Follow RITRIX to learn system design, one part at a time.

**Visual purpose:** Recap behavior, quality and failure handling; reveal next part then one follow CTA.

- Reveal requirements-recap at “what it should do”.
- Reveal next-part at “In Part 3”.
- Reveal follow-cta at “Follow RITRIX”.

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
