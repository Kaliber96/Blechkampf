// Service Worker der Launcher-Website: erst das Netz (damit Updates sofort ankommen), sonst der Zwischenspeicher (offline spielbar).
// Marke, Dateiliste, Dateigrößen und Spielversionen setzt tools/site.js ein; die Marke ändert sich mit jedem geänderten Inhalt.
const M="218bc4a4c84fc95b",C='launcher-'+M,F=["icon-192.png","icon-512.png","index.html","manifest.webmanifest","schrift/bungee.woff2","schrift/rubik.woff2","seite.css","seite.js","spiele.json","spiele/blechduell/icon-192.png","spiele/blechduell/icon-512.png","spiele/blechduell/index.html","spiele/blechduell/kachel.jpg","spiele/blechduell/manifest.webmanifest"],G=[38811,206435,4145,653,14344,35348,7976,18948,1737,38811,206435,2372046,113654,689],V={"blechduell":"0.39.0-beta"},BASIS=self.registration.scope;let lahm=0;
// Meldungen an die offenen Seiten (Launcher-Seite zeigt damit „Aktualisiere … 40 %“ und „gerade aktualisiert“)
const sag=m=>self.clients.matchAll({type:'window',includeUncontrolled:true}).then(ks=>{for(const k of ks)k.postMessage(Object.assign({launcher:1,marke:M,spiele:V},m))}).catch(()=>{});
self.addEventListener('install',e=>{const ges=G.reduce((a,b)=>a+b,0)||1;let da=0,zuletzt=0;let offen=0,zu=false;const melde=()=>{if(zu)return;const t=Date.now();if(t-zuletzt>200){zuletzt=t;sag({z:'laden',p:Math.min(1,da/ges)})}else if(!offen)offen=setTimeout(()=>{offen=0;melde()},220)};sag({z:'laden',p:0});
  e.waitUntil(caches.open(C).then(c=>Promise.all(F.map(async(f,i)=>{const r=await fetch(new Request(f,{cache:'no-cache'}));if(!r.ok)throw new Error(f);
      // Beim Speichern mitzählen, wie viel schon da ist (wo der Browser das Mitlesen nicht kann, zählt die Datei am Ende als Ganzes)
      let n=0,k=null;try{k=r.clone()}catch(x){}const zaehle=(async()=>{try{const rd=k.body.getReader();for(;;){const{done,value}=await rd.read();if(done)break;n+=value.length;da+=value.length;melde()}}catch(x){}})();
      await c.put(new URL(f,BASIS).href,r);await zaehle;da+=Math.max(0,(G[i]||0)-n);melde()}))).then(()=>{zu=true;clearTimeout(offen);return self.skipWaiting()},x=>{zu=true;clearTimeout(offen);sag({z:'fehler'});throw x}))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(n=>n.startsWith('launcher-')&&n!==C).map(n=>caches.delete(n)))).then(()=>self.clients.claim()).then(()=>sag({z:'fertig'})))});
self.addEventListener('message',e=>{const d=e.data;if(d&&d.launcher==='stand'&&e.source)e.source.postMessage({launcher:1,marke:M,spiele:V,z:'stand'})});
// Woran sich zwei Fassungen derselben Datei unterscheiden lassen, ohne sie ganz zu laden
const fassung=r=>{const h=r.headers;return(h.get('etag')||'').replace(/^W\//,'')||h.get('last-modified')||''},anders=(a,b)=>{const x=fassung(a),y=fassung(b);return!!x&&!!y&&x!==y};
self.addEventListener('fetch',e=>{const q=e.request,u=new URL(q.url);
  // Nur eigene Seiten und Dateien; große Downloads und Teilabrufe gehen direkt ins Netz
  if(q.method!=='GET'||!u.href.startsWith(BASIS)||u.pathname.includes('/downloads/')||q.headers.has('range'))return;
  const key=u.origin+(u.pathname.endsWith('/')?u.pathname+'index.html':u.pathname),nav=q.mode==='navigate',muss=!nav&&q.cache==='reload';
  e.respondWith((async()=>{const c=await caches.open(C),alt=await c.match(key);let kopf=null;const ab=new AbortController();
    const netz=(async()=>{const r=await fetch(nav?new Request(q.url,{cache:'no-cache',credentials:'same-origin',signal:ab.signal}):new Request(q,{cache:muss?'reload':'no-cache',signal:ab.signal}));kopf=r;
      if(nav&&r.redirected)return Response.redirect(r.url,302);
      if(r.ok&&r.type==='basic')await c.put(key,r.clone());return r})();
    // Das Auffrischen des Speichers zu Ende bringen, auch wenn die Seite ihre Antwort schon hat (manche Browser brechen es sonst ab).
    // Aber nicht endlos: Meldet sich der Server 20 Sekunden gar nicht oder dauert es länger als 2 Minuten, wird abgebrochen –
    // ein hängender Abruf hielte sonst diese Fassung am Leben und eine neue käme nicht zum Zug.
    if(alt){const t1=setTimeout(()=>{if(!kopf)ab.abort()},20000),t2=setTimeout(()=>ab.abort(),120000),weg=()=>{clearTimeout(t1);clearTimeout(t2)};netz.then(weg,weg)}
    e.waitUntil(netz.catch(()=>{}));
    if(!alt)return netz;
    const gut=netz.then(r=>r.ok||(r.status>=300&&r.status<400)?r:alt).catch(()=>alt);
    // Ausdrücklich „frisch holen“ (Update-Knopf im Spiel): auf das Netz warten, egal wie lange; nur bei Fehler gilt die gespeicherte Fassung
    if(muss)return gut;
    // Gespeicherte Fassung vorhanden: Das Netz bekommt 4 Sekunden, bei Fehler oder Funkloch gilt die gespeicherte.
    // Hat das Netz gerade erst getrödelt, kommt für die nächste halbe Minute alles sofort aus dem Speicher (aufgefrischt wird trotzdem).
    if(Date.now()-lahm<30000)return alt;
    let da=false;gut.then(()=>{da=true});const aus=z=>{if(!da)lahm=Date.now();z(alt)};
    // Hat die Antwort nach 4 Sekunden schon begonnen und ist sie eine andere Fassung als die gespeicherte, ist das ein Update:
    // Dann darf das Laden insgesamt bis zu 20 Sekunden dauern – sonst bliebe bei langsamem Netz immer die alte Fassung.
    return Promise.race([gut,new Promise(z=>setTimeout(()=>{if(da)return;if(kopf&&kopf.ok&&anders(kopf,alt))setTimeout(()=>aus(z),16000);else aus(z)},4000))])})())});
