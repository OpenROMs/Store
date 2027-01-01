import { test } from 'node:test';
import assert from 'node:assert/strict';

import { GET } from '../src/pages/download.ts';

test('/download permanently redirects to the main website download page', async () => {
  const response = await GET({} as never);
  assert.equal(response.status, 301);
  assert.equal(response.headers.get('Location'), 'https://openrom.dpdns.org/download');
  assert.equal(response.headers.get('X-Robots-Tag'), 'noindex, follow');
});
