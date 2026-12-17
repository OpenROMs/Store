-- Migration 0031 — legacypatch 1.1.0: BSP support, and the rest of the legacy formats.
--
-- A data migration, not a schema change. It moves the `legacypatch` listing to
-- 1.1.0 and appends the matching `plugin_versions` ledger row. The 1.0.0 row
-- written by migration 0030 is untouched: the ledger is append-only, so both
-- releases stay installable.
--
-- ── What 1.1.0 adds ───────────────────────────────────────────────────────
-- BSP, the scripted patch format behind Pokemon Prism and Polished Crystal. It
-- is not a diff: the file is a bytecode program that edits the ROM, with 256
-- word variables, a stack, SHA-1 verification, embedded IPS patches, nested
-- scripts and option menus. The format is public domain
-- (github.com/aaaaaa123456789/bsp, specification 0.6.0) and the implementation
-- was diffed against the upstream reference patcher on nine scripts covering
-- arithmetic, bulk data, shifts, 64-bit maths, the stack, SHA-1, embedded IPS,
-- nested scripts and resizing: byte-identical output in every case.
--
-- BSP has no magic number, so it is detected by its `.bsp` extension or chosen
-- in the Format dropdown; a BPS patch renamed to `.bsp` still resolves through
-- its BPS1 magic. Menus are answered through the new "Menu answers" field,
-- which the bundle's adapter expands into repeated `--menu` flags.
--
-- The other formats were chased to their sources and stay refused, now with the
-- findings written down: `.fst` (UniPatcher discussion #57 — a request with no
-- format behind it), `.xpc` (#3) and `.nmp` (#2) — title-only discussions with
-- no body, no comments and no links — `.cp` (issue #69, "Cheat Patcher", no
-- layout and no sample) and `.so` (discussion #113, SolidPatcher's private
-- format, distributed only through that closed-source tool). SPATCH turned out
-- not to be a container at all: StealthPatch writes plain IPS files and stores
-- the extra data as ordinary records past the source length, which the IPS
-- applier already zero-extends into.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- `stage_legacypatch/` is packaged by `scripts/package_orplug.py` from
-- OpenROMs/LegacyPatch v1.1.0 (tag on main, merge b173154):
--
--   git archive v1.1.0 legacypatch legacypatch.py LICENSE README.md
--
-- and wrapped with `plugin.json`, `ui.json`, `scripts/run.py`, `PLUGIN.md` and
-- `ATTRIBUTION.md`. Pure Python 3.10+, standard library only.
--
-- Verified 2026-12-17:
--
--   * `python3 scripts/orplug_manifest.py stage_legacypatch` passes against the
--     canonical `orplug.v3.schema.json` and `$defs/ui`; element ids are unique
--     across both tabs, and the new `menu` field is declared by the apply args;
--   * the packaged archive was unpacked and all three paths ran: a BSP script
--     with a two-option menu wrote the chosen option into the ROM (exit 0), an
--     IPS fixture wrote `0xAB` at `0x10` (exit 0), and `SXIOPO` wrote `0xAD` at
--     `0x11E9` on an iNES fixture (exit 0); an empty `--menu` value is dropped
--     by the adapter as intended;
--   * the toolkit's own suite is 134 tests, green on Windows, Linux and macOS
--     for Python 3.10, 3.12 and 3.13 (CI run 50179026482).
--
-- Upload target (SourceForge FRS), not yet uploaded: the build host cannot
-- reach SourceForge — it drops SSH connections before key exchange and returns
-- 403 on the login endpoint — so the archive is built, unpacked and verified
-- locally but the transfer is still pending. From a host SourceForge serves:
--
--   printf -- '-mkdir /home/frs/project/openrom-plugins/m5dev/legacypatch/1.1.0\n' \
--     | sftp "$SF_USER@frs.sourceforge.net"
--   rsync -av -e ssh legacypatch-1.1.0.orplug \
--     "$SF_USER@frs.sourceforge.net:/home/frs/project/openrom-plugins/m5dev/legacypatch/1.1.0/"
--
-- Then confirm the URL answers 200 and serves 61,594 bytes with the SHA-256
-- below before applying this migration; the storefront refuses a download whose
-- digest does not match, so a missing file is a dead listing:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.1.0/legacypatch-1.1.0.orplug
--
-- `plugin_versions` is append-only: this file uses INSERT OR IGNORE, so
-- re-running it is a no-op. The `plugins` upsert updates every column except
-- `downloads`, so a live counter is never reset.

-- The M5 Dev publisher identity, owned by the existing M5Devs account.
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
    'legacypatch',
    'LegacyPatch',
    '1.1.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Patchers',
    'Apply the patch formats modern tools dropped — IPS, IPS32, BPS, UPS, APS, PPF, DPS, EBP, BSP — and bake Game Genie codes for NES, SNES, Game Boy and Mega Drive into a ROM. Pure Python, no compiled dependencies.',
    concat_ws(char(10),
    '### LegacyPatch',
    ' ',
    'Modern patchers handle BPS and forget the rest. LegacyPatch applies the formats',
    'that are still sitting in ROM-hacking archives — including BSP, the scripted',
    'patcher behind Pokemon Prism — and writes Game Genie codes into the ROM itself,',
    'which is what a flash cart or an emulator without a cheat engine needs.',
    ' ',
    'It is pure Python 3.10+ with no dependencies, so the same bundle runs on',
    'Windows, Linux and macOS without a compiler or a wheel.',
    ' ',
    '#### Formats',
    ' ',
    '| Format | Notes |',
    '| --- | --- |',
    '| IPS, IPS32 | Lunar IPS compatible; IPS32 for offsets past 16 MiB |',
    '| BPS | byuu''s format, CRC32 of source and target verified |',
    '| UPS | XOR patch, source and target CRC32 verified |',
    '| APS | GBA and N64 variants, checksums verified |',
    '| PPF 1/2/3 | PlayStation images, PPF3 undo data supported |',
    '| DPS | Dirge''s patch system |',
    '| EBP | EarthBound IPS variant |',
    '| BSP | Pokemon Prism scripted patches: variables, stack, SHA-1, embedded IPS, menus |',
    ' ',
    'The format is read from the patch magic bytes, so a mislabelled extension is',
    'harmless. BSP has no magic at all — the whole file is bytecode, executed from',
    'address zero — so it is recognised by its `.bsp` extension or chosen in the',
    'Format dropdown. A BPS patch renamed to `.bsp` still resolves through its magic.',
    ' ',
    'Checksum-carrying formats refuse a ROM that is not the dump the patch was',
    'built for instead of producing a subtly broken image. BSP has no checksum of',
    'its own: its script decides what to verify, often a SHA-1 of the whole image.',
    ' ',
    '#### BSP menus',
    ' ',
    'A BSP can ask questions. Answer them in the **Menu answers** field, in order:',
    '`1,0` picks the second option, then the first. A menu with a single option',
    'answers itself, since there is nothing to choose. A question with no answer is',
    'reported together with its options rather than guessed, because a wrong answer',
    'silently produces the wrong ROM.',
    ' ',
    '#### Game Genie',
    ' ',
    '| Console | Code shapes |',
    '| --- | --- |',
    '| NES | 6 letters (no compare), 8 letters (with compare byte) |',
    '| SNES | 8 letters with a `-`, LoROM/HiROM/ExHiROM addressing |',
    '| Game Boy | 9 hex digits with two `-`, optional compare byte |',
    '| Mega Drive | 8 letters, or `AAAAAA:DDDD` hex |',
    ' ',
    'The console comes from the ROM header when there is one — iNES for NES, the',
    'Nintendo logo and $0143 map mode for Game Boy, the SNES internal header at',
    '`$FFC0`/`$FFD5` — and can be forced for headerless dumps. All-letter codes are',
    'ambiguous between NES and SNES, so those need the header or an explicit choice.',
    ' ',
    'A compare byte is honoured: when the ROM byte differs, the code is reported as',
    'skipped and nothing is written, because it would not have fired in an emulator',
    'either.',
    ' ',
    '#### Not implemented, on purpose',
    ' ',
    '`FST`, `XPC`, `NMP`, `.cp` and `.so` are recognised and refused with an',
    'explanation: no public specification, reference implementation or downloadable',
    'sample exists for any of them. SPATCH turned out not to be a container at all —',
    'the StealthPatch tool writes plain IPS files, keeping the extra data as ordinary',
    'records past the source length — so SPATCH patches apply here as IPS.',
    ' ',
    '#### Verified',
    ' ',
    '61,594 bytes, SHA-256 `dbe1e910...518f541b`. The archive was unpacked and all',
    'three paths were exercised: a BSP script with a two-option menu wrote the chosen',
    'option into the ROM, an IPS patch wrote `0xAB` at offset `0x10`, and `SXIOPO`',
    'wrote `0xAD` at `0x11E9` on an iNES fixture. The BSP machine itself was diffed',
    'against the upstream reference patcher on nine scripts, byte-identical each time.',
    ' ',
    '#### Licence',
    ' ',
    'GPL-3.0-or-later. Clean-room Python: no code was copied from Lunar IPS,',
    'Floating IPS, UniPatcher, RomPatcher.js or the emulator cheat engines, which',
    'are credited in `ATTRIBUTION.md` because the byte layouts are theirs. The BSP',
    'machine was written from the public-domain specification.',
    ' ',
    'Source, tests and issue tracker: [OpenROMs/LegacyPatch](https://github.com/OpenROMs/LegacyPatch).'
    ),
    '["ROM -> ROM"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.1.0/legacypatch-1.1.0.orplug',
    'dbe1e91034394bcfeac69d49e054706281bce03c5a1af4d4a808c082518f541b',
    'wrench',
    0,
    3,
    '[{"id":"apply","label":"Apply legacy patch","description":"Apply an IPS, IPS32, BPS, UPS, APS, PPF, DPS, EBP or BSP patch to a ROM.","routes":[{"from":"ROM","to":"ROM"}]},{"id":"game_genie","label":"Game Genie coder","description":"Decode Game Genie codes and write the values into a copy of the ROM.","routes":[{"from":"ROM","to":"ROM"}]}]'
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

-- 2. The release ledger row for 1.1.0. The 1.0.0 row from migration 0030 stays.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'legacypatch',
    '1.1.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.1.0/legacypatch-1.1.0.orplug',
    'dbe1e91034394bcfeac69d49e054706281bce03c5a1af4d4a808c082518f541b'
  );
