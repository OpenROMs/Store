import { defineMiddleware } from 'astro:middleware';
import { robotsTagForHost } from './lib/seo';

/**
 * Keep the pages.dev deployment out of Google's index while leaving the
 * canonical Marketplace host indexable.
 */
export const onRequest = defineMiddleware(async (context, next) => {
  const response = await next();
  if (response.headers.has('X-Robots-Tag')) return response;
  const tag = robotsTagForHost(context.request.headers.get('host'));
  if (!tag) return response;

  const headers = new Headers(response.headers);
  headers.set('X-Robots-Tag', tag);
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
});
