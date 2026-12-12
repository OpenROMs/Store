import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

test('the UI never tells people to run a binary that no longer exists', () => {
  // The C++17 core CLI has been `openrom` since 4.3.0; `openrom-core` was the
  // pre-4.3.0 name and copy-pasting it now fails for every visitor.
  const root = new URL('..', import.meta.url).pathname;
  const offenders: string[] = [];

  const walk = (dir: string) => {
    for (const entry of readdirSync(dir)) {
      if (entry === 'node_modules' || entry === '.git' || entry === 'dist') continue;
      const full = join(dir, entry);
      if (statSync(full).isDirectory()) {
        walk(full);
      } else if (/\.(astro|ts|md|json)$/.test(entry) && !full.includes('/migrations/')) {
        const text = readFileSync(full, 'utf8');
        if (text.includes('openrom-core')) offenders.push(full.slice(root.length));
      }
    }
  };

  walk(join(root, 'src'));
  for (const file of ['CONTRIBUTING.md', 'README.md']) {
    try {
      if (readFileSync(join(root, file), 'utf8').includes('openrom-core')) offenders.push(file);
    } catch {
      // A repo without that file has nothing to check.
    }
  }

  assert.deepEqual(offenders, [], 'the CLI is `openrom`, not `openrom-core`');
});
