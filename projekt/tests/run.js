// Automatische Tests:  node tests/run.js
// Läuft ohne Grafikkarte (Software-Rendering, wenige FPS) – prüft Logik und Abstürze, NICHT Framerate oder Spielgefühl.
const L=require('./lib.js');const{check}=L;
const GOOD=JSON.stringify({pid:'testspieler',v:1,xp:5000,coins:777,own:{s:[0],h:[0]},st:{},ach:{},day:'',streak:0,mig:1});
(async()=>{
  console.log('1) Start, Menü und alle Spielarten');
  {const t=await L.open();await L.toMenu(t);check(await t.ov()==='menu','Menü erreichbar, Popups schließbar',await t.ov());
   for(const gm of['rounds','dm','tdm','gg','bz','zm','train']){const ok=await L.start(t,gm);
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
  {const t=await L.open();await L.toMenu(t);const st=()=>t.p.evaluate(()=>({c:__T.PROG.coins,g:__T.gems(),a:!!__T.opt.admin}));const s0=await st();
   await L.code(t,'kalle50');let s=await st();check(s.c===s0.c+50000,'Code kalle50 gibt 50.000 Coins');
   await L.code(t,' KALLE50 ');s=await st();check(s.c===s0.c+100000,'Groß-/Kleinschreibung und Leerzeichen egal');
   await L.code(t,'420z');s=await st();check(s.a,'Code 420z schaltet Admin frei');
   await L.code(t,'AUS');s=await st();check(!s.a,'AUS schaltet Admin ab');
   for(const c of['SB6J-6HTC-FHUP','UBXW-KA7Y-3T42','4VGJ-XUVX-SL9C','Y6NG-7VC5-EUPS','FALSCH123']){const f=await L.code(t,c);const s2=await st();check(/Falscher Code/.test(f)&&s2.c===s.c&&s2.g===s.g&&!s2.a,'Abgelöster/falscher Code wird abgelehnt: '+c)}
   await t.close()}

  console.log('4) Spieltempo bei niedriger Framerate (ab ~10 FPS muss das Spiel in Echtzeit laufen)');
  {const t=await L.open({vp:{width:320,height:180}});await L.toMenu(t);await L.start(t,'dm');const cdp=await t.p.context().newCDPSession(t.p);
   for(const rate of[1,4,8,16]){await cdp.send('Emulation.setCPUThrottlingRate',{rate});await t.p.waitForTimeout(1500);
     const r=await t.p.evaluate(()=>new Promise(res=>{const g0=__T.G().time,t0=performance.now();let n=0;const f=()=>{n++;const d=performance.now()-t0;if(d<5000)requestAnimationFrame(f);else res({fps:+(n/d*1000).toFixed(1),tempo:+((__T.G().time-g0)/(d/1000)).toFixed(2)})};requestAnimationFrame(f)}));
     console.log(`  CPU-Drossel ${rate}x: ${r.fps} FPS · Spielzeit/Echtzeit ${r.tempo}`);if(r.fps>=12)check(r.tempo>0.93&&r.tempo<1.07,'Echtzeit bei '+r.fps+' FPS')}
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  console.log('5) Komplettes Match bis zum Ende, Revanche, zurück ins Menü');
  {const t=await L.open({vp:{width:320,height:180}});await L.toMenu(t);await L.code(t,'420z');
   const win=async()=>{for(let i=0;i<8;i++){await t.p.evaluate(()=>document.querySelector('#admKill').click());await t.p.waitForTimeout(4500);if(await t.p.evaluate(()=>__T.G().state==='end'))return true}return false};
   await t.p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="dmb"] [data-v="7"]').click();document.querySelector('[data-k="kl"] [data-v="10"]').click()});
   await L.start(t,'dm');check(await win()&&(await t.ov()).includes('end'),'Match endet, Ergebnis-Bildschirm erscheint',await t.ov());
   await t.p.waitForTimeout(2500);await t.p.evaluate(()=>document.querySelector('#again').click());let ok=false;
   for(let i=0;i<40&&!ok;i++){ok=await t.p.evaluate(()=>__T.G().state==='play'&&__T.G().players.every(q=>!q.score));await t.p.waitForTimeout(300)}
   check(ok&&!(await t.ov()).includes('end'),'Revanche startet ein frisches Match',await t.ov());
   check(await win(),'Zweites Match endet ebenfalls');await t.p.waitForTimeout(2500);await t.p.evaluate(()=>document.querySelector('#toMenu').click());await t.p.waitForTimeout(1200);
   check((await t.ov()).includes('menu')&&!(await t.ov()).includes('end'),'Zurück ins Menü',await t.ov());
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  L.done()})().catch(e=>{console.error(e);process.exit(1)});
