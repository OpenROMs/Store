-- Migration 0034 — update the dctool plugin to 2.1.1.
--
-- Migration 0025 registered dctool at 1.0.0 and 0033 moved it to 1.1.0; this
-- moves the mutable `plugins` pointer to 2.1.1 and appends the matching
-- `plugin_versions` ledger row. The listing version now tracks the upstream
-- release version, so 1.1.0 jumps to 2.1.1. The 1.0.0 and 1.1.0 rows and their
-- SourceForge artifacts stay in place so older Core builds can still install
-- them.
--
-- 2.1.1 fixes `dctool gdi shrink` dropping file data on discs whose files are
-- not in the last track (OpenROMs/dctool#1, Bust-A-Move 4 US / T-8117N): the
-- split now follows the widest run of genuinely blank sectors and every file
-- keeps its original LBA.
--
-- Artifact: https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/2.1.1/dctool-2.1.1.orplug
-- Size: 2,051,792 bytes
-- SHA-256: de3607b24e15c308a2d9815683497254d8b31ec6fd4a452578572bf3fcfc85c2
--
-- The bundle is a v3 manifest (`minCoreVersion` 4.3.0) with six process
-- actions sharing one binary per platform. xdelta3 stays bundled beside
-- dctool. Re-running is safe: the plugin upsert preserves `downloads`, and
-- the ledger row uses INSERT OR IGNORE against UNIQUE(plugin_id, version).

-- 1. The plugin listing — the mutable pointer to the current release.
INSERT INTO plugins
  (id, name, version, min_core_version, publisher_id, publisher_name, publisher_verified,
   category, description, readme_markdown, routes_json, platforms_json,
   download_url, sha256, icon, downloads, schema_version, actions_json)
VALUES
  (
    'dctool',
    'Dreamcast Toolkit',
    '2.1.1',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Sega',
    'Edit Dreamcast IP.BIN from raw boot sectors or GDI, CUE/BIN and CDI images, inspect GDI track layouts, and build or apply Universal Dreamcast Patcher v2.1.9 .dcp patches. xdelta3 is bundled for lossless deltas.',
    concat_ws(char(10),
    '### Dreamcast Toolkit',
    ' ',
    'Edit Dreamcast `IP.BIN` from raw boot sectors and GDI, CUE/BIN and CDI images,',
    'inspect GDI track layouts, and build or apply Universal Dreamcast Patcher',
    'v2.1.9 `.dcp` patches.',
    ' ',
    'Everything runs locally. No disc image, boot sector, or patch is uploaded.',
    ' ',
    'This bundle wraps [`OpenROMs/dctool`](https://github.com/OpenROMs/dctool)',
    '2.1.1, a standalone extraction of the Dreamcast modules in',
    '[`M5Devs/OpenROM`](https://github.com/M5Devs/OpenROM). It is GPL-3.0-or-later.',
    ' ',
    '#### What it does',
    ' ',
    '| Tab | Action | Result |',
    '| --- | --- | --- |',
    '| IP.BIN | Read fields | Decodes a raw IP.BIN or scans a GDI, CUE/BIN or CDI image for every IP.BIN copy |',
    '| IP.BIN | Write IP.BIN | Writes a standalone IP.BIN with new product fields, region and VGA flag |',
    '| GDI | Inspect tracks | Writes the track table as JSON and warns about Atomiswave/NAOMI or legacy Redump layouts |',
    '| GDI | Extract IP.BIN | Reads the boot sector from the high-density data track |',
    '| Build DCP | Build DCP | Creates a UDP v2.1.9 patch; changed files become xdelta3 deltas |',
    '| Apply DCP | Apply DCP | Rebuilds the patched disc tree and reports patched, overwritten and added files separately |',
    ' ',
    '#### New in 2.1.1',
    ' ',
    '- **GDI shrink keeps every file** — the split now lands on the widest run',
    '  of blank sectors between the directory records and the final data track,',
    '  instead of assuming all files live in the last track. Windows CE discs',
    '  that keep their game data in `track03` and only `0WINCEOS.BIN` in a later',
    '  track no longer lose `IMAGE/`, `WAVE/` and `WINCE/`',
    '  ([OpenROMs/dctool#1](https://github.com/OpenROMs/dctool/issues/1)).',
    '- **Blank sectors are verified** — a sector is only dropped when no file or',
    '  directory extent points at it, no kept track owns it, and its payload is',
    '  all zeroes.',
    '- **Original LBAs preserved** — files stay at their original sector, so the',
    '  shrunk disc still boots.',
    '- **Whole-tree verification** — the rewritten dump is reopened and checked',
    '  for the same ISO9660 paths, extents inside data tracks, and a',
    '  byte-identical copy of the last file.',
    ' ',
    '#### Compatibility',
    ' ',
    '`.dcp` uses the UDP v2.1.9 ZIP layout: `bootsector/IP.BIN` for a replacement',
    'boot sector, ordinary relative paths for whole replacement files, and',
    '`xdelta/<path>.xdelta` for xdelta3 deltas. The same layout is produced and',
    'applied by OpenROM and by the `dctool` CLI.',
    ' ',
    '`xdelta3` is bundled beside `dctool`, so building or applying a delta patch',
    'needs no separate install. A patch that contains xdelta entries and cannot',
    'find `xdelta3` fails instead of writing a partial tree.',
    ' ',
    '#### Platforms',
    ' ',
    'Windows x86_64, Linux x86_64 and arm64, macOS x86_64 and arm64. Windows arm64',
    'is not covered because `dctool` 2.1.1 has no Windows arm64 build; Core reports',
    'the plugin as unsupported there rather than emulating it.',
    ' ',
    'Each `dctool` digest is pinned in `plugin.json` and verified before every run.',
    '`xdelta3-sha256.json` records the helper digests.',
    ' ',
    '#### Credits',
    ' ',
    '`dctool` — GPL-3.0-or-later, from OpenROM. The shrink split follows',
    '`GdiShrinker` in',
    '[GD MENU Card Manager](https://github.com/DerekPascarella/openMenu-Virtual-Folder-Bundle).',
    '`xdelta3` — Apache-2.0, from',
    '[jmacd/xdelta](https://github.com/jmacd/xdelta). See `LICENSE` and',
    '`LICENSE.xdelta3` in the bundle.'
    ),
    '[]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/2.1.1/dctool-2.1.1.orplug',
    'de3607b24e15c308a2d9815683497254d8b31ec6fd4a452578572bf3fcfc85c2',
    'archive',
    0,
    3,
    '[{"id":"ipbin_read","label":"Read IP.BIN","description":"Decode IP.BIN from a raw boot sector or a GDI, CUE/BIN or CDI image as JSON.","routes":[]},{"id":"ipbin_write","label":"Write IP.BIN","description":"Write a modified standalone IP.BIN with the selected fields, region and VGA flag.","routes":[]},{"id":"gdi_info","label":"Inspect GDI","description":"Write the GDI track table as JSON and warn about Atomiswave/NAOMI or legacy Redump layouts.","routes":[]},{"id":"gdi_extract_ipbin","label":"Extract IP.BIN","description":"Extract the boot sector from the high-density data track.","routes":[]},{"id":"dcp_build","label":"Build DCP","description":"Build a UDP v2.1.9 patch with xdelta3 deltas for changed files.","routes":[]},{"id":"dcp_apply","label":"Apply DCP","description":"Apply a UDP v2.1.9 patch into a new disc directory, with separate patched/overwritten/added counts.","routes":[]}]'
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
  schema_version     = excluded.schema_version,
  actions_json       = excluded.actions_json;

-- 2. The release ledger row for 2.1.1.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'dctool',
    '2.1.1',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/2.1.1/dctool-2.1.1.orplug',
    'de3607b24e15c308a2d9815683497254d8b31ec6fd4a452578572bf3fcfc85c2'
  );
