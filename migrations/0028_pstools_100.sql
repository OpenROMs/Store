-- Migration 0028 — pstools 1.0.0: the PlayStation toolkit, in one bundle.
--
-- This is a data migration, not a schema change. It adds the `pstools`
-- listing, its six actions, and the matching append-only `plugin_versions`
-- ledger row.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- pstools 1.0.0 is a C++17 PlayStation toolkit:
--
--   * PS3 ISO decrypt/encrypt with a user-supplied 16-byte disc key;
--   * PS1 BIN/CUE -> PSP EBOOT.PBP and back;
--   * PS4/PS5 .pkg entry extraction, with encrypted entries kept as .enc;
--   * `info` for PS3, PKG, PBP, param.sfo and param.json metadata.
--
-- `stage_pstools/` is packaged by `scripts/package_orplug.py` from the
-- OpenROMs/pstools v1.0.0 release. The staged manifest validates against the
-- canonical `orplug.v3.schema.json` and `$defs/ui`; the archive holds ten
-- entries (five native binaries plus the manifest, UI, README, LICENSE and
-- attribution) with no symlinks and modes 0644/0755.
--
-- Verified 2026-12-12:
--
--   * all five release jobs built and tested on GitHub Actions:
--     windows-x86_64, linux-x86_64, linux-arm64, macos-arm64, macos-x86_64;
--   * the Linux and macOS jobs ran `ldd` / `otool -L` and found no unresolved
--     or non-system shared-library dependency;
--   * each published archive matches its SHA-256 sidecar;
--   * the archive was unpacked and the Linux binary ran `ps1-to-pbp`,
--     `info --json` and `pbp-extract`; the extracted `disc.bin` was
--     byte-identical to the input;
--   * `ctest` covers AES-128-CBC, PS3 region-table round trips, SFO/SFB,
--     PS4 CNT and PS5 param.json, PKG extraction, and PS1 PBP round trips.
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/pstools/1.0.0/pstools-1.0.0.orplug
--
-- HTTP 200, 2,055,109 bytes, SHA-256 below, byte-identical to the local build.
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
    'pstools',
    'pstools',
    '1.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'PlayStation',
    'PlayStation toolkit: decrypt or encrypt PS3 ISOs with your own disc key, build and extract PS1/PSP EBOOT.PBP, extract PS4/PS5 .pkg entries, and inspect param.sfo/param.json. No Sony keys are bundled.',
    concat_ws(char(10),
    '### pstools',
    ' ',
    '`pstools` is a clean C++17 PlayStation toolkit for the jobs OpenROM needs:',
    'PS3 ISO decrypt/encrypt, PS1 to PSP EBOOT.PBP, PS4/PS5 PKG extraction, and',
    'one `info` command that reads `param.sfo` and `param.json`.',
    ' ',
    '#### What it does',
    ' ',
    '| Action | Route | What it does |',
    '| --- | --- | --- |',
    '| Decrypt PS3 ISO | PS3-ISO -> PS3-ISO-Decrypted | Removes the region-table AES layer with your own disc key |',
    '| Encrypt PS3 ISO | PS3-ISO-Decrypted -> PS3-ISO | Puts the layer back, restoring the original bytes |',
    '| PS1 to PSP | PS1 -> PSP | Builds a PSP `EBOOT.PBP` from a BIN/CUE disc |',
    '| Extract PSP EBOOT | PSP -> PS1 | Extracts `EBOOT.PBP` back to `disc.bin` and `disc.cue` |',
    '| Extract PS4/PS5 PKG | PS4-PKG / PS5-PKG -> PKG-Contents | Writes every entry, encrypted entries as `.enc`, plus `pfs.img` |',
    '| Inspect | - | Prints PS3, PKG, PBP and SFO metadata as JSON |',
    ' ',
    '#### No keys are bundled',
    ' ',
    '`pstools` contains no Sony keys and never will. PS3 work needs the 16-byte',
    'disc key you supply, as 32 hex digits or a `.dkey`/`.key` file. Encrypted',
    'PKG entries are written as `.enc` because decrypting them needs per-entry keys',
    'that are intentionally out of scope.',
    ' ',
    '#### Platforms',
    ' ',
    'The 1.0.0 release ships five native binaries in one `.orplug`: Windows x86_64,',
    'Linux x86_64, Linux arm64, macOS arm64 and macOS x86_64. The Linux and macOS',
    'builds are checked with `ldd` / `otool -L` and link only against system',
    'libraries.',
    ' ',
    '#### Verified',
    ' ',
    '2,055,109 bytes, SHA-256 `3ce4ee3e...1cc9b49`. The archive was unpacked and',
    'the Linux binary was exercised through the declared PS1 actions:',
    '`ps1-to-pbp`, `info --json` and `pbp-extract`, with the extracted `disc.bin`',
    'byte-identical to the input. The full C++ test suite covers AES-128-CBC',
    'vectors, PS3 region-table decrypt/encrypt round trips, SFO/SFB readers, PS4',
    'CNT and PS5 param.json metadata, PKG extraction, and PS1 BIN/CUE -> PBP ->',
    'BIN/CUE round trips.',
    ' ',
    '#### Licence',
    ' ',
    'MIT. PlayStation logic is a C++17 port of [DevYukine/rom-converto](https://github.com/DevYukine/rom-converto)',
    '(MIT, pinned at `b0a14ba`). The bundled PSP loader and splash are from the same',
    'project. See `LICENSE` and `ATTRIBUTION.md` in the archive.',
    ' ',
    'Source, tests and issue tracker: [OpenROMs/pstools](https://github.com/OpenROMs/pstools).'
    ),
    '["PS3-ISO -> PS3-ISO-Decrypted","PS3-ISO-Decrypted -> PS3-ISO","PS1 -> PSP","PSP -> PS1","PS4-PKG -> PKG-Contents","PS5-PKG -> PKG-Contents"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/pstools/1.0.0/pstools-1.0.0.orplug',
    '3ce4ee3e8221c88f6b800fbc796fae888b16a1e1b363722c4c507d2931cc9b49',
    'disc',
    0,
    3,
    '[{"id":"ps3_decrypt","label":"Decrypt PS3 ISO","description":"Decrypt a region-table PS3 ISO with your own 16-byte disc key.","routes":[{"from":"PS3-ISO","to":"PS3-ISO-Decrypted"}]},{"id":"ps3_encrypt","label":"Encrypt PS3 ISO","description":"Re-encrypt a decrypted PS3 ISO, restoring the original bytes.","routes":[{"from":"PS3-ISO-Decrypted","to":"PS3-ISO"}]},{"id":"ps1_to_pbp","label":"PS1 to PSP EBOOT","description":"Build a PSP EBOOT.PBP from a PS1 BIN/CUE disc.","routes":[{"from":"PS1","to":"PSP"}]},{"id":"pbp_extract","label":"Extract PSP EBOOT","description":"Extract a PSP EBOOT.PBP back to a PS1 disc.bin and disc.cue.","routes":[{"from":"PSP","to":"PS1"}]},{"id":"pkg_extract","label":"Extract PS4/PS5 PKG","description":"Extract every entry from a PS4 or PS5 .pkg, including encrypted entries as .enc.","routes":[{"from":"PS4-PKG","to":"PKG-Contents"},{"from":"PS5-PKG","to":"PKG-Contents"}]},{"id":"info","label":"Inspect PlayStation file","description":"Print PS3, PS4/PS5 PKG, PS1/PSP PBP, param.sfo and param.json metadata as JSON.","routes":[]}]'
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
    'pstools',
    '1.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/pstools/1.0.0/pstools-1.0.0.orplug',
    '3ce4ee3e8221c88f6b800fbc796fae888b16a1e1b363722c4c507d2931cc9b49'
  );
