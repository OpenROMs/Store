-- Migration 0025 — Dreamcast Toolkit 1.0.0: IP.BIN editor, GDI inspector,
-- and Universal Dreamcast Patcher v2.1.7 (.dcp) builder/applier.
--
-- `dctool` is a standalone extraction of the Dreamcast modules that shipped
-- inside OpenROM. Six process actions share one per-platform binary:
--
--   ipbin read <in> --json
--   ipbin write <in> <out> --product-name ... --region ... --vga ... --json
--   gdi info <gdi> --output <json> --quiet
--   gdi extract-ipbin <gdi> <out>
--   dcp build <original-dir> <modified-dir> <out.dcp> --progress --json
--   dcp apply <dcp> <disc-dir> <output-dir> --progress --json
--
-- xdelta3 is staged beside dctool in every environment, so `dcp build` emits
-- deltas and `dcp apply` can consume them with no extra tool on PATH. If a
-- delta is missing or xdelta3 cannot run, apply fails instead of writing a
-- partial tree.
--
-- ── Binaries, not the Python source ───────────────────────────────────────
--
-- `stage_dctool/fetch_binaries.sh` downloads the `OpenROMs/dctool` v1.0.0
-- release archives and the OpenROMs xdelta3 builds, then checks each file
-- against the digest pinned in `plugin.json` or `xdelta3-sha256.json`. The
-- binaries are not committed (see .gitignore), matching stage_nsz.
--
--   windows_x64    bin/windows/x86_64/dctool.exe   cdb262c3946aa04e59656cefdbe31a45beee298a65ce98021b395d77b9c61998
--   linux_x64      bin/linux/x86_64/dctool         12a54ca569498384e3e8ab1618e11483784d0adf0df4fcba694ad2329c667876
--   linux_arm64    bin/linux/arm64/dctool          512f156565eaa100425e49e16aa51706507e0547ecf5ad8945d23de99ce8acdb
--   macos_x64      bin/macos/x86_64/dctool         a313954d4ce922b7feb4a74a28c1514ee14d05d70400dab9cd72b1ba8b402314
--   macos_arm64    bin/macos/arm64/dctool          fa8f0dc3ad1cbeb28422e9e641ef20f3d53138bde36025a5121df4e2428e4097
--
-- Windows arm64 is absent: dctool 1.0.0 publishes no such build, so Core reports
-- the plugin as unsupported instead of handing it an emulated binary.
--
-- ── About the artifact ────────────────────────────────────────────────────
--
-- `stage_dctool/` is packaged by `scripts/package_orplug.py`, which validates
-- the staged manifest against orplug.v3.schema.json and `$defs/ui` first.
-- Verified 2026-12-11:
--
--   * the archive holds 15 entries, no symlinks, modes 0644/0755, 1,622,985 bytes;
--   * rebuilding from the stage directory is byte-identical;
--   * every per-platform digest in `plugin.json` matches the file inside the
--     archive for all six actions;
--   * the extracted Linux x86_64 binary runs (`--version` exits 0) and accepts
--     exactly the argv each action declares;
--   * an IP.BIN write/read round-trip, GDI inspect/extract, and DCP build/apply
--     round-trip (including an xdelta3 delta) all completed on Linux x86_64.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.0.0/dctool-1.0.0.orplug
--
-- HTTP 200 after FRS indexing, 1,622,985 bytes, SHA-256 below, byte-identical to
-- the local build.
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
    'dctool',
    'Dreamcast Toolkit',
    '1.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Sega',
    'Edit Dreamcast IP.BIN, inspect GDI track layouts, and build or apply Universal Dreamcast Patcher v2.1.7 .dcp patches. xdelta3 is bundled for lossless deltas.',
    '### Dreamcast Toolkit

Edit Dreamcast `IP.BIN`, inspect `GDI` track layouts, and build or apply
[Universal Dreamcast Patcher](https://github.com/DerekPascarella/UniversalDreamcastPatcher)
v2.1.7 `.dcp` patches.

Everything runs locally. No disc image, boot sector, or patch is uploaded.

This bundle wraps [`OpenROMs/dctool`](https://github.com/OpenROMs/dctool)
1.0.0, a standalone extraction of the Dreamcast modules in
[`M5Devs/OpenROM`](https://github.com/M5Devs/OpenROM). It is GPL-3.0-or-later.

#### What it does

| Tab | Action | Result |
| --- | --- | --- |
| IP.BIN | Read fields | Prints the decoded boot sector as JSON |
| IP.BIN | Write IP.BIN | Rewrites product name/number/version, date, boot filename, region and VGA flag |
| GDI | Inspect tracks | Writes the track table (number, LBA, type, sector size, filename, size) as JSON |
| GDI | Extract IP.BIN | Reads the 2048-byte boot sector from the high-density data track |
| Build DCP | Build DCP | Creates a UDP v2.1.7 patch; changed files become xdelta3 deltas |
| Apply DCP | Apply DCP | Rebuilds the patched disc tree in a new output folder |

#### Compatibility

`.dcp` uses the UDP v2.1.7 ZIP layout: `bootsector/IP.BIN` for a replacement
boot sector, ordinary relative paths for whole replacement files, and
`xdelta/<path>.xdelta` for xdelta3 deltas. The same layout is produced and
applied by OpenROM and by the `dctool` CLI.

`xdelta3` is bundled beside `dctool`, so building or applying a delta patch needs
no separate install. A patch that contains xdelta entries and cannot find
`xdelta3` fails instead of writing a partial tree.

#### Platforms

Windows x86_64, Linux x86_64 and arm64, macOS x86_64 and arm64. Windows arm64 is
not covered because `dctool` 1.0.0 has no Windows arm64 build; Core reports the
plugin as unsupported there rather than emulating it.

Each `dctool` digest is pinned in `plugin.json` and verified before every run.
`xdelta3-sha256.json` records the helper digests.

#### Credits

`dctool` — GPL-3.0-or-later, from OpenROM. `xdelta3` — Apache-2.0, from
[jmacd/xdelta](https://github.com/jmacd/xdelta). See `LICENSE` and
`LICENSE.xdelta3` in the bundle.',
    '[]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.0.0/dctool-1.0.0.orplug',
    '60d1bac83715aa4c05d8032b63253f2dd51dd5e7fc51ee3e8059a20d515f0da7',
    'archive',
    0,
    3,
    '[{"id":"ipbin_read","label":"Read IP.BIN","description":"Decode the boot sector fields as JSON in the run log.","routes":[]},{"id":"ipbin_write","label":"Write IP.BIN","description":"Write a modified IP.BIN with the selected fields, region and VGA flag.","routes":[]},{"id":"gdi_info","label":"Inspect GDI","description":"Write the track table as JSON.","routes":[]},{"id":"gdi_extract_ipbin","label":"Extract IP.BIN","description":"Extract the boot sector from the high-density data track.","routes":[]},{"id":"dcp_build","label":"Build DCP","description":"Build a UDP v2.1.7 patch with xdelta3 deltas for changed files.","routes":[]},{"id":"dcp_apply","label":"Apply DCP","description":"Apply a UDP v2.1.7 patch into a new disc directory.","routes":[]}]'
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

-- 2. The release ledger row for 1.0.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'dctool',
    '1.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/dctool/1.0.0/dctool-1.0.0.orplug',
    '60d1bac83715aa4c05d8032b63253f2dd51dd5e7fc51ee3e8059a20d515f0da7'
  );
