-- Migration 0016 — update the NKit plugin to 3.2.2.
--
-- NKit was first registered by migration 0005 at 3.2.0, then bumped to 3.2.1 by
-- migration 0014. This updates the mutable `plugins` pointer and appends the
-- matching `plugin_versions` ledger row so the version selector can reach it.
-- Nothing here is a schema change.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- The bundle is Nanook's official v3.2.2 CLI release binaries, repackaged
-- unmodified (MIT, Nanook). Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit/3.2.2/nkit-3.2.2.orplug
--
-- The `sha256` below is the digest of that exact archive, and it is
-- reproducible: `scripts/package_orplug.py` writes a deterministic ZIP (sorted
-- entries, fixed 1980 epoch, fixed modes), so rebuilding from the same staged
-- binaries yields the same hash.
--
-- ── What changed since 3.2.1 ──────────────────────────────────────────────
-- 3.2.2 is a bug-fix release. It fixes GameCube NKit ISO read corruption when
-- the relocated-DOL path met a junk-encoded FST file at the same compact-source
-- position, pipeline stalls/hangs on slow or network-backed storage and during
-- GameCube compaction, CHD damaged-hunk crashes, RVZ conversion thread leaks,
-- and Linux system-install config persistence.
--
-- The readme is built with char(10) rather than literal newlines. Migration
-- 0015 had to repair a production row whose newlines were flattened by a lossy
-- apply path; keeping the separators explicit prevents that from recurring.
--
-- Re-running is safe: the upsert updates every column *except* `downloads`
-- (never resetting a live counter), and the ledger row uses INSERT OR IGNORE
-- against UNIQUE(plugin_id, version).

-- The M5 Dev publisher identity, owned by the existing M5Devs account. Both
-- statements are no-ops when the user or publisher already exists.
INSERT OR IGNORE INTO users (github_id, github_username, name, avatar_url) VALUES
  (
    '193546948',
    'ClausValcaTD',
    'Claus Valca',
    'https://avatars.githubusercontent.com/u/193546948?v=4'
  );

INSERT OR IGNORE INTO publishers (id, name, owner_github_id, verified) VALUES
  ('m5dev', 'M5 Dev', '193546948', 1);

-- 1. The plugin listing — the mutable pointer to the current release.
INSERT INTO plugins
  (id, name, version, min_core_version, publisher_id, publisher_name, publisher_verified,
   category, description, readme_markdown, routes_json, platforms_json,
   download_url, sha256, icon, downloads)
VALUES
  (
    'nkit',
    'NKit',
    '3.2.2',
    '4.0.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'Nintendo GameCube, Wii, and Wii U disc restoration, WUA, and compression suite.',
    '### NKit' || char(10) ||
    '' || char(10) ||
    'Lossless Nintendo GameCube, Wii, and Wii U disc image toolkit. Converted images' || char(10) ||
    'expand back to a bit-for-bit copy of the source disc.' || char(10) ||
    '' || char(10) ||
    '- **Restoration** — rebuild a full, byte-identical disc image from an NKit image' || char(10) ||
    '- **NKit conversion** — shrink to `.nkit.iso` losslessly, including relocated DOLs' || char(10) ||
    '- **WUA** — Wii U archive output, image and index formats configurable independently' || char(10) ||
    '- **ZArchive** — parallel per-block ZStd compression for WUA output' || char(10) ||
    '- **Verification** — check images against checksums, DAT files, and NKit scans' || char(10) ||
    '' || char(10) ||
    '#### Usage' || char(10) ||
    '' || char(10) ||
    '```bash' || char(10) ||
    'nkit convert --input game.iso --output game.wua' || char(10) ||
    '```' || char(10) ||
    '' || char(10) ||
    '`--output` names a **directory**; NKit derives the output filename from the' || char(10) ||
    'input. Run `nkit --help` for the full task list, which also covers `expand`,' || char(10) ||
    '`extract`, `fix`, `fixextract`, `scan`, `verify`, `dedupe`, `ogmr`, and `wipe`.' || char(10) ||
    '' || char(10) ||
    '#### What changed in 3.2.2' || char(10) ||
    '' || char(10) ||
    '3.2.2 is a bug-fix release focused on data integrity and pipeline stability:' || char(10) ||
    '' || char(10) ||
    '- **Fixed** — GameCube NKit ISO read corruption when the relocated-DOL path met a' || char(10) ||
    '  junk-encoded FST file at the same compact-source position.' || char(10) ||
    '- **Fixed** — pipeline stalls and hangs on slow or network-backed storage, and' || char(10) ||
    '  during GameCube compaction.' || char(10) ||
    '- **Fixed** — CHD damaged-hunk crashes and RVZ conversion thread leaks (~17' || char(10) ||
    '  threads per image in batch runs).' || char(10) ||
    '- **Fixed** — Linux system-install config persistence and save handling.' || char(10) ||
    '' || char(10) ||
    'The bundled executables are the upstream CLI release binaries, unmodified. On' || char(10) ||
    'Linux NKit needs `libicu` present; Windows and macOS need no extra runtime.' || char(10) ||
    '' || char(10) ||
    'Created by **Nanook** and maintained upstream at' || char(10) ||
    '<https://github.com/Nanook/NKit>. This is an OpenROM community repackage.' || char(10) ||
    'Licensed under the MIT License.',
    '["ISO -> WUA","WUD -> Loadiine","WUX -> WUA","RVZ -> ISO","GCZ -> ISO"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit/3.2.2/nkit-3.2.2.orplug',
    '428f8c75183368c6eb9b0682843ea3d47ede0395b58cc7108762e595bb598282',
    'gamepad',
    0
  )
ON CONFLICT (id) DO UPDATE SET
  name               = excluded.name,
  version            = excluded.version,
  min_core_version   = excluded.min_core_version,
  publisher_id       = excluded.publisher_id,
  publisher_name     = excluded.publisher_name,
  publisher_verified = excluded.publisher_verified,
  category           = excluded.category,
  description        = excluded.description,
  readme_markdown    = excluded.readme_markdown,
  routes_json        = excluded.routes_json,
  platforms_json     = excluded.platforms_json,
  download_url       = excluded.download_url,
  sha256             = excluded.sha256,
  icon               = excluded.icon;

-- 2. The release ledger row, so the version selector can reach 3.2.2.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'nkit',
    '3.2.2',
    '4.0.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit/3.2.2/nkit-3.2.2.orplug',
    '428f8c75183368c6eb9b0682843ea3d47ede0395b58cc7108762e595bb598282'
  );
