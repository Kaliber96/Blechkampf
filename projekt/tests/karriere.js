// Fortschritt 3.0 (seit 0.52, Auftrag von Kaliber96: das ganze Fortschrittssystem überarbeiten – jedes Match soll sich lohnen, Können mehr als Herumstehen,
// alle Spielarten gleich viel wert, langfristige Ziele, keine doppelten Belohnungen, keine Schlupflöcher).
// Geprüft: Wertung (zu kurze Matches und Herumstehen zählen nicht), Sieg-Bonus nach Matchlänge, Medaillen (Leistung je Minute, Coin-Bonus), Zombies-Deckel
// beim Schaden, Raketenkrieg-Posten samt Obergrenzen, Spielart-Meisterschaft (Punkte, Stufen, Belohnung genau einmal, Umrechnung alter Spielstände),
// Erfolge in Stufen (alte 18 unverändert, neue Stufen mit Juwelen und Kisten, jede genau einmal), Rekorde, Siegesserie, Abgleich zweier Geräte,
// Spielstand-Code, Meldung beim ersten Start, Übersicht im Fenster „Fortschritt“ (PC, Handy quer und hoch), Ergebnisbildschirm (Medaille, Balken, Hinweis
// „Keine Wertung“, Belohnungen am Handy vor der Tabelle), Karte im Hauptmenü, Englisch.
// Mit 0.51 schlagen fast alle Prüfungen fehl (es gibt weder Wertung noch Medaillen noch Spielart-Meisterschaft noch Stufen).
// Grenze: Ob sich Tempo und Belohnungshöhe gut anfühlen, prüft dieser Test nicht – die Schwellen der Medaillen sind geschätzt, nicht an echten Spielern gemessen.
// Aufruf: node tests/karriere.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={K:{ACH:()=>ACH,tracks:()=>achTracks(),chk:()=>checkAch(),gmChk:()=>gmCheck(),gmSt:m=>gmStage(m),gmPts:m=>gmPts(m),GMT:()=>GMT,MEDT:()=>MEDT,MEDT0:()=>MEDT0,'+
  'aw:c=>awardMatch(c),san:o=>sanProg(o),merge:o=>mergeProg(o),code:()=>progCode(),fromCode:c=>progFromCode(c),showEnd:c=>showEnd(c),stat:k=>statVal(k),bpQ:()=>bpQ(),bpW:()=>bpW(),tr:s=>tr(s),save:()=>saveProg()},');
