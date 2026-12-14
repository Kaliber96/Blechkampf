// Waffen-Meisterschaft und Waffenskins je Waffe (seit 0.45, Wunsch von Kaliber96: „für jede Waffe alle Waffenskins … immer nur für eine Waffe“,
// dazu Belohnungen nach Level 50, nach Gesamtlevel 250 und je Prestige-Stufe).
// Geprüft:
//  1. Alter Spielstand (0.44, schon Abschüsse je Waffe): Stufen und Belohnungen gleich beim Start, Anzeige im Arsenal und unter „Als Nächstes“, Meldung erst im Menü.
//  2. Im Match: neue Stufen nach dem Match (jede Belohnung genau einmal), Diamant braucht Kopfschüsse, Zombies zählen ein Viertel, alle Waffen Diamant → „Dunkle Materie“,
//     Ergebnisbildschirm nennt die Stufe.
//  3. Waffenskin gilt nur für seine Waffe (eigene Waffe, Mitspieler über das Netz, Spielstand-Code, Abgleich zweier Geräte).
//  4. Shop: Waffenskin für eine Waffe kostet etwa ein Drittel, gehört danach nur dieser Waffe; Kisten geben Waffenskins für eine Waffe.
//  5. Level 60–100 bringen je einen Waffenskin, jede Prestige-Stufe einen eigenen.
//  6. Englisch.
//  7. Seit 0.45.1: Roboter-Skin je Prestige-Stufe (Spielstand mit Prestige 3 hat gleich drei, Prestige 4 bringt den vierten, Anzeige deutsch und englisch,
//     nie in Shop, Kisten, Tagesshop, Geschenken oder bei Bots).
// 55 Prüfungen. Mit 0.44 kommen 42 der ersten 45 zur Ausführung, 31 schlagen fehl (es gibt keine Meisterschaft und keine Waffenskins je Waffe), mit 0.45.1 keine.
// Abschnitt 7 (10 Prüfungen): mit 0.45.0 schlagen 5 fehl (es gibt dort keine Roboter-Skins für Prestige; die übrigen 5 prüfen, was dann ohnehin stimmt).
// Grenze: Wie die neuen Skins aussehen, prüft dieser Test nicht (dafür Fotos); auch nicht, ob sich das Tempo gut anfühlt.
// Aufruf: node tests/meister.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
// Auf 0.44 fehlen die Funktionen: dann liefert MP überall „nichts“, die Prüfungen schlagen fehl statt abzustürzen
const PT=s=>s.replace('window.__T={','window.__T={MP:(()=>{const f=n=>{try{return eval(n)}catch(e){return()=>null}};return{msCheck:f("msCheck"),msNext:f("msNext"),wskSet:f("wskSet"),wskFor:f("wskFor"),wsGlob:f("wsGlob"),'+
  'wsOf:f("wsOf"),cosFrom:f("cosFrom"),wsmMine:f("wsmMine"),basePrice:f("basePrice"),ownsIt:f("ownsIt"),enc:f("wvEnc"),san:f("sanProg"),merge:f("mergeProg"),code:f("progCode"),fromCode:f("progFromCode"),'+
  'unl:f("lvUnlocks"),prRew:f("prRew"),WSK:()=>WSK,lvXp:f("lvXp"),rw:f("renderRewards0"),boxItem:f("boxItem"),goals:f("nextGoals"),bpQ:f("bpQ"),WPN:()=>WPN,'+
  'SK:()=>SKINS,SKP:()=>SKP,gift:f("giftItem"),daily:f("dailyOffers"),look:f("rndLook"),doPr:f("doPrestige"),showPr:f("showPrestige"),prCard:f("prCard"),lang:f("setLang")}})(),');
