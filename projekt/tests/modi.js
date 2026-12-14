// Spielregeln, die sich zuletzt geändert haben: Blitz (Munition, Schadenszählung), Pump, Wunderkiste, Sprache, Zielknopf, Admin-Konto, Orbitalschlag.
// Seit 0.36: Gun Game würfelt die Reihenfolge der Waffen je Match neu, dazu Raketenwerfer und Jagdgewehr. Mit 0.35 schlagen genau diese 3 Prüfungen fehl.
const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
(async()=>{
  console.log('\n14 · Blitz');
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);
   check(await L.start(t,'bz'),'Blitz startet');
   const bm=await t.p.evaluate(()=>({karte:__T.G().map.n,gross:!!__T.G().map.big}));
   check(bm.gross,'Blitz spielt auf einer großen Karte (seit 0.19, vorher nur kleine)',bm);
   const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),bot=G.players.find(p=>p!==me&&p.alive);me.spT=0;bot.spT=0;me.ammo=1;me.rl=0;const hp=bot.hp,d0=__T.MS().d,k0=me.score;__T.hurt(bot,10,me,{});
     return{dead:!bot.alive,ammo:me.ammo,mag:me.st.mag,dmg:__T.MS().d-d0,hp,score:me.score-k0,dmgR:me.dmgR}});
   check(r.dead&&r.score>=1,'Ein Treffer reicht (One-Shot bleibt)',r);
   check(r.ammo===1&&r.mag>1,'Nach dem Abschuss ist das Magazin NICHT automatisch voll',{ammo:r.ammo,mag:r.mag});
   check(r.dmg===r.hp&&r.dmg<=200,'Gezählter Schaden = abgezogene Lebenspunkte (nicht 99999)',{gezählt:r.dmg,leben:r.hp});
   // Belohnung für 25 Abschüsse: nur noch in normaler Größenordnung
   const aw=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();for(let i=0;i<24;i++){const bot=G.players.find(p=>p!==me&&p.alive);if(!bot)break;bot.spT=0;__T.hurt(bot,10,me,{});for(const p of G.players)if(p!==me&&!p.alive){p.alive=true;p.hp=p.st.maxHp;p.spT=0}}const ms=__T.MS();ms.t=300;const c0=__T.PROG.coins,x0=__T.PROG.xp,a=__T.award();return{d:ms.d,k:ms.k,xp:a&&a.xp,coins:a&&a.coins,dc:__T.PROG.coins-c0}});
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
  console.log('\n17b · Englisch-Modus: keine halb deutschen Texte');
  {const t=await L.open({vp:{width:900,height:500},ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify({...OP,lang:'en'})},patch:s=>s.replace('window.__T={','window.__T={tr,detailAtlas,')});await L.toMenu(t);
   // Ganze Seite samt verborgener Fenster: Texte, Vorlesetexte (aria-label), Hinweise (title) und Platzhalter
   const DEW=String.raw`[äöüßÄÖÜ]|\b(und|der|das|mit|nicht|ist|eine?|oder|noch|wird|deine?|zum|zur|bei|Spieler|Freunde|Konto|Runde|Waffe|Kiste)\b`;
   const rest=await t.p.evaluate(src=>{const DE=new RegExp(src);const out=[];const w=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);let n;
     while((n=w.nextNode())){const p=n.parentElement;if(!p||p.closest('script,style,[translate=no]'))continue;const v=n.nodeValue.trim();if(v&&DE.test(v))out.push(v.slice(0,70))}
     for(const e of document.querySelectorAll('[aria-label],[title],[placeholder]'))for(const a of['aria-label','title','placeholder']){const v=e.getAttribute(a);if(v&&DE.test(v))out.push(a+': '+v.slice(0,70))}return out},DEW);
   check(rest.length===0,'Ganze Seite (auch verborgene Fenster): kein deutscher Rest in Texten, Vorlesetexten und Hinweisen',rest.slice(0,6));
   // Meldungen, die das Spiel aus Teilen zusammensetzt (Zahlen, Namen, Tasten)
   const M={'Killserie 5: Überladung – 6 s schneller laufen und feuern!':'Kill streak 5: Overload – run and fire faster for 6 s!',
     'Schon abgeholt – wieder möglich in 3 h 12 min':'Already claimed – available again in 3 h 12 min',
     // Die Taste setzt das Spiel erst nach dem Übersetzen ein (seit 0.30 die eingestellte statt immer E): übersetzt wird der Text mit Platzhalter
     'Wunderkiste: Donnerbüchse – an der Kiste mit {K} aufnehmen':'Mystery Crate: Thunder Blaster – pick it up at the crate with {K}',
     'Reserviert für Mitspieler · 4 s':'Reserved for teammate · 4 s',
     'Tutorial · Schritt 2 von 8':'Tutorial · Step 2 of 8',
     'Duckknopf ausgewählt – ziehen zum Verschieben':'Crouch button selected – drag to move',
     '+50.000 Coins! Du hast jetzt 60.000 Coins.':'+50,000 Coins! You now have 60,000 Coins.',
     'Kalle · abgelehnt':'Kalle · declined'};
   const K=Object.keys(M),got=await t.p.evaluate(ks=>ks.map(k=>__T.tr(k)),K);
   check(K.every((k,i)=>got[i]===M[k]),'Zusammengesetzte Meldungen (mit Zahlen und Namen) sind ganz englisch',got.filter((g,i)=>g!==M[K[i]]));
   // Vorlesetexte/Hinweise: übersetzt, auch wenn das Spiel sie nachträglich ändert, und beim Wechsel zurück wieder deutsch
   const at=await t.p.evaluate(async()=>{const z=()=>new Promise(r=>setTimeout(r,60));const b=document.createElement('button');b.setAttribute('aria-label','Zurücksetzen');b.title='Kräfte';document.body.appendChild(b);await z();const en=[b.getAttribute('aria-label'),b.title];
     b.setAttribute('aria-label','Überspringen');await z();const en2=b.getAttribute('aria-label');__T.lang('de');await z();const de=[b.getAttribute('aria-label'),b.title];__T.lang('en');await z();const en3=b.getAttribute('aria-label');b.remove();return{en,en2,de,en3}});
   check(at.en[0]==='Reset'&&at.en[1]==='Powers'&&at.en2==='Skip'&&at.de[0]==='Überspringen'&&at.de[1]==='Kräfte'&&at.en3==='Skip','Vorlesetexte und Hinweise wechseln mit der Sprache – auch wenn das Spiel sie später ändert',at);
   // Wandschrift auf der Zombie-Karte: wird Buchstabe für Buchstabe gemalt – muss vorher übersetzt sein
   const wand=await t.p.evaluate(()=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;let s='';P.fillText=function(x,...a){if(String(x).length===1)s+=x;return o.call(this,x,...a)};try{__T.detailAtlas('zmb')}finally{P.fillText=o}return s});
   check(/THEY/.test(wand)&&/HELP/.test(wand)&&!/HILFE|SIEKOMMEN|SIE KOMMEN/.test(wand),'Wandschrift auf der Zombie-Karte ist englisch („HELP“, „THEY’RE COMING“)',wand.slice(0,60));
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  {const t=await L.open({vp:{width:640,height:360},ls:{'blechduell-opt':JSON.stringify({mode:'solo',lang:'en'})}});const p=t.p;await p.keyboard.press('Enter');await p.waitForTimeout(1600);
   await p.evaluate(()=>document.querySelector('#tutYes').click());await p.waitForTimeout(1500);
   await p.mouse.move(200,180);await p.mouse.down();await p.mouse.up();for(let k=0;k<80&&(await p.evaluate(()=>__T.TUT.i))<1;k++){await p.evaluate(()=>__T.look(22,0));await p.waitForTimeout(60)}
   const tu=await p.evaluate(()=>({i:__T.TUT.i,n:document.querySelector('#tutN').textContent,d:document.querySelector('#tutD').textContent.replace(/\s+/g,' ').trim()}));
   check(tu.i===1&&/^Tutorial · Step 2 of \d+$/.test(tu.n)&&/^Walk through the hall with W A S D\.$/.test(tu.d),'Tutorial auf Englisch: ganzer Satz mit Tasten („Walk through the hall with W A S D.“)',tu);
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
  console.log('\n18 · Klassik: keine Waffen aus dem Arsenal');
  {const PRW={...PR,wo:{ak47:1}},OPW={...OP,wpn:'ak47',wat:{ak47:[1,1,1,1]},bots:3,diff:'schwer'};
   const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PRW),'blechduell-opt':JSON.stringify(OPW)},patch:s=>s.replace('window.__T={','window.__T={mkP,myWp,')});await L.toMenu(t);
   const ak=await t.p.evaluate(()=>__T.myWp().slice(0,5));
   check(ak[0]===4&&ak.slice(1).every(x=>x===1),'Im Arsenal ist die AK-47 mit vier Aufsätzen ausgerüstet',ak);
   await t.p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="rounds"]').click()});
   const hint=await t.p.evaluate(()=>document.querySelector('#ctlHint').textContent);
   check(/Klassik: Alle kämpfen mit dem Blaster/.test(hint),'Hinweis im Menü: In Klassik kämpfen alle mit dem Blaster',hint);
   check(await L.start(t,'rounds'),'Klassik startet');
   const r=await t.p.evaluate(()=>__T.G().players.map(p=>({n:p.name,wi:p.st.wi,w:p.wp.slice(0,5).join('')})));
   check(r.length>=2&&r.every(p=>p.wi===0&&p.w==='00000'),'Alle (du und die Bots) haben den Blaster ohne Aufsätze',r);
   // Gastgeber online: auch Mitspieler bekommen den Blaster. Deathmatch, Online-Training, die Ansicht beim Gast und der Menü-Hintergrund bleiben, wie sie sind.
   const on=await t.p.evaluate(()=>{const G=__T.G(),o=__T.opt,keep=[G.mode,G.gm,o.gm],AK=[4,1,1,1,1,1,0,0];const mk=(m,g,og)=>{G.mode=m;G.gm=g;o.gm=og;return __T.mkP(5,{name:'X',wp:AK}).wp.slice(0,5).join('')};
     const r={host:mk('host','rounds','rounds'),hostDm:mk('host','dm','dm'),hostTrain:mk('host','rounds','train'),gast:mk('netc','rounds','rounds'),demo:mk('demo','rounds','rounds')};[G.mode,G.gm,o.gm]=keep;return r});
   check(on.host==='00000'&&on.hostDm==='41111'&&on.hostTrain==='41111'&&on.gast==='41111'&&on.demo==='41111','Online als Gastgeber: Mitspieler in Klassik mit Blaster; Deathmatch, Online-Training, Gast-Ansicht und Menü-Hintergrund unverändert',on);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  {const t=await L.open({ls:{'blechduell-prog':JSON.stringify({...PR,wo:{ak47:1}}),'blechduell-opt':JSON.stringify({...OP,wpn:'ak47',wat:{ak47:[1,1,1,1]}})}});await L.toMenu(t);
   check(await L.start(t,'dm'),'Deathmatch startet');
   const w=await t.p.evaluate(()=>{const m=__T.me();return{wi:m.st.wi,w:m.wp.slice(0,5).join('')}});
   check(w.wi===4&&w.w==='41111','Im Deathmatch zählt die Arsenal-Waffe weiter (AK-47 mit Aufsätzen)',w);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  // Gun Game: Alle starten mit derselben Waffe (der ersten Stufe; bis 0.35 immer das LMG) – die gekaufte Waffe zählt nicht, auch nicht nach dem ersten Tod
  {const t=await L.open({patch:s=>s.replace('window.__T={','window.__T={GGL:()=>GGL,ggE,ggSet,shoot,WPN,'),ls:{'blechduell-prog':JSON.stringify({...PR,wo:{ak47:1}}),'blechduell-opt':JSON.stringify({...OP,wpn:'ak47',wat:{ak47:[1,1,1,1]},dmb:3})}});await L.toMenu(t);
   check(await L.start(t,'gg'),'Gun Game startet');
   const ww=()=>t.p.evaluate(()=>__T.G().players.map(p=>p.name+':'+p.st.wi+':'+p.wp.slice(0,5).join('')));
   const erste=await t.p.evaluate(()=>{const e=__T.ggE(0);return e.w+':'+(e.w===0?'0000':e.a.join(''))});
   const g1=await ww();check(g1.length>=2&&g1.every(x=>x.endsWith(':'+erste.split(':')[0]+':'+erste.replace(':',''))),'Gun Game: alle (du und die Bots) starten mit der Waffe der ersten Stufe, nicht mit der gekauften AK-47',{erste,g1});
   await t.p.evaluate(()=>__T.hurt(__T.me(),9999,null));const g2=await wait(t.p,()=>{const m=__T.me();return m.alive&&m.st.wi+':'+m.wp.slice(0,5).join('')},8000);
   check(g2===erste.split(':')[0]+':'+erste.replace(':',''),'… auch nach dem ersten Tod wieder mit derselben Waffe',{g2,erste});
   // Seit 0.36: Reihenfolge je Match neu gewürfelt, der Blaster bleibt die letzte Stufe; neu dabei: Raketenwerfer und Jagdgewehr
   const ord=()=>t.p.evaluate(()=>{const n=__T.GGL().length;return{namen:[...Array(n).keys()].map(i=>__T.ggE(i).n)}});
   const o1=await ord();check(await L.start(t,'gg'),'Gun Game startet ein zweites Mal');const o2=await ord();
   const alle=o1.namen.slice().sort().join()===o2.namen.slice().sort().join()&&new Set(o1.namen).size===o1.namen.length;
   check(alle&&o1.namen.join()!==o2.namen.join()&&o1.namen.at(-1)==='Blaster'&&o2.namen.at(-1)==='Blaster','Gun Game: Die Reihenfolge der Waffen ist in jedem Match anders (jede Waffe genau einmal, der Blaster zuletzt)',{match1:o1.namen.slice(0,5),match2:o2.namen.slice(0,5),letzte:[o1.namen.at(-1),o2.namen.at(-1)]});
   check(o1.namen.includes('Raketenwerfer')&&o1.namen.includes('Jagdgewehr'),'Gun Game: Raketenwerfer und Jagdgewehr gehören zur Leiter',o1.namen.length);
   // Raketenwerfer: die Kugel ist eine Rakete, die beim Aufprall explodiert; Jagdgewehr: starker Einzelschuss. Beide nicht im Arsenal und nicht bei Bots.
   const rw=await t.p.evaluate(()=>{const n=__T.GGL().length,me=__T.me(),G=__T.G(),stufe=nm=>[...Array(n).keys()].find(i=>__T.ggE(i).n===nm);
     __T.ggSet(me,stufe('Raketenwerfer'),true);me.ammo=me.st.mag;me.rl=0;const b0=G.bullets.length;__T.shoot(me);const b=G.bullets.slice(b0).find(x=>x.o===me);const rpg={ex:b&&b.ex,r:b&&b.r,mag:me.st.mag};
     __T.ggSet(me,stufe('Jagdgewehr'),true);const jagd={dmg:me.st.dmg,mag:me.st.mag};
     return{rpg,jagd,arsenal:document.querySelectorAll('#arsenal [data-w="9"],#arsenal [data-w="10"]').length,nurGg:__T.WPN.filter(w=>w.gg).map(w=>w.id).join()}});
   check(rw.rpg.ex>=120&&rw.rpg.r>=12&&rw.rpg.mag===1&&rw.jagd.dmg>=55&&rw.jagd.mag===5&&rw.nurGg==='rpg,jagd'&&rw.arsenal===0,'Raketenwerfer schießt eine große, explodierende Rakete; Jagdgewehr mit starkem Einzelschuss; beide gibt es nur im Gun Game',rw);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  console.log('\n19 · Tagesaufgaben: 20 Aufgaben im Wechsel');
  {const today=(d=>d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0')+'-'+String(d.getDate()).padStart(2,'0'))(new Date());
   // Spielstand mit Aufgaben aus der alten Liste (vor 0.13.5): heute schon 5 Abschüsse gemacht
   const PRQ={...PR,xp:900,st:{kills:12,matches:4},bpq:{d:today,ids:[0,1,2],b:{kills:7,matches:4},done:[]}};
   const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PRQ),'blechduell-opt':JSON.stringify({...OP,dmb:1})},
     patch:s=>s.replace('window.__T={','window.__T={QPOOL,qPick,qDayNo,bpQ,bpCheckQ,stAdd,showEnd,PRG:()=>PROG,')});await L.toMenu(t);
   const a=await t.p.evaluate(()=>{const P=__T.QPOOL,per=[0,1,2].map(k=>P.filter(q=>q.t===k).length);
     const val=q=>(q.c||0)+(q.g||0)*30+(q.b==='b'?90:0); // grobe Umrechnung: 1 Juwel ≈ 30 Coins, Blechkiste ≈ 90 Coins
     const seen=new Map(),bad=[],gaps=[];let twice=0;
     for(let D=20000;D<20000+420;D++){const ids=__T.qPick(D);if(ids.length!==3||ids.some((i,k)=>!P[i]||P[i].t!==k))bad.push([D,ids]);if(new Set(ids.map(i=>P[i].k)).size!==3)bad.push(['art',D,ids]);
       if(D>20000){const prev=__T.qPick(D-1);if(ids.some((i,k)=>prev[k]===i))twice++}
       for(const i of ids){if(seen.has(i))gaps.push(D-seen.get(i));seen.set(i,D)}}
     const today=__T.qPick(__T.qDayNo(new Date())),morgen=__T.qPick(__T.qDayNo(new Date())+1);
     return{n:P.length,per,all:seen.size,bad:bad.slice(0,3),maxGap:Math.max(...gaps),twice,lohn:P.every(q=>q.tk>0&&(q.c||q.g||q.b)),
       wert:[0,1,2].map(k=>{const v=P.filter(q=>q.t===k).map(val);return[Math.min(...v),Math.max(...v)]}),pp:[0,1,2].map(k=>[...new Set(P.filter(q=>q.t===k).map(q=>q.tk))]),
       arten:new Set(P.map(q=>q.c&&q.g?'cg':q.c&&q.b?'cb':q.c?'c':q.g?'g':'b')).size,anders:today.join()!==morgen.join()}});
   check(a.n===20&&a.per.join()==='7,7,6','20 Aufgaben: 7 leichte, 7 mittlere, 6 schwere',a.per);
   check(a.bad.length===0,'Jeden Tag genau eine leichte, eine mittlere und eine schwere – nie zweimal dasselbe Ziel',a.bad);
   check(a.all===20&&a.maxGap<=13,'Über 60 Wochen kommt jede Aufgabe dran und spätestens nach 13 Tagen wieder',{alle:a.all,maxAbstand:a.maxGap});
   check(a.twice===0&&a.anders,'Keine Aufgabe an zwei Tagen hintereinander; morgen gibt es andere Aufgaben',{zweimal:a.twice});
   check(a.lohn&&a.arten>=4,'Jede Aufgabe hat Pass-Punkte und eine Belohnung; die Belohnungen sind verschieden (Coins, Juwelen, Kisten)',a.arten);
   check(a.wert[0][1]<a.wert[1][0]&&a.wert[1][1]<a.wert[2][0]&&a.wert[2][1]<=200&&a.pp.map(x=>x.join()).join('|')==='250|350|500',
     'Belohnung steigt mit der Stufe (leicht < mittel < schwer) und bleibt im Rahmen (höchstens etwa 4 Online-Matches)',{wert:a.wert,punkte:a.pp});
   const m=await t.p.evaluate(()=>{const Q=__T.bpQ();return{v:Q.v,b:Q.b.kills,ids:Q.ids}});
   check(m.v===2&&m.b===7,'Aufgaben aus der alten Liste werden ersetzt, der Tagesstand bleibt (heute gemachte Abschüsse zählen weiter)',m);
   // Belohnung über ein echtes Matchende: heutige Aufgaben auf „Deathmatch spielen“ (1 Juwel), „Deathmatch gewinnen“ (65 Coins), „3 Matches gewinnen“ setzen
   check(await L.start(t,'dm'),'Deathmatch startet');
   const e=await t.p.evaluate(()=>{const P=__T.QPOOL,f=k=>P.findIndex(q=>q.k===k),PR=__T.PRG(),Q=__T.bpQ();Q.ids=[f('m_dm'),f('w_dm'),f('wins')];Q.done=[];
     for(const q of P)Q.b[q.k]=+PR.st[q.k]||0;const c0=PR.coins,g0=PR.gems|0,tok0=PR.bp?PR.bp.tok:0;const G=__T.G(),me=__T.me();Object.assign(G.ms,{k:9,r:0,d:2500,de:1,t:300});
     __T.showEnd(me);return{c0,g0,tok0,ids:Q.ids}});
   const r=await wait(t.p,()=>{const R=document.querySelector('#endR');return R&&/Deathmatch/.test(R.textContent)?R.innerText:null},8000);
   const z=await t.p.evaluate(()=>{const PR=__T.PRG(),Q=__T.bpQ();return{done:Q.done,coins:PR.coins,gems:PR.gems,st:{m_dm:PR.st.m_dm,w_dm:PR.st.w_dm,wins:PR.st.wins}}});
   check(z.st.m_dm===1&&z.st.w_dm===1&&z.st.wins===1,'Am Matchende zählt das Spiel Spielart und Sieg mit',z.st);
   check(z.done.length===2&&z.done.includes(e.ids[0])&&z.done.includes(e.ids[1]),'Zwei der drei Aufgaben sind geschafft, „3 Matches gewinnen“ noch nicht',z.done);
   check(z.gems>=e.g0+1&&(z.gems-e.g0)%25===1,'Das Juwel aus der Aufgabe ist da',{vorher:e.g0,nachher:z.gems});
   check(!!r&&/Spiele ein Deathmatch/.test(r)&&/Gewinne ein Deathmatch/.test(r)&&/\+65/.test(r),'Der Ergebnis-Bildschirm zeigt die geschafften Aufgaben mit Belohnung',r&&r.replace(/\s+/g,' ').slice(0,300));
   // Kisten als Belohnung (direkt geprüft)
   const k=await t.p.evaluate(()=>{const P=__T.QPOOL,PR=__T.PRG(),Q=__T.bpQ(),i=P.findIndex(q=>q.k==='w_bz');Q.ids=[i];Q.done=[];Q.b.w_bz=+PR.st.w_bz||0;const b0=(PR.boxes&&PR.boxes.b)|0;__T.stAdd('w_bz',1);const out=__T.bpCheckQ();return{n:out.length,box:((PR.boxes&&PR.boxes.b)|0)-b0}});
   check(k.n===1&&k.box===1,'Aufgabe mit Kiste: die Blechkiste liegt danach bereit',k);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  // Anzeige im Blech-Pass und im Menü (Deutsch und Englisch)
  for(const lang of ['de','en']){const t=await L.open({ls:{'blechduell-prog':JSON.stringify({...PR,st:{matches:3,kills:20}}),'blechduell-opt':JSON.stringify({...OP,lang})}});await L.toMenu(t);
   const mh=await t.p.evaluate(()=>document.querySelector('#mhBp').textContent);
   check(lang==='de'?/Aufgaben 0\/3/.test(mh):/Quests 0\/3/.test(mh),`Menü zeigt, wie viele Tagesaufgaben geschafft sind (${lang})`,mh);
   await t.p.click('#toBp');await t.p.waitForTimeout(600);
   const q=await t.p.evaluate(()=>[...document.querySelectorAll('#bpQ .bpqi')].map(e=>e.innerText.replace(/\s+/g,' ').trim()).concat(document.querySelector('#bp .bpqn')?document.querySelector('#bp .bpqn').innerText:''));
   const ok=lang==='de'?q.length===4&&/LEICHT|Leicht/i.test(q[0])&&/MITTEL/i.test(q[1])&&/SCHWER/i.test(q[2])&&/0 Uhr/.test(q[3])
     :q.length===4&&/EASY/i.test(q[0])&&/MEDIUM/i.test(q[1])&&/HARD/i.test(q[2])&&/midnight/.test(q[3])&&!/Spiele|Gewinne|Erledige|Mache|Überstehe|Uhr/.test(q.join(' '));
   check(ok,`Blech-Pass zeigt drei Aufgaben mit Stufe, Belohnung und dem Hinweis auf den Wechsel (${lang})`,q);
   // Englisch-Lücken (bis 0.25): Markierung „DU“ (steht im CSS, wurde nicht übersetzt), reine Zahlen mit deutschem Tausenderpunkt,
   // halb deutscher Hinweis im Arsenal und deutsche Platzhalter in Eingabefeldern
   const du=await t.p.evaluate(()=>{const n=document.querySelector('.bpcol.next .bpn');return n?getComputedStyle(n,'::after').content:''});
   check(du===(lang==='de'?'"DU"':'"YOU"'),`Pass: Markierung der nächsten Stufe heißt ${lang==='de'?'„DU“':'„YOU“'}`,du);
   const zahl=await t.p.evaluate(()=>[...document.querySelectorAll('#bpTrack .bpc b')].map(e=>e.textContent).filter(x=>/\d[.,]\d{3}/.test(x)).slice(0,4));
   check(zahl.length>0&&zahl.every(x=>lang==='de'?/\d\.\d{3}/.test(x):/\d,\d{3}/.test(x)&&!/\d\.\d{3}/.test(x)),`Pass: Zahlen mit ${lang==='de'?'Punkt':'Komma'} als Tausendertrennzeichen`,zahl);
   // Seit 0.26: Seltenheit („Selten · Waffen“) auf dunklem Schildchen (vorher hellblau bzw. lila auf heller Karte, kaum lesbar), nicht abgeschnitten
   const sel=await t.p.evaluate(()=>[...document.querySelectorAll('#bpTrack .bpc small[style]')].map(e=>{const bg=getComputedStyle(e).backgroundColor.match(/[\d.]+/g)||[],k=e.closest('.bpc').getBoundingClientRect(),r=e.getBoundingClientRect();
     return{t:e.textContent,a:bg.length>3?+bg[3]:bg.length===3?1:0,hell:bg.slice(0,3).reduce((x,v)=>x+ +v,0)/3,ganz:e.scrollWidth<=e.clientWidth+1&&r.left>=k.left-.5&&r.right<=k.right+.5}}));
   check(sel.length>0&&sel.every(x=>x.a>=.6&&x.hell<60&&x.ganz),`Pass: Seltenheit auf dunklem Schildchen, ganz zu lesen (${lang})`,sel.slice(0,3));
   // Seit 0.26: Raketenkrieg hat im Spielarten-Wähler wie alle anderen eine Unterzeile
   const unter=await t.p.evaluate(()=>{const g=document.querySelector('.gmseg');return[...g.querySelectorAll('button')].map(b=>[b.dataset.v,getComputedStyle(b,'::after').content])});
   check(unter.length===8&&unter.every(([v,c])=>c&&c!=='none'&&c!=='normal'&&c.length>3)&&unter.some(([v,c])=>v==='rak'&&c===(lang==='de'?'"Basen & Raketen"':'"Bases & rockets"')),`Spielarten-Wähler: alle 8 Spielarten mit Unterzeile, Raketenkrieg ${lang==='de'?'„Basen & Raketen“':'„Bases & rockets“'}`,unter);
   await t.p.click('#bpX');await t.p.waitForTimeout(500);await t.p.click('#toArs');await t.p.waitForTimeout(700);
   const ah=await t.p.evaluate(()=>document.querySelector('#aHint').textContent);
   check(lang==='de'?/Waffen und Teile/.test(ah):/unlock weapons/.test(ah)&&!/Waffen|Teile|schaltest|kaufst/.test(ah),`Arsenal: Hinweis vollständig ${lang==='de'?'deutsch':'englisch'}`,ah);
   const ph=await t.p.evaluate(()=>['#admCode','#nick','#chatIn'].map(q=>document.querySelector(q).placeholder));
   check(lang==='de'?ph.join('|')==='Code eingeben|z. B. Lena|Nachricht …':ph.join('|')==='Enter code|e.g. Lena|Message …',`Platzhalter in Eingabefeldern (${lang})`,ph);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  // Blech-Pass in jeder Fensterhöhe (bis 0.25 lag „Alles abholen“ bei 1280×720 und 1280×650 unter dem Bildrand,
  // am kleinen Handy hochkant war die ganze Leiste unerreichbar und die Markierung „DU“ verdeckte den Text der Karte darüber)
  for(const[name,w,h,m]of[['PC 1280×720',1280,720],['PC 1280×650',1280,650],['Handy quer 844×390',844,390,1],['Handy hochkant 360×640',360,640,1]]){
   const t=await L.open({vp:{width:w,height:h},ctx:m?{hasTouch:true,isMobile:true}:{},ls:{'blechduell-prog':JSON.stringify({...PR,st:{matches:3,kills:20}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);const p=t.p;
   await p.evaluate(()=>document.querySelector('#toBp').click());await p.waitForTimeout(300);
   await p.waitForFunction(()=>{const e=document.querySelector('.bpw');return e&&e.getAnimations().every(a=>a.playState==='finished')},null,{timeout:8000}).catch(()=>{});
   if(h>w){// hochkant: mit dem Finger nach oben wischen
    const cdp=await p.context().newCDPSession(p),tp=(type,y)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[{x:w/2,y}]});
    await tp('touchStart',Math.round(h*.66));for(let y=Math.round(h*.66)-10;y>=h*.12;y-=10){await tp('touchMove',y);await p.waitForTimeout(16)}await tp('touchEnd');await p.waitForTimeout(600)}
   const r=await p.evaluate(()=>{const R=s=>{const b=document.querySelector(s).getBoundingClientRect();return{t:Math.round(b.top),b:Math.round(b.bottom),h:Math.round(b.height)}};
    const n=document.querySelector('.bpcol.next .bpn'),a=n&&getComputedStyle(n,'::after');
    return{vh:innerHeight,knopf:R('#bpAll'),leiste:R('#bpTrack'),karte:R('#bpTrack .bpc'),du:a?{top:a.top,left:a.left}:null,kreis:n?n.clientWidth:0}});
   check(r.knopf.t>=0&&r.knopf.b<=r.vh&&r.leiste.t>=0&&r.leiste.b<=r.vh,`Blech-Pass ${name}: Leiste und „Alles abholen“ ganz im Bild${h>w?' (nach Wischen)':''}`,r);
   check(r.karte.h>=80,`Blech-Pass ${name}: Belohnungskarten nicht zusammengequetscht (mind. 80 px hoch)`,r.karte);
   check(!!r.du&&parseFloat(r.du.top)>0&&parseFloat(r.du.left)>=r.kreis,`Blech-Pass ${name}: Markierung „DU“ steht neben dem Kreis statt über der Karte`,r.du);
   const sl=await p.evaluate(()=>[...document.querySelectorAll('#bpTrack .bpc small[style]')].map(e=>{const k=e.closest('.bpc').getBoundingClientRect(),r=e.getBoundingClientRect();return{t:e.textContent,ganz:e.scrollWidth<=e.clientWidth+1&&r.left>=k.left-.5&&r.right<=k.right+.5&&r.bottom<=k.bottom+.5}}));
   check(sl.length>0&&sl.every(x=>x.ganz),`Blech-Pass ${name}: Seltenheit der Belohnungen ganz in der Karte (lange Angaben zweizeilig statt abgeschnitten)`,sl.filter(x=>!x.ganz).slice(0,3));
   // Seit 0.27: große Symbole (bis 0.26 höchstens 44 px), Schilder „PASS“/„GRATIS“ genau neben den Reihen, nächste Stufe beim Öffnen ganz zu sehen
   const sy=await p.evaluate(()=>{const B=e=>e.getBoundingClientRect(),tr=document.querySelector('#bpTrack'),nx=tr.querySelector('.bpcol.next'),c=nx.querySelectorAll('.bpc'),lp=tr.querySelector('.bprl .lp'),lf=tr.querySelector('.bprl .lf'),lb=tr.querySelector('.bprl');
     const gr=[...tr.querySelectorAll('.bpc .rwi>*')].filter(e=>!e.classList.contains('wide')).map(e=>{const b=B(e);return Math.round(Math.min(b.width,b.height))});
     const T=B(tr),N=B(nx),L=B(lb),P=B(c[0]),F=B(c[1]),lP=B(lp),lF=B(lf);
     return{min:Math.min(...gr),n:gr.length,schild:[lp.textContent,lf.textContent],neben:Math.abs(lP.top-P.top)<3&&Math.abs(lP.bottom-P.bottom)<3&&Math.abs(lF.top-F.top)<3&&Math.abs(lF.bottom-F.bottom)<3,
       sicht:N.left>=L.right-1&&N.right<=T.right+1}});
   check(sy.n>20&&sy.min>=52,`Blech-Pass ${name}: Symbole groß (mind. 52 px, bis 0.26 höchstens 44 px)`,sy);
   check(sy.schild.join('|')==='PASS|GRATIS'&&sy.neben,`Blech-Pass ${name}: Schilder „PASS“ und „GRATIS“ stehen genau neben ihrer Reihe`,sy);
   check(sy.sicht,`Blech-Pass ${name}: nächste Stufe beim Öffnen ganz zu sehen (nicht hinter den Schildern)`,sy);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  // Seit 0.27: Beim Öffnen und nach dem Kauf einer Stufe sind die gerade erreichte und die nächste Stufe ganz zu sehen –
  // auch hochkant, wo keine drei Karten nebeneinander passen (dort steckte die erreichte Stufe sonst halb hinter den Schildern)
  {const d=new Date(),sk=d.getFullYear()+'-'+String(d.getMonth()+1).padStart(2,'0');
   for(const[name,w,h,m]of[['PC 1280×720',1280,720],['Handy hochkant 360×640',360,640,1]]){
    const t=await L.open({vp:{width:w,height:h},ctx:m?{hasTouch:true,isMobile:true}:{},ls:{'blechduell-prog':JSON.stringify({...PR,coins:20000,st:{matches:3,kills:20},bp:{s:sk,own:false,tok:6400,cf:[1,2,3,4,5],cp:[]}}),'blechduell-opt':JSON.stringify(OP)}});await L.toMenu(t);const p=t.p;
    const ganz=()=>p.evaluate(()=>{const tr=document.querySelector('#bpTrack'),T=tr.getBoundingClientRect(),L=tr.querySelector('.bprl').getBoundingClientRect();
      return[...tr.querySelectorAll('.bpcol')].filter(c=>{const b=c.getBoundingClientRect();return b.left>=L.right-1&&b.right<=T.right+1}).map(c=>+c.querySelector('.bpn').textContent)});
    await p.evaluate(()=>document.querySelector('#toBp').click());await p.waitForTimeout(1200);const a=await ganz();
    await p.evaluate(()=>document.querySelector('#bpTierC').click());await p.waitForTimeout(1500);const b=await ganz();
    check(a.includes(6)&&a.includes(7)&&b.includes(7)&&b.includes(8),`Blech-Pass ${name}: erreichte und nächste Stufe ganz zu sehen, beim Öffnen und nach dem Kauf einer Stufe`,{offen:a,nachKauf:b});
    check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}}
  console.log('\n20 · Orbitalschlag: Einschlag dort, wohin man zielt');
  // Seit 0.27.1 folgt der Orbitalschlag dem Fadenkreuz (Blickrichtung samt Neigung) bis zur ersten Wand, zum Boden, auf ein Dach oder auf einen Gegner, höchstens 25 m weit.
  // Bis 0.27.0 suchte er nur waagerecht in Fußhöhe, höchstens 5,5 m weit, und hielt an jeder Kiste und Stufe an: Er kam oft direkt vor einem selbst herunter.
  {const ACC='ABIL,useAbil,wallAt,floorAt,PZ,dim:()=>({W,H,VS,PMAX}),parts:()=>G.map.parts,floors:()=>G.map.floors||[],ringY:()=>metPool.filter(g=>g.visible&&g.userData.wr&&g.userData.wr.visible).map(g=>+g.userData.wr.position.y.toFixed(3)),boomY:()=>boomPool.filter(g=>g.visible).map(g=>+g.position.y.toFixed(3)),';
   const erg={gegner:[],boden:[],wand:[],himmel:[]};let kiste=null,fehler=[];
   for(let n=0;n<2;n++){const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)},patch:s=>s.replace('window.__T={','window.__T={'+ACC)});await L.toMenu(t);
    check(await L.start(t,'dm'),`Deathmatch ${n+1} startet`);
    const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),D=__T.dim(),P=__T.parts(),R=me.st.radius,eye=43*D.VS*R/22,TP=Math.tan(D.PMAX),TOP=Math.max(...P.map(q=>q.h1));
      me.wp[7]=__T.ABIL.findIndex(a=>a.id==='strike');for(const q of G.players)if(q!==me)q.st=Object.assign({},q.st,{dmg:0});
      const inPart=(x,y,m)=>P.some(q=>{const w=q.r;return x>w[0]-m&&x<w[0]+w[2]+m&&y>w[1]-m&&y<w[1]+w[3]+m});
      const clear=(x0,y0,x1,y1,m)=>{const n=Math.ceil(Math.hypot(x1-x0,y1-y0)/8);for(let k=0;k<=n;k++){const f=k/n;if(inPart(x0+(x1-x0)*f,y0+(y1-y0)*f,m))return false}return true};
      const segD=(px,py,x0,y0,x1,y1)=>{const dx=x1-x0,dy=y1-y0,l=dx*dx+dy*dy;const f=l?Math.max(0,Math.min(1,((px-x0)*dx+(py-y0)*dy)/l)):0;return Math.hypot(px-x0-dx*f,py-y0-dy*f)};
      const foes=()=>G.players.filter(q=>q!==me&&q.alive);
      const noFoe=(x0,y0,x1,y1,skip)=>foes().every(q=>q===skip||segD(q.x,q.y,x0,y0,x1,y1)>q.st.radius+40);
      const spot=()=>{for(let i=0;i<400;i++){const x=80+Math.random()*(D.W-160),y=80+Math.random()*(D.H-160);if(!inPart(x,y,R+8)){me.x=x;me.y=y;me.z=0;me.fz=0;me.cr=false;me.alive=true;me.hp=me.st.maxHp;me.vx=0;me.vy=0;return true}}return false};
      const fire=()=>{me.abCd=0;G.meteors=[];__T.useAbil(me);const m=G.meteors[0];G.meteors=[];return m?{x:m.x,y:m.y}:null};
      const res={gegner:[],boden:[],wand:[],himmel:[]};
      for(let i=0;i<4000&&res.gegner.length<8;i++){if(!spot())break;
        const o=foes().map(q=>({q,d:Math.hypot(q.x-me.x,q.y-me.y)})).filter(o=>o.d>200&&o.d<2000&&clear(me.x,me.y,o.q.x,o.q.y,6)&&noFoe(me.x,me.y,o.q.x,o.q.y,o.q));if(!o.length)continue;const{q,d}=o[0];
        me.aim=Math.atan2(q.y-me.y,q.x-me.x);me.pt=Math.atan2(__T.PZ(q)+38*q.st.radius/22-eye,d);const m=fire();
        res.gegner.push({entf:Math.round(d),daneben:m?Math.round(Math.hypot(m.x-q.x,m.y-q.y)):null})}
      for(let i=0;i<4000&&res.boden.length<8;i++){if(!spot())break;const a=Math.random()*Math.PI*2,d=250+Math.random()*950,gx=me.x+Math.cos(a)*d,gy=me.y+Math.sin(a)*d;
        if(gx<80||gy<80||gx>D.W-80||gy>D.H-80||!clear(me.x,me.y,gx,gy,8)||!noFoe(me.x,me.y,gx,gy))continue;
        me.aim=a;me.pt=Math.atan2(-eye,d);const m=fire();res.boden.push({entf:Math.round(d),daneben:m?Math.round(Math.hypot(m.x-gx,m.y-gy)):null})}
      for(let i=0;i<4000&&res.wand.length<8;i++){if(!spot())break;const a=Math.random()*Math.PI*2,ca=Math.cos(a),sa=Math.sin(a);let wd=0;
        for(let d=5;d<=2500;d+=5){const x=me.x+ca*d,y=me.y+sa*d;if(x<8||y<8||x>D.W-8||y>D.H-8)break;if(__T.wallAt(x,y,4,eye)){wd=d;break}}
        if(wd<600||wd>2000||!noFoe(me.x,me.y,me.x+ca*wd,me.y+sa*wd))continue;
        me.aim=a;me.pt=0;const m=fire();res.wand.push({wand:wd,einschlag:m?Math.round(Math.hypot(m.x-me.x,m.y-me.y)):null})}
      for(let i=0;i<4000&&res.himmel.length<6;i++){if(!spot())break;const a=Math.random()*Math.PI*2,ca=Math.cos(a),sa=Math.sin(a);
        const nd=Math.ceil((TOP+10-eye)/TP)+10;if(!clear(me.x,me.y,me.x+ca*nd,me.y+sa*nd,8)||!noFoe(me.x,me.y,me.x+ca*nd,me.y+sa*nd))continue;
        let rand=2500;for(let d=10;d<=2500;d+=10){const x=me.x+ca*d,y=me.y+sa*d;if(x<8||y<8||x>D.W-8||y>D.H-8){rand=d-10;break}}
        me.aim=a;me.pt=D.PMAX;const m=fire();res.himmel.push({erwartet:rand,einschlag:m?Math.round(Math.hypot(m.x-me.x,m.y-me.y)):null})}
      // Gegner auf einer Kiste: Der Warnkreis muss oben auf der Kiste liegen, sonst steckt er unsichtbar in ihr
      let kiste=null;const F=__T.floors().filter(f=>f.h>=60&&f.r[2]>=40&&f.r[3]>=40),q=foes()[0];
      for(const f of F){if(kiste||!q)break;const cx=f.r[0]+f.r[2]/2,cy=f.r[1]+f.r[3]/2;
        for(let k=0;k<24&&!kiste;k++){const a=k/24*Math.PI*2,d=420,x=cx+Math.cos(a)*d,y=cy+Math.sin(a)*d,hx=f.r[2]/2+12,hy=f.r[3]/2+12;
          if(x<80||y<80||x>D.W-80||y>D.H-80||inPart(x,y,R+8))continue;
          const ex=cx+Math.cos(a)*Math.max(hx,hy)*1.5,ey=cy+Math.sin(a)*Math.max(hx,hy)*1.5;if(!clear(x,y,ex,ey,6))continue;
          me.x=x;me.y=y;me.z=0;me.fz=0;me.cr=false;me.alive=true;q.x=cx;q.y=cy;q.z=0;q.fz=f.h;q.vx=0;q.vy=0;
          if(!noFoe(x,y,cx,cy,q))continue;
          me.aim=Math.atan2(cy-y,cx-x);me.pt=Math.atan2(f.h+38*q.st.radius/22-eye,d);me.abCd=0;G.meteors=[];__T.useAbil(me);const m=G.meteors[0];
          if(m){m.t=30;kiste={oben:f.h,x:Math.round(m.x-cx),y:Math.round(m.y-cy),mx:m.x,my:m.y}}}}
      return{res,kiste}});
    for(const k in erg)erg[k].push(...r.res[k]);
    if(r.kiste&&!kiste){let y=null;for(let i=0;i<40&&!(y&&y.length);i++){await t.p.waitForTimeout(150);y=await t.p.evaluate(()=>__T.ringY())}kiste=Object.assign(r.kiste,{ring:y});
     // Dann einschlagen lassen: Brandfleck und Feuerball gehören ebenfalls oben auf die Kiste (bis 0.27.0 am Boden, also in der Kiste versteckt)
     await t.p.evaluate(()=>{for(const m of __T.G().meteors)m.t=.05});const soll=kiste.oben/100+.15;let x=null;
     for(let i=0;i<50;i++){await t.p.waitForTimeout(60);x=await t.p.evaluate(([mx,my])=>{const d=__T.G().decals.find(d=>d.scorch&&Math.abs(d.x-mx)<1&&Math.abs(d.y-my)<1);return{brand:d?+d.h.toFixed(1):null,feuer:__T.boomY()}},[kiste.mx,kiste.my]);if(x.brand!=null&&x.feuer.some(v=>Math.abs(v-soll)<.02))break}
     Object.assign(kiste,x||{})}
    await t.p.evaluate(()=>{__T.G().meteors=[]});fehler.push(...t.errs.slice(0,2));await t.close()}
   const ok=(a,f)=>a.length>=4&&a.every(f);
   check(ok(erg.gegner,x=>x.daneben!=null&&x.daneben<=30)&&erg.gegner.some(x=>x.entf>600),'Orbitalschlag: Zielt man auf einen Gegner (2–20 m entfernt, freie Sicht), schlägt er bei ihm ein',{versuche:erg.gegner.length,entfernungen:erg.gegner.map(x=>x.entf),daneben:erg.gegner.map(x=>x.daneben)});
   check(ok(erg.boden,x=>x.daneben!=null&&x.daneben<=20),'Zielt man auf den Boden (2,5–12 m entfernt), schlägt er genau dort ein',{versuche:erg.boden.length,daneben:erg.boden.map(x=>x.daneben)});
   check(ok(erg.wand,x=>x.einschlag!=null&&x.einschlag>=x.wand-25&&x.einschlag<=x.wand),'Zielt man auf eine Wand (6–20 m entfernt), schlägt er direkt davor ein',erg.wand);
   check(ok(erg.himmel,x=>x.einschlag!=null&&Math.abs(x.einschlag-x.erwartet)<=15),'Zielt man in den Himmel, kommt er in voller Reichweite (25 m) oder am Kartenrand herunter',erg.himmel);
   check(!!kiste&&Math.abs(kiste.x)<=30&&Math.abs(kiste.y)<=30&&kiste.ring&&kiste.ring.length===1&&Math.abs(kiste.ring[0]-(kiste.oben/100+.05))<.02,'Steht der Gegner auf einer Kiste, liegt der Warnkreis oben auf der Kiste',kiste&&{oben:kiste.oben,x:kiste.x,y:kiste.y,ring:kiste.ring});
   check(!!kiste&&kiste.brand!=null&&Math.abs(kiste.brand-(kiste.oben+.3))<.5&&!!kiste.feuer&&kiste.feuer.some(v=>Math.abs(v-(kiste.oben/100+.15))<.02),'Auch die Explosion erscheint oben auf der Kiste (Brandfleck und Feuerball)',kiste&&{oben:kiste.oben,brand:kiste.brand,feuer:kiste.feuer});
   check(fehler.length===0,'keine Fehler',fehler.slice(0,2))}
  done()
})().catch(e=>{console.error(e);process.exit(1)});
