/* The packaging script inserts the build manifest beside this code. */
const scope = new URL(self.registration.scope);
const prefix = 'cognivia-offline:' + scope.href + ':';
const cacheName = prefix + BUILD.id;
const navigation = new URL('index.html', scope).href;
const assets = new Map(Object.entries(BUILD.files).map(([path, hash]) => [
  new URL(path, scope).href,
  hash,
]));

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(cacheName);
    const requests = [...assets].map(([url, hash]) => new Request(url, {
      cache: 'reload',
      redirect: 'error',
      integrity: 'sha256-' + hash,
    }));
    try {
      await cache.addAll(requests);
    } catch (error) {
      await caches.delete(cacheName);
      throw error;
    }
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    // A waiting worker activates after all clients of the older build close.
    const keys = await caches.keys();
    await Promise.all(keys
      .filter((key) => key.startsWith(prefix) && key !== cacheName)
      .map((key) => caches.delete(key)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== scope.origin) return;
  url.search = '';
  url.hash = '';

  const path = event.request.mode === 'navigate' &&
      (url.href === scope.href || url.href === navigation)
    ? navigation
    : url.href;
  if (!assets.has(path)) return;

  event.respondWith((async () => {
    const cache = await caches.open(cacheName);
    const response = await cache.match(path);
    return response ?? fetch(event.request);
  })());
});
