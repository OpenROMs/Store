-- Migration 0023 — d3DSe 1.0.0: the first `.orplug` v3 plugin, and the two
-- columns the storefront needs to render one.
--
-- Until now every listing was a v2 manifest: one `execution`, one set of
-- arguments, no UI descriptor. A v3 manifest can declare several `actions`
-- (each with its own argv) and point at a `ui.json` sidecar, so the store had
-- nowhere to put that information. This migration adds:
--
--   * `schema_version` — 1, 2 or 3. Defaults to 2, so every existing row keeps
--     its current, v2-shaped meaning and nothing has to be backfilled.
--   * `actions_json`   — the actions a v3 manifest declares (id, label,
--     description, routes), rendered as the Actions list on the plugin page.
--     NULL for v2 rows, which have exactly one implicit action.
--
-- ── About the artifact ────────────────────────────────────────────────────
--
-- `stage_d3dse/` is packaged by `scripts/package_orplug.py`, which now validates
-- the staged manifest before writing a byte: the structural rules in
-- `scripts/orplug_manifest.py` always run, and the canonical
-- `orplug.v3.schema.json` from OpenROMs/manifests is applied as well when a
-- schema directory is available. Verified 2026-12-11:
--
--   * `plugin.json` validates against orplug.v3.schema.json and `ui.json`
--     against `$defs/ui` (jsonschema, Draft 2020-12);
--   * the archive holds 18 entries at the root, no symlinks, modes 0644/0755,
--     33,241 bytes;
--   * rebuilding from the stage directory is byte-identical, so the digest
--     below is reproducible;
--   * the extracted bundle was executed with exactly the argv the manifest
--     declares and round-tripped a synthetic `.3ds` image (decrypt, then
--     encrypt, byte-identical to the input).
--
-- Published to SourceForge at:
--
--   https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/1.0.0/d3dse-1.0.0.orplug
--
-- HTTP 200, 33,241 bytes, SHA-256 below, byte-identical to the local build.
--
-- d3DSe ships no keys. The plugin runs the user's Python 3.10+ and reads their
-- own `aes_keys.txt`; `min_core_version` is 4.3.0, the first Core that can
-- execute a `kind: python` plugin.
--
-- `plugin_versions` is append-only: this file uses INSERT OR IGNORE so
-- re-running it is a no-op.

ALTER TABLE plugins ADD COLUMN schema_version INTEGER NOT NULL DEFAULT 2;
ALTER TABLE plugins ADD COLUMN actions_json TEXT;

-- 1. The plugin listing — the mutable pointer to the current release.
INSERT INTO plugins
  (id, name, version, min_core_version, publisher_id, publisher_name, publisher_verified,
   category, description, readme_markdown, routes_json, platforms_json,
   download_url, sha256, icon, downloads, schema_version, actions_json)
VALUES
  (
    'd3dse',
    'd3DSe',
    '1.0.0',
    '4.3.0',
    'm5dev',
    'M5 Dev',
    1,
    'Nintendo',
    'Decrypt or re-encrypt Nintendo 3DS images (.3ds, .cci, .cxi, .cia) with the aes_keys.txt you supply. No keys are bundled.',
    concat_ws(char(10),
    '### d3DSe',
    '',
    'A clean Python 3.10+ decryptor and encryptor for Nintendo 3DS images:',
    '`.3ds` and `.cci` (NCSD), `.cxi` and `.app` (NCCH), and `.cia`.',
    '',
    'It is a reimplementation of the idea behind [b1k/b3DS](https://github.com/b1k/b3DS) —',
    'Python 2.7, pycrypto, and retail KeyX values compiled into the script — that keeps',
    'the algorithm and drops the key material entirely.',
    '',
    '#### No keys are included',
    '',
    'd3DSe contains no key material and never will. It reads the keys you already',
    'have, from `~/.3ds/aes_keys.txt`, from `$D3DSE_KEYS`, or from the file you pick in',
    'the dialog:',
    '',
    '```ini',
    'slot0x2CKeyX = <32 hex characters>   # required',
    'slot0x25KeyX = <32 hex characters>   # 7.x titles',
    'slot0x18KeyX = <32 hex characters>   # New3DS 9.3 titles',
    'slot0x1BKeyX = <32 hex characters>   # New3DS 9.6 titles',
    'slot0x3DKeyX = <32 hex characters>   # .cia only',
    '```',
    '',
    'Only the slots an image actually needs have to be present. A missing key is',
    'reported with the exact line to add, and nothing is written when a run fails.',
    '',
    '#### Actions',
    '',
    '| Action | Route | What it does |',
    '| --- | --- | --- |',
    '| Decrypt | 3DS -> 3DS-Decrypted | Removes the AES layer so emulators can read the image |',
    '| Encrypt | 3DS-Decrypted -> 3DS | Puts the layer back, restoring the original bytes |',
    '',
    'Decryption only sets the NoCrypto bit and leaves the crypto-method byte alone,',
    'so Encrypt needs no extra options to reproduce the original image exactly.',
    'Both directions are idempotent: running one twice is a no-op.',
    '',
    '#### What it handles',
    '',
    '- **Per-file ExeFS keys** — `icon` and `banner` use the menu key, `.code` and',
    '  `.firm` use the partition key named by the crypto method, so a decrypted',
    '  image is genuinely plaintext (b3DS leaves `.code` encrypted on 7.x titles).',
    '- **All four crypto methods** — `0x00`, `0x01`, `0x0A`, `0x0B`.',
    '- **Fixed-key titles** and the fixed system key.',
    '- **Seed crypto** (firmware 9.6+) via an optional `seeddb.bin`, verified',
    '  against the NCCH seed hash before any data is touched.',
    '- **CIA** — ticket and TMD parsing, title key unwrap with slot `0x3D`, and a',
    '  content layer detected from the data rather than a flag that does not exist.',
    '- **Streaming** — 1 MiB chunks, so a multi-gigabyte image never has to fit in',
    '  memory.',
    '',
    '#### Verified',
    '',
    '60 tests build synthetic NCSD, NCCH and CIA images from the format',
    'documentation and assert that decryption reproduces the plaintext byte for byte',
    'and that re-encryption restores the original byte for byte. The tests generate',
    'their own keys; no Nintendo key material is used or needed. CI runs them on',
    'Linux, macOS and Windows for Python 3.10 to 3.13.',
    '',
    '#### Licence',
    '',
    'GNU General Public License v3.0 or later (GPL-3.0-or-later).',
    'Source, tests and issue tracker: [OpenROMs/d3DSe](https://github.com/OpenROMs/d3DSe).'
    ),
    '["3DS -> 3DS-Decrypted","3DS-Decrypted -> 3DS"]',
    '["Windows","Linux","macOS"]',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/1.0.0/d3dse-1.0.0.orplug',
    '2b0dcc818620aa5cea336bab2927da118e3362babbd9f7355e6c94253f048560',
    'shield-check',
    0,
    3,
    '[{"id":"decrypt","label":"Decrypt","description":"Remove the AES layer so emulators and tools can read the image.","routes":[{"from":"3DS","to":"3DS-Decrypted"}]},{"id":"encrypt","label":"Encrypt","description":"Put the AES layer back, restoring the original image byte for byte.","routes":[{"from":"3DS-Decrypted","to":"3DS"}]}]'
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
    'd3dse',
    '1.0.0',
    '4.3.0',
    'https://downloads.sourceforge.net/project/openrom-plugins/m5dev/d3dse/1.0.0/d3dse-1.0.0.orplug',
    '2b0dcc818620aa5cea336bab2927da118e3362babbd9f7355e6c94253f048560'
  );
