// Tests für Belohnungen: Coins im Einzelspieler, Zombies-Belohnung und die Wochenliga (Ranked).
// Seit 0.35 (Abschnitt 22): Titan-Kiste mit mehr legendären und weniger seltenen Teilen; wer alles besitzt, bekommt als Ersatz viele Juwelen.
//   Mit 0.34 schlagen diese 2 Prüfungen fehl.
// Seit 0.36.1 (Abschnitt 22): Skins und Waffenskins kommen öfter aus der Titan-Kiste. Mit 0.36.0 schlägt diese 1 Prüfung fehl.
// Aufruf: node tests/belohnung.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
// Kiste: wie ein Spieler erst weitertippen, wenn der gezeigte Gewinn aufgedeckt ist. Seit 0.34 zählt ein früherer Tipper nicht mehr (bis 0.33 übersprang er
// den Gewinn). aufgedeckt() liefert 'sum', sobald die Übersicht steht; weiter() tippt einmal, wenn noch ein Gewinn gezeigt wird.
const aufgedeckt=p=>wait(p,()=>{const X=__T.BX();return X.ph==='sum'?'sum':X.ph==='rev'&&document.querySelector('#bxCard').classList.contains('flip')&&performance.now()>(X.rt||0)+470},12000);
const weiter=async p=>{const a=await aufgedeckt(p);if(a&&a!=='sum')await p.evaluate(()=>__T.bxTap());return a};
const durchtippen=async(p,max)=>{for(let i=0;i<max;i++)if(await weiter(p)==='sum')return true;return await aufgedeckt(p)==='sum'};
// Wochennummer wie im Spiel: Wochen beginnen montags (Ortszeit)
const wkNow=()=>{const d=new Date();return Math.floor((Date.UTC(d.getFullYear(),d.getMonth(),d.getDate())-3456e5)/6048e5)};
const OP={mode:'solo',nick:'Benni',gfx:'schnell',diff:'normal'};
const save=(o,fr)=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:5000,day:'x',coins:1000,gems:10,st:{matches:3}},o)),'blechduell-opt':JSON.stringify(OP),'blechduell-friends':JSON.stringify(fr||[])});
(async()=>{
  console.log('18 · Coins: Einzelspieler bringt weniger');
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'dm'),'Deathmatch startet');
   const a=await t.p.evaluate(()=>{const ms=__T.MS();ms.k=15;ms.r=0;ms.d=3000;ms.t=300;const onl=__T.onl(),R=__T.award();return{onl,xp:R.xp,base:R.base,off:R.off,mult:R.mult,med:R.med,cnt:R.cnt,soll:Math.round((R.xp*.35+(R.won?40:10))*.2*.5*(1+[0,0,.15,.3,.5][R.med])),hint:''}});
   check(a.onl===false&&a.off===true,'Match gegen Bots zählt als Einzelspieler',{online:a.onl});
   check(a.xp===685&&a.base===a.soll&&a.base<=30,'Halbe Match-Coins (XP bleiben gleich)',a);
   await t.close()}
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'zm'),'Zombies startet');
   // Werte eines Spiels bis Runde 12 (263 Abschüsse, rund 124.000 Schaden): früher über 17.000 XP und 1.200 Coins
   const z=await t.p.evaluate(()=>{const ms=__T.MS();ms.k=263;ms.r=11;ms.d=123710;ms.t=1200;const R=__T.award();return{xp:R.xp,base:R.base,off:R.off}});
   check(z.xp>2500&&z.xp<6000&&z.base>60&&z.base<250,'Zombies-Belohnung steht im Verhältnis zu einem normalen Match',z);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n19 · Wochenliga');
  const W=wkNow(),FR=[{c:'AAAAAA',n:'Kalle',lv:12,rk:2,wr:[W,640,W-1,1210]},{c:'BBBBBB',n:'Mia',lv:30,rk:5,wr:[W-1,300,0,0]}];
  {const t=await L.open({ls:save({rr:1500,rrWk:W-1},FR)});await L.toMenu(t);
   const r=await wait(t.p,()=>document.querySelector('#wkEnd').classList.contains('on')&&{coins:__T.PROG.coins,gems:__T.gems(),m:(__T.PROG.boxes||{}).m|0,rr:__T.PROG.rr,e:__T.PROG.wkEnd,txt:document.querySelector('#wkH').innerText},6000);
   // Seit 0.52 kommt der Erfolg „Wochenliga I“ dazu (einmal unter den besten drei): 500 Coins und 10 Juwelen
   check(r&&r.e.pl===1&&r.coins>=5500&&r.gems===50&&r.m===1,'Vorwoche auf Platz 1: 4.000 Coins, 30 Juwelen und eine Mega-Kiste – dazu der Erfolg „Wochenliga I“ (500 Coins, 10 Juwelen)',r&&{platz:r.e.pl,coins:r.coins,juwelen:r.gems,mega:r.m});
   check(r&&r.rr===0,'Neue Woche beginnt bei 0 RP',r&&r.rr);
   // Seit 0.49: Die gewonnene Kiste steht als 3D-Bild im Fenster (Blender-Kiste als Vorschaubild), nicht mehr als Text
   const pb=await wait(t.p,()=>{const s=document.querySelector('#wkH .wkrw[data-box="m"] .wkc>span');return s&&/\bth\b/.test(s.className)&&!!s.style.backgroundImage&&{txt:document.querySelector('#wkH').innerText}},20000);
   check(pb&&!/Kiste/.test(pb.txt),'Fenster am Wochenende zeigt die gewonnene Mega-Kiste als 3D-Bild (kein Text „Mega-Kiste“)',pb);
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
   const kis=await wait(t.p,()=>{const a=[...document.querySelectorAll('.wkp')].map(e=>{const s=e.querySelector('.wkc>span');return{b:e.dataset.box,bild:!!(s&&/\bth\b/.test(s.className)&&s.style.backgroundImage),txt:e.innerText.replace(/\s+/g,' ')}});return a.length===3&&a.every(x=>x.bild)&&a},20000);
   check(kis&&kis.map(x=>x.b).join('')==='mgb'&&kis.every(x=>!/Kiste/.test(x.txt)),'Liga-Preise zeigen die Kisten als 3D-Bild (Platz 1 Mega, 2 Groß, 3 Blech) statt als Text',kis||'kein Bild nach 20 s');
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
   for(let i=1;i<IT.length;i++){await weiter(t.p);await wait(t.p,i=>__T.BX().idx===i,6000,i);await aufgedeckt(t.p);const s=await st();seen.push(s.item);labs.push(s.lab)}
   check(seen.every(n=>n>0)&&labs.some(l=>/Haifischmaul/.test(l))&&labs.some(l=>/Bärenohren/.test(l)),'Münzen, Juwelen, Hut, Waffenskin und Skin erscheinen jeweils als eigenes Modell mit Namensschild',{teile:seen,schilder:labs});
   await weiter(t.p);await wait(t.p,n=>__T.BX().ph==='sum'&&document.querySelectorAll('#bxSum .bxs').length===n&&!__T.B3().it,8000,IT.length);const s=await st();
   check(s.ph==='sum'&&s.sum===IT.length&&s.item===0,'Danach die Übersicht „Deine Beute“ mit allen fünf Stücken',{ph:s.ph,n:s.sum});
   const own=await t.p.evaluate(()=>({s:(__T.PROG.own.s||[]).includes(17),w:(__T.PROG.own.w||[]).includes(31),h:(__T.PROG.own.h||[]).includes(5),coins:__T.PROG.coins,gems:__T.gems()}));
   check(own.s&&own.w&&own.h&&own.coins>=1090&&own.coins<=1150&&own.gems===15,'Die Beute ist gutgeschrieben',own);
   // Nächste Kiste direkt hinterher, dann schließen
   await t.p.click('#bxMore');await t.p.waitForTimeout(400);const m=await st();check(m.on&&m.crate&&(m.ph==='drop'||m.ph==='idle'),'„Nächste Kiste öffnen“ stellt eine neue Kiste auf',{ph:m.ph});
   await wait(t.p,()=>__T.BX().ph==='idle',6000);for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(300)}
   await wait(t.p,()=>__T.BX().ph==='rev',8000);await durchtippen(t.p,8);
   await t.p.waitForTimeout(500);const k1=await t.p.evaluate(()=>window.__sc.children.length);await t.p.click('#bxDone');await t.p.waitForTimeout(500);const z=await st();
   const k0=await t.p.evaluate(()=>window.__sc.children.length);
   await t.p.evaluate(IT=>__T.openBox('m',IT),IT.slice(0,1));await t.p.waitForTimeout(900);await t.p.evaluate(()=>{document.querySelector('#box').classList.remove('on')});await t.p.waitForTimeout(500);
   const k2=await t.p.evaluate(()=>({n:window.__sc.children.length,on:__T.B3().on,body:document.body.classList.contains('bx3')}));
   check(!z.on&&!z.body&&!z.box&&z.menu==='visible'&&k0<k1,'„Weiter“ räumt die Kiste weg und zeigt das Menü wieder',{on:z.on,menu:z.menu,vorher:k1,nachher:k0});
   check(k2.n===k0&&!k2.on&&!k2.body,'Nach dem Schließen bleibt nichts im Ausstellungsraum zurück (auch wenn das Fenster ohne „Weiter“ verschwindet)',{k0,k2});
   // Seit 0.34: Ein Tipper, bevor der gezeigte Gewinn aufgedeckt ist, überspringt ihn nicht mehr. Das Aufdecken hängt an einem Zeitgeber (0,43 s); auf langsamen
   // Geräten kam er später als der nächste Tipper (zählt nach 0,45 s), und der Gewinn war weg, ohne dass man ihn gesehen hatte (im Testbrowser gemessen:
   // Aufdecken nach 0,5 bis 1,75 s, in 2 von 5 Kisten übersprungen). Die Prüfung hält den Zeitgeber künstlich auf: erst 1,8 s, beim zweiten Gewinn ganz.
   await t.p.evaluate(()=>{const st=window.setTimeout;window.setTimeout=function(f,ms,...a){if(ms===430&&window.__auf){if(window.__auf<0)return 0;ms=window.__auf}return st.call(window,f,ms,...a)}});
   await t.p.evaluate(()=>{window.__auf=1800;__T.openBox('b',[{k:'c',v:50},{k:'c',v:60}])});await wait(t.p,()=>__T.BX().ph==='idle',6000);
   for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(300)}
   await wait(t.p,()=>__T.BX().ph==='rev'&&performance.now()>(__T.BX().rt||0)+600,9000);
   const v1=await t.p.evaluate(()=>{const c=document.querySelector('#bxCard').classList.contains('flip');__T.bxTap();return{aufgedeckt:c,idx:__T.BX().idx,ph:__T.BX().ph}});
   check(!v1.aufgedeckt&&v1.idx===0&&v1.ph==='rev','Tippen, bevor der Gewinn aufgedeckt ist, überspringt ihn nicht (bis 0.33 ging es sofort zum nächsten Gewinn)',v1);
   await aufgedeckt(t.p);await t.p.evaluate(()=>{window.__auf=-1;__T.bxTap()});const v2=await wait(t.p,()=>__T.BX().idx===1&&__T.BX().ph==='rev',5000);
   check(!!v2,'Nach dem Aufdecken geht es mit dem nächsten Tipper weiter',await t.p.evaluate(()=>({idx:__T.BX().idx,ph:__T.BX().ph})));
   await wait(t.p,()=>performance.now()>(__T.BX().rt||0)+600,5000);const v3=await t.p.evaluate(()=>{__T.bxTap();return{idx:__T.BX().idx,ph:__T.BX().ph}});
   await wait(t.p,()=>performance.now()>(__T.BX().rt||0)+2600,6000);await t.p.evaluate(()=>__T.bxTap());const v4=await wait(t.p,()=>__T.BX().ph==='sum',5000);
   check(v3.idx===1&&v3.ph==='rev'&&!!v4,'Bleibt das Aufdecken ganz aus, zählt der Tipper nach 2,5 s trotzdem – niemand bleibt in der Kiste hängen',{nach06s:v3,uebersicht:!!v4});
   await t.p.evaluate(()=>{window.__auf=0});await t.p.click('#bxDone');await t.p.waitForTimeout(500);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  {const t=await L.open({ls:save({})});await L.toMenu(t);check(await L.start(t,'dm'),'Deathmatch startet');await t.p.waitForTimeout(600);
   await t.p.evaluate(()=>__T.openBox('g',[{k:'c',v:50},{k:'i',t:'t',i:3}]));await wait(t.p,()=>__T.BX().ph==='idle',6000);
   for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await t.p.waitForTimeout(300)}await wait(t.p,()=>__T.BX().ph==='rev',8000);
   await durchtippen(t.p,5);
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
   await wait(t.p,()=>__T.BX().ph==='rev',5000);await aufgedeckt(t.p);await wait(t.p,()=>/^\+120 /.test(document.querySelector('#bxFr').innerText.trim()),8000);const a5=await z();konf.push(a5.konfetti);
   check(/^\+120 Münzen$/i.test(a5.schild),'Namensschild der Münzen: zählt hoch bis „+120 Münzen“',a5.schild);
   await tap();await t.p.waitForTimeout(450);const a6=await z();await wait(t.p,()=>document.querySelector('#box').classList.contains('leg')&&__T.BX().parts.filter(p=>p.u).length>3,9000);const a7=await z();konf.push(a7.konfetti);
   check(!a6.leg&&a7.leg&&a7.slam==='LEGENDÄR!'&&/legendär/i.test(a7.schild)&&a7.funken>3,'Das legendäre Stück steigt langsamer auf; Schriftzug und Goldfunken kommen erst, wenn es oben ist',{frueh:a6.leg,spaet:a7.leg,schild:a7.schild,funken:a7.funken});
   await weiter(t.p);await wait(t.p,()=>__T.BX().ph==='sum'&&document.querySelectorAll('#bxSum .bxs').length===2,8000);await t.p.waitForTimeout(400);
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
  console.log('\n22 · Titan-Kiste: teuer, ein legendäres Teil sicher, eigene Skins');
  {const PT=s=>s.replace('window.__T={','window.__T={CATS,CATL,rarOf,ownsIt,BOXT,TBP,boxTop,tbList,boxCount,giftItem,dailyOffers,roll:k=>boxRoll(k),');
   const t=await L.open({patch:PT,ls:save({coins:130000,gems:600})});await L.toMenu(t);await t.p.waitForTimeout(400);const p=t.p;
   const grund=await p.evaluate(()=>{const T=__T.BOXT.t,L=__T.tbList();return{n:T&&T.n,gem:__T.TBP.gem,coin:__T.TBP.coin,teile:L.length,skins:L.filter(o=>o.t==='s').length,waffen:L.filter(o=>o.t==='w').length,leg:L.filter(o=>__T.rarOf(o.t,o.i)==='l').length,
     mega:80}});
   check(grund.n==='Titan-Kiste'&&grund.gem>grund.mega*2&&grund.coin>=50000,'Die Titan-Kiste ist deutlich teurer als die Mega-Kiste',grund);
   check(grund.teile===10&&grund.skins===5&&grund.waffen===5&&grund.leg===8,'Zehn eigene Teile: 5 Skins und 5 Waffenskins, davon 8 legendär',grund);
   // 300 Würfe mit frischem Konto (nichts wird gutgeschrieben – es wird nur gewürfelt)
   const w=await p.evaluate(()=>{const N=300,tb=(o)=>!!(__T.CATL[o.t]()[o.t==='w'&&o.i>=1000?(o.i-1000)>>5:o.i]||{}).tb;let ohneLeg=0,ohneTb=0,ohneGem=0,niedrig=0,gMin=1e9,gMax=0,teile=0,doppelt=0,bp=0;const stufen={};
     for(let n=0;n<N;n++){const R=__T.roll('t'),it=R.filter(r=>r.k==='i'),g=R.find(r=>r.k==='gem');for(const o of it)stufen[__T.rarOf(o.t,o.i)]=(stufen[__T.rarOf(o.t,o.i)]||0)+1;if(!it.some(o=>__T.rarOf(o.t,o.i)==='l'))ohneLeg++;if(!it.some(o=>tb(o)&&__T.rarOf(o.t,o.i)==='l'))ohneTb++;
       if(!g)ohneGem++;else{gMin=Math.min(gMin,g.v);gMax=Math.max(gMax,g.v)}for(const o of it){const r=__T.rarOf(o.t,o.i);if(r==='c'||r==='u')niedrig++;if((__T.CATL[o.t]()[o.t==='w'&&o.i>=1000?(o.i-1000)>>5:o.i]||{}).bp)bp++}teile+=it.length;
       if(new Set(it.map(o=>o.t+o.i)).size!==it.length)doppelt++}
     let fremd=0,wuerfe=0;for(const k of['b','g','m'])for(let n=0;n<400;n++){wuerfe++;for(const o of __T.roll(k))if(o.k==='i'&&tb(o))fremd++}
     return{N,ohneLeg,ohneTb,ohneGem,niedrig,gMin,gMax,schnitt:+(teile/N).toFixed(2),doppelt,bp,fremd,wuerfe,leg:Math.round((stufen.l||0)/teile*100),selten:Math.round((stufen.r||0)/teile*100)}});
   check(w.ohneLeg===0&&w.ohneTb===0,'In jeder von 300 Titan-Kisten steckt ein legendäres Teil, das es nur dort gibt',w);
   check(w.ohneGem===0&&w.gMin>=20&&w.gMax<=45,'Juwelen sind immer dabei (20 bis 45)',{min:w.gMin,max:w.gMax});
   check(w.niedrig===0&&w.bp===0&&w.doppelt===0&&w.schnitt>=3,'Nur seltene, epische und legendäre Teile, nichts doppelt, keine Pass-Teile',w);
   check(w.fremd===0,'Kleine, Große und Mega-Kisten geben die Titan-Teile nie her (1.200 Würfe)',{fremd:w.fremd,wuerfe:w.wuerfe});
   // Seit 0.35 (Wunsch: „mehr epische und legendäre Sachen, ab und zu mal eine seltene“): je Teil 40 % legendär, 50 % episch, 10 % selten – dazu das sichere
   // legendäre. Gemessen mit 0.34 (2.932 Teile aus 500 Kisten): 43 % legendär, 18 % selten; mit 0.35: 50 % und 9 %.
   check(w.leg>=45&&w.selten<=12,'Titan-Kiste: mindestens 45 % der Teile legendär, höchstens 12 % selten (300 Kisten)',{legendaer:w.leg+' %',selten:w.selten+' %'});
   // Seit 0.36.1 (Wunsch: „Aus der Titan-Kiste kommen kaum legendäre und epische Skins“): Skins und Waffenskins zählen im Topf dreifach, 60 % der Plätze sind Teile.
   // Gezählt: epische und legendäre Skins plus Waffenskins je Kiste – mit frischem Konto und mit einem Konto, das jedes zweite davon schon hat.
   const sk=await p.evaluate(()=>{const P=__T.PROG,alt=JSON.stringify(P.own),N=300,z=()=>{let n=0;for(let k=0;k<N;k++)for(const o of __T.roll('t'))if(o.k==='i'&&(o.t==='s'||o.t==='w')&&'el'.includes(__T.rarOf(o.t,o.i)))n++;return +(n/N).toFixed(2)};
     const frisch=z();for(const c of __T.CATS){const L=__T.CATL[c.k]();P.own[c.k]=[0];let j=0;for(let i=1;i<L.length;i++){if(!L[i]||L[i].bp)continue;const r=__T.rarOf(c.k,i);if('cur'.includes(r)||(j++%2))P.own[c.k].push(i)}}
     const halb=z();P.own=JSON.parse(alt);return{frisch,halb}});
   check(sk.frisch>=4.6&&sk.halb>=4.6,'Titan-Kiste: viele epische und legendäre Skins und Waffenskins (300 Kisten)',sk);
   // Wer schon alles Legendäre der Kiste hat, bekommt ein anderes legendäres Teil; wer alle hat, bekommt trotzdem eine volle Kiste
   const sat=await p.evaluate(()=>{const P=__T.PROG,alt=JSON.stringify(P.own);for(const o of __T.tbList())if(!P.own[o.t].includes(o.i))P.own[o.t].push(o.i);
     const a=__T.boxTop(),aTb=a?!!(__T.CATL[a.t]()[a.t==='w'&&a.i>=1000?(a.i-1000)>>5:a.i]||{}).tb:null,aR=a&&__T.rarOf(a.t,a.i);
     for(const c of __T.CATS){const L=__T.CATL[c.k]();P.own[c.k]=L.map((x,i)=>i)}const b=__T.boxTop();
     // 300 Kisten: Ob Münzen dabei sind, entscheidet der Zufall (ohne Münzen etwa jede 74. Kiste). Bis 0.34 sah der Test nur eine Kiste an und schlug dann ab und zu fehl.
     let teile=0,muenzen=0,punkte=0,juwelen=0,minArten=9,jSumme=0;for(let n=0;n<300;n++){const R=__T.roll('t'),k=new Set(R.map(r=>r.k)),g=R.find(r=>r.k==='gem');if(g)jSumme+=g.v;if(k.has('i'))teile++;if(k.has('c'))muenzen++;if(k.has('tok'))punkte++;if(k.has('gem'))juwelen++;minArten=Math.min(minArten,k.size)}
     const gift=__T.giftItem();P.own=JSON.parse(alt);return{aTb,aR,b,N:300,teile,muenzen,punkte,juwelen,minArten,jSchnitt:Math.round(jSumme/300)}});
   check(sat.aTb===false&&sat.aR==='l','Sind die legendären Teile der Kiste schon da, ist ein anderes legendäres sicher',{aTb:sat.aTb,aR:sat.aR});
   // Seit 0.35: Jeder leere Teile-Platz wird zu 15–30 Juwelen; selten besteht eine Kiste dann nur aus Juwelen (gemessen: 1 von 300), deshalb minArten>=1. Bis 0.34 gab es dafür Pass-Punkte oder Münzen – im Schnitt 32 Juwelen je Kiste.
   check(sat.b===null&&sat.teile===0&&sat.minArten>=1&&sat.juwelen===300&&sat.muenzen>=270&&sat.jSchnitt>=100,'Besitzt man alles, gibt die Kiste viele Juwelen (im Schnitt über 100) und Münzen – ohne Fehler (300 Kisten)',sat);
   const aus=await p.evaluate(()=>{const P=__T.PROG,alt=JSON.stringify(P.own),tb=o=>!!(__T.CATL[o.t]()[o.t==='w'&&o.i>=1000?(o.i-1000)>>5:o.i]||{}).tb;const tag=__T.dailyOffers().filter(tb).length;
     for(const k of['s','h']){const L=__T.CATL[k]();P.own[k]=L.map((x,i)=>i).filter(i=>!(L[i]||{}).tb)}const g=__T.giftItem();const r={tag,gift:g,s:P.own.s.length};P.own=JSON.parse(alt);return r});
   check(aus.tag===0&&aus.gift===null,'Titan-Teile stehen nicht im Tagesshop und kommen nicht als Geschenk',aus);
   // Shop
   await p.evaluate(()=>document.querySelector('#toGarage').click());await p.waitForTimeout(900);
   const sh=await p.evaluate(()=>{const e=document.querySelector('.gemshop.titan'),b=[...e.querySelectorAll('.gso')];return{da:!!e,kacheln:e.querySelectorAll('.dopt').length,preise:b.map(x=>x.querySelector('.gsp').innerText.trim()),aus:b.map(x=>x.disabled),txt:e.querySelector('.hint').innerText,
     liste:[...document.querySelectorAll('#gopts .opt')].length,inListe:[...document.querySelectorAll('#gopts .opt')].filter(x=>/Plasmakern|Drachenglut|Schwarzes Loch|Hochspannung/.test(x.innerText)).length}});
   check(sh.da&&sh.kacheln===10&&/250/.test(sh.preise[0])&&/60\.000/.test(sh.preise[1])&&sh.aus.every(x=>!x)&&/0 von 10/.test(sh.txt),'Im Shop: eigener Abschnitt mit zwei Kaufknöpfen (250 Juwelen oder 60.000 Münzen) und den zehn Teilen',sh);
   check(sh.inListe===0,'Die Titan-Skins stehen nicht in der normalen Kaufliste',{liste:sh.liste});
   const c0=await p.evaluate(()=>__T.PROG.coins);await p.evaluate(()=>document.querySelectorAll('.gemshop.titan .dopt')[1].click());await p.waitForTimeout(700);
   const an=await p.evaluate(()=>({try:__T.G().try,txt:document.querySelector('#gBuy').innerText.replace(/\s+/g,' ').trim(),knopf:!!document.querySelector('#gBuyB'),own:__T.ownsIt('s',40),coins:__T.PROG.coins}));
   check(an.try&&an.try.t==='s'&&an.try.i===40&&/Drachenglut/.test(an.txt)&&/Nur aus der Titan-Kiste/.test(an.txt)&&!an.knopf&&!an.own&&an.coins===c0,'Antippen probiert ein Teil an – kaufen lässt es sich nicht',an);
   // Kauf mit Münzen
   await p.evaluate(()=>document.querySelector('.gemshop.titan .gso[data-gk]').click());await wait(p,()=>__T.BX().ph==='idle',8000);
   const k1=await p.evaluate(c0=>{const X=__T.BX(),c=X.items.find(r=>r.k==='c'),g=X.items.find(r=>r.k==='gem'),B=__T.B3();let me=0;B.a.g.traverse(o=>{if(o.isMesh)me++});
     return{k:X.k,coins:__T.PROG.coins,soll:c0-60000+(c?c.v:0),gems:__T.gems(),gSoll:600+(g?g.v:0),leg:X.leg,titel:document.querySelector('#bxT').textContent,modell:me,neu:X.items.filter(r=>r.k==='i').every(r=>__T.ownsIt(r.t,r.i)),tb:X.items.filter(r=>r.k==='i'&&(__T.CATL[r.t]()[r.t==='w'&&r.i>=1000?(r.i-1000)>>5:r.i]||{}).tb).length}},c0);
   const nah=(ist,soll,mehr)=>ist>=soll&&ist<=soll+mehr; // Erfolge (checkAch) können beim Öffnen Münzen dazugeben
   check(k1.k==='t'&&nah(k1.coins,k1.soll,1500)&&k1.gems===k1.gSoll,'Kauf mit Münzen: 60.000 werden abgezogen, Juwelen bleiben',k1);
   check(k1.leg&&k1.titel==='Titan-Kiste'&&k1.modell>10&&k1.neu&&k1.tb>=1,'Die Titan-Kiste steht als eigenes 3D-Modell da, kündigt sich als legendär an, und die Beute ist gutgeschrieben',k1);
   for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(500)}await wait(p,()=>__T.BX().ph==='rev',9000);
   await durchtippen(p,24);
   const su=await p.evaluate(()=>({ph:__T.BX().ph,n:document.querySelectorAll('#bxSum .bxs').length,soll:__T.BX().items.length,leg:document.querySelectorAll('#bxSum .bxs.r-l').length}));
   check(su.ph==='sum'&&su.n===su.soll&&su.leg>=1,'Die Kiste lässt sich bis zur Übersicht durchtippen',su);
   await p.click('#bxDone');await p.waitForTimeout(700);
   // Kauf mit Juwelen, danach reicht das Geld nicht mehr
   const g0=await p.evaluate(()=>({g:__T.gems(),c:__T.PROG.coins}));
   await p.evaluate(()=>document.querySelector('.gemshop.titan .gso:not([data-gk])').click());await wait(p,()=>__T.BX().ph==='idle',8000);
   const k2=await p.evaluate(()=>{const X=__T.BX(),g=X.items.find(r=>r.k==='gem'),c=X.items.find(r=>r.k==='c');return{k:X.k,gems:__T.gems(),g:g?g.v:0,coins:__T.PROG.coins,c:c?c.v:0}});
   check(k2.k==='t'&&k2.gems===g0.g-250+k2.g&&nah(k2.coins,g0.c+k2.c,1500),'Kauf mit Juwelen: 250 werden abgezogen, Münzen bleiben',{vorher:g0,k2});
   await p.evaluate(()=>{document.querySelector('#box').classList.remove('on')});await p.waitForTimeout(500);
   // „habe“ ist meist 2 (ein sicheres Titan-Teil je Kiste). 1 ist auch richtig: Die zweite Kiste kann denselben Titan-Waffenskin für eine andere Waffe geben (Skins je Waffe seit 0.45).
   const arm=await p.evaluate(()=>{const P=__T.PROG;P.coins=59999;P.gems=249;document.querySelector('#gTabs button.on').click();const b=[...document.querySelectorAll('.gemshop.titan .gso')],aus=b.map(x=>x.disabled);const v={c:P.coins,g:__T.gems()};b.forEach(x=>{x.disabled=false;x.click()});
     return{aus,vor:v,nach:{c:P.coins,g:__T.gems()},box:document.querySelector('#box').classList.contains('on'),habe:document.querySelector('.gemshop.titan .hint').innerText.match(/(\d+) von 10/)[1]|0}});
   check(arm.aus.every(x=>x)&&arm.vor.c===arm.nach.c&&arm.vor.g===arm.nach.g&&!arm.box&&arm.habe>=1,'Zu wenig Geld: Knöpfe sind gesperrt, es wird nichts abgezogen; der Zähler „Du hast x von 10“ zählt mit',arm);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  {const t=await L.open({patch:s=>s.replace('window.__T={','window.__T={boxCount,'),ls:save({boxes:{b:1,t:1}})});await L.toMenu(t);await t.p.waitForTimeout(400);const p=t.p;
   const v=await p.evaluate(()=>__T.boxCount());
   await p.evaluate(()=>document.querySelector('#toBox').click());await wait(p,()=>__T.BX().ph==='idle',8000);
   const a=await p.evaluate(()=>({k:__T.BX().k,rest:__T.PROG.boxes,n:__T.boxCount()}));
   check(v===2&&a.k==='t'&&a.rest.t===0&&a.rest.b===1&&a.n===1,'Eine gelagerte Titan-Kiste zählt mit und wird über „Kisten“ zuerst geöffnet',{vorher:v,a});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  {const ls=save({coins:100,gems:5});ls['blechduell-opt']=JSON.stringify(Object.assign({},OP,{lang:'en'}));const t=await L.open({ls});await L.toMenu(t);const p=t.p;
   await p.evaluate(()=>document.querySelector('#toGarage').click());await p.waitForTimeout(900);
   const e=await p.evaluate(()=>{const x=document.querySelector('.gemshop.titan');return{txt:x.innerText.replace(/\s+/g,' ').trim(),aus:[...x.querySelectorAll('.gso')].map(b=>b.disabled)}});
   check(/Titan Box/.test(e.txt)&&/1 legendary item guaranteed/.test(e.txt)&&/You have 0 of 10/.test(e.txt)&&/Dragon Ember/.test(e.txt)&&/Black Hole/.test(e.txt)&&/Cast Titan/.test(e.txt)&&/Titan Box only/.test(e.txt)&&!/Kiste|legendäres|Teile|Nur |Du hast|Waffen/.test(e.txt)&&e.aus.every(x=>x),'Englisch: Abschnitt und Namen sind übersetzt',e);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  L.done()
})().catch(e=>{console.error(e);process.exit(1)});
