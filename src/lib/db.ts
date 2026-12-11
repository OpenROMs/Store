/**
 * Typed access layer for the Cloudflare D1 `DB` binding.
 *
 * Every read/write against the catalog goes through here so the API endpoints and
 * pages share one shape. The database is the single source of truth — there is no
 * bundled fallback catalog.
 */

import { compareVersions } from './version.ts';

/** Raw row as stored in D1. */
export interface PluginRow {
  id: string;
  name: string;
  version: string;
  min_core_version: string;
  publisher_id: string | null;
  publisher_name: string;
  publisher_verified: number;
  category: string;
  description: string;
  readme_markdown: string | null;
  routes_json: string | null;
  platforms_json: string | null;
  screenshots_json: string | null;
  download_url: string;
  sha256: string;
  icon: string | null;
  downloads: number;
  created_at: string;
  schema_version: number | null;
  actions_json: string | null;
}

/**
 * One action a v3 manifest declares. A v2 plugin has exactly one implicit
 * action and leaves this empty, which is why the storefront treats "no actions"
 * as "behave as before" rather than as an error.
 */
export interface PluginAction {
  id: string;
  label: string;
  description: string;
  routes: { from: string; to: string }[];
}

/** Normalized shape handed to components and the JSON API. */
export interface Plugin {
  id: string;
  name: string;
  version: string;
  minCoreVersion: string;
  publisherId: string | null;
  publisherName: string;
  publisherVerified: boolean;
  category: string;
  description: string;
  readme: string;
  routes: string[];
  platforms: string[];
  screenshots: string[];
  downloadUrl: string;
  sha256: string;
  icon: string;
  downloads: number;
  createdAt: string;
  /** Manifest schema version: 1, 2 or 3. Rows predating 0023 read as 2. */
  schemaVersion: number;
  /** Declared actions (v3 only). Empty for every v2 listing. */
  actions: PluginAction[];
}

/** Parse `actions_json` into actions, dropping anything that is not well formed. */
export function parseActions(value: string | null): PluginAction[] {
  if (!value) return [];
  try {
    const parsed = JSON.parse(value);
    if (!Array.isArray(parsed)) return [];
    return parsed
      .filter((item) => item && typeof item.id === 'string')
      .map((item) => ({
        id: String(item.id),
        label: String(item.label ?? item.id),
        description: String(item.description ?? ''),
        routes: Array.isArray(item.routes)
          ? item.routes
              .filter((route: unknown) => route && typeof route === 'object')
              .map((route: { from?: unknown; to?: unknown }) => ({
                from: String(route.from ?? ''),
                to: String(route.to ?? ''),
              }))
          : [],
      }));
  } catch {
    return [];
  }
}

function parseJsonArray(value: string | null): string[] {
  if (!value) return [];
  try {
    const parsed = JSON.parse(value);
    return Array.isArray(parsed) ? parsed.map(String) : [];
  } catch {
    return [];
  }
}

export function toPlugin(row: PluginRow): Plugin {
  return {
    id: row.id,
    name: row.name,
    version: row.version,
    minCoreVersion: row.min_core_version,
    publisherId: row.publisher_id ?? null,
    publisherName: row.publisher_name,
    publisherVerified: Boolean(row.publisher_verified),
    category: row.category,
    description: row.description,
    readme: row.readme_markdown ?? '',
    routes: parseJsonArray(row.routes_json),
    platforms: parseJsonArray(row.platforms_json),
    screenshots: parseJsonArray(row.screenshots_json),
    downloadUrl: row.download_url,
    sha256: row.sha256 ?? '',
    icon: row.icon ?? 'package',
    downloads: row.downloads ?? 0,
    createdAt: row.created_at,
    schemaVersion: row.schema_version ?? 2,
    actions: parseActions(row.actions_json ?? null),
  };
}

/** Resolve the D1 binding from the Cloudflare runtime provided by the adapter. */
export function getDB(locals: App.Locals): D1Database {
  const db = locals.runtime?.env?.DB;
  if (!db) {
    throw new Error(
      'D1 binding "DB" is unavailable. Check the [[d1_databases]] block in wrangler.toml.',
    );
  }
  return db;
}

