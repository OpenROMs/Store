import type { APIRoute } from 'astro';
import {
  OPENROM_RELEASES_URL,
  isDownloadTarget,
  resolveDownload,
} from '../../lib/releases.ts';

export const prerender = false;

const ASSET_CACHE = 'public, max-age=0, s-maxage=900, stale-while-revalidate=86400';
const FALLBACK_CACHE = 'public, max-age=0, s-maxage=60';

function redirect(location: string, cacheControl: string): Response {
  return new Response(null, {
    status: 302,
    headers: {
      Location: location,
      'Cache-Control': cacheControl,
    },
  });
}

/**
 * Stable download link for the main OpenROM app.
 *
 * GitHub Releases contain only versioned filenames, so `/dl/<target>` asks the
 * GitHub API for the latest release and redirects to the matching asset. If the
 * API is rate-limited or an asset is missing, send the visitor to the release
 * page instead of a dead end.
 */
export const GET: APIRoute = async ({ params }) => {
  const target = params.target;

  if (!target || !isDownloadTarget(target)) {
    return new Response('Unknown download target', {
      status: 404,
      headers: {
        'Content-Type': 'text/plain; charset=utf-8',
        'Cache-Control': 'no-store',
      },
    });
  }

  try {
    const assetUrl = await resolveDownload(target);
    if (assetUrl) {
      return redirect(assetUrl, ASSET_CACHE);
    }
  } catch (error) {
    console.error(`Failed to resolve OpenROM download "${target}"`, error);
  }

  return redirect(OPENROM_RELEASES_URL, FALLBACK_CACHE);
};
