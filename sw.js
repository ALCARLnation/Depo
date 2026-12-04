/* Household Emergency Binder — offline service worker */
const CACHE = 'heb-v3';
const ASSETS = [
  './',
  './index.html',
  './manifest.webmanifest',
  './sw.js',
  './css/base.css',
  './css/components.css',
  './css/print.css',
  './js/app.js',
  './js/db.js',
  './js/ui.js',
  './js/content/inventory.js',
  './js/content/checklists.js',
  './js/content/copy.js',
  './js/sections/home.js',
  './js/sections/inventory.js',
  './js/sections/contacts.js',
  './js/sections/guidelines.js',
  './js/sections/health.js',
  './js/sections/food.js',
  './js/sections/water.js',
  './js/sections/generator.js',
  './js/sections/well.js',
  './js/sections/extreme.js',
  './js/sections/garden.js',
  './js/sections/logs.js',
  './icons/icon-192.png',
  './icons/icon-512.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) => cache.addAll(ASSETS)).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys().then((keys) =>
      Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k)))
    ).then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  event.respondWith(
    caches.match(req).then((cached) => {
      if (cached) return cached;
      return fetch(req).then((res) => {
        const copy = res.clone();
        caches.open(CACHE).then((cache) => cache.put(req, copy));
        return res;
      }).catch(() => caches.match('./index.html'));
    })
  );
});
