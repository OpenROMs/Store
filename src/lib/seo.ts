/** Canonical Marketplace host and host-based robots policy. */
export const CANONICAL_HOST = 'store.openrom.dpdns.org';

export function hostname(host: string | null | undefined): string {
  return (host ?? '').split(':')[0].trim().toLowerCase();
}

export function isPagesDevHost(host: string | null | undefined): boolean {
  const name = hostname(host);
  return name === 'pages.dev' || name.endsWith('.pages.dev');
}

/**
 * Cloudflare Pages previews are useful for testing but must never compete with
 * the custom domain in search results.
 */
export function robotsTagForHost(host: string | null | undefined): string | null {
  if (isPagesDevHost(host)) return 'noindex, follow';
  if (hostname(host) === CANONICAL_HOST) return 'index, follow';
  return null;
}
