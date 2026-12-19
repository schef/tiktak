// Stable scope across versioned releases. Always check the network for the
// launch page, while immutable release assets can safely be served from cache.
const CACHE = 'tiktak-installed-app-v1';
const ROOT = new URL('./', self.location).pathname;

self.addEventListener('install', event => event.waitUntil(self.skipWaiting()));
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

async function remember(request, response) {
  if (response.ok) {
    try {
      const cache = await caches.open(CACHE);
      await cache.put(request, response.clone());
    } catch (error) {
      // Cache quotas must never prevent an online player from loading the game.
      console.warn('Tiktak cache unavailable:', error);
    }
  }
  return response;
}

self.addEventListener('fetch', event => {
  const request = event.request;
  const url = new URL(request.url);
  if (request.method !== 'GET' || url.origin !== self.location.origin || !url.pathname.startsWith(ROOT)) return;
  if (request.mode === 'navigate') {
    event.respondWith((async () => {
      try {
        const response = await fetch(request, {cache: 'no-cache'});
        if (response.ok) return await remember(request, response);
        return (await caches.match(request)) || response;
      } catch (error) {
        return (await caches.match(request)) || new Response('Connect to the Internet to load Tiktak for the first time.', {
          status: 503, headers: {'Content-Type': 'text/plain; charset=utf-8'},
        });
      }
    })());
  } else if (url.pathname.startsWith(ROOT + 'releases/')) {
    event.respondWith((async () => {
      const cached = await caches.match(request);
      return cached || await remember(request, await fetch(request));
    })());
  }
});
