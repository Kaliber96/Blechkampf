// Wochenaufgaben (seit 0.45.2, Wunsch von Kaliber96: „weekly quests, die länger dauern, für mehr Cash“).
// Geprüft:
//  1. Aufgabenliste: 18 Aufgaben (5 leichte, 6 mittlere, 7 schwere), jede mit Pass-Punkten und Belohnung; Ziele und Belohnung steigen mit der Stufe;
//     jede Wochenaufgabe ist deutlich mehr wert als die größte Tagesaufgabe; jede Zählart gibt es auch bei den Tagesaufgaben (also wird sie wirklich gezählt).
//  2. Wechsel: über 600 Wochen immer eine leichte, eine mittlere, eine schwere; nie dieselbe Zählart zweimal in einer Woche; keine Aufgabe in zwei Wochen
//     hintereinander; jede kommt dran. Die Woche wechselt Montag 0 Uhr (Montag bis Sonntag gleich, Sonntag → Montag anders).
//  3. Zählung: Stand bei Wochenbeginn wird abgezogen (alte Abschüsse zählen nicht); Belohnung (Coins, Juwelen, Kiste, Pass-Punkte) genau einmal;
//     neue Woche setzt Stand und „geschafft“ zurück; Spielstand ohne Wochenaufgaben (vor 0.45.2) läuft; Spielstand-Code behält den Stand.
//  4. Echtes Matchende: die geschaffte Wochenaufgabe steht im Ergebnisbildschirm mit Belohnung, Coins und Pass-Punkte kommen an.
//  5. Blech-Pass zeigt drei Wochenaufgaben mit Stufe, Fortschritt, Belohnung und Hinweis (Deutsch und Englisch, in Englisch kein deutscher Aufgabentext).
// Grenze: Wie das Pass-Fenster auf jedem Handy aussieht, prüft dieser Test nicht; auch nicht, ob die Belohnungen sich über Wochen gut anfühlen.
// Aufruf: node tests/wochen.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
const PT=s=>s.replace('window.__T={','window.__T={WPOOL,QPOOL,wPick,wNo,bpW,bpCheckW,wProg,bpS,stAdd,showEnd,progCode,progFromCode,sanProg,PRG:()=>PROG,');
(async()=>{
  console.log('1 · Aufgabenliste');
  {const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify({...PR,st:{kills:500,matches:40}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   const a=await t.p.evaluate(()=>{const P=__T.WPOOL,D=__T.QPOOL,per=[0,1,2].map(k=>P.filter(q=>q.t===k).length);
     const val=q=>(q.c||0)+(q.g||0)*30+(q.b==='b'?90:q.b==='g'?250:0);
     const rng=[0,1,2].map(k=>{const v=P.filter(q=>q.t===k).map(val);return[Math.min(...v),Math.max(...v)]});
     const dmax=Math.max(...D.map(q=>(q.c||0)+(q.g||0)*30+(q.b==='b'?90:0)));
     const ziel=[0,1,2].map(k=>{const m={};for(const q of P.filter(q=>q.t===k))m[q.k]=q.v;return m});
     const dz={};for(const q of D)dz[q.k]=Math.max(dz[q.k]||0,q.v);
     return{n:P.length,per,rng,dmax,lohn:P.every(q=>q.tk>0&&(q.c||q.g||q.b)),pp:[0,1,2].map(k=>[...new Set(P.filter(q=>q.t===k).map(q=>q.tk))].join()),
       fremd:P.filter(q=>!D.some(d=>d.k===q.k)).map(q=>q.k),
       klein:P.filter(q=>q.v<=(dz[q.k]||0)).map(q=>q.k+':'+q.v)}});
   check(a.n===18&&a.per.join()==='5,6,7'&&a.lohn,'18 Wochenaufgaben (5 leichte, 6 mittlere, 7 schwere), jede mit Pass-Punkten und Belohnung',a);
   check(a.rng[0][1]<a.rng[1][0]&&a.rng[1][1]<a.rng[2][0],'Belohnung steigt mit der Stufe (leicht < mittel < schwer)',a.rng);
   check(a.rng[0][0]>a.dmax*3,'Schon die leichteste Wochenaufgabe ist mehr als dreimal so viel wert wie die beste Tagesaufgabe',{woche:a.rng[0][0],tag:a.dmax});
   check(a.fremd.length===0&&a.klein.length===0,'Jede Zählart gibt es auch bei den Tagesaufgaben, und jedes Wochenziel ist größer als jedes Tagesziel dieser Art',a);
   check(a.pp.join('|')==='1000|2000|3500','Pass-Punkte steigen mit der Stufe (1.000 / 2.000 / 3.500)',a.pp);
   check(t.errs.length===0,'keine Fehler (1)',t.errs.slice(0,2));await t.close()}

  console.log('2 · Wechsel von Woche zu Woche');
  {const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   const a=await t.p.evaluate(()=>{const P=__T.WPOOL,seen=new Map(),bad=[],gaps=[];let twice=0,gleich=0;
     for(let W=2900;W<2900+600;W++){const ids=__T.wPick(W);if(ids.length!==3||ids.some((i,k)=>!P[i]||P[i].t!==k))bad.push([W,ids]);if(new Set(ids.map(i=>P[i].k)).size!==3)gleich++;
       if(W>2900){const prev=__T.wPick(W-1);if(ids.some((i,k)=>prev[k]===i))twice++}
       for(const i of ids){if(seen.has(i))gaps.push(W-seen.get(i));seen.set(i,W)}}
     const w=(y,m,d,h)=>__T.wNo(new Date(y,m,d,h||0,0,0));
     // 5.1.2026 war ein Montag
     return{bad:bad.slice(0,3),gleich,twice,all:seen.size,maxGap:Math.max(...gaps),
       moSo:[w(2026,0,5),w(2026,0,5,23),w(2026,0,7),w(2026,0,11,23)].every(x=>x===w(2026,0,5)),soMo:w(2026,0,12)===w(2026,0,5)+1&&w(2026,0,4,23)===w(2026,0,5)-1,
       ids:__T.wPick(__T.wNo(new Date())).join()!==__T.wPick(__T.wNo(new Date())+1).join()}});
   check(a.bad.length===0&&a.gleich===0,'Jede Woche genau eine leichte, eine mittlere und eine schwere – nie dieselbe Zählart zweimal',a);
   check(a.twice===0&&a.ids,'Keine Aufgabe in zwei Wochen hintereinander; nächste Woche gibt es andere',a.twice);
   check(a.all===18&&a.maxGap<=40,'Über 600 Wochen kommt jede Aufgabe dran, und keine bleibt lange aus',{alle:a.all,maxAbstand:a.maxGap});
   check(a.moSo&&a.soMo,'Die Woche wechselt Montag 0 Uhr (Montag bis Sonntag gleich, Sonntagabend → Montag früh neu)',a);
   check(t.errs.length===0,'keine Fehler (2)',t.errs.slice(0,2));await t.close()}

  console.log('3 · Zählung und Belohnung');
  {const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify({...PR,st:{kills:500,matches:40,wins:7}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   const a=await t.p.evaluate(()=>{const PRG=__T.PRG(),W=__T.bpW(),P=__T.WPOOL,f=k=>P.findIndex(q=>q.k===k);
     const ok0=W.v===1&&W.ids.length===3&&W.done.length===0&&W.b.kills===500&&W.b.matches===40;
     // Wochenaufgaben auf „Erledige 300 Gegner“ (mittel, 1200 Coins), „Spiele 5 Partien Zombies“ (leicht, 500 + 3 Juwelen) und „Gewinne 4 Team-Deathmatches“ (schwer) setzen
     W.ids=[f('m_zm'),f('kills'),f('w_tdm')];W.done=[];for(const q of P)W.b[q.k]=+PRG.st[q.k]||0;
     const c0=PRG.coins,g0=PRG.gems|0,tok0=__T.bpS().tok,p0=__T.wProg(W.ids[1]);
     __T.stAdd('kills',299);const z1=__T.bpCheckW().length,p1=__T.wProg(W.ids[1]);
     __T.stAdd('kills',1);const o=__T.bpCheckW(),z2=o.length,c1=PRG.coins,tok1=__T.bpS().tok;
     const o2=__T.bpCheckW().length;
     __T.stAdd('m_zm',5);const o3=__T.bpCheckW(),g1=PRG.gems|0;
     return{ok0,p0,z1,p1,z2,name:o[0]&&o[0].n,dc:c1-c0,dtok:tok1-tok0,o2,z3:o3.length,dg:g1-g0,done:W.done.length,dc3:PRG.coins-c0}});
   check(a.ok0,'Wochenstand wird beim ersten Aufruf angelegt (3 Aufgaben, Zähler als Ausgangswert, nichts geschafft)',a);
   check(a.p0===0&&a.z1===0&&a.p1===299,'Alte Abschüsse zählen nicht; bei 299 von 300 Abschüssen noch keine Belohnung',{p0:a.p0,z1:a.z1,p1:a.p1});
   check(a.z2===1&&a.dc===1200&&a.dtok===2000&&/^Woche: Erledige 300 Gegner/.test(a.name||''),'Der 300. Abschuss zahlt 1.200 Coins und 2.000 Pass-Punkte aus (Meldung mit „Woche:“)',a);
   check(a.o2===0&&a.done===2,'Die Belohnung gibt es nur einmal',a);
   check(a.z3===1&&a.dg===3&&a.dc3===1700,'Leichte Aufgabe: 500 Coins und 3 Juwelen',a);
   // Neue Woche
   const b=await t.p.evaluate(()=>{const PRG=__T.PRG(),W=__T.bpW(),w0=W.w;PRG.bpw.w=w0-1;PRG.bpw.done=[0,1];PRG.bpw.b.kills=0;const N=__T.bpW();return{w:N.w===w0,done:N.done.length,kills:N.b.kills,ids:N.ids.length}});
   check(b.w&&b.done===0&&b.kills===800&&b.ids===3,'Neue Woche: neue Aufgaben, Ausgangswert neu, „geschafft“ zurückgesetzt',b);
   // Spielstand-Code
   const c=await t.p.evaluate(async()=>{const PRG=__T.PRG(),W=__T.bpW();W.done=[W.ids[0]];const code=await __T.progCode(),r=await __T.progFromCode(code),s=__T.sanProg(r);return{w:s.bpw&&s.bpw.w===W.w,done:s.bpw&&s.bpw.done.join()===String(W.ids[0]),ids:s.bpw&&s.bpw.ids.join()===W.ids.join()}});
   check(c.w&&c.done&&c.ids,'Spielstand-Code behält die Wochenaufgaben',c);
   check(t.errs.length===0,'keine Fehler (3)',t.errs.slice(0,2));await t.close()}
  {// Spielstand aus 0.45.1: kein bpw
   const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify({...PR,st:{kills:12}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   const a=await t.p.evaluate(()=>{const W=__T.bpW();return{ids:W.ids.length,b:W.b.kills}});
   check(a.ids===3&&a.b===12&&t.errs.length===0,'Spielstand ohne Wochenaufgaben (vor 0.45.2) läuft, Zähler beginnt beim heutigen Stand',[a,t.errs.slice(0,2)]);await t.close()}

  console.log('4 · Echtes Matchende');
  {const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify({...PR,st:{matches:30}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const e=await t.p.evaluate(()=>{const PRG=__T.PRG(),W=__T.bpW(),P=__T.WPOOL;W.ids=[P.findIndex(q=>q.k==='matches'),P.findIndex(q=>q.k==='dmg'),P.findIndex(q=>q.k==='w_tdm')];W.done=[];
     for(const q of P)W.b[q.k]=+PRG.st[q.k]||0;W.b.matches=(+PRG.st.matches||0)-14; // ein Match fehlt
     const G=__T.G(),me=__T.me();Object.assign(G.ms,{k:9,r:0,d:2500,de:1,t:300});const c0=PRG.coins,tok0=__T.bpS().tok;__T.showEnd(me);return{c0,tok0}});
   const r=await wait(t.p,()=>{const R=document.querySelector('#endR');return R&&/Woche/.test(R.textContent)?R.innerText:null},8000);
   const z=await t.p.evaluate(()=>{const PRG=__T.PRG(),W=__T.bpW();return{done:W.done.length,coins:PRG.coins,tok:__T.bpS().tok}});
   check(z.done===1&&z.coins>=e.c0+600,'Das 15. Match der Woche zahlt 600 Coins zusätzlich aus',{...z,vorher:e.c0});
   check(!!r&&/Woche: Spiele 15 Matches/.test(r)&&/\+600/.test(r)&&/1\.?000 P/.test(r),'Der Ergebnis-Bildschirm zeigt die Wochenaufgabe mit Belohnung',r&&r.replace(/\s+/g,' ').slice(0,300));
   check(t.errs.length===0,'keine Fehler (4)',t.errs.slice(0,2));await t.close()}

  console.log('5 · Anzeige im Blech-Pass');
  for(const lang of ['de','en']){const t=await L.open({patch:PT,ls:{'blechduell-prog':JSON.stringify({...PR,st:{matches:3,kills:20}}),'blechduell-opt':JSON.stringify({...OP,lang})}});await L.toMenu(t);
   await t.p.click('#toBp');await t.p.waitForTimeout(600);
   const q=await t.p.evaluate(()=>{const it=[...document.querySelectorAll('#bpW .bpqi')].map(e=>e.innerText.replace(/\s+/g,' ').trim());const h=document.querySelector('#bp .bpwh'),ns=[...document.querySelectorAll('#bp .bpqn')].map(e=>e.innerText);
     return{it,h:h?h.innerText:'',ns,tag:document.querySelectorAll('#bpQ .bpqi').length}});
   const ok=q.it.length===3&&q.tag===3&&(lang==='de'?/LEICHT|Leicht/i.test(q.it[0])&&/MITTEL/i.test(q.it[1])&&/SCHWER/i.test(q.it[2])&&/wochenaufgaben/i.test(q.h)&&q.ns.some(x=>/Montag/.test(x))&&q.it.every(x=>/0\//.test(x)||/\d\/\d/.test(x))
     :/EASY/i.test(q.it[0])&&/MEDIUM/i.test(q.it[1])&&/HARD/i.test(q.it[2])&&/Weekly/i.test(q.h)&&q.ns.some(x=>/Monday/.test(x))&&!/Spiele|Gewinne|Erledige|Mache|Überstehe|Montag|Wochen|Uhr/.test(q.it.join(' ')+q.h+q.ns.join(' ')));
   check(ok,`Blech-Pass zeigt Tages- und drei Wochenaufgaben mit Stufe, Fortschritt, Belohnung und Hinweis (${lang})`,q);
   // Fenster bleibt bedienbar: Leiste und „Alles abholen“ im Bild
   const v=await t.p.evaluate(()=>{const r=e=>{const b=document.querySelector(e).getBoundingClientRect();return[Math.round(b.left),Math.round(b.top),Math.round(b.right),Math.round(b.bottom)]};return{vw:innerWidth,vh:innerHeight,all:r('#bpAll'),trk:r('#bpTrack')}});
   check(v.all[2]<=v.vw+1&&v.trk[2]<=v.vw+1,`Pass-Leiste und Knopf liegen im Bild (${lang})`,v);
   check(t.errs.length===0,`keine Fehler (5, ${lang})`,t.errs.slice(0,2));await t.close()}
  L.done()})();
