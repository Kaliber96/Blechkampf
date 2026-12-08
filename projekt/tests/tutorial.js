// Tests für Tutorial, Einstellungs-Reiter, Tastenbelegung und Grafikoptionen:  node tests/tutorial.js
const L=require('./lib.js');const{check}=L;
// Vor dem Spiel geladen: schreibt mit, welche Texte gemalt werden – nur solange window.__mal eine Liste ist (für den Countdown des Tutorials)
const VOR=`<script>(()=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;P.fillText=function(t){const m=window.__mal;if(m)m.push(String(t));return o.apply(this,arguments)}})();</script>`;
(async()=>{
  console.log('6) Tutorial');
  {const t=await L.open({vp:{width:640,height:360},patch:s=>s.replace('<script>',()=>VOR+'<script>')});const p=t.p;await p.keyboard.press('Enter');await p.waitForTimeout(1600);
   check(await t.ov()==='menu,tutAsk','Erster Start: nur die Tutorial-Frage, keine Angebots-Popups',await t.ov());
   await p.evaluate(()=>{window.__mal=[];document.querySelector('#tutYes').click()});await p.waitForTimeout(1500);
   const st=()=>p.evaluate(()=>({i:__T.TUT.i,on:__T.TUT.on,t:document.querySelector('#tutT').textContent,vis:document.querySelector('#tut').classList.contains('on'),gm:__T.G().gm}));
   let s=await st();check(s.on&&s.vis&&s.gm==='lobby'&&s.i===0,'Tutorial startet in der Trainingshalle',s);
   // Seit 0.34: Im Countdown des Tutorials gibt es kein Karten-Schild mehr. Es lag hinter dem Tutorial-Kasten und schien durch ihn hindurch.
   {let los=false;for(let k=0;k<75&&!los;k++){los=await p.evaluate(()=>__T.G().state==='play');if(!los)await p.waitForTimeout(200)}
    const m=await p.evaluate(()=>{const l=window.__mal||[];window.__mal=null;const n=__T.G().map.n;return{zahl:l.some(x=>/^[123]$/.test(x)),schild:[...new Set(l.filter(x=>x===n||/ZIELSCHEIBEN/.test(x)))],karte:n}});
    check(los&&m.zahl,'Gegenprobe: Der Countdown des Tutorials wurde gemalt (Zahl gesehen)',m.zahl);
    check(m.schild.length===0,'Im Countdown des Tutorials wird kein Karten-Schild gemalt (bis 0.33 schien es durch den Tutorial-Kasten)',m)}
   const wait=async(i,ms=9000)=>{for(let k=0;k<ms/200;k++){if((await p.evaluate(()=>__T.TUT.i))>=i||await p.evaluate(()=>__T.TUT.end))return true;await p.waitForTimeout(200)}return false};
   // 1 Umsehen: Der Klick fängt wie im echten Browser die Maus ein (Pointer-Lock); eingefangene Mausbewegungen lassen sich headless
   // nicht erzeugen, deshalb wird die Blickbewegung an derselben Stelle eingespeist, an der sie sonst von der Maus ankommt.
   await p.mouse.move(200,180);await p.mouse.down();await p.mouse.up();for(let k=0;k<80&&(await p.evaluate(()=>__T.TUT.i))<1;k++){await p.evaluate(()=>__T.look(22,0));await p.waitForTimeout(60)}check(await wait(1),'Schritt Umsehen (Blickbewegung im Test eingespeist)');
   // Laufrichtung: quer durch die Halle zur weiter entfernten Seitenwand (der Startplatz ist zufällig; geradeaus zur Mitte konnte man
   // an der Schießbahn hängen bleiben, und 700 Einheiten dauern ohne Grafikkarte bis zu 10 Sekunden)
   const face=()=>p.evaluate(()=>{const m=__T.me();m.aim=m.x<1000?0:Math.PI});
   // Bleibt die Figur an einem Hindernis hängen (je nach Startplatz steht eines im Weg), biegt der Test ab – wie es ein Spieler täte.
   const laufe=async(i,ms=20000)=>{let lx=-1e9,ly=-1e9;for(let k=0;k<ms/300;k++){const s=await p.evaluate(()=>{const m=__T.me();return{i:__T.TUT.i,end:__T.TUT.end,x:m.x,y:m.y}});if(s.i>=i||s.end)return true;
     if(Math.hypot(s.x-lx,s.y-ly)<12)await p.evaluate(()=>{__T.me().aim+=Math.PI/2});lx=s.x;ly=s.y;await p.waitForTimeout(300)}return false};
   await face();await p.keyboard.down('KeyW');check(await laufe(2),'Schritt Laufen');await p.keyboard.up('KeyW');
   for(let k=0;k<6&&(await p.evaluate(()=>__T.TUT.i))<3;k++){await p.keyboard.press('Space');await p.waitForTimeout(1200)}check(await wait(3),'Schritt Springen');
   await face();await p.keyboard.down('ShiftLeft');await p.keyboard.down('KeyW');check(await laufe(4,12000),'Schritt Sprinten');await p.keyboard.up('KeyW');await p.keyboard.up('ShiftLeft');
   await p.keyboard.down('KeyC');check(await wait(5),'Schritt Ducken');await p.keyboard.up('KeyC');
   // Schießen: auf die nächste Zielscheibe ausrichten und mit F feuern
   await p.waitForTimeout(1200);await p.evaluate(()=>{const m=__T.me(),d=__T.G().players.find(q=>q.dummy===1);m.x=d.x;m.y=d.y+260});await p.keyboard.down('KeyF');
   for(let k=0;k<60&&(await p.evaluate(()=>__T.TUT.i))<6;k++){await p.evaluate(()=>{const m=__T.me(),d=__T.G().players.filter(q=>q.dummy===1&&q.alive).sort((a,b)=>Math.hypot(a.x-m.x,a.y-m.y)-Math.hypot(b.x-m.x,b.y-m.y))[0];if(d){m.aim=Math.atan2(d.y-m.y,d.x-m.x);m.pt=0}});await p.waitForTimeout(150)}
   await p.keyboard.up('KeyF');check(await wait(6,3000),'Schritt Schießen (3 Treffer)');
   await p.waitForTimeout(1300);for(let k=0;k<5&&(await p.evaluate(()=>__T.TUT.i))<7;k++){await p.keyboard.press('KeyR');await p.waitForTimeout(700)}check(await wait(7),'Schritt Nachladen');
   await p.waitForTimeout(3000);await p.evaluate(()=>__T.ads(true));const ok8=await wait(8);await p.evaluate(()=>__T.ads(false));check(ok8,'Schritt Genau zielen (Zielen im Test direkt ausgelöst – rechte Maustaste ist headless nicht steuerbar)');
   await p.waitForTimeout(600);const e=await p.evaluate(()=>({ov:[...document.querySelectorAll('.ov.on')].map(e=>e.id).join(),coins:__T.PROG.coins,tut:__T.PROG.tut}));
   check(e.ov.includes('tutEnd')&&e.coins===250&&e.tut===2,'Abschluss: Belohnung 100 Coins, Abschluss-Fenster',e);
   await p.evaluate(()=>document.querySelector('#tutPlay').click());let okm=false;for(let k=0;k<40&&!okm;k++){okm=await p.evaluate(()=>__T.G().gm==='rounds'&&__T.G().state==='play'&&__T.G().players.length===2);await p.waitForTimeout(300)}
   await p.waitForTimeout(300);check(okm&&!(await p.evaluate(()=>document.querySelector('#tut').classList.contains('on'))),'„Erstes Match“ startet Klassik gegen 1 leichten Bot');
   await p.keyboard.press('Escape');await p.waitForTimeout(400);await p.evaluate(()=>document.querySelector('#quit').click());await p.waitForTimeout(800);
   // Wiederholen gibt keine zweite Belohnung; Abbrechen führt ins Menü
   await p.evaluate(()=>document.querySelector('#tutB').click());await p.waitForTimeout(1500);s=await st();check(s.on&&s.i===0,'Tutorial aus den Optionen erneut startbar');
   await p.evaluate(()=>document.querySelector('#tutSkip').click());await p.waitForTimeout(1500);const o=await t.ov();check(o.includes('menu')&&!(await p.evaluate(()=>__T.TUT.on)),'„Tutorial beenden“ führt ins Menü',o);
   check((await p.evaluate(()=>__T.PROG.coins))<=260,'Keine doppelte Belohnung');
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}

  console.log('7) Einstellungen: Reiter, Tastenbelegung, Grafik');
  {const t=await L.open({vp:{width:640,height:360}});const p=t.p;await L.toMenu(t);
   await p.evaluate(()=>document.querySelector('#toSet').click());await p.waitForTimeout(300);
   const tabs=await p.evaluate(()=>['allg','steuer','grafik','ton'].map(v=>{document.querySelector(`#setTabs [data-v=${v}]`).click();return[...document.querySelectorAll('#settings .stab')].filter(d=>getComputedStyle(d).display!=='none').every(d=>d.dataset.st===v)&&[...document.querySelectorAll('#settings .stab.on')].length>0}));
   check(tabs.every(Boolean),'Vier Reiter zeigen jeweils nur ihren Inhalt',tabs);
   const lost=await p.evaluate(()=>['lang','gfx','fov','fpsc','sens','invy','mvol','svol','music','assist','chs','adsm'].filter(k=>!document.querySelector(`#settings .stab [data-k=${k}]`)).concat(['admCode','acMk','fsB','crdB','toHud','tutB','kbList'].filter(i=>!document.querySelector('#settings .stab #'+i))));
   check(lost.length===0,'Alle bisherigen Einstellungen sind weiterhin vorhanden',lost);
   // Taste umbelegen: Vorwärts auf Pfeil hoch
   await p.evaluate(()=>{document.querySelector('#setTabs [data-v=steuer]').click();document.querySelector('#kbList [data-a=KeyW]').click()});await p.keyboard.press('ArrowUp');
   let kb=await p.evaluate(()=>({kb:__T.opt.kb,txt:document.querySelector('#kbList [data-a=KeyW]').textContent}));check(kb.kb.KeyW==='ArrowUp'&&/Pfeil hoch/.test(kb.txt),'Vorwärts auf „Pfeil hoch“ gelegt',kb);
   await p.evaluate(()=>document.querySelector('#kbList [data-a=Space]').click());await p.keyboard.press('Escape');check(!(await p.evaluate(()=>__T.opt.kb.Space))&&(await t.ov()).includes('settings'),'Esc bricht das Umbelegen ab, Einstellungen bleiben offen');
   await p.evaluate(()=>document.querySelector('#kbList [data-a=Space]').click());await p.keyboard.press('F11');check(!(await p.evaluate(()=>__T.opt.kb.Space)),'Fest vergebene Taste wird abgelehnt');await p.keyboard.press('Escape');
   // Tausch: Nachladen auf Q (bisher Fähigkeit) → Fähigkeit bekommt R
   await p.evaluate(()=>document.querySelector('#kbList [data-a=KeyR]').click());await p.keyboard.press('KeyQ');kb=await p.evaluate(()=>__T.opt.kb);check(kb.KeyR==='KeyQ'&&kb.KeyQ==='KeyR','Doppelt belegte Taste wird getauscht',kb);
   await p.evaluate(()=>{document.querySelector('#setTabs [data-v=grafik]').click();document.querySelector('[data-k=gfx] [data-v=ultra]').click();document.querySelector('[data-k=fpsc] [data-v="1"]').click();document.querySelector('#setDone').click()});
   await p.reload();await p.waitForTimeout(2500);await p.keyboard.press('Enter');await p.waitForTimeout(1500);
   const o2=await p.evaluate(()=>({kb:__T.opt.kb.KeyW,gfx:__T.opt.gfx,fps:__T.opt.fpsc}));check(o2.kb==='ArrowUp'&&o2.gfx==='ultra'&&o2.fps===1,'Einstellungen bleiben nach Neustart gespeichert',o2);
   await L.start(t,'dm');const pos=()=>p.evaluate(()=>{const m=__T.me();return[m.x,m.y]});const dist=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
   let a=await pos();await p.keyboard.down('KeyW');await p.waitForTimeout(1200);await p.keyboard.up('KeyW');let b=await pos();const dW=dist(a,b);
   // Steht der Spieler zufällig vor einer Wand, wird er gedreht und der Versuch wiederholt
   let c=b;for(let k=0;k<4&&dist(b,c)<=40;k++){if(k){await p.evaluate(()=>{__T.me().aim+=Math.PI/2});b=await pos()}await p.keyboard.down('ArrowUp');await p.waitForTimeout(1200);await p.keyboard.up('ArrowUp');c=await pos()}
   check(dW<15&&dist(b,c)>40,'Im Spiel: Pfeil hoch läuft, W nicht mehr',{W:Math.round(dW),Pfeil:Math.round(dist(b,c))});
   const am0=await p.evaluate(()=>__T.me().ammo);await p.keyboard.down('KeyF');await p.waitForTimeout(900);await p.keyboard.up('KeyF');await p.waitForTimeout(300);await p.keyboard.press('KeyQ');await p.waitForTimeout(300);
   check(await p.evaluate(()=>__T.me().rl>0),'Im Spiel: Q lädt jetzt nach');
   check(/\d+ FPS/.test(await p.evaluate(()=>document.querySelector('#fpsC.on')?document.querySelector('#fpsC').textContent:'')),'FPS-Anzeige läuft');
   // Sichtfeld wirkt auf die Kamera, Y-Umkehr auf den Blick
   const fv=await p.evaluate(async()=>{const w=ms=>new Promise(r=>setTimeout(r,ms));__T.opt.fov=80;await w(400);const a=__T.fovNow();__T.opt.fov=120;await w(400);const b=__T.fovNow();__T.opt.fov=100;return[a,b]});
   check(fv[1]>fv[0]+8,'Sichtfeld-Regler ändert die Kamera',fv.map(v=>Math.round(v)));
   await p.keyboard.press('Escape');await p.waitForTimeout(300);await p.evaluate(()=>{document.querySelector('#pzSet').click()});await p.waitForTimeout(300);
   await p.evaluate(()=>document.querySelector('#kbReset').click());check(Object.keys(await p.evaluate(()=>__T.opt.kb)).length===0,'„Tasten zurücksetzen“ stellt den Standard wieder her');
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  L.done()})().catch(e=>{console.error(e);process.exit(1)});
