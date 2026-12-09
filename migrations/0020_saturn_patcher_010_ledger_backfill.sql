-- Migration 0020 — backfill saturn-patcher 0.1.0 into the release ledger.
--
-- 0007 registered saturn-patcher 0.1.0 before `plugin_versions` existed (0010
-- introduced it). 0010 seeded only the anime-tsundere theme, so 0.1.0 never got
-- a ledger row: the plugin page listed 0.2.1 alone and the version selector had
-- no way to reach the older build, even though SourceForge still serves it and
-- users may still have it installed.
--
-- The artifact is intact and still resolves:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/saturn-patcher/0.1.0/saturn-patcher-0.1.0.orplug
--
-- Verified 2026-12-09: HTTP 302 -> 200, 589,166 bytes, and the SHA-256 below
-- matches both the file on SourceForge and the digest 0007 recorded. The archive
-- carries the v0.1.0 manifest (Windows x86_64 + Linux x86_64 only) and both
-- binaries match their manifest digests.
--
-- `created_at` is pinned to the original SourceForge upload time rather than
-- defaulting to now, so the plugin page's release list does not claim 0.1.0
-- shipped after 0.2.1.
--
-- Rule for every future release migration: `plugin_versions` is append-only.
-- Add the new version with INSERT OR IGNORE; never UPDATE or DELETE an existing
-- row, and never drop a version's SourceForge directory. Old releases stay
-- downloadable so installs on older OpenROM Core builds keep resolving.

INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256, created_at)
VALUES
  (
    'saturn-patcher',
    '0.1.0',
    '3.9.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/saturn-patcher/0.1.0/saturn-patcher-0.1.0.orplug',
    '64f10916b306c7da70a6ed00fbf6cb367e05dd50ac5ba08116eda2743aa2c779',
    '2026-11-06T10:26:50Z'
  );
