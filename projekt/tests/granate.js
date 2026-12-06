// Wurfgranate (seit 0.21) und abgeschwächte Geisterkugeln. Aufruf: node tests/granate.js
// Geprüft: Taste G wirft, die Anzahl zählt herunter (bei 0 kein Wurf mehr), die Granate fliegt im Bogen und landet,
// sie zündet nach gut 1,7 s und trifft einen Gegner daneben stark, einen selbst schwächer. Nach dem Wiedereinstieg wieder voll.
// Anzahl je Spielart (Deathmatch 2, Klassik 1, Gun Game keine, Zombies jede Welle wieder 2). Warnzeichen am Fadenkreuz.
// Am Handy: eigener Granaten-Knopf. Geisterkugeln: Jede Wand halbiert den Schaden (einmal je Wand).
const L=require('./lib'),{check,done}=L;
const hook=s=>s.replace('window.__T={','window.__T={GN,toMenu:()=>toMenu(),gnMax:()=>gnMax(),respawn:p=>respawn(p),btns:()=>btns(),PMAX,ghostShot:(a,x,y)=>{const p=localPlayers()[0],o=p.st.ghost;p.st.ghost=1;const b=mkBullet(p,a,x,y);p.st.ghost=o;b.h=40;b.vh=0;G.bullets.push(b);return b},wallAt:(x,y,r,h)=>wallAt(x,y,r,h),');
const LS={'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',gfx:'schnell',dmb:1,bots:1,diff:'leicht'})};
const wait=async(p,fn,ms=8000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
(async()=>{
  const t=await L.open({vp:{width:1280,height:720},patch:hook,ls:LS});await L.toMenu(t);const{p}=t;

  console.log('\n1 · Wurfgranate im Deathmatch (Taste G)');
  check(await L.start(t,'dm'),'Deathmatch läuft');
  await p.evaluate(()=>{const G=__T.G();G.admFreeze=true});   // Bots stehen still, damit nichts dazwischenkommt
  check(await p.evaluate(()=>__T.me().gn===2&&__T.gnMax()===2),'Zu Beginn 2 Granaten',await p.evaluate(()=>__T.me().gn));
  await p.evaluate(()=>{__T.me().pt=0});
  await p.keyboard.press('KeyG');
  const g0=await wait(p,()=>{const g=__T.G().grens.find(g=>g.th&&g.o===__T.me());return g?{h:g.h,x:g.x,y:g.y,t:g.t}:null},3000);
  check(!!g0,'G wirft eine Granate',g0);
  check(await p.evaluate(()=>__T.me().gn)===1,'Danach noch 1 Granate');
  // Flugbahn: steigt erst, fällt dann und bleibt am Boden liegen
  const H=[];for(let i=0;i<14;i++){const v=await p.evaluate(()=>{const g=__T.G().grens.find(g=>g.th);return g?{h:Math.round(g.h),x:g.x,y:g.y}:null});if(!v)break;H.push(v);await p.waitForTimeout(80)}
  const hs=H.map(v=>v.h),mx=Math.max(...hs),last=H[H.length-1]||{};
  check(H.length>5&&mx>(g0?g0.h:0)+25&&hs[hs.length-1]<=12,'Fliegt im Bogen (steigt, fällt) und landet',hs.join(' '));
  check(g0&&last.x!=null&&Math.hypot(last.x-g0.x,last.y-g0.y)>60,'Fliegt ein Stück weit',g0&&last.x!=null?Math.round(Math.hypot(last.x-g0.x,last.y-g0.y)):null);
  // Gegner neben die gelandete Granate stellen → Knall nach gut 1,7 s trifft ihn stark
  const bot=await p.evaluate(()=>{const G=__T.G(),g=G.grens.find(g=>g.th),b=G.players.find(q=>q.bot&&q.alive);if(!g||!b)return null;b.x=g.x+12;b.y=g.y;b.vx=b.vy=0;return{hp:b.hp,i:b.i,t:g.t}});
  const knall=await wait(p,()=>!__T.G().grens.some(g=>g.th),4000);
  const hpB=await p.evaluate(i=>{const b=__T.G().players.find(q=>q.i===i);return b?{hp:Math.round(b.hp),alive:b.alive}:null},bot&&bot.i);
  check(!!knall&&!!bot&&bot.t>.3,'Zündet erst nach einer Weile (nicht sofort beim Landen)',bot&&bot.t.toFixed(2)+' s Rest');
  check(!!hpB&&(!hpB.alive||bot.hp-hpB.hp>=50),'Knall trifft den Gegner daneben stark (Schaden in der Mitte 70)',{vorher:bot&&bot.hp,nachher:hpB});

  console.log('\n2 · Eigene Granate, leer, Wiedereinstieg, Warnzeichen');
  await p.evaluate(()=>{const m=__T.me();m.pt=-__T.PMAX;m.hp=m.st.maxHp});await p.waitForTimeout(900);   // Wartezeit zwischen zwei Würfen ist vorbei
  await p.keyboard.press('KeyG');
  check(await wait(p,()=>__T.G().grens.some(g=>g.th),2000)&&await p.evaluate(()=>__T.me().gn)===0,'Zweite Granate geworfen (kurz, Blick nach unten), jetzt 0');
  await p.waitForTimeout(650);
  // Warnzeichen: rotes Zeichen über dem Fadenkreuz (die Granate liegt genau vor einem)
  const warn=await p.evaluate(()=>{const c=document.querySelector('#ui'),x=c.getContext('2d'),k=c.width/innerWidth,R=Math.min(innerWidth,innerHeight)*.17,cx=innerWidth/2,cy=innerHeight/2-R;let red=0;
    for(let dx=-12;dx<=12;dx+=3)for(let dy=-12;dy<=12;dy+=3){const d=x.getImageData(Math.round((cx+dx)*k),Math.round((cy+dy)*k),1,1).data;if(d[3]>40&&d[0]>200&&d[1]<120&&d[2]<110)red++}return red});
  check(warn>=4,'Warnzeichen am Fadenkreuz zeigt zur scharfen Granate',warn+' rote Punkte');
  const self=await p.evaluate(()=>{const m=__T.me(),g=__T.G().grens.find(g=>g.th);if(!g)return null;m.x=g.x;m.y=g.y;m.vx=m.vy=0;return m.hp});
  await wait(p,()=>!__T.G().grens.some(g=>g.th),4000);
  const selfN=await p.evaluate(()=>Math.round(__T.me().hp));
  check(self!=null&&self-selfN>=15&&self-selfN<=30,'Eigene Granate trifft einen selbst schwächer (35 %)',{vorher:self,nachher:selfN});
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

  console.log('\n4 · Geisterkugeln: jede Wand halbiert den Schaden');
  check(await mode('dm'),'Deathmatch läuft');
  const gh=await p.evaluate(()=>{const G=__T.G();G.admFreeze=true;
    // dicke, ganz hohe Wand suchen, davor und dahinter frei
    const ws=G.map.parts.filter(q=>q.h0<=0&&q.h1>=120).map(q=>q.r).filter(w=>(w[2]>=24&&w[3]>=90)||(w[3]>=24&&w[2]>=90));
    for(const w of ws){const vert=w[3]>=w[2],x0=vert?w[0]-50:w[0]+w[2]/2,y0=vert?w[1]+w[3]/2:w[1]-50,a=vert?0:Math.PI/2,x1=vert?w[0]+w[2]+50:x0,y1=vert?y0:w[1]+w[3]+50;
      if(__T.wallAt(x0,y0,8,40)||__T.wallAt(x1,y1,8,40))continue;const b=__T.ghostShot(a,x0,y0);window.__gb={b,d0:b.dmg,x1,y1,a};return{w,d0:b.dmg}}return null});
  check(!!gh,'Testwand gefunden, Geisterkugel abgefeuert',gh&&gh.w);
  const ghR=await wait(p,()=>{const q=window.__gb;if(!q)return null;const b=q.b;const past=Math.cos(q.a)*(b.x-q.x1)+Math.sin(q.a)*(b.y-q.y1)>0;return past||b.dead?{f:+(b.dmg/q.d0).toFixed(3),dead:!!b.dead,past}:null},3000);
  check(!!ghR&&ghR.past&&Math.abs(ghR.f-.5)<.01,'Nach einer Wand hat die Kugel noch die Hälfte des Schadens',ghR);
  if(t.errs.length)console.log(t.errs.slice(0,5).join('\n'));
  check(t.errs.length===0,'keine Fehlermeldungen',t.errs.slice(0,3));
  await t.close();

  console.log('\n5 · Am Handy: Granaten-Knopf');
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
