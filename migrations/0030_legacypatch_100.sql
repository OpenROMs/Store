-- Migration 0030 — legacypatch 1.0.0: the formats modern tools dropped.
--
-- A data migration, not a schema change. It adds the `legacypatch` listing, its
-- two actions, and the matching append-only `plugin_versions` ledger row.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- `stage_legacypatch/` is packaged by `scripts/package_orplug.py` from
-- OpenROMs/LegacyPatch v1.0.0: the package, launcher, README and LICENSE are
-- exported verbatim from the release tag
--
--   git archive v1.0.0 legacypatch legacypatch.py LICENSE README.md
--
-- and wrapped with `plugin.json`, `ui.json`, `scripts/run.py`, `PLUGIN.md` and
-- `ATTRIBUTION.md`. Pure Python 3.10+, standard library only — no compiled
-- extensions and no wheels, so the same files run on Windows, Linux and macOS.
--
-- Formats: IPS, IPS32, BPS, UPS, APS (GBA and N64), PPF 1/2/3, DPS and EBP.
-- Game Genie: NES (6 and 8 letters), SNES, Game Boy and Mega Drive, in letters
-- or the `AAAAAA:DDDD` hex form. `.spatch`, `.bsp`, `.fst`, `.xpc`, `.nmp`,
-- `.cp` and `.so` are detected and refused with an explanation rather than
-- guessed at: no public specification exists for them.
--
-- `scripts/run.py` is a 40-line adapter: the UI offers `auto` for the console,
-- memory map and format, and the adapter drops an `auto`/empty pair before
-- calling `legacypatch.cli.main`, so the release is used unmodified.
--
-- Verified 2026-12-17:
--
--   * `python3 scripts/orplug_manifest.py stage_legacypatch` passes against the
--     canonical `orplug.v3.schema.json` and `$defs/ui`; element ids are unique
--     across both tabs;
--   * the packaged archive was unpacked and both actions ran: `apply` with an
--     IPS fixture wrote `0xAB` at `0x10` (exit 0), `game-genie` with
--     `SXIOPO,GOSSIP` wrote `0xAD` at `0x11E9` and `0xAD` at `0x51ED` (exit 0),
--     and an empty code list exited 1 with "no codes given";
--   * `auto` for `--format`, `--system` and `--mapping` is dropped as intended,
--     and an explicit `--system nes` is passed through.
--
-- Upload target (SourceForge FRS), not yet uploaded: the build host cannot
-- reach SourceForge — it drops SSH connections before key exchange — so the
-- archive is built, unpacked and verified locally but the transfer is still
-- pending. From a host SourceForge does not block:
--
--   printf -- '-mkdir /home/frs/project/openrom-plugins/m5dev/legacypatch\n-mkdir /home/frs/project/openrom-plugins/m5dev/legacypatch/1.0.0\n' \
--     | sftp "$SF_USER@frs.sourceforge.net"
--   rsync -av -e ssh legacypatch-1.0.0.orplug \
--     "$SF_USER@frs.sourceforge.net:/home/frs/project/openrom-plugins/m5dev/legacypatch/1.0.0/"
--
-- Then confirm the URL answers 200 and serves 52,062 bytes with the SHA-256
-- below before applying this migration; the storefront refuses a download
-- whose digest does not match, so a missing file is a dead listing:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.0.0/legacypatch-1.0.0.orplug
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
    '1.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Patchers',
    'Apply the patch formats modern tools dropped — IPS, IPS32, BPS, UPS, APS, PPF, DPS, EBP — and bake Game Genie codes for NES, SNES, Game Boy and Mega Drive into a ROM. Pure Python, no compiled dependencies.',
    concat_ws(char(10),
    '### LegacyPatch',
    ' ',
    'Modern patchers handle BPS and forget the rest. LegacyPatch applies the formats',
    'that are still sitting in ROM-hacking archives — and writes Game Genie codes',
    'into the ROM itself, which is what a flash cart or an emulator without a cheat',
    'engine needs.',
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
    ' ',
    'The format is read from the patch magic bytes, so a mislabelled extension is',
    'harmless. Checksum-carrying formats refuse a ROM that is not the dump the patch',
    'was built for instead of producing a subtly broken image.',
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
    '`.spatch`, `.bsp`, `.fst`, `.xpc`, `.nmp`, `.cp` and `.so` are recognised and',
    'refused with an explanation. None has a public specification, a reference',
    'implementation or a documented sample, so implementing them would mean',
    'inventing a container format. An IPS32 patch shipped under a `.spatch` name',
    'still applies: the magic bytes are what count.',
    ' ',
    '#### Verified',
    ' ',
    '52,062 bytes, SHA-256 `62117138...e18cca8`. The archive was unpacked and both',
    'actions were exercised: an IPS patch wrote `0xAB` at offset `0x10`, and',
    '`SXIOPO`/`GOSSIP` wrote `0xAD` at `0x11E9` and `0x51ED` on an iNES fixture.',
    'The toolkit''s own suite builds every patch by hand from its published layout,',
    'so a passing run means the appliers agree with the specification rather than',
    'with themselves.',
    ' ',
    '#### Licence',
    ' ',
    'GPL-3.0-or-later. Clean-room Python: no code was copied from Lunar IPS,',
    'Floating IPS, UniPatcher, RomPatcher.js or the emulator cheat engines, which',
    'are credited in `ATTRIBUTION.md` because the byte layouts are theirs.',
    ' ',
    'Source, tests and issue tracker: [OpenROMs/LegacyPatch](https://github.com/OpenROMs/LegacyPatch).'
    ),
    '["ROM -> ROM"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.0.0/legacypatch-1.0.0.orplug',
    '62117138ebd0d8391851d4b0964e7ac3292ef0e37e4097e7f5bf90207e18cca8',
    'wrench',
    0,
    3,
    '[{"id":"apply","label":"Apply legacy patch","description":"Apply an IPS, IPS32, BPS, UPS, APS, PPF, DPS or EBP patch to a ROM.","routes":[{"from":"ROM","to":"ROM"}]},{"id":"game_genie","label":"Game Genie coder","description":"Decode Game Genie codes and write the values into a copy of the ROM.","routes":[{"from":"ROM","to":"ROM"}]}]'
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
    'legacypatch',
    '1.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/legacypatch/1.0.0/legacypatch-1.0.0.orplug',
    '62117138ebd0d8391851d4b0964e7ac3292ef0e37e4097e7f5bf90207e18cca8'
  );
