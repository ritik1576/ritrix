# RITRIX content guidelines

## Teaching voice

Write in simple everyday English, like an experienced developer explaining an idea to a beginner. Prefer short sentences and concrete examples. Keep the author's conversational cadence. Explain a technical term in plain words when it first appears. Avoid textbook wording, corporate phrasing, filler, generic AI copy and unexplained jargon. Teach only the ideas needed for this episode; split a topic into parts when it needs more room. Keep claims precise and qualify examples that are illustrative.

Use the same clear language in Instagram captions and LinkedIn writing. Instagram follows the episode sequence and gives the next part a clear handoff. LinkedIn is an independent professional editorial piece: focus on engineering decisions, practical tradeoffs or evidence-backed insight. Do not copy Reel narration into LinkedIn, repeat a stock structure, or invent personal experience.

## Required educational Reel structure

Apply this structure to Episode 02 and all future educational series:

### Opening

- Start with an interesting question, relatable problem, or practical scenario.
- Immediately introduce the series name and part number.
- Mention the topic being covered.
- Include both spoken and visual episode identification.
- Keep the introduction short and avoid lengthy greetings.
- Example: *"Your client says, 'Make the app fast.' But how fast is fast? Welcome to Part 2 of our System Design series."*

### Main explanation

- Use simple, everyday English.
- Sound like a developer explaining a concept to another developer.
- Use short sentences and practical examples.
- Avoid robotic delivery, textbook language, and generic AI-generated phrases.
- Keep the narration engaging without rushing, with visual demonstrations that change with the explanation.
- Target 35–50 seconds where appropriate, without accelerating speech or cutting a necessary explanation to hit a fixed duration.

### Ending

- Every Reel must include a short plain-language takeaway, a specific next-part teaser, and one natural call to action.
- Example: *"In the next part, we'll learn how to estimate traffic and storage. Follow for Part 3."*
- Rotate relevant `follow`, `save`, `like`, and `comment` CTAs across episodes. Do not repeat the exact same ending in every video or request all engagement actions at once.
- Synchronize the CTA and next-part teaser with the actual narration and corresponding visual elements.

## Pinned narration voice and audio standard

- **Primary voice:** Kokoro `af_heart` (`mlx-audio` / `mlx-community/Kokoro-82M-bf16`, Apache 2.0 upstream license, human-listening approved); `af_bella` is the approved alternative.
- **Delivery:** Continuous narration with natural pauses, clear technical pronunciation, and target pace of ~125–140 WPM (`0.95` speed on `af_heart`).
- **Mastering:** Avoid unnecessary application-level audio stitching, denoising, or aggressive filters. Normalize the complete narration once to approximately `-16 LUFS` with true peak at or below `-1 dBTP`.

## Review and production

Keep research, script, storyboard and platform copy in the content package. Use primary sources where possible and attach citations to claims. Align events and subtitles to actual imported/generated audio timestamps. Preserve the approved RITRIX voice preference and manual audio import fallback. Obtain script/storyboard approval before rendering, then perform one consolidated final review after automated checks and internal visual correction. The final review includes listening and platform-copy approval. Publishing remains manual.
