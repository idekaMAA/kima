// Service Worker liviano (solo red): habilita la instalación como PWA
// sin atrapar versiones viejas de index.html en caché.
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", e => {
  if (e.request.method !== "GET") return;
  e.respondWith(fetch(e.request));
});
