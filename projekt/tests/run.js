// Automatische Tests:  node tests/run.js
// Läuft ohne Grafikkarte (Software-Rendering, wenige FPS) – prüft Logik und Abstürze, NICHT Framerate oder Spielgefühl.
const L=require('./lib.js');const{check}=L;
const GOOD=JSON.stringify({pid:'testspieler',v:1,xp:5000,coins:777,own:{s:[0],h:[0]},st:{},ach:{},day:'',streak:0,mig:1});
(async()=>{
  console.log('1) Start, Menü und alle Spielarten');
  {const t=await L.open();await L.toMenu(t);check(await t.ov()==='menu','Menü erreichbar, Popups schließbar',await t.ov());
   for(const gm of['rounds','dm','tdm','gg','bz','zm','rak','train']){const ok=await L.start(t,gm);
     const a=await t.p.evaluate(()=>{const q=__T.G().players.find(q=>q.local);return{x:q.x,y:q.y,ammo:q.ammo,gm:__T.G().gm}});
     await t.p.keyboard.down('KeyW');await t.p.keyboard.down('KeyF');await t.p.waitForTimeout(2500);await t.p.keyboard.up('KeyW');await t.p.keyboard.up('KeyF');
     const b=await t.p.evaluate(()=>{const q=__T.G().players.find(q=>q.local);return{x:q.x,y:q.y,ammo:q.ammo}});
     check(ok&&(Math.hypot(b.x-a.x,b.y-a.y)>1||b.ammo!==a.ammo),`Spielart ${gm}: startet, Eingaben wirken`,{gm:a.gm,weg:Math.round(Math.hypot(b.x-a.x,b.y-a.y)),munition:a.ammo+'→'+b.ammo});
     await t.p.keyboard.press('Escape');await t.p.waitForTimeout(500);const pz=(await t.ov()).includes('pause');
     await t.p.evaluate(()=>document.querySelector('#quit').click());await t.p.waitForTimeout(900);
     check(pz&&(await t.ov()).includes('menu'),`Spielart ${gm}: Pause und zurück ins Menü`,await t.ov())}
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}

  console.log('2) Spielstand');
  {const t=await L.open({ls:{'blechduell-prog':GOOD}});
   let r=await t.p.evaluate(()=>({coins:__T.PROG.coins,lost:__T.progLost,bak:localStorage.getItem('blechduell-prog-bak')}));
   check(r.coins===777&&r.lost===0&&!!r.bak,'Gültiger Spielstand wird geladen, Sicherung wird angelegt',{coins:r.coins});
   // Erst abwarten, bis das Spiel nach dem Start nichts mehr speichert (Angebots-Merker nach 4,5 s). Zwischen Schreiben und Neuladen
   // eine kurze Pause: Chromium übergibt localStorage-Änderungen verzögert, direkt vor einem Neuladen können sie sonst verloren gehen.
   await t.p.waitForTimeout(3500);await t.p.evaluate(()=>localStorage.setItem('blechduell-prog','{"xp":12,"coi'));await t.p.waitForTimeout(500);await t.p.reload();await t.p.waitForTimeout(2500);
   r=await t.p.evaluate(()=>({coins:__T.PROG.coins,lost:__T.progLost,def:localStorage.getItem('blechduell-prog-defekt'),main:localStorage.getItem('blechduell-prog')}));
   check(r.coins===777&&r.lost===1&&r.def==='{"xp":12,"coi'&&JSON.parse(r.main).coins===777,'Beschädigter Spielstand → Sicherung wird wiederhergestellt',{coins:r.coins,lost:r.lost});
   await t.p.waitForTimeout(3000);const ts=await t.p.evaluate(()=>{const e=document.querySelector('#toast');return e.classList.contains('on')?e.textContent:''});
   check(/Sicherung/.test(ts),'Spieler bekommt einen Hinweis',ts);
   await t.p.evaluate(()=>{localStorage.setItem('blechduell-prog','[1,2');localStorage.setItem('blechduell-prog-bak','null')});await t.p.waitForTimeout(500);await t.p.reload();await t.p.waitForTimeout(2500);
   r=await t.p.evaluate(()=>({coins:__T.PROG.coins,lost:__T.progLost}));
   check(r.coins===150&&r.lost===2,'Spielstand und Sicherung defekt → Neustart ohne Absturz',r);
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  {const t=await L.open();const r=await t.p.evaluate(()=>({coins:__T.PROG.coins,lost:__T.progLost}));
   check(r.coins===150&&r.lost===0,'Allererster Start: neuer Spielstand, kein Fehlalarm',r);
   await L.toMenu(t);await t.p.reload();await t.p.waitForTimeout(2500);
   const c2=await t.p.evaluate(()=>__T.PROG.coins);check(c2>150,'Tagesbonus bleibt nach Neuladen gespeichert',{coins:c2});await t.close()}

  console.log('3) Codes');
  {const t=await L.open({https:true});await L.toMenu(t);const st=()=>t.p.evaluate(()=>({c:__T.PROG.coins,g:__T.gems(),a:__T.admOn()}));const s0=await st();
   await L.code(t,'kalle50');let s=await st();check(s.c===s0.c+50000,'Code kalle50 gibt 50.000 Coins');
   await L.code(t,' KALLE50 ');s=await st();check(s.c===s0.c+100000,'Groß-/Kleinschreibung und Leerzeichen egal');
   // Der echte Admin-Code steht nirgends im Projekt: Die Test-Kopie des Spiels hat einen eigenen Schlüsselsatz mit Test-Code (siehe tests/lib.js)
   await L.code(t,L.ADM);s=await st();check(s.a,'Admin-Code schaltet Admin frei (Test-Code der Test-Kopie)');
   await L.code(t,'AUS');s=await st();check(!s.a,'AUS schaltet Admin ab');
   await L.code(t,' '+L.ADM.toLowerCase().replace(/-/g,' ')+' ');s=await st();check(s.a,'Admin-Code: Groß-/Kleinschreibung, Leerzeichen und Bindestriche egal');await L.code(t,'AUS');s=await st();
   for(const c of['SB6J-6HTC-FHUP','UBXW-KA7Y-3T42','4VGJ-XUVX-SL9C','Y6NG-7VC5-EUPS','FALSCH123','420z',L.ADM+'X']){const f=await L.code(t,c);const s2=await st();check(/Falscher Code/.test(f)&&s2.c===s.c&&s2.g===s.g&&!s2.a,'Abgelöster/falscher Code wird abgelehnt: '+c)}
   await t.close()}
  // Coins- und Juwelen-Code: Die echten Wörter stehen nicht im (öffentlichen) Projekt, im Spiel liegen nur ihre Prüfzahlen.
  // Der Test tauscht in seiner Kopie des Spiels die beiden Prüfzahlen gegen die von Test-Wörtern und prüft damit den Ablauf.
  {const fnv=w=>{let h=2166136261;for(const c of String(w).trim().toUpperCase()){h^=c.charCodeAt(0);h=Math.imul(h,16777619)>>>0}return h},src=require('fs').readFileSync(L.FILE,'utf8');
   const zahlen=[...src.matchAll(/admHash\(v\)===(\d+)/g)].map(m=>m[1]);
   check(zahlen.length===3,'Im Spiel gibt es genau drei Belohnungs-Codes (Coins alle 24 Stunden, Juwelen, kalle50)',zahlen.length);
   check(!['3162531535','562162600','2979010075'].some(z=>src.includes('==='+z))&&!/admHash\(v\)===\d+\)\{const rk=myRank\(\)/.test(src),'Der Code „nächster Rang“ ist gelöscht, die früheren Coins- und Juwelen-Wörter gelten nicht mehr');
   const patch=s=>{const a=/admHash\(v\)===\d+(?=\)\{const left=)/g,b=/admHash\(v\)===\d+(?=\)\{PROG\.gems=gems\(\)\+500)/g;if((s.match(a)||[]).length!==1||(s.match(b)||[]).length!==1)throw new Error('Code-Stellen im Spiel nicht gefunden');
     return s.replace(a,'admHash(v)==='+fnv('TESTMUENZEN')).replace(b,'admHash(v)==='+fnv('TESTJUWELEN'))};
   const t=await L.open({patch});await L.toMenu(t);const st=()=>t.p.evaluate(()=>({c:__T.PROG.coins,g:__T.gems(),rk:__T.PROG.xp}));const s0=await st();
   let m=await L.code(t,'testmuenzen');let s=await st();check(s.c===s0.c+1000&&/1\.000 Coins/.test(m),'Coins-Code gibt 1.000 Coins',{vorher:s0.c,nachher:s.c,m});
   m=await L.code(t,' TestMuenzen ');let s2=await st();check(s2.c===s.c&&/Schon abgeholt/.test(m),'Coins-Code: innerhalb von 24 Stunden kein zweites Mal',m);
   await t.p.evaluate(()=>{__T.PROG.c24=Date.now()-25*36e5});m=await L.code(t,'TESTMUENZEN');s2=await st();check(s2.c===s.c+1000,'Coins-Code: nach 24 Stunden wieder möglich',{m});
   m=await L.code(t,'testjuwelen');let s3=await st();check(s3.g===s2.g+500&&/500 Juwelen/.test(m),'Juwelen-Code gibt 500 Juwelen',{vorher:s2.g,nachher:s3.g,m});
   m=await L.code(t,'TestJuwelen');const s4=await st();check(s4.g===s3.g+500&&s4.c===s3.c&&s4.rk===s0.rk,'Juwelen-Code geht mehrfach; Coins und Rang bleiben dabei unverändert',{g:s4.g,c:s4.c});
   check(t.errs.length===0,'Codes: keine JavaScript-Fehler',t.errs.slice(0,4));await t.close()}


  console.log('3b) Admin-Schutz');
  {// Das Spiel, wie es veröffentlicht wird (mit seinem echten Schlüsselsatz): weder der frühere Code noch der Test-Code schalten etwas frei
   const src=require('fs').readFileSync(L.FILE,'utf8');
   const m=/const ADMP=\{x:'[\w-]{43}',y:'[\w-]{43}',s:'[\w-]{22}',n:(\d+),iv:'[\w-]{16}',c:'[\w-]{79}'\};/.exec(src);
   check(!!m&&+m[1]>=100000,'Im Spiel steht ein vollständiger Schlüsselsatz (öffentlicher Teil + verschlüsselter geheimer Teil)',m?m[1]+' Runden':'fehlt');
   check(!/const ADMH=|const ADMKH=|function admKey\(/.test(src),'Die alten, schwachen Prüfwerte für den Admin-Code sind entfernt');
   const t=await L.open({https:true,echtAdm:true});await L.toMenu(t);
   for(const c of['420z','420Z',L.ADM]){const f=await L.code(t,c);check(/Falscher Code/.test(f)&&!await t.p.evaluate(()=>__T.admOn()||!!__T.opt.admin||!!__T.opt.admK),'Echtes Spiel lehnt ab: '+(c===L.ADM?'Test-Code':'früherer Code '+c),f)}
   await t.close()}
  {// Ein von Hand gesetzter Schalter im Browser-Speicher genügt nicht – mit und ohne erfundenem Schlüssel
   const PRG=JSON.stringify({tut:2,xp:500,day:'x'});
   for(const[was,o]of[['nur der Schalter',{admin:true,admA:{god:true}}],['Schalter mit erfundenem Schlüssel',{admin:true,admK:'A'.repeat(43)}],['Schalter mit dem früheren Schlüssel-Format',{admin:1,admK:'1x2y3z4abcd'}]]){
     const t=await L.open({https:true,ls:{'blechduell-prog':PRG,'blechduell-opt':JSON.stringify({mode:'solo',nick:'T',gfx:'schnell',...o})}});await L.toMenu(t);
     const r=await t.p.evaluate(()=>{__T.openAdm();const g=JSON.parse(localStorage.getItem('blechduell-opt'));return{an:__T.admOn(),knopf:getComputedStyle(document.querySelector('#admOpen')).display!=='none',menue:document.querySelector('#adm').classList.contains('on'),gespeichert:!!g.admin||!!g.admK}});
     check(!r.an&&!r.knopf&&!r.menue&&!r.gespeichert,'Kein Admin durch Eintrag im Browser-Speicher: '+was,r);
     if(was==='nur der Schalter'){await L.start(t,'dm');const sp=await t.p.evaluate(()=>{const me=__T.me();return{kraft:!!me.adm,knopf:document.querySelector('#admB').classList.contains('on')}});check(!sp.kraft&&!sp.knopf,'… auch im Spiel: keine Admin-Kräfte, kein Blitz-Knopf',sp)}
     await t.close()}
   // Gegenprobe: Mit dem passenden geheimen Schlüssel bleibt Admin nach dem Laden an
   const t=await L.open({https:true,ls:{'blechduell-prog':PRG,'blechduell-opt':JSON.stringify({mode:'solo',nick:'T',gfx:'schnell',admin:true,admK:await L.admK()})}});await L.toMenu(t);
   const r=await t.p.evaluate(()=>({an:__T.admOn(),knopf:getComputedStyle(document.querySelector('#admOpen')).display!=='none'}));
   check(r.an&&r.knopf,'Mit passendem Schlüssel bleibt Admin nach dem Laden an',r);
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,3));await t.close()}

  console.log('4) Spieltempo bei niedriger Framerate (ab ~10 FPS muss das Spiel in Echtzeit laufen)');
  {const t=await L.open({vp:{width:320,height:180}});await L.toMenu(t);await L.start(t,'dm');const cdp=await t.p.context().newCDPSession(t.p);
   for(const rate of[1,4,8,16]){await cdp.send('Emulation.setCPUThrottlingRate',{rate});await t.p.waitForTimeout(1500);
     // Das Spiel rechnet je Bild höchstens 132 ms nach (Schutz vor Sprüngen). Ein einzelner Hänger – z. B. wenn die Grafik beim ersten Abschuss
     // einen Effekt zum ersten Mal vorbereitet, unter der CPU-Drossel rund eine halbe Sekunde – kostet deshalb Spielzeit. Das ist gewollt und
     // hängt vom Zufall ab (wann der erste Abschuss fällt). Geprüft wird darum das Tempo ohne den Überhang solcher Hänger; sie werden gezählt und ausgegeben.
     const r=await t.p.evaluate(()=>new Promise(res=>{const G=__T.G();let g0=0,t0=0,last=0,n=0,soll=0,haenger=0,ueber=0;const f=now=>{if(!t0){t0=last=now;g0=G.time;requestAnimationFrame(f);return}n++;const gap=now-last;last=now;soll+=Math.min(gap,132);if(gap>250){haenger++;ueber+=gap-132}
       const d=now-t0;if(d<5000)requestAnimationFrame(f);else res({fps:+(n/d*1000).toFixed(1),roh:+((G.time-g0)/(d/1000)).toFixed(2),tempo:+((G.time-g0)/(soll/1000)).toFixed(2),haenger,ueber:Math.round(ueber)})};requestAnimationFrame(f)}));
     console.log(`  CPU-Drossel ${rate}x: ${r.fps} FPS · Spielzeit/Echtzeit ${r.roh}`+(r.haenger?` · ${r.haenger} Hänger (zusammen ${r.ueber} ms über der Grenze), ohne sie ${r.tempo}`:''));
     if(r.fps>=12){check(r.tempo>0.93&&r.tempo<1.07,'Echtzeit bei '+r.fps+' FPS',r);check(r.haenger<=2&&r.ueber<1500,'… und höchstens einzelne Hänger',r)}}
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  console.log('5) Komplettes Match bis zum Ende, Revanche, zurück ins Menü');
  {const t=await L.open({vp:{width:320,height:180},https:true});await L.toMenu(t);await L.code(t,L.ADM);
   const win=async()=>{for(let i=0;i<8;i++){await t.p.evaluate(()=>document.querySelector('#admKill').click());await t.p.waitForTimeout(4500);if(await t.p.evaluate(()=>__T.G().state==='end'))return true}return false};
   await t.p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="dmb"] [data-v="7"]').click();document.querySelector('[data-k="kl"] [data-v="10"]').click()});
   await L.start(t,'dm');check(await win()&&(await t.ov()).includes('end'),'Match endet, Ergebnis-Bildschirm erscheint',await t.ov());
   await t.p.waitForTimeout(2500);await t.p.evaluate(()=>document.querySelector('#again').click());let ok=false;
   for(let i=0;i<40&&!ok;i++){ok=await t.p.evaluate(()=>__T.G().state==='play'&&__T.G().players.every(q=>!q.score));await t.p.waitForTimeout(300)}
   check(ok&&!(await t.ov()).includes('end'),'Revanche startet ein frisches Match',await t.ov());
   check(await win(),'Zweites Match endet ebenfalls');await t.p.waitForTimeout(2500);await t.p.evaluate(()=>document.querySelector('#toMenu').click());await t.p.waitForTimeout(1200);
   check((await t.ov()).includes('menu')&&!(await t.ov()).includes('end'),'Zurück ins Menü',await t.ov());
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  console.log('6) Ton: Musik läuft über Hänger weiter, Ton wacht von selbst wieder auf (Meldung „Aussetzer beim Sound“)');
  {const t=await L.open({vp:{width:640,height:360},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:5000,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',gfx:'schnell',music:1})},
     patch:s=>s.replace('window.__T={','window.__T={AU:()=>AU,sfxT:sfx,').replace('function musStep(s,t){','function musStep(s,t){(window.__ms=window.__ms||[]).push([t,AU.ctx.currentTime]);')});
   const p=t.p;await L.toMenu(t);await p.mouse.click(5,5);await p.waitForTimeout(900);
   // Mitschreiben: jeder Musik-Schritt (geplante Zeit, Zeit beim Einplanen) und jeder Hänger des Spiels über 150 ms
   await p.evaluate(()=>{window.__ms=[];window.__gap=[];let last=performance.now();setInterval(()=>{const n=performance.now(),g=n-last;last=n;if(g>150)window.__gap.push(Math.round(g))},10)});
   const lies=()=>p.evaluate(()=>{const ms=window.__ms,g=window.__gap;let spaet=0,luecke=0;for(let i=0;i<ms.length;i++){if(ms[i][0]<ms[i][1]-.002)spaet++;if(i)luecke=Math.max(luecke,ms[i][0]-ms[i-1][0])}const r={schritte:ms.length,verspaetet:spaet,groessteLueckeMs:Math.round(luecke*1000),haengerMs:Math.max(0,...g)};window.__ms=ms.slice(-1);window.__gap=[];return r});
   await p.waitForTimeout(1500);const a0=await lies();check(a0.schritte>5&&a0.verspaetet===0&&a0.groessteLueckeMs<300,'Musik läuft im Menü gleichmäßig',a0);
   await p.evaluate(()=>{const e=performance.now()+450;while(performance.now()<e);});await p.waitForTimeout(1200);const a1=await lies();
   check(a1.haengerMs>=400&&a1.verspaetet===0&&a1.groessteLueckeMs<300,'Ein Hänger von 0,45 Sekunden: kein Takt fehlt, keiner kommt zu spät',a1);
   await p.evaluate(()=>document.querySelector('#toGarage').click());await p.waitForTimeout(1500);const a2=await lies();
   if(a2.haengerMs<4500)check(a2.verspaetet===0&&a2.groessteLueckeMs<300,'Shop öffnen (hier '+a2.haengerMs+' ms Hänger): Musik läuft durch',a2);else console.log('  – Shop-Hänger über 4,5 s in dieser Umgebung, nicht gewertet',a2);
   await p.evaluate(()=>document.querySelector('#gDone').click());await p.waitForTimeout(800);await lies();
   const ok=await L.start(t,'dm');await p.waitForTimeout(1500);const a3=await lies();
   if(a3.haengerMs<4500)check(ok&&a3.verspaetet===0&&a3.groessteLueckeMs<300,'Match-Start (hier '+a3.haengerMs+' ms Hänger): Musik läuft durch',a3);else console.log('  – Match-Start über 4,5 s in dieser Umgebung, nicht gewertet',a3);
   // Tonausgabe wird von außen angehalten (wie bei Anruf oder App-Wechsel): ohne Tastendruck wieder da
   // Den Zustand direkt nach dem Anhalten im Browser lesen: Das Spiel weckt die Tonausgabe von selbst (Musik-Takt, Geräusche des Hintergrund-Matches),
   // ein eigener Abfrage-Schritt kam deshalb manchmal schon zu spät und sah „läuft“.
   const z=()=>p.evaluate(()=>__T.AU().ctx.state);
   const s0=await p.evaluate(async()=>{const c=__T.AU().ctx;await c.suspend();return c.state});let s1=s0;for(let i=0;i<30&&s1!=='running';i++){await p.waitForTimeout(150);s1=await z()}
   check(s0==='suspended'&&s1==='running','Angehaltene Tonausgabe startet von selbst wieder (Musik-Takt weckt sie)',{vorher:s0,nachher:s1});
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify({tut:2,xp:5000,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',gfx:'schnell',music:0})},patch:s=>s.replace('window.__T={','window.__T={AU:()=>AU,sfxT:sfx,')});
   const p=t.p;await L.toMenu(t);await p.mouse.click(5,5);await p.waitForTimeout(600);const z=()=>p.evaluate(()=>__T.AU().ctx.state);
   await p.evaluate(()=>{window.__mt=__T.AU().ctx});const s0=await p.evaluate(async()=>{await window.__mt.suspend();return window.__mt.state});await p.waitForTimeout(1200);
   await p.evaluate(()=>__T.sfxT('ui',null,null,{ui:1}));let s1=await z();for(let i=0;i<20&&s1!=='running';i++){await p.waitForTimeout(150);s1=await z()}
   check(s0==='suspended'&&s1==='running','… auch ohne Musik: das nächste Geräusch weckt die Tonausgabe',{vorher:s0,nachher:s1});await t.close()}
  L.done()})().catch(e=>{console.error(e);process.exit(1)});