// day = heute: Der Tagesbonus ist schon abgeholt, sonst kämen bei jedem Start 10 Coins dazu und die Rechnungen unten stimmten nicht
const HEUTE=(()=>{const d=new Date();return d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0')})();
const save=(o,op)=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,day:HEUTE,streak:1,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify(Object.assign({nick:'Test',mode:'solo',diff:'normal'},op))});
const still=()=>{const Q=__T.K.bpQ(),W=__T.K.bpW();Q.done=Q.ids.slice();W.done=W.ids.slice()}; // Aufgaben ruhigstellen: ihre Belohnungen sollen die Rechnung nicht stören
const MB=[0,0,.15,.3,.5];
(async()=>{
  console.log('1 · Wertung: zu kurz oder ohne Beteiligung zählt nicht');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,me=__T.me(),S=()=>({m:P.st.matches|0,w:P.st.wins|0,c:P.coins,b:JSON.stringify(P.boxes||{}),gp:__T.K.gmPts('dm'),sec:P.st.sec|0}),out={};
     const run=(o,won)=>{G.ms=Object.assign(__T.MS(),{k:0,hs:0,r:0,d:0,bs:0},o);const s0=S(),R=__T.K.aw(won?me:null),s1=S();return{cnt:R.cnt,med:R.med,xp:R.xp,coins:R.coins,parts:R.parts,dm:s1.m-s0.m,dw:s1.w-s0.w,dc:s1.c-s0.c,box:s1.b!==s0.b,dgp:s1.gp-s0.gp,dsec:s1.sec-s0.sec,won:R.won}};
     out.afk=run({t:600});out.kurz=run({t:20,k:3,d:300},1);out.ok=run({t:300,k:5,d:1000});out.w60=run({t:60,k:2,d:300},1);out.w90=run({t:90,k:2,d:300},1);out.w180=run({t:180,k:2,d:300},1);out.w600=run({t:600,k:2,d:300},1);out.lang=run({t:3600,k:1,d:100});return out});
   const part=(R,rx)=>{const q=R.parts.find(x=>rx.test(x[0]));return q?q[1]:null};
   check(r.afk.cnt===false&&r.afk.xp===0&&r.afk.coins===0&&r.afk.dm===0&&!r.afk.box&&r.afk.dgp===0,'10 Minuten herumstehen: keine Wertung, keine XP, keine Coins, kein Match-Zähler, keine Kiste',r.afk);
   check(r.afk.dsec===600,'Die Spielzeit wird trotzdem mitgezählt',r.afk.dsec);
   check(r.kurz.cnt===false&&r.kurz.won&&r.kurz.coins===0&&r.kurz.dw===0&&r.kurz.dm===0&&part(r.kurz,/Matchsieg/)==null&&r.kurz.xp>0,'Sieg nach 20 Sekunden: keine Wertung (kein Sieg-Zähler, keine Coins, kein Sieg-Bonus), XP für die Abschüsse bleiben',r.kurz);
   check(r.ok.cnt===true&&r.ok.dm===1&&r.ok.coins>0&&part(r.ok,/^Einsatzzeit 5:00$/)===60&&r.ok.dgp>=10,'5 Minuten mit 5 Abschüssen: gewertet, „Einsatzzeit 5:00“ bringt 60 XP, Punkte für die Spielart',{coins:r.ok.coins,gp:r.ok.dgp,parts:r.ok.parts});
   check(part(r.w60,/Matchsieg/)===60&&part(r.w90,/Matchsieg/)===75&&part(r.w180,/Matchsieg/)===150&&part(r.w600,/Matchsieg/)===150,'Sieg-Bonus wächst mit der Matchlänge: 1 min 60, 1,5 min 75, ab 3 min 150 XP',[r.w60,r.w90,r.w180,r.w600].map(x=>part(x,/Matchsieg/)));
   check(r.w60.dw===1&&r.w60.won,'Ein gewerteter Sieg zählt als Sieg',r.w60.dw);
   check(part(r.lang,/^Einsatzzeit/)===240,'Einsatzzeit ist bei 20 Minuten gedeckelt (240 XP)',part(r.lang,/^Einsatzzeit/));
   check(!r.ok.parts.some(x=>/Match gespielt/.test(x[0])),'Den festen Posten „Match gespielt“ gibt es nicht mehr');
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n2 · Medaillen: Leistung je Minute, Coin-Bonus');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,out=[];for(const o of[{k:5,d:1200},{k:15,d:3000},{k:20,d:4000},{k:30,d:6000}]){G.ms=Object.assign(__T.MS(),{hs:0,r:0,bs:0,t:300},o);const m0=[1,2,3,4].map(i=>P.st['md_'+i]|0),R=__T.K.aw(null);
       out.push({med:R.med,perf:R.perf,xp:R.xp,base:R.base,medT:R.medT,dmd:[1,2,3,4].map((i,j)=>(P.st['md_'+i]|0)-m0[j])})}return{out,T0:__T.K.MEDT0(),T:__T.K.MEDT()}});
   check(r.out.map(x=>x.med).join()==='1,2,3,4','Vier Leistungen ergeben Bronze, Silber, Gold, Platin',r.out.map(x=>x.perf+'→'+x.med));
   check(r.out.every(x=>x.base===Math.round((x.xp*.35+10)*.2*.5*(1+MB[x.med]))),'Coins: Grundformel × Medaillen-Bonus (Silber +15 %, Gold +30 %, Platin +50 %)',r.out.map(x=>x.base));
   check(r.out.every((x,i)=>x.dmd.join()===[0,1,2,3].map(j=>j===i?1:0).join()),'Jede Medaille wird einzeln gezählt',r.out.map(x=>x.dmd.join('')));
   check(r.out[0].perf<r.T0[0]&&r.out[3].perf>=r.T0[2]&&r.T.zm[0]>r.T0[0]&&r.T.rak[0]<r.T0[0],'Schwellen je Spielart: Zombies höher, Raketenkrieg niedriger als Deathmatch',{dm:r.T0,zm:r.T.zm,rak:r.T.rak});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n3 · Zombies: Schaden-XP gedeckelt, Punkte je Runde');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   check(await L.start(t,'zm'),'Zombies startet');
   const r=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,run=o=>{G.ms=Object.assign(__T.MS(),{hs:0,bs:0},o);const g0=__T.K.gmPts('zm'),R=__T.K.aw(null);return{parts:R.parts,xp:R.xp,cnt:R.cnt,med:R.med,gp:__T.K.gmPts('zm')-g0,best:P.st.zmBest,ws:P.st.ws|0}};
     P.st.ws=3;return{a:run({k:100,r:20,d:200000,t:1500}),b:run({k:263,r:11,d:123710,t:1200}),c:run({k:0,r:1,d:0,t:120})}});
   const part=(R,rx)=>{const q=R.parts.find(x=>rx.test(x[0]));return q?q[1]:null};
   check(part(r.a,/^Schaden/)===600,'200.000 Schaden bei 100 Abschüssen: Schaden-Posten bei 600 XP gedeckelt (6 je Abschuss)',part(r.a,/^Schaden/));
   check(part(r.b,/^Schaden/)===1546,'Darunter zählt der Schaden wie bisher (1 XP je 80)',part(r.b,/^Schaden/));
   check(r.a.gp===10+20+[0,0,3,6,10][r.a.med]&&r.c.gp===10+1+[0,0,3,6,10][r.c.med],'Spielart-Punkte Zombies: 10 + 1 je Runde (höchstens 20) + Medaille',{r20:r.a.gp,r1:r.c.gp});
   check(r.c.cnt===true,'Eine überstandene Runde reicht für die Wertung',r.c.cnt);
   check(r.c.ws===3,'Zombies unterbrechen die Siegesserie nicht',r.c.ws);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n4 · Raketenkrieg: Ziele bringen XP');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   check(await L.start(t,'rak'),'Raketenkrieg startet');
   const r=await p.evaluate(()=>{const G=__T.G(),me=__T.me(),run=(rs,o)=>{G.ms=Object.assign(__T.MS(),{k:0,hs:0,r:0,d:0,bs:0,t:300},o);Object.assign(me.rkSt,{rl:0,rs:0,cd:0,bk:0,sc:0,tw:0},rs);const R=__T.K.aw(null);return{parts:R.parts,cnt:R.cnt,xp:R.xp,med:R.med,medT:R.medT}};
     return{hat:!!me.rkSt,a:run({rl:3,rs:4,cd:800,bk:2,tw:60}),b:run({rl:100,rs:100,cd:99999,bk:100,tw:999}),c:run({}),T:__T.K.MEDT().rak}});
   const P=o=>Object.fromEntries(o.parts);const A=P(r.a),B=P(r.b);
   check(r.hat&&A['Raketen gestartet ×3']===36&&A['Raketen abgefangen ×4']===60&&A['Basis-Schaden 800']===100&&A['Bauwerke zerstört ×2']===60&&A['Funkturm gehalten 1:00']===90,'Posten: 3 Raketen 36, 4 abgefangen 60, 800 Basis-Schaden 100, 2 Bauwerke 60, 1 min Funkturm 90 XP',r.a.parts);
   check(B['Raketen gestartet ×100']===240&&B['Raketen abgefangen ×100']===450&&B['Basis-Schaden 99999']===750&&B['Bauwerke zerstört ×100']===750&&B['Funkturm gehalten 16:39']===270,'Obergrenzen: 240, 450, 750, 750 und 270 XP',r.b.parts);
   check(r.a.cnt===true&&r.c.cnt===false,'Wer Ziele verfolgt, wird gewertet – auch ohne Abschuss; wer nichts tut, nicht',{ziele:r.a.cnt,nichts:r.c.cnt});
   check(r.a.medT.join()===r.T.join(),'Raketenkrieg hat eigene Medaillen-Schwellen',r.a.medT);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n5 · Spielart-Meisterschaft: Umrechnung, Stufen, Belohnung genau einmal');
  {const t=await L.open({patch:PT,ls:save({coins:1000,gems:10,boxes:{},st:{matches:70,wins:30,m_dm:60,w_dm:30,m_zm:10},ach:{w1:1,w10:1,m10:1,m50:1}})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   const a=await p.evaluate(()=>{const P=__T.PROG;return{gm:P.gm,gpm:P.gpm,gpd:P.st.gp_dm,gpz:P.st.gp_zm,coins:P.coins,gems:P.gems,boxes:P.boxes,GMT:__T.K.GMT().map(x=>x.p)}});
   check(a.gpd===900&&a.gpz===150&&a.gpm===1,'Alter Spielstand: 60 Matches und 30 Siege im Deathmatch werden zu 900 Punkten, 10 Partien Zombies zu 150',{dm:a.gpd,zm:a.gpz});
   check(a.gm.dm===3&&a.gm.zm===1&&a.GMT.join()==='0,60,200,500,1000,2000','Daraus: Deathmatch Stufe 3 (Silber), Zombies Stufe 1',a.gm);
   // Belohnung: dm 300+500+1000 Coins, 10 Juwelen, Blechkiste + Große Kiste; zm 300 Coins. Dazu Erfolg „Alleskönner“ zählt erst ab 7 Stufen (hier 4).
   check(a.coins===1000+1800+300&&a.gems===20&&(a.boxes.b|0)===1&&(a.boxes.g|0)===1,'Belohnungen der erreichten Stufen sind gutgeschrieben (2.100 Coins, 10 Juwelen, Blechkiste, Große Kiste)',{coins:a.coins,gems:a.gems,boxes:a.boxes});
   const tw=await wait(p,()=>{const e=document.querySelector('#toast');return e&&e.classList.contains('on')&&/Nachgetragen/.test(e.textContent)?e.textContent:null},9000);
   check(!!tw&&/Spielarten: 4 neue Stufen/.test(tw)&&!/Erfolg/.test(tw),'Beim Start EINE Meldung: „Nachgetragen: Spielarten: 4 neue Stufen …“',tw);
   const b=await p.evaluate(()=>{const P=__T.PROG,c0=P.coins,again=__T.K.gmChk().length;P.st.m_dm=500;const Q=__T.K.san(JSON.parse(JSON.stringify(P)));return{again,dc:P.coins-c0,gp:Q.st.gp_dm,gm:Q.gm.dm}});
   check(b.again===0&&b.dc===0&&b.gp===900&&b.gm===3,'Zweiter Durchlauf gibt nichts mehr; erneutes Laden rechnet nicht noch einmal um',b);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const c=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,me=__T.me();P.st.gp_dm=985;const s0={c:P.coins,g:P.gems|0,m:(P.boxes.m|0)};G.ms=Object.assign(__T.MS(),{k:20,hs:0,r:0,d:4000,bs:0,t:300});const R=__T.K.aw(me);
     const s1={c:P.coins,g:P.gems|0,m:(P.boxes.m|0)};G.ms=Object.assign(__T.MS(),{k:20,hs:0,r:0,d:4000,bs:0,t:300});const R2=__T.K.aw(me);
     G.ms=Object.assign(__T.MS(),{k:0,hs:0,r:0,d:0,bs:0,t:30});const g0=__T.K.gmPts('dm'),R3=__T.K.aw(null);
     return{gmu:R.gmu,gmp:R.gmp,med:R.med,dg:s1.g-s0.g,dm:s1.m-s0.m,rest:s1.c-s0.c-R.coins-(R.ach||[]).reduce((a,x)=>a+x.c,0)-(R.msu||[]).reduce((a,x)=>a+(x.c|0),0),st:__T.K.gmSt('dm'),gmu2:R2.gmu.length,gp3:__T.K.gmPts('dm')-g0,ach:R.ach.map(x=>x.id)}});
   check(c.gmu.length===1&&c.gmu[0].m==='dm'&&c.gmu[0].st===4&&c.st===4,'Sieg mit Gold-Medaille bringt 26 Punkte: Stufe 4 (Gold) erreicht',{gmu:c.gmu,med:c.med});
   check(c.rest===2000&&c.dm===1&&c.dg>=20,'Belohnung Gold: 2.000 Coins, 20 Juwelen, Mega-Kiste',{coins:c.rest,juwelen:c.dg,mega:c.dm,erfolge:c.ach});
   check(c.gmp&&c.gmp.m==='dm'&&c.gmp.st===3&&c.gmp.st1===4&&c.gmp.f1===1&&c.gmp.gp===26,'Der Ergebnisbildschirm bekommt den Balken der Spielart (vorher → nachher)',c.gmp);
   check(c.gmu2===0&&c.gp3===0,'Nächstes Match: keine zweite Belohnung; ein nicht gewertetes Match bringt keine Punkte',{gmu2:c.gmu2,gp3:c.gp3});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n6 · Erfolge in Stufen');
  {const t=await L.open({patch:PT,ls:save({coins:1000,gems:10,boxes:{},gpm:1,st:{kills:2600},ach:{k1:1,k100:1,k500:1}})});await L.toMenu(t);const p=t.p;
   const a=await p.evaluate(()=>{const A=__T.K.ACH(),T=__T.K.tracks(),P=__T.PROG;return{n:A.length,ids:new Set(A.map(x=>x.id)).size,tr:T.length,
     alt:['k1','k100','k500','w1','w10','w50','m10','m50','d10k','r50','fl','hw','on','sk','lv','dy','lg','ev'].map(id=>{const x=A.find(q=>q.id===id);return x?x.c:-1}).join(),
     auf:T.every(t=>t.L.every((x,i)=>!i||(x.v>t.L[i-1].v&&x.c>=t.L[i-1].c))),lang:A.filter(x=>x.g||x.b).length,coins:P.coins,gems:P.gems,ach:Object.keys(P.ach).sort()}});
   check(a.n>=70&&a.ids===a.n&&a.tr>=20,'Über 70 Erfolgs-Stufen in über 20 Reihen, jede Kennung nur einmal',{stufen:a.n,reihen:a.tr});
   check(a.alt==='10,60,200,20,60,200,30,100,50,50,40,60,30,80,100,60,30,40','Die 18 bisherigen Erfolge sind mit ihrer alten Belohnung noch da',a.alt);
   check(a.auf&&a.lang>=30,'In jeder Reihe steigen Ziel und Coins; viele Stufen geben zusätzlich Juwelen oder Kisten',{mitExtra:a.lang});
   check(a.ach.includes('kills_2500')&&a.coins===1000+800&&a.gems===15,'Alter Spielstand mit 2.600 Abschüssen: nur die neue Stufe (2.500) wird nachgetragen – 800 Coins, 5 Juwelen; die alten drei nicht noch einmal',{coins:a.coins,gems:a.gems,ach:a.ach});
   const tw=await wait(p,()=>{const e=document.querySelector('#toast');return e&&e.classList.contains('on')&&/Nachgetragen/.test(e.textContent)?e.textContent:null},9000);
   check(!!tw&&/1 Erfolg\b/.test(tw),'Meldung beim Start nennt „1 Erfolg“',tw);
   const b=await p.evaluate(()=>{const P=__T.PROG;P.st.kills=10000;const s0={c:P.coins,g:P.gems,b:(P.boxes&&P.boxes.g)|0},n1=__T.K.chk().map(x=>x.id),s1={c:P.coins,g:P.gems,b:(P.boxes&&P.boxes.g)|0},n2=__T.K.chk().length;return{n1,dc:s1.c-s0.c,dg:s1.g-s0.g,db:s1.b-s0.b,n2,dc2:P.coins-s1.c}});
   check(b.n1.join()==='kills_10000'&&b.dc===2500&&b.dg===20&&b.db===1,'Stufe 10.000 Abschüsse: 2.500 Coins, 20 Juwelen und eine Große Kiste',b);
   check(b.n2===0&&b.dc2===0,'Zweite Prüfung gibt nichts mehr',{n2:b.n2,dc2:b.dc2});
   const c=await p.evaluate(()=>({msG:__T.K.stat('msG'),gmS:__T.K.stat('gmS'),md:__T.K.stat('md_4')}));
   check(c.msG===0&&c.gmS===0&&c.md===0,'Neue Zähler (Waffen auf Gold, Spielart-Stufen, Platin-Medaillen) beginnen bei 0',c);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n7 · Rekorde und Siegesserie');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;await p.evaluate(still);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,me=__T.me(),run=(o,won)=>{G.ms=Object.assign(__T.MS(),{hs:0,r:0,bs:0,t:300},o);const R=__T.K.aw(won?me:null);return{rec:R.rec.map(x=>x.k+':'+x.o+'>'+x.v),ws:P.st.ws|0,wsB:P.st.wsB|0}};
     return{a:run({k:8,d:1500,hs:2},1),b:run({k:12,d:1400,hs:2},1),c:run({k:3,d:500}),d:run({k:2,d:300},1),st:{rK:P.st.rK,rD:P.st.rD,rH:P.st.rH}}});
   check(r.a.rec.length===0,'Erstes Match: Rekorde werden still gemerkt (noch kein alter Wert zum Schlagen)',r.a.rec);
   check(r.b.rec.includes('rK:8>12')&&!r.b.rec.some(x=>/^rD|^rH/.test(x)),'Zweites Match mit 12 statt 8 Abschüssen: neuer Rekord wird gemeldet; nicht verbesserte Werte nicht',r.b.rec);
   check(r.st.rK===12&&r.st.rD===1500&&r.st.rH===2,'Bestwerte bleiben gespeichert',r.st);
   check(r.a.ws===1&&r.b.ws===2&&r.c.ws===0&&r.c.wsB===2&&r.d.ws===1&&r.d.wsB===2,'Siegesserie: 1, 2, nach Niederlage 0 – die längste (2) bleibt',[r.a.ws,r.b.ws,r.c.ws,r.d.ws,r.d.wsB]);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n8 · Abgleich zweier Geräte, Spielstand-Code, kaputte Werte');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(async()=>{const P=__T.PROG,K=__T.K;P.gm={dm:2,zm:1};P.st.gp_dm=250;P.st.gp_zm=70;P.st.rK=9;P.ut=Date.now();
     const code=await K.code(),o=K.san(await K.fromCode(code));const a={gm:o.gm,gp:o.st.gp_dm,rK:o.st.rK,gpm:o.gpm};
     const rem=JSON.parse(JSON.stringify(P));rem.gm={dm:4,gg:1};rem.st.gp_dm=1200;rem.st.gp_gg=60;rem.st.rK=5;rem.ut=Date.now()-60000;K.merge(rem);const Q=__T.PROG;
     const b={gm:Q.gm,gp:Q.st.gp_dm,gg:Q.st.gp_gg,rK:Q.st.rK,c0:Q.coins,nach:K.gmChk().length,c1:Q.coins};
     const s=K.san({xp:100,gm:{dm:99,zm:-3,xx:4,gg:'2'},gpm:1,st:{}});return{a,b,s:s.gm}});
   check(r.a.gm.dm===2&&r.a.gm.zm===1&&r.a.gp===250&&r.a.rK===9&&r.a.gpm===1,'Spielstand-Code nimmt Stufen, Punkte und Rekorde mit',r.a);
   check(r.b.gm.dm===4&&r.b.gm.zm===1&&r.b.gm.gg===1&&r.b.gp===1200&&r.b.gg===60&&r.b.rK===9,'Abgleich: je Spielart gilt die höhere Stufe und der höhere Punktestand, Rekorde das Maximum',r.b);
   check(r.b.nach===0&&r.b.c1===r.b.c0,'Nach dem Abgleich gibt es keine Stufen-Belohnung doppelt',{nach:r.b.nach});
   check(r.s.dm===5&&!('xx' in r.s)&&(r.s.zm|0)===0&&r.s.gg===2,'Unsinnige Werte im Spielstand werden bereinigt (Stufe 99 → 5, unbekannte Spielart weg)',r.s);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n9 · Anzeige: Fortschritt-Fenster, Karte im Menü, Ergebnisbildschirm');
  const GR=[['PC',{width:1280,height:720},{}],['Handy quer',{width:568,height:320},{hasTouch:true,isMobile:true}],['Handy hoch',{width:390,height:780},{hasTouch:true,isMobile:true}]];
  const sv=()=>save({xp:60000,coins:3200,gems:40,gpm:1,gm:{dm:3,rounds:3,zm:1},st:{matches:140,wins:61,kills:1900,hs:300,dmg:240000,mk_blaster:160,mh_blaster:30,rounds:120,m_dm:60,w_dm:30,m_zm:10,m_rounds:40,w_rounds:20,gp_dm:900,gp_rounds:600,gp_zm:150,bestS:5,rK:12,rD:2500,rH:3,rX:700}});
  for(const lang of['de','en'])for(const[nm,vp,ctx]of GR){if(lang==='en'&&nm==='Handy hoch')continue;const tag=' ('+nm+', '+lang+')';
   const t=await L.open({patch:PT,vp,ctx,ls:sv()});await L.toMenu(t);const p=t.p;if(lang==='en')await p.evaluate(()=>__T.lang('en'));await p.waitForTimeout(300);
   const pf=await p.evaluate(()=>{const e=document.querySelector('#prof .pf-n');return e?e.innerText.replace(/\s+/g,' '):''});
   check(lang==='de'?/Aufgaben \d\/\d · Woche \d\/\d/.test(pf):/Quests \d\/\d · Week \d\/\d/.test(pf),'Karte im Hauptmenü zeigt Aufgaben und nächstes Ziel'+tag,pf);
   await p.evaluate(()=>document.querySelector('#prof').click());await p.waitForTimeout(500);
   const o=await p.evaluate(()=>{const Q=s=>[...document.querySelectorAll(s)],vis=e=>e.getClientRects().length>0,W=innerWidth;
     const tabs=Q('#progTabs button').map(b=>{const r=b.getBoundingClientRect();return{v:b.dataset.v,on:b.classList.contains('on'),in:r.left>=-1&&r.right<=W+1,fit:b.scrollWidth<=b.clientWidth+1}});
     const cells=Q('#progL .ovc'),cut=cells.filter(c=>{const b=c.querySelector('.ovc-m>b');return b.scrollWidth>b.clientWidth+1}).map(c=>c.innerText.slice(0,30));
     return{tabs,h:Q('#progL .ovh').map(e=>e.firstChild.textContent),cells:cells.length,cut,wide:Q('#progL>*').filter(e=>e.getBoundingClientRect().right>W+1).length,rec:Q('#progL .ovrec span').length,txt:document.querySelector('#progL').innerText.replace(/\s+/g,' ')}});
   check(o.tabs.length===5&&o.tabs[0].v==='ov'&&o.tabs[0].on&&o.tabs.every(x=>x.in&&x.fit),'Fünf Reiter, „Übersicht“ zuerst und gewählt, alle im Bild und ohne abgeschnittenen Text'+tag,o.tabs.filter(x=>!x.in||!x.fit));
   check(o.h.length===6&&o.cells>=6+7+1+6&&o.rec>=11,'Übersicht: Ziele, Aufgaben, Spielarten, Waffen, Sammlung, Rekorde'+tag,{titel:o.h,kacheln:o.cells,rekorde:o.rec});
   check(o.cut.length===0&&o.wide===0,'Kein Name abgeschnitten, nichts ragt aus dem Bild'+tag,o.cut);
   if(lang==='de')check(/Deathmatch Silber 900 \/ 1\.000 Punkte · 60 Matches Gold: \+2\.000/.test(o.txt)&&/Meiste Abschüsse in einem Match 12/.test(o.txt),'Inhalte stimmen: Deathmatch Silber 900/1.000, Rekord 12 Abschüsse'+tag,o.txt.slice(0,200));
   else check(/Deathmatch Silver 900 \/ 1,000 Points/.test(o.txt)&&!/Übersicht|Aufgaben|Spielart|Sammlung|Rekorde|geschafft|Nächste|Stufe|Abschüsse|Punkte|Heute|Woche|Medaillen|Spielzeit/.test(o.txt),'Englisch ohne deutsche Reste'+tag,o.txt.slice(0,300));
   // alle Reiter einmal öffnen
   const tb=await p.evaluate(()=>{const out={};for(const b of document.querySelectorAll('#progTabs button')){b.click();out[b.dataset.v]=document.querySelector('#progL').children.length}return out});
   check(Object.values(tb).every(n=>n>0),'Jeder Reiter zeigt Inhalt'+tag,tb);
   const ac=await p.evaluate(()=>{document.querySelector('#progTabs [data-v=ach]').click();const R=[...document.querySelectorAll('#progL .pr')];return{rows:R.length,tr:__T.K.tracks().length,pips:document.querySelectorAll('#progL .pips i').length,on:document.querySelectorAll('#progL .pips i.on').length,first:R[0].innerText.replace(/\s+/g,' '),
     done:Object.keys(__T.PROG.ach).length,stat:document.querySelector('#progS').innerText.replace(/\s+/g,' ')}});
   check(ac.rows===ac.tr&&ac.pips>=60&&ac.on===ac.done,'Erfolge: eine Zeile je Reihe, Striche zeigen die geschafften Stufen'+tag,{zeilen:ac.rows,striche:ac.pips,an:ac.on,geschafft:ac.done});
   if(lang==='de')check(/Abschüsse IV 2\.500 Abschüsse 1\.900\/2\.500 \+800/.test(ac.first),'Gezeigt wird die nächste offene Stufe mit ihrer Belohnung'+tag,ac.first);
   await p.evaluate(()=>document.querySelector('#progDone').click());await p.waitForTimeout(300);
   if(nm==='Handy hoch'){check(t.errs.length===0,'keine Fehler'+tag,t.errs.slice(0,2));await t.close();continue}
   // Ergebnisbildschirm
   check(await L.start(t,'dm'),'Deathmatch startet'+tag);
   await p.evaluate(()=>{const G=__T.G(),me=__T.me();Object.assign(G.ms,{k:14,hs:4,r:0,d:2900,bs:6,t:240});G.ms.w[0]={k:11,hs:4,d:2500};__T.K.showEnd(me)});await p.waitForTimeout(600);
   const e0=await p.evaluate(()=>{const R=document.querySelector('#endR');return{md:(R.querySelector('.rw-md')||{}).innerText||'',svg:!!R.querySelector('.rw-md svg.medal'),pgHid:!!R.querySelector('.rw-pg.hid'),w0:[...R.querySelectorAll('.rw-pg .xpbar i')].map(b=>b.style.width)}});
   check(e0.svg&&(lang==='de'?/Platin-Medaille/i.test(e0.md)&&/\+50 % Coins/.test(e0.md):/Platinum medal/i.test(e0.md)),'Medaille mit Coin-Bonus steht unter Level und XP'+tag,e0.md.replace(/\s+/g,' '));
   check(e0.pgHid,'Der Fortschritts-Block erscheint erst nach den XP-Posten'+tag);
   await p.evaluate(()=>document.querySelector('#endR .rw-top').click());await p.waitForTimeout(900);
   const e1=await p.evaluate(()=>{const R=document.querySelector('#endR'),B=[...R.querySelectorAll('.rw-pg .xpbar i')],T=document.querySelector('#end table').getBoundingClientRect(),E=R.getBoundingClientRect(),m=document.querySelector('#toMenu').getBoundingClientRect();
     return{pg:!!R.querySelector('.rw-pg:not(.hid)'),rows:R.querySelectorAll('.rw-pg .nx').length,ok:B.every(b=>Math.abs(parseFloat(b.style.width)-parseFloat(b.dataset.f))<.2),w1:B.map(b=>b.style.width),rec:R.querySelectorAll('.rw-list .rec').length,txt:R.innerText.replace(/\s+/g,' '),vorTab:E.top<T.top,menu:m.top>=0&&m.bottom<=innerHeight+1}});
   check(e1.pg&&e1.rows>=2&&e1.ok&&e1.w1.join()!==e0.w0.join(),'Nach dem Tippen: Balken für Spielart, Waffe und Aufgaben stehen auf dem neuen Stand'+tag,{vorher:e0.w0,nachher:e1.w1});
   check(e1.rec>=3,'Neue Rekorde werden gezeigt'+tag,e1.rec);
   if(lang==='de')check(/Spielart Deathmatch: Gold/.test(e1.txt)&&/Meisterschaft Blaster: Gold/.test(e1.txt)&&/Neuer Rekord: Meiste Abschüsse in einem Match 14 vorher 12/.test(e1.txt),'Texte: Spielart Deathmatch: Gold, Meisterschaft Blaster: Gold, Neuer Rekord … 14 vorher 12'+tag,e1.txt.slice(0,200));
   else check(/Game mode Deathmatch: Gold/.test(e1.txt)&&/New record/.test(e1.txt)&&!/Spielart|Medaille|Leistung|Rekord|Fortschritt|Einsatzzeit|aufgabe|vorher|Abschüsse/.test(e1.txt),'Englisch ohne deutsche Reste'+tag,e1.txt.slice(0,300));
   check(nm==='PC'?!e1.vorTab:e1.vorTab,nm==='PC'?'Am PC steht die Tabelle oben, die Belohnungen darunter'+tag:'Am Handy stehen die Belohnungen vor der Tabelle'+tag,e1.vorTab);
   check(e1.menu,'„Menü“-Knopf ist im Bild'+tag);
   // nicht gewertetes Match: Hinweis statt Medaille
   await p.evaluate(()=>{const G=__T.G(),me=__T.me();G.ms=Object.assign(__T.MS(),{k:0,hs:0,r:0,d:0,bs:0,t:15});__T.K.showEnd(me)});await p.waitForTimeout(500);
   const e2=await p.evaluate(()=>{const R=document.querySelector('#endR'),m=R.querySelector('.rw-md');return{m0:!!m&&m.classList.contains('m0'),txt:m?m.innerText.replace(/\s+/g,' '):'',svg:!!R.querySelector('.rw-md svg.medal')}});
   check(e2.m0&&!e2.svg&&(lang==='de'?/Keine Wertung/i.test(e2.txt):/Not counted/i.test(e2.txt)),'Nicht gewertetes Match zeigt „Keine Wertung“ statt einer Medaille'+tag,e2.txt);
   check(t.errs.length===0,'keine Fehler'+tag,t.errs.slice(0,2));await t.close()}

  console.log('\n10 · Alter Spielstand (0.51) lädt ohne Verlust');
  {const alt={tut:2,xp:20000,coins:4321,gems:77,pr:1,prw:[1],boxes:{b:2},own:{s:[0,3,5],h:[0,2],w:[0,1],t:[0],k:[0],d:[0],v:[]},ach:{k1:1,k100:1,w1:1,m10:1,sk:1},ms:{blaster:2},st:{matches:25,wins:9,kills:420,hs:60,dmg:90000,mk_blaster:90,mh_blaster:10,m_dm:20,w_dm:8,m_rounds:5,w_rounds:1,bestS:4}};
   const t=await L.open({patch:PT,ls:save(alt)});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(()=>{const P=__T.PROG;return{xp:P.xp,pr:P.pr,coins:P.coins,gems:P.gems,b:P.boxes.b|0,s:P.own.s.join(),ach:Object.keys(P.ach).length,ms:P.ms.blaster,m:P.st.matches,k:P.st.kills,gm:P.gm,gp:P.st.gp_dm}});
   check(r.xp===20000&&r.pr===1&&r.s.startsWith('0,3,5')&&r.m===25&&r.k===420&&r.ms>=2,'Level, Prestige, Skins, Zähler und Waffen-Meisterschaft bleiben (der Prestige-Skin 44 kommt wie seit 0.45.1 dazu)',r);
   check(r.coins>=4321&&r.gems>=77&&r.b>=2&&r.ach>=5,'Coins, Juwelen, Kisten und Erfolge werden nicht weniger',{coins:r.coins,gems:r.gems,kisten:r.b,erfolge:r.ach});
   check(r.gp===280&&r.gm.dm===2&&r.gm.rounds===1,'Spielart-Meisterschaft ist aus den alten Matches berechnet (Deathmatch 280 Punkte → Stufe 2)',{gp:r.gp,gm:r.gm});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  L.done();
})().catch(e=>{console.error(e);process.exit(1)});
