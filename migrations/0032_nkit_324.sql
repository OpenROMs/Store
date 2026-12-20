-- Migration 0032 — update the NKit plugin to 3.2.4.
--
-- NKit was first registered by migration 0005 at 3.2.0, bumped to 3.2.1 by
-- migration 0014 and to 3.2.2 by migration 0016. This moves the mutable
-- `plugins` pointer to 3.2.4 and appends the matching `plugin_versions` ledger
-- row. Nothing here is a schema change, and the 3.2.2 row is left in place so
-- older OpenROM Core builds can still install it.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- The bundle is Nanook's official v3.2.4 CLI release binaries, repackaged
-- unmodified (MIT, Nanook). Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/<secret-hidden>/nkit/3.2.4/nkit-3.2.4.orplug
--
-- The `sha256` below is the digest of that exact archive, and it is
-- reproducible: `scripts/package_orplug.py` writes a deterministic ZIP (sorted
-- entries, fixed 1980 epoch, fixed modes), so rebuilding from the same staged
-- binaries yields the same hash. The archive is 36,153,015 bytes and contains:
--
--   LICENSE, README.md, plugin.json
--   bin/linux/x86_64/nkit
--   bin/macos/arm64/nkit
--   bin/macos/x86_64/nkit
--   bin/windows/x86_64/nkit.exe
--
-- ── What changed since 3.2.2 ──────────────────────────────────────────────
-- 3.2.4 fixes the Windows UI startup crash introduced in 3.2.3 and a set of
-- long-run stability bugs:
--
--   * Windows UI startup crash from a tray icon asset URI that used a
--     hardcoded assembly name; the URI is now derived at runtime.
--   * Blank Windows taskbar title for NKit.UI and NKDS.UI.
--   * NKDS add hang at ~49%: `BinaryTransaction.CommitAsync` is fully async,
--     with cancellation threading and a 60-second dispose watchdog.
--   * Wii U CDN images stored `.cdn` files without an extension, breaking
--     DataStore recognition after a dedupe round-trip.
--   * PSP Go / Dreamcast UDF crash on descriptors with `TagId=0`.
--   * Wii U CDN export routing (`[WiiU:TmdApp] => [cdn]`).
--   * Negative "Saved Space" in Storage Analysis for lossless ISO9660 sets;
--     replaced with an amber "Block Overhead" label.
--   * Windows shutdown crash when the main window closed during an
--     OS-initiated restart.
--   * NKDS Linux UI crashes and path truncation at 260 characters.
--   * Avalonia upgraded to 12.2.1, including X11 software rendering.
--   * `FileOptions.SequentialScan` on source reads, shard writes and output
--     writes reduces Windows file-cache pressure on large batches.
--
-- 3.2.3 is yanked: both UIs fail to start on Windows. Do not publish it.
--
-- ── Upload status ─────────────────────────────────────────────────────────
-- Upload target (SourceForge FRS). This build host cannot reach SourceForge —
-- frs.sourceforge.net drops SSH connections before key exchange and
-- sourceforge.net returns 403 — so the archive is built, unpacked and verified
-- locally but the transfer is still pending. From a host SourceForge serves:
--
--   printf -- '-mkdir /home/frs/project/openrom-plugins/<secret-hidden>/nkit\n-mkdir /home/frs/project/openrom-plugins/<secret-hidden>/nkit/3.2.4\n' \
--     | sftp "$SF_USER@frs.sourceforge.net"
--   rsync -av -e ssh nkit-3.2.4.orplug \
--     "$SF_USER@frs.sourceforge.net:/home/frs/project/openrom-plugins/<secret-hidden>/nkit/3.2.4/"
--
-- Then confirm the URL answers 200 and serves 36,153,015 bytes with the SHA-256
-- below before applying this migration; the storefront refuses a download
-- whose digest does not match, so a missing file is a dead listing.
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
  ('<secret-hidden>', 'M5 Dev', '193546948', 1);

-- 1. The plugin listing — the mutable pointer to the current release.
INSERT INTO plugins
  (id, name, version, min_core_version, publisher_id, publisher_name, publisher_verified,
   category, description, readme_markdown, routes_json, platforms_json,
   download_url, sha256, icon, downloads, schema_version)
