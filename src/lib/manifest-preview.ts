import type { Plugin } from './db.ts';
import { isTheme } from './theme.ts';

/**
 * The `plugin.json` the storefront shows under "Manifest Specs".
 *
 * A listing row is not a manifest: it flattens the release, the publisher and
 * the download into one record. This rebuilds the manifest shape the row came
 * from — `schemaVersion` and `actions` included, because a v3 manifest that
 * renders as v2 reads like the plugin has no actions at all.
 *
 * `version`, `downloadUrl` and `sha256` default to the row but are overridable:
 * the page shows the release the version selector picked, which can be older
 * than the row (or newer, when the row lags the release ledger).
 */
export interface ManifestPreviewOverrides {
  version?: string;
  downloadUrl?: string;
  sha256?: string;
}

export function buildManifestPreview(
  plugin: Plugin,
  overrides: ManifestPreviewOverrides = {},
): Record<string, unknown> {
  const manifest: Record<string, unknown> = {
    schemaVersion: plugin.schemaVersion,
    id: plugin.id,
    name: plugin.name,
    version: overrides.version ?? plugin.version,
    minCoreVersion: plugin.minCoreVersion,
    publisher: {
      id: plugin.publisherId,
      name: plugin.publisherName,
      verified: plugin.publisherVerified,
    },
    category: plugin.category,
    description: plugin.description,
    // A theme's `routes` column holds its colour palette; label it honestly.
    ...(isTheme(plugin.category) ? { palette: plugin.routes } : { routes: plugin.routes }),
    platforms: plugin.platforms,
  };

  if (plugin.actions.length > 0) {
    manifest.actions = plugin.actions.map((action) => ({
      id: action.id,
      label: action.label,
      description: action.description,
      routes: action.routes,
    }));
  }

  manifest.downloadUrl = overrides.downloadUrl ?? plugin.downloadUrl;
  manifest.sha256 = (overrides.sha256 ?? plugin.sha256) || null;
  manifest.icon = plugin.icon;

  return manifest;
}
