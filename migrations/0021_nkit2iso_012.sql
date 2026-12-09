-- Migration 0021 — NKit2ISO 0.1.2: native Linux arm64 builds.
--
-- This is a data migration, not a schema change. It moves the `nkit2iso` listing
-- to v0.1.2 and appends the matching `plugin_versions` row. The 0.1.0 row is
-- deliberately left in place: its SourceForge directory still serves the bundle
-- and installs on older OpenROM Core builds must keep resolving.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- v0.1.2 is a packaging release. The restore logic is unchanged from 0.1.0; the
-- release workflow now also builds `linux/arm64`, so the plugin runs natively on
-- ARM Linux instead of only x86_64. Windows stays amd64-only and macOS still
-- ships one universal binary, which both the `macos_x64` and `macos_arm64`
-- environments point at.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit2iso/0.1.2/nkit2iso-0.1.2.orplug
--
-- Verified 2026-12-09: HTTP 302 -> 200, 4,724,305 bytes, SHA-256 below, and the
-- download is byte-identical to the local build. The `sha256` is reproducible:
-- `scripts/package_orplug.py` writes a deterministic ZIP (sorted entries, fixed
-- 1980 epoch), so rebuilding from the same staged binaries yields the same hash.
--
-- The bundled binaries are the upstream v0.1.2 release assets, unmodified:
-- `nkit2iso_0.1.2_windows_amd64.zip`, `..._linux_amd64.tar.gz`,
-- `..._linux_arm64.tar.gz` and `..._macos_universal.tar.gz`, all matching the
-- release's `checksums.txt`. The Linux binaries report `nkit2iso 0.1.2`.
--
-- `plugin_versions` is append-only: 0.1.0 is not touched here, and this file uses
-- INSERT OR IGNORE so re-running it is a no-op.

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
    'nkit2iso',
    'NKit2ISO',
    '0.1.2',
    '4.0.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'Fast, dependency-free Go utility to restore GameCube and Wii NKit images (.nkit.iso / .nkit.gcz) to bit-exact Redump-verified ISOs.',
    concat_ws(char(10),
    '### NKit2ISO',
    '',
    'A single, dependency-free static binary that restores shrunk NKit images back to',
    'plain, bit-exact `.iso` files that emulators (Dolphin, Nintendont, …) can boot.',
    '',
    '- **GameCube and Wii** — both supported and byte-exact, single- and multi-partition',
    '- **NKit v01 restore** — replays the preserved data and regenerates the removed junk padding',
    '- **Wii aware** — rebuilds the H0–H3 hash tree and re-encrypts each cluster with the title key',
    '- **GCZ input** — `.nkit.gcz` is decompressed on the fly, one block at a time',
    '- **Verified** — the result is CRC32-checked against the NKit header, so a clean exit is redump-verified 1:1',
    '',
    '#### Usage',
    '',
    '```bash',
    'nkit2iso -i "Mario Kart - Double Dash!! (USA).nkit.iso"',
    'nkit2iso -i game.nkit.iso -o game.iso',
    '```',
    '',
    'The exit code is `0` only when the reconstructed ISO matches the CRC32 stored in',
    'the NKit header; any mismatch exits non-zero and the partial output is removed.',
    '',
    '#### Supported platforms',
    '',
    '| Platform | Architecture |',
    '| --- | --- |',
    '| Windows | x86_64 |',
    '| Linux | x86_64, arm64 |',
    '| macOS | Universal (Apple Silicon + Intel) |',
    '',
    '0.1.2 adds **Linux arm64** builds, so the plugin runs natively on ARM Linux',
    'instead of falling back to x86_64 emulation.',
    '',
    '#### A note on this release',
    '',
    'The upstream project (DonMikone/nkit2iso) was authored by **Mike Kremer** as an',
    'independent, clean-room Go reimplementation of the NKit algorithms created by',
    '**Nanook**. Its repository was later removed from GitHub; the source is preserved',
    'on the Go module proxy and mirrored at OpenROMs/nkit2iso, and this bundle was',
    'built from tag v0.1.2. Licensed under the MIT License. This tool converts disc',
    'images you already own; it does not include or distribute any game data.'
  ),
    '["NKIT.ISO -> ISO","NKIT.GCZ -> ISO"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit2iso/0.1.2/nkit2iso-0.1.2.orplug',
    '3a36f249749ea4a00326d7cb461d1cc0d185a45de2bbf798ed4383efa7f2c907',
    'disc',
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

-- 2. The release ledger row for 0.1.2. 0.1.0 keeps its row untouched.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'nkit2iso',
    '0.1.2',
    '4.0.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nkit2iso/0.1.2/nkit2iso-0.1.2.orplug',
    '3a36f249749ea4a00326d7cb461d1cc0d185a45de2bbf798ed4383efa7f2c907'
  );
