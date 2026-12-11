-- Migration 0024 — NSZ 5.0.0: the second `.orplug` v3 listing.
--
-- NSZ compresses Nintendo Switch dumps (NSP/XCI) to NSZ/XCZ, decompresses them
-- back, and verifies either against its hashes. Three actions, one per job,
-- each with its own argv:
--
--   compress    nsz -C <file> -l <level> --solid|--block -o <dir> --keys <keys>
--   decompress  nsz -D <file> -o <dir> --keys <keys>
--   verify      nsz -V <file> --keys <keys>
--
-- `--solid` / `--block` arrive through a dropdown whose values are the flags
-- themselves, the documented way to express an optional switch in v3, so the
-- mode is one argv entry and never a boolean that has to be translated.
--
-- ── No keys ───────────────────────────────────────────────────────────────
--
-- The bundle contains zero key material. `--keys` is bound to the file picker;
-- an empty picker resolves to nsz's own default search (~/.switch/prod.keys,
-- ~/.config/nsz/prod.keys, then prod.keys beside the executable), which is what
-- a user who already keeps keys in ~/.switch expects. Nothing is written when a
-- run cannot load keys.
--
-- ── Binaries, not the Python source ───────────────────────────────────────
--
-- `nsz.py` depends on `pycryptodome` and `zstandard`, both compiled extensions.
-- Shipping source would mean wheels for every platform and Python ABI at run
-- time, which a plugin cannot do offline. Upstream publishes self-contained CLI
-- builds, so the bundle carries those, with each per-platform SHA-256 pinned in
-- `plugin.json` and re-verified by Core before every run.
--
--   windows_x64    bin/windows/x86_64/nsz.exe   341b395c18679bf4c01f0bf2fb0e22e315a64b34fad51064781f5155a978883d
--   windows_arm64  bin/windows/arm64/nsz.exe    36da3d5da69e22941531e05e605c6946e04d3ab1a2f561175b169ed246ff4333
--   linux_x64      bin/linux/x86_64/nsz         112b39019ebe284b9a6f8c1d4e28205d79f5cc8ae935508ad1b5049b7d5ffb28
--   linux_arm64    bin/linux/arm64/nsz          ac5d04a4bdc60c07ae1aac583e6a4c98d367300e4fa2700a7cecf46d69886e8c
--   macos_arm64    bin/macos/arm64/nsz          4df508f8fd0aa28320e99063b73a5402b9877e17adb14621d8907b9c0c6d35f6
--
-- Upstream 5.0.0 publishes no Intel macOS build, so `macos_x64` is absent from
-- `environments` and Core reports the plugin as unsupported there rather than
-- handing an ARM binary to Rosetta, which cannot run it.
--
-- ── About the artifact ────────────────────────────────────────────────────
--
-- `stage_nsz/` is packaged by `scripts/package_orplug.py`, which validates the
-- staged manifest first. Verified 2026-12-11:
--
--   * `plugin.json` validates against orplug.v3.schema.json and `ui.json`
--     against `$defs/ui` (jsonschema, Draft 2020-12);
--   * the archive holds 9 entries, no symlinks, modes 0644/0755, 54,012,381
--     bytes; rebuilding from the stage directory is byte-identical;
--   * every per-platform digest in `plugin.json` matches the file inside the
--     archive for all three actions;
--   * the extracted Linux binary runs (`--help` exits 0) and accepts exactly
--     the argv each action declares — with no keys it stops at
--     `Could not load keys file.` and exits 1, which is the documented
--     `successExitCodes` behaviour rather than a crash.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nsz/5.0.0/nsz-5.0.0.orplug
--
-- HTTP 200 after FRS indexing, 54,012,381 bytes, SHA-256 below, byte-identical
-- to the local build.
--
-- `min_core_version` is 4.3.0, the first Core that runs a v3 manifest with
-- several actions. No ALTER TABLE: 0023 already added `schema_version` and
-- `actions_json`. Re-running this file is a no-op (ON CONFLICT / INSERT OR
-- IGNORE).

