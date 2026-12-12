import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';

const MIGRATIONS_DIR = new URL('../migrations/', import.meta.url).pathname;

const migrations = readdirSync(MIGRATIONS_DIR)
  .filter((name) => name.endsWith('.sql'))
  .sort();

/** Drops `--` line comments so prose about the ledger cannot trip the checks. */
function statements(sql: string): string {
  return sql
    .split('\n')
    .filter((line) => !line.trimStart().startsWith('--'))
    .join('\n');
}

test('plugin_versions is append-only across every migration', () => {
  const offenders: string[] = [];

  for (const file of migrations) {
    const sql = statements(readFileSync(MIGRATIONS_DIR + file, 'utf8'));

    if (/DELETE\s+FROM\s+plugin_versions/i.test(sql)) {
      offenders.push(`${file}: DELETE FROM plugin_versions`);
    }
    if (/UPDATE\s+plugin_versions/i.test(sql)) {
      offenders.push(`${file}: UPDATE plugin_versions`);
    }
    // INSERT OR REPLACE silently rewrites the recorded digest, which is the same
    // loss of history as a DELETE for anyone installing that version.
    if (/INSERT\s+OR\s+REPLACE\s+INTO\s+plugin_versions/i.test(sql)) {
      offenders.push(`${file}: INSERT OR REPLACE INTO plugin_versions`);
    }
  }

  assert.deepEqual(
    offenders,
    [],
    'published releases must stay downloadable: add new versions with ' +
      'INSERT OR IGNORE and never remove or rewrite an existing ledger row',
  );
});

test('every historical saturn-patcher release is still listed', () => {
  const inserted = migrations
    .map((file) => statements(readFileSync(MIGRATIONS_DIR + file, 'utf8')))
    .join('\n')
    .replace(/\s+/g, ' ');

  for (const version of ['0.1.0', '0.2.1']) {
    assert.match(
      inserted,
      new RegExp(`'saturn-patcher',\\s*'${version.replace(/\./g, '\\.')}'`),
      `saturn-patcher ${version} must stay in plugin_versions`,
    );
  }
});

test('pstools 1.0.0 is listed with the published checksum', () => {
  const inserted = migrations
    .map((file) => statements(readFileSync(MIGRATIONS_DIR + file, 'utf8')))
    .join('\n')
    .replace(/\s+/g, ' ');

  assert.match(inserted, /'pstools',\s*'1\.0\.0'/);
  assert.match(inserted, /3ce4ee3e8221c88f6b800fbc796fae888b16a1e1b363722c4c507d2931cc9b49/);
});
