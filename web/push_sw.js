// REQ-039: service worker of the pending approvals reminder only, registered with the `/push/` scope.
const DEFAULT_TITLE = 'Lions Pontos';
const DEFAULT_URL = '/clube/aprovacoes';
const ICON = '/icons/Icon-192.png';

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('push', (event) => {
  const data = event.data ? event.data.json() : {};
  event.waitUntil(
    self.registration.showNotification(data.title || DEFAULT_TITLE, {
      body: data.body,
      icon: ICON,
      badge: ICON,
      data: { url: data.url || DEFAULT_URL },
    }),
  );
});

// Takes an open window of the app to the url; a window this worker cannot navigate gives way to a new one.
async function openApp(url) {
  const windows = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
  for (const client of windows) {
    try {
      // Navigating comes first: a refused navigation must not spend the permission to open a window.
      const navigated = await client.navigate(url);
      return (navigated || client).focus();
    } catch (_) {
      // This window is not controlled by this worker.
    }
  }
  return self.clients.openWindow(url);
}

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = (event.notification.data && event.notification.data.url) || DEFAULT_URL;
  event.waitUntil(openApp(url));
});
