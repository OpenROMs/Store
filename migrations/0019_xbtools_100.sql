-- Migration 0019 — register XBTools 1.0.0 for Original Xbox and Xbox 360.
--
-- This is a data migration, not a schema change. It adds the `xbtools` plugin
-- listing and its `plugin_versions` ledger row so the storefront and the
-- version selector can reach the v1.0.0 release.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- XBTools is the OpenROMs merge of the XGDTool engine, extract-xiso's
-- rewrite/defrag logic and the ZArchive container library, exposed through one
-- CLI. The bundle contains statically linked (Linux/Windows) and
-- libs/-bundled (macOS) binaries built by github.com/OpenROMs/xbtools at tag
-- v1.0.0 for Windows x86_64, Linux x86_64/arm64 and macOS x86_64/arm64.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/xbtools/1.0.0/xbtools-1.0.0.orplug
--
-- The `sha256` below is the digest of that exact archive. It is reproducible:
-- `scripts/package_orplug.py` writes a deterministic ZIP (sorted entries, fixed
-- 1980 epoch), so rebuilding from the same staged binaries yields the same hash.
--
-- ── Why one fixed argument vector ─────────────────────────────────────────
-- A schemaVersion 2 manifest binds a single `execution.args` template to every
-- route, so the plugin can only express the directions that share a command
-- shape. `xbtools convert -i <in> -o <out> --xiso` covers every decompression
-- route (ZAR/CCI/CSO -> XISO), which is the direction OpenROM needs: it turns a
-- stored image into something an emulator can boot. Writing ZAR/CCI/CSO/GoD from
-- an XISO needs a different flag per format and stays CLI-only, as does GoD,
-- which is a folder format with no extension to detect.
--
-- The macOS binaries load OpenSSL/libcurl/compression dylibs from the sibling
-- `libs/` directory; the installer extracts the whole archive and preserves it.
--
-- The readme is built with char(10) rather than literal newlines, matching the
-- pattern from migrations 0016-0018.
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
    'xbtools',
    'XBTools',
    '1.0.0',
    '4.0.0',
    'm5dev',
    'M5 Dev',
    1,
    'Microsoft',
    'Original Xbox and Xbox 360 disc images: read XISO, CCI, ZAR, CSO and GoD, and rebuild a clean XISO.',
    concat_ws(char(10),
    '### XBTools',
    '',
    'One CLI for **Original Xbox** and **Xbox 360** disc images. It reads and',
    'writes XISO, CCI, CSO, ZAR and GoD, verifies disc geometry and checksums,',
    'extracts files, and rebuilds an image''s AVL tree.',
    '',
    'This is an **internal converter extension**: it adds routes to OpenROM''s',
    'conversion pipeline and does not open a separate tool window.',
    '',
    '#### Supported formats',
    '',
    '| Format | Read | Write |',
    '| --- | --- | --- |',
    '| XISO (`.iso`, `.xiso`) | Yes | Yes |',
    '| CCI | Yes | Yes |',
    '| CSO | Yes | Yes |',
    '| ZAR | Yes | Yes |',
    '| GoD (folder) | Yes | Yes |',
    '| Loose files (DIR) | Yes | Yes |',
    '',
    'XBTools merges the engine behind **XGDTool** with **extract-xiso**''s',
    'rewrite/defrag logic and the **ZArchive** container library. It replaces the',
    '`xgdtool` and `extract-xiso` plugins with a single binary, and adds CSO and',
    'GoD support that neither of them had.',
    '',
    '#### Supported routes',
    '',
    '- `ZAR -> XISO`',
    '- `CCI -> XISO`',
    '- `CSO -> XISO`',
    '',
    'Only the decompression direction is registered, because that is what turns a',
    'stored image into a bootable one. Writing ZAR/CCI/CSO/GoD from an XISO needs a',
    'different format flag per route, which a single-command plugin manifest cannot',
    'express; use the CLI for those. GoD is a folder format, so it has no extension',
    'OpenROM can detect.',
    '',
    '#### Usage in OpenROM',
    '',
    '1. Add a `.zar`, `.cci` or `.cso` Xbox / Xbox 360 image to the converter.',
    '2. Pick **XISO** as the target format.',
    '3. Convert. The plugin selects the correct binary for Windows, Linux or macOS',
    '   and verifies its SHA-256 before running.',
    '',
    '#### Standalone CLI',
    '',
    '```bash',
    '# Compressed image back to XISO',
    'xbtools convert -i game.zar -o game.iso --xiso',
    'xbtools convert -i game.cci -o game.iso --xiso',
    'xbtools convert -i game.cso -o game.iso --xiso',
    '',
    '# Other directions',
    'xbtools convert -i game.iso -o out/ --zar --threads 4',
    'xbtools convert -i game.iso -o out/ --cci',
    'xbtools convert -i game.iso -o out/ --cso -l 9',
    'xbtools convert -i game.iso -o out/ --god --split',
    'xbtools convert -i <god-folder> -o game.iso --xiso',
    '',
    '# Inspect, verify, extract, defragment',
    'xbtools list    -i game.iso',
    'xbtools verify  -i game.iso',
    'xbtools extract -i game.iso -o files/ --filter ''*.xbe''',
    'xbtools rewrite -i game.iso -o game.optimized.iso --checksum',
    '```',
    '',
    '`--scrub` zeroes unused sectors, `--partial-scrub` / `--trim` keeps only used',
    'sectors, `--split` splits output at the 4 GB boundary, `--smart-rename` names',
    'output `[TitleID] GameName`, and `--xemu` / `--xenia` / `--xbox360` / `--ogxbox`',
    'apply emulator presets.',
    '',
    '#### Supported platforms',
    '',
    '| Platform | Architecture |',
    '| --- | --- |',
    '| Windows | x86_64 |',
    '| Linux | x86_64, arm64 |',
    '| macOS | Apple Silicon (arm64), Intel (x86_64) |',
    '',
    '#### Credits',
    '',
    'Built by the OpenROMs project at',
    '[OpenROMs/xbtools](https://github.com/OpenROMs/xbtools) from three upstream',
    'projects: [XGDTool](https://github.com/Ashnar2602/XGDTool) (GPL-3.0, core',
    'engine and all format handling), [ZArchive](https://github.com/Exzap/ZArchive)',
    '(MIT-No-Attribution, ZAR container library) and',
    '[extract-xiso](https://github.com/XboxDev/extract-xiso) (BSD-4-Clause,',
    'rewrite and defragmentation logic). The bundled executables are the upstream',
    'v1.0.0 release binaries, unmodified. Licensed under the GNU General Public',
    'License v3.0 (GPL-3.0-or-later).'
  ),
    '["ZAR -> XISO","CCI -> XISO","CSO -> XISO"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/xbtools/1.0.0/xbtools-1.0.0.orplug',
    '90b834665def3287f07e68b72a35c50cb40c36ee178427f7cbc4674b61e2027f',
    'hard-drive',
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

-- 2. The release ledger row, so the version selector can reach 1.0.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'xbtools',
    '1.0.0',
    '4.0.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/xbtools/1.0.0/xbtools-1.0.0.orplug',
    '90b834665def3287f07e68b72a35c50cb40c36ee178427f7cbc4674b61e2027f'
  );
