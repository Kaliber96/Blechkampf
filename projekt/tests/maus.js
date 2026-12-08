// Maus und Esc im ECHTEN Browserfenster, mit echten Tasten- und Mausereignissen (xdotool):  npm run test:maus
//
// Warum es diesen Test gibt: Ob die Maus „gefangen“ ist und was Esc dann tut, regelt der Browser selbst.
// Bei gefangener Maus gibt er sie auf Esc frei und reicht die Taste NICHT ans Spiel weiter. Die üblichen Tests schicken
// Tasten am Browser vorbei direkt an die Seite – dort kommt Esc immer an, und so ein Fehler bleibt unsichtbar.
//
// Braucht ein Bildschirm-Ersatz (xvfb) und xdotool:  apt-get install -y xvfb xdotool
// Ohne beides bricht der Test mit Code 2 ab und sagt ausdrücklich, dass nichts geprüft wurde.
// Grenzen: geprüft wird Chromium unter Linux. Andere Browser, Windows und der Windows-Launcher sind damit NICHT geprüft.
const {execSync}=require('child_process');const L=require('./lib'),{check,done}=L;
const X=c=>{try{return execSync('xdotool '+c,{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim()}catch(e){return''}};
let da=!!process.env.DISPLAY;try{execSync('xdotool version',{stdio:'ignore'})}catch(e){da=false}
if(!da){console.log('NICHT GEPRÜFT: Für diesen Test fehlen xvfb und/oder xdotool (Aufruf: xvfb-run -a node tests/maus.js).');process.exit(2)}
const st=p=>p.evaluate(()=>{const me=__T.me(),on=q=>document.querySelector(q).classList.contains('on');return{maus:!!document.pointerLockElement,pause:on('#pause'),steht:__T.paused,zielt:!!(me&&me.ads),adm:on('#adm'),voll:!!document.fullscreenElement,tasten:window.__k.join(' ')}});
// Esc wie ein Mensch: kurz halten, dann loslassen (der Browser reagiert auch auf das Loslassen)
const esc=async p=>{X('keydown Escape');await p.waitForTimeout(110);X('keyup Escape')};
const blick=p=>p.evaluate(()=>{const m=__T.me();return{a:+m.aim.toFixed(3),pt:+(m.pt||0).toFixed(3)}});
const wait=async(p,fn,ms=4000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
(async()=>{
  const t=await L.open({headed:true,https:true,patch:s=>s.replace('window.__T={','window.__T={get paused(){return paused},'),vp:{width:1000,height:600},
    ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Tester',gfx:'schnell',admin:true,admK:await L.admK()})}});const p=t.p;
  await L.toMenu(t);check(await L.start(t,'dm'),'Match startet');await p.waitForTimeout(800);
  await p.evaluate(()=>{window.__o=null;window.__k=[];addEventListener('mousemove',e=>{window.__o=[e.screenX-e.clientX,e.screenY-e.clientY]},true);addEventListener('keydown',e=>{if(!e.repeat)window.__k.push(e.code)},true)});
  // Wo liegt die Seite auf dem Bildschirm? (Fensterrahmen und Adressleiste herausrechnen)
  const ids=X('search --onlyvisible --class chrom').split('\n').filter(Boolean);X('windowfocus '+ids[ids.length-1]);
  X('mousemove 400 400');await p.waitForTimeout(200);X('mousemove 420 410');await p.waitForTimeout(300);const o=await p.evaluate(()=>window.__o);
  if(!o){console.log('NICHT GEPRÜFT: Echte Mausbewegungen kommen im Browserfenster nicht an.');await t.close();process.exit(2)}
  const at=(x,y)=>X(`mousemove ${o[0]+x} ${o[1]+y}`);

  console.log('\n1 · Maus fangen und zielen');
  at(500,300);await p.waitForTimeout(200);X('click 1');await p.waitForTimeout(700);let s=await st(p);
  check(s.maus&&!s.pause,'Klick ins Bild fängt die Maus',s);
  X('mousedown 3');await p.waitForTimeout(400);s=await st(p);check(s.zielt,'Rechte Maustaste halten: zielt',s.zielt);
  X('keydown w');await p.waitForTimeout(400);X('keydown shift');await p.waitForTimeout(700);s=await st(p);
  check(s.zielt,'Zielen bleibt an, auch wenn dabei gelaufen und die Sprint-Taste gehalten wird',s.zielt);
  X('mousedown 1');await p.waitForTimeout(300);s=await st(p);check(s.zielt,'Zielen bleibt an, während geschossen wird',s.zielt);X('mouseup 1');
  X('keyup shift');X('keyup w');X('mouseup 3');await p.waitForTimeout(400);s=await st(p);check(!s.zielt,'Loslassen beendet das Zielen',s.zielt);

  console.log('\n2 · Esc: Pause auf, Esc: zurück ins Spiel');
  await p.evaluate(()=>{window.__k=[]});await esc(p);await p.waitForTimeout(700);s=await st(p);
  check(!s.maus&&s.pause&&s.steht,'Esc bei gefangener Maus: Maus ist frei UND das Pausenmenü ist offen (Spiel steht)',s);
  console.log('     (beim Spiel angekommene Tasten: '+(s.tasten||'keine')+' – der Browser behält dieses Esc für sich)');
  await esc(p);await p.waitForTimeout(700);s=await st(p);check(!s.pause&&!s.steht,'Nochmal Esc: Pausenmenü zu, das Spiel läuft weiter',s);
  // Mauszeiger dafür an den Rand legen: Beim Einfangen holt der Browser ihn in die Mitte – dieser Sprung darf den Blick nicht drehen
  await p.evaluate(()=>{__T.G().admFreeze=true;const m=__T.me();m.hp=m.st.maxHp*5});at(140,470);await p.waitForTimeout(1400);const b0=await blick(p);
  X('key w');const g1=await wait(p,()=>!!document.pointerLockElement);check(!!g1,'Die nächste Taste fängt die Maus von selbst wieder ein (kein Mauszeiger im Bild)');
  await p.waitForTimeout(400);const b1=await blick(p);check(Math.abs(b1.a-b0.a)<.03&&Math.abs(b1.pt-b0.pt)<.03,'Beim Einfangen springt der Blick nicht',{vorher:b0,nachher:b1});
  X('mousemove_relative -- 60 0');await p.waitForTimeout(300);const b2=await blick(p);check(b2.a-b1.a>.05,'Danach dreht die Maus den Blick wie gewohnt',{vorher:b1,nachher:b2});
  await p.evaluate(()=>{__T.G().admFreeze=false});
  await esc(p);await p.waitForTimeout(700);s=await st(p);check(!s.maus&&s.pause,'Esc öffnet die Pause erneut',s);
  const r=await p.evaluate(()=>{const b=document.querySelector('#resume').getBoundingClientRect();return[Math.round(b.x+b.width/2),Math.round(b.y+b.height/2)]});
  await p.waitForTimeout(1400);at(r[0],r[1]);await p.waitForTimeout(200);X('click 1');const g2=await wait(p,()=>!!document.pointerLockElement&&!document.querySelector('#pause').classList.contains('on'));
  check(!!g2,'Knopf „Weiter“: Spiel läuft und die Maus ist gleich wieder gefangen');

  console.log('\n3 · Fenster über dem Spiel');
  await p.evaluate(()=>__T.openAdm());await p.waitForTimeout(600);s=await st(p);
  check(s.adm&&!s.pause&&!s.maus,'Admin-Menü öffnen gibt die Maus frei, ohne zusätzlich das Pausenmenü aufzumachen',s);
  await esc(p);await p.waitForTimeout(600);s=await st(p);check(!s.adm&&!s.pause&&!s.steht,'Esc schließt das Admin-Menü, das Spiel läuft weiter',s);
  await p.waitForTimeout(300);X('key w');await wait(p,()=>!!document.pointerLockElement);
  // Der Browser nimmt dem Spiel die Maus weg, ohne dass eine Taste ankommt (z. B. Wechsel in ein anderes Fenster)
  await p.evaluate(()=>document.exitPointerLock());await p.waitForTimeout(600);s=await st(p);
  check(!s.maus&&s.pause,'Verliert das Spiel die Maus ohne eigenes Zutun, öffnet sich das Pausenmenü',s);
  await esc(p);await p.waitForTimeout(500);

  console.log('\n4 · Vollbild im Browser');
  const fs=await p.evaluate(()=>document.documentElement.requestFullscreen().then(()=>true).catch(e=>String(e))).catch(e=>String(e));await p.waitForTimeout(1200);
  const kl=await p.evaluate(()=>!!(navigator.keyboard&&navigator.keyboard.lock));s=await st(p);
  if(fs!==true||!s.voll||!kl)console.log('  – nicht geprüft: Vollbild oder Tastatur-Sperre steht in dieser Umgebung nicht zur Verfügung',{fs,voll:s.voll,kl});
  else{X('key w');await wait(p,()=>!!document.pointerLockElement);await p.evaluate(()=>{window.__k=[]});
    await esc(p);await p.waitForTimeout(800);s=await st(p);
    check(s.voll&&s.pause&&!s.maus,'Esc im Vollbild: Pausenmenü öffnet sich, das Vollbild bleibt an',s);
    await esc(p);const g3=await wait(p,()=>!!document.pointerLockElement&&!document.querySelector('#pause').classList.contains('on'));s=await st(p);
    check(!!g3&&s.voll,'Nochmal Esc im Vollbild: zurück ins Spiel, Maus sofort wieder gefangen',s);
    await p.evaluate(()=>document.exitFullscreen().catch(()=>{}))}

  console.log('\n5 · Langsames Gerät: Das Spiel gibt die Maus selbst frei, der Browser meldet es erst spät');
  // Taste B öffnet im Raketenkrieg das Basis-Menü und gibt dafür die Maus frei. Stockt die Seite gleich danach (langsames Gerät),
  // kommt die Meldung des Browsers erst nach über 400 ms. Bis 0.23 hielt das Spiel das für ein Esc und ging von selbst in die Pause.
  await p.waitForTimeout(600);check(await L.start(t,'rak'),'Raketenkrieg startet');await p.waitForTimeout(800);
  X('key w');const g4=await wait(p,()=>!!document.pointerLockElement);
  await p.evaluate(()=>{window.__busy=1;addEventListener('keydown',e=>{if(e.code==='KeyB'&&window.__busy){window.__busy=0;const t=performance.now();while(performance.now()-t<700){}}})});
  X('key b');await p.waitForTimeout(1200);s=await st(p);const bm=await p.evaluate(()=>__T.rk.MenuOn());
  check(!!g4&&bm&&!s.maus&&!s.pause&&!s.steht,'Basis-Menü öffnen (B) bei stockender Seite: Maus frei, Menü offen, keine Pause',{...s,menue:bm,vorherGefangen:!!g4});
  await esc(p);await p.waitForTimeout(700);s=await st(p);const bm2=await p.evaluate(()=>__T.rk.MenuOn());
  check(!bm2&&!s.pause&&!s.steht,'Esc schließt das Basis-Menü, das Spiel läuft weiter',{...s,menue:bm2});
  X('key w');const g5=await wait(p,()=>!!document.pointerLockElement);await esc(p);await p.waitForTimeout(700);s=await st(p);
  check(!!g5&&!s.maus&&s.pause&&s.steht,'Danach öffnet Esc bei gefangener Maus wie gewohnt die Pause',s);

  console.log('\n5b · Basis-Menü: B schnell zweimal, Klick ins Bild (seit 0.25)');
  // B schnell zweimal: Das Menü geht zu (die Maus wird gefangen) und gleich wieder auf. Kommt das Fangen erst danach an,
  // muss das Menü offen bleiben und die Maus wieder frei sein. Bis 0.24 ging das Menü davon von selbst wieder zu.
  await esc(p);await p.waitForTimeout(600);X('key w');const g6=await wait(p,()=>!!document.pointerLockElement&&!document.querySelector('#pause').classList.contains('on'));
  X('key b');await p.waitForTimeout(700);X('key --delay 1 b b');await p.waitForTimeout(1200);s=await st(p);const bm3=await p.evaluate(()=>__T.rk.MenuOn());
  check(!!g6&&bm3&&!s.maus&&!s.pause&&!s.steht,'B schnell zweimal (zu und gleich wieder auf): Menü bleibt offen, Maus frei, keine Pause',{...s,menue:bm3,vorherGefangen:!!g6});
  // Klick ins Bild neben dem Menü: Maus wird gefangen, das Menü geht zu (wie bisher)
  const pt=await p.evaluate(()=>{const r=document.querySelector('#rkMenu').getBoundingClientRect(),q=r.left>40?[Math.round(r.left/2),Math.round(innerHeight/2)]:[Math.round(innerWidth/2),Math.round((r.bottom+innerHeight)/2)],e=document.elementFromPoint(q[0],q[1]);return{q,ziel:e?(e.id||e.tagName):null}});
  at(pt.q[0],pt.q[1]);await p.waitForTimeout(200);X('click 1');const g7=await wait(p,()=>!!document.pointerLockElement&&!__T.rk.MenuOn());s=await st(p);
  check(!!g7&&!s.pause&&!s.steht,'Klick ins Bild bei offenem Menü: Maus gefangen, Menü zu, keine Pause',{...s,klick:pt});

  console.log('\n6 · Hauptmenü: Esc schließt das oberste Fenster (seit 0.34)');
  // Bis 0.33 tat Esc im Hauptmenü nichts. Hier mit echter Maus und echter Taste: Fenster über seinen Knopf öffnen, Esc drücken.
  if(!await p.evaluate(()=>document.querySelector('#pause').classList.contains('on'))){await esc(p);await wait(p,()=>document.querySelector('#pause').classList.contains('on'))}
  await p.evaluate(()=>document.querySelector('#quit').click());
  const im=await wait(p,()=>document.querySelector('#menu').classList.contains('on')&&__T.G().mode==='demo'&&!document.pointerLockElement,10000);check(!!im,'Zurück im Hauptmenü');
  const offen=()=>p.evaluate(()=>[...document.querySelectorAll('.ov.on')].map(e=>e.id).join());
  for(const[knopf,fenster,name]of[['#toArs','arsenal','das Arsenal'],['#toSet','settings','die Optionen']]){
    // Nach einem Match ist das Hauptmenü länger (rechts die Match-Auswahl); bei 1000 × 600 liegt die Knopfreihe unter dem Bildrand. Wie ein Spieler erst hinrollen.
    await p.evaluate(q=>document.querySelector(q).scrollIntoView({block:'center'}),knopf);await p.waitForTimeout(300);
    const m=await p.evaluate(q=>{const b=document.querySelector(q).getBoundingClientRect();return[Math.round(b.x+b.width/2),Math.round(b.y+b.height/2)]},knopf);
    at(m[0],m[1]);await p.waitForTimeout(300);X('click 1');const auf=await wait(p,f=>document.querySelector('#'+f).classList.contains('on'),5000,fenster);
    await p.waitForTimeout(400);await p.evaluate(()=>{window.__k=[]});await esc(p);const zu=await wait(p,f=>!document.querySelector('#'+f).classList.contains('on'),3000,fenster);
    check(!!auf&&!!zu&&/menu/.test(await offen()),'Esc schließt '+name+' und führt zurück ins Hauptmenü',{geoeffnet:!!auf,geschlossen:!!zu,offen:await offen(),tasten:(await st(p)).tasten})}
  await esc(p);await p.waitForTimeout(700);s=await st(p);
  check(await offen()==='menu'&&!s.pause&&!s.maus&&await p.evaluate(()=>__T.G().mode==='demo'),'Gegenprobe: Esc im Hauptmenü ohne offenes Fenster ändert nichts',{offen:await offen(),...s});
  if(t.errs.length)console.log('\n'+t.errs.slice(0,6).join('\n'));check(t.errs.length===0,'keine Fehlermeldungen im Verlauf',t.errs.slice(0,3));
  await t.close();done();
})().catch(e=>{console.error(e);process.exit(1)});
