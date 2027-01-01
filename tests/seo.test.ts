import { test } from 'node:test';
import assert from 'node:assert/strict';

import { hostname, isPagesDevHost, robotsTagForHost } from '../src/lib/seo.ts';

test('hostname strips a port and lowercases the host', () => {
  assert.equal(hostname('Store.OpenROM.dpdns.org:443'), 'store.openrom.dpdns.org');
  assert.equal(hostname(null), '');
});

test('pages.dev deployments are noindex, follow', () => {
  assert.equal(isPagesDevHost('openrom-store.pages.dev'), true);
  assert.equal(isPagesDevHost('feature-branch.openrom-store.pages.dev'), true);
  assert.equal(robotsTagForHost('openrom-store.pages.dev'), 'noindex, follow');
  assert.equal(robotsTagForHost('preview.openrom-store.pages.dev'), 'noindex, follow');
});

test('the canonical Marketplace host is indexable', () => {
  assert.equal(robotsTagForHost('store.openrom.dpdns.org'), 'index, follow');
  assert.equal(robotsTagForHost('store.openrom.dpdns.org:443'), 'index, follow');
  assert.equal(robotsTagForHost('example.com'), null);
});
