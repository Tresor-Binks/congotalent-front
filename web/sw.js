// Service worker de CongoTalent : notifications push et message hors connexion.
// Aucune mise en cache de l'application : la dernière version est toujours chargée.
const CACHE = 'ct-v1';
const OFFLINE = 'offline.html';

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(CACHE).then((c) => c.add(OFFLINE)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (event) => {
  if (event.request.mode !== 'navigate') return;
  // Les pages du serveur (/legal/…) gardent leur comportement normal.
  event.respondWith(fetch(event.request).catch(() => caches.match(OFFLINE)));
});

self.addEventListener('push', (event) => {
  let data = {};
  try { data = event.data.json(); } catch (_) {}
  const title = data.title || 'CongoTalent';
  event.waitUntil(Promise.all([
    self.registration.showNotification(title, {
      body: data.body || '',
      icon: 'icons/icon-192.png',
      badge: 'icons/badge.png',
      data: { route: data.route || '/notifications' },
    }),
    self.clients.matchAll({ type: 'window', includeUncontrolled: true })
      .then((list) => list.forEach((c) => c.postMessage({ type: 'received', title }))),
  ]));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const route = (event.notification.data || {}).route || '/notifications';
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
    const open = list[0];
    if (open) {
      open.postMessage({ type: 'open', route });
      return open.focus();
    }
    return self.clients.openWindow('./?ouvrir=' + encodeURIComponent(route));
  }));
});
