const CACHE_NAME = 'recipe-atelier-offline-v4';
const COLD_START_TIMEOUT_MS = 2500;
const PRECACHE_ASSETS = [
  '/offline.html',
  '/favicon.svg?v=3',
  '/manifest.webmanifest?v=3',
  '/icon-192.png?v=3',
  '/icon-512.png?v=3',
  '/images/recipes/default-dish.jpg'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(PRECACHE_ASSETS))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

async function isRenderColdStartResponse(response) {
  if (!response) return true;
  if (response.status === 502 || response.status === 503 || response.status === 504) return true;
  if (!response.ok) return false;

  const contentType = response.headers.get('content-type') || '';
  if (!contentType.includes('text/html')) return false;

  try {
    const sample = (await response.clone().text()).slice(0, 3000);
    const hasAppSignature = sample.includes('Recipe Atelier') || sample.includes('pwa-install');
    const looksLikeRenderInterstitial =
      /render\.com|application loading|service waking|spin(ning)? up/i.test(sample);
    return !hasAppSignature && looksLikeRenderInterstitial;
  } catch (_) {
    return false;
  }
}

async function notifyClientsRenderWaking() {
  try {
    const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    clients.forEach((client) => client.postMessage({ type: 'SW_RENDER_WAKING' }));
  } catch (_) {}
}

async function handleNavigationRequest(request) {
  const networkPromise = fetch(request).then(async (res) => {
    const isColdStart = await isRenderColdStartResponse(res);
    if (isColdStart) {
      throw new Error('RENDER_COLD_START');
    }
    if (res.ok) {
      const clone = res.clone();
      caches.open(CACHE_NAME).then((cache) => cache.put(request, clone));
    }
    return res;
  });

  const timeoutPromise = new Promise((_, reject) => {
    setTimeout(() => reject(new Error('COLD_START_TIMEOUT')), COLD_START_TIMEOUT_MS);
  });

  try {
    return await Promise.race([networkPromise, timeoutPromise]);
  } catch (err) {
    const cached = await caches.match(request);
    if (cached) {
      if (err && (err.message === 'COLD_START_TIMEOUT' || err.message === 'RENDER_COLD_START')) {
        notifyClientsRenderWaking();
      }
      return cached;
    }

    // No cached page yet: wait for the live network request so first-time visitors still load
    try {
      return await networkPromise;
    } catch (_) {
      return (await caches.match('/offline.html')) || Response.error();
    }
  }
}

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  if (
    url.pathname.startsWith('/users') ||
    url.pathname.startsWith('/demo_session') ||
    url.pathname.startsWith('/ai_sous_chef') ||
    url.pathname.startsWith('/locale') ||
    url.pathname.startsWith('/currency') ||
    url.pathname.startsWith('/tts') ||
    url.pathname.startsWith('/health') ||
    url.pathname.endsWith('.csv') ||
    url.pathname.endsWith('.txt')
  ) {
    return;
  }

  // Cache-First for static assets and dish photos
  if (
    url.pathname.startsWith('/assets/') ||
    url.pathname.startsWith('/images/') ||
    url.pathname.startsWith('/icons/') ||
    url.pathname === '/favicon.svg' ||
    url.pathname === '/manifest.webmanifest'
  ) {
    event.respondWith(
      caches.match(request).then((cached) => {
        if (cached) return cached;
        return fetch(request).then((res) => {
          if (res.ok) {
            const clone = res.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(request, clone));
          }
          return res;
        });
      })
    );
    return;
  }

  // Fast-Boot Cold-Start Shield for HTML navigations
  if (request.mode === 'navigate' || (request.headers.get('accept') || '').includes('text/html')) {
    event.respondWith(handleNavigationRequest(request));
  }
});
