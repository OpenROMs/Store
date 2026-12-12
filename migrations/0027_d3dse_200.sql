-- Migration 0027 — d3DSe 2.0.0: the 3DS toolkit, in one bundle.
--
-- This is a data migration, not a schema change. It moves the `d3dse` listing
-- from 1.0.0 to 2.0.0, replaces its two-action `actions_json` with the nine the
-- new manifest declares, and appends the matching `plugin_versions` ledger row
-- so the version selector can still reach 1.0.0.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- d3DSe 2.0.0 is the all-in-one 3DS toolkit: it replaces b3DS, ctrtool,
-- 3dstool, HackingToolkit9DS and SEEDconv for the jobs OpenROM needs, while
-- keeping 1.0.0's rule that no key material is ever bundled.
--
-- `stage_d3dse/` is packaged by `scripts/package_orplug.py` from the
-- OpenROMs/d3DSe checkout at tag v2.0.0, with the staged manifest validated
-- against the canonical `orplug.v3.schema.json` (and `$defs/ui` for the
-- sidecar) before a byte is written. Verified 2026-12-12:
--
--   * `plugin.json` and `ui.json` validate against orplug.v3.schema.json;
--   * the archive holds 26 entries, no symlinks, modes 0644/0755, 64,764 bytes;
--   * rebuilding from the stage directory is byte-identical, and repackaging a
--     clean `git archive` of tag v2.0.0 reproduces the same digest, so the
--     digest below is reproducible from the tag alone;
--   * the archive was extracted and every declared action was executed with
--     exactly the argv in `plugin.json` against synthetic NCSD/NCCH/CIA
--     fixtures — all nine exited 0, and the rebuilt image round-tripped its
--     RomFS payload.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/2.0.0/d3dse-2.0.0.orplug
--
-- HTTP 200, 64,764 bytes, SHA-256 below, byte-identical to the local build.
--
-- ── What changed since 1.0.0 ─────────────────────────────────────────────
-- * **Seven new actions**: `cia_to_cci`, `cci_to_cia`, `trim`, `bundle_azahar`,
--   `extract`, `rebuild` and `info`, each with its own UI tab.
-- * **One entrypoint.** Every action now runs `d3dse.py` with its subcommand as
--   the first argument, so the bundle ships the real CLI instead of the two
--   wrapper scripts (which stay in the archive for anyone calling them).
-- * **New extensions** — `.bcci`, `.bcxi` and `.bcia`, the Azahar bundles.
-- * **`min_core_version` is unchanged at 4.3.0**: the manifest still uses
--   `kind: python` with `field` arguments, and optional pickers still arrive as
--   a single empty argument, which the CLI already tolerates.
--
-- The readme keeps the `concat_ws(char(10), ...)` pattern, but blank lines are
-- written as a single space: `concat_ws` drops empty strings, which is why the
-- 1.0.0 readme lost its paragraph breaks and its table never rendered.
--
-- `plugin_versions` is append-only: this file uses INSERT OR IGNORE, so
-- re-running it is a no-op and 1.0.0 stays downloadable.
--
-- Re-running is safe: the upsert updates every column *except* `downloads`
-- (never resetting a live counter).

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
   download_url, sha256, icon, downloads, schema_version, actions_json)
