// Fortschritt 2.0 (seit 0.44, Wunsch von Kaliber96: Level 1–100+, Bonus-XP für Kopfschüsse und Serien, Meilensteine, Prestige nach dem Höchstlevel,
// hochwertiger Ergebnisbildschirm, „sauberes Speichern, keine doppelten Belohnungen“).
// Geprüft: Zählung im Match (Kopfschüsse, Serie, je Waffe), neue XP-Posten, Level-Deckel 100 mit Überschuss-Coins, Meilensteine, Prestige (Belohnung genau
// einmal, Rang bleibt), Umrechnung alter Spielstände über Level 100, Abgleich zweier Geräte (Prestige und XP als Paar), Spielstand-Code, Ergebnisbildschirm
// (Kacheln, XP-Posten, „Als Nächstes“, Überspringen, keine Töne/Zeitgeber nach dem Verlassen), Prestige-Knopf im Fortschritt-Fenster, Englisch.
// Mit 0.43 schlagen fast alle Prüfungen fehl (es gibt weder Prestige noch Deckel noch die neuen Posten).
// Grenze: Wie es aussieht und klingt, prüft dieser Test nicht (dafür Fotos); auch nicht, ob sich das Tempo des Aufstiegs gut anfühlt.
// Aufruf: node tests/fortschritt.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={FP:{xpMax:()=>xpMax(),lvXp:l=>lvXp(l),cur:()=>curLv(),tot:()=>totLv(),rank:()=>myRank(),rankOf:t=>rankOf(t),can:()=>prestigeCan(),go:()=>doPrestige(),'+
  'merge:o=>mergeProg(o),san:o=>sanProg(o),unl:(a,b)=>lvUnlocks(a,b),WSK:()=>WSK,code:()=>progCode(),fromCode:c=>progFromCode(c),fin:()=>!!rwFin,timers:()=>rwTimers.length,zmRxp:r=>zmRxp(r),showEnd:c=>showEnd(c),renderProgOv:()=>renderProgOv(),bpQ:()=>bpQ()},');
