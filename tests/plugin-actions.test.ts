import { test } from 'node:test';
import assert from 'node:assert/strict';
import { toPlugin, parseActions, type PluginRow } from '../src/lib/db.ts';

function row(overrides: Partial<PluginRow> = {}): PluginRow {
  return {
    id: 'd3dse',
    name: 'd3DSe',
    version: '1.0.0',
    min_core_version: '4.3.0',
    publisher_id: 'm5dev',
    publisher_name: 'M5 Dev',
    publisher_verified: 1,
    category: 'Nintendo',
    description: 'decrypt 3ds',
    readme_markdown: '# d3DSe',
    routes_json: '["3DS -> 3DS-Decrypted"]',
    platforms_json: '["Windows","Linux","macOS"]',
    screenshots_json: '[]',
    download_url: 'https://example.test/d3dse.orplug',
    sha256: 'abc',
    icon: 'shield-check',
    downloads: 0,
    created_at: '2026-12-11T00:00:00Z',
    schema_version: 3,
    actions_json: JSON.stringify([
      {
        id: 'decrypt',
        label: 'Decrypt',
        description: 'Remove the AES layer.',
        routes: [{ from: '3DS', to: '3DS-Decrypted' }],
      },
    ]),
    ...overrides,
  };
}

test('a v3 row exposes its schema version and actions', () => {
  const plugin = toPlugin(row());
  assert.equal(plugin.schemaVersion, 3);
  assert.deepEqual(plugin.actions, [
    {
      id: 'decrypt',
      label: 'Decrypt',
      description: 'Remove the AES layer.',
      routes: [{ from: '3DS', to: '3DS-Decrypted' }],
    },
  ]);
});

test('a row without the v3 columns still reads as a v2 plugin', () => {
  const plugin = toPlugin(row({ schema_version: null, actions_json: null }));
  assert.equal(plugin.schemaVersion, 2);
  assert.deepEqual(plugin.actions, []);
});

test('malformed actions_json degrades to no actions instead of throwing', () => {
  assert.deepEqual(parseActions('{not json'), []);
  assert.deepEqual(parseActions('{"id":"x"}'), []);
  assert.deepEqual(parseActions(null), []);
});

test('actions missing optional fields are filled in, not dropped', () => {
  const actions = parseActions(JSON.stringify([{ id: 'run' }]));
  assert.deepEqual(actions, [{ id: 'run', label: 'run', description: '', routes: [] }]);
});

test('an action without an id is dropped', () => {
  const actions = parseActions(JSON.stringify([{ label: 'Nope' }, { id: 'ok' }]));
  assert.equal(actions.length, 1);
  assert.equal(actions[0].id, 'ok');
});