-- 1. The plugin listing — the mutable pointer to the current release.
INSERT INTO plugins
  (id, name, version, min_core_version, publisher_id, publisher_name, publisher_verified,
   category, description, readme_markdown, routes_json, platforms_json,
   download_url, sha256, icon, downloads, schema_version, actions_json)
VALUES
  (
    'nsz',
    'NSZ',
    '5.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'Compress NSP/XCI to NSZ/XCZ, decompress back, and verify dumps. Uses the prod.keys you supply; no keys are bundled.',
    concat_ws(char(10),
    '### NSZ',
    '',
    'Compress Nintendo Switch dumps to `.nsz` and `.xcz`, decompress them back,',
    'and verify them against their hashes.',
    '',
    'This is [nicoboss/nsz](https://github.com/nicoboss/nsz) 5.0.0, MIT licensed,',
    'packaged as self-contained binaries for Windows, Linux and macOS.',
    '',
    '#### No keys are included',
    '',
    'NSZ ships no key material. It parses NCA headers, so it needs `prod.keys` —',
    'the one you already have:',
    '',
    '1. the file you pick in the dialog, passed as `--keys`;',
    '2. `~/.switch/prod.keys`, then `~/.switch/keys.txt`;',
    '3. `~/.config/nsz/prod.keys`, `~/.config/nsz/keys.txt`;',
    '4. `prod.keys` next to the executable.',
    '',
    'Leave the picker empty if your keys already live in `~/.switch`. A run that',
    'cannot find keys stops with `Could not load keys file.` and writes nothing.',
    '',
    '#### Actions',
    '',
    '| Action | Routes | What it does |',
    '| --- | --- | --- |',
    '| Compress | NSP -> NSZ, XCI -> XCZ | Compresses the container with zstd |',
    '| Decompress | NSZ -> NSP, XCZ -> XCI | Restores the original NSP or XCI |',
    '| Verify | — | Checks a dump against its hashes, writing nothing |',
    '',
    '**Level** is `-l`: 15 (fast), 18 (the NSZ default) or 22 (maximum — smallest',
    'file, hours on a large game). **Mode** is `--solid` (smallest output, but the',
    'archive has to be installed or decompressed before play) or `--block`',
    '(slightly larger, mountable with random read access).',
    '',
    '#### Why binaries',
    '',
    '`nsz.py` needs `pycryptodome` and `zstandard`, both compiled extensions. A',
    'plugin cannot build or fetch wheels for every platform and Python ABI at run',
    'time, so this bundle ships upstream''s self-contained CLI builds instead: the',
    'same code, the same flags, no build step on your machine.',
    '',
    '#### Platforms',
    '',
    'Windows x86_64 and arm64, Linux x86_64 and arm64, macOS arm64. Upstream 5.0.0',
    'publishes no Intel macOS build, so Intel Macs are not covered.',
    '',
    'Each binary''s SHA-256 is pinned in the manifest and verified before every run.',
    '',
    '#### Licence',
    '',
    'MIT — Copyright (c) 2019 Nico Bosshard and Blake Warner.',
    'Source and issue tracker: [nicoboss/nsz](https://github.com/nicoboss/nsz).'
    ),
    '["NSP -> NSZ","XCI -> XCZ","NSZ -> NSP","XCZ -> XCI"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nsz/5.0.0/nsz-5.0.0.orplug',
    '47548b109067006d67230775a723630bb591e199a537c84217ac5e1a8da1e112',
    'archive',
    0,
    3,
    '[{"id":"compress","label":"Compress","description":"NSP to NSZ, XCI to XCZ.","routes":[{"from":"NSP","to":"NSZ"},{"from":"XCI","to":"XCZ"}]},{"id":"decompress","label":"Decompress","description":"NSZ to NSP, XCZ to XCI.","routes":[{"from":"NSZ","to":"NSP"},{"from":"XCZ","to":"XCI"}]},{"id":"verify","label":"Verify","description":"Check a dump against its hashes without writing anything.","routes":[]}]'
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

-- 2. The release ledger row for 5.0.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'nsz',
    '5.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/nsz/5.0.0/nsz-5.0.0.orplug',
    '47548b109067006d67230775a723630bb591e199a537c84217ac5e1a8da1e112'
  );
