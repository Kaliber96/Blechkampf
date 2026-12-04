// Spielregeln, die sich zuletzt geändert haben: Blitz (Munition, Schadenszählung), Pump, Wunderkiste, Sprache, Zielknopf, Admin-Konto.
const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
(async()=>{
  console.log('\n14 · Blitz');
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await L.start(t,'bz'),'Blitz startet');
   const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),bot=G.players.find(p=>p!==me&&p.alive);me.spT=0;bot.spT=0;me.ammo=1;me.rl=0;const hp=bot.hp,d0=__T.MS().d,k0=me.score;__T.hurt(bot,10,me,{});
     return{dead:!bot.alive,ammo:me.ammo,mag:me.st.mag,dmg:__T.MS().d-d0,hp,score:me.score-k0,dmgR:me.dmgR}});
   check(r.dead&&r.score>=1,'Ein Treffer reicht (One-Shot bleibt)',r);
   check(r.ammo===1&&r.mag>1,'Nach dem Abschuss ist das Magazin NICHT automatisch voll',{ammo:r.ammo,mag:r.mag});
   check(r.dmg===r.hp&&r.dmg<=200,'Gezählter Schaden = abgezogene Lebenspunkte (nicht 99999)',{gezählt:r.dmg,leben:r.hp});
   // Belohnung für 25 Abschüsse: nur noch in normaler Größenordnung
   const aw=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();for(let i=0;i<24;i++){const bot=G.players.find(p=>p!==me&&p.alive);if(!bot)break;bot.spT=0;__T.hurt(bot,10,me,{});for(const p of G.players)if(p!==me&&!p.alive){p.alive=true;p.hp=p.st.maxHp;p.spT=0}}const ms=__T.MS(),c0=__T.PROG.coins,x0=__T.PROG.xp,a=__T.award();return{d:ms.d,k:ms.k,xp:a&&a.xp,coins:a&&a.coins,dc:__T.PROG.coins-c0}});
   check(aw.xp>0&&aw.xp<3000&&aw.d<=5200,'Match-Belohnung im Blitz bleibt im Rahmen',aw);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n15 · Pump');
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();__T.setWp(me,[3,0,0,0,0,0,0,0]);me.aim=.4;me.pt=0;me.sprV=0;me.z=0;me.cr=false;me.ads=false;const sets=[];
     for(let n=0;n<12;n++){G.bullets.length=0;__T.shoot(me);const B=G.bullets.slice();sets.push(B.map(b=>{const a=Math.atan2(b.vy,b.vx)-me.aim,sp=Math.hypot(b.vx,b.vy);return{a,v:Math.atan2(b.vh,sp),fo:b.fo,r:b.r}}))}
     const b=G.bullets[0],at=d=>{const o=Object.assign({},b,{x:b.sx+d,y:b.sy});return __T.bDmg(o)/b.dmg};const fan=(()=>{__T.setWp(me,[0,0,0,0,0,0,0,0]);me.st.count=4;me.st.spread=.39;G.bullets.length=0;__T.shoot(me);const B=G.bullets.map(b=>Math.atan2(b.vy,b.vx)-me.aim);G.bullets.length=0;return Math.max(...B)-Math.min(...B)})();
     return{n:sets.map(s=>s.length),maxA:Math.max(...sets.flat().map(x=>Math.abs(x.a))),maxV:Math.max(...sets.flat().map(x=>Math.abs(x.v))),minR:Math.min(...sets.map(s=>Math.max(...s.map(x=>Math.hypot(x.a,x.v))))),fo:sets.flat().every(x=>x.fo===1),dmg:b.dmg,f:[at(40),at(150),at(220),at(385),at(900)],mr:b.mr,fan}});
   check(r.n.every(n=>n===8),'8 Schrotkugeln pro Schuss',r.n.slice(0,3));
   check(r.maxA<=.0705&&r.maxV<=.06&&r.minR>.02,'Enge Garbe: höchstens 4° zur Seite, mit Höhenstreuung, nicht alle auf einem Punkt',{seite:+r.maxA.toFixed(3),höhe:+r.maxV.toFixed(3),min:+r.minR.toFixed(3)});
   check(r.fo&&Math.abs(r.f[0]-1.3)<1e-6&&r.f[1]<1.3&&r.f[1]>1&&Math.abs(r.f[2]-1)<1e-6&&Math.abs(r.f[3]-.4)<.02&&r.f[4]>=.4,'Schaden: nah +30 %, mittel normal, am Ende der Reichweite 40 %',r.f.map(x=>+x.toFixed(2)));
   check(r.dmg*8*1.3>=100&&r.dmg*8<100,'Aus nächster Nähe reicht ein Volltreffer für 100 Leben, sonst nicht',{proKugel:r.dmg});
   check(r.fan>1,'Der Perk-Fächer anderer Waffen ist unverändert breit',+r.fan.toFixed(2));
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n16 · Zombies: Wunderkiste');
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await L.start(t,'zm'),'Zombies startet');
   const use=()=>t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),s=G.zm.st.find(s=>s.t==='box');me.x=s.x;me.y=s.y+60;me.hp=me.st.maxHp;__T.zm.Use(me);return{pts:me.pts,zw:me.zw.slice(),box:{t:G.zm.box.t,ot:G.zm.box.ot,oi:G.zm.box.oi,wi:G.zm.box.wi},i:me.i}});
   await t.p.evaluate(()=>{__T.me().pts=5000;__T.G().zombies.length=0;__T.G().zm.toSpawn=0;__T.G().zm.brk=999});
   const a=await use();check(a.pts===4050&&a.box.t>0&&a.box.oi===a.i,'Kiste kostet 950 und würfelt',a);
   const off=await wait(t.p,()=>{const b=__T.G().zm.box;__T.me().hp=__T.me().st.maxHp;return b.ot>0?{ot:b.ot,wi:b.wi,zw:__T.me().zw.slice()}:null},12000);
   check(!!off&&off.ot>8&&!off.zw.includes(off.wi)&&off.zw.length===a.zw.length,'Danach liegt die Waffe bereit – sie ist NICHT automatisch im Inventar',off);
   await t.p.waitForTimeout(500);const b=await use();
   check(b.zw.includes(off.wi)&&b.box.ot===0&&b.pts===4050,'Mit E wird sie aufgenommen (kostet nichts extra)',b);
   // zweiter Kauf: liegen lassen → nach Ablauf weg
   const c=await use();check(c.pts===3100&&c.box.t>0,'Zweiter Kauf würfelt wieder',c.box);
   const off2=await wait(t.p,()=>{const b=__T.G().zm.box;__T.me().hp=__T.me().st.maxHp;return b.ot>0?{wi:b.wi}:null},12000);
   await t.p.evaluate(()=>{__T.G().zm.box.ot=.4});
   const gone=await wait(t.p,()=>{const b=__T.G().zm.box;return!(b.ot>0)&&b.oi===-1?{zw:__T.me().zw.slice()}:null},6000);
   check(!!gone&&!!off2&&!gone.zw.includes(off2.wi),'Nach 10 Sekunden verschwindet die Waffe wieder',gone);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n17 · Sprache, Zielknopf, Admin-Konto');
  {const t=await L.open({vp:{width:844,height:390},ctx:{hasTouch:true,isMobile:true},ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify({...OP,lang:'de'})}});await L.toMenu(t);
   const txt=()=>t.p.evaluate(()=>['#menu','#settings','#net','#friends'].map(s=>document.querySelector(s).textContent.replace(/\s+/g,' ')).join('|'));
   const de=await txt();await t.p.evaluate(()=>__T.lang('en'));await t.p.waitForTimeout(300);const en=await txt();await t.p.evaluate(()=>__T.lang('de'));await t.p.waitForTimeout(300);const de2=await txt();
   check(en!==de&&/Settings|Friends|Play/.test(en),'Englisch schaltet um');
   const diff=(()=>{for(let i=0;i<Math.max(de.length,de2.length);i++)if(de[i]!==de2[i])return de2.slice(Math.max(0,i-30),i+40);return''})();
   check(de2===de,'Zurück auf Deutsch: alle Texte wieder deutsch',diff);
   // per Klick im Einstellungsfenster (so wie der Spieler es macht)
   await t.p.evaluate(()=>{document.querySelector('[data-k="lang"] [data-v="en"]').click();document.querySelector('[data-k="lang"] [data-v="de"]').click()});await t.p.waitForTimeout(300);
   check(await txt()===de,'… auch über die Knöpfe in den Einstellungen');
   // Zielknopf im HUD-Editor
   const h=await t.p.evaluate(()=>{const h=__T.hud(),b=__T.btns();return{ads:h.ads,bx:b.ads&&b.ads.x,by:b.ads&&b.ads.y,r:b.ads&&b.ads.r,w:innerWidth,hh:innerHeight}});
   check(h.ads&&Math.abs(h.bx-h.ads.x*h.w)<1&&h.r>10,'Zielknopf hat eine eigene, gespeicherte Position',h);
   check(await L.start(t,'dm'),'Deathmatch (Handy-Ansicht) startet');
   const m=await t.p.evaluate(()=>{const h=__T.hud();h.ads.x=.3;h.ads.y=.5;h.ads.s=1;const a=__T.adsBtn();return a&&{x:a.x/innerWidth,y:a.y/innerHeight,r:a.r}});
   check(m&&Math.abs(m.x-.3)<.01&&Math.abs(m.y-.5)<.01,'Verschieben/Vergrößern wirkt im Spiel',m);
   await t.p.touchscreen.tap(Math.round(.3*844),Math.round(.5*390));await t.p.waitForTimeout(400);
   check(await t.p.evaluate(()=>__T.me().ads===true),'Tippen auf den verschobenen Knopf schaltet das Zielen ein');
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  {const t=await L.open({https:true,ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await t.p.evaluate(()=>getComputedStyle(document.querySelector('#admOpen')).display==='none'),'Ohne Admin kein Knopf „Admin-Menü öffnen“');
   const msg=await L.code(t,'ABCD');check(/Lobby-Code/.test(msg),'Lobby-Code im falschen Feld: Hinweis, wo er hingehört',msg);
   await L.code(t,L.ADM);
   check(await t.p.evaluate(()=>getComputedStyle(document.querySelector('#admOpen')).display!=='none'&&!!__T.opt.admK),'Mit Admin-Code erscheint der Knopf');
   // Der echte Weg: Einstellungen öffnen, dort „Admin-Menü öffnen“ – das Menü muss VOR den Einstellungen liegen
   await t.p.evaluate(()=>document.querySelector('#toSet').click());await t.p.waitForTimeout(400);
   await t.p.evaluate(()=>document.querySelector('#admOpen').click());await t.p.waitForTimeout(500);
   const vorn=await t.p.evaluate(()=>{const e=document.elementFromPoint(innerWidth/2,innerHeight/2),z=q=>+getComputedStyle(document.querySelector(q)).zIndex;return{set:document.querySelector('#settings').classList.contains('on'),adm:!!(e&&e.closest('#adm')),toast:z('#toast')>z('#adm')&&z('#adm')>z('#settings'),inv:z('#invPop')>z('#settings')}});
   check(vorn.set&&vorn.adm,'Aus den Einstellungen geöffnet liegt das Admin-Menü vorn',vorn);
   check(vorn.toast&&vorn.inv,'Hinweise und Party-Einladungen liegen über den Einstellungen');
   const row=await t.p.evaluate(()=>{const r=document.querySelector('#admAccL .admrow');return r&&{on:document.querySelector('#adm').classList.contains('on'),v:[...r.querySelectorAll('input')].map(i=>+i.value),ist:[__T.PROG.coins,__T.gems(),__T.admAcc().lv]}});
   check(row&&row.on&&row.v.join()===row.ist.join()&&row.ist[0]>=1000,'Reiter „Konten“ zeigt Coins, Juwelen und Level',row);
   await t.p.evaluate(()=>{const r=document.querySelector('#admAccL .admrow'),I=r.querySelectorAll('input');I[0].value='4321';I[1].value='99';I[2].value='17';r.querySelector('button').click()});await t.p.waitForTimeout(300);
   const acc=await t.p.evaluate(()=>({c:__T.PROG.coins,g:__T.gems(),l:__T.admAcc().lv,saved:JSON.parse(localStorage.getItem('blechduell-prog')).coins}));
   check(acc.c===4321&&acc.g===99&&acc.l===17&&acc.saved===4321,'Ändern und Speichern wirkt und wird gesichert',acc);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  done()
})().catch(e=>{console.error(e);process.exit(1)});
