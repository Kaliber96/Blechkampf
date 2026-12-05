// Test der eigenen Website (Launcher-Seite + Spiel) gegen einen lokalen Webserver:  node tests/website.js
// Prüft Seite, Sprachen, Installations-Hinweise je Gerät, Spielstart und Rücksprung, Offline-Betrieb, Update (auch von Hand und bei langsamem Netz) und Spielstand.
// Echte Handys, das echte „Zum Home-Bildschirm“ und ein echter Webspace können hier nicht geprüft werden.
const {chromium,devices}=require('playwright');const fs=require('fs'),path=require('path'),os=require('os'),crypto=require('crypto');
const {check,done}=require('./lib.js');const S=require('./server.js');const {baueWebsite,config}=require('../tools/site.js');const NAME=config().name;const {gueltig}=require('../launcher/manifest.js');
const V=require('../package.json').version,T=fs.mkdtempSync(path.join(os.tmpdir(),'bdweb-')),BILD=process.env.BD_BILD||'';
const warte=async(fn,ms=20000)=>{const t=Date.now();for(;;){let v=null;try{v=await fn()}catch(e){}if(v)return v;if(Date.now()-t>ms)return null;await new Promise(r=>setTimeout(r,150))}};
const marke=m=>(id,html)=>html.replace('<title>Blechduell</title>','<title>Blechduell</title>\n<meta name="bd-test" content="'+m+'">');
const UA_WIN='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36';
(async()=>{
  fs.writeFileSync(path.join(T,'Probe-Setup.exe'),Buffer.alloc(3*1048576,7));
  // Der Testserver liefert die Seite im Hauptverzeichnis aus – die Fehlerseite 404.html muss deshalb dorthin zeigen, nicht auf den Pfad der echten Website
  const lokal=c=>{c.url='https://beispiel.invalid/'};
  const A=baueWebsite({out:path.join(T,'A'),setup:null,config:lokal}),B=baueWebsite({out:path.join(T,'B'),setup:null,version:'9.9.9-test',patch:marke('B'),config:lokal}),C=baueWebsite({out:path.join(T,'C'),setup:null,version:'9.9.10-test',patch:marke('C'),config:lokal}),D=baueWebsite({out:path.join(T,'D'),setup:null,version:'9.9.11-test',patch:marke('D'),config:lokal}),W=baueWebsite({out:path.join(T,'W'),setup:path.join(T,'Probe-Setup.exe'),config:lokal}),E=baueWebsite({out:path.join(T,'E'),setup:null});
  const srv=await S.start(A.ziel);const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const neu=async(o={})=>{const c=await b.newContext({locale:'de-DE',viewport:{width:1280,height:800},...o});const p=await c.newPage();const errs=[];p.on('pageerror',e=>errs.push('PAGEERR '+e.message));
    p.on('console',m=>{if(m.type()==='error'&&!/peerjs|WebSocket|ERR_INTERNET_DISCONNECTED|ERR_FAILED|Failed to load resource/.test(m.text()))errs.push(m.text())});return{c,p,errs}};
  const karte=p=>p.evaluate(()=>{const k=document.querySelector('#held .karte');return k&&{name:k.querySelector('.titel').textContent,st:k.querySelector('.stand').textContent,href:k.querySelector('.big').getAttribute('href'),knopf:k.querySelector('.big').textContent,bild:k.querySelector('img').naturalWidth}});
  const geraete=p=>p.evaluate(()=>[...document.querySelectorAll('.geraet')].map(g=>({t:g.querySelector('h3').textContent,ich:g.classList.contains('ich'),knopf:(g.querySelector('.big')||{}).textContent||'',href:(g.querySelector('a.big')||{getAttribute:()=>''}).getAttribute('href')})));

  console.log('\n1 · Spiele-Liste und Dateien');
  const m=JSON.parse(fs.readFileSync(path.join(A.ziel,'spiele.json'),'utf8'));let ok=true;try{gueltig(m)}catch(e){ok=false}
  check(ok&&m.spiele[0].id==='blechduell'&&m.spiele[0].version===V,'spiele.json ist gültig und nennt Blechduell '+V);
  check(m.spiele.every(g=>g.dateien.every(f=>{const d=fs.readFileSync(path.join(A.ziel,g.pfad,f.pfad));return d.length===f.groesse&&crypto.createHash('sha256').update(d).digest('hex')===f.sha256})),'Größen und Prüfsummen in der Liste passen zu den Dateien');
  const swF=JSON.parse(fs.readFileSync(path.join(A.ziel,'sw.js'),'utf8').match(/F=(\[[^\]]*\])/)[1]);
  check(swF.length>=12&&swF.every(f=>fs.existsSync(path.join(A.ziel,f))),'Alle Dateien für den Offline-Speicher existieren',swF.length);
  check(A.marke!==B.marke,'Die Marke des Offline-Speichers ändert sich mit dem Inhalt');
  {const u=config().url,f=path.join(E.ziel,'404.html'),pf=u&&new URL(u).pathname;
    check(u?fs.existsSync(f)&&fs.readFileSync(f,'utf8').includes('content="0; url='+pf+'"'):!fs.existsSync(f),u?'Fehlerseite 404.html zeigt auf den Pfad der eingetragenen Website':'Keine Adresse eingetragen – keine Fehlerseite',pf)}

  console.log('\n2 · Launcher-Seite');
  let t=await neu({userAgent:UA_WIN});await t.p.goto(srv.url);await t.p.waitForTimeout(700);let k=await karte(t.p);
  check(await t.p.title()===NAME&&await t.p.evaluate(()=>document.querySelector('#marke').textContent)===NAME&&k&&k.name==='Blechduell'&&k.st.includes(V)&&k.bild>0,'Seite zeigt das Spiel mit Version und Titelbild',k);
  check(k&&k.href==='spiele/blechduell/index.html'&&/Spielen/.test(k.knopf),'„Spielen“ führt zum Spiel',k&&k.href);
  {const x=await neu({userAgent:UA_WIN});const r=await x.p.goto(srv.url+'Index.html');const ok=await warte(()=>x.p.evaluate(()=>!!document.querySelector('#held .karte')),8000);
    check(r.status()===404&&ok&&new URL(x.p.url()).pathname==='/','Alte oder falsche Adresse (z. B. Index.html) führt zur Launcher-Seite',x.p.url().replace(srv.url,'/'));await x.c.close()}
  check(await t.p.evaluate(()=>document.fonts.check('20px Bungee')&&document.fonts.check('16px Rubik')),'Schriften geladen (kommen von der eigenen Seite)');
  check(srv.st.abrufe.every(p=>!/^https?:/.test(p))&&await t.p.evaluate(()=>performance.getEntriesByType('resource').every(r=>r.name.startsWith(location.origin))),'Die Seite lädt nichts von fremden Servern');
  let g=await geraete(t.p);check(g.length===3&&g[0].t==='Windows'&&g[0].ich&&!g[1].ich,'Windows-PC: Windows-Karte steht vorn und ist als „Dein Gerät“ markiert',g.map(x=>x.t));
  check(g[0].knopf===''&&g[0].href==='','Ohne gebauten Launcher wird kein Windows-Download angeboten');
  await t.p.click('#sprache [data-l=en]');check((await karte(t.p)).knopf.includes('Play')&&await t.p.evaluate(()=>document.querySelector('#instH').textContent==='Install as an app'&&document.documentElement.lang==='en'),'Umschalten auf Englisch');
  await t.p.reload();await t.p.waitForTimeout(500);check((await karte(t.p)).knopf.includes('Play'),'Die Sprachwahl bleibt nach dem Neuladen');await t.p.click('#sprache [data-l=de]');
  check(t.errs.length===0,'Keine Fehler (auch keine Verstöße gegen die Sicherheitsregeln der Seite)',t.errs);if(BILD)await t.p.screenshot({path:path.join(BILD,'website-pc.png'),fullPage:true});await t.c.close();
  t=await neu();await t.p.goto(require('url').pathToFileURL(path.join(A.ziel,'index.html')).href);await t.p.waitForTimeout(600);k=await karte(t.p);
  check(k&&k.name==='Blechduell'&&k.st.includes(V)&&k.bild>0,'Vorschau als lokale Datei (ohne Server) zeigt die Seite ebenfalls',k);await t.c.close();
  t=await neu({...devices['iPhone 13']});await t.p.goto(srv.url);await t.p.waitForTimeout(600);g=await geraete(t.p);
  check(g[0].t==='iPhone & iPad'&&g[0].ich,'iPhone: Anleitung für iPhone steht vorn',g.map(x=>x.t));
  check(await t.p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'Handy-Hochformat: nichts ragt seitlich heraus');if(BILD)await t.p.screenshot({path:path.join(BILD,'website-iphone.png'),fullPage:true});await t.c.close();
  t=await neu({...devices['Pixel 7']});await t.p.goto(srv.url);await t.p.waitForTimeout(600);g=await geraete(t.p);check(g[0].t==='Android'&&g[0].ich&&g[0].knopf==='','Android: Anleitung für Android steht vorn',g.map(x=>x.t));
  await t.p.evaluate(()=>{const e=new Event('beforeinstallprompt');e.prompt=()=>{window.__p=1};dispatchEvent(e)});g=await geraete(t.p);
  check(g[0].knopf==='Jetzt installieren','Bietet der Browser die Installation an, erscheint „Jetzt installieren“',g[0]);await t.p.click('.geraet.ich .big');
  check(await t.p.evaluate(()=>window.__p===1&&!document.querySelector('.geraet.ich .big')),'Der Knopf löst die Installation aus und verschwindet danach');await t.c.close();
  t=await neu({...devices['iPhone 13']});await t.p.addInitScript(()=>{Object.defineProperty(navigator,'standalone',{get:()=>true})});await t.p.goto(srv.url);await t.p.waitForTimeout(500);
  check(await t.p.evaluate(()=>document.querySelector('#inst').hidden),'Als installierte App: kein Installations-Abschnitt mehr');await t.c.close();
  srv.st.ordner=W.ziel;t=await neu({userAgent:UA_WIN});await t.p.goto(srv.url);await t.p.waitForTimeout(600);g=await geraete(t.p);
  check(g[0].href==='downloads/Probe-Setup.exe'&&/herunterladen \(3,0 MB\)/.test(g[0].knopf)&&fs.existsSync(path.join(W.ziel,g[0].href)),'Mit gebautem Launcher: Download-Knopf für Windows mit Größenangabe',g[0]);await t.c.close();srv.st.ordner=A.ziel;

  console.log('\n3 · Spiel von der Website starten');
  t=await neu();await t.p.goto(srv.url);await t.p.waitForTimeout(500);await Promise.all([t.p.waitForURL('**/spiele/blechduell/index.html'),t.p.click('#held .big')]);await t.p.waitForTimeout(3500);
  check(await t.p.title()==='Blechduell'&&await t.p.evaluate(()=>!!document.querySelector('#gl')&&typeof window.bdHome==='function'&&typeof window.bdDesktop==='undefined'),'Das Spiel lädt unter spiele/blechduell/');
  check(await t.p.evaluate(()=>{const q=document.querySelector('#quitB');return getComputedStyle(q).display!=='none'&&q.textContent==='Zur Spieleübersicht'&&getComputedStyle(document.querySelector('#fsB')).display!=='none'}),'Einstellungen zeigen „Vollbild“ und „Zur Spieleübersicht“');
  check(await t.p.evaluate(()=>document.querySelector('link[rel=manifest]').href.endsWith('/spiele/blechduell/manifest.webmanifest')),'Das Spiel lässt sich auch einzeln als App installieren (eigene App-Angaben)');
  check(t.errs.length===0,'Keine JavaScript-Fehler im Spiel',t.errs);
  await t.p.evaluate(()=>localStorage.setItem('bd-test-save','stand-1'));
  await Promise.all([t.p.waitForURL(u=>u.pathname==='/index.html'),t.p.evaluate(()=>document.querySelector('#quitB').click())]);await t.p.waitForTimeout(500);
  check(!!(await karte(t.p)),'„Zur Spieleübersicht“ führt zurück zur Launcher-Seite');
  const ohneVB=await neu({...devices['iPhone 13 landscape']});await ohneVB.p.addInitScript(()=>{delete Element.prototype.requestFullscreen});await ohneVB.p.goto(srv.url+'spiele/blechduell/index.html');await ohneVB.p.waitForTimeout(3000);
  check(await ohneVB.p.evaluate(()=>getComputedStyle(document.querySelector('#fsB')).display==='none'&&getComputedStyle(document.querySelector('#quitB')).display!=='none'&&getComputedStyle(document.querySelector('#dispRow')).display!=='none'),'Gerät ohne Vollbild-Funktion (iPhone): nur „Zur Spieleübersicht“ wird gezeigt');await ohneVB.c.close();

  console.log('\n4 · Offline');
  const aktiv=await warte(()=>t.p.evaluate(async()=>{const r=await navigator.serviceWorker.ready;return!!r.active&&!!navigator.serviceWorker.controller}));
  check(!!aktiv,'Offline-Speicher ist eingerichtet und steuert die Seite');
  check(await warte(()=>t.p.evaluate(async M=>{const k=await caches.keys();if(k.length!==1||k[0]!=='launcher-'+M)return false;const c=await caches.open(k[0]);return(await c.keys()).length>=12},A.marke)),'Launcher-Seite und Spiel liegen im Offline-Speicher');
  await t.c.setOffline(true);await t.p.goto(srv.url+'index.html');await t.p.waitForTimeout(600);k=await karte(t.p);
  check(k&&k.st.includes(V)&&k.bild>0,'Ohne Netz: Launcher-Seite erscheint mit Titelbild',k);
  await t.p.goto(srv.url);await t.p.waitForTimeout(400);check(!!(await karte(t.p)),'Ohne Netz: auch die Adresse ohne index.html funktioniert');
  await t.p.click('#held .big');await t.p.waitForTimeout(3500);
  check(await t.p.title()==='Blechduell'&&await t.p.evaluate(()=>!!document.querySelector('#gl')&&localStorage.getItem('bd-test-save')==='stand-1'),'Ohne Netz: Spiel startet, Spielstand ist da');await t.c.setOffline(false);

  console.log('\n5 · Neue Version auf der Website');
  srv.st.ordner=B.ziel;await t.p.goto(srv.url+'index.html');await t.p.waitForTimeout(700);k=await karte(t.p);
  check(k&&k.st.includes('9.9.9-test'),'Beim nächsten Öffnen zeigt die Seite sofort die neue Version',k&&k.st);
  await t.p.click('#held .big');await t.p.waitForTimeout(3500);
  check(await t.p.evaluate(()=>{const m=document.querySelector('meta[name=bd-test]');return m&&m.content})==='B','Das Spiel kommt in der neuen Fassung');
  check(await t.p.evaluate(()=>localStorage.getItem('bd-test-save'))==='stand-1','Spielstand hat das Update überstanden');
  check(await warte(()=>t.p.evaluate(async M=>{const k=await caches.keys();return k.length===1&&k[0]==='launcher-'+M},B.marke)),'Der Offline-Speicher wurde auf die neue Fassung umgestellt, der alte gelöscht');
  await t.c.setOffline(true);await t.p.goto(srv.url+'spiele/blechduell/index.html');await t.p.waitForTimeout(3000);
  check(await t.p.evaluate(()=>{const m=document.querySelector('meta[name=bd-test]');return m&&m.content})==='B','Ohne Netz startet danach die neue Fassung');await t.c.setOffline(false);
  // Server antwortet nicht mehr (hängt): nach kurzer Wartezeit gilt die gespeicherte Fassung
  srv.st.haengt=true;const t0=Date.now();await t.p.goto(srv.url+'index.html');await t.p.waitForTimeout(300);k=await karte(t.p);srv.st.haengt=false;
  check(k&&k.st.includes('9.9.9-test')&&Date.now()-t0<9000,'Hängt der Server, erscheint die Seite nach wenigen Sekunden aus dem Speicher',Date.now()-t0+' ms');
  await t.c.close();

  console.log('\n5b · Update im Launcher: Anzeige, Knopf, langsames Netz');
  const SPIEL=/blechduell\/index\.html$/,fass=p=>p.evaluate(()=>{const m=document.querySelector('meta[name=bd-test]');return m?m.content:''});
  srv.st.ordner=A.ziel;t=await neu();await t.p.goto(srv.url);await warte(()=>t.p.evaluate(async()=>{const r=await navigator.serviceWorker.ready;return!!r.active&&!!navigator.serviceWorker.controller}));await t.p.goto(srv.url+'index.html');
  const stand=()=>t.p.evaluate(()=>{const k=document.querySelector('#held .karte'),b=document.querySelector('#suchen'),kn=k.querySelector('.big');return{st:k.querySelector('.stand').textContent,knopf:kn.textContent,aus:kn.classList.contains('aus'),balken:!k.querySelector('.balken').hidden,breite:parseInt(k.querySelector('.balken i').style.width)||0,suchen:b?b.textContent:'',gesperrt:b?b.disabled:null,fuss:document.querySelector('#fuss').textContent}});
  const bis=(re,ms)=>warte(async()=>{const x=await stand();return re.test(x.st)&&x},ms);
  let s=await bis(/aktuell/,8000);
  check(s&&s.suchen==='Nach Updates suchen'&&s.gesperrt===false&&/Zuletzt geprüft/.test(s.fuss)&&!s.aus&&!s.balken&&s.st.includes(V),'Launcher-Seite zeigt „aktuell“ und den Knopf „Nach Updates suchen“',s);
  await t.p.click('#suchen');s=await bis(/aktuell/,8000);check(s&&!s.aus&&/Spielen/.test(s.knopf),'Suche ohne neue Fassung: bleibt „aktuell“, Spielen bleibt frei',s&&s.st);
  // Neue Fassung auf der Website, die Spieldatei kommt langsam (zweite Hälfte erst nach 7 Sekunden)
  srv.st.ordner=C.ziel;srv.st.langsam={re:SPIEL,ms:7000};await t.p.click('#suchen');s=await bis(/Aktualisiere auf Version 9\.9\.10-test/,8000);
  check(s&&s.aus&&s.balken&&/%/.test(s.knopf)&&s.gesperrt===true,'Knopfdruck bei neuer Fassung: „Aktualisiere auf Version …“ mit Balken, „Spielen“ ist solange gesperrt',s);
  await t.p.waitForTimeout(2500);{const x=await stand();check(x.aus&&x.breite>5&&x.breite<100,'Der Fortschritt wird während des Ladens angezeigt',x.breite+' %')}
  s=await bis(/gerade aktualisiert/,25000);
  check(s&&!s.aus&&!s.balken&&/Spielen/.test(s.knopf)&&s.st.includes('9.9.10-test')&&s.gesperrt===false,'Danach: „gerade aktualisiert“, „Spielen“ ist wieder frei',s);
  srv.st.langsam=null;await Promise.all([t.p.waitForURL('**/spiele/blechduell/index.html'),t.p.click('#held .big')]);await t.p.waitForTimeout(2500);
  check(await fass(t.p)==='C','„Spielen“ startet danach die neue Fassung');
  // Ohne Umweg über die Launcher-Seite: neue Fassung da, Netz langsam – früher kam hier nach 4 Sekunden die alte Fassung
  srv.st.ordner=D.ziel;srv.st.langsam={re:SPIEL,ms:6000};let t1=Date.now();await t.p.goto(srv.url+'spiele/blechduell/index.html');let dauer=Date.now()-t1;await t.p.waitForTimeout(1500);
  check(await fass(t.p)==='D'&&dauer<19000,'Langsames Netz (Spieldatei braucht 6 Sekunden): das Spiel startet trotzdem in der neuen Fassung',dauer+' ms');
  // „Jetzt aktualisieren“ im Spiel fordert die Datei ausdrücklich frisch an: darauf wird gewartet, auch wenn es dauert
  await warte(()=>t.p.evaluate(async M=>{const k=await caches.keys();return k.length===1&&k[0]==='launcher-'+M},D.marke),30000);
  srv.st.ordner=B.ziel;{const r=await t.p.evaluate(async()=>{const t=Date.now(),r=await fetch(location.href,{cache:'reload'}),x=await r.text();return{neu:x.includes('name="bd-test" content="B"'),ms:Date.now()-t}});
    check(r.neu&&r.ms>=5000,'Der Update-Knopf im Spiel bekommt bei langsamem Netz die neue Fassung (wartet, statt die alte zu nehmen)',r)}
  srv.st.langsam=null;
  // Hängt der Server ganz, gilt weiterhin nach wenigen Sekunden die gespeicherte Fassung. Die Zeit besteht aus 4 s Warten (sw.js) plus dem Laden des
  // Spiels im Test-Browser (ohne Grafikkarte gemessen 4–6 s, schwankt stark) – deshalb 12 s als Grenze; der nächste Ausweg im sw.js käme erst nach 20 s.
  srv.st.haengt=true;t1=Date.now();await t.p.goto(srv.url+'spiele/blechduell/index.html');dauer=Date.now()-t1;srv.st.haengt=false;await t.p.waitForTimeout(1500);
  check(!!(await fass(t.p))&&dauer<12000,'Hängt der Server, startet das Spiel nach wenigen Sekunden aus dem Speicher',dauer+' ms');
  // Die App kommt aus dem Hintergrund zurück (auf dem Handy bleibt sie oft tagelang offen): Sie sieht von selbst nach
  await t.p.waitForTimeout(31000);await t.p.goto(srv.url+'index.html');s=await bis(/aktuell/,30000);const vor=s&&s.st;
  srv.st.ordner=A.ziel;await t.p.evaluate(()=>{const d0=Date.now(),p0=performance.now();Date.now=()=>d0+120000+(performance.now()-p0);document.dispatchEvent(new Event('visibilitychange'))});
  s=await bis(/gerade aktualisiert/,25000);check(s&&s.st.includes(V)&&!s.aus,'Kommt die App aus dem Hintergrund zurück, sucht und lädt sie das Update von selbst',{vor,nach:s&&s.st});
  await t.c.setOffline(true);await t.p.click('#suchen');s=await bis(/keine Verbindung/,20000);check(s&&!s.aus&&/Spielen/.test(s.knopf),'Suche ohne Netz: klare Meldung, „Spielen“ bleibt frei',s&&s.st);await t.c.setOffline(false);
  check(t.errs.length===0,'Keine Fehler bei alledem',t.errs);await t.c.close();

  console.log('\n6 · Umstieg von der alten Fassung unter der bisherigen Adresse');
  // Spielstand, wie ihn Blechduell 0.9.0-beta (früherer Upload „Index.html“) tatsächlich gespeichert hat
  const ALT={'blechduell-prog':'{"pid":"n8njwm2yic","v":1,"xp":0,"coins":50160,"own":{"s":[0],"h":[0],"w":[0],"t":[0],"k":[0],"d":[0]},"st":{},"ach":{},"day":"2026-12-03","streak":1,"mig":1,"c24":0,"wo":{"blaster":{"sight":[0],"barrel":[0],"mag":[0],"grip":[0]}},"arm":{"v":[0],"h":[0]},"gid":[],"bp":{"s":"2026-12","own":false,"tok":0,"cf":[],"cp":[]},"bpq":{"d":"2026-12-03","ids":[3,4,2],"b":{"kills":0,"wins":0,"dmg":0,"matches":0,"rounds":0},"done":[]},"rrSea":1,"offPop":"2026-12-03","ut":1796323772448}',
    'blechduell-opt':'{"wpn":"blaster","wat":{},"vest":0,"helm":0,"pkon":1,"chs":"cross","chc":"#ffffff","chz":2,"chg":2,"cho":1,"adsm":"hold","wsk":0,"trl":0,"kfx":0,"dnc":0,"gmode":"shop","gm":"train","kl":20,"team":0,"ts":3,"dmb":3,"map":-1,"rt":0,"hp":100,"evt":1,"mode":"solo","bots":1,"diff":"normal","win":5,"nick":"","skin":0,"hat":0,"gfx":"hoch","sens":2,"assist":0,"gtab":"skin","music":1,"mvol":70,"svol":90,"rk":0,"optV":2,"lang":"de","admA":{}}'};
  srv.st.ordner=A.ziel;t=await neu({...devices['iPhone 13 landscape'],serviceWorkers:'block'});await t.p.goto(srv.url+'LIZENZEN.txt');await t.p.evaluate(o=>{for(const k in o)localStorage.setItem(k,o[k])},ALT);
  await t.p.goto(srv.url+'Index.html');const da=await warte(()=>t.p.evaluate(()=>!!document.querySelector('#held .karte')),8000);
  check(da&&new URL(t.p.url()).pathname==='/','Die alte Adresse öffnet jetzt die Launcher-Seite');
  await t.p.evaluate(()=>document.querySelector('#held .big').click());await t.p.waitForTimeout(3500);await t.p.evaluate(()=>document.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',code:'Enter',bubbles:true})));await t.p.waitForTimeout(2500);
  const neuS=await t.p.evaluate(()=>{let p={};try{p=JSON.parse(localStorage.getItem('blechduell-prog'))}catch(e){}return{coins:p.coins,pid:p.pid,streak:p.streak,bak:!!localStorage.getItem('blechduell-prog-bak'),pfad:location.pathname}});
  check(neuS.pfad==='/spiele/blechduell/index.html'&&neuS.coins===50160&&neuS.pid==='n8njwm2yic'&&neuS.streak===1,'Die neue Fassung übernimmt den alten Spielstand (Coins, Kennung, Serie)',neuS);
  check(t.errs.length===0,'Keine Fehler beim Start mit dem alten Spielstand',t.errs);
  await t.c.close();

  await b.close();await srv.stop();fs.rmSync(T,{recursive:true,force:true});done()})().catch(e=>{console.error(e);process.exit(1)});
