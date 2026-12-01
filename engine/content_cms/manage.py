#!/usr/bin/env python3
"""Local, manual-first content ledger for LinkedIn, Instagram, and Shorts."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[2]
DEFAULT_DB = Path(__file__).resolve().parent / "content.sqlite3"
TARGET_MIX = {
    "technical_education": 0.40,
    "engineering_insights": 0.30,
    "professional_experience": 0.20,
    "build_in_public": 0.10
}


def now() -> str:
    return datetime.now(timezone.utc).isoformat()


def read_json(path: Path) -> Any:
    return json.loads(path.read_text())


def connect(db_path: Path) -> sqlite3.Connection:
    db_path.parent.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(db_path)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")
    return connection


def initialize(connection: sqlite3.Connection) -> None:
    schema = Path(__file__).with_name("schema.sql").read_text()
    connection.executescript(schema)
    connection.commit()


def write_version(connection: sqlite3.Connection, content_id: str, version: int, content: dict[str, Any], summary: str, author: str) -> None:
    connection.execute(
        "INSERT INTO content_versions(content_id, version_number, content_json, change_summary, created_by, created_at) VALUES (?, ?, ?, ?, ?, ?)",
        (content_id, version, json.dumps(content, ensure_ascii=False), summary, author, now())
    )


def add_asset(connection: sqlite3.Connection, content_id: str, version: int, path: Path, asset_type: str) -> None:
    data = path.read_bytes()
    connection.execute(
        "INSERT INTO generated_assets(content_id, version_number, asset_type, file_path, sha256, metadata_json, created_at) VALUES (?, ?, ?, ?, ?, '{}', ?)",
        (content_id, version, asset_type, str(path), hashlib.sha256(data).hexdigest(), now())
    )


def import_package(connection: sqlite3.Connection, directory: Path, created_by: str) -> list[str]:
    manifest = read_json(directory / "content_package.json")
    request = read_json(directory / manifest["files"]["topicRequest"])
    research = read_json(directory / manifest["files"]["research"])
    assets = read_json(directory / manifest["files"]["platformAssets"])
    topic_id = manifest["packageId"]
    linked_assets = assets.get("linkedin", {})
    episode_id = linked_assets.get("episodeId")
    if episode_id:
        exists = connection.execute("SELECT 1 FROM series_episodes WHERE episode_id=? AND series_id=?", (episode_id, linked_assets.get("seriesId"))).fetchone()
        if not exists:
            raise SystemExit(f"Register the curriculum before importing its episode package: {episode_id}")
        imported = connection.execute("SELECT 1 FROM content_items WHERE episode_id=? LIMIT 1", (episode_id,)).fetchone()
        if imported:
            raise SystemExit(f"Episode content is already registered; revise its existing versions instead: {episode_id}")
    connection.execute(
        """INSERT OR IGNORE INTO knowledge_topics
        (knowledge_topic_id, topic, category, target_audience, difficulty, research_json, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?)""",
        (topic_id, manifest["topic"], manifest["category"], manifest["targetAudience"],
         manifest["difficulty"], json.dumps(research, ensure_ascii=False), now())
    )
    created: list[str] = []
    rows: list[tuple[str, str, str, str | None, str | None, dict[str, Any], dict[str, Any] | None]] = []
    linked = assets.get("linkedin")
    if linked:
        for format_name, body in linked["formats"].items():
            rows.append((
                "linkedin", format_name, linked["contentStrategy"], linked.get("seriesId"),
                linked.get("episodeId"), body, request.get("experienceEvidence")
            ))
    if "instagram_reels" in assets:
        body = assets["instagram_reels"]
        rows.append(("instagram_reels", "reel", "educational_series", body.get("seriesId"), body.get("episodeId"), body, None))
    if "youtube_shorts" in assets:
        rows.append(("youtube_shorts", "short", "short_form_education", None, None, assets["youtube_shorts"], None))

    timestamp = now()
    for platform, content_format, strategy, series_id, episode_id, content, evidence in rows:
        content_id = f"{topic_id}-{platform.replace('_', '-')}-{content_format.replace('_', '-')}"
        title = content.get("title") or content.get("hook") or manifest["topic"]
        mode = linked.get("postMode", "independent") if platform == "linkedin" else ("series_episode" if platform == "instagram_reels" else "independent")
        evidence_json = json.dumps(evidence, ensure_ascii=False) if evidence else None
        cursor = connection.execute(
            """INSERT OR IGNORE INTO content_items
            (content_id, package_id, knowledge_topic_id, platform, content_format, strategy_category,
             post_mode, series_id, episode_id, title, content_json, experience_evidence_json,
             workflow_status, approval_status, current_version, publishing_status, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'draft', 'pending', 1, 'not_scheduled', ?, ?)""",
            (content_id, topic_id, topic_id, platform, content_format, strategy, mode, series_id,
             episode_id, title, json.dumps(content, ensure_ascii=False), evidence_json, timestamp, timestamp)
        )
        if cursor.rowcount == 0:
            continue
        write_version(connection, content_id, 1, content, "Imported generated draft", created_by)
        platform_asset_path = directory / manifest["files"]["platformAssets"]
        add_asset(connection, content_id, 1, platform_asset_path, "structured_platform_source")
        created.append(content_id)
    connection.commit()
    return created


EPISODE_LIFECYCLE = ["Planned", "Researched", "Script Ready", "Approved", "In Production", "Ready to Publish", "Published"]


def import_curriculum(connection: sqlite3.Connection, curriculum_path: Path) -> int:
    data = read_json(curriculum_path)
    if connection.execute("SELECT 1 FROM content_series WHERE series_id=?", (data.get("seriesId"),)).fetchone():
        raise SystemExit(f"Series already registered; edit its curriculum instead of importing a duplicate: {data.get('seriesId')}")
    episodes = data.get("episodes") or []
    if len(episodes) != data.get("episodeCount") or [x.get("number") for x in episodes] != list(range(1, len(episodes) + 1)):
        raise SystemExit("Curriculum must contain exactly episodeCount records numbered 1..N in order")
    titles: set[str] = set()
    fps: set[str] = set()
    normalize = lambda text: re.sub(r"\W+", " ", text.lower()).strip()
    for episode in episodes:
        normalized_title = normalize(episode["title"])
        fp_data = {"title": normalized_title, "objectives": sorted(normalize(x) for x in episode["learningObjectives"]), "concepts": sorted(normalize(x) for x in episode["keyConcepts"])}
        fp = hashlib.sha256(json.dumps(fp_data, sort_keys=True).encode()).hexdigest()
        if normalized_title in titles or fp in fps:
            raise SystemExit(f"Repeated episode content: {episode['episodeId']}")
        titles.add(normalized_title); fps.add(fp)
    timestamp = now()
    connection.execute(
        "INSERT INTO content_series(series_id,name,season,target_audience,episode_count,format,curriculum_path,created_at) VALUES(?,?,?,?,?,?,?,?)",
        (data["seriesId"], data["name"], data["season"], data["targetAudience"], data["episodeCount"], data["format"], str(curriculum_path.resolve()), timestamp)
    )
    for episode in episodes:
        fp_data = {"title": normalize(episode["title"]), "objectives": sorted(normalize(x) for x in episode["learningObjectives"]), "concepts": sorted(normalize(x) for x in episode["keyConcepts"])}
        fp = hashlib.sha256(json.dumps(fp_data, sort_keys=True).encode()).hexdigest()
        connection.execute(
            """INSERT INTO series_episodes(episode_id,series_id,episode_number,title,content_fingerprint,
               learning_objectives_json,prerequisites_json,key_concepts_json,difficulty,previous_episode_id,
               next_episode_id,lifecycle_status,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,'Planned',?,?)""",
            (episode["episodeId"], data["seriesId"], episode["number"], episode["title"], fp,
             json.dumps(episode["learningObjectives"], ensure_ascii=False), json.dumps(episode["prerequisites"], ensure_ascii=False),
             json.dumps(episode["keyConcepts"], ensure_ascii=False), episode["difficulty"], episode["previousEpisodeId"],
             episode["nextEpisodeId"], timestamp, timestamp)
        )
    connection.commit()
    return len(episodes)


def set_episode_status(connection: sqlite3.Connection, episode_id: str, status: str, script_path: str | None, storyboard_path: str | None, approval_package: Path | None = None) -> None:
    row = connection.execute("SELECT lifecycle_status FROM series_episodes WHERE episode_id=?", (episode_id,)).fetchone()
    if row is None: raise SystemExit(f"Unknown series episode: {episode_id}")
    current = row["lifecycle_status"]
    if status not in EPISODE_LIFECYCLE: raise SystemExit(f"Unknown lifecycle status: {status}")
    if EPISODE_LIFECYCLE.index(status) not in {EPISODE_LIFECYCLE.index(current), EPISODE_LIFECYCLE.index(current) + 1}:
        raise SystemExit(f"Invalid lifecycle transition: {current} → {status}")
    if status == "Script Ready" and not (script_path and storyboard_path):
        raise SystemExit("Script Ready requires both script and storyboard paths")
    if status == "Approved":
        if approval_package is None: raise SystemExit("Approved requires --approval-package and hash-verified script/storyboard approval")
        import sys
        pipeline_dir = str(ROOT / "engine/content_pipeline")
        if pipeline_dir not in sys.path: sys.path.insert(0, pipeline_dir)
        from manage_content import require_approved
        require_approved(approval_package.resolve())
    connection.execute("UPDATE series_episodes SET lifecycle_status=?,script_path=COALESCE(?,script_path),storyboard_path=COALESCE(?,storyboard_path),updated_at=? WHERE episode_id=?", (status, script_path, storyboard_path, now(), episode_id))
    connection.commit()


def fetch_content(connection: sqlite3.Connection, content_id: str) -> sqlite3.Row:
    row = connection.execute("SELECT * FROM content_items WHERE content_id = ?", (content_id,)).fetchone()
    if row is None:
        raise SystemExit(f"Unknown content ID: {content_id}")
    return row


def approve(connection: sqlite3.Connection, content_id: str, approver: str, notes: str | None) -> None:
    item = fetch_content(connection, content_id)
    evidence_text = item["experience_evidence_json"]
    if item["strategy_category"] in {"professional_experience", "build_in_public"}:
        evidence = json.loads(evidence_text) if evidence_text else {}
        if evidence.get("userProvided") is not True or len(str(evidence.get("details", "")).strip()) < 10:
            raise SystemExit("Approval blocked: this category requires actual experience details supplied by Ritik.")
    timestamp = now()
    connection.execute(
        "INSERT INTO content_approvals(content_id, version_number, approver, decision, notes, decided_at) VALUES (?, ?, ?, 'approved', ?, ?)",
        (content_id, item["current_version"], approver, notes, timestamp)
    )
    connection.execute(
        "UPDATE content_items SET workflow_status='approved', approval_status='approved', publishing_status='ready_manual', updated_at=? WHERE content_id=?",
        (timestamp, content_id)
    )
    connection.commit()


def reject(connection: sqlite3.Connection, content_id: str, approver: str, reason: str) -> None:
    item = fetch_content(connection, content_id)
    if item["workflow_status"] == "published":
        raise SystemExit("Published records cannot be rejected; create a correction or new content item.")
    timestamp = now()
    connection.execute(
        "INSERT INTO content_approvals(content_id, version_number, approver, decision, notes, decided_at) VALUES (?, ?, ?, 'rejected', ?, ?)",
        (content_id, item["current_version"], approver, reason, timestamp)
    )
    connection.execute(
        "UPDATE content_items SET workflow_status='rejected', approval_status='rejected', publishing_status='cancelled', scheduled_at=NULL, schedule_timezone=NULL, updated_at=? WHERE content_id=?",
        (timestamp, content_id)
    )
    connection.commit()


def add_version(connection: sqlite3.Connection, content_id: str, path: Path, summary: str, author: str) -> int:
    item = fetch_content(connection, content_id)
    if item["workflow_status"] == "published":
        raise SystemExit("Published records are immutable; create a new content item for a new post.")
    content = read_json(path)
    if item["strategy_category"] in {"professional_experience", "build_in_public"}:
        evidence = content.get("experienceEvidence") or {}
        if evidence.get("userProvided") is not True or len(str(evidence.get("details", "")).strip()) < 10:
            raise SystemExit("Experience content must carry user-supplied experienceEvidence.")
    version = int(item["current_version"]) + 1
    timestamp = now()
    connection.execute(
        "UPDATE content_items SET content_json=?, current_version=?, workflow_status='draft', approval_status='pending', publishing_status='not_scheduled', scheduled_at=NULL, schedule_timezone=NULL, updated_at=? WHERE content_id=?",
        (json.dumps(content, ensure_ascii=False), version, timestamp, content_id)
    )
    write_version(connection, content_id, version, content, summary, author)
    connection.commit()
    return version


def schedule(connection: sqlite3.Connection, content_id: str, when: str, timezone_name: str) -> None:
    item = fetch_content(connection, content_id)
    if item["approval_status"] != "approved" or item["workflow_status"] != "approved":
        raise SystemExit("Scheduling blocked: approve this exact content version first.")
    try:
        datetime.fromisoformat(when)
    except ValueError as error:
        raise SystemExit("Use an ISO date/time such as 2026-12-05T09:00:00") from error
    timestamp = now()
    connection.execute(
        "UPDATE content_items SET scheduled_at=?, schedule_timezone=?, workflow_status='scheduled', publishing_status='scheduled_manual', updated_at=? WHERE content_id=?",
        (when, timezone_name, timestamp, content_id)
    )
    connection.commit()


def record_publication(connection: sqlite3.Connection, content_id: str, url: str, published_at: str | None) -> None:
    item = fetch_content(connection, content_id)
    if item["approval_status"] != "approved" or item["workflow_status"] not in {"approved", "scheduled"}:
        raise SystemExit("Manual publication record requires an approved item.")
    if not url.startswith("https://"):
        raise SystemExit("published URL must be HTTPS")
    timestamp = published_at or now()
    connection.execute(
        "UPDATE content_items SET workflow_status='published', publishing_status='published_manual', published_at=?, published_url=?, updated_at=? WHERE content_id=?",
        (timestamp, url, now(), content_id)
    )
    connection.commit()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", type=Path, default=DEFAULT_DB, help="SQLite ledger path")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("init", help="Initialize the local content ledger")
    imp = sub.add_parser("import-package", help="Create draft platform records from a generated package")
    imp.add_argument("--package", type=Path, required=True)
    imp.add_argument("--created-by", default="content-pipeline")
    series = sub.add_parser("import-curriculum", help="Register a unique ordered series curriculum")
    series.add_argument("--curriculum", type=Path, required=True)
    status = sub.add_parser("episode-status", help="Advance one episode through the production lifecycle")
    status.add_argument("--episode-id", required=True)
    status.add_argument("--status", required=True, choices=EPISODE_LIFECYCLE)
    status.add_argument("--script-path")
    status.add_argument("--storyboard-path")
    status.add_argument("--approval-package", type=Path)
    approval = sub.add_parser("approve", help="Manually approve a platform/version")
    approval.add_argument("--content-id", required=True)
    approval.add_argument("--approver", required=True)
    approval.add_argument("--notes")
    rejected = sub.add_parser("reject", help="Reject a platform/version and cancel its manual schedule")
    rejected.add_argument("--content-id", required=True)
    rejected.add_argument("--approver", required=True)
    rejected.add_argument("--reason", required=True)
    version = sub.add_parser("new-version", help="Save a revision and return the item to draft")
    version.add_argument("--content-id", required=True)
    version.add_argument("--content-json", type=Path, required=True)
    version.add_argument("--summary", required=True)
    version.add_argument("--author", required=True)
    attach = sub.add_parser("attach-asset", help="Track a generated file and its hash")
    attach.add_argument("--content-id", required=True)
    attach.add_argument("--file", type=Path, required=True)
    attach.add_argument("--type", required=True)
    plan = sub.add_parser("schedule", help="Record a manual platform schedule")
    plan.add_argument("--content-id", required=True)
    plan.add_argument("--when", required=True)
    plan.add_argument("--timezone", required=True)
    published = sub.add_parser("mark-published", help="Record a post that you published manually")
    published.add_argument("--content-id", required=True)
    published.add_argument("--url", required=True)
    published.add_argument("--at")
    metric = sub.add_parser("metrics", help="Record platform metrics manually from a JSON object")
    metric.add_argument("--content-id", required=True)
    metric.add_argument("--json", type=Path, required=True)
    calendar = sub.add_parser("calendar", help="Show the unified platform calendar")
    calendar.add_argument("--platform", choices=["linkedin", "instagram_reels", "youtube_shorts"])
    calendar.add_argument("--from")
    calendar.add_argument("--to")
    versions = sub.add_parser("versions", help="Show version and approval history")
    versions.add_argument("--content-id", required=True)
    strategy = sub.add_parser("strategy-report", help="Compare LinkedIn category mix to targets")
    strategy.add_argument("--from")
    strategy.add_argument("--to")
    args = parser.parse_args()
    connection = connect(args.db)
    initialize(connection)

    if args.command == "init":
        print(f"Content ledger ready: {args.db}")
    elif args.command == "import-package":
        ids = import_package(connection, args.package.resolve(), args.created_by)
        print(json.dumps({"createdDrafts": ids, "count": len(ids)}, indent=2))
    elif args.command == "import-curriculum":
        count = import_curriculum(connection, args.curriculum.resolve())
        print(f"Registered {count} planned episodes from {args.curriculum}")
    elif args.command == "episode-status":
        set_episode_status(connection, args.episode_id, args.status, args.script_path, args.storyboard_path, args.approval_package)
        print(f"Updated {args.episode_id}: {args.status}")
    elif args.command == "approve":
        approve(connection, args.content_id, args.approver, args.notes)
        print(f"Approved {args.content_id}; publishing remains manual.")
    elif args.command == "reject":
        reject(connection, args.content_id, args.approver, args.reason)
        print(f"Rejected {args.content_id}; any schedule was cleared.")
    elif args.command == "new-version":
        number = add_version(connection, args.content_id, args.content_json, args.summary, args.author)
        print(f"Saved version {number}; approval and schedule were reset.")
    elif args.command == "attach-asset":
        item = fetch_content(connection, args.content_id)
        add_asset(connection, args.content_id, item["current_version"], args.file.resolve(), args.type)
        connection.commit()
        print(f"Attached {args.file}")
    elif args.command == "schedule":
        schedule(connection, args.content_id, args.when, args.timezone)
        print(f"Scheduled manually for {args.when} {args.timezone}")
    elif args.command == "mark-published":
        record_publication(connection, args.content_id, args.url, args.at)
        print("Manual publication recorded; no platform API was called.")
    elif args.command == "metrics":
        metrics = read_json(args.json)
        if not isinstance(metrics, dict):
            raise SystemExit("Metrics file must contain a JSON object")
        fetch_content(connection, args.content_id)
        connection.execute(
            "INSERT INTO publishing_metrics(content_id, recorded_at, metrics_json) VALUES (?, ?, ?)",
            (args.content_id, now(), json.dumps(metrics, ensure_ascii=False))
        )
        connection.commit()
        print(f"Recorded metrics for {args.content_id}")
    elif args.command == "calendar":
        query = "SELECT * FROM unified_publishing_calendar WHERE 1=1"
        values: list[str] = []
        if args.platform:
            query += " AND platform=?"
            values.append(args.platform)
        if getattr(args, "from"):
            query += " AND COALESCE(scheduled_at, published_at) >= ?"
            values.append(getattr(args, "from"))
        if args.to:
            query += " AND COALESCE(scheduled_at, published_at) <= ?"
            values.append(args.to)
        query += " ORDER BY COALESCE(scheduled_at, published_at), platform"
        print(json.dumps([dict(row) for row in connection.execute(query, values)], ensure_ascii=False, indent=2))
    elif args.command == "versions":
        rows = connection.execute(
            """SELECT v.version_number, v.change_summary, v.created_by, v.created_at,
               a.approver, a.decision, a.notes, a.decided_at
               FROM content_versions v LEFT JOIN content_approvals a
               ON a.content_id=v.content_id AND a.version_number=v.version_number
               WHERE v.content_id=? ORDER BY v.version_number, a.decided_at""",
            (args.content_id,)
        )
        print(json.dumps([dict(row) for row in rows], ensure_ascii=False, indent=2))
    elif args.command == "strategy-report":
        query = "SELECT strategy_category, COUNT(*) AS count FROM content_items WHERE platform='linkedin' AND workflow_status IN ('scheduled', 'published')"
        values: list[str] = []
        if getattr(args, "from"):
            query += " AND COALESCE(scheduled_at, created_at) >= ?"
            values.append(getattr(args, "from"))
        if args.to:
            query += " AND COALESCE(scheduled_at, created_at) <= ?"
            values.append(args.to)
        query += " GROUP BY strategy_category"
        counts = {row["strategy_category"]: row["count"] for row in connection.execute(query, values)}
        total = sum(counts.values())
        candidate_counts = {row["strategy_category"]: row["count"] for row in connection.execute(
            "SELECT strategy_category, COUNT(*) AS count FROM content_items WHERE platform='linkedin' GROUP BY strategy_category"
        )}
        report = {
            category: {
                "count": counts.get(category, 0),
                "actualShare": round(counts.get(category, 0) / total, 4) if total else 0,
                "targetShare": target,
                "targetCountAtCurrentVolume": round(total * target, 2),
                "draftCandidateCount": candidate_counts.get(category, 0)
            }
            for category, target in TARGET_MIX.items()
        }
        print(json.dumps({"scheduledAndPublishedLinkedInItems": total, "contentMix": report}, indent=2))
    connection.close()


if __name__ == "__main__":
    main()
