PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS content_series (
  series_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  season TEXT NOT NULL,
  target_audience TEXT NOT NULL,
  episode_count INTEGER NOT NULL CHECK (episode_count > 0),
  format TEXT NOT NULL,
  curriculum_path TEXT NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE (name, season)
);

CREATE TABLE IF NOT EXISTS series_episodes (
  episode_id TEXT PRIMARY KEY,
  series_id TEXT NOT NULL REFERENCES content_series(series_id) ON DELETE CASCADE,
  episode_number INTEGER NOT NULL CHECK (episode_number > 0),
  title TEXT NOT NULL,
  content_fingerprint TEXT NOT NULL,
  learning_objectives_json TEXT NOT NULL,
  prerequisites_json TEXT NOT NULL,
  key_concepts_json TEXT NOT NULL,
  difficulty TEXT NOT NULL CHECK (difficulty IN ('beginner', 'intermediate')),
  previous_episode_id TEXT,
  next_episode_id TEXT,
  lifecycle_status TEXT NOT NULL DEFAULT 'Planned' CHECK (lifecycle_status IN ('Planned', 'Researched', 'Script Ready', 'Approved', 'In Production', 'Ready to Publish', 'Published')),
  script_path TEXT,
  storyboard_path TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (series_id, episode_number),
  UNIQUE (series_id, content_fingerprint)
);

CREATE TABLE IF NOT EXISTS knowledge_topics (
  knowledge_topic_id TEXT PRIMARY KEY,
  topic TEXT NOT NULL,
  category TEXT NOT NULL,
  target_audience TEXT NOT NULL,
  difficulty TEXT NOT NULL CHECK (difficulty IN ('beginner', 'intermediate', 'advanced')),
  research_json TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS content_items (
  content_id TEXT PRIMARY KEY,
  package_id TEXT NOT NULL,
  knowledge_topic_id TEXT NOT NULL REFERENCES knowledge_topics(knowledge_topic_id),
  platform TEXT NOT NULL CHECK (platform IN ('linkedin', 'instagram_reels', 'youtube_shorts')),
  content_format TEXT NOT NULL,
  strategy_category TEXT NOT NULL,
  post_mode TEXT NOT NULL DEFAULT 'independent' CHECK (post_mode IN ('episode_linked', 'independent', 'series_episode')),
  series_id TEXT,
  episode_id TEXT,
  title TEXT NOT NULL,
  content_json TEXT NOT NULL,
  experience_evidence_json TEXT,
  workflow_status TEXT NOT NULL DEFAULT 'draft' CHECK (workflow_status IN ('draft', 'in_review', 'approved', 'scheduled', 'published', 'rejected', 'archived')),
  approval_status TEXT NOT NULL DEFAULT 'pending' CHECK (approval_status IN ('pending', 'approved', 'rejected')),
  current_version INTEGER NOT NULL DEFAULT 1,
  scheduled_at TEXT,
  schedule_timezone TEXT,
  publishing_status TEXT NOT NULL DEFAULT 'not_scheduled' CHECK (publishing_status IN ('not_scheduled', 'scheduled_manual', 'ready_manual', 'published_manual', 'cancelled')),
  published_at TEXT,
  published_url TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  UNIQUE (package_id, platform, content_format)
);

CREATE TABLE IF NOT EXISTS content_versions (
  version_id INTEGER PRIMARY KEY AUTOINCREMENT,
  content_id TEXT NOT NULL REFERENCES content_items(content_id) ON DELETE CASCADE,
  version_number INTEGER NOT NULL,
  content_json TEXT NOT NULL,
  change_summary TEXT NOT NULL,
  created_by TEXT NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE (content_id, version_number)
);

CREATE TABLE IF NOT EXISTS generated_assets (
  asset_id INTEGER PRIMARY KEY AUTOINCREMENT,
  content_id TEXT NOT NULL REFERENCES content_items(content_id) ON DELETE CASCADE,
  version_number INTEGER NOT NULL,
  asset_type TEXT NOT NULL,
  file_path TEXT NOT NULL,
  sha256 TEXT NOT NULL,
  metadata_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS content_approvals (
  approval_id INTEGER PRIMARY KEY AUTOINCREMENT,
  content_id TEXT NOT NULL REFERENCES content_items(content_id) ON DELETE CASCADE,
  version_number INTEGER NOT NULL,
  approver TEXT NOT NULL,
  decision TEXT NOT NULL CHECK (decision IN ('approved', 'rejected')),
  notes TEXT,
  decided_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS publishing_metrics (
  metrics_id INTEGER PRIMARY KEY AUTOINCREMENT,
  content_id TEXT NOT NULL REFERENCES content_items(content_id) ON DELETE CASCADE,
  recorded_at TEXT NOT NULL,
  metrics_json TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_content_calendar ON content_items(scheduled_at, platform);
CREATE INDEX IF NOT EXISTS idx_episode_series_order ON series_episodes(series_id, episode_number);
CREATE UNIQUE INDEX IF NOT EXISTS idx_episode_platform_format_unique
  ON content_items(episode_id, platform, content_format) WHERE episode_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_content_strategy ON content_items(strategy_category, created_at);
CREATE INDEX IF NOT EXISTS idx_content_topic ON content_items(knowledge_topic_id, platform);

CREATE VIEW IF NOT EXISTS unified_publishing_calendar AS
SELECT content_id, package_id, platform, content_format, strategy_category, title,
       scheduled_at, schedule_timezone, workflow_status, publishing_status,
       published_at, published_url
FROM content_items
WHERE scheduled_at IS NOT NULL OR published_at IS NOT NULL;
