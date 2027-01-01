import type { APIRoute } from 'astro';

export const prerender = false;

const DOWNLOAD_URL = 'https://openrom.dpdns.org/download';

/**
 * Downloads now live on the main website. Keep this route as a permanent
 * redirect so old Marketplace links and bookmarks keep working.
 */
export const GET: APIRoute = () =>
  new Response(null, {
    status: 301,
    headers: {
      Location: DOWNLOAD_URL,
      'Cache-Control': 'public, max-age=3600',
      'X-Robots-Tag': 'noindex, follow',
    },
  });
