-- Migration 0017 — register the Z3DS Compress plugin for Nintendo 3DS.
--
-- This is a data migration, not a schema change. It adds the plugin listing and
-- its `plugin_versions` ledger row so the storefront and version selector can
-- reach the v1.0.0 release.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- Z3DS Compress is the OpenROMs repackage of energeticokay/z3ds_compress, a
-- GPL-2.0 CLI that reads and writes Azahar's seekable Zstandard (Z3DS) format.
-- The bundle contains statically linked binaries built by the OpenROMs fork at
-- github.com/OpenROMs/z3ds-compress (tag v1.0.0) for Windows x86_64, Linux
-- x86_64/arm64, and macOS x86_64/arm64.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/z3ds-compress/1.0.0/z3ds-compress-1.0.0.orplug
--
-- The `sha256` below is the digest of that exact archive. It is reproducible:
-- `scripts/package_orplug.py` writes a deterministic ZIP (sorted entries, fixed
-- 1980 epoch), so rebuilding from the same staged binaries yields the same hash.
--
-- ── `.cci` vs Xbox 360 `.cci` ─────────────────────────────────────────────
-- OpenROM core already maps the plain `.cci` extension to Xbox 360 CCI. This
-- plugin therefore registers 3DS CCI as `.3ds.cci` (`3DS.CCI`) so the Nintendo
-- 3DS routes and badges never shadow Xbox 360. The bundled CLI still accepts a
-- plain `.cci` when used directly.
--
-- The readme is built with char(10) rather than literal newlines, matching the
-- pattern from migration 0016 and keeping the separators intact through lossy
-- apply paths.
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
    'z3ds-compress',
    'Z3DS Compress',
    '1.0.0',
    '4.0.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'Azahar-compatible Z3DS compression and decompression for Nintendo 3DS ROMs.',
    concat_ws(char(10),
    '### Z3DS Compress',
    '',
    'Azahar-compatible **Z3DS** compression for Nintendo 3DS ROMs. Z3DS is the',
    'seekable Zstandard container used by [Azahar](https://azahar-emu.org/), so a',
    'compressed image stays playable while taking less disk space.',
    '',
    'This is an **internal converter extension**: it adds routes to OpenROM''s',
    'conversion pipeline and does not open a separate tool window.',
    '',
    '#### Supported conversions',
    '',
    '| Input | Output | Notes |',
    '| --- | --- | --- |',
    '| `.3ds.cci` | `.zcci` | 3DS CCI / NCSD image |',
    '| `.zcci` | `.3ds.cci` | Restores the original CCI |',
    '| `.cia` | `.zcia` | 3DS CIA package |',
    '| `.zcia` | `.cia` | Restores the original CIA |',
    '| `.cxi` | `.zcxi` | 3DS CXI / NCCH executable |',
    '| `.zcxi` | `.cxi` | Restores the original CXI |',
    '| `.3dsx` | `.z3dsx` | 3DS homebrew executable |',
    '| `.z3dsx` | `.3dsx` | Restores the original 3DSX |',
    '',
    '> **Why `.3ds.cci`?** OpenROM core already reserves the plain `.cci`',
    '> extension for **Xbox 360 CCI**. Naming a 3DS CCI dump `game.3ds.cci` keeps',
    '> the Nintendo 3DS badge and route separate from Xbox 360. The bundled CLI',
    '> itself also accepts a plain `.cci` when run directly.',
    '',
    'Compression and decompression are **lossless**: compressing then decompressing',
    'a file restores the original byte-for-byte. Upstream has verified round-trips',
    'for CCI, CIA, and 3DSX; only CCI has been confirmed to load in Azahar, so treat',
    'compressed CIA and 3DSX as experimental.',
    '',
    '#### Usage in OpenROM',
    '',
    '1. Add a 3DS image to the converter.',
    '2. Pick a Z3DS target (`.zcci`, `.zcia`, `.zcxi`, or `.z3dsx`), or pick the',
    '   original format to decompress a Z3DS file.',
    '3. Convert. The plugin selects the correct binary for Windows, Linux, or macOS',
    '   and verifies its SHA-256 before running.',
    '',
    '#### Standalone CLI',
    '',
    'The same binary can be used outside OpenROM. The mode is detected from the',
    'input: a file beginning with the `Z3DS` magic is decompressed, everything else',
    'is compressed.',
    '',
    '```bash',
    'z3ds_compressor game.cci                 # compress   -> game.zcci',
    'z3ds_compressor game.zcci                # decompress -> game.cci',
    'z3ds_compressor game.cia game.zcia       # explicit output',
    'z3ds_compressor -d game.zcci game.cci    # force decompression',
    'z3ds_compressor --frame-size 33554432 game.cci',
    '```',
    '',
    '`-c` / `--compress` and `-d` / `--decompress` override auto-detection.',
    '`--frame-size` sets the Zstandard frame size in bytes; the default is chosen',
    'automatically.',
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
    'Based on [energeticokay/z3ds_compress](https://github.com/energeticokay/z3ds_compress),',
    'the original Z3DS compression tool for Azahar. This is an OpenROM community',
    'repackage; the bundled executables are built from the OpenROMs fork at',
    '[OpenROMs/z3ds-compress](https://github.com/OpenROMs/z3ds-compress) and linked',
    'against a static Zstandard build. Licensed under the GNU General Public',
    'License v2.0 (GPL-2.0).'
  ),
    '["CIA -> ZCIA","ZCIA -> CIA","CXI -> ZCXI","ZCXI -> CXI","3DSX -> Z3DSX","Z3DSX -> 3DSX","3DS.CCI -> ZCCI","ZCCI -> 3DS.CCI"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/z3ds-compress/1.0.0/z3ds-compress-1.0.0.orplug',
    '162bbdb160f652adaaa11e362a9df1ae1fc1fa04943cd4da658c9e4d83aa3db0',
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

-- 2. The release ledger row, so the version selector can reach 1.0.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'z3ds-compress',
    '1.0.0',
    '4.0.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/z3ds-compress/1.0.0/z3ds-compress-1.0.0.orplug',
    '162bbdb160f652adaaa11e362a9df1ae1fc1fa04943cd4da658c9e4d83aa3db0'
  );
