import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';

const THEMES_DIR = new URL('../public/themes/', import.meta.url).pathname;

/** ZIP local file header, "PK\x03\x04". */
const ZIP_MAGIC = Buffer.from([0x50, 0x4b, 0x03, 0x04]);

/**
 * A committed `.orskin` is what visitors download, so it has to be a real ZIP
 * whose root holds `skin.json` — the format OpenROM's importer requires. A JSON
 * store listing renamed to `.orskin` renders fine on the site (the palette comes
 * from `routes_json`) but fails to install, which is exactly the bug 0022 fixed.
 */
test('every committed .orskin is a ZIP containing skin.json', () => {
  const bundles = readdirSync(THEMES_DIR).filter((name) => name.endsWith('.orskin'));
  assert.ok(bundles.length > 0, 'expected at least one committed theme bundle');

  for (const name of bundles) {
    const bytes = readFileSync(THEMES_DIR + name);
    assert.ok(
      bytes.subarray(0, 4).equals(ZIP_MAGIC),
      `${name} must be a ZIP archive (starts with ${JSON.stringify(bytes.subarray(0, 4).toString())})`,
    );
    assert.ok(bytes.includes(Buffer.from('skin.json')), `${name} must carry skin.json at the archive root`);
  }
});