VALUES
  (
    'nkit',
    'NKit',
    '3.2.4',
    '4.0.0',
    '<secret-hidden>',
    'M5 Dev',
    1,
    'Nintendo',
    'Nintendo GameCube, Wii, and Wii U disc restoration, WUA, and compression suite.',
    concat_ws(char(10),
    '### NKit',
    ' ',
    'Lossless Nintendo GameCube, Wii, and Wii U disc image toolkit. Converted images',
    'expand back to a bit-for-bit copy of the source disc.',
    ' ',
    '- **Restoration** — rebuild a full, byte-identical disc image from an NKit image',
    '- **NKit conversion** — shrink to `.nkit.iso` losslessly, including relocated DOLs',
    '- **WUA** — Wii U archive output, image and index formats configurable independently',
    '- **ZArchive** — parallel per-block ZStd compression for WUA output',
    '- **Verification** — check images against checksums, DAT files, and NKit scans',
    ' ',
    '#### Usage',
    ' ',
    '```bash',
    'nkit convert --input game.iso --output game.wua',
    '```',
    ' ',
    '`--output` names a **directory**; NKit derives the output filename from the',
    'input. Run `nkit --help` for the full task list, which also covers `expand`,',
    '`extract`, `fix`, `fixextract`, `scan`, `verify`, `dedupe`, `ogmr`, and `wipe`.',
    ' ',
    '#### What changed in 3.2.4',
    ' ',
    '3.2.4 fixes the Windows UI startup crash introduced in 3.2.3 and a set of',
    'long-run stability bugs:',
    ' ',
    '- **Fixed** — Windows UI startup crash from a tray icon asset URI that used a',
    '  hardcoded assembly name; the URI is now derived at runtime.',
    '- **Fixed** — blank Windows taskbar title for NKit.UI and NKDS.UI.',
    '- **Fixed** — NKDS add hang at ~49%: the commit path is fully async, with',
    '  cancellation and a 60-second dispose watchdog.',
    '- **Fixed** — Wii U CDN images stored `.cdn` files without an extension,',
    '  breaking DataStore recognition after a dedupe round-trip.',
    '- **Fixed** — PSP Go / Dreamcast UDF crash on descriptors with `TagId=0`.',
    '- **Fixed** — Wii U CDN export routing (`[WiiU:TmdApp] => [cdn]`).',
    '- **Fixed** — negative "Saved Space" in Storage Analysis for lossless ISO9660',
    '  sets; replaced with an amber "Block Overhead" label.',
    '- **Fixed** — Windows shutdown crash when the main window closed during an',
    '  OS-initiated restart.',
    '- **Fixed** — NKDS Linux UI crashes and path truncation at 260 characters.',
    '- **Changed** — Avalonia upgraded to 12.2.1, including X11 software rendering.',
    '- **Performance** — `FileOptions.SequentialScan` on source reads, shard writes',
    '  and output writes reduces Windows file-cache pressure on large batches.',
    ' ',
    'The bundled executables are the upstream CLI release binaries, unmodified. On',
    'Linux NKit needs `libicu` present; Windows and macOS need no extra runtime.',
    ' ',
    'Created by **Nanook** and maintained upstream at',
    '<https://github.com/Nanook/NKit>. This is an OpenROM community repackage.',
    'Licensed under the MIT License.'
    ),
    '["ISO -> WUA","WUD -> Loadiine","WUX -> WUA","RVZ -> ISO","GCZ -> ISO"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/<secret-hidden>/nkit/3.2.4/nkit-3.2.4.orplug',
    '3af8255c032ac233fe4ddbdd529edab8b8eb6347684bd9d13510d0561c7eaa76',
    'gamepad',
    0,
    2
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
  icon               = excluded.icon,
  schema_version     = excluded.schema_version;

-- 2. The release ledger row, so the version selector can reach 3.2.4.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'nkit',
    '3.2.4',
    '4.0.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/<secret-hidden>/nkit/3.2.4/nkit-3.2.4.orplug',
    '3af8255c032ac233fe4ddbdd529edab8b8eb6347684bd9d13510d0561c7eaa76'
  );