/**
 * Columns every plugin query selects. Publisher name and verification come from the
 * `publishers` row when the plugin is linked (`publisher_id`); otherwise the
 * denormalized values on the plugin row are used, so legacy rows still render.
 *
 * `schema_version` and `actions_json` arrived in migration 0023. Deploying this
 * code before that migration has run must not take the storefront down, so a
 * query that hits a missing column is retried without the two new columns —
 * every row then reads as a v2 plugin, which is what it is.
 */
const PLUGIN_COLUMNS = `
  p.id, p.name, p.version, p.min_core_version, p.publisher_id,
  COALESCE(pub.name, p.publisher_name)         AS publisher_name,
  COALESCE(pub.verified, p.publisher_verified) AS publisher_verified,
  p.category, p.description, p.readme_markdown, p.routes_json, p.platforms_json,
  p.screenshots_json, p.download_url, p.sha256, p.icon, p.downloads, p.created_at,
  p.schema_version, p.actions_json
`;

const PLUGIN_COLUMNS_PRE_0023 = `
  p.id, p.name, p.version, p.min_core_version, p.publisher_id,
  COALESCE(pub.name, p.publisher_name)         AS publisher_name,
  COALESCE(pub.verified, p.publisher_verified) AS publisher_verified,
  p.category, p.description, p.readme_markdown, p.routes_json, p.platforms_json,
  p.screenshots_json, p.download_url, p.sha256, p.icon, p.downloads, p.created_at
`;

const PLUGIN_SOURCE = `FROM plugins p LEFT JOIN publishers pub ON pub.id = p.publisher_id`;

/** D1 reports a missing column with "no such column"; anything else must surface. */
function isMissingColumn(error: unknown): boolean {
  const message = error instanceof Error ? error.message : String(error);
  return /no such column/i.test(message);
}

async function queryRows<T>(
  db: D1Database,
  tail: string,
  bindings: unknown[],
  shape: 'all' | 'first',
): Promise<T[]> {
  const run = async (columns: string) => {
    const statement = db
      .prepare(`SELECT ${columns} ${PLUGIN_SOURCE} ${tail}`);
    const bound = bindings.length > 0 ? statement.bind(...bindings) : statement;
    return shape === 'first'
      ? [await bound.first<T>()].filter((row): row is T => row !== null)
      : ((await bound.all<T>()).results ?? []);
  };
  try {
    return await run(PLUGIN_COLUMNS);
  } catch (error) {
    if (!isMissingColumn(error)) throw error;
    return run(PLUGIN_COLUMNS_PRE_0023);
  }
}

export async function listPlugins(db: D1Database): Promise<Plugin[]> {
  const rows = await queryRows<PluginRow>(
    db,
    'ORDER BY p.downloads DESC, p.name ASC',
    [],
    'all',
  );
  return rows.map(toPlugin);
}

/**
 * Case-insensitive search across the fields a visitor can see on a card: name,
 * description and category. The term is bound, never interpolated, so the `%`
 * wildcards are the only pattern syntax that reaches SQL. `COALESCE` keeps rows
 * with a NULL description matchable.
 */
export async function searchPlugins(db: D1Database, query: string): Promise<Plugin[]> {
  const term = `%${query.toLowerCase()}%`;
  const rows = await queryRows<PluginRow>(
    db,
    `WHERE LOWER(p.name) LIKE ?1
        OR LOWER(COALESCE(p.description, '')) LIKE ?1
        OR LOWER(p.category) LIKE ?1
     ORDER BY p.downloads DESC, p.name ASC`,
    [term],
    'all',
  );
  return rows.map(toPlugin);
}

export async function getPlugin(db: D1Database, id: string): Promise<Plugin | null> {
  const rows = await queryRows<PluginRow>(db, 'WHERE p.id = ?', [id], 'first');
  return rows.length > 0 ? toPlugin(rows[0]) : null;
}

/**
 * Match a plugin to a publisher by the explicit `publisher_id` link, falling back
 * to the display name only for rows that predate the link column.
 */
