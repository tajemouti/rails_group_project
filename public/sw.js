const CACHE_NAME = 'recipe-atelier-v1';
const STATIC_ASSETS = [
  '/favicon.svg',
  '/manifest.webmanifest',
  '/icons/icon-192.png',
  '/icons/icon-512.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(STATIC_ASSETS)).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // Never intercept auth, demo login, AI Sous-Chef, or CSV/TXT exports
  if (
    url.pathname.startsWith('/users') ||
    url.pathname.startsWith('/demo_session') ||
    url.pathname.startsWith('/ai_sous_chef') ||
    url.pathname.startsWith('/locale') ||
    url.pathname.endsWith('.csv') ||
    url.pathname.endsWith('.txt')
  ) {
    return;
  }

  // Cache-first for static bundled visuals & icons; network-first for HTML pages
  if (url.pathname.startsWith('/images/') || url.pathname.startsWith('/icons/') || url.pathname === '/favicon.svg') {
    event.respondWith(
      caches.match(request).then((cached) => cached || fetch(request).then((res) => {
        if (res.ok) {
          const clone = res.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(request, clone));
        }
        return res;
      }))
    );
  }
});
