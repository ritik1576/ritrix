#!/usr/bin/env python3
"""Human approval gate for script and storyboard production."""

from __future__ import annotations

import argparse
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path


REVIEW_FILES = ("video_content.json", "storyboard.json")


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_package(directory: Path) -> tuple[dict, Path]:
    package_file = directory / "content_package.json"
    try:
        return json.loads(package_file.read_text()), package_file
    except (OSError, json.JSONDecodeError) as error:
        raise SystemExit(f"Invalid content package {directory}: {error}") from error


def require_approved(directory: Path) -> dict:
    package, _ = load_package(directory)
    approval = package.get("approval", {})
    if approval.get("status") != "approved":
        raise SystemExit("Production blocked: human approval of both script and storyboard is pending.")
    recorded = approval.get("approvedFileHashes", {})
    for name in REVIEW_FILES:
        path = directory / name
        if name not in recorded or digest(path) != recorded[name]:
            raise SystemExit(f"Production blocked: {name} changed after approval; review and approve the current version.")
    return package


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    show = sub.add_parser("show", help="Show review and approval state")
    show.add_argument("--package", type=Path, required=True)
    approve = sub.add_parser("approve", help="Record human approval for both review files")
    approve.add_argument("--package", type=Path, required=True)
    approve.add_argument("--approver", required=True)
    approve.add_argument("--approve-script", action="store_true", help="Confirm the narration/content review")
    approve.add_argument("--approve-storyboard", action="store_true", help="Confirm the visual storyboard review")
    reject = sub.add_parser("reject", help="Return the package to draft with a human reason")
    reject.add_argument("--package", type=Path, required=True)
    reject.add_argument("--approver", required=True)
    reject.add_argument("--reason", required=True)
    args = parser.parse_args()

    package, package_path = load_package(args.package)
    if args.command == "show":
        print(json.dumps({
            "packageId": package.get("packageId"),
            "topic": package.get("topic"),
            "approval": package.get("approval"),
            "review": str((args.package / package.get("files", {}).get("review", "review.md")).resolve())
        }, ensure_ascii=False, indent=2))
        return
    if args.command == "approve":
        if not (args.approve_script and args.approve_storyboard):
            raise SystemExit("Approval requires both --approve-script and --approve-storyboard.")
        hashes = {name: digest(args.package / name) for name in REVIEW_FILES}
        package["approval"].update({
            "status": "approved",
            "approvedBy": args.approver,
            "approvedAt": datetime.now(timezone.utc).isoformat(),
            "approvedFileHashes": hashes
        })
        package_path.write_text(json.dumps(package, ensure_ascii=False, indent=2) + "\n")
        print(f"Approved by {args.approver}: {package['topic']}")
        return
    package["approval"].update({
        "status": "rejected",
        "approvedBy": args.approver,
        "approvedAt": datetime.now(timezone.utc).isoformat(),
        "approvedFileHashes": {},
        "rejectionReason": args.reason
    })
    package_path.write_text(json.dumps(package, ensure_ascii=False, indent=2) + "\n")
    print(f"Returned to draft: {package['topic']}")


if __name__ == "__main__":
    main()