const save=o=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify({nick:'Test'})});
(async()=>{
  console.log('1 · Alter Spielstand über Level 100 wird in Prestige umgerechnet');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
   const X=await p.evaluate(()=>({l130:__T.FP.lvXp(130),l999:__T.FP.lvXp(999),max:__T.FP.xpMax()}));await t.close();
   const t2=await L.open({patch:PT,ls:save({xp:X.l130+50,gems:10})});await L.toMenu(t2);
   const r=await t2.p.evaluate(()=>{const P=__T.PROG,c=__T.FP.cur(),W=__T.FP.WSK(),sk=W.findIndex(s=>s.ps===1);return{pr:P.pr,l:c.l,cur:c.cur,tot:__T.FP.tot(),rk:__T.FP.rank(),rk130:__T.FP.rankOf(130),prw:P.prw,gems:P.gems,box:(P.boxes&&P.boxes.m)|0,sk,own:P.own.w.includes(sk),xp:P.xp,max:__T.FP.xpMax()}});
   check(r.pr===1&&r.l===30&&r.cur===50&&r.tot===130,'Level 130 wird zu Prestige 1, Level 30 (XP im Level bleiben)',r);
   check(r.rk===r.rk130,'Der Rang bleibt gleich (Gesamtlevel 130)',{rang:r.rk,vorher:r.rk130});
   check(r.prw.includes(1)&&r.gems===30&&r.box===0,'Umrechnung gibt keine Prestige-Juwelen oder -Kisten (zählen als erhalten); 20 Juwelen kommen seit 0.52 vom Erfolg „Level II“ (Gesamtlevel 100)',{prw:r.prw,juwelen:r.gems,mega:r.box});
   check(r.sk>0&&r.own,'Der Prestige-1-Waffenskin gehört dem Spieler trotzdem',{index:r.sk,besitz:r.own});
   check(r.max===X.max&&Number.isInteger(r.max),'Die XP-Grenze für Level 100 ist eine ganze Zahl (sonst fiele Level 100 nach dem Neuladen auf 99)',r.max);
   // Zweites Laden: nichts ändert sich mehr (keine zweite Umrechnung)
   const r2=await t2.p.evaluate(()=>{const P=__T.FP.san(JSON.parse(JSON.stringify(__T.PROG)));return{pr:P.pr,xp:P.xp}});
   check(r2.pr===1&&r2.xp===r.xp,'Erneutes Laden rechnet nicht noch einmal um',r2);
   check(t2.errs.length===0,'keine Fehler',t2.errs.slice(0,2));await t2.close();
   const t3=await L.open({patch:PT,ls:save({xp:X.l999})});await L.toMenu(t3);
   const r3=await t3.p.evaluate(()=>({pr:__T.PROG.pr,l:__T.FP.cur().l,tot:__T.FP.tot()}));
   check(r3.pr===9&&r3.l===99&&r3.tot===999,'Level 999 wird zu Prestige 9, Level 99',r3);await t3.close()}

  console.log('\n2 · Zählung im Match und neue XP-Posten');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const G=__T.G(),me=__T.me(),wi=me.st.wi|0,bots=G.players.filter(q=>q!==me);const ms=__T.MS();
     const kill=(b,head)=>{b.alive=true;b.hp=b.st.maxHp;b.spT=0;b.shield=0;__T.hurt(b,99999,me,{head,fx:1})};
     kill(bots[0],true);kill(bots[0],false);kill(bots[0],true);const a={k:ms.k,hs:ms.hs,cs:ms.cs,bs:ms.bs,w:ms.w[wi]?{k:ms.w[wi].k,hs:ms.w[wi].hs}:null};
     // Granate/ohne Waffe: zählt als Abschuss, aber nicht für die Waffe
     bots[0].alive=true;bots[0].hp=bots[0].st.maxHp;bots[0].spT=0;__T.hurt(bots[0],99999,me,{});const b={k:ms.k,wk:ms.w[wi].k};
     // Selbst sterben: Serie beginnt neu, die beste bleibt
     const bot=bots[1]||bots[0];bot.alive=true;me.shield=0;me.spT=0;__T.hurt(me,99999,bot,{fx:1});const c={cs:ms.cs,bs:ms.bs};
     return{a,b,c,wi}});
   check(r.a.k===3&&r.a.hs===2,'Drei Abschüsse, zwei davon mit Kopfschuss',r.a);
   check(!!r.a.w&&r.a.w.k===3&&r.a.w.hs===2,'Je Waffe gezählt (Abschüsse und Kopfschüsse der gehaltenen Waffe)',r.a.w);
   check(r.b.k===4&&r.b.wk===3,'Abschuss ohne Waffe (z. B. Granate) zählt nicht für die Waffe',r.b);
   check(r.c.cs===0&&r.c.bs===4,'Nach dem eigenen Tod beginnt die Serie neu, die beste Serie (4) bleibt',r.c);
   const a=await p.evaluate(()=>{const G=__T.G();Object.assign(G.ms,{k:12,hs:3,r:0,d:2400,bs:5,fl:0,t:300});const R=__T.award();return{parts:R.parts,xp:R.xp,mult:R.mult,hs:R.hs,bs:R.bs,w:R.w,st:{hs:__T.PROG.st.hs,bestS:__T.PROG.st.bestS}}});
   const P=Object.fromEntries(a.parts);
   check(P['Kopfschüsse ×3']===45,'Posten „Kopfschüsse ×3“: 45 XP (15 je Kopfschuss)',a.parts);
   check(P['Beste Serie: 5']===60,'Posten „Beste Serie: 5“: 60 XP (20 je Abschuss ab dem dritten)',P['Beste Serie: 5']);
   check(a.st.hs>=3&&a.st.bestS===5,'Statistik merkt sich Kopfschüsse und beste Serie',a.st);
   check(Array.isArray(a.w)&&a.w.length>=1&&a.w[0].k>=3,'Ergebnis nennt die benutzten Waffen',a.w);
   const z=await p.evaluate(()=>[1,10,20,30].map(r=>__T.FP.zmRxp(r)));
   check(z[0]===37&&z[1]===460&&z[2]===1120&&z[3]===1980,'Zombie-Runden-XP steigen mit der Runde (1: 37, 10: 460, 20: 1120, 30: 1980)',z);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n3 · Level-Deckel 100, Meilensteine, Überschuss wird zu Coins');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const P=__T.PROG,G=__T.G(),Q=__T.FP.bpQ();Q.done=Q.ids.slice(); // Tagesaufgaben ruhigstellen (sonst kämen je nach Tag Juwelen dazu)
     P.xp=__T.FP.xpMax()-100;P.pr=0;const g0=P.gems|0,m0=(P.boxes&&P.boxes.m)|0;Object.assign(G.ms,{k:10,hs:0,r:0,d:2000,bs:0,t:300});const R=__T.award();
     const a={l:R.after.l,max:!!R.after.max,xp:P.xp,cap:__T.FP.xpMax(),ovc:R.ovc,mst:R.mst,dg:(P.gems|0)-g0,dm:((P.boxes&&P.boxes.m)|0)-m0,rank:R.rankUp,ag:R.ach.reduce((s,x)=>s+(x.g|0),0),aid:R.ach.map(x=>x.id)};
     G.ms=Object.assign(__T.MS(),{k:10,hs:0,r:0,d:2000,bs:0,t:300});const c0=P.coins;const R2=__T.award();a.b={ups:R2.ups.length,xp:P.xp,ovc:R2.ovc,coins:R2.coins,dc:P.coins-c0,l:R2.after.l};return a});
   check(r.l===100&&r.max&&r.xp===r.cap,'Level 100 ist das Höchstlevel, die XP bleiben an der Grenze stehen',r);
   check(r.ovc>0,'XP über der Grenze werden zu Coins',r.ovc);
   check(r.mst.some(m=>m.l===100&&m.b==='m'&&m.g===50)&&r.dm>=1,'Meilenstein Level 100: Mega-Kiste und 50 Juwelen',{mst:r.mst,mega:r.dm});
   check(r.dg===50+(r.rank!=null?25:0)+r.ag&&r.ag===20&&r.aid.includes('lvl_100'),'Juwelen genau einmal: 50 (Meilenstein) plus 25 bei neuem Rang plus 20 vom Erfolg „Level II“ (seit 0.52)',{juwelen:r.dg,rang:r.rank,erfolge:r.aid});
   check(r.b.ups===0&&r.b.l===100&&r.b.xp===r.cap&&r.b.ovc>0&&r.b.dc>=r.b.ovc,'Weiteres Match auf Level 100: kein Aufstieg, nur Coins',r.b);
   const u=await p.evaluate(()=>__T.FP.unl(1,10).map(x=>x.k+':'+x.n));
   check(u.length>=3&&u.some(x=>x.startsWith('Waffe:'))&&u.some(x=>x.startsWith('Fähigkeit:')),'Freischaltungen zwischen Level 1 und 10 werden gefunden (Waffen, Fähigkeit)',u);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n4 · Prestige: Belohnung genau einmal, Rang bleibt, Abgleich, Spielstand-Code');
  {const t=await L.open({patch:PT,ls:save({gems:0})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(()=>{const P=__T.PROG,F=__T.FP,W=F.WSK();P.xp=F.xpMax();P.pr=0;P.prw=[];P.gems=0;P.boxes={};
     const can=F.can(),rk0=F.rank(),R=F.go(),a={can,R,pr:P.pr,xp:P.xp,l:F.cur().l,tot:F.tot(),rk0,rk:F.rank(),gems:P.gems,mega:P.boxes.m|0,sk:R&&R.sk!=null?W[R.sk].ps:null,own:R&&P.own.w.includes(R.sk)};
     a.again=F.go();a.canNow=F.can();
     // Stufe 3 war schon belohnt (z. B. von einem anderen Gerät): keine zweite Belohnung
     P.xp=F.xpMax();P.pr=2;P.prw=[1,2,3];const g=P.gems,m=P.boxes.m|0,R3=F.go();a.p3={pr:P.pr,dg:P.gems-g,dm:(P.boxes.m|0)-m,R3};
     // Höchste Stufe: kein weiterer Knopf
     P.xp=F.xpMax();P.pr=10;a.top=F.can();return a});
   check(r.can&&!!r.R&&r.pr===1&&r.xp===0&&r.l===1,'Prestige bei Level 100: Prestige 1, Level startet bei 1',{pr:r.pr,xp:r.xp,l:r.l});
   check(r.tot===101&&r.rk>=r.rk0,'Gesamtlevel 101, der Rang bleibt (oder steigt)',{tot:r.tot,rang:r.rk,vorher:r.rk0});
   check(r.gems===50&&r.mega===1&&r.sk===1&&r.own,'Belohnung Prestige 1: 50 Juwelen, Mega-Kiste, Waffenskin',{juwelen:r.gems,mega:r.mega,skin:r.sk});
   check(r.again===null&&r.canNow===false,'Zweiter Druck direkt danach: nichts passiert (erst wieder ab Level 100)',{again:r.again,can:r.canNow});
   check(r.p3.pr===3&&r.p3.dg===0&&r.p3.dm===0,'Schon belohnte Stufe gibt keine zweite Belohnung',r.p3);
   check(r.top===false,'Prestige 10 ist die höchste Stufe',r.top);
   // Abgleich zweier Geräte: Prestige und XP gehören zusammen
   const m=await p.evaluate(()=>{const P=__T.PROG,F=__T.FP;P.pr=1;P.xp=F.lvXp(90);P.prw=[1];P.ut=Date.now();
     const remote=JSON.parse(JSON.stringify(P));remote.pr=2;remote.xp=F.lvXp(5);remote.prw=[1,2];remote.ut=Date.now()-60000;F.merge(remote);const Q=__T.PROG;
     const a={pr:Q.pr,l:F.cur().l,prw:Q.prw};const back=JSON.parse(JSON.stringify(Q));back.pr=1;back.xp=F.lvXp(95);back.ut=Date.now()+1000;F.merge(back);const Q2=__T.PROG;a.b={pr:Q2.pr,l:F.cur().l};return a});
   check(m.pr===2&&m.l===5&&m.prw.includes(2),'Abgleich: höheres Prestige gewinnt samt seinen XP (nicht Prestige 2 mit Level 90)',m);
   check(m.b.pr===2&&m.b.l===5,'Ein älteres Gerät mit Prestige 1 und mehr XP setzt das Prestige nicht zurück',m.b);
   const c=await p.evaluate(async()=>{const F=__T.FP,P=__T.PROG;P.pr=4;P.prw=[1,2,3,4];P.xp=F.lvXp(42);const code=await F.code();const o=F.san(await F.fromCode(code));return{pr:o.pr,prw:o.prw,l:o.xp===F.lvXp(42)}});
   check(c.pr===4&&c.prw.length===4&&c.l,'Spielstand-Code nimmt Prestige, erhaltene Belohnungen und XP mit',c);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n5 · Prestige-Knopf im Fortschritt-Fenster');
  {const t=await L.open({patch:PT,ls:save({gems:0})});await L.toMenu(t);const p=t.p;
   await p.evaluate(()=>{const P=__T.PROG;P.xp=__T.FP.xpMax();P.pr=0;P.prw=[];document.querySelector('#prof').click()});await p.waitForTimeout(400);
   const a=await p.evaluate(()=>({btn:!!document.querySelector('#prGo'),txt:(document.querySelector('.pcard')||{}).innerText||''}));
   check(a.btn&&/Prestige 1/.test(a.txt),'Bei Level 100 zeigt das Fenster „Starte Prestige 1“',a.txt.replace(/\s+/g,' ').slice(0,160));
   await p.evaluate(()=>document.querySelector('#prGo').click());await p.waitForTimeout(200);
   const b=await p.evaluate(()=>({pr:__T.PROG.pr,txt:(document.querySelector('#prGo')||{}).textContent||''}));
   check(b.pr===0&&/Sicher/.test(b.txt),'Erster Tipper fragt nach, ändert noch nichts',b);
   await p.evaluate(()=>document.querySelector('#prGo').click());await p.waitForTimeout(600);
   const c=await p.evaluate(()=>({pr:__T.PROG.pr,ru:document.querySelector('#rankUp').classList.contains('on'),t:document.querySelector('#rankUp').innerText,prof:document.querySelector('#prof').innerHTML.includes('prb')}));
   check(c.pr===1&&c.ru&&/Prestige 1/.test(c.t),'Zweiter Tipper: Prestige 1 mit eigenem Fenster',{pr:c.pr,fenster:c.ru,text:c.t.replace(/\s+/g,' ').slice(0,140)});
   check(c.prof,'Die Spielerkarte im Menü zeigt das Prestige-Abzeichen',c.prof);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n6 · Ergebnisbildschirm (Deutsch und Englisch, kleinstes Handy)');
  for(const lang of['de','en']){const t=await L.open({patch:PT,vp:{width:568,height:320},ls:save({})});await L.toMenu(t);const p=t.p;
   if(lang==='en')await p.evaluate(()=>__T.lang('en'));
   check(await L.start(t,'dm'),'Deathmatch startet ('+lang+')');
   await p.evaluate(()=>{const G=__T.G(),me=__T.me();Object.assign(G.ms,{k:9,hs:3,r:0,d:2500,bs:5,de:1,t:300});__T.FP.showEnd(me)});
   await p.waitForTimeout(700);
   const a=await p.evaluate(()=>({tiles:document.querySelectorAll('#endR .rw-t').length,shown:[...document.querySelectorAll('#endR .rw-xl span.on')].length,rows:document.querySelectorAll('#endR .rw-xl span').length,fin:__T.FP.fin()}));
   check(a.tiles===4&&a.rows>=5&&a.shown<a.rows&&a.fin,'Kacheln da, XP-Posten erscheinen nacheinander ('+lang+')',a);
   await p.evaluate(()=>document.querySelector('#endR .rw-top').click());await p.waitForTimeout(300);
   const b=await p.evaluate(()=>{const R=document.querySelector('#endR');return{shown:[...R.querySelectorAll('.rw-xl span.on')].length,rows:R.querySelectorAll('.rw-xl span').length,hs:(R.querySelector('.rw-t.hs b')||{}).textContent,
     nx:!!R.querySelector('.rw-nx:not(.hid)'),list:!!R.querySelector('.rw-list:not(.hid)'),timers:__T.FP.timers(),txt:R.innerText}});
   check(b.shown===b.rows&&b.hs==='3'&&b.nx&&b.list,'Tippen springt ans Ende: alle Posten, Kopfschüsse 3, „Als Nächstes“ sichtbar ('+lang+')',{posten:b.shown+'/'+b.rows,kopf:b.hs,naechstes:b.nx});
   if(lang==='de')check(/Kopfschüsse ×3/.test(b.txt)&&/Beste Serie: 5/.test(b.txt)&&/Als Nächstes/.test(b.txt),'Texte: Kopfschüsse ×3, Beste Serie: 5, Als Nächstes',b.txt.replace(/\s+/g,' ').slice(0,260));
   else check(/Headshots/.test(b.txt)&&/Best streak/.test(b.txt)&&/Up next/.test(b.txt)&&!/Kopfschüsse|Nächstes|Beste Serie|fehlen|Abschüsse/.test(b.txt),'Englisch ohne deutsche Reste',b.txt.replace(/\s+/g,' ').slice(0,300));
   // Knöpfe bleiben im Bild (kleinstes Handy)
   const k=await p.evaluate(()=>{const r=document.querySelector('#toMenu').getBoundingClientRect();return{top:Math.round(r.top),bottom:Math.round(r.bottom),h:innerHeight}});
   check(k.top>=0&&k.bottom<=k.h+1,'„Menü“-Knopf ist bei 568×320 sichtbar ('+lang+')',k);
   // Verlassen mitten in der Animation: danach keine Zeitgeber mehr
   await p.evaluate(()=>{const G=__T.G(),me=__T.me();G.ms=__T.MS();Object.assign(G.ms,{k:3,hs:1,r:0,d:900,bs:3,t:300});__T.FP.showEnd(me)});await p.waitForTimeout(300);
   await p.evaluate(()=>document.querySelector('#toMenu').click());await p.waitForTimeout(2600);
   const z=await p.evaluate(()=>({timers:__T.FP.timers(),end:document.querySelector('#end').classList.contains('on')}));
   check(!z.end&&z.timers===0,'Nach „Menü“ mitten in der Animation laufen keine Zeitgeber weiter ('+lang+')',z);
   check(t.errs.length===0,'keine Fehler ('+lang+')',t.errs.slice(0,2));await t.close()}
  L.done();
})().catch(e=>{console.error(e);process.exit(1)});
