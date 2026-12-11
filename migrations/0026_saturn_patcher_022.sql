-- Migration 0026 — Saturn Patcher 0.2.2: the SDL2 packaging fix.
--
-- This is a data migration, not a schema change. It moves the existing
-- `saturn-patcher` listing to v0.2.2 and appends the matching `plugin_versions`
-- ledger row, so the storefront and the version selector can reach the release.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- Saturn Patcher is the OpenROMs port of ralfguth/saturn-patcher-egui: a native
-- applier and builder for Sega Saturn Patcher `.ssp` archives with no .NET and
-- no Wine. v0.2.2 ships binaries built by github.com/OpenROMs/saturn-patcher at
-- tag v0.2.2 for Windows x86_64, Linux x86_64/arm64 and macOS x86_64/arm64.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/saturn-patcher/0.2.2/saturn-patcher-0.2.2.orplug
--
-- The `sha256` below is the digest of that exact archive, verified by
-- downloading it back from SourceForge (302 -> 200, 6,528,142 bytes). It is
-- reproducible: `scripts/package_orplug.py` writes a deterministic ZIP (sorted
-- entries, fixed 1980 epoch), so rebuilding from the same staged binaries
-- yields the same hash.
--
-- ── What changed since 0.2.1 ─────────────────────────────────────────────
-- * **Release packaging only.** The Linux GUI links `libSDL2-2.0.so.0` at load
--   time, which Ubuntu does not install by default, so `saturn-patcher-gui`
--   from the 0.2.1 archive aborted with `libSDL2-2.0.so.0: cannot open shared
--   object file`. 0.2.2 ships SDL2 in `libs/` and makes the release workflow
--   fail if any binary keeps an unresolved shared library.
-- * **The CLI payload is unchanged.** This bundle ships the command-line
--   binary only (the GUI is not used by OpenROM), and the Linux and macOS CLI
--   binaries are byte-identical to 0.2.1. The Windows executable differs only
--   in its embedded version resource.
-- * **License corrected to GPL-3.0-or-later.** The 0.2.1 bundle shipped a
--   GPLv2 `LICENSE`; upstream has been GPLv3 since the initial C++17 port, so
--   this bundle carries the upstream GPLv3 text.
--
-- The Linux binaries load `libzip.so.4` from the sibling `libs/` directory and
-- the macOS binaries load OpenSSL and libzip from `libs/` via an
-- `@executable_path/libs/` rpath; the installer extracts the whole archive and
-- preserves that layout.
--
-- The readme is built with concat_ws(char(10), ...) rather than literal
-- newlines, matching the pattern from migrations 0016, 0017, 0018 and 0024.
--
-- Re-running is safe: the upsert updates every column *except* `downloads`
-- (never resetting a live counter), and the ledger row uses INSERT OR IGNORE
-- against UNIQUE(plugin_id, version). The 0.1.0 and 0.2.1 ledger rows and their
-- SourceForge directories are untouched.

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
    'saturn-patcher',
    'Saturn Patcher',
    '0.2.2',
    '3.9.0',
    'm5dev',
    'M5 Dev',
    1,
    'Sega',
    'Sega Saturn disc image patcher: apply .ssp patch archives and build new ones, now on Windows, Linux and macOS.',
    concat_ws(char(10),
    '### Saturn Patcher',
    '',
    'Applies **Sega Saturn Patcher** (`.ssp`) patches to Sega Saturn disc images,',
    'and builds new `.ssp` patches from an original and a modified dump.',
    '',
    '`.ssp` archives are how the Saturn translation and hacking scene ships fan',
    'translations, region fixes and hacks, so this extension covers both ends of',
    'that workflow inside OpenROM.',
    '',
    'This is an **internal converter extension**: it adds routes to OpenROM''s',
    'conversion pipeline and does not open a separate tool window.',
    '',
    '#### Usage',
    '',
    'The CLI takes positional arguments and has two modes:',
    '',
    '```bash',
    '# Apply a patch. Rewrites Track 1 of the .bin IN PLACE.',
    'saturn-patcher <patch.ssp> <track1.bin>',
    '',
    '# Build a patch from an original and a modified Track 1 .bin.',
    'saturn-patcher build <original.bin> <modified.bin> <out.ssp> [--version <v>]',
    '```',
    '',
    'Applying rewrites Track 1 of a raw **2352-byte/sector** `.bin` rip and does',
    '**not** create a new file, so copy your dump first — the tool does not back up.',
    '',
    '#### `.ssp` Patch Builder',
    '',
    'v0.2.0 added a native builder ported from OpenROM''s Dart `SspBuilder`. It',
    'walks the ISO9660 tree of both Track 1 BINs, `bsdiff`s every changed file and',
    'writes `changes.md5`, `version.txt` and one patch entry per file, producing an',
    'archive that Sega Saturn Patcher reads. `--version <v>` sets the `version.txt`',
    'label (default `1.0`).',
    '',
    'A clean-room re-implementation of the `.ssp` apply path — no .NET, no Wine:',
    '',
    '1. ZIP extraction of the `.ssp` archive',
    '2. ISO9660 walk over raw 2352-byte sectors',
    '3. `bsdiff` patching of each file',
    '4. Mode-1 EDC + ECC P/Q regeneration so the result stays a valid disc',
    '',
    '#### Supported platforms',
    '',
    '| Platform | Architecture |',
    '| --- | --- |',
    '| Windows | x86_64 |',
    '| Linux | x86_64, arm64 |',
    '| macOS | Apple Silicon (arm64), Intel (x86_64) |',
    '',
    '#### Supported routes',
    '',
    '- `CUE -> CUE`',
    '- `BIN -> BIN`',
    '- `ISO -> ISO`',
    '',
    '#### Limitations',
    '',
    '- Only handles `.ssp` patches that keep every patched file the same size',
    '  (in-place rewrite). Patches that grow a file need a full ISO rebuild, which',
    '  is not implemented.',
    '- Operates on Track 1 of a BIN/CUE rip only.',
    '',
    '#### Credits',
    '',
    'Originally created by **Ralf Guth** (<https://github.com/ralfguth>) as',
    '[saturn-patcher-egui](https://github.com/ralfguth/saturn-patcher-egui); this',
    'is the OpenROMs port at',
    '[OpenROMs/saturn-patcher](https://github.com/OpenROMs/saturn-patcher). Credit',
    'also to the wider Sega Saturn preservation and translation community. The',
    'bundled executables are the upstream v0.2.2 release binaries, unmodified.',
    'Licensed under the GNU General Public License v3.0 or later',
    '(GPL-3.0-or-later).'
  ),
    '["CUE -> CUE","BIN -> BIN","ISO -> ISO"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/saturn-patcher/0.2.2/saturn-patcher-0.2.2.orplug',
    'be1f44f68772c3daabd6e2f0aab041b0dcea165a4e90e6f3b81039bd443022f2',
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

-- 2. The release ledger row, so the version selector can reach 0.2.2.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'saturn-patcher',
    '0.2.2',
    '3.9.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/saturn-patcher/0.2.2/saturn-patcher-0.2.2.orplug',
    'be1f44f68772c3daabd6e2f0aab041b0dcea165a4e90e6f3b81039bd443022f2'
  );