const ENC=(s,w)=>1000+s*32+w;
const WO={glock:{m:[0],z:[0],s:[0],g:[0]},mp5:{m:[0],z:[0],s:[0],g:[0]}};
const save=(o,op)=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10,wo:WO},o)),'blechduell-opt':JSON.stringify(Object.assign({nick:'Test'},op||{}))});
const idx=(W,n)=>W.findIndex(s=>s.n===n);
(async()=>{
  console.log('1 · Spielstand aus 0.44: Meisterschaft gleich beim Start');
  {const t=await L.open({patch:PT,ls:save({st:{wk_glock:160,wh_glock:20,wk_mp5:30,wh_mp5:0}})});const p=t.p;
   await p.evaluate(()=>{window.__tl=[];const e=document.querySelector('#toast');if(e)new MutationObserver(()=>window.__tl.push(e.textContent)).observe(e,{childList:true,characterData:true,subtree:true})});
   await p.waitForTimeout(2500);const imIntro=await p.evaluate(()=>window.__tl.filter(x=>/Meisterschaft/.test(x)).length);
   await L.toMenu(t);
   const r=await p.evaluate(()=>{const P=__T.PROG;return{ms:P.ms||null,v:(P.own.v||[]).slice(),mk:P.st.mk_glock,coins:P.coins}});
   check(r.ms&&r.ms.glock===3&&r.ms.mp5===1,'Glock (160 Abschüsse) steht auf Silber, MP5 (30) auf Stufe 1 – ohne erst ein Match zu spielen',r.ms);
   check(r.v.includes(ENC(42,1))&&r.v.includes(ENC(43,1))&&!r.v.includes(ENC(44,1)),'Die Glock bekommt „Meister-Bronze“ und „Meister-Silber“ – nur für die Glock',r.v);
   check(r.mk===160,'Abschüsse aus 0.44 zählen für die Meisterschaft',r.mk);
   check(r.coins>=1500,'Stufe 1 bringt je Waffe 250 Coins (Glock und MP5)',r.coins);
   const tw=await wait(p,()=>window.__tl.find(x=>/Meisterschaft/.test(x)),8000);
   check(!imIntro&&tw&&/4 neue Stufen/.test(tw),'Meldung „4 neue Stufen“ kommt im Menü, nicht schon im Intro',{intro:imIntro,menue:tw});
   await p.evaluate(()=>openArsenal());await wait(p,()=>document.querySelector('#aList [data-w="1"]'));
   const a=await p.evaluate(()=>[1,2].map(i=>document.querySelector(`#aList [data-w="${i}"] .msl`)).map(e=>e?e.textContent:''));
   check(/Silber · 160\/300/.test(a[0])&&/Stufe 1 · 30\/75/.test(a[1]),'Arsenal-Kachel zeigt Stufe und Abschüsse bis zur nächsten Stufe',a);
   await p.evaluate(()=>document.querySelector('#aList [data-w="1"]').click());await p.waitForTimeout(300);
   const b=await p.evaluate(()=>{const e=document.querySelector('#aBuy .msx');return e?e.textContent:''});
   check(/Meisterschaft: Silber/.test(b)&&/Gold: 160\/300/.test(b),'Unten im Arsenal: „Meisterschaft: Silber – nächste Stufe Gold: 160/300 Abschüsse“',b);
   const g=await p.evaluate(()=>{const o=__T.opt,P=__T.PROG,x0=P.xp;o.wpn='glock';P.xp=__T.MP.lvXp(62);const a=(__T.MP.goals()||[]).map(x=>x.t+' | '+x.s);P.xp=x0;return a});
   check(g.some(x=>/Meisterschaft Glock: Gold/.test(x)&&/160 \/ 300 Abschüsse/.test(x)),'„Als Nächstes“ (Level 62) nennt die Meisterschaft der ausgerüsteten Waffe',g);
   const g2=await p.evaluate(()=>(__T.MP.goals()||[]).map(x=>x.t));
   check(g2.some(x=>/^Aufsatz|^Waffe|^Fähigkeit/.test(x)),'Steht eine Freischaltung in höchstens 5 Level an (Level 4), bleibt sie unter „Als Nächstes“',g2);
   const again=await p.evaluate(()=>{const a=__T.MP.msCheck();return a?a.length:-1});
   check(again===0,'Ein zweiter Durchlauf gibt nichts doppelt',again);
   check(t.errs.length===0,'keine Fehlermeldungen (1)',t.errs.slice(0,3));await t.close()}

  console.log('2 · Nach dem Match');
  {const t=await L.open({patch:PT,ls:save({st:{wk_glock:160,wh_glock:20}})});await L.toMenu(t);const p=t.p;
   check(await L.start(t,'dm'),'Deathmatch startet');
   const r=await p.evaluate(()=>{const G=__T.G(),P=__T.PROG,MP=__T.MP;const Q=MP.bpQ();if(Q&&Q.ids)Q.done=Q.ids.slice();
     const run=(w,o)=>{G.ms=Object.assign(__T.MS(),{k:0,hs:0,r:0,d:500,bs:0,t:300},o||{},{w});const R=__T.award();return R};
     const a={};let R=run({1:{k:150,hs:5,d:900}});a.gold=(R.msu||[]).map(m=>m.wi+':'+m.n);a.v=(P.own.v||[]).includes(1000+44*32+1);a.wk=P.st.wk_glock;
     MP.rw(R);a.chip=(document.querySelector('#endR .msu')||{}).textContent||'';
     R=run({});a.leer=(R.msu||[]).length;
     R=run({1:{k:200,hs:60,d:900}});a.ohneKopf=(R.msu||[]).map(m=>m.n);a.hsNow=P.st.mh_glock;
     const g0=P.gems;R=run({1:{k:5,hs:30,d:100}});a.dia=(R.msu||[]).map(m=>m.n+'/'+m.g);a.dg=P.gems-g0;a.vd=(P.own.v||[]).includes(1000+45*32+1);
     // Zombies zählen ein Viertel
     const gm=G.gm;G.gm='zm';const m0=+P.st.mk_mp5||0,w0=+P.st.wk_mp5||0;run({2:{k:40,hs:8,d:900}});G.gm=gm;a.zm={mk:(+P.st.mk_mp5||0)-m0,wk:(+P.st.wk_mp5||0)-w0,mh:+P.st.mh_mp5||0};
     // Alle Waffen auf Diamant → Dunkle Materie für alle Waffen
     for(const W of MP.WPN())if(!W.gg){P.st['mk_'+W.id]=Math.max(+P.st['mk_'+W.id]||0,600);P.st['mh_'+W.id]=Math.max(+P.st['mh_'+W.id]||0,150)}
     R=run({});const dm=MP.WSK().findIndex(s=>s.n==='Dunkle Materie');a.dm={msu:(R.msu||[]).filter(m=>m.wi<0).map(m=>m.n),own:P.own.w.includes(dm)};
     R=run({});a.dm2=(R.msu||[]).length;return a});
   check(r.gold.length===1&&r.gold[0]==='1:Gold'&&r.v,'150 Abschüsse mehr mit der Glock: genau eine neue Stufe (Gold) samt Waffenskin',r.gold);
   check(/Meisterschaft Glock: Gold/.test(r.chip)&&/Meister-Gold/.test(r.chip),'Ergebnisbildschirm: „Meisterschaft Glock: Gold · Waffenskin „Meister-Gold““',r.chip);
   check(r.leer===0,'Match ohne neue Abschüsse: keine Belohnung doppelt',r.leer);
   check(r.ohneKopf.length===0,'Diamant braucht auch 100 Kopfschüsse: 510 Abschüsse, aber erst '+r.hsNow+' Kopfschüsse → noch kein Diamant',r.ohneKopf);
   check(r.dia.length===1&&r.dia[0]==='Diamant/50'&&r.dg>=50&&r.vd,'Mit 100 Kopfschüssen: Diamant, 50 Juwelen und „Meister-Diamant“ für die Glock',{neu:r.dia,juwelen:r.dg});
   check(r.zm.wk===40&&Math.abs(r.zm.mk-10)<1e-6&&Math.abs(r.zm.mh-2)<1e-6,'Zombies: 40 Abschüsse zählen 10 für die Meisterschaft (Kopfschüsse ebenso)',r.zm);
   check(r.dm.own&&r.dm.msu.length===1,'Alle Waffen auf Diamant: „Dunkle Materie“ für alle Waffen',r.dm);
   check(r.dm2===0,'… und auch die genau einmal',r.dm2);
   check(t.errs.length===0,'keine Fehlermeldungen (2)',t.errs.slice(0,3));await t.close()}

  console.log('3 · Waffenskin gilt nur für seine Waffe');
  {const t=await L.open({patch:PT,ls:save({own:{w:[0,3],v:[ENC(42,1)]}},{wsk:3})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(()=>{const MP=__T.MP;__T.opt.wsk=3;MP.wskSet(1,42);const a={g1:MP.wskFor(1),g2:MP.wskFor(2),glob:MP.wsGlob()};
     MP.wskSet(2,42);a.fremd=MP.wskFor(2);a.mine=MP.wsmMine();
     const c=MP.cosFrom([3,0,0,0,[1,42]]);a.net={w1:MP.wsOf(c,1),w2:MP.wsOf(c,2)};const c2=MP.cosFrom([3,0,0,0,[1,42],5]);a.wsx=MP.wsOf(c2,1);
     a.boes=MP.cosFrom([3,0,0,0,[1,9999,99,4]]).wsm;return a});
   check(r.g1===42&&r.g2===3&&r.glob===3,'Glock trägt „Meister-Bronze“, die MP5 weiter den Skin für alle Waffen (Kupfer)',r);
   check(r.fremd===3,'Einen Skin, den man für die MP5 nicht besitzt, kann sie nicht tragen',r.fremd);
   check(Array.isArray(r.mine)&&r.mine.join()==='1,42','Mitspieler erfahren nur die Abweichung (Glock → Skin 42)',r.mine);
   check(r.net.w1===42&&r.net.w2===3,'Mitspieler: Glock zeigt den Glock-Skin, andere Waffen den allgemeinen',r.net);
   check(r.wsx===5,'Ein Skin, den das Spiel fest vorgibt (Zombies: Pack-a-Punch), geht vor',r.wsx);
   check(r.boes&&r.boes[1]==null&&r.boes[99]==null,'Unsinnige Angaben über das Netz werden verworfen',r.boes);
   // Spielstand-Code und Abgleich zweier Geräte
   const m=await p.evaluate(async()=>{const MP=__T.MP,P=__T.PROG;P.ms={glock:3};P.ut=Date.now();const code=await MP.code();const o=MP.san(await MP.fromCode(code));const a={code:{ms:o.ms,v:o.own.v||[]}};
     const remote=JSON.parse(JSON.stringify(P));remote.ms={glock:2,mp5:4};remote.own.v=[1000+43*32+2];remote.ut=Date.now()-60000;MP.merge(remote);const Q=__T.PROG;a.merge={ms:Q.ms,v:Q.own.v||[]};return a});
   check(m.code.ms&&m.code.ms.glock===3&&m.code.v.includes(ENC(42,1)),'Spielstand-Code nimmt Stufen und Waffenskins je Waffe mit',m.code);
   check(m.merge.ms&&m.merge.ms.glock===3&&m.merge.ms.mp5===4&&m.merge.v.includes(ENC(42,1))&&m.merge.v.includes(ENC(43,2)),'Zwei Geräte: höchste Stufe je Waffe, Waffenskins beider Geräte',m.merge);
   check(t.errs.length===0,'keine Fehlermeldungen (3)',t.errs.slice(0,3));await t.close()}

  console.log('4 · Shop und Kisten');
  {const t=await L.open({patch:PT,ls:save({coins:50000})});await L.toMenu(t);const p=t.p;
   const pr=await p.evaluate(()=>{const MP=__T.MP,W=MP.WSK(),o=[];for(let s=1;s<W.length;s++){if(W[s].bp||!W[s].p)continue;o.push([MP.basePrice('w',s),MP.basePrice('w',MP.enc(s,1))])}return o});
   check(pr.length>10&&pr.every(([a,b])=>b<a&&b>=Math.round(a/3)-20&&b<=Math.round(a/3)+20),'Waffenskin für eine Waffe kostet etwa ein Drittel',pr.slice(0,4));
   await p.evaluate(()=>openGarage('shop'));await wait(p,()=>document.querySelector('#gDaily .daily .dopt'));
   await p.evaluate(()=>document.querySelector('#gTabs button[data-v="wsk"]').click());await wait(p,()=>document.querySelector('#gopts .opt'));
   const chips=await p.evaluate(()=>[...document.querySelectorAll('[data-wv]')].map(b=>b.textContent));
   check(chips.join()==='Blaster,Glock,MP5','Über der Liste: Auswahl der eigenen Waffen',chips);
   await p.evaluate(()=>{const b=document.querySelector('[data-wv="1"]');if(b)b.click()});await p.waitForTimeout(300);
   const k=await p.evaluate(()=>{const o=document.querySelector('#gopts .opt');o.click();return+o.dataset.i});await p.waitForTimeout(300);
   const by=await p.evaluate(()=>{const b=[...document.querySelectorAll('#gBuy button')].find(x=>/Kaufen/.test(x.textContent));if(b)b.click();return b?b.textContent:''});await p.waitForTimeout(500);
   const r=await p.evaluate(k=>{const P=__T.PROG,MP=__T.MP;return{v:P.own.v||[],w:P.own.w,glock:MP.wskFor(1),mp5:MP.wskFor(2),ownM:MP.ownsIt('w',k-1+2)}},k);
   const s=(k-1000)>>5;
   check(k>=1000&&(k-1000)%32===1&&r.v.includes(k)&&!r.w.includes(s),'Kauf im Reiter „Waffenskins“ mit Glock gewählt: Skin gehört nur der Glock',{kachel:k,knopf:by,v:r.v});
   check(r.glock===s&&r.mp5===0&&!r.ownM,'Die Glock trägt ihn sofort, die MP5 nicht',r);
   await p.evaluate(()=>{const b=document.querySelector('[data-wv="2"]');if(b)b.click()});await p.waitForTimeout(300);
   const sh=await p.evaluate(k=>[...document.querySelectorAll('#gopts .opt')].map(o=>+o.dataset.i).includes(k-1+2),k);
   check(sh,'Für die MP5 steht derselbe Skin weiter im Shop',sh);
   const bx=await p.evaluate(()=>{const MP=__T.MP,W=MP.WSK();let n=0,w=0,glob=0,bad=0;for(let i=0;i<3000;i++){const x=MP.boxItem('m');if(!x||x.t!=='w')continue;n++;if(x.i>=1000){w++;const s=(x.i-1000)>>5;if(W[s].bp)bad++}else glob++}return{n,w,glob,bad}});
   check(bx.n>20&&bx.w===bx.n&&bx.bad===0,'Kisten geben Waffenskins immer für eine Waffe, nie Meister-, Level- oder Prestige-Skins',bx);
   const ti=await p.evaluate(()=>{const P=__T.PROG,L=__T.MP.WSK(),s=L.findIndex(x=>x&&x.tb),z=()=>{document.querySelector('#gTabs button.on').click();const h=document.querySelector('.gemshop.titan .hint');return h?+(h.innerText.match(/(\d+) von 10/)||[])[1]:-1};
     const vor=z();(P.own.v=P.own.v||[]).push(1000+s*32+1);const nach=z();return{s,vor,nach}});
   check(ti.s>0&&ti.nach===ti.vor+1,'Titan-Kiste im Shop: „Du hast x von 10“ zählt einen Titan-Waffenskin, der nur einer Waffe gehört, mit',ti);
   check(t.errs.length===0,'keine Fehlermeldungen (4)',t.errs.slice(0,3));await t.close()}

  console.log('5 · Level 60–100 und Prestige');
  {const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(()=>{const MP=__T.MP,W=MP.WSK();const o=MP.san({xp:MP.lvXp(70)+10,own:{w:[0]}});const names=o.own.w.map(i=>W[i].n);
     const u=(MP.unl(55,100)||[]).filter(x=>x.k==='Waffenskin').map(x=>x.lv+':'+x.n);
     const ps=[];for(let k=1;k<=10;k++){const R=MP.prRew(k);ps.push(R&&R.sk!=null?W[R.sk].n:null)}return{names,u,ps}});
   check(r.names.includes('Kobaltschliff')&&r.names.includes('Smaragdader')&&!r.names.includes('Glutkern'),'Level 70: Waffenskins von Level 60 und 70 gehören einem, der von Level 80 noch nicht',r.names);
   check(r.u.join()==='60:Kobaltschliff,70:Smaragdader,80:Glutkern,90:Sturmgold,100:Hundertschuss','Freischaltungen nach Level 50: alle 10 Level ein Waffenskin',r.u);
   check(r.ps.every(Boolean)&&new Set(r.ps).size===10,'Jede Prestige-Stufe bringt einen eigenen Waffenskin',r.ps);
   check(t.errs.length===0,'keine Fehlermeldungen (5)',t.errs.slice(0,3));await t.close()}

  console.log('6 · Englisch');
  {const t=await L.open({patch:PT,ls:save({st:{wk_glock:160,wh_glock:20}})});await L.toMenu(t);const p=t.p;
   await p.evaluate(()=>{setLang('en');openArsenal()});await wait(p,()=>document.querySelector('#aList [data-w="1"] .msl'));
   const a=await p.evaluate(()=>document.querySelector('#aList [data-w="1"] .msl').textContent+' | '+document.querySelector('#aList [data-w="0"] .msl').textContent);
   check(/Silver · 160\/300/.test(a)&&/Mastery/.test(a),'Arsenal auf Englisch: „★ Silver · 160/300“, „Mastery“',a);
   await p.evaluate(()=>{document.querySelector('#aDone').click();openGarage('inv')});await p.waitForTimeout(400);
   await p.evaluate(()=>document.querySelector('#gTabs button[data-v="wsk"]').click());await p.waitForTimeout(300);
   await p.evaluate(()=>{const b=document.querySelector('[data-wv="1"]');if(b)b.click()});await p.waitForTimeout(300);
   const g=await p.evaluate(()=>document.querySelector('#garage').innerText.replace(/\s+/g,' '));
   check(/Weapon:/.test(g)&&/Master Bronze/.test(g)&&/one weapon only/.test(g)&&!/Waffe:|Meister-/.test(g),'Inventar auf Englisch: Waffenwahl, Hinweis und Skin-Namen übersetzt',g.slice(0,200));
   check(t.errs.length===0,'keine Fehlermeldungen (6)',t.errs.slice(0,3));await t.close()}
  console.log('7 · Roboter-Skins für Prestige (seit 0.45.1)');
  for(const lang of['de','en']){const t=await L.open({patch:PT,ls:save({pr:3,prw:[1,2,3],own:{s:[0],h:[0],w:[0]}})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(lang=>{const MP=__T.MP,S=MP.SK(),P=__T.PROG;const own0=P.own.s.slice();
     const ps=[];for(let k=1;k<=10;k++){const R=MP.prRew(k);ps.push(R&&R.rs!=null?R.rs:null)}
     const bpS=S.map((s,i)=>s.bp&&s.ps?i:-1).filter(i=>i>=0);
     if(lang==='en')MP.lang('en');P.xp=MP.lvXp(100)+5;const z=document.createElement('div');z.id='zzPr';document.body.appendChild(z);z.innerHTML=MP.prCard()||'';
     const R=MP.doPr();if(R)MP.showPr(R);
     return{own0,ps,bpS,names:bpS.map(i=>S[i].n),free:bpS.every(i=>!(MP.SKP()[i]>0)),rs:R&&R.rs,own:P.own.s.slice()}},lang);
   await p.waitForTimeout(600);
   const tx=await p.evaluate(()=>({card:(document.querySelector('#zzPr')||{}).innerText||'',ru:(document.querySelector('#ruH')||{}).innerText||''}));
   if(lang==='de'){const S4=r.ps[3];
     check(r.bpS.length===10&&r.ps.every((v,k)=>v===r.bpS[k])&&new Set(r.ps).size===10,'Jede Prestige-Stufe hat einen eigenen Roboter-Skin, nur als Belohnung, kostenlos',[r.ps,r.bpS]);
     check(r.free,'Prestige-Skins haben keinen Preis');
     check(r.ps[0]!=null&&r.own0.includes(r.ps[0])&&r.own0.includes(r.ps[2])&&!r.own0.includes(r.ps[3]),'Spielstand mit Prestige 3: Skins der Stufen 1–3 gleich beim Start, der von Stufe 4 noch nicht',r.own0);
     check(r.rs!=null&&r.rs===S4&&r.own.includes(S4),'Prestige 4 bringt den Skin der Stufe 4',[r.rs,r.own]);
     check(/Skin „Smaragdgarde“/.test(tx.card)&&/Skin „Smaragdgarde“/.test(tx.ru),'Prestige-Karte und Prestige-Fenster nennen den Skin',[tx.card.slice(-160),tx.ru])}
   else check(/Skin „Emerald Guard“/.test(tx.card)&&/Skin „Emerald Guard“/.test(tx.ru)&&/Reward/.test(tx.ru)&&!/Smaragdgarde|Belohnung/.test(tx.card+tx.ru),'Englisch: „Skin „Emerald Guard““ auf Karte und im Fenster',[tx.card.slice(-160),tx.ru]);
   check(t.errs.length===0,'keine Fehlermeldungen (7, '+lang+')',t.errs.slice(0,3));await t.close()}
  {const t=await L.open({patch:PT,ls:save({coins:50000})});await L.toMenu(t);const p=t.p;
   const r=await p.evaluate(()=>{const MP=__T.MP,S=MP.SK(),P=__T.PROG,bad=i=>!!(S[i]&&S[i].bp),hit=[];
     for(const k of['t','m','g','b'])for(let n=0;n<150;n++){const o=MP.boxItem(k);if(o&&o.t==='s'&&bad(o.i))hit.push('Kiste '+k+':'+o.i)}
     for(const o of(MP.daily()||[]))if(o.t==='s'&&bad(o.i))hit.push('Tagesshop:'+o.i);
     const own0=P.own.s.slice();for(let n=0;n<60;n++){P.own.s=own0.slice();const g=MP.gift();if(g&&g.t==='s'&&bad(g.i))hit.push('Geschenk:'+g.i)}P.own.s=own0;
     for(let n=0;n<600;n++){const l=MP.look();if(l&&bad(l.sk))hit.push('Bot:'+l.sk)}
     openGarage('shop');const b=document.querySelector('#gTabs [data-v="skin"]');if(b)b.click();
     const shop=[...document.querySelectorAll('#gopts .opt')].map(o=>o.innerText).join(' | ');
     return{hit:hit.slice(0,8),n:hit.length,shop,shopN:document.querySelectorAll('#gopts .opt').length}});
   check(r.n===0&&r.shopN>5&&!/Bronzeveteran|Silberwache|Ewige Legende/.test(r.shop),'Prestige-Skins nie in Shop, Kisten, Tagesshop, Geschenken oder bei Bots (600 Kisten, 600 Bots)',[r.hit,r.shopN]);
   check(t.errs.length===0,'keine Fehlermeldungen (7, Shop)',t.errs.slice(0,3));await t.close()}
  L.done()})();
