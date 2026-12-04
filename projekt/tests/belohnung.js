// Tests für Belohnungen: Coins im Einzelspieler, Zombies-Belohnung und die Wochenliga (Ranked).
// Aufruf: node tests/belohnung.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
// Wochennummer wie im Spiel: Wochen beginnen montags (Ortszeit)
const wkNow=()=>{const d=new Date();return Math.floor((Date.UTC(d.getFullYear(),d.getMonth(),d.getDate())-3456e5)/6048e5)};
const OP={mode:'solo',nick:'Benni',gfx:'schnell',diff:'normal'};
const save=(o,fr)=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:5000,day:'x',coins:1000,gems:10,st:{matches:3}},o)),'blechduell-opt':JSON.stringify(OP),'blechduell-friends':JSON.stringify(fr||[])});
(async()=>{
  console.log('18 · Coins: Einzelspieler bringt weniger');
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'dm'),'Deathmatch startet');
   const a=await t.p.evaluate(()=>{const ms=__T.MS();ms.k=15;ms.r=0;ms.d=3000;const onl=__T.onl(),R=__T.award();return{onl,xp:R.xp,base:R.base,off:R.off,mult:R.mult,soll:Math.round((R.xp*.35+(R.won?40:10))*.2*.5),hint:''}});
   check(a.onl===false&&a.off===true,'Match gegen Bots zählt als Einzelspieler',{online:a.onl});
   check(a.xp===685&&a.base===a.soll&&a.base<=30,'Halbe Match-Coins (XP bleiben gleich)',a);
   await t.close()}
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'zm'),'Zombies startet');
   // Werte eines Spiels bis Runde 12 (263 Abschüsse, rund 124.000 Schaden): früher über 17.000 XP und 1.200 Coins
   const z=await t.p.evaluate(()=>{const ms=__T.MS();ms.k=263;ms.r=11;ms.d=123710;const R=__T.award();return{xp:R.xp,base:R.base,off:R.off}});
   check(z.xp>2500&&z.xp<6000&&z.base>60&&z.base<250,'Zombies-Belohnung steht im Verhältnis zu einem normalen Match',z);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n19 · Wochenliga');
  const W=wkNow(),FR=[{c:'AAAAAA',n:'Kalle',lv:12,rk:2,wr:[W,640,W-1,1210]},{c:'BBBBBB',n:'Mia',lv:30,rk:5,wr:[W-1,300,0,0]}];
  {const t=await L.open({ls:save({rr:1500,rrWk:W-1},FR)});await L.toMenu(t);
   const r=await wait(t.p,()=>document.querySelector('#wkEnd').classList.contains('on')&&{coins:__T.PROG.coins,gems:__T.gems(),m:(__T.PROG.boxes||{}).m|0,rr:__T.PROG.rr,e:__T.PROG.wkEnd,txt:document.querySelector('#wkH').innerText},6000);
   check(r&&r.e.pl===1&&r.coins>=5000&&r.gems===40&&r.m===1,'Vorwoche auf Platz 1: 4.000 Coins, 30 Juwelen und eine Mega-Kiste',r&&{platz:r.e.pl,coins:r.coins,juwelen:r.gems,mega:r.m});
   check(r&&r.rr===0,'Neue Woche beginnt bei 0 RP',r&&r.rr);
   check(r&&r.e.top.length===3&&r.e.top[0][2]===1&&r.e.top.some(x=>x[0]==='Kalle'&&x[1]===1210),'Abschluss-Fenster zeigt die besten drei – auch den Freund mit seinem Vorwochen-Stand',r&&r.e.top);
   await t.p.evaluate(()=>document.querySelector('#wkOk').click());await t.p.waitForTimeout(300);
   await t.p.reload();await t.p.waitForTimeout(2500);await L.toMenu(t);await t.p.waitForTimeout(2600); // 2,5 s wie überall: Bei 0,6 s war der Startbildschirm unter Last noch nicht bereit, der Tastendruck ging ins Leere
   const again=await t.p.evaluate(()=>({pop:document.querySelector('#wkEnd').classList.contains('on'),coins:__T.PROG.coins}));
   check(!again.pop&&again.coins===r.coins,'Belohnung gibt es nur einmal (nach Neuladen kein zweites Fenster)',again);
   // Liga-Reiter
   await t.p.evaluate(()=>{__T.PROG.rr=820;document.querySelector('#prof').click()});await t.p.waitForTimeout(200);await t.p.click('#progTabs [data-v=week]');await t.p.waitForTimeout(300);
   const tab=await t.p.evaluate(()=>({on:document.querySelector('#progTabs [data-v=week]').classList.contains('on'),rows:[...document.querySelectorAll('.wkt tbody tr')].map(r=>[r.children[2].innerText.replace(/\s+/g,' ').trim(),+r.children[3].innerText]),prizes:document.querySelectorAll('.wkp').length}));
   const rr=tab.rows.map(r=>r[1]);
   check(tab.on,'Der gewählte Reiter bleibt markiert');
   check(tab.prizes===3&&tab.rows.length>=19&&rr.every((v,i)=>!i||v<=rr[i-1]),'Liga-Tabelle: drei Preise, absteigend sortiert',{zeilen:tab.rows.length});
   check(tab.rows.some(r=>/^Benni/.test(r[0])&&r[1]===820)&&tab.rows.some(r=>r[0]==='Kalle'&&r[1]===640)&&!tab.rows.some(r=>/^Mia/.test(r[0])),'Ich und Freunde mit Punkten aus dieser Woche stehen drin, alte Stände nicht',tab.rows.slice(0,4));
   check(tab.rows.filter(r=>/ Bot$/i.test(r[0])).length===17,'Roboter-Rivalen sind als „Bot“ markiert',tab.rows.filter(r=>/ Bot$/i.test(r[0])).length);
   const bots=await t.p.evaluate(()=>{const w=__T.wk.no(),a=__T.wk.bots(w,.3),b=__T.wk.bots(w,.7),c=__T.wk.bots(w,1),c2=__T.wk.bots(w,1),n=__T.wk.bots(w+1,1);return{mono:a.every((x,i)=>x.rr<=b[i].rr&&b[i].rr<=c[i].rr),same:JSON.stringify(c)===JSON.stringify(c2),neu:JSON.stringify(c)!==JSON.stringify(n),top:c.map(x=>x.rr).sort((x,y)=>y-x).slice(0,3)}});
   check(bots.mono&&bots.same&&bots.neu,'Rivalen: Punkte wachsen über die Woche, sind für alle gleich und jede Woche anders',bots);
   check(bots.top[0]<=1300&&bots.top[2]>=850,'Endstand der besten Rivalen liegt in erreichbarer Höhe',bots.top);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  {const t=await L.open({ls:save({rr:300,rrWk:W-1},FR)});await L.toMenu(t);
   const r=await wait(t.p,()=>document.querySelector('#wkEnd').classList.contains('on')&&{coins:__T.PROG.coins,gems:__T.gems(),rr:__T.PROG.rr,pl:__T.PROG.wkEnd.pl},6000);
   check(r&&r.pl>3&&r.coins<1100&&r.gems===10&&r.rr===0,'Vorwoche auf Platz 4 oder schlechter: keine Belohnung, trotzdem Neustart bei 0',r);await t.close()}
  {const t=await L.open({ls:save({rr:900})});await L.toMenu(t);await t.p.waitForTimeout(700);
   const r=await t.p.evaluate(()=>({rr:__T.PROG.rr,e:__T.PROG.wkEnd||null,wk:__T.PROG.rrWk===__T.wk.no()}));
   check(r.rr===0&&!r.e&&r.wk,'Alter Spielstand (Monats-System): startet ohne Fehlalarm in der Wochenliga',r);await t.close()}
  {const t=await L.open({ls:save({rr:420,rrWk:W})});await L.toMenu(t);await t.p.waitForTimeout(700);
   check(await t.p.evaluate(()=>__T.PROG.rr===420&&!__T.PROG.wkEnd),'In der laufenden Woche bleiben die Punkte erhalten');
   // Gewertetes Match: Sieg bringt RP
   await t.p.evaluate(()=>{__T.opt.rk=1});check(await L.start(t,'dm'),'Gewertetes Deathmatch startet');
   const g=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();me.score=20;me.kills=20;for(const p of G.players)if(p!==me)p.score=3;const b=__T.PROG.rr,r=__T.rkRes(me,true);return{ranked:G.ranked,vor:b,nach:__T.PROG.rr,d:r&&r.d}});
   check(g.ranked&&g.nach>g.vor&&g.d>=40&&g.d<=60,'Sieg im gewerteten Match bringt RP (ohne Online-Bonus)',g);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n20 · Kisten öffnen in 3D');
  {const t=await L.open({ls:save({boxes:{b:2}})});await L.toMenu(t);await t.p.waitForTimeout(500);
   const IT=[{k:'c',v:90},{k:'gem',v:5},{k:'i',t:'h',i:5},{k:'i',t:'w',i:31},{k:'i',t:'s',i:17}];
   const st=()=>t.p.evaluate(()=>{const B=__T.B3(),X=__T.BX(),S=B.S||{};let me=0;if(B.it)B.it.a.g.traverse(o=>{if(o.isMesh)me++});return{on:B.on,ph:X.ph,idx:X.idx,d3:document.querySelector('#box').classList.contains('d3'),box:document.querySelector('#box').classList.contains('on'),body:document.body.classList.contains('bx3'),
     menu:getComputedStyle(document.querySelector('#menu')).visibility,crate:!!(B.a&&B.a.g.parent),land:S.land|0,y:S.y,lid:+(S.lid||0).toFixed(2),item:me,kids:B.a&&B.a.g.parent?B.a.g.parent.children.length:(window.__sc?window.__sc.children.length:-1),lab:document.querySelector('#bxFr').innerText.replace(/\s+/g,' ').trim(),sum:document.querySelectorAll('#bxSum .bxs').length}});
   await t.p.evaluate(IT=>__T.openBox('b',IT),IT);await t.p.waitForTimeout(250);const a=await st();await t.p.evaluate(()=>{window.__sc=__T.B3().a.g.parent});
   check(a.on&&a.d3&&a.box&&a.body&&a.crate&&a.menu==='hidden','Kiste steht als 3D-Modell im Ausstellungsraum, das Menü ist dahinter ausgeblendet',a);
   const idle=await wait(t.p,()=>__T.BX().ph==='idle'&&__T.B3().S.land===1,6000);check(!!idle,'Kiste landet und wartet auf das Antippen');
   for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(350)}
   const rev=await wait(t.p,()=>__T.BX().ph==='rev'&&__T.B3().it&&__T.B3().S.lid>1.8,8000);const b=await st();
   check(!!rev&&b.lid>1.8&&b.idx===0&&b.item>0,'Dreimal tippen: Deckel springt auf, das erste Beutestück steigt als 3D-Modell heraus',{deckel:b.lid,teile:b.item,ph:b.ph});
   const seen=[b.item];const labs=[];
   for(let i=1;i<IT.length;i++){await t.p.waitForTimeout(520);await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(650);const s=await st();seen.push(s.item);labs.push(s.lab)}
   check(seen.every(n=>n>0)&&labs.some(l=>/Haifischmaul/.test(l))&&labs.some(l=>/Bärenohren/.test(l)),'Münzen, Juwelen, Hut, Waffenskin und Skin erscheinen jeweils als eigenes Modell mit Namensschild',{teile:seen,schilder:labs});
   await t.p.waitForTimeout(520);await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(700);const s=await st();
   check(s.ph==='sum'&&s.sum===IT.length&&s.item===0,'Danach die Übersicht „Deine Beute“ mit allen fünf Stücken',{ph:s.ph,n:s.sum});
   const own=await t.p.evaluate(()=>({s:(__T.PROG.own.s||[]).includes(17),w:(__T.PROG.own.w||[]).includes(31),h:(__T.PROG.own.h||[]).includes(5),coins:__T.PROG.coins,gems:__T.gems()}));
   check(own.s&&own.w&&own.h&&own.coins>=1090&&own.coins<=1150&&own.gems===15,'Die Beute ist gutgeschrieben',own);
   // Nächste Kiste direkt hinterher, dann schließen
   await t.p.click('#bxMore');await t.p.waitForTimeout(400);const m=await st();check(m.on&&m.crate&&(m.ph==='drop'||m.ph==='idle'),'„Nächste Kiste öffnen“ stellt eine neue Kiste auf',{ph:m.ph});
   await wait(t.p,()=>__T.BX().ph==='idle',6000);for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(300)}
   await wait(t.p,()=>__T.BX().ph==='rev',8000);for(let i=0;i<8;i++){if(await t.p.evaluate(()=>__T.BX().ph==='sum'))break;await t.p.waitForTimeout(520);await t.p.evaluate(()=>__T.bxTap())}
   await t.p.waitForTimeout(500);const k1=await t.p.evaluate(()=>window.__sc.children.length);await t.p.click('#bxDone');await t.p.waitForTimeout(500);const z=await st();
   const k0=await t.p.evaluate(()=>window.__sc.children.length);
   await t.p.evaluate(IT=>__T.openBox('m',IT),IT.slice(0,1));await t.p.waitForTimeout(900);await t.p.evaluate(()=>{document.querySelector('#box').classList.remove('on')});await t.p.waitForTimeout(500);
   const k2=await t.p.evaluate(()=>({n:window.__sc.children.length,on:__T.B3().on,body:document.body.classList.contains('bx3')}));
   check(!z.on&&!z.body&&!z.box&&z.menu==='visible'&&k0<k1,'„Weiter“ räumt die Kiste weg und zeigt das Menü wieder',{on:z.on,menu:z.menu,vorher:k1,nachher:k0});
   check(k2.n===k0&&!k2.on&&!k2.body,'Nach dem Schließen bleibt nichts im Ausstellungsraum zurück (auch wenn das Fenster ohne „Weiter“ verschwindet)',{k0,k2});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'dm'),'Deathmatch startet');await t.p.waitForTimeout(600);
   await t.p.evaluate(()=>__T.openBox('g',[{k:'c',v:50},{k:'i',t:'t',i:3}]));await wait(t.p,()=>__T.BX().ph==='idle',6000);
   for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(300)}await wait(t.p,()=>__T.BX().ph==='rev',8000);
   for(let i=0;i<5;i++){if(await t.p.evaluate(()=>__T.BX().ph==='sum'))break;await t.p.waitForTimeout(520);await t.p.evaluate(()=>__T.bxTap())}
   const a=await t.p.evaluate(()=>({ph:__T.BX().ph,on:__T.B3().on}));await t.p.click('#bxDone');await t.p.waitForTimeout(600);
   const b=await t.p.evaluate(()=>({on:__T.B3().on,st:__T.G().state,gm:__T.G().gm,pl:__T.G().players.length}));
   check(a.ph==='sum'&&a.on&&!b.on&&b.gm==='dm'&&b.pl>1,'Kiste lässt sich auch während eines Matches öffnen (z. B. vom Ergebnis-Bildschirm), danach läuft das Spiel weiter',{a,b});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  console.log('\n21 · Kisten 3.0: legendäre Kiste kündigt sich an, kein Konfetti, Töne auch im Menü');
  {const t=await L.open({patch:s=>s.replace('window.__T={','window.__T={CATS,CATL,rarOf,SND,BXCHG,'),ls:save({})});await L.toMenu(t);await t.p.waitForTimeout(500);
   const such=ra=>t.p.evaluate(ra=>{for(const c of __T.CATS){const l=__T.CATL[c.k]();for(let i=1;i<l.length;i++)if(__T.rarOf(c.k,i)===ra&&!(l[i]&&l[i].bp))return{k:'i',t:c.k,i}}return null},ra);
   const leg=await such('l'),sel=await such('r');
   const z=()=>t.p.evaluate(()=>{const b=document.querySelector('#box'),c=b.classList,X=__T.BX(),S=__T.B3().S||{};return{ph:X.ph,lg1:c.contains('lg1'),lg2:c.contains('lg2'),chg:c.contains('chg'),lgo:c.contains('lgo'),leg:c.contains('leg'),hv:+(S.hv||0).toFixed(3),sp:+(S.sp||0).toFixed(2),lid:+(S.lid||0).toFixed(2),
     hint:document.querySelector('#bxH').textContent,gold:b.style.getPropertyValue('--rc')==='#ffb02e',dunkel:+(+getComputedStyle(document.querySelector('.bxdark')).opacity).toFixed(2),strahlen:+(+getComputedStyle(document.querySelector('.bxrays')).opacity).toFixed(2),
     schild:document.querySelector('#bxFr').innerText.replace(/\s+/g,' ').trim(),slam:document.querySelector('#bxSlam').textContent,funken:X.parts.filter(p=>p.u).length,ringe:X.parts.filter(p=>p.rg).length,konfetti:X.parts.filter(p=>p.cf).length}});
   // Töne mitzählen. Im Menü läuft im Hintergrund ein Demo-Match – die Kisten-Töne müssen trotzdem erzeugt werden.
   await t.p.mouse.click(5,5);await t.p.waitForTimeout(300);
   const ton=await t.p.evaluate(()=>{window.__snd=[];for(const k in __T.SND){const f=__T.SND[k];__T.SND[k]=function(){window.__snd.push(k);return f.apply(this,arguments)}}return __T.G().mode});
   const tap=()=>t.p.evaluate(()=>__T.bxTap());const konf=[];
   await t.p.evaluate(IT=>__T.openBox('m',IT),[{k:'c',v:120},leg]);await wait(t.p,()=>__T.BX().ph==='idle',6000);const a0=await z();konf.push(a0.konfetti);
   check(!!leg&&!a0.lg1&&!a0.gold&&a0.dunkel<.05,'Legendäre Kiste sieht nach dem Landen noch normal aus',{gold:a0.gold,dunkel:a0.dunkel});
   const zuck=await wait(t.p,()=>window.__snd.includes('bxrat')&&__T.BX().parts.some(p=>p.u),6000);check(!!zuck,'… zuckt aber von selbst und lässt Goldfunken heraus (erste Vorahnung, noch vor dem Antippen)');
   await tap();await t.p.waitForTimeout(1200);const a1=await z();konf.push(a1.konfetti);
   check(a1.lg1&&a1.gold&&a1.dunkel>.4&&/rumpelt/.test(a1.hint),'1. Tippen: Licht schlägt in Gold um, der Raum wird dunkler',{gold:a1.gold,dunkel:a1.dunkel,hint:a1.hint});
   await tap();await t.p.waitForTimeout(1300);const a2=await z();konf.push(a2.konfetti);
   check(a2.lg2&&a2.dunkel>.7&&a2.hv>.02&&a2.strahlen>.1,'2. Tippen: noch dunkler, goldene Strahlen, die Kiste hebt ab',{dunkel:a2.dunkel,schwebt:a2.hv,strahlen:a2.strahlen,hint:a2.hint});
   const t3=Date.now();await tap();await t.p.waitForTimeout(1100);const a3=await z();konf.push(a3.konfetti);
   check(a3.ph==='chg'&&a3.chg&&a3.sp>2&&a3.hv>.1&&a3.lid<1.2&&/LEGEND/.test(a3.hint),'3. Tippen: Die Kiste springt nicht sofort auf – sie lädt sich auf (schwebt höher, dreht sich, Deckel klappert)',{ph:a3.ph,dreht:a3.sp,schwebt:a3.hv,deckel:a3.lid,hint:a3.hint});
   await tap();await tap();const a3b=await z();check(a3b.ph==='chg','Tippen während des Aufladens überspringt nichts',a3b.ph);
   const auf=await wait(t.p,()=>__T.BX().ph==='open'&&__T.BX().parts.some(p=>p.rg),5000);const dauer=Date.now()-t3;const a4=await z();konf.push(a4.konfetti);
   check(!!auf&&a4.lgo&&!a4.chg&&dauer>1700,'Dann der große Knall: Deckel fliegt auf, Druckwellen',{nachMs:dauer,ringe:a4.ringe});
   await wait(t.p,()=>__T.BX().ph==='rev',5000);await t.p.waitForTimeout(1400);const a5=await z();konf.push(a5.konfetti);
   check(/^\+120 Münzen$/i.test(a5.schild),'Namensschild der Münzen: zählt hoch bis „+120 Münzen“',a5.schild);
   await tap();await t.p.waitForTimeout(450);const a6=await z();await t.p.waitForTimeout(1200);const a7=await z();konf.push(a7.konfetti);
   check(!a6.leg&&a7.leg&&a7.slam==='LEGENDÄR!'&&/legendär/i.test(a7.schild)&&a7.funken>3,'Das legendäre Stück steigt langsamer auf; Schriftzug und Goldfunken kommen erst, wenn es oben ist',{frueh:a6.leg,spaet:a7.leg,schild:a7.schild,funken:a7.funken});
   await t.p.waitForTimeout(400);await tap();await t.p.waitForTimeout(900);
   const su=await t.p.evaluate(()=>({ph:__T.BX().ph,kacheln:[...document.querySelectorAll('#bxSum .bxs')].map(e=>e.innerText.replace(/\s+/g,' ').trim()),band:[...document.querySelectorAll('#bxSum .bxsr')].map(e=>e.textContent),leg:document.querySelectorAll('#bxSum .bxs.r-l').length,
     passt:(()=>{const d=document.querySelector('#bxDone').getBoundingClientRect();return[...document.querySelectorAll('#bxSum .bxs')].every(e=>{const r=e.getBoundingClientRect();return r.top>=0&&r.bottom<=d.top+2&&r.left>=0&&r.right<=innerWidth})})()}));
   check(su.ph==='sum'&&su.kacheln.length===2&&/\+120/.test(su.kacheln[0])&&su.band[0]==='Münzen'&&su.band[1]==='Legendär'&&su.leg===1&&su.passt,'Übersicht „Deine Beute“: Kacheln mit Farbband, alles im Bild und über dem Knopf',su);
   check(konf.every(n=>n===0),'Kein Konfetti mehr – in keinem Abschnitt',konf);
   const snd=await t.p.evaluate(()=>window.__snd);
   check(ton==='demo'&&['bxtap','bxrat','bxomen','bxrise','bxlegopen','bxrev'].every(k=>snd.includes(k)),'Die Kisten-Töne werden auch im Menü erzeugt (vorher blieb das Öffnen dort stumm)',[...new Set(snd)]);
   // Gegenprobe: eine gewöhnliche Kiste öffnet sofort und bleibt ohne die goldene Vorahnung
   await t.p.click('#bxDone');await t.p.waitForTimeout(500);await t.p.evaluate(()=>{window.__snd=[]});
   await t.p.evaluate(IT=>__T.openBox('b',IT),[{k:'c',v:60},sel]);await wait(t.p,()=>__T.BX().ph==='idle',6000);await t.p.waitForTimeout(2600);
   const b0=await z();for(let i=0;i<3;i++){await tap();await t.p.waitForTimeout(250)}const b1=await z();const snd2=await t.p.evaluate(()=>window.__snd);
   check(!b0.gold&&b0.funken===0&&(b1.ph==='open'||b1.ph==='rev')&&!b1.lg1&&!b1.chg&&b1.dunkel<.05&&!snd2.includes('bxrat')&&!snd2.includes('bxrise'),'Gewöhnliche Kiste: kein Zucken, kein Gold, springt beim dritten Tippen sofort auf',{ph:b1.ph,dunkel:b1.dunkel,toene:[...new Set(snd2)]});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  L.done()
})().catch(e=>{console.error(e);process.exit(1)});
