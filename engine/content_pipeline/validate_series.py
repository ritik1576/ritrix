#!/usr/bin/env python3
"""Small stdlib-only structural and record validator for series production."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sqlite3
from pathlib import Path
from typing import Any


STATUSES = ["Planned", "Researched", "Script Ready", "Approved", "In Production", "Ready to Publish", "Published"]


def load(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise SystemExit(f"Invalid JSON {path}: {error}") from error
    if not isinstance(value, dict):
        raise SystemExit(f"Expected a JSON object: {path}")
    return value


def fingerprint(episode: dict[str, Any]) -> str:
    canonical = {
        "title": re.sub(r"\W+", " ", episode["title"].lower()).strip(),
        "objectives": sorted(re.sub(r"\W+", " ", x.lower()).strip() for x in episode["learningObjectives"]),
        "concepts": sorted(re.sub(r"\W+", " ", x.lower()).strip() for x in episode["keyConcepts"]),
    }
    return hashlib.sha256(json.dumps(canonical, sort_keys=True).encode()).hexdigest()


def validate_curriculum(data: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    episodes = data.get("episodes")
    if not isinstance(episodes, list) or len(episodes) != data.get("episodeCount"):
        return ["episodes must be an array matching episodeCount"]
    numbers = [x.get("number") for x in episodes]
    if numbers != list(range(1, data["episodeCount"] + 1)):
        errors.append("episode numbers must be unique and ordered from 1 through episodeCount")
    for field in ("seriesId", "name", "season", "targetAudience", "format"):
        if not data.get(field): errors.append(f"missing curriculum field: {field}")
    ids: set[str] = set()
    fingerprints: set[str] = set()
    titles: set[str] = set()
    for index, episode in enumerate(episodes):
        for field in ("episodeId", "title", "learningObjectives", "prerequisites", "keyConcepts", "difficulty"):
            if not episode.get(field): errors.append(f"episode {index + 1} missing {field}")
        eid = episode.get("episodeId")
        title = re.sub(r"\W+", " ", str(episode.get("title", "")).lower()).strip()
        if eid in ids: errors.append(f"duplicate episodeId: {eid}")
        ids.add(eid)
        if title in titles: errors.append(f"repeated episode title/content: {episode.get('title')}")
        titles.add(title)
        if all(episode.get(k) for k in ("title", "learningObjectives", "keyConcepts")):
            fp = fingerprint(episode)
            if fp in fingerprints: errors.append(f"repeated episode content: {episode.get('episodeId')}")
            fingerprints.add(fp)
        expected_prev = episodes[index - 1]["episodeId"] if index else None
        expected_next = episodes[index + 1]["episodeId"] if index + 1 < len(episodes) else None
        if episode.get("previousEpisodeId") != expected_prev: errors.append(f"wrong previous link for {eid}")
        if episode.get("nextEpisodeId") != expected_next: errors.append(f"wrong next link for {eid}")
    return errors


def approval_errors(directory: Path, manifest: dict[str, Any]) -> list[str]:
    approval = manifest.get("approval", {})
    status = approval.get("status")
    errors = []
    if status not in {"pending", "approved", "rejected"}:
        errors.append("invalid approval status")
    if manifest.get("lifecycleStatus") in STATUSES[3:] and status != "approved":
        errors.append("production lifecycle requires script/storyboard approval")
    if status == "approved":
        hashes = approval.get("approvedFileHashes", {})
        for name in ("video_content.json", "storyboard.json"):
            path = directory / name
            if not path.is_file() or hashes.get(name) != hashlib.sha256(path.read_bytes()).hexdigest():
                errors.append(f"approved file missing or changed: {name}")
    return errors


def validate_episode_package(directory: Path, curriculum: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    required = ("content_package.json", "topic_request.json", "video_content.json", "storyboard.json", "platform_assets.json", "reel_config.json", "review.md", "assets/reel_cover.svg")
    for name in required:
        if not (directory / name).is_file(): errors.append(f"missing required episode asset: {name}")
    if errors: return errors
    manifest = load(directory / "content_package.json")
    video = load(directory / "video_content.json")
    storyboard = load(directory / "storyboard.json")
    assets = load(directory / "platform_assets.json")
    episode = curriculum["episodes"][0]
    request = load(directory / "topic_request.json")
    if request.get("episodeId") != episode["episodeId"]: errors.append("topic request episodeId does not match Episode 01 record")
    errors.extend(approval_errors(directory, manifest))
    if not video.get("scenes"): errors.append("video script has no scenes")
    if not storyboard.get("scenes"): errors.append("storyboard has no scenes")
    visual_templates = [scene.get("visualTemplate") for scene in storyboard.get("scenes", [])]
    if len(visual_templates) != len(set(visual_templates)):
        errors.append("storyboard scenes must use distinct visual templates")
    for index, scene in enumerate(storyboard.get("scenes", []), 1):
        composition = scene.get("composition") or {}
        for field in ("purpose", "layout", "previewSubheading", "timingSource"):
            if not composition.get(field): errors.append(f"storyboard scene {index} missing composition.{field}")
    instagram = assets.get("instagram_reels", {})
    linkedin_assets = assets.get("linkedin", {})
    linkedin = linkedin_assets.get("formats", {})
    selected_linkedin = set(linkedin_assets.get("productionSelection", {}).get("selectedFormats", linkedin))
    for name in ("caption", "hashtags", "nextEpisodeTeaser", "coverImage"):
        if not instagram.get(name): errors.append(f"Instagram package missing {name}")
    for name in ("text_post", "whiteboard_infographic", "pdf_carousel", "technical_video"):
        if name not in linkedin: errors.append(f"LinkedIn package missing {name}")
    cover_path = instagram.get("coverImage", {}).get("path")
    if cover_path and not (directory / cover_path).is_file(): errors.append(f"cover image path does not exist: {cover_path}")
    post = linkedin.get("text_post", {})
    for name in ("hook", "caption", "discussionPrompt", "hashtags", "body"):
        if not post.get(name): errors.append(f"LinkedIn text post missing {name}")
    if request.get("linkedinInsight") and request["linkedinInsight"] not in post.get("body", ""):
        errors.append("LinkedIn post is missing the supplied engineering insight")
    if "pdf_carousel" in selected_linkedin and len(linkedin.get("pdf_carousel", {}).get("slides", [])) < 3:
        errors.append("LinkedIn carousel needs at least three ordered slides")
    return errors


def validate_db(db_path: Path, series_id: str, expected_count: int, episode_id: str) -> list[str]:
    if not db_path.exists(): return [f"content database not found: {db_path}"]
    with sqlite3.connect(db_path) as db:
        row = db.execute("SELECT episode_count FROM content_series WHERE series_id=?", (series_id,)).fetchone()
        episodes = db.execute("SELECT episode_number,lifecycle_status,script_path,storyboard_path FROM series_episodes WHERE series_id=? ORDER BY episode_number", (series_id,)).fetchall()
    if row is None: return [f"series record not found: {series_id}"]
    errors: list[str] = []
    numbers = [x[0] for x in episodes]
    if len(episodes) != expected_count or row[0] != expected_count or numbers != list(range(1, expected_count + 1)):
        errors.append("database episode numbering/count does not match the curriculum")
    first = next((x for x in episodes if x[0] == 1), None)
    if first and first[1] == "Script Ready" and not (first[2] and first[3]): errors.append("Script Ready record is missing script/storyboard paths")
    with sqlite3.connect(db_path) as db:
        content = db.execute("SELECT platform,approval_status,current_version FROM content_items WHERE episode_id=?", (episode_id,)).fetchall()
        if not content: errors.append(f"no platform content records found for {episode_id}")
        if not {x[0] for x in content}.issuperset({"instagram_reels", "linkedin"}): errors.append("Episode 01 must have Instagram and LinkedIn content records")
        if any(x[2] < 1 for x in content): errors.append("content record has an invalid script/content version")
        if db.execute("PRAGMA integrity_check").fetchone()[0] != "ok": errors.append("content database integrity check failed")
    return errors


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--curriculum", type=Path, required=True)
    parser.add_argument("--episode-package", type=Path)
    parser.add_argument("--db", type=Path)
    args = parser.parse_args()
    curriculum = load(args.curriculum)
    errors = validate_curriculum(curriculum)
    if args.episode_package: errors.extend(validate_episode_package(args.episode_package, curriculum))
    if args.db: errors.extend(validate_db(args.db, curriculum.get("seriesId", ""), curriculum.get("episodeCount", 0), curriculum["episodes"][0]["episodeId"]))
    if errors:
        raise SystemExit("VALIDATION FAILED\n- " + "\n- ".join(errors))
    suffix = "; Episode 01 package assets valid" if args.episode_package else ""
    if args.db: suffix += "; persistent episode records valid"
    print(f"VALID: {curriculum['seriesId']} season {curriculum['season']}; {curriculum['episodeCount']} ordered episodes{suffix}")


if __name__ == "__main__":
    main()
