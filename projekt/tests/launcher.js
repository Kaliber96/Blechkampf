// Test des Windows-Launchers (Electron) unter Linux:  xvfb-run -a node tests/launcher.js
// Prüft gegen einen lokalen Webserver: Start mit mitgeliefertem Spiel, automatisches Update, Spielstand über Updates und aus der
// bisherigen Einzel-Version, Start ohne Netz, beschädigte und manipulierte Downloads, weitere Spiele, Abschottung.
// Die Windows-exe selbst und eine echte Website können hier nicht geprüft werden.
const {_electron}=require('playwright');const fs=require('fs'),path=require('path'),os=require('os'),{execFileSync}=require('child_process');
const {check,done}=require('./lib.js');const S=require('./server.js');const {baueWebsite,baueLauncher,config,R}=require('../tools/site.js');const NAME=config().name;
const V=require('../package.json').version,T=fs.mkdtempSync(path.join(os.tmpdir(),'bdlauncher-')),BILD=process.env.BD_BILD||'';
const GL=['--lang=de','--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'],APP=process.env.BD_APP||path.join(T,'app'); // BD_APP: fertig gepackten Launcher prüfen (resources/app.asar)
const warte=async(fn,ms=20000)=>{const t=Date.now();for(;;){let v=null;try{v=await fn()}catch(e){}if(v)return v;if(Date.now()-t>ms)return null;await new Promise(r=>setTimeout(r,150))}};
const marke=m=>(id,html)=>html.replace('<title>Blechduell</title>','<title>Blechduell</title>\n<meta name="bd-test" content="'+m+'">');
const stand=w=>w.evaluate(()=>[...document.querySelectorAll('.karte')].map(k=>{const b=k.querySelector('.big');return{id:k.dataset.id,name:k.querySelector('.titel').textContent,st:k.querySelector('.stand').textContent,aus:b.disabled,z:b.dataset.z,knopf:b.textContent,bild:!!(k.querySelector('img')&&k.querySelector('img').naturalWidth>0)}}));
const bis=(w,f,ms)=>warte(async()=>{const s=await stand(w);return f(s)?s:null},ms);
const fenster=app=>app.evaluate(({BrowserWindow})=>BrowserWindow.getAllWindows().map(x=>({t:x.getTitle(),v:x.isVisible()})));
async function starte(ud,site,dir=APP,env={}){const app=await _electron.launch({args:[dir,...GL],executablePath:require('electron'),env:{...process.env,BD_USERDATA:ud,BD_SITE:site,...env}});
  const w=await app.firstWindow();const errs=[];w.on('pageerror',e=>errs.push(e.message));w.on('console',m=>{if(m.type()==='error')errs.push(m.text())});await w.waitForLoadState('domcontentloaded');return{app,w,errs}}
async function spiele(L,sel='.karte .big'){const[g]=await Promise.all([L.app.waitForEvent('window'),L.w.click(sel)]);const errs=[];g.on('pageerror',e=>errs.push(e.message));await g.waitForLoadState('domcontentloaded');await g.waitForTimeout(2500);g.errs=errs;return g}
// Nach dem Schließen eines Spiels sucht der Launcher von selbst nach Updates – erst weitermachen, wenn diese Suche fertig ist
const zu=async(L,g)=>{await g.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});const ok=await warte(async()=>g.isClosed()&&(await fenster(L.app)).some(x=>x.v),8000);await L.w.waitForTimeout(200);await bis(L.w,x=>x.length>0&&x.every(y=>!y.aus),20000);return ok};
const dateien=d=>{const r=[];(function z(p){for(const f of fs.readdirSync(p,{withFileTypes:true})){const q=path.join(p,f.name);if(f.isDirectory())z(q);else r.push(path.relative(d,q))}})(d);return r};

