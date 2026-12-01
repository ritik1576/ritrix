#!/usr/bin/env python3
"""Build a source-linked, approval-gated multi-platform content package."""

from __future__ import annotations

import argparse
import json
import re
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
PIPELINE = Path(__file__).resolve().parent


def load_json(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise SystemExit(f"Cannot load {path}: {error}") from error
    if not isinstance(value, dict):
        raise SystemExit(f"Expected a JSON object in {path}")
    return value


def tokens(text: str) -> list[str]:
    return re.findall(r"[A-Za-z0-9]+(?:['’][A-Za-z]+)?", text)


def normalized_tokens(text: str) -> str:
    return " ".join(token.lower() for token in tokens(text))


def slugify(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def validate(request: dict[str, Any], research: dict[str, Any], registry: dict[str, Any]) -> None:
    required = ("topic", "category", "targetAudience", "difficulty", "platforms", "hook", "takeaway", "callToAction")
    missing = [key for key in required if not request.get(key)]
    if missing:
        raise SystemExit("Topic request missing: " + ", ".join(missing))
    if request["difficulty"] not in {"beginner", "intermediate", "advanced"}:
        raise SystemExit("difficulty must be beginner, intermediate, or advanced")
    allowed_platforms = {"linkedin", "instagram_reels", "youtube_shorts"}
    if not isinstance(request["platforms"], list) or not request["platforms"]:
        raise SystemExit("platforms must be a non-empty array")
    unknown = set(request["platforms"]) - allowed_platforms
    if unknown:
        raise SystemExit("Unsupported platform(s): " + ", ".join(sorted(unknown)))
    linkedin_mode = request.get("linkedinMode") or ("episode_linked" if request.get("episodeId") else "independent")
    if linkedin_mode not in {"episode_linked", "independent"}:
        raise SystemExit("linkedinMode must be episode_linked or independent")
    linkedin_category = request.get("linkedinCategory", "technical_education")
    if linkedin_category not in {"technical_education", "engineering_insights", "professional_experience", "build_in_public"}:
        raise SystemExit("Unsupported LinkedIn strategy category")
    if "linkedin" in request["platforms"] and linkedin_mode == "episode_linked" and not (request.get("seriesId") and request.get("episodeId")):
        raise SystemExit("An episode-linked LinkedIn post requires both seriesId and episodeId")
    if "linkedin" in request["platforms"] and linkedin_category in {"professional_experience", "build_in_public"}:
        evidence = request.get("experienceEvidence") or {}
        if evidence.get("userProvided") is not True or len(evidence.get("details", "").strip()) < 10:
            raise SystemExit("Professional experience and build-in-public content require details explicitly supplied by the user")
    if request["topic"].strip().lower() != str(research.get("topic", "")).strip().lower():
        raise SystemExit("Request and research topic names must match")
    sources = research.get("sources") or []
    claims = research.get("claims") or []
    if not sources or not claims:
        raise SystemExit("Research needs at least one source and one supported claim")
    source_ids = {source.get("id") for source in sources}
    if None in source_ids or len(source_ids) != len(sources):
        raise SystemExit("Research source IDs must be present and unique")
    claim_ids: set[str] = set()
    for claim in claims:
        cid = claim.get("id")
        if not cid or cid in claim_ids:
            raise SystemExit("Research claim IDs must be present and unique")
        claim_ids.add(cid)
        if not claim.get("verifiedFact") or not claim.get("plainLanguage") or not claim.get("narration"):
            raise SystemExit(f"Claim {cid} needs a verified fact, plain-language note, and narration")
        if not claim.get("sourceIds") or set(claim["sourceIds"]) - source_ids:
            raise SystemExit(f"Claim {cid} needs valid supporting source IDs")
        for tag in claim.get("visualTags", []):
            if tag not in registry["selectionRules"]["byTag"]:
                raise SystemExit(f"Claim {cid} uses unregistered visual tag: {tag}")
        for event in claim.get("visualEvents", []):
            if event.get("action") not in registry["selectionRules"]["allowedActions"]:
                raise SystemExit(f"Claim {cid} requests an unsupported motion action")
            if not event.get("anchorPhrase") or not event.get("target") or normalized_tokens(event["anchorPhrase"]) not in normalized_tokens(claim["narration"]):
                raise SystemExit(f"Claim {cid} has a visual event anchor absent from its narration")
    for field, spoken_line in (("hookVisualEvent", request["hook"]), ("takeawayVisualEvent", request["takeaway"])):
        event = request.get(field)
        if event:
            if event.get("action") not in registry["selectionRules"]["allowedActions"]:
                raise SystemExit(f"{field} requests an unsupported motion action")
            if not event.get("anchorPhrase") or normalized_tokens(event["anchorPhrase"]) not in normalized_tokens(spoken_line):
                raise SystemExit(f"{field}.anchorPhrase must occur in its associated spoken line")
    if any(not str(source.get("url", "")).startswith("https://") for source in sources):
        raise SystemExit("Research source URLs must use HTTPS")


def select_components(tags: list[str], registry: dict[str, Any]) -> list[str]:
    rules = registry["selectionRules"]
    chosen = list(rules["always"])
    for tag in tags:
        if tag not in rules["byTag"]:
            raise SystemExit(f"No reusable component selection rule for visual tag: {tag}")
        chosen.extend(rules["byTag"][tag])
    known = set(registry["components"])
    if not set(chosen) <= known:
        raise SystemExit("Component registry selected an unknown motion component")
    return list(dict.fromkeys(chosen))


def choose_template(tags: set[str]) -> str:
    if tags & {"referral", "authority", "nameserver"}:
        return "hierarchical_referral_flow"
    if "cache" in tags:
        return "resolver_cache_check"
    if "client" in tags and "resolver" in tags:
        return "client_to_resolver"
    if "response" in tags:
        return "answer_return"
    return "whiteboard_concept_reveal"


def relevant_hashtags(request: dict[str, Any]) -> list[str]:
    configured = request.get("hashtags")
    if configured:
        return list(dict.fromkeys(
            tag if str(tag).startswith("#") else "#" + re.sub(r"[^A-Za-z0-9]", "", str(tag))
            for tag in configured
        ))
    stop_words = {"how", "what", "why", "when", "where", "works", "working", "explained", "the", "and", "for", "with", "from", "into", "through"}
    def tag_case(word: str) -> str:
        return word if word.isupper() else word.title()

    topic_tags = ["#" + re.sub(r"[^A-Za-z0-9]", "", tag_case(word)) for word in tokens(request["topic"]) if len(word) > 2 and word.lower() not in stop_words]
    category_tags = ["#" + re.sub(r"[^A-Za-z0-9]", "", tag_case(word)) for word in tokens(request["category"]) if len(word) > 2 and word.lower() not in stop_words]
    audience_tags = ["#SoftwareEngineering"] if "software" in request["targetAudience"].lower() else []
    return list(dict.fromkeys((topic_tags[:3] + category_tags[:2] + audience_tags + ["#Engineering", "#Technology"])))[:8]


def make_content(request: dict[str, Any], research: dict[str, Any], registry: dict[str, Any], target_wpm: float) -> tuple[dict[str, Any], dict[str, Any]]:
    by_id = {claim["id"]: claim for claim in research["claims"]}
    order = request.get("claimOrder") or list(by_id)
    if len(order) != len(by_id) or set(order) != set(by_id):
        raise SystemExit("claimOrder must name each claim exactly once")
    claims = [by_id[cid] for cid in order]
    hook_sources = claims[0]["sourceIds"]
    items = [{
        "scene": "Opening hook",
        "heading": request.get("hookHeading", "Start with the problem"),
        "annotation": request.get("hookAnnotation", request["hook"]),
        "voiceover": request["hook"],
        "claim_ids": [],
        "source_ids": hook_sources,
        "key_terms": list(dict.fromkeys([request["topic"], *(claims[0].get("keyTerms", [])[:2])])),
        "visual_tags": list(dict.fromkeys([*claims[0]["visualTags"], "heading", "key_term"])),
        "visual_events": [request.get("hookVisualEvent") or {
            "action": "reveal", "anchorPhrase": " ".join(tokens(request["hook"])[:5]), "target": claims[0]["concept"]
        }]
    }]
    for claim in claims:
        items.append({
            "scene": claim["concept"],
            "heading": claim.get("heading", claim["concept"]),
            "annotation": claim["plainLanguage"],
            "voiceover": claim["narration"],
            "claim_ids": [claim["id"]],
            "source_ids": claim["sourceIds"],
            "key_terms": claim.get("keyTerms", []),
            "visual_tags": claim["visualTags"],
            "visual_events": claim["visualEvents"]
        })
    all_sources = sorted({source_id for claim in claims for source_id in claim["sourceIds"]})
    items.append({
        "scene": "The takeaway",
        "heading": request.get("takeawayHeading", "The key takeaway"),
        "annotation": request["takeaway"],
        "voiceover": request["takeaway"] + " " + request["callToAction"],
        "claim_ids": order,
        "source_ids": all_sources,
        "key_terms": list(dict.fromkeys([term for claim in claims for term in claim.get("keyTerms", [])]))[:5],
        "visual_tags": list(dict.fromkeys([tag for claim in claims for tag in claim["visualTags"]] + ["heading", "key_term"])),
        "visual_events": [request.get("takeawayVisualEvent") or {
            "action": "highlight", "anchorPhrase": " ".join(tokens(request["takeaway"])[:5]), "target": "Key takeaway"
        }]
    })

    video_scenes = []
    board_scenes = []
    cursor = 0.0
    for index, item in enumerate(items):
        # Estimate only; imported audio and word alignment replace this timeline.
        duration = max(1.5, len(tokens(item["voiceover"])) * 60.0 / target_wpm)
        end = cursor + duration
        video_scenes.append({
            "start": round(cursor, 3), "end": round(end, 3),
            "scene": item["scene"], "heading": item["heading"], "annotation": item["annotation"],
            "camera": "Use a safe frame with existing objects, labels, and paths fully visible.",
            "voiceover": item["voiceover"], "subtitle": item["voiceover"],
            "claim_ids": item["claim_ids"], "source_ids": item["source_ids"],
            "key_terms": item["key_terms"]
        })
        ids = select_components(item["visual_tags"], registry)
        board_scenes.append({
            "sceneIndex": index, "scene": item["scene"], "heading": item["heading"],
            "annotation": item["annotation"], "visualTemplate": choose_template(set(item["visual_tags"])),
            "visualTags": item["visual_tags"], "componentIds": ids,
            "components": [{"id": cid, **registry["components"][cid]} for cid in ids],
            "visualEvents": item["visual_events"], "sourceIds": item["source_ids"]
        })
        cursor = end
    video = {
        "slug": request.get("slug") or slugify(request["topic"]),
        "title": request["topic"], "format": "vertical educational short-form video",
        "duration_seconds": round(cursor, 3), "frame_rate": 30, "resolution": "1080x1920",
        "duration_is_estimate": True,
        "duration_note": "Estimate only. Measured imported narration replaces this duration and the estimated scene boundaries.",
        "scenes": video_scenes
    }
    storyboard = {
        "visualSystem": "engineering_whiteboard", "rendererIndependent": True,
        "renderer": "Resolve component IDs through the existing motion library and selected renderer adapter.",
        "scenes": board_scenes
    }
    return video, storyboard


def make_platform_assets(request: dict[str, Any], research: dict[str, Any], storyboard: dict[str, Any]) -> dict[str, Any]:
    claims = research["claims"]
    source_links = [{"title": source["title"], "url": source["url"]} for source in research["sources"]]
    tags = relevant_hashtags(request)
    discussion_prompt = request.get("discussionPrompt") or f"What trade-offs have you encountered with {request['topic']}?"
    assets: dict[str, Any] = {"topic": request["topic"]}
    if "linkedin" in request["platforms"]:
        linkedin_mode = request.get("linkedinMode") or ("episode_linked" if request.get("episodeId") else "independent")
        post = (
            request["hook"] + "\n\nHere's the flow:\n" +
            "\n".join(f"• {claim['plainLanguage']}" for claim in claims) +
            "\n\n" + request["takeaway"] +
            ("\n\nPractical insight: " + request["linkedinInsight"] if request.get("linkedinInsight") else "") +
            "\n\n" + request["callToAction"] +
            "\n\n" + " ".join(tags[:4])
        )
        slides = [{
            "slide": 1, "title": request["topic"], "body": request["hook"],
            "componentIds": storyboard["scenes"][0]["componentIds"]
        }]
        for index, claim in enumerate(claims, start=2):
            scene = next(s for s in storyboard["scenes"] if s["scene"] == claim["concept"])
            slides.append({
                "slide": index, "title": claim.get("heading", claim["concept"]),
                "body": claim["plainLanguage"], "componentIds": scene["componentIds"],
                "sourceIds": claim["sourceIds"]
            })
        slides.append({
            "slide": len(slides) + 1, "title": "The takeaway",
            "body": request["takeaway"], "componentIds": storyboard["scenes"][-1]["componentIds"]
        })
        assets["linkedin"] = {
            "contentStrategy": request.get("linkedinCategory", "technical_education"),
            "postMode": linkedin_mode,
            "seriesId": request.get("seriesId") if linkedin_mode == "episode_linked" else None,
            "episodeId": request.get("episodeId") if linkedin_mode == "episode_linked" else None,
            "formats": {
                "text_post": {"hook": request["hook"], "caption": post, "body": post, "discussionPrompt": discussion_prompt, "hashtags": tags[:5], "sourceLinks": source_links},
                "whiteboard_infographic": {"title": request["topic"], "hook": request["hook"], "caption": request["takeaway"], "discussionPrompt": discussion_prompt, "hashtags": tags[:5], "keyPoints": [c["plainLanguage"] for c in claims], "componentIds": sorted({cid for s in storyboard["scenes"] for cid in s["componentIds"]})},
                "pdf_carousel": {"hook": request["hook"], "caption": request["takeaway"], "discussionPrompt": discussion_prompt, "hashtags": tags[:5], "slides": slides, "sourceLinks": source_links},
                "technical_video": {"scriptRef": "video_content.json", "storyboardRef": "storyboard.json", "hook": request["hook"], "caption": request["hook"] + " " + request["takeaway"], "discussionPrompt": discussion_prompt, "hashtags": tags[:5]}
            }
        }
    if "instagram_reels" in request["platforms"]:
        assets["instagram_reels"] = {
            "seriesId": request.get("seriesId") or "technical-education",
            "episodeId": request.get("episodeId"),
            "sequenceMode": "structured_series",
            "episodeTitle": request["topic"],
            "hook": request["hook"],
            "caption": request["hook"] + " " + request["takeaway"],
            "description": f"A step-by-step explanation of {request['topic']}.",
            "hashtags": tags,
            "nextEpisodeTeaser": request.get("nextEpisodeTeaser", "Follow the next episode in this series."),
            "coverImage": {
                "path": "assets/reel_cover.svg",
                "title": request.get("coverTitle", request["topic"]),
                "seriesLabel": request.get("seriesLabel", ""),
                "episodeLabel": request.get("episodeLabel", ""),
                "visualSystem": "engineering_whiteboard",
                "dimensions": "1080x1920"
            }
        }
    if "youtube_shorts" in request["platforms"]:
        assets["youtube_shorts"] = {
            "title": (request["topic"] + " | explained")[:70],
            "description": request["hook"] + "\n\n" + request["takeaway"] + "\n\n" + " ".join(tags[:3]),
            "hashtags": tags[:3]
        }
    return assets


def write_json(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n")


def make_review(request: dict[str, Any], research: dict[str, Any], video: dict[str, Any], board: dict[str, Any], assets: dict[str, Any]) -> str:
    source_map = {source["id"]: source for source in research["sources"]}
    lines = [
        f"# Review: {request['topic']}", "",
        "**APPROVAL REQUIRED — script and storyboard are pending human review.**", "",
        f"- Category: {request['category']}",
        f"- Audience: {request['targetAudience']}",
        f"- Difficulty: {request['difficulty']}",
        f"- Platforms: {', '.join(request['platforms'])}",
        f"- Estimated duration: {video['duration_seconds']:.1f}s; imported audio determines actual duration.",
        "", "## Research claims", ""
    ]
    for claim in research["claims"]:
        refs = ", ".join(f"[{source_map[sid]['title']}]({source_map[sid]['url']})" for sid in claim["sourceIds"])
        lines.append(f"- **{claim['concept']}** — {claim['verifiedFact']} Sources: {refs}")
    lines.extend(["", "## Narration script", ""])
    for index, scene in enumerate(video["scenes"], 1):
        lines.extend([f"### {index}. {scene['heading']}", "", scene["voiceover"], ""])
    lines.extend(["## Storyboard and existing components", ""])
    for scene in board["scenes"]:
        lines.append(f"- **{scene['scene']}** ({scene['visualTemplate']}): {', '.join(scene['componentIds'])}")
        for event in scene["visualEvents"]:
            lines.append(f"  - {event['action']} at “{event['anchorPhrase']}” → {event['target']}")
    if "linkedin" in assets:
        lines.extend(["", "## LinkedIn text post", "", assets["linkedin"]["formats"]["text_post"]["body"], "", "## LinkedIn carousel", ""])
        for slide in assets["linkedin"]["formats"]["pdf_carousel"]["slides"]:
            lines.append(f"{slide['slide']}. **{slide['title']}** — {slide['body']}")
    for key in ("instagram_reels", "youtube_shorts"):
        if key in assets:
            lines.extend(["", f"## {key.replace('_', ' ').title()}", "", json.dumps(assets[key], ensure_ascii=False, indent=2)])
    lines.extend(["", "## Approval", "", "Review script and storyboard, then record approval with:", "", f"    python3 engine/content_pipeline/manage_content.py approve --package export/content/{request['slug']} --approver \"Your Name\" --approve-script --approve-storyboard", ""])
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--request", type=Path, required=True)
    parser.add_argument("--research", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    request = load_json(args.request)
    research = load_json(args.research)
    registry = load_json(PIPELINE / "components.json")
    voice_rules = load_json(ROOT / "engine/voice/narration_guidelines.json")
    validate(request, research, registry)
    wpm = (voice_rules["targetWordsPerMinute"]["minimum"] + voice_rules["targetWordsPerMinute"]["maximum"]) / 2
    video, board = make_content(request, research, registry, wpm)
    assets = make_platform_assets(request, research, board)
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    request = dict(request, slug=request.get("slug") or slugify(request["topic"]))
    write_json(output / "topic_request.json", request)
    write_json(output / "research.json", research)
    write_json(output / "video_content.json", video)
    write_json(output / "storyboard.json", board)
    write_json(output / "platform_assets.json", assets)
    reel_config = {
        "seriesId": request.get("seriesId"), "episodeId": request.get("episodeId"),
        "resolution": "1080x1920", "frameRate": 30,
        "visualSystem": "engineering_whiteboard", "typography": "Excalifont",
        "renderer": "existing renderer adapter",
        "audioInput": {"mode": "provider_generated_or_manual_import", "provider": voice_rules["provider"], "voiceIdentity": voice_rules["voiceIdentity"], "apiCallEnabled": True},
        "approvalRequiredBeforeRender": True, "actualDurationSeconds": None,
        "estimatedDurationSeconds": video["duration_seconds"],
        "subtitleSource": "actual imported narration timestamps", "backgroundMusic": False
    }
    write_json(output / "reel_config.json", reel_config)
    (output / "review.md").write_text(make_review(request, research, video, board, assets))
    manifest = {
        "schemaVersion": 1,
        "packageId": request["slug"],
        "seriesId": request.get("seriesId"),
        "episodeId": request.get("episodeId"),
        "lifecycleStatus": "Script Ready" if request.get("episodeId") else None,
        "topic": request["topic"],
        "category": request["category"],
        "targetAudience": request["targetAudience"],
        "difficulty": request["difficulty"],
        "platforms": request["platforms"],
        "generatedAt": datetime.now(timezone.utc).isoformat(),
        "estimatedVideoDurationSeconds": video["duration_seconds"],
        "actualVideoDurationSeconds": None,
        "files": {
            "topicRequest": "topic_request.json", "research": "research.json",
            "videoContent": "video_content.json", "storyboard": "storyboard.json",
            "platformAssets": "platform_assets.json", "reelConfig": "reel_config.json", "review": "review.md"
        },
        "approval": {
            "status": "pending", "requiredScopes": ["script", "storyboard"],
            "approvedBy": None, "approvedAt": None, "approvedFileHashes": {}
        }
    }
    write_json(output / "content_package.json", manifest)
    print(f"Draft package: {output}")
    print(f"Human approval: pending; estimated narration {video['duration_seconds']:.1f}s")


if __name__ == "__main__":
    main()
