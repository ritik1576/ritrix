# Content management

The content pipeline writes renderer-independent packages. This module tracks
those packages and their platform-specific items in a local SQLite ledger.
There is no dashboard or platform API client.

## Shared research, independent platform plans

Each package has one knowledge topic, one research brief, source-linked claims,
and one narration script. Instagram uses the shared topic as a sequential
episode in a series. LinkedIn can produce an episode-linked item or an
independent item from the same knowledge base.

LinkedIn strategy mix is planned over a rolling calendar window:

| Category | Target share |
|---|---:|
| Technical education | 40% |
| Engineering insights and architecture decisions | 30% |
| Professional experience and engineering practices | 20% |
| Build in public | 10% |

LinkedIn formats are text posts, Engineering Whiteboard infographics,
multi-page PDF carousels, and technical video posts. Each supports a hook,
caption, discussion prompt, and relevant hashtags. Its episode relationship is
stored independently from Instagram's series sequence.

LinkedIn copy is authored independently from Instagram narration. Use the
format that suits the idea instead of producing every format by default. See
[`LINKEDIN_WRITING_GUIDELINES.md`](LINKEDIN_WRITING_GUIDELINES.md) for the
editorial, format-selection, and personal-experience rules.

Professional-experience and build-in-public items require an
experienceEvidence object explicitly supplied by Ritik. The pipeline refuses
those categories without it. It must never invent projects, achievements,
personal stories, metrics, or outcomes.

## Workflow and records

schema.sql tracks a shared knowledge topic, separate platform content items,
version snapshots, generated asset paths and hashes, approval decisions,
platform-specific schedules, manual publication URLs/status, and manually
recorded performance metrics. Each platform item can have its own scheduled
date and timezone; the unified calendar view combines them.

Script/storyboard package approval happens before audio import or production.
The CMS also has per-platform/version approvals before scheduling. Any new
content version returns to draft and requires approval again.

Publishing remains manual. The current module only prepares records and
calendar entries. It does not post, comment, like, or message. A future
platform adapter may be added only after explicit platform authorization and
must use this same approval and publishing ledger.

### Series and episode registry

Initialize the same SQLite ledger, register a curriculum, and validate the
ordered episode records before production:

    python3 engine/content_cms/manage.py init
    python3 engine/content_cms/manage.py import-curriculum --curriculum engine/content/series/system-design-from-zero-to-scale/season-01/curriculum.json
    python3 engine/content_pipeline/validate_series.py --curriculum engine/content/series/system-design-from-zero-to-scale/season-01/curriculum.json --db engine/content_cms/content.sqlite3

The database enforces unique episode IDs, numbering within a series, and a
content fingerprint. Advance episode lifecycle one step at a time. `Script
Ready` requires both reviewed source paths; `Approved` remains a human action:

    python3 engine/content_cms/manage.py episode-status --episode-id system-design-from-zero-to-scale-s01e01 --status Researched
    python3 engine/content_cms/manage.py episode-status --episode-id system-design-from-zero-to-scale-s01e01 --status 'Script Ready' --script-path export/content/system-design-s01e01/video_content.json --storyboard-path export/content/system-design-s01e01/storyboard.json

After the package approver records both hash-verified approvals, advance the
series record with the approved package path:

    python3 engine/content_pipeline/manage_content.py approve --package export/content/<episode-slug> --approver "Reviewer Name" --approve-script --approve-storyboard
    python3 engine/content_cms/manage.py episode-status --episode-id <episode-id> --status Approved --approval-package export/content/<episode-slug>

After approval, import the platform drafts for the episode package. The import
requires its curriculum episode to exist and creates separate Instagram and
LinkedIn records linked by series and episode IDs. Existing content version,
asset, platform approval, schedule, publication, and metrics records remain in
the same ledger.

## CLI

Initialize a local database (the default path is git-ignored):

    python3 engine/content_cms/manage.py init

Import a generated package as separate LinkedIn formats, Instagram episode,
and YouTube Short records:

    python3 engine/content_cms/manage.py import-package --package export/content/dns-resolution

Review and approve individual platform items, then schedule each platform
independently:

    python3 engine/content_cms/manage.py approve --content-id dns-resolution-linkedin-text-post --approver "Your Name"
    python3 engine/content_cms/manage.py schedule --content-id dns-resolution-linkedin-text-post --when 2026-12-05T09:00:00 --timezone Asia/Kolkata

Reject a platform format/version to record the decision and clear its schedule.
A new version returns the item to draft and requires approval again:

    python3 engine/content_cms/manage.py reject --content-id dns-resolution-linkedin-text-post --approver "Your Name" --reason "Revise the framing"
    python3 engine/content_cms/manage.py new-version --content-id dns-resolution-linkedin-text-post --content-json revised_post.json --summary "Revised framing" --author "Your Name"

After manual publishing, store its URL and record metrics:

    python3 engine/content_cms/manage.py mark-published --content-id dns-resolution-linkedin-text-post --url https://www.linkedin.com/feed/update/...
    python3 engine/content_cms/manage.py metrics --content-id dns-resolution-linkedin-text-post --json metrics.json

Use calendar, versions, attach-asset, and strategy-report to inspect the
schedule, revision history, generated deliverables, and category mix. The mix
report compares scheduled and published LinkedIn items to the 40/30/20/10
targets; pending alternatives are reported separately as draft candidate
counts so they do not appear as planned publishing volume.
