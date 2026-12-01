#!/usr/bin/env python3
"""Validate rendered episode exports using only the Python standard library."""
import argparse
import hashlib
import json
import re
import struct
from pathlib import Path
import xml.etree.ElementTree as ET


def check(condition, message):
    if not condition:
        raise SystemExit(f"FAIL: {message}")


def png_size(path):
    data = path.read_bytes()
    check(data[:8] == b"\x89PNG\r\n\x1a\n", f"not a PNG: {path}")
    return struct.unpack(">II", data[16:24])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", type=Path, default=Path("export/content/system-design-s01e01"))
    args = parser.parse_args()
    root = args.package.resolve()
    report = json.loads((root / "production/production_export_report.json").read_text())
    preview_manifest = json.loads((root / "production/visual_preview/preview_manifest.json").read_text())
    platform = json.loads((root / "platform_assets.json").read_text())
    storyboard = json.loads((root / "storyboard.json").read_text())
    video_content = json.loads((root / "video_content.json").read_text())
    selected = platform.get("linkedin", {}).get("productionSelection", {}).get("selectedFormats", [])
    export_specs = [
        ("assets/reel_cover.svg", "assets/reel_cover.png", (1080, 1920)),
        ("production/instagram_reel_cover.svg", "production/instagram_reel_cover.png", (1080, 1920)),
        ("production/linkedin/episode01_requirements_before_architecture.svg", "production/linkedin/episode01_requirements_before_architecture.png", (1080, 1350)),
    ]
    for svg_rel, png_rel, expected in export_specs:
        svg_path, png_path = root / svg_rel, root / png_rel
        svg = svg_path.read_text()
        check(re.search(rf"viewBox=[\"']0 0 {expected[0]} {expected[1]}[\"']", svg), f"SVG canvas mismatch: {svg_rel}")
        check("@font-face" in svg and "data:font/ttf;base64," in svg, f"font not embedded: {svg_rel}")
        check(not re.search(r"(?:href|src)=[\"']https?://", svg, re.I), f"external SVG dependency: {svg_rel}")
        check(png_size(png_path) == expected, f"PNG dimensions mismatch: {png_rel}")
    infographic_layout = json.loads((root / "production/linkedin/episode01_requirements_before_architecture_layout_report.json").read_text())
    for box in infographic_layout["textBounds"]:
        x, y, width, height = (box[k] for k in ("x", "y", "width", "height"))
        check(x >= 0 and y >= 0 and x + width <= 1080 and y + height <= 1350, f"infographic text outside canvas: {box['text']}")
    normalize = lambda value: " ".join(re.findall(r"[a-z0-9]+(?:['’][a-z]+)?", value.lower()))
    check(len(storyboard["scenes"]) == len(video_content["scenes"]), "storyboard and narration scene counts differ")
    for index, scene in enumerate(storyboard["scenes"]):
        narration = normalize(video_content["scenes"][index]["voiceover"])
        sequence = 0
        for event in scene["visualEvents"]:
            anchor = normalize(event["anchorPhrase"])
            check(anchor in narration, f"animation event does not map to approved narration: scene {index + 1}, {event['anchorPhrase']}")
            check(event.get("timingSource") == "imported_narration_phrase_timestamps", f"animation event is not configured for actual audio timing: scene {index + 1}")
            check(event.get("targetId") and event.get("motionCue"), f"animation event is missing its target or motion direction: scene {index + 1}")
            check(180 <= int(event.get("transitionDurationMs", 0)) <= 1200, f"animation transition duration is outside the documented range: scene {index + 1}")
            check("startSeconds" not in event and "endSeconds" not in event, f"hardcoded event timing found in scene {index + 1}")
            current = int(event.get("sequence", sequence + 1))
            check(current > sequence, f"animation event order is not increasing in scene {index + 1}")
            sequence = current
    cover = (root / "assets/reel_cover.svg").read_text()
    safe = re.search(r'<g id="profile-crop-safe" data-safe-y="(\d+)" data-safe-height="(\d+)">(.*?)</g>', cover, re.S)
    check(safe is not None, "cover crop-safe group missing")
    safe_y, safe_h = int(safe.group(1)), int(safe.group(2))
    check((safe_y, safe_h) == (420, 1080), "cover crop-safe region changed")
    for y in map(int, re.findall(r'<text[^>]* y="(\d+)"', safe.group(3))):
        check(safe_y <= y <= safe_y + safe_h, f"cover title/episode label outside profile crop-safe area at y={y}")
    contact = report["storyboardContactSheet"]
    contact_path = Path(contact["path"])
    if not contact_path.is_absolute():
        contact_path = root / contact_path
    check(png_size(contact_path) == (contact["width"], contact["height"]), "contact sheet dimensions mismatch")
    check(contact["sceneCount"] == 6, "contact sheet must show all six storyboard scenes")
    check(preview_manifest.get("priorSilentPreviewIsSuperseded") is True and preview_manifest.get("exactEventTimesAvailable") is False, "storyboard event plan status is missing or misleading")
    preview = report["silentVisualPreview"]
    preview_path = Path(preview["path"])
    if not preview_path.is_absolute():
        preview_path = root / preview_path
    check(preview_path.is_file(), "silent MP4 preview missing")
    check((preview["width"], preview["height"], round(preview["fps"])) == (1080, 1920, 30), "silent preview video format mismatch")
    check(abs(preview["durationSeconds"] - report["estimatedDurationSeconds"]) <= 0.1, "preview does not match estimated timeline")
    check(preview["audioTrackCount"] == 0 and "SILENT PREVIEW" in preview["label"] and "ESTIMATED TIMING" in preview["label"], "preview must be clearly labelled and silent")
    check(preview.get("status", "").startswith("superseded_static_preview"), "legacy silent preview status must be clear")
    check(len(preview.get("sampledFramePaths", [])) == 6, "six video validation frames were not extracted")
    for frame in preview["sampledFramePaths"]:
        frame_path=Path(frame)
        if not frame_path.is_absolute():
            frame_path=root/frame_path
        check(frame_path.is_file() and png_size(frame_path) == (540, 960), f"invalid sampled preview frame: {frame}")
    if "pdf_carousel" in selected:
        pdf = root / "production/linkedin/carousel.pdf"
        check(pdf.is_file() and pdf.read_bytes().startswith(b"%PDF-"), "selected LinkedIn carousel PDF is missing/invalid")
    print("PASS: embedded-font SVGs, crop safety, text bounds, PNG dimensions, six-scene contact sheet, and silent preview metadata.")
    print(f"PASS: prior silent preview metadata is {preview['width']}x{preview['height']} at {preview['fps']} fps for {preview['durationSeconds']:.3f}s; audio tracks: {preview['audioTrackCount']}.")
    package = json.loads((root / "content_package.json").read_text())
    quality_path = root / "production/final/production_quality_report.json"
    if quality_path.exists():
        quality = json.loads(quality_path.read_text())
        final_path = root / package["availableProductionAssets"]["finalReelMp4"]
        check(quality["automatedStatus"] == "pass", "final production quality gate did not pass")
        check(final_path.is_file() and hashlib.sha256(final_path.read_bytes()).hexdigest() == quality["sha256"], "final MP4 does not match validated hash")
        check(package["approval"]["status"] == "approved", "final Reel requires recorded approval")
        print("PASS: current final MP4 matches the passing production report; historical preview metadata is retained separately.")
    else:
        print("PENDING: final production quality report is not available; run the production gate after rendering.")


if __name__ == "__main__":
    main()
