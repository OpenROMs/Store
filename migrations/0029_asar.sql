-- Migration 0029 — asar 1.91.0: assemble SNES ASM patches.
--
-- A data migration, not a schema change. It adds the `asar` listing, its one
-- action, and the matching append-only `plugin_versions` ledger row.
--
-- ── About the artifact ────────────────────────────────────────────────────
-- `stage_asar/` is packaged by `scripts/package_orplug.py` from Asar 1.91 by
-- Alcaro and the Asar devs (LGPL-3.0-or-later), the assembler the Super Mario
-- World hacking scene builds on.
--
--   * Windows x86_64: the upstream release asset `asar191.zip`, member
--     `asar.exe`, 501,248 bytes, unmodified.
--   * Linux x86_64: built from tag `v1.91` (the release publishes no Linux
--     asset) with
--     `-DCMAKE_BUILD_TYPE=Release -DASAR_GEN_DLL=OFF -DASAR_GEN_LIB=OFF
--      -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc -s"`,
--     634,280 bytes, `ldd` lists only libc/libm.
--
-- macOS and Windows ARM are deliberately absent: upstream ships no macOS build,
-- and an unverified binary is worse than an honest "not supported on this
-- platform". `platforms_json` therefore lists two platforms, not three.
--
-- Asar has no output option — `asar patch.asm rom.sfc` assembles in place, and
-- creates a fresh ROM when the target does not exist. The bundle's
-- `scripts/apply.py` copies the chosen ROM to the output path first, so the
-- user's ROM is only ever read; it also verifies the host binary against
-- `binaries.json` before every run.
--
-- Verified 2026-12-17:
--
--   * `python3 scripts/orplug_manifest.py stage_asar --require-binaries` passes
--     against the canonical `orplug.v3.schema.json` and `$defs/ui`;
--   * the packaged archive was unpacked and `scripts/apply.py` assembled a
--     patch (`org $008000` / `db $42,$43,$44`) into a copy of a 512 KiB image:
--     exit 0, the three bytes landed at offset 0, the input SHA-256 was
--     unchanged, and a deliberately failing `incsrc` exited 1 with the
--     half-patched copy removed;
--   * an `--include` directory was honoured (`incsrc "defs.asm"` resolved).
--
-- Upload target (SourceForge FRS), not yet uploaded: the build host cannot
-- reach SourceForge — it drops SSH connections before key exchange — so the
-- archive is built, unpacked and verified locally but the transfer is still
-- pending. From a host SourceForge does not block:
--
--   printf -- '-mkdir /home/frs/project/openrom-plugins/m5dev/asar\n-mkdir /home/frs/project/openrom-plugins/m5dev/asar/1.91.0\n' \
--     | sftp "$SF_USER@frs.sourceforge.net"
--   rsync -av -e ssh asar-1.91.0.orplug \
--     "$SF_USER@frs.sourceforge.net:/home/frs/project/openrom-plugins/m5dev/asar/1.91.0/"
--
-- Then confirm the URL answers 200 and serves 581,175 bytes with the SHA-256
-- below before applying this migration; the storefront refuses a download
-- whose digest does not match, so a missing file is a dead listing:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/asar/1.91.0/asar-1.91.0.orplug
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
    'asar',
    'Asar',
    '1.91.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Patchers',
    'Assemble 65816, SPC700 and Super FX source into a SNES ROM with Asar, the assembler SMW hacks are written for. Writes a patched copy; your ROM is left untouched.',
    concat_ws(char(10),
    '### Asar',
    ' ',
    'Asar assembles 65816, SPC700 and Super FX source into a SNES ROM. It is the',
    'assembler the Super Mario World hacking scene builds on, so most SNES `.asm`',
    'patches in circulation — including everything that used to be an xkas patch —',
    'target it.',
    ' ',
    'Pick a ROM, pick the `.asm` patch, press **Apply patch**.',
    ' ',
    '#### What it does',
    ' ',
    '| Step | Detail |',
    '| --- | --- |',
    '| 1 | Verifies the bundled Asar binary for your platform against its recorded SHA-256 |',
    '| 2 | Copies the ROM you picked to the output path |',
    '| 3 | Runs `asar [--include <dir>] <patch.asm> <copy>` |',
    '| 4 | Removes the copy and reports Asar''s diagnostics if assembly fails |',
    ' ',
    'Step 2 is not decoration. Asar has no output option: it assembles **in place**,',
    'and if the target file does not exist it builds a ROM from the patch alone,',
    'silently dropping the base game. Copying first is what keeps your ROM untouched',
    'and guarantees the patch lands on the image you picked.',
    ' ',
    '#### What Asar handles for you',
    ' ',
    '`lorom`/`hirom`/`exlorom`/`exhirom` mapping, `freespace` allocation,',
    '`autoclean`, `incbin`, `table`, macros, and the `print`/`warn`/`error`/`assert`',
    'diagnostics, which appear in the plugin output exactly as Asar prints them.',
    'Patches that `incsrc` shared files can point the include folder field at the',
    'directory holding them.',
    ' ',
    '#### Platforms',
    ' ',
    '| Platform | Binary | Origin |',
    '| --- | --- | --- |',
    '| Windows x86_64 | `asar.exe` | upstream `asar191.zip` release asset |',
    '| Linux x86_64 | `asar` | built from tag `v1.91`, static libstdc++ |',
    ' ',
    'macOS and Windows ARM are not listed because no verified binary exists for',
    'them: upstream publishes no macOS build. The plugin reports the missing',
    'platform instead of failing obscurely.',
    ' ',
    '#### Verified',
    ' ',
    '581,175 bytes, SHA-256 `45194724...5fbd830`. The archive was unpacked and a',
    'patch (`org $008000` / `db $42,$43,$44`) was assembled into a copy of a 512 KiB',
    'image: exit 0, the bytes landed at offset 0, the input digest was unchanged.',
    'A patch whose `incsrc` could not be resolved exited 1 with the half-patched',
    'copy removed, and an `--include` directory was honoured.',
    ' ',
    '#### Licence',
    ' ',
    'Asar is **LGPL-3.0-or-later**, © Alcaro and the Asar devs, maintained by',
    'RPGHacker. It is redistributed unmodified as separate files inside the bundle,',
    'so it stays replaceable — that is what the LGPL asks for. The upstream licence',
    'texts ship in `licenses/`, and `ATTRIBUTION.md` records the exact provenance and',
    'build recipe. The wrapper script is MIT.',
    ' ',
    'Upstream: [RPGHacker/asar](https://github.com/RPGHacker/asar) — manual:',
    '[rpghacker.github.io/asar](https://rpghacker.github.io/asar/asar_19/manual/).'
    ),
    '["SNES -> SNES"]',
    '["Windows","Linux"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/asar/1.91.0/asar-1.91.0.orplug',
    '4519472462450e3b2ac2044537baee521309d3dc7a051b6cd371c28e35fbd830',
    'cpu',
    0,
    3,
    '[{"id":"apply","label":"Apply ASM patch","description":"Assemble an Asar patch into a copy of the ROM.","routes":[{"from":"SNES","to":"SNES"}]}]'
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

-- 2. The release ledger row for 1.91.0.
INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'asar',
    '1.91.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/asar/1.91.0/asar-1.91.0.orplug',
    '4519472462450e3b2ac2044537baee521309d3dc7a051b6cd371c28e35fbd830'
  );
