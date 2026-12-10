-- Migration 0022 — Cyberpunk Neon 1.0.0: ship a real .orskin bundle.
--
-- 0006 registered the official theme but pointed `download_url` at a 503-byte
-- JSON store listing (`"format": "openrom.theme"`) rather than an `.orskin`
-- archive. OpenROM's importer requires a ZIP whose root holds `skin.json`, so
-- every download of the theme failed to install. The palette the storefront
-- renders comes from `routes_json`, which is why the listing looked correct.
--
-- The artifact is now the real thing: `stage_cyberpunk_neon/skin.json` packaged
-- by `scripts/package_orskin.py` (deterministic ZIP — sorted entries, fixed 1980
-- epoch, 0644 mode), committed at `public/themes/cyberpunk-neon.orskin` so the
-- root-relative download URL keeps working on the production domain, on every
-- Cloudflare Pages preview deployment, and in local `wrangler pages dev`.
--
-- Verified 2026-12-08:
--
--   * `skin.json` validates against orskin v2 —
--     https://raw.githubusercontent.com/OpenROMs/manifests/main/schemas/orskin.v2.schema.json
--   * the archive holds exactly one entry, `skin.json` at the root, mode 0644,
--     no symlinks, 554 bytes;
--   * rebuilding from the stage directory is byte-identical, so the digest below
--     is reproducible;
--   * the stage directory holds exactly the bundle contents — no README, no
--     wallpaper, no font — so `hasCustom*` are all false in the manifest.
--
-- The version stays 1.0.0: no theme behaviour changed, the same palette now
-- ships in a bundle OpenROM can actually import. `downloads` is never touched by
-- a migration.
--
-- `plugin_versions` is append-only, so the ledger row is inserted with
-- INSERT OR IGNORE and re-running this file is a no-op.

INSERT OR IGNORE INTO plugin_versions
  (plugin_id, version, min_core_version, download_url, sha256)
VALUES
  (
    'cyberpunk-neon',
    '1.0.0',
    '3.9.0',
    '/themes/cyberpunk-neon.orskin',
    '5a7091a4a4adea772a34ec5dea3bd57427da327f67fa90b434cddabc8759f2dd'
  );

-- Point the listing at the fixed artifact. `WHERE id = ...` rather than an
-- upsert: 0006 owns the row, and a database that somehow lacks it should be
-- fixed by re-running 0006, not by resurrecting a listing from here.
UPDATE plugins
   SET sha256 = '5a7091a4a4adea772a34ec5dea3bd57427da327f67fa90b434cddabc8759f2dd'
 WHERE id = 'cyberpunk-neon';
