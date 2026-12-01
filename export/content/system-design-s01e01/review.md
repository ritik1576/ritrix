# Review: System Design Starts with the Problem

**Script and storyboard approved. Episode 01 has been rendered with its approved narration, actual word timestamps, and progressive visual events. Visuals are approved by the user and technical export checks accepted. The implementation is frozen as the production baseline; final subjective listening and manual publishing approval remain.**

Organized handoff: [Instagram and LinkedIn publishing assets](publishing/README.md).

Current deliverable: [Final MP4](production/final/system_design_s01e01_publishing.mp4) · [Quality report](production/final/QUALITY_REPORT.md) · [Timestamped contact sheet](production/final/production_contact_sheet.png).

The script and editorial content below are the approved planning record. Use `production/instagram_caption.md` and `production/linkedin/episode01_text_post.md` for the current platform copy.

- Category: System Design
- Audience: Beginner to intermediate software developers
- Difficulty: beginner
- Platforms: instagram_reels, linkedin
- Final duration: 55.134s at 1080 × 1920, 30 FPS; includes the final branding hold.

## Research claims

- **Start with what the user needs** — Google's large-scale design workbook recommends understanding what the system is supposed to do before moving into an initial high-level design. Sources: [Non-Abstract Large Scale Design Workbook](https://sre.google/static/pdf/nalsd-workbook-letter.pdf)
- **Ask what the system must handle** — Google's design workbook recommends identifying expected workload, performance objectives, failure modes, and constraints as inputs to a high-level design. Sources: [Non-Abstract Large Scale Design Workbook](https://sre.google/static/pdf/nalsd-workbook-letter.pdf)
- **Use requirements to guide architecture** — Google's design workbook treats requirements, workload, SLOs, and constraints as inputs to the initial high-level design. Sources: [Non-Abstract Large Scale Design Workbook](https://sre.google/static/pdf/nalsd-workbook-letter.pdf)
- **Choose technologies after understanding the problem** — AWS describes architecture decisions as trade-offs among workload goals and business context; Google's SRE workbook explains that reliability investment competes with other engineering priorities. Sources: [Definitions — AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/2024-06-27/framework/definitions.html), [Implementing SLOs — Site Reliability Workbook](https://sre.google/workbook/implementing-slos/)

## Narration script

### 1. Start with the user.

Imagine you're building a food delivery app. Where would you start? With Redis? Microservices? Or a database? Not yet.

### 2. Show the user journey.

First, understand what your users need. They should be able to place an order, receive confirmation, and track their delivery.

### 3. Ask what can go wrong.

Next, ask the important questions. How many orders can arrive during peak hours? How quickly should the system respond? What happens if a payment fails?

### 4. Requirements guide the design.

These requirements and constraints guide your architecture.

### 5. Choose components with a reason.

Only then should you decide which technologies and components to use.

### 6. Solve problems first.

That's what system design is about — solving problems, not collecting technologies. Welcome to System Design: From Zero to Scale. In Part 2, we'll turn this food delivery app idea into actual system requirements.

## Storyboard and existing components

- **Opening hook** (technology_choice_to_user_outcome): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline, marker_highlight
  - reveal at “Imagine you're building a food” → Start with what the user needs
- **Start with what the user needs** (left_to_right_customer_journey): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline, marker_highlight
  - send_packet at “place an order” → Order request
  - highlight at “receive confirmation, and track their delivery” → Customer outcomes
- **Ask what the system must handle** (peak_load_capacity): paper_canvas, handwritten_reveal, metric_pill, metric_graph, server_iso, underline, marker_highlight
  - show_component at “orders can arrive during peak hours” → Peak order volume
  - highlight at “What happens if a payment fails” → Payment failure path
- **Use requirements to guide architecture** (latency_and_payment_failure_split): paper_canvas, handwritten_reveal, metric_pill, underline, marker_highlight, connector_packet
  - draw_connector at “requirements and constraints guide your architecture” → Design inputs
- **Choose technologies after understanding the problem** (requirements_to_component_choices): paper_canvas, handwritten_reveal, server_iso, database_iso, connector_packet, underline
  - show_component at “technologies and components to use” → Technology choices
- **The takeaway** (resolved_architecture_takeaway): paper_canvas, handwritten_reveal, client_iso, server_iso, connector_packet, underline, marker_highlight, metric_pill, metric_graph, database_iso
  - highlight at “That's what system design is” → Key takeaway

## LinkedIn text post

An architecture review for a food delivery app should not begin with “Redis or Postgres?”

Start by making the product constraints concrete:
• When is an order considered confirmed?
• How much checkout traffic might arrive at peak?
• How quickly should confirmation reach the customer?
• If payment times out, how will a retry avoid repeating the same charge?

A timeout does not tell a client whether the server completed the operation. Give retries a stable identity: Stripe's API documentation describes idempotency keys for safely repeating a request without performing the same operation twice.

Those answers shape order state, idempotency, capacity planning, and service boundaries. They also make later technology choices explainable.

Which would you clarify first: order confirmation, peak traffic, or payment retries?

#SystemDesign #SoftwareArchitecture #BackendEngineering #Engineering

## LinkedIn carousel


## Instagram Reels

{
  "seriesId": "system-design-from-zero-to-scale",
  "episodeId": "system-design-from-zero-to-scale-s01e01",
  "sequenceMode": "structured_series",
  "episodeTitle": "System Design Starts with the Problem",
  "hook": "Imagine you're building a food delivery app. Where would you start? With Redis? Microservices? Or a database? Not yet.",
  "caption": "Before choosing Redis or microservices, define the user outcome. For a food delivery app, that means ordering, confirmation, and delivery tracking—then clarifying peak demand and payment failure behavior.\n\nPart 01/15 · System Design — From Zero to Scale\n\nNext: turn this product idea into actual system requirements.",
  "description": "A step-by-step explanation of System Design Starts with the Problem.",
  "hashtags": [
    "#SystemDesign",
    "#SoftwareArchitecture",
    "#Engineering",
    "#SoftwareEngineering",
    "#TechEducation"
  ],
  "nextEpisodeTeaser": "In Part 2, we'll turn this food delivery app idea into actual system requirements.",
  "coverImage": {
    "path": "assets/reel_cover.svg",
    "title": "Start with the User Problem",
    "seriesLabel": "SYSTEM DESIGN — FROM ZERO TO SCALE",
    "episodeLabel": "SEASON 01 · EPISODE 01",
    "visualSystem": "engineering_whiteboard",
    "dimensions": "1080x1920"
  }
}

## Approval

Script and storyboard approval is already recorded in `content_package.json`. For future script/storyboard revisions, the approval command is:

    python3 engine/content_pipeline/manage_content.py approve --package export/content/system-design-s01e01 --approver "Your Name" --approve-script --approve-storyboard
