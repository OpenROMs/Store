import { test } from 'node:test';
import assert from 'node:assert/strict';

import {
  DOWNLOAD_TARGETS,
  OPENROM_LATEST_RELEASE_API,
  findAsset,
  isDownloadTarget,
  resolveDownload,
  type GitHubRelease,
} from '../src/lib/releases.ts';
import { GET } from '../src/pages/dl/[target].ts';

const release: GitHubRelease = {
  assets: [
    {
      name: 'OpenROM-v4.1.1.flatpak',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1.flatpak',
    },
    {
      name: 'OpenROM-v4.1.1_Windows_Portable.zip',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1_Windows_Portable.zip',
    },
    {
      name: 'OpenROM-v4.1.1-Setup.exe',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1-Setup.exe',
    },
    {
      name: 'OpenROM-v4.1.1_Linux_x86_64.AppImage',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1_Linux_x86_64.AppImage',
    },
    {
      name: 'OpenROM-v4.1.1_Linux_arm64.AppImage',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1_Linux_arm64.AppImage',
    },
    {
      name: 'OpenROM-v4.1.1_macOS_arm64.dmg',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1_macOS_arm64.dmg',
    },
    {
      name: 'OpenROM-v4.1.1_macOS_x86_64.dmg',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1_macOS_x86_64.dmg',
    },
    {
      name: 'OpenROM-v4.1.1-x64.msix',
      browser_download_url: 'https://example.test/OpenROM-v4.1.1-x64.msix',
    },
    {
      name: 'OpenROM-Core-v4.1.1_Windows_x86_64.zip',
      browser_download_url: 'https://example.test/OpenROM-Core-v4.1.1_Windows_x86_64.zip',
    },
    {
      name: 'OpenROM-Core-v4.1.1_Linux_x86_64.zip',
      browser_download_url: 'https://example.test/OpenROM-Core-v4.1.1_Linux_x86_64.zip',
    },
    {
      name: 'OpenROM-Core-v4.1.1_Linux_arm64.zip',
      browser_download_url: 'https://example.test/OpenROM-Core-v4.1.1_Linux_arm64.zip',
    },
    {
      name: 'OpenROM-Core-v4.1.1_macOS_arm64.zip',
      browser_download_url: 'https://example.test/OpenROM-Core-v4.1.1_macOS_arm64.zip',
    },
    {
      name: 'OpenROM-Core-v4.1.1_macOS_x86_64.zip',
      browser_download_url: 'https://example.test/OpenROM-Core-v4.1.1_macOS_x86_64.zip',
    },
  ],
};

test('recognizes every supported download target', () => {
  for (const target of Object.keys(DOWNLOAD_TARGETS)) {
    assert.equal(isDownloadTarget(target), true);
  }
  assert.equal(isDownloadTarget('unknown'), false);
});

test('finds the matching versioned asset', () => {
  assert.equal(findAsset(release, 'flatpak'), 'https://example.test/OpenROM-v4.1.1.flatpak');
  assert.equal(
    findAsset(release, 'windows-portable'),
    'https://example.test/OpenROM-v4.1.1_Windows_Portable.zip',
  );
  assert.equal(
    findAsset(release, 'windows-setup'),
    'https://example.test/OpenROM-v4.1.1-Setup.exe',
  );
  assert.equal(
    findAsset(release, 'linux-appimage'),
    'https://example.test/OpenROM-v4.1.1_Linux_x86_64.AppImage',
  );
  assert.equal(
    findAsset(release, 'linux-appimage-arm64'),
    'https://example.test/OpenROM-v4.1.1_Linux_arm64.AppImage',
  );
  assert.equal(
    findAsset(release, 'macos-arm64'),
    'https://example.test/OpenROM-v4.1.1_macOS_arm64.dmg',
  );
  assert.equal(
    findAsset(release, 'macos-x86_64'),
    'https://example.test/OpenROM-v4.1.1_macOS_x86_64.dmg',
  );
  assert.equal(findAsset(release, 'windows-msix'), 'https://example.test/OpenROM-v4.1.1-x64.msix');
  assert.equal(
    findAsset(release, 'windows-core'),
    'https://example.test/OpenROM-Core-v4.1.1_Windows_x86_64.zip',
  );
  assert.equal(
    findAsset(release, 'linux-core'),
    'https://example.test/OpenROM-Core-v4.1.1_Linux_x86_64.zip',
  );
  assert.equal(
    findAsset(release, 'linux-core-arm64'),
    'https://example.test/OpenROM-Core-v4.1.1_Linux_arm64.zip',
  );
  assert.equal(
    findAsset(release, 'macos-core-arm64'),
    'https://example.test/OpenROM-Core-v4.1.1_macOS_arm64.zip',
  );
  assert.equal(
    findAsset(release, 'macos-core-x86_64'),
    'https://example.test/OpenROM-Core-v4.1.1_macOS_x86_64.zip',
  );
  assert.equal(findAsset({ assets: [] }, 'flatpak'), null);
});

test('resolveDownload requests the latest release with a User-Agent', async () => {
  let calledUrl = '';
  let calledInit: RequestInit | undefined;

  const fakeFetch = async (url: string, init?: RequestInit) => {
    calledUrl = url;
    calledInit = init;
    return new Response(JSON.stringify(release), { status: 200 });
  };

  const url = await resolveDownload('windows-setup', fakeFetch);
  assert.equal(url, 'https://example.test/OpenROM-v4.1.1-Setup.exe');
  assert.equal(calledUrl, OPENROM_LATEST_RELEASE_API);

  const headers = calledInit?.headers as Record<string, string>;
  assert.match(headers['User-Agent'], /OpenROM-Store/);
  assert.equal(headers.Accept, 'application/vnd.github+json');
});

test('resolveDownload returns null when GitHub rate-limits', async () => {
  const fakeFetch = async () => new Response('rate limited', { status: 403 });
  assert.equal(await resolveDownload('flatpak', fakeFetch), null);
});

test('route redirects to the versioned asset and falls back on failure', async () => {
  const originalFetch = globalThis.fetch;

  try {
    globalThis.fetch = (async () =>
      new Response(JSON.stringify(release), { status: 200 })) as typeof fetch;

    const found = await GET({ params: { target: 'flatpak' } } as never);
    assert.equal(found.status, 302);
    assert.equal(found.headers.get('Location'), 'https://example.test/OpenROM-v4.1.1.flatpak');
    assert.match(found.headers.get('Cache-Control') ?? '', /s-maxage=900/);

    globalThis.fetch = (async () =>
      new Response('rate limited', { status: 403 })) as typeof fetch;

    const fallback = await GET({ params: { target: 'flatpak' } } as never);
    assert.equal(fallback.status, 302);
    assert.equal(
      fallback.headers.get('Location'),
      'https://github.com/M5Devs/OpenROM/releases/latest',
    );
    assert.match(fallback.headers.get('Cache-Control') ?? '', /s-maxage=60/);
  } finally {
    globalThis.fetch = originalFetch;
  }
});

test('route rejects unknown download targets', async () => {
  const response = await GET({ params: { target: 'unknown' } } as never);
  assert.equal(response.status, 404);
});
