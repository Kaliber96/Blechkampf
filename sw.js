// Service Worker der Launcher-Website: erst das Netz (damit Updates sofort ankommen), sonst der Zwischenspeicher (offline spielbar).
// Marke und Dateiliste setzt tools/build-site.js ein; die Marke ändert sich mit jedem geänderten Inhalt.
const C='launcher-9e7102f8dbaa3a6c',F=["icon-192.png","icon-512.png","index.html","manifest.webmanifest","schrift/bungee.woff2","schrift/rubik.woff2","seite.css","seite.js","spiele.json","spiele/blechduell/icon-192.png","spiele/blechduell/icon-512.png","spiele/blechduell/index.html","spiele/blechduell/kachel.jpg","spiele/blechduell/manifest.webmanifest"],BASIS=self.registration.scope;let lahm=0;
self.addEventListener('install',e=>{e.waitUntil(caches.open(C).then(c=>Promise.all(F.map(f=>fetch(new Request(f,{cache:'no-cache'})).then(r=>{if(!r.ok)throw new Error(f);return c.put(new URL(f,BASIS).href,r)})))).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(n=>n.startsWith('launcher-')&&n!==C).map(n=>caches.delete(n)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{const q=e.request,u=new URL(q.url);
  // Nur eigene Seiten und Dateien; große Downloads und Teilabrufe gehen direkt ins Netz
  if(q.method!=='GET'||!u.href.startsWith(BASIS)||u.pathname.includes('/downloads/')||q.headers.has('range'))return;
  const key=u.origin+(u.pathname.endsWith('/')?u.pathname+'index.html':u.pathname),nav=q.mode==='navigate';
  e.respondWith((async()=>{const c=await caches.open(C),alt=await c.match(key);
    const netz=(async()=>{const r=await fetch(nav?new Request(q.url,{cache:'no-cache',credentials:'same-origin'}):new Request(q,{cache:'no-cache'}));
      if(nav&&r.redirected)return Response.redirect(r.url,302);
      if(r.ok&&r.type==='basic')await c.put(key,r.clone());return r})();
    if(!alt)return netz;
    // Gespeicherte Fassung vorhanden: Das Netz bekommt 4 Sekunden, bei Fehler oder Funkloch gilt die gespeicherte.
    // Hat das Netz gerade erst getrödelt, kommt für die nächste halbe Minute alles sofort aus dem Speicher (aufgefrischt wird trotzdem).
    const gut=netz.then(r=>r.ok||(r.status>=300&&r.status<400)?r:alt).catch(()=>alt);if(Date.now()-lahm<30000)return alt;
    let da=false;gut.then(()=>{da=true});return Promise.race([gut,new Promise(z=>setTimeout(()=>{if(!da)lahm=Date.now();z(alt)},4000))])})())});
