import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { toPlugin, type PluginRow } from '../src/lib/db.ts';
import { buildManifestPreview } from '../src/lib/manifest-preview.ts';

function row(overrides: Partial<PluginRow> = {}): PluginRow {
  return {
    id: 'd3dse',
    name: 'd3DSe',
    version: '2.0.0',
    min_core_version: '4.3.0',
    publisher_id: 'm5dev',
    publisher_name: 'M5 Dev',
    publisher_verified: 1,
    category: 'Nintendo',
    description: '3DS toolkit',
    readme_markdown: '# d3DSe',
    routes_json: '["3DS -> 3DS-Decrypted"]',
    platforms_json: '["Windows","Linux","macOS"]',
    screenshots_json: '[]',
    download_url: 'https://example.test/d3dse-2.0.0.orplug',
    sha256: 'sha-2.0.0',
    icon: 'shield-check',
    downloads: 0,
    created_at: '2026-12-12T00:00:00Z',
    schema_version: 3,
    actions_json: JSON.stringify([
      {
        id: 'decrypt',
        label: 'Decrypt',
        description: 'Remove the AES layer.',
        routes: [{ from: '3DS', to: '3DS-DECRYPTED' }],
      },
      { id: 'info', label: 'Inspect', description: 'Describe an image.', routes: [] },
    ]),
    ...overrides,
  };
}

test('a v3 manifest preview carries schemaVersion and its actions', () => {
  const manifest = buildManifestPreview(toPlugin(row()));

  assert.equal(manifest.schemaVersion, 3);
  assert.deepEqual(manifest.actions, [
    {
      id: 'decrypt',
      label: 'Decrypt',
      description: 'Remove the AES layer.',
      routes: [{ from: '3DS', to: '3DS-DECRYPTED' }],
    },
    { id: 'info', label: 'Inspect', description: 'Describe an image.', routes: [] },
  ]);
  assert.deepEqual(manifest.routes, ['3DS -> 3DS-Decrypted']);
  assert.deepEqual(manifest.platforms, ['Windows', 'Linux', 'macOS']);
});

test('a v2 manifest preview keeps schemaVersion and omits actions', () => {
  const manifest = buildManifestPreview(
    toPlugin(row({ schema_version: 2, actions_json: null })),
  );

  assert.equal(manifest.schemaVersion, 2);
  assert.equal('actions' in manifest, false);
});

test('a theme preview labels the palette instead of routes', () => {
  const manifest = buildManifestPreview(
    toPlugin(
      row({
        category: 'Themes',
        routes_json: '["Background: #0d0e15"]',
        actions_json: null,
        schema_version: 2,
      }),
    ),
  );

  assert.deepEqual(manifest.palette, ['Background: #0d0e15']);
  assert.equal('routes' in manifest, false);
});

test('overrides win so the preview matches the release on screen', () => {
  const manifest = buildManifestPreview(toPlugin(row()), {
    version: '1.0.0',
    downloadUrl: 'https://example.test/d3dse-1.0.0.orplug',
    sha256: 'sha-1.0.0',
  });

  assert.equal(manifest.version, '1.0.0');
  assert.equal(manifest.downloadUrl, 'https://example.test/d3dse-1.0.0.orplug');
  assert.equal(manifest.sha256, 'sha-1.0.0');
});

test('an unpublished plugin reports a null checksum, not an empty string', () => {
  const manifest = buildManifestPreview(toPlugin(row({ sha256: '' })));
  assert.equal(manifest.sha256, null);
});