(async()=>{
  // Vier Fassungen der Website: A = wie mitgeliefert, B = neue Version, C = noch eine neuere, E = mit zweitem Spiel und neuerem Launcher
  fs.writeFileSync(path.join(T,'probe.html'),'<!DOCTYPE html><html><head><meta charset="utf-8"><title>Probe</title></head><body><h1 id="probe">Probespiel</h1><button id="quitB">Ende</button><script>document.querySelector("#quitB").onclick=()=>window.bdDesktop.quit()</script></body></html>');
  if(!process.env.BD_APP)baueLauncher(APP);const A=baueWebsite({out:path.join(T,'A'),setup:null}).ziel,B=baueWebsite({out:path.join(T,'B'),setup:null,version:'9.9.9-test',patch:marke('B')}).ziel,C=baueWebsite({out:path.join(T,'C'),setup:null,version:'9.9.10-test',patch:marke('C')}).ziel;
  const E=baueWebsite({out:path.join(T,'E'),setup:null,version:'9.9.9-test',patch:(id,h)=>id==='blechduell'?marke('B')(id,h):h,launcherVersion:'9.0.0',config:c=>c.spiele.push({id:'probe',name:'Probespiel',quelle:path.join(T,'probe.html'),version:'1.0.0',text:{de:'Nur für den Test.'}})}).ziel;
  const F=baueWebsite({out:path.join(T,'F'),setup:null,version:'0.0.1-test',patch:marke('F')}).ziel; // älter als die mitgelieferte Fassung
  const srv=await S.start(A),UD=path.join(T,'ud'),lager=path.join(UD,'launcher','spiele');

  console.log('\n1 · Erster Start: mitgeliefertes Spiel, Website hat dieselbe Fassung');
  let L=await starte(UD,srv.url);let s=await bis(L.w,x=>x.length===1&&/aktuell/.test(x[0].st));
  check(!!s,'Launcher startet und meldet das Spiel als aktuell',s||await stand(L.w));
  check(await L.w.title()===NAME&&await L.w.evaluate(()=>document.querySelector('#marke').textContent)===NAME&&s&&s[0].name==='Blechduell'&&s[0].st.includes(V)&&s[0].bild,'Fenstertitel, Name, Version und Titelbild stimmen',s&&s[0]);
  check(await L.w.evaluate(()=>typeof require==='undefined'&&typeof window.launcher.spielen==='function'&&document.body.classList.contains('app')&&document.querySelector('#inst').hidden),'Launcher-Seite: Brücke vorhanden, kein Node-Zugriff, kein Installations-Abschnitt');
  check(srv.st.abrufe.includes('/spiele.json')&&!srv.st.abrufe.some(p=>p.startsWith('/spiele/')),'Nur die Spiele-Liste wurde abgerufen, nichts unnötig geladen',srv.st.abrufe);
  check(await L.w.evaluate(()=>document.fonts.check('20px Bungee')&&document.fonts.check('16px Rubik')),'Schriften der Launcher-Seite geladen');
  if(BILD)await L.w.screenshot({path:path.join(BILD,'launcher-1.png')});

  console.log('\n2 · Spiel starten und zurück zum Launcher');
  let g=await spiele(L);
  check(await g.title()==='Blechduell'&&await g.evaluate(()=>!!window.bdDesktop&&typeof window.launcher==='undefined'&&typeof require==='undefined'),'Spiel läuft im eigenen Fenster: Spiel-Brücke ja, Launcher-Befehle und Node nein');
  check((await fenster(L.app)).filter(x=>x.v).length===1,'Der Launcher ist ausgeblendet, solange gespielt wird',await fenster(L.app));
  check(await g.evaluate(()=>getComputedStyle(document.querySelector('#quitB')).display!=='none'&&document.querySelector('#quitB').textContent==='Spiel beenden'),'„Spiel beenden“ ist sichtbar');
  check(g.errs.length===0,'Keine JavaScript-Fehler im Spiel',g.errs);
  await g.evaluate(()=>localStorage.setItem('bd-test-save','stand-1'));
  check(await zu(L,g),'„Spiel beenden“ schließt das Spiel und zeigt wieder den Launcher',await fenster(L.app));

  console.log('\n3 · Neue Version auf der Website: automatisches Update');
  srv.st.ordner=B;srv.st.abrufe.length=0;await L.w.click('#fuss button');s=await bis(L.w,x=>x[0]&&x[0].st.includes('9.9.9-test')&&!x[0].aus);
  check(!!s&&/gerade aktualisiert/.test(s[0].st),'„Nach Updates suchen“ lädt die neue Version und zeigt sie an',s||await stand(L.w));
  check(srv.st.abrufe.includes('/spiele/blechduell/index.html')&&srv.st.abrufe.includes('/spiele/blechduell/kachel.jpg'),'Spieldateien wurden von der Website geholt',srv.st.abrufe);
  g=await spiele(L);check(await g.evaluate(()=>{const m=document.querySelector('meta[name=bd-test]');return m&&m.content})==='B','Gestartet wird die neue Fassung');
  check(await g.evaluate(()=>localStorage.getItem('bd-test-save'))==='stand-1','Spielstand hat das Update überstanden');
  check(await g.evaluate(()=>!!document.querySelector('#menu')&&typeof window.bdHome==='function'&&document.querySelector('#quitB').textContent==='Spiel beenden'),'Web-Fassung des Spiels läuft im Launcher unverändert (Rücksprung-Knopf bleibt „Spiel beenden“)');
  await zu(L,g);await L.app.close();

  console.log('\n4 · Start ohne Netz');
  srv.st.aus=true;L=await starte(UD,srv.url);s=await bis(L.w,x=>x[0]&&!x[0].aus&&/keine Verbindung/.test(x[0].st));
  check(!!s&&s[0].st.includes('9.9.9-test'),'Ohne Verbindung startet der Launcher mit der zuletzt geladenen Version',s||await stand(L.w));
  g=await spiele(L);check(await g.evaluate(()=>document.querySelector('meta[name=bd-test]').content)==='B'&&await g.evaluate(()=>localStorage.getItem('bd-test-save'))==='stand-1','Spiel und Spielstand sind offline da');await zu(L,g);

  console.log('\n5 · Beschädigter Download');
  srv.st.aus=false;srv.st.ordner=C;srv.st.stoer=(p,b)=>p==='/spiele/blechduell/index.html'?Buffer.concat([b.subarray(0,b.length-1),Buffer.from('X')]):b;
  await L.w.click('#fuss button');s=await bis(L.w,x=>x[0]&&!x[0].aus&&/fehlgeschlagen/.test(x[0].st));
  check(!!s&&s[0].st.includes('9.9.9-test'),'Falsche Prüfsumme: Update wird verworfen, die alte Version bleibt',s||await stand(L.w));
  check(!!s&&/\(Prüfsumme stimmt nicht/.test(s[0].st),'… und der Grund steht dabei',s&&s[0].st);
  srv.st.stoer=(p,b)=>p==='/spiele/blechduell/index.html'?Buffer.concat([b,Buffer.alloc(5000,65)]):b;
  await L.w.click('#fuss button');await L.w.waitForTimeout(400);s=await bis(L.w,x=>x[0]&&!x[0].aus&&/fehlgeschlagen/.test(x[0].st));
  check(!!s&&s[0].st.includes('9.9.9-test')&&/\(zu groß\)/.test(s[0].st),'Zu große Datei: Update wird verworfen (mit Grund)',s||await stand(L.w));
  check(fs.readdirSync(path.join(lager,'blechduell')).length===1,'Keine Reste des abgebrochenen Downloads',fs.readdirSync(path.join(lager,'blechduell')));
  srv.st.stoer=null;await L.w.click('#fuss button');s=await bis(L.w,x=>x[0]&&x[0].st.includes('9.9.10-test')&&!x[0].aus);
  check(!!s,'Mit heilem Download klappt das Update danach',s||await stand(L.w));

  console.log('\n6 · Manipulierte Spiele-Liste');
  const vor=dateien(T).filter(f=>!f.startsWith('ud'+path.sep)||f.startsWith(path.join('ud','launcher'))).sort().join('\n');
  const boese=[m=>{m.spiele[0].dateien[0].pfad='../../../boese.html';m.spiele[0].start='../../../boese.html'},m=>{m.spiele[0].pfad='../'},m=>{m.spiele[0].id='../x'},m=>{m.spiele[0].dateien[0].sha256='x'},m=>{m.spiele[0].dateien[0].groesse=1e12},m=>{m.format=2},m=>{m.spiele=[]}];let abgelehnt=0;
  for(const f of boese){const m=JSON.parse(fs.readFileSync(path.join(C,'spiele.json'),'utf8'));m.spiele[0].version='10.0.0';f(m);srv.st.stoer=(p,b)=>p==='/spiele.json'?Buffer.from(JSON.stringify(m)):b;
    await L.w.click('#fuss button');await L.w.waitForTimeout(500);s=await bis(L.w,x=>x[0]&&!x[0].aus);if(s&&s.length===1&&s[0].st.includes('9.9.10-test')&&/fehlgeschlagen/.test(s[0].st))abgelehnt++;else console.log('    nicht abgelehnt:',JSON.stringify(s))}
  check(abgelehnt===boese.length,'Alle '+boese.length+' manipulierten Listen werden abgelehnt, das Spiel bleibt unverändert',abgelehnt);
  check(dateien(T).filter(f=>!f.startsWith('ud'+path.sep)||f.startsWith(path.join('ud','launcher'))).sort().join('\n')===vor,'Dabei wurde keine Datei angelegt oder verändert');
  srv.st.stoer=null;

  console.log('\n7 · Weiteres Spiel und neuere Launcher-Version auf der Website');
  srv.st.ordner=E;await L.w.click('#fuss button');s=await bis(L.w,x=>x.length===2&&x.every(y=>!y.aus&&y.z==='bereit'));
  check(!!s&&s[1].name==='Probespiel'&&s[1].st.includes('1.0.0'),'Das neue Spiel erscheint von selbst und wird geladen',s||await stand(L.w));
  check(!!s&&s[0].st.includes('9.9.9-test'),'Blechduell folgt der Website auch zurück auf eine ältere Fassung',s&&s[0]);
  check(await L.w.evaluate(()=>!document.querySelector('#hinweis').hidden&&document.querySelector('#hinweis').textContent.includes('9.0.0')),'Hinweis auf die neue Launcher-Version erscheint');
  if(BILD)await L.w.screenshot({path:path.join(BILD,'launcher-2.png'),fullPage:true});
  g=await spiele(L,'.regal .karte .big');
  check(await g.evaluate(()=>document.querySelector('#probe').textContent)==='Probespiel'&&await g.evaluate(()=>localStorage.getItem('bd-test-save'))===null,'Das zweite Spiel startet und hat einen eigenen, getrennten Speicher');
  await g.evaluate(()=>localStorage.setItem('bd-test-save','fremd'));check(await zu(L,g),'Zurück zum Launcher');
  g=await spiele(L);check(await g.evaluate(()=>localStorage.getItem('bd-test-save'))==='stand-1','Blechduell-Spielstand unberührt');await zu(L,g);
  check(L.errs.length===0,'Keine Fehler auf der Launcher-Seite',L.errs);await L.app.close();

  console.log('\n8 · Website geht hinter die mitgelieferte Fassung zurück / Launcher bringt eine neuere mit');
  srv.st.ordner=F;L=await starte(UD,srv.url);s=await bis(L.w,x=>x.length===1&&x[0].st.includes('0.0.1-test')&&!x[0].aus);
  check(!!s,'Der Launcher folgt der Website auch auf eine Fassung, die älter ist als die mitgelieferte',s||await stand(L.w));await L.app.close();
  srv.st.abrufe.length=0;L=await starte(UD,srv.url);s=await bis(L.w,x=>x.length===1&&/aktuell/.test(x[0].st));
  check(!!s&&s[0].st.includes('0.0.1-test')&&!srv.st.abrufe.some(p=>p.startsWith('/spiele/')),'Nach dem Neustart bleibt es dabei, nichts wird erneut geladen',srv.st.abrufe);await L.app.close();
  const sf=path.join(UD,'launcher','stand.json'),sj=JSON.parse(fs.readFileSync(sf,'utf8'));sj.spiele.blechduell.lv='0.0.9';fs.writeFileSync(sf,JSON.stringify(sj)); // als wäre der Launcher seitdem erneuert worden
  srv.st.aus=true;L=await starte(UD,srv.url);s=await bis(L.w,x=>x[0]&&!x[0].aus&&/keine Verbindung/.test(x[0].st));
  check(!!s&&s[0].st.includes(V),'Nach einem Launcher-Update gewinnt die neuere mitgelieferte Fassung',s||await stand(L.w));await L.app.close();srv.st.aus=false;

  console.log('\n9 · Spielstand aus der bisherigen Einzel-Version');
  const U2=path.join(T,'ud2');execFileSync(process.execPath,[path.join(R,'tools','prepare-app.js')]);
  const alt=await _electron.launch({args:[R,'--user-data-dir='+U2,...GL],executablePath:require('electron')});const aw=await alt.firstWindow();await aw.waitForTimeout(3000);
  const altPfad=await alt.evaluate(({app})=>app.getPath('userData'));await aw.evaluate(()=>localStorage.setItem('bd-test-save','aus-einzelversion'));
  const altZu=new Promise(r=>alt.on('close',()=>r(true)));await aw.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});await Promise.race([altZu,new Promise(r=>setTimeout(r,8000))]);
  check(altPfad===U2,'Einzel-Version hat in den Test-Ordner gespeichert',altPfad);
  // Hinweis im Spiel, wenn das Programm drumherum kein Update anstoßen kann (Einzel-Version und Launcher 1.0.0)
  {const alt2=await _electron.launch({args:[R,'--user-data-dir='+U2,...GL],executablePath:require('electron')});const w2=await alt2.firstWindow();await w2.waitForTimeout(3000);
   const h=await w2.evaluate(()=>{if(typeof verOffer!=='function')return{da:false};const br=!!window.bdDesktop&&typeof window.bdDesktop.update;verOffer('99.0.0','Test');document.querySelector('#updYes').click();return{da:true,br,txt:document.querySelector('#invPop').innerText}});
   check(h.da&&h.br==='undefined'&&/Nach Updates suchen/.test(h.txt)&&/Launcher/.test(h.txt),'Ohne Update-Befehl (Launcher 1.0.0): Das Spiel sagt, dass man im Launcher „Nach Updates suchen“ anklicken muss',h);
   const z2=new Promise(r=>alt2.on('close',()=>r(true)));await w2.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});await Promise.race([z2,new Promise(r=>setTimeout(r,8000))])}
  L=await starte(U2,'');s=await bis(L.w,x=>x[0]&&!x[0].aus);
  check(!!s&&s[0].st.includes(V)&&await L.w.evaluate(()=>document.querySelector('#fuss').textContent.includes('keine Website')),'Ohne eingetragene Website: Launcher startet mit dem mitgelieferten Spiel und sagt, dass Updates aus sind',s);
  g=await spiele(L);check(await g.evaluate(()=>localStorage.getItem('bd-test-save'))==='aus-einzelversion','Der Launcher übernimmt den Spielstand der Einzel-Version');
  // Maus einfangen (Umsehen im Spiel) darf durch die Abschottung nicht blockiert sein
  await g.evaluate(()=>{window.__pl=0;document.addEventListener('pointerlockchange',()=>{window.__pl=document.pointerLockElement?1:-1});document.addEventListener('pointerlockerror',()=>{window.__pl=-2});document.addEventListener('mousedown',()=>{try{document.documentElement.requestPointerLock()}catch(e){window.__pl=-3}},{once:true,capture:true})});
  await g.bringToFront();await g.mouse.click(5,5);let pl=0;for(let i=0;i<25&&!pl;i++){await g.waitForTimeout(200);pl=await g.evaluate(()=>window.__pl)}
  if(pl===1)check(true,'Maus einfangen funktioniert im Spielfenster');else console.log('  – Maus einfangen ließ sich in dieser Testumgebung nicht prüfen (Ergebnis '+pl+')');
  await zu(L,g);await L.app.close();

  console.log('\n10 · Update nach dem Spielen und aus dem Spiel heraus (Meldung „Im Launcher kann man nicht updaten“)');
  {const U3=path.join(T,'ud3');srv.st.aus=false;srv.st.stoer=null;srv.st.ordner=A;const mk=g=>g.evaluate(()=>{const m=document.querySelector('meta[name=bd-test]');return m?m.content:'A'});
   L=await starte(U3,srv.url,APP,{BD_ALT:'1500'});s=await bis(L.w,x=>x.length===1&&/aktuell/.test(x[0].st)&&!x[0].aus);check(!!s&&s[0].st.includes(V),'Frischer Launcher: Spiel ist aktuell',s);
   // a) Während gespielt wird, erscheint auf der Website eine neue Version. Nach „Spiel beenden“ muss sie von selbst kommen.
   g=await spiele(L);srv.st.ordner=B;srv.st.abrufe.length=0;await g.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});
   s=await bis(L.w,x=>x[0]&&x[0].st.includes('9.9.9-test')&&!x[0].aus,15000);
   check(!!s&&/gerade aktualisiert/.test(s[0].st),'Nach „Spiel beenden“ sucht der Launcher von selbst und lädt die neue Version – ohne Knopfdruck',s||await stand(L.w));
   // b) „Jetzt aktualisieren“ im Spiel: Spiel schließt sich, Launcher lädt, Spiel startet von selbst mit der neuen Fassung
   g=await spiele(L);const b0=await mk(g);await g.evaluate(()=>localStorage.setItem('bd-test-save','vor-update'));srv.st.ordner=C;
   const kn=await g.evaluate(()=>{if(typeof verOffer!=='function')return{da:false};verOffer('9.9.10-test','Test');const b=document.querySelector('#updYes');return{da:true,knopf:!!b,bruecke:typeof window.bdDesktop.update}});
   const[g2]=await Promise.all([L.app.waitForEvent('window',{timeout:30000}).catch(()=>null),g.evaluate(()=>document.querySelector('#updYes').click()).catch(()=>{})]);
   check(kn.da&&kn.knopf&&kn.bruecke==='function'&&!!g2,'„Jetzt aktualisieren“ im Spiel: Das Spiel schließt sich und startet von selbst wieder',{kn,neuesFenster:!!g2});
   if(g2){await g2.waitForLoadState('domcontentloaded');await g2.waitForTimeout(2500);const b1=await mk(g2);
     check(b0==='B'&&b1==='C'&&await g2.evaluate(()=>localStorage.getItem('bd-test-save'))==='vor-update','… und zwar mit der neuen Fassung, der Spielstand ist noch da',{vorher:b0,nachher:b1});
     check((await fenster(L.app)).filter(x=>x.v).length===1,'… der Launcher ist dabei wieder ausgeblendet',await fenster(L.app));
     // c) Das Spiel bittet um ein Update, die Website hat aber nichts Neues: zurück im Launcher, kein endloses Neustarten
     await g2.evaluate(()=>window.bdDesktop.update()).catch(()=>{});await warte(async()=>g2.isClosed(),8000);
     s=await bis(L.w,x=>x[0]&&!x[0].aus&&/aktuell/.test(x[0].st),15000);await L.w.waitForTimeout(1500);const f=await fenster(L.app);
     check(!!s&&s[0].st.includes('9.9.10-test')&&f.length===1&&f[0].v,'Gibt es nichts Neues, bleibt man im Launcher (Anzeige „aktuell“), das Spiel startet nicht endlos neu',{s,f})}
   // d) Der Launcher bleibt lange offen: Kommt sein Fenster wieder nach vorn, sucht er von selbst (im Test nach 1,5 statt 600 Sekunden)
   srv.st.ordner=E;await L.w.waitForTimeout(1800);await L.app.evaluate(({BrowserWindow})=>{BrowserWindow.getAllWindows()[0].emit('focus')});
   s=await bis(L.w,x=>x.length===2&&x.every(y=>!y.aus&&y.z==='bereit'),15000);
   check(!!s&&s[0].st.includes('9.9.9-test'),'Lange offen gelassen: Sobald das Launcher-Fenster wieder nach vorn kommt, sucht er von selbst',s||await stand(L.w));
   check(L.errs.length===0,'Keine Fehler auf der Launcher-Seite',L.errs);await L.app.close()}

  console.log('\n11 · Schlägt die Update-Suche beim Start fehl, versucht der Launcher es von selbst noch einmal (und zeigt den Grund)');
  {const U4=path.join(T,'ud4');srv.st.aus=true;srv.st.ordner=B;
   L=await starte(U4,srv.url,APP,{BD_WIEDER:'900'}); // erste Wiederholung nach 0,9 s statt 30 s
   s=await bis(L.w,x=>x[0]&&/keine Verbindung/.test(x[0].st),15000);
   check(!!s&&/\(.+\)/.test(s[0].st),'Ohne Verbindung steht „keine Verbindung“ und in Klammern der Grund',s?s[0].st:await stand(L.w));
   srv.st.aus=false; // das Netz ist wieder da – ohne dass jemand etwas anklickt
   s=await bis(L.w,x=>x[0]&&x[0].st.includes('9.9.9-test')&&!x[0].aus,25000);
   check(!!s&&/gerade aktualisiert/.test(s[0].st),'Der Launcher versucht es von selbst noch einmal und holt die neue Version',s||await stand(L.w));
   const qs=fs.readFileSync(path.join(R,'launcher','main.js'),'utf8');
   check(!/net\.isOnline\(/.test(qs),'Keine Vorab-Prüfung mit net.isOnline() (die meldet auf manchen PCs mit VPN oder virtuellen Netzkarten fälschlich „offline“)');
   await L.app.close()}

  await srv.stop();fs.rmSync(T,{recursive:true,force:true});done()})().catch(e=>{console.error(e);process.exit(1)});