VALUES
  (
    'd3dse',
    'd3DSe',
    '2.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'The all-in-one Nintendo 3DS toolkit: decrypt, convert .cia <-> .cci, trim, bundle for Azahar, extract and rebuild ExeFS/RomFS, and inspect titles, with the aes_keys.txt you supply. No keys are bundled.',
    concat_ws(char(10),
    '### d3DSe',
    ' ',
    'One Python 3.10+ program for the whole 3DS pipeline. It replaces `b3DS`,',
    '`ctrtool`, `3dstool`, `HackingToolkit9DS` and `SEEDconv` for the jobs OpenROM',
    'does, and it keeps the one rule that matters: **no key material is bundled**,',
    'ever.',
    ' ',
    '#### What it does',
    ' ',
    '| Action | Route | What it does |',
    '| --- | --- | --- |',
    '| Decrypt | 3DS -> 3DS-Decrypted | Removes the AES layer so emulators and tools can read the image |',
    '| Encrypt | 3DS-Decrypted -> 3DS | Puts the layer back, restoring the original bytes |',
    '| CIA to CCI | CIA -> 3DS | Repacks an installable `.cia` as a cartridge image |',
    '| CCI to CIA | 3DS -> CIA | Repacks a cartridge image as an installable `.cia` |',
    '| Trim | 3DS -> 3DS-Trimmed | Drops the trailing `0xFF` padding a dump carries |',
    '| Bundle for Azahar | 3DS -> BCCI | Packs a game, its update and its DLC into one bundle |',
    '| Extract | - | Unpacks ExeFS and RomFS into an editable tree |',
    '| Rebuild | - | Packs that tree back into a hash-correct image |',
    '| Inspect | - | Prints the headers, titles, Title ID, crypto and layout |',
    ' ',
    '#### No keys are included',
    ' ',
    'd3DSe contains no key material and never will. It reads the keys you already',
    'have, from `~/.3ds/aes_keys.txt`, from `$D3DSE_KEYS`, or from the file you pick',
    'in the dialog:',
    ' ',
    '```ini',
    'slot0x2CKeyX = <32 hex characters>   # required',
    'slot0x25KeyX = <32 hex characters>   # 7.x titles',
    'slot0x18KeyX = <32 hex characters>   # New3DS 9.3 titles',
    'slot0x1BKeyX = <32 hex characters>   # New3DS 9.6 titles',
    'slot0x3DKeyX = <32 hex characters>   # .cia only',
    '```',
    ' ',
    'Only the slots an image actually needs have to be present. A missing key is',
    'reported with the exact line to add, and nothing is written when a run fails.',
    ' ',
    '#### New in 2.0.0',
    ' ',
    '- **`.cia` <-> `.cci`** in both directions, with the CBC layer peeled off or',
    '  applied per content and the ticket/TMD rebuilt so the result installs.',
    '- **Azahar bundles** (`.bcci`, `.bcxi`, `.bcia`): a plain USTAR archive with',
    '  the base game first and the update and DLC beside it, which is what Azahar',
    '  2127.0 expects from a single-file game.',
    '- **Extract and rebuild**: `header.bin`, `exheader.bin`, `exefs/` and `romfs/`',
    '  per partition, with the RomFS directory and file tables, the chained hash',
    '  buckets and all three IVFC levels recomputed on the way back in, so an',
    '  edited tree produces an image that boots.',
    '- **Inspect** with a `--json` mode for machines: NCSD/NCCH/CIA headers, SMDH',
    '  titles and publisher, seed status and the partition layout.',
    '- **Trim / pad** for the cartridge padding, and `merge-seeds` for `seeddb.bin`.',
    ' ',
    '#### Verified',
    ' ',
    '64,764 bytes, SHA-256 `7dae066a…ac4cc5`. Before publishing,',
    'the archive was extracted and **every one of the nine actions was executed**',
    'with exactly the argv `plugin.json` declares, against synthetic NCSD, NCCH and',
    'CIA fixtures: decrypt, encrypt, both conversions, trim, bundle, extract,',
    'rebuild and inspect all exited 0, the rebuilt image round-tripped its RomFS',
    'file, and re-packaging the same staged tree reproduced the same digest.',
    ' ',
    'The 160-test suite passes on Linux, macOS and Windows for Python 3.10 to 3.13,',
    'including the 60 tests from 1.0.0 unchanged, so the 2.0.0 CLI is a strict',
    'superset of the one OpenROM already runs.',
    ' ',
    '#### Licence',
    ' ',
    'GNU General Public License v3.0 or later (GPL-3.0-or-later).',
    'Source, tests and issue tracker: [OpenROMs/d3DSe](https://github.com/OpenROMs/d3DSe).'
    ),
    '["3DS -> 3DS-Decrypted","3DS-Decrypted -> 3DS","CIA -> 3DS","3DS -> CIA","3DS -> 3DS-Trimmed","3DS -> BCCI"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/2.0.0/d3dse-2.0.0.orplug',
    '7dae066a3713b38e4fa22dc64027c7cad82dcd2ca50e726d7b09588955ac4cc5',
    'shield-check',
    0,
    3,
    '[{"id":"decrypt","label":"Decrypt","description":"Remove the AES layer so emulators and tools can read the image.","routes":[{"from":"3DS","to":"3DS-Decrypted"}]},{"id":"encrypt","label":"Encrypt","description":"Put the AES layer back, restoring the original image byte for byte.","routes":[{"from":"3DS-Decrypted","to":"3DS"}]},{"id":"cia_to_cci","label":"CIA to CCI","description":"Repack an installable .cia as a .cci/.3ds cartridge image.","routes":[{"from":"CIA","to":"3DS"}]},{"id":"cci_to_cia","label":"CCI to CIA","description":"Repack a cartridge image as an installable .cia.","routes":[{"from":"3DS","to":"CIA"}]},{"id":"trim","label":"Trim","description":"Drop the trailing 0xFF cart padding a dump carries.","routes":[{"from":"3DS","to":"3DS-Trimmed"}]},{"id":"bundle_azahar","label":"Bundle for Azahar","description":"Pack a game, its update and its DLC into one Azahar bundle.","routes":[{"from":"3DS","to":"BCCI"}]},{"id":"extract","label":"Extract","description":"Unpack ExeFS and RomFS into an editable directory tree.","routes":[]},{"id":"rebuild","label":"Rebuild","description":"Pack an extracted tree back into a hash-correct image.","routes":[]},{"id":"info","label":"Inspect","description":"Describe an image: title, publisher, crypto, partitions and contents.","routes":[]}]'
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

-- 2. The release ledger row for 2.0.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'd3dse',
    '2.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/2.0.0/d3dse-2.0.0.orplug',
    '7dae066a3713b38e4fa22dc64027c7cad82dcd2ca50e726d7b09588955ac4cc5'
  );
