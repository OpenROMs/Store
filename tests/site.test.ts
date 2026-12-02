import { test } from 'node:test';
import assert from 'node:assert/strict';

import { OPENROM, SITE } from '../src/lib/site.ts';

const LATEST = 'https://github.com/M5Devs/OpenROM/releases/latest/download/';

test('store links to the OpenROMs organization, not the old plugin-store repo', () => {
  assert.equal(SITE.github, 'https://github.com/OpenROMs/Store');
  assert.doesNotMatch(SITE.github, /M5Devs/);
});

test('OpenROM downloads use stable latest-release asset names', () => {
  assert.equal(OPENROM.repo, 'https://github.com/M5Devs/OpenROM');
  assert.equal(OPENROM.releases, 'https://github.com/M5Devs/OpenROM/releases/latest');
  assert.equal(OPENROM.downloads.flatpak, `${LATEST}OpenROM.flatpak`);
  assert.equal(OPENROM.downloads.windowsPortable, `${LATEST}OpenROM_Windows_Portable.zip`);
  assert.equal(OPENROM.downloads.windowsSetup, `${LATEST}OpenROM_Windows_Setup.exe`);
  assert.equal(OPENROM.downloads.linuxAppImage, `${LATEST}OpenROM_Linux_x86_64.AppImage`);
  assert.equal(OPENROM.downloads.macosArm64, `${LATEST}OpenROM_macOS_arm64.dmg`);
  assert.equal(OPENROM.downloads.macosX64, `${LATEST}OpenROM_macOS_x86_64.dmg`);
});

test('install commands are copy-ready', () => {
  assert.equal(
    OPENROM.flatpakInstall,
    `curl -L -o OpenROM.flatpak ${LATEST}OpenROM.flatpak && flatpak install --user OpenROM.flatpak`,
  );
  assert.equal(OPENROM.brew.tap, 'brew tap OpenROMs/tap');
  assert.equal(OPENROM.brew.install, 'brew install --cask openrom');
  assert.equal(OPENROM.brew.command, 'brew tap OpenROMs/tap && brew install --cask openrom');
});
