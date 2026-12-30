/**
 * OpenROM release metadata for the Store's dynamic download redirects.
 *
 * GitHub Releases carry only versioned asset filenames. The Store exposes
 * `/dl/<target>` links, resolves the latest release through the GitHub API, and
 * redirects to the matching asset. That keeps links stable without creating
 * duplicate unversioned assets on every release.
 */

export const OPENROM_REPO = 'M5Devs/OpenROM';
export const OPENROM_REPO_URL = `https://github.com/${OPENROM_REPO}`;
export const OPENROM_RELEASES_URL = `${OPENROM_REPO_URL}/releases/latest`;
export const OPENROM_LATEST_RELEASE_API = `https://api.github.com/repos/${OPENROM_REPO}/releases/latest`;
export const OPENROM_STORE_DOWNLOAD_BASE = 'https://store.openrom.dpdns.org/dl';

export const DOWNLOAD_TARGETS = {
  flatpak: /^OpenROM-v.+\.flatpak$/,
  'windows-msix': /^OpenROM-v.+-x64\.msix$/,
  'windows-portable': /^OpenROM-v.+_Windows_Portable\.zip$/,
  'windows-setup': /^OpenROM-v.+-Setup\.exe$/,
  'linux-appimage': /^OpenROM-v.+_Linux_x86_64\.AppImage$/,
  'linux-appimage-arm64': /^OpenROM-v.+_Linux_arm64\.AppImage$/,
  'macos-arm64': /^OpenROM-v.+_macOS_arm64\.dmg$/,
  'macos-x86_64': /^OpenROM-v.+_macOS_x86_64\.dmg$/,
  'windows-core': /^OpenROM-Core-v.+_Windows_x86_64\.zip$/,
  'linux-core': /^OpenROM-Core-v.+_Linux_x86_64\.zip$/,
  'linux-core-arm64': /^OpenROM-Core-v.+_Linux_arm64\.zip$/,
  'macos-core-arm64': /^OpenROM-Core-v.+_macOS_arm64\.zip$/,
  'macos-core-x86_64': /^OpenROM-Core-v.+_macOS_x86_64\.zip$/,
} as const;

export type DownloadTarget = keyof typeof DOWNLOAD_TARGETS;

export interface GitHubReleaseAsset {
  name: string;
  browser_download_url: string;
}

export interface GitHubRelease {
  assets?: GitHubReleaseAsset[];
}

export type FetchLike = (url: string, init?: RequestInit) => Promise<Response>;

export function isDownloadTarget(value: string): value is DownloadTarget {
  return Object.prototype.hasOwnProperty.call(DOWNLOAD_TARGETS, value);
}

export function findAsset(release: GitHubRelease, target: DownloadTarget): string | null {
  const pattern = DOWNLOAD_TARGETS[target];
  const asset = release.assets?.find((candidate) => pattern.test(candidate.name));
  return asset?.browser_download_url ?? null;
}

export async function resolveDownload(
  target: DownloadTarget,
  fetchImpl: FetchLike = fetch,
): Promise<string | null> {
  const response = await fetchImpl(OPENROM_LATEST_RELEASE_API, {
    headers: {
      Accept: 'application/vnd.github+json',
      'User-Agent': 'OpenROM-Store/1.0 (+https://store.openrom.dpdns.org)',
      'X-GitHub-Api-Version': '2022-11-28',
    },
  });

  if (!response.ok) {
    return null;
  }

  const release = (await response.json()) as GitHubRelease;
  return findAsset(release, target);
}