const PUBLISHER_MATCH = `(p.publisher_id = ?1 OR (p.publisher_id IS NULL AND p.publisher_name = ?2))`;

export async function listPluginsByPublisher(
  db: D1Database,
  publisherId: string,
  publisherName: string,
): Promise<Plugin[]> {
  const rows = await queryRows<PluginRow>(
    db,
    `WHERE ${PUBLISHER_MATCH} ORDER BY p.downloads DESC, p.name ASC`,
    [publisherId, publisherName],
    'all',
  );
  return rows.map(toPlugin);
}

export interface PublisherStats {
  totalPlugins: number;
  totalDownloads: number;
}

/** Live aggregates for the public profile — summed in D1, never cached in the row. */
export async function getPublisherStats(
  db: D1Database,
  publisherId: string,
  publisherName: string,
): Promise<PublisherStats> {
  const row = await db
    .prepare(
      `SELECT COUNT(*) AS total_plugins, COALESCE(SUM(p.downloads), 0) AS total_downloads
         FROM plugins p
        WHERE ${PUBLISHER_MATCH}`,
    )
    .bind(publisherId, publisherName)
    .first<{ total_plugins: number; total_downloads: number }>();
  return {
    totalPlugins: row?.total_plugins ?? 0,
    totalDownloads: row?.total_downloads ?? 0,
  };
}

/** Atomically bump the real download counter. Returns the target URL, if known. */
export async function incrementDownloads(db: D1Database, id: string): Promise<string | null> {
  const row = await db
    .prepare('UPDATE plugins SET downloads = downloads + 1 WHERE id = ? RETURNING download_url')
    .bind(id)
    .first<{ download_url: string }>();
  return row?.download_url ?? null;
}

/** Raw row as stored in `plugin_versions`. */
export interface PluginVersionRow {
  id: number;
  plugin_id: string;
  version: string;
  min_core_version: string | null;
  download_url: string;
  sha256: string;
  created_at: string;
}

/** Normalized release record handed to the version-history UI. */
export interface PluginVersion {
  id: number;
  pluginId: string;
  version: string;
  minCoreVersion: string;
  downloadUrl: string;
  sha256: string;
  createdAt: string;
}

export function toPluginVersion(row: PluginVersionRow): PluginVersion {
  return {
    id: row.id,
    pluginId: row.plugin_id,
    version: row.version,
    minCoreVersion: row.min_core_version ?? '3.9.0',
    downloadUrl: row.download_url,
    sha256: row.sha256,
    createdAt: row.created_at,
  };
}

/**
 * Every published release for a plugin, newest first.
 *
 * The ordering is done in JS with `compareVersions` rather than SQL because
 * `version` is free-form text: SQLite's `ORDER BY` would rank `1.9.0` above
 * `1.10.0`. The table is small (one row per release), so sorting in memory is
 * cheap and gives the version selector a trustworthy order.
 *
 * A missing `plugin_versions` table (pre-0010 database) is not fatal — callers
 * treat an empty list as "fall back to the row's current release".
 */
export async function listPluginVersions(
  db: D1Database,
  pluginId: string,
): Promise<PluginVersion[]> {
  const { results } = await db
    .prepare(
      `SELECT id, plugin_id, version, min_core_version, download_url, sha256, created_at
         FROM plugin_versions
        WHERE plugin_id = ?`,
    )
    .bind(pluginId)
    .all<PluginVersionRow>();
  return (results ?? [])
    .map(toPluginVersion)
    .sort((a, b) => compareVersions(b.version, a.version));
}

/**
 * Resolve the download URL for one specific release. Returns `null` when the
 * version was never published, which the download route turns into a 404 rather
 * than silently serving the latest bundle.
 */
export async function getVersionDownloadUrl(
  db: D1Database,
  pluginId: string,
  version: string,
): Promise<string | null> {
  const row = await db
    .prepare('SELECT download_url FROM plugin_versions WHERE plugin_id = ? AND version = ?')
    .bind(pluginId, version)
    .first<{ download_url: string }>();
  return row?.download_url ?? null;
}
