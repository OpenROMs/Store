-- Migration 0033 — update the dctool plugin to 1.1.0.
--
-- dctool was first registered by migration 0025 at 1.0.0. This moves the
-- mutable `plugins` pointer to 1.1.0 and appends the matching
-- `plugin_versions` ledger row. The 1.0.0 row and its SourceForge artifact
-- stay in place so older Core builds can still install it.
--
-- Artifact: https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.1.0/dctool-1.1.0.orplug
-- Size: 2,016,493 bytes
-- SHA-256: a56502cb28211f888eb771327708baf1fa4f500184f08af4f3ab7cfb834348b6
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
    '1.1.0',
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
    '2.1.0, a standalone extraction of the Dreamcast modules in',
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
    '#### New in 1.1.0',
    ' ',
    '- **CDI/CUE IP.BIN support** — read and edit the boot sector inside GDI,',
    '  CUE/BIN and CDI images, not just a standalone 2 KiB file.',
    '- **Chunked signature scan** — large CDI images are scanned in 1 MiB chunks',
    '  and never loaded whole.',
    '- **GDI detection** — Atomiswave/NAOMI conversions and Redump''s legacy short',
    '  GDI are rejected by `dcp apply` and warned about by `gdi info`.',
    '- **UDP v2.1.9** — `.dcp` compatibility updated to Universal Dreamcast',
    '  Patcher v2.1.9.',
    '- **Overwrite reporting** — apply reports xdelta-patched, overwritten and',
    '  added files separately.',
    '- **IP.BIN preservation** — a patch IP.BIN is written byte-for-byte, so',
    '  custom boot data survives.',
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
    'is not covered because `dctool` 2.1.0 has no Windows arm64 build; Core reports',
    'the plugin as unsupported there rather than emulating it.',
    ' ',
    'Each `dctool` digest is pinned in `plugin.json` and verified before every run.',
    '`xdelta3-sha256.json` records the helper digests.',
    ' ',
    '#### Credits',
    ' ',
    '`dctool` — GPL-3.0-or-later, from OpenROM. `xdelta3` — Apache-2.0, from',
    '[jmacd/xdelta](https://github.com/jmacd/xdelta). See `LICENSE` and',
    '`LICENSE.xdelta3` in the bundle.'
    ),
    '[]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.1.0/dctool-1.1.0.orplug',
    'a56502cb28211f888eb771327708baf1fa4f500184f08af4f3ab7cfb834348b6',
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

-- 2. The release ledger row for 1.1.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'dctool',
    '1.1.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.1.0/dctool-1.1.0.orplug',
    'a56502cb28211f888eb771327708baf1fa4f500184f08af4f3ab7cfb834348b6'
  );
