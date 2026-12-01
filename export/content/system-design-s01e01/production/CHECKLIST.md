# Episode 01 production checklist

- [x] Approved curriculum, script, cover, LinkedIn infographic and isometric components preserved.
- [x] Actual Episode 01 narration retained; no unrelated audio, new voice generation or time stretching.
- [x] Actual word timestamps, 28 subtitle cues and 17 phrase-controlled visual events integrated.
- [x] Complete object layers, measured text fitting, larger illustrations and clean scene handoffs rendered.
- [x] [Final MP4](final/system_design_s01e01_publishing.mp4): 1080 × 1920, 30 FPS, 55.134s.
- [x] 17 automated quality checks and 11 regression tests pass.
- [x] 147 decoded frames sampled; timeline contact sheets and known defects visually reviewed.
- [x] Final audio: −16.85 LUFS, −1.54 dBTP; source-to-export continuity checked.
- [x] Architecture, Part 02 teaser and creator branding retained in final hold.
- [ ] Final subjective listening approval.
- [ ] Manual publishing and published URL recording.

The current evidence and limitations are in [QUALITY_REPORT.md](final/QUALITY_REPORT.md). Earlier preview and audio reports are historical; use the final report and MP4 above.

Reproduce without regenerating narration:

```sh
FFMPEG_BINARY=/path/to/ffmpeg python3 engine/content_pipeline/produce_final.py \
  --package export/content/system-design-s01e01 \
  --protected-hashes export/content/system-design-s01e01/production/protected_inputs.json
```

Manual narration import and optional VoiceStudio generation remain documented in `engine/voice/README.md` and `engine/content_pipeline/README.md`. Do not regenerate the approved narration for this release.
