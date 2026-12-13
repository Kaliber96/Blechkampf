// Wurfgranate (seit 0.21), abgeschwächte Geisterkugeln und abgeschwächter Zielsuchkopf. Aufruf: node tests/granate.js
// Geprüft: Taste G wirft, die Anzahl zählt herunter (bei 0 kein Wurf mehr), die Granate fliegt im Bogen und landet,
// sie zündet nach gut 1,7 s und trifft einen Gegner daneben stark, einen selbst schwächer. Nach dem Wiedereinstieg wieder voll.
// Anzahl je Spielart (Deathmatch 2, Klassik 1, Gun Game keine, Zombies jede Welle wieder 2). Warnzeichen am Fadenkreuz.
// G im Countdown, im Tod oder in der Pause verfällt (danach fliegt nichts von selbst). Am Handy: eigener Granaten-Knopf. Geisterkugeln: Jede Wand halbiert den Schaden (einmal je Wand).
// Zielsuchkopf: lenkt zu einem Gegner knapp neben der Flugbahn, aber nicht mehr zu einem weiter außen.
const L=require('./lib'),{check,done}=L;
const hook=s=>s.replace('window.__T={','window.__T={GN,wallAt:(x,y,r,h)=>wallAt(x,y,r,h),dim:()=>({W,H}),toMenu:()=>toMenu(),pause:on=>togglePause(on),gnMax:()=>gnMax(),respawn:p=>respawn(p),btns:()=>btns(),PMAX,ghostShot:(a,x,y)=>{const p=localPlayers()[0],o=p.st.ghost;p.st.ghost=1;const b=mkBullet(p,a,x,y);p.st.ghost=o;b.h=40;b.vh=0;G.bullets.push(b);return b},homeShot:(a,x,y,hm)=>{const p=localPlayers()[0],o=p.st.homing;p.st.homing=hm;const b=mkBullet(p,a,x,y);p.st.homing=o;b.h=40;b.vh=0;G.bullets.push(b);return b},wallAt:(x,y,r,h)=>wallAt(x,y,r,h),floorAt:(x,y,z)=>floorAt(x,y,z),WH:()=>[W,H],');
const LS={'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',gfx:'schnell',dmb:1,bots:1,diff:'leicht'})};
const wait=async(p,fn,ms=8000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
(async()=>{
  const t=await L.open({vp:{width:1280,height:720},patch:hook,ls:LS});await L.toMenu(t);const{p}=t;

  console.log('\n1 · Wurfgranate im Deathmatch (Taste G)');
  check(await L.start(t,'dm'),'Deathmatch läuft');
  await p.evaluate(()=>{const G=__T.G();G.admFreeze=true});   // Bots stehen still, damit nichts dazwischenkommt
  check(await p.evaluate(()=>__T.me().gn===2&&__T.gnMax()===2),'Zu Beginn 2 Granaten',await p.evaluate(()=>__T.me().gn));
  // Flugbahn je Spielbild mitschreiben (requestAnimationFrame), schon vor dem Wurf eingeschaltet
  // Freie Wurfbahn: Startet man zufällig direkt vor einer Wand, prallt die Granate ab (so scheiterte die Prüfung „Fliegt ein Stück weit“ einmal mit 43 cm).
  // Daher vor dem Wurf auf eine Stelle, von der aus in Blickrichtung 6 m frei sind.
  await p.evaluate(()=>{const m=__T.me(),D=__T.dim(),a=m.aim;for(let i=0;i<4000;i++){const x=100+Math.random()*(D.W-200),y=100+Math.random()*(D.H-200);if(__T.wallAt(x,y,m.st.radius+6,20))continue;
    let frei=true;for(let d=0;d<=600&&frei;d+=10){const px=x+Math.cos(a)*d,py=y+Math.sin(a)*d;if(px<20||py<20||px>D.W-20||py>D.H-20||__T.wallAt(px,py,12,10)||__T.wallAt(px,py,12,60))frei=false}
    if(frei){m.x=x;m.y=y;m.z=0;m.fz=0;m.vx=m.vy=0;break}}});
  await p.evaluate(()=>{const m=__T.me();m.pt=0;window.__bahn=[];const f=()=>{const g=__T.G().grens.find(g=>g.th&&g.o===m);if(g)window.__bahn.push({h:g.h,x:g.x,y:g.y,t:g.t});window.__raf=requestAnimationFrame(f)};f()});
  await p.keyboard.press('KeyG');
  const g0=await wait(p,()=>{const b=window.__bahn;return b.length?{h:Math.round(b[0].h),x:b[0].x,y:b[0].y,t:b[0].t}:null},3000);
  check(!!g0,'G wirft eine Granate',g0);
  check(await p.evaluate(()=>__T.me().gn)===1,'Danach noch 1 Granate');
  // Flugbahn: steigt erst, fällt dann und bleibt am Boden liegen (nach 0,95 s ist sie gelandet, der Knall kommt erst nach 1,7 s)
  await p.waitForTimeout(950);
  const H=await p.evaluate(()=>window.__bahn.map(v=>({h:Math.round(v.h),x:v.x,y:v.y})));
  const hs=H.map(v=>v.h),mx=Math.max(...hs),last=H[H.length-1]||{};
  // Der höchste Punkt liegt bei etwa 93 cm (Wurfhöhe um 55–70 cm); bei wenigen Bildern pro Sekunde liegt das erste Bild schon im Steigflug, dann zählt der absolute Wert
  check(H.length>5&&(mx>=hs[0]+25||mx>=85)&&hs[hs.length-1]<=12,'Fliegt im Bogen (steigt, fällt) und landet',{start:hs[0],hoechst:mx,ende:hs[hs.length-1],bilder:H.length});
  check(g0&&last.x!=null&&Math.hypot(last.x-g0.x,last.y-g0.y)>60,'Fliegt ein Stück weit',g0&&last.x!=null?Math.round(Math.hypot(last.x-g0.x,last.y-g0.y)):null);
  // Gegner neben die gelandete Granate stellen → Knall nach gut 1,7 s trifft ihn stark
  const bot=await p.evaluate(()=>{const G=__T.G(),g=G.grens.find(g=>g.th),b=G.players.find(q=>q.bot&&q.alive);if(!g||!b)return null;b.x=g.x+12;b.y=g.y;b.vx=b.vy=0;return{hp:b.hp,i:b.i,t:g.t}});
  // bis zu 20 s warten (wie unten): Liefert der Testrechner für Sekunden kaum Bilder, läuft die Spielzeit langsamer als die echte Zeit.
  // So scheiterte diese Prüfung im großen Testlauf zu 0.33 einmal – die Granate knallte erst kurz nach den bisherigen 4 s.
  const knall=await wait(p,()=>!__T.G().grens.some(g=>g.th),20000);await p.evaluate(()=>cancelAnimationFrame(window.__raf));
  const hpB=await p.evaluate(i=>{const b=__T.G().players.find(q=>q.i===i);return b?{hp:Math.round(b.hp),alive:b.alive}:null},bot&&bot.i);
  check(!!knall&&!!bot&&bot.t>.3,'Zündet erst nach einer Weile (nicht sofort beim Landen)',bot&&bot.t.toFixed(2)+' s Rest');
  check(!!hpB&&(!hpB.alive||bot.hp-hpB.hp>=50),'Knall trifft den Gegner daneben stark (Schaden in der Mitte 70)',{vorher:bot&&bot.hp,nachher:hpB});

  console.log('\n2 · Eigene Granate, leer, Wiedereinstieg, Warnzeichen');
  await p.evaluate(()=>{const m=__T.me();m.pt=-__T.PMAX;m.hp=m.st.maxHp});
  // Wartezeit zwischen zwei Würfen (0,8 s Spielzeit) abwarten: auf dem Testrechner läuft die Spielzeit langsamer als die Uhr, mit festen 900 ms wurde der zweite Wurf einmal verschluckt
  await wait(p,()=>__T.me().gnCd<=0,15000);await p.waitForTimeout(100);
  await p.keyboard.press('KeyG');
  check(await wait(p,()=>__T.G().grens.some(g=>g.th),2000)&&await p.evaluate(()=>__T.me().gn)===0,'Zweite Granate geworfen (kurz, Blick nach unten), jetzt 0');
  // Zündzeit hier verlängern: Das Messen des Warnzeichens dauert auf der Testmaschine, früher fiel die Prüfung durch, weil die Granate schon vor dem Sprung zu ihr geknallt hatte (die Zündzeit selbst prüft Teil 1)
  await p.evaluate(()=>{const g=__T.G().grens.find(g=>g.th);if(g)g.t=30});   // bleibt während des Messens sicher scharf, gekürzt wird erst nach dem Sprung zur Granate
  await p.waitForTimeout(300);
  // Warnzeichen: rotes Zeichen am Kreis um das Fadenkreuz, in Richtung der Granate (geradeaus = oben; prallt sie von einer Wand ab, eben seitlich).
  // Viermal gemessen (das Zeichen pulsiert), der beste Wert zählt. Ein Block je Messung – Einzelpunkte lesen ist auf der Testmaschine langsam.
  const warn=Math.max(...await p.evaluate(async()=>{const c=document.querySelector('#ui'),x=c.getContext('2d'),k=c.width/innerWidth,R=Math.min(innerWidth,innerHeight)*.17,out=[];
    for(let n=0;n<4;n++){const m=__T.me(),g=__T.G().grens.find(g=>g.th);if(!g){out.push(0);continue}
      const rel=Math.atan2(g.y-m.y,g.x-m.x)-m.aim,wx=innerWidth/2+Math.sin(rel)*R,wy=innerHeight/2-Math.cos(rel)*R;
      const x0=Math.round((wx-12)*k),y0=Math.round((wy-12)*k),w=Math.round(25*k),d=x.getImageData(x0,y0,w,w).data;let red=0;
      for(let yy=0;yy<w;yy+=3)for(let xx=0;xx<w;xx+=3){const i=(yy*w+xx)*4;if(d[i+3]>60&&d[i]>200&&d[i+1]<120&&d[i+2]<110)red++}out.push(red);await new Promise(r=>setTimeout(r,120))}return out}));
  check(warn>=4,'Warnzeichen am Fadenkreuz zeigt in Richtung der scharfen Granate',warn+' rote Punkte');
  const self=await p.evaluate(()=>{const m=__T.me(),g=__T.G().grens.find(g=>g.th);if(!g)return null;g.t=Math.min(g.t,1);m.x=g.x;m.y=g.y;m.vx=m.vy=0;return m.hp});
  // bis zu 30 s warten: Ist der Testrechner stark ausgelastet, läuft die Spielzeit langsamer als die echte Zeit (sonst wird zu früh nachgeschaut;
  // mit 8 s scheiterte die Prüfung zu 0.33 einmal – die Explosion direkt vor der Kamera bremst den Testbrowser auf wenige Bilder pro Sekunde)
  const knall2=await wait(p,()=>!__T.G().grens.some(g=>g.th),30000);
  const selfN=await p.evaluate(()=>Math.round(__T.me().hp));
  check(self!=null&&!!knall2&&self-selfN>=15&&self-selfN<=30,'Eigene Granate trifft einen selbst schwächer (35 %)',{vorher:self,nachher:selfN,knall:!!knall2});
  await p.waitForTimeout(900);await p.keyboard.press('KeyG');await p.waitForTimeout(300);
  check(await p.evaluate(()=>!__T.G().grens.some(g=>g.th)&&__T.me().gn===0),'Ohne Granaten passiert bei G nichts');
  check(await p.evaluate(()=>{const m=__T.me();__T.respawn(m);return m.gn})===2,'Nach dem Wiedereinstieg wieder 2 Granaten');

  console.log('\n3 · Anzahl je Spielart');
  // zurück ins Menü (wie „Zum Menü“ in der Pause) und das nächste Match starten
  const mode=async gm=>{await p.evaluate(()=>__T.toMenu());await p.waitForTimeout(800);return L.start(t,gm)};
  check(await mode('rounds'),'Klassik läuft');
  check(await p.evaluate(()=>__T.me().gn===1&&__T.gnMax()===1),'Klassik: 1 Granate pro Runde',await p.evaluate(()=>__T.me().gn));
  check(await mode('gg'),'Gun Game läuft');
  await p.keyboard.press('KeyG');await p.waitForTimeout(300);
  check(await p.evaluate(()=>__T.me().gn===0&&__T.gnMax()===0&&!__T.G().grens.some(g=>g.th)),'Gun Game: keine Granaten');
  check(await mode('zm'),'Zombies läuft');
  check(await p.evaluate(()=>__T.me().gn===2),'Zombies: 2 Granaten',await p.evaluate(()=>__T.me().gn));
  await p.keyboard.press('KeyG');await p.waitForTimeout(300);
  const zm1=await p.evaluate(()=>__T.me().gn);await p.evaluate(()=>__T.zm.Next());
  check(zm1===1&&await p.evaluate(()=>__T.me().gn)===2,'Zombies: nach einem Wurf 1, mit der nächsten Welle wieder 2',zm1);

  console.log('\n4 · G gedrückt, während man nicht werfen kann: der Druck verfällt');
  // Countdown: Match von Hand starten und G drücken, solange noch heruntergezählt wird
  await p.evaluate(()=>__T.toMenu());await p.waitForTimeout(800);
  await p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="dm"]').click();document.querySelector('#go').click()});
  const cd=await wait(p,()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='count'&&__T.G().timer>.8,15000);
  if(cd)await p.keyboard.press('KeyG');
  const go=await wait(p,()=>__T.G().mode!=='demo'&&__T.G().state==='play',15000);await p.waitForTimeout(400);
  const own=()=>p.evaluate(()=>({flug:__T.G().grens.some(g=>g.th&&g.o===__T.me()),gn:__T.me().gn}));
  let o=await own();check(!!cd&&!!go&&!o.flug&&o.gn===2,'Im Countdown gedrückt: beim Start fliegt keine Granate',{countdown:!!cd,...o});
  await p.evaluate(()=>{__T.G().admFreeze=true});
  // Tot (ohne Wiedereinstiegs-Uhr, damit nichts von selbst passiert): G drücken, dann wieder einsteigen
  await p.evaluate(()=>{const m=__T.me();m.respT=0;m.alive=false;m.hp=0});await p.keyboard.press('KeyG');await p.waitForTimeout(300);
  await p.evaluate(()=>__T.respawn(__T.me()));await p.waitForTimeout(500);
  o=await own();check(!o.flug&&o.gn===2,'Im Tod gedrückt: nach dem Wiedereinstieg fliegt keine Granate',o);
  // Pause: G drücken, dann weiterspielen
  await p.evaluate(()=>__T.pause(true));await p.keyboard.press('KeyG');await p.waitForTimeout(300);await p.evaluate(()=>__T.pause(false));await p.waitForTimeout(500);
  o=await own();check(!o.flug&&o.gn===2,'In der Pause gedrückt: danach fliegt keine Granate',o);
  // Gegenprobe: im laufenden Spiel wirft G sofort
  await p.keyboard.press('KeyG');await p.waitForTimeout(300);o=await own();check(o.flug&&o.gn===1,'Gegenprobe: im laufenden Spiel wirft G',o);

  console.log('\n5 · Geisterkugeln: jede Wand halbiert den Schaden');
  check(await mode('dm'),'Deathmatch läuft');
  const gh=await p.evaluate(()=>{const G=__T.G();G.admFreeze=true;
    // dicke, ganz hohe Wand suchen, davor und dahinter frei
    const ws=G.map.parts.filter(q=>q.h0<=0&&q.h1>=120).map(q=>q.r).filter(w=>(w[2]>=24&&w[3]>=90)||(w[3]>=24&&w[2]>=90));
    for(const w of ws){const vert=w[3]>=w[2],x0=vert?w[0]-50:w[0]+w[2]/2,y0=vert?w[1]+w[3]/2:w[1]-50,a=vert?0:Math.PI/2,x1=vert?w[0]+w[2]+50:x0,y1=vert?y0:w[1]+w[3]+50;
      if(__T.wallAt(x0,y0,8,40)||__T.wallAt(x1,y1,8,40))continue;const b=__T.ghostShot(a,x0,y0);window.__gb={b,d0:b.dmg,x1,y1,a};return{w,d0:b.dmg}}return null});
  check(!!gh,'Testwand gefunden, Geisterkugel abgefeuert',gh&&gh.w);
  const ghR=await wait(p,()=>{const q=window.__gb;if(!q)return null;const b=q.b;const past=Math.cos(q.a)*(b.x-q.x1)+Math.sin(q.a)*(b.y-q.y1)>0;return past||b.dead?{f:+(b.dmg/q.d0).toFixed(3),dead:!!b.dead,past}:null},3000);
  check(!!ghR&&ghR.past&&Math.abs(ghR.f-.5)<.01,'Nach einer Wand hat die Kugel noch die Hälfte des Schadens',ghR);
  // Zielsuchkopf (1 Stufe): Gegner 2 m vor der Kugel, einmal 0,3 rad (17°) neben der Flugbahn, einmal 0,55 rad (32°).
  // Seit 0.21 sucht die Kugel nur noch bis 0,45 rad (26°) zur Seite, vorher bis 0,6 rad (34°). Die Wartezeit vor dem Lenken ist hier übersprungen.
  const hmR=await p.evaluate(async()=>{const G=__T.G();G.admFreeze=true;const bot=G.players.find(q=>q.bot&&q.alive);if(!bot)return null;
    const raf=()=>new Promise(r=>requestAnimationFrame(()=>r())),[W,H]=__T.WH();
    // freie, ebene Stelle (Boden auf Höhe 0, keine Wand in Kugelhöhe) mit freien Bahnen zu beiden Gegner-Plätzen
    const frei=(x,y)=>x>60&&y>60&&x<W-60&&y<H-60&&!__T.wallAt(x,y,24,40)&&__T.floorAt(x,y,999)===0;let spot=null;
    for(let k=0;k<1500&&!spot;k++){const x=Math.random()*W,y=Math.random()*H,a=Math.random()*6.283;if(!frei(x,y))continue;let ok=true;
      for(let d=0;d<=260&&ok;d+=10)for(const off of[0,.15,.3,.45,.55])if(!frei(x+Math.cos(a+off)*d,y+Math.sin(a+off)*d)){ok=false;break}if(ok)spot={x,y,a}}
    if(!spot)return{frei:false};const res={frei:true};
    for(const[nm,off]of[['innen',.3],['aussen',.55]]){const bx=spot.x+Math.cos(spot.a+off)*200,by=spot.y+Math.sin(spot.a+off)*200;
      Object.assign(bot,{x:bx,y:by,vx:0,vy:0,z:0,fz:0,vz:0});await raf();await raf();const steht=Math.hypot(bot.x-bx,bot.y-by)<4;
      const b=__T.homeShot(spot.a,spot.x,spot.y,1);b.hmT=.2;const a0=Math.atan2(b.vy,b.vx);let n=0,mx=0;
      for(let i=0;i<8;i++){await raf();if(b.dead)break;n++;const t=Math.atan2(b.vy,b.vx)-a0;if(Math.abs(t)>Math.abs(mx))mx=t}
      res[nm]={steht,bilder:n,dreh:+mx.toFixed(4)};b.dead=true;await raf()}
    return res});
  check(!!hmR&&hmR.frei&&hmR.innen.steht&&hmR.innen.bilder>=3&&hmR.innen.dreh>.004,'Zielsuchkopf lenkt zu einem Gegner knapp neben der Flugbahn (17°)',hmR);
  check(!!hmR&&hmR.frei&&hmR.aussen.steht&&hmR.aussen.bilder>=3&&Math.abs(hmR.aussen.dreh)<.001,'… aber nicht mehr zu einem weiter außen (32°, bis 0.20 noch gelenkt)',hmR);
  if(t.errs.length)console.log(t.errs.slice(0,5).join('\n'));
  check(t.errs.length===0,'keine Fehlermeldungen',t.errs.slice(0,3));
  await t.close();

  console.log('\n6 · Am Handy: Granaten-Knopf');
  const h=await L.open({vp:{width:844,height:390},patch:hook,ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1},ls:LS});await L.toMenu(h);
  check(await L.start(h,'dm'),'Deathmatch am Handy läuft');
  await h.p.evaluate(()=>{__T.G().admFreeze=true});
  const gb=await h.p.evaluate(()=>{const b=__T.btns().gren;return{x:Math.round(b.x),y:Math.round(b.y),r:Math.round(b.r)}});
  const fb=await h.p.evaluate(()=>{const b=__T.btns();return Math.round(Math.hypot(b.gren.x-b.fire.x,b.gren.y-b.fire.y)-b.gren.r*1.25-b.fire.r*1.25)});
  check(gb.x+gb.r<=844&&gb.y+gb.r<=390&&fb>0,'Knopf liegt im Bild und berührt den Feuerknopf nicht',{...gb,abstandFeuer:fb});
  await h.p.touchscreen.tap(gb.x,gb.y);
  check(!!await wait(h.p,()=>__T.G().grens.some(g=>g.th&&g.o===__T.me()),2000)&&await h.p.evaluate(()=>__T.me().gn)===1,'Antippen wirft eine Granate');
  if(h.errs.length)console.log(h.errs.slice(0,5).join('\n'));
  check(h.errs.length===0,'keine Fehlermeldungen (Handy)',h.errs.slice(0,3));
  await h.close();done();
})().catch(e=>{console.error(e);process.exit(1)});
