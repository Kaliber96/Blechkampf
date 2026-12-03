// Prüfung der veröffentlichten Website nach dem Hochladen:  node tests/live.js   (npm run test:live)
// Wartet, bis GitHub Pages die neue Fassung ausliefert, vergleicht dann alle Dateien mit dem Hauptordner des Repositorys
// und öffnet Seite und Spiel in einem Browser (auch ohne Netz). Braucht Zugriff auf die Adresse aus website.json.
const {chromium,devices}=require('playwright');const fs=require('fs'),path=require('path'),os=require('os'),crypto=require('crypto');const {execFileSync}=require('child_process');
const {config,R}=require('../tools/site.js');const B=config().url,W=path.join(R,'..'),T=fs.mkdtempSync(path.join(os.tmpdir(),'bdlive-'));let fail=0;
const check=(ok,n,i)=>{console.log((ok?'  ✓ ':'  ✗ ')+n+(i!==undefined?'  → '+(typeof i==='string'?i:JSON.stringify(i)):''));if(!ok)fail++};
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const warte=async(fn,ms=30000,schritt=300)=>{const t=Date.now();for(;;){let v=null;try{v=await fn()}catch(e){}if(v)return v;if(Date.now()-t>ms)return null;await new Promise(r=>setTimeout(r,schritt))}};
// curl statt fetch: curl benutzt den Proxy der Cloud-Sitzung von selbst
const hole=p=>{const f=path.join(T,'d');let st='000';try{st=execFileSync('curl',['-sS','-m','300','-o',f,'-w','%{http_code}',B+p],{stdio:['ignore','pipe','ignore']}).toString()}catch(e){}return{st,buf:fs.existsSync(f)?fs.readFileSync(f):Buffer.alloc(0)}};
(async()=>{if(!B)throw new Error('website.json: url fehlt');const lokal=fs.readFileSync(path.join(W,'spiele.json'));const m=JSON.parse(lokal);
  console.log('Website: '+B+'\n\n1 · Veröffentlichte Dateien');
  const da=await warte(()=>{const r=hole('spiele.json');return r.st==='200'&&r.buf.equals(lokal)},300000,8000);
  check(!!da,'Die Website liefert die Spiele-Liste aus dem Repository (GitHub Pages braucht nach dem Hochladen ein bis zwei Minuten)');
  if(!da){console.log('Abbruch: Die Website zeigt noch einen anderen Stand. Ist alles committet und gepusht?');process.exit(1)}
  const F=['index.html','404.html','seite.css','seite.js','sw.js','manifest.webmanifest'];for(const g of m.spiele)for(const f of g.dateien)F.push(g.pfad+f.pfad);if(m.launcher&&m.launcher.windows)F.push(m.launcher.windows.datei);
  const ab=F.filter(f=>{const r=hole(f);return r.st!=='200'||sha(r.buf)!==sha(fs.readFileSync(path.join(W,f)))});
  check(ab.length===0,F.length+' Dateien stimmen Byte für Byte'+(m.launcher&&m.launcher.windows?' (auch der Windows-Launcher)':''),ab.length?ab:undefined);
  for(const g of m.spiele)console.log('    '+g.name+' '+g.version);
  console.log('\n2 · Im Browser');
  const b=await chromium.launch({proxy:process.env.HTTPS_PROXY?{server:process.env.HTTPS_PROXY}:undefined,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const neu=async o=>{const c=await b.newContext({locale:'de-DE',viewport:{width:1280,height:800},...o});const p=await c.newPage();const errs=[];p.on('pageerror',e=>errs.push('PAGEERR '+e.message));
    p.on('console',x=>{if(x.type()==='error'&&!/peerjs|WebSocket|ERR_INTERNET_DISCONNECTED|ERR_FAILED|Failed to load resource/.test(x.text()))errs.push(x.text())});return{c,p,errs}};
  let t=await neu({});await t.p.goto(B);await t.p.waitForTimeout(1500);const g0=m.spiele[0];
  const k=await t.p.evaluate(()=>{const k=document.querySelector('#held .karte');return k&&{name:k.querySelector('.titel').textContent,st:k.querySelector('.stand').textContent,bild:k.querySelector('img').naturalWidth}});
  check(k&&k.name===g0.name&&k.st.includes(g0.version)&&k.bild>0,'Die Seite zeigt '+g0.name+' '+g0.version,k);
  const sw=await warte(()=>t.p.evaluate(async()=>{const r=await navigator.serviceWorker.ready;const ks=await caches.keys();if(!r.active||ks.length!==1)return null;return{cache:ks[0],n:(await(await caches.open(ks[0])).keys()).length}}),60000);
  check(!!sw&&sw.n>=12,'Offline-Speicher ist eingerichtet',sw);
  await t.p.click('#held .karte .big');await t.p.waitForTimeout(5000);
  const sp=await t.p.evaluate(()=>({pfad:location.pathname,titel:document.title,gl:!!document.querySelector('canvas')}));
  check(sp.pfad.endsWith('/'+g0.pfad+g0.start)&&sp.gl,'„Spielen“ startet das Spiel',sp);
  await t.c.setOffline(true);await t.p.goto(B+g0.pfad+g0.start).catch(()=>{});await t.p.waitForTimeout(4000);
  check(await t.p.evaluate(()=>!!document.querySelector('canvas')).catch(()=>false),'Ohne Netz startet das Spiel aus dem Offline-Speicher');
  await t.p.goto(B).catch(()=>{});await t.p.waitForTimeout(1500);check(await t.p.evaluate(()=>!!document.querySelector('#held .karte')).catch(()=>false),'Ohne Netz erscheint auch die Launcher-Seite');
  await t.c.setOffline(false);check(t.errs.length===0,'Keine Fehlermeldungen im Browser',t.errs);await t.c.close();
  t=await neu({serviceWorkers:'block'});const r=await t.p.goto(B+'Index.html');const um=await warte(()=>t.p.evaluate(()=>!!document.querySelector('#held .karte')),15000);
  check(r.status()===404&&um&&t.p.url()===B,'Eine alte Adresse (Index.html) führt zur Launcher-Seite',t.p.url());await t.c.close();
  t=await neu({...devices['iPhone 13'],serviceWorkers:'block'});await t.p.goto(B);await t.p.waitForTimeout(1500);
  check(await t.p.evaluate(()=>!!document.querySelector('#held .karte')&&document.querySelectorAll('.geraet').length>0)&&t.errs.length===0,'Handy-Ansicht lädt ohne Fehler',t.errs);await t.c.close();
  await b.close();fs.rmSync(T,{recursive:true,force:true});console.log('\n'+(fail?fail+' Prüfung(en) fehlgeschlagen':'Alle Prüfungen bestanden'));process.exit(fail?1:0)})().catch(e=>{console.error(e);process.exit(1)});
