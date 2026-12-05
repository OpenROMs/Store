import { test } from 'node:test';
import assert from 'node:assert/strict';

import { OPENROM, SITE } from '../src/lib/site.ts';

const DL = 'https://openrom-store.pages.dev/dl/';

test('store links to the OpenROMs organization, not the old plugin-store repo', () => {
  assert.equal(SITE.github, 'https://github.com/OpenROMs/Store');
  assert.doesNotMatch(SITE.github, /M5Devs/);
});

test('OpenROM downloads use the Store dynamic redirects', () => {
  assert.equal(OPENROM.repo, 'https://github.com/M5Devs/OpenROM');
  assert.equal(OPENROM.releases, 'https://github.com/M5Devs/OpenROM/releases/latest');
  assert.equal(OPENROM.downloads.flatpak, `${DL}flatpak`);
  assert.equal(OPENROM.downloads.windowsPortable, `${DL}windows-portable`);
  assert.equal(OPENROM.downloads.windowsSetup, `${DL}windows-setup`);
  assert.equal(OPENROM.downloads.linuxAppImage, `${DL}linux-appimage`);
  assert.equal(OPENROM.downloads.linuxAppImageArm64, `${DL}linux-appimage-arm64`);
  assert.equal(OPENROM.downloads.macosArm64, `${DL}macos-arm64`);
  assert.equal(OPENROM.downloads.macosX64, `${DL}macos-x86_64`);
});

test('install commands are copy-ready', () => {
  assert.equal(SITE.download, '/download');
  assert.equal(
    OPENROM.flatpakInstall,
    `curl -L -o OpenROM.flatpak ${DL}flatpak && flatpak install --user OpenROM.flatpak`,
  );
  assert.equal(OPENROM.brew.tap, 'brew tap OpenROMs/tap');
  assert.equal(OPENROM.brew.install, 'brew install --cask openrom');
  assert.equal(OPENROM.brew.command, 'brew tap OpenROMs/tap && brew install --cask openrom');
  assert.equal(OPENROM.wingetInstall, 'winget install M5Dev.OpenROM');
});
