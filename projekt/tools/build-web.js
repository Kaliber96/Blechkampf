// Baut die Web-/Handy-Version nach dist/web: installierbare Web-App (PWA), die nach dem ersten Laden auch offline läuft.
const fs=require('fs'),path=require('path');const R=path.join(__dirname,'..'),W=path.join(R,'dist','web');const V=require('../package.json').version;
fs.rmSync(W,{recursive:true,force:true});fs.mkdirSync(W,{recursive:true});
let s=fs.readFileSync(path.join(R,'Blechduell.html'),'utf8');const a='<title>Blechduell</title>';if(!s.includes(a))throw new Error('Titel nicht gefunden');
s=s.replace(a,a+'\n<link rel="manifest" href="manifest.webmanifest">\n<link rel="icon" type="image/png" href="icon-192.png">');
const b='</body>';const i=s.lastIndexOf(b);
s=s.slice(0,i)+"<script>if('serviceWorker' in navigator&&location.protocol==='https:')addEventListener('load',()=>navigator.serviceWorker.register('sw.js').catch(()=>{}))</script>\n"+s.slice(i);
fs.writeFileSync(path.join(W,'index.html'),s);
fs.writeFileSync(path.join(W,'manifest.webmanifest'),JSON.stringify({name:'Blechduell',short_name:'Blechduell',description:'Roboter-Arena-Shooter',lang:'de',start_url:'./index.html',scope:'./',display:'fullscreen',orientation:'landscape',background_color:'#11151f',theme_color:'#11151f',
  icons:[{src:'icon-192.png',sizes:'192x192',type:'image/png'},{src:'icon-512.png',sizes:'512x512',type:'image/png'},{src:'icon-512.png',sizes:'512x512',type:'image/png',purpose:'maskable'}]},null,1));
// Service Worker: erst Netz (damit Updates sofort ankommen), sonst Zwischenspeicher (offline)
fs.writeFileSync(path.join(W,'sw.js'),`const C='blechduell-${V}';const F=['./','index.html','manifest.webmanifest','icon-192.png','icon-512.png'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(C).then(c=>c.addAll(F)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(n=>n!==C).map(n=>caches.delete(n)))).then(()=>self.clients.claim()))});
self.addEventListener('fetch',e=>{const u=new URL(e.request.url);if(e.request.method!=='GET'||u.origin!==location.origin)return;
  e.respondWith(fetch(e.request).then(r=>{if(r.ok){const cp=r.clone();caches.open(C).then(c=>c.put(e.request,cp))}return r}).catch(()=>caches.match(e.request,{ignoreSearch:true}).then(r=>r||caches.match('index.html'))))});
`);
for(const n of[192,512])fs.copyFileSync(path.join(R,'build',`icon-${n}.png`),path.join(W,`icon-${n}.png`));
fs.copyFileSync(path.join(R,'LIZENZEN.txt'),path.join(W,'LIZENZEN.txt'));console.log('dist/web bereit');
