# Episode 01 rendered execution validation

## Root cause

The earlier active composition rendered the six approved scene PNGs as static content. Phrase events from `animation_timeline.json` were available for decorative overlays, but event timestamps did not gate visibility of the scene artwork. That is why technology labels and later-scene elements were visible before their narration phrases even though aligned timestamps existed in the JSON. The failure was in event execution in the active renderer, not an outdated JSON file.

## Corrected execution path

`Storyboard JSON → aligned word timestamps → system-design-s01e01_scene_timing.json + animation_timeline.json → render_final_episode.swift + visual_preview/event_composition.json → per-frame target masks/reveals, camera transforms, subtitles, and event motion → silent H.264 MP4 → mux latest normalized narration → final MP4`

The renderer was compiled from the current Swift source and reads all three JSON inputs from the Episode 01 package on each run. For each frame it selects the timed scene, masks each target region until the aligned phrase event, progressively reveals it, and draws the corresponding movement/highlight. The final takeaway, series introduction, Part 02 teaser, and creator hold are separate event stages. The final output was newly muxed from the fresh visual render and current normalized voiceover; SHA-256 differs from the previous export.

## Actual render commands

Opening event test, rendered first:

```sh
FFMPEG_BINARY=/private/tmp/ffmpeg-npm/package/ffmpeg /private/tmp/render_episode01_final export/content/system-design-s01e01 --opening-test
```

Full visual render:

```sh
FFMPEG_BINARY=/private/tmp/ffmpeg-npm/package/ffmpeg /private/tmp/render_episode01_final export/content/system-design-s01e01
```

Final audio mux:

```sh
/private/tmp/ffmpeg-npm/package/ffmpeg -hide_banner -loglevel error -y \
  -i export/content/system-design-s01e01/production/audio_sync/episode01_visual_timed.mp4 \
  -i export/content/system-design-s01e01/production/audio_sync/voiceover_normalized.wav \
  -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 192k -t 55.113 \
  -movflags +faststart export/content/system-design-s01e01/production/final/system_design_s01e01_final_event_driven.mp4
```

## Visual acceptance checks

- Opening test was rendered before the complete video. Frame zero contains the scene title and paper only; none of Redis, Microservices, Database, or “Not yet” is visible.
- The final encoded frame pairs were extracted at 30 fps immediately before and after every phrase event (17 events; 34 frames), plus frame zero and the final branding hold. They are listed in `../audio_sync/final_render_report.json` and assembled in `timestamped_event_contact_sheet.png`.
- Opening phrase samples: Redis at 5.083s, Microservices at 6.169s, Database at 7.517s, and “Not yet” at 8.892s. The three food-delivery journey actions reveal at 13.145s (place order), 14.209s (confirmation), and 15.957s (delivery tracking).
- The end sequence reveals the takeaway at 41.143s, series identity at 44.122s, and Part 02 teaser at 47.562s; the architecture remains visible through the final creator-brand hold.
- Dedicated two-line subtitle safe band remains at the lower edge. The left client platforms were shifted inward by the scene camera rules after the first full-frame review. The final encoded frames and contact sheet show the platforms and other architecture inside the canvas.

## Export and audio checks

- Final MP4: 1080 × 1920, H.264 High / yuv420p, 30 fps, AAC mono 24 kHz, 55.13 seconds.
- SHA-256: `88de74955ea9032f1b65875032f1cfc8f0de1d2dc8197ac7cdb65a3db685181c`
- Previous `system_design_s01e01_final.mp4` SHA-256: `9cbd3e99e56a4aa029d2cb1d7ca3ca7861618a8f63bd1e1dcfee54752a2b70e4`
- Final audio was decoded from the delivered MP4 and compared with `voiceover_normalized.wav`: 10 ms RMS-envelope correlation **0.999997**; duration delta **+0.023 s**; no clipped PCM samples; no new audible gaps in AAC decode.
- The source narration retains two existing 300 ms digital-silence joins at **17.036–17.336 s** and **37.533–37.833 s**. They are present in the normalized source from the existing three-part VoiceStudio generation; rendering/muxing did not add, stretch, or move them. Their source-edge peaks are below −58 dBFS. No other discontinuity was indicated by the source-to-final envelope comparison.
- The original approved narration, script, curriculum, design system, cover, LinkedIn infographic, and previous MP4 remain untouched.
