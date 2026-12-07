// Treffer, Fähigkeiten, Perks und Waffen, Texte im Basis-Menü: Fehler aus der Bestandsaufnahme zu 0.28. Jede Prüfung (außer den Gegenproben) schlug mit 0.27.1 fehl.
const L=require('./lib'),{check,done}=L;const fs=require('fs');
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
// Nur in der Test-Kopie: Lese-Zugänge, Merker für Treffer (Kopf ja/nein) und für die angezeigte Restzeit der Fähigkeit, eingefrorene Zombies
const ACC='MAPS,sa:p=>strikeAt(p),VS:()=>VS,cam0:()=>cams[0],wallAt:(x,y,r,h)=>wallAt(x,y,r,h),dim:()=>({W,H}),kill:(t,s)=>kill(t,s),abQ:()=>abQ,pause:v=>togglePause(v),UPS,WPN,'+
  'ringR:()=>metPool.filter(g=>g.visible&&g.userData.wr&&g.userData.wr.visible).map(g=>Math.round(g.userData.wr.scale.x*100)),';
const pat=s=>s.replace('window.__T={','window.__T={'+ACC)
  .replace('function hurt(t,amt,src,o){o=o||{};','function hurt(t,amt,src,o){o=o||{};if(window.__HL)window.__HL.push({i:t.i,kopf:!!o.head});')
  .replace('function zHurt(z,dmg,src,o){if(z.hp<=0)return;o=o||{};','function zHurt(z,dmg,src,o){if(z.hp<=0)return;o=o||{};if(window.__HL)window.__HL.push({z:z.id,kopf:!!o.head});')
  .replace('if(z.dieT>0){z.dieT-=dt;continue}if(z.rise>0){z.rise-=dt;continue}','if(z.__frz){z.vx=z.vy=0;continue}if(z.dieT>0){z.dieT-=dt;continue}if(z.rise>0){z.rise-=dt;continue}')
  .replace(',now=performance.now(),left=',',now=performance.now(),left=window.__abL=')
  .replace('p.shotN=(p.shotN||0)+1;','p.shotN=(p.shotN||0)+1;if(window.__st&&p===window.__stP)window.__st.push(G.time);');
// Deathmatch immer auf der Karte Vulkankrater: Dort gibt es lange freie Strecken. Auf der kleinen Atomsiedlung (kommt im Deathmatch per Zufall auch vor) fand der Test keine.
const open=async(pr,op)=>{const t=await L.open({ls:{'blechduell-prog':JSON.stringify(pr||PR),'blechduell-opt':JSON.stringify(op||OP)},patch:pat});await L.toMenu(t);
  await t.p.evaluate(()=>{const o=__T.opt;o.gm='dm';o.map=__T.MAPS.findIndex(m=>m.n==='Vulkankrater')});return t};
const dm=async t=>{const ok=await L.start(t,'dm'),k=await t.p.evaluate(()=>__T.G().map.n);check(ok&&k==='Vulkankrater','Deathmatch startet (Karte Vulkankrater)',{karte:k})};
// Hilfen im Browser: warten und eine freie gerade Strecke suchen (keine Wand von 5 bis 120 cm Höhe)
const HELP=()=>{window.__TH={zz:ms=>new Promise(r=>setTimeout(r,ms)),raf:()=>new Promise(r=>requestAnimationFrame(()=>r())),
  linie:(len,rad)=>{const D=__T.dim();for(let i=0;i<8000;i++){const ax=i%2,x=150+Math.random()*(D.W-300),y=150+Math.random()*(D.H-300);if(ax?y+len>D.H-60:x+len>D.W-60)continue;let ok=true;
    for(let d=-60;d<=len&&ok;d+=10)for(const h of[5,40,80,120])if(ax?__T.wallAt(x,y+d,rad,h):__T.wallAt(x+d,y,rad,h)){ok=false;break}if(ok)return{x,y,ax,at:(d,dq)=>ax?[x+(dq||0),y+d]:[x+d,y+(dq||0)]}}return null}}};
// Schüsse aus 3 m auf das Ziel: Fadenkreuz in der Höhe h (cm über dem Boden, an der Mitte des Ziels). Ergebnis je Höhe: kopf, koerper oder daneben
const SCHUSS=async([hs,zombie])=>{const H=window.__TH,G=__T.G(),me=__T.me();__T.setWp(me,[0,0,0,0,0,0,0,0]);me.st.inacc=0;me.st.spread=0;me.st.count=1;
  let z=null;if(zombie){for(let i=0;i<150&&!z;i++){await H.zz(200);z=(G.zombies||[]).find(q=>q.hp>0&&!(q.rise>0)&&(q.ty|0)===0)}if(!z)return{fehlt:'kein Zombie'};for(const q of G.zombies)q.__frz=1;G.zm.toSpawn=0}
  else{G.admFreeze=true;z=G.players.find(p=>p!==me&&p.alive)}
  const D=300,L0=H.linie(D+100,34);if(!L0)return{fehlt:'keine freie Strecke'};
  const andere=zombie?G.zombies:G.players.filter(p=>p!==me);
  const place=()=>{for(const q of andere)if(q!==z){const[x,y]=L0.at(-400,400);q.x=x;q.y=y}[me.x,me.y]=L0.at(0);me.vx=me.vy=0;me.z=0;me.fz=0;me.cr=false;me.aim=L0.ax?Math.PI/2:0;me.hp=me.st.maxHp;
    [z.x,z.y]=L0.at(D);z.vx=z.vy=0;if(!zombie){z.z=0;z.fz=0;z.cr=false;z.spP=0;z.st.dodge=0;z.domeN=0;z.shUp=false;z.alive=true}};
  place();for(let i=0;i<20;i++){await H.raf();place()}
  const eye=__T.cam0().position.y*100,res={augeCm:Math.round(eye)};window.__HL=[];
  for(const h of hs){place();me.pt=Math.atan2(h-eye,D);if(zombie)z.hp=1e6;else z.hp=z.st.maxHp;me.cool=0;me.ammo=me.st.mag;me.rl=0;window.__HL.length=0;__T.shoot(me);await H.zz(700);
    const e=window.__HL.find(e=>zombie?e.z===z.id:e.i===z.i);res[h]=e?(e.kopf?'kopf':'koerper'):'daneben'}
  window.__HL=null;return res};
(async()=>{
  console.log('\n1 · Zielen: Die Kugel fliegt ins Fadenkreuz (Roboter, 3 m)');
  // Seit 0.28 startet die Kugel in der Ich-Sicht auf Augenhöhe. Bis 0.27 flog sie 14 cm unter dem Fadenkreuz: Kopftreffer gab es nur, wenn man über den Roboter zielte.
  // Der Roboter (ohne Hut): Kugel bis 65 cm, Gesicht 27–52 cm. Kopftreffer zählen ab 56 cm.
  {const t=await open();await dm(t);await t.p.evaluate(HELP);
   const r=await t.p.evaluate(SCHUSS,[[62,38,95],false]);
   check(r[62]==='kopf','Fadenkreuz oben auf der Kuppel (62 cm): Kopftreffer',r);
   check(r[38]==='koerper','Gegenprobe: Fadenkreuz auf dem Gesicht (38 cm): Treffer, kein Kopftreffer',r);
   check(r[95]==='daneben','Fadenkreuz 30 cm über der Kuppel (95 cm): kein Treffer',r);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n2 · Zombies: Trefferzonen passen zur Figur, Wiederbeleber allein');
  // Normalo: sichtbar bis 70 cm, Gesicht 24–54 cm. Bis 0.27 zählten Treffer bis 100 cm und Kopftreffer erst ab 64 cm – dazu flog die Kugel 14 cm tiefer.
  {const t=await open();check(await L.start(t,'zm'),'Zombies startet');await t.p.evaluate(HELP);
   const r=await t.p.evaluate(SCHUSS,[[62,38,95],true]);
   check(r[62]==='kopf','Fadenkreuz oben auf der Kuppel des Zombies (62 cm): Kopftreffer',r);
   check(r[38]==='koerper','Gegenprobe: Fadenkreuz auf dem Gesicht des Zombies (38 cm): Treffer, kein Kopftreffer',r);
   check(r[95]==='daneben','Fadenkreuz 25 cm über dem Zombie (95 cm): kein Treffer (bis 0.27 ein Treffer)',r);
   // A1: Allein mit „Wiederbeleber“ steht man nach 2,5 s wieder auf. Bis 0.27 endete das Spiel sofort.
   const a=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me();me.zp=me.zp||{};me.zp.qr=1;__T.hurt(me,99999,null,{});const unten=!!me.down;
     await H.zz(700);const ende1=!!G.zm.over;await H.zz(3000);return{unten,endeNach07s:ende1,ende:!!G.zm.over,wiederAuf:!me.down&&me.alive}});
   check(a.unten&&!a.endeNach07s&&!a.ende&&a.wiederAuf,'Allein mit Wiederbeleber: Das Spiel läuft weiter, nach 2,5 s steht man wieder',a);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n3 · Fähigkeiten: Restzeit nach Tod und Pause, Q im Tod, Warnkreis, Orbitalschlag an Wänden');
  {const t=await open(Object.assign({},PR,{ab:[1,2,3,4,5,6,7],xp:99999999}));await dm(t);await t.p.evaluate(HELP);
   // Nitro (30 s) einsetzen, sterben, wieder einsteigen: Die Anzeige muss die echte Sperre zeigen (bis 0.27 lief die Anzeige weiter, die Sperre stand still)
   const a=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me();G.admFreeze=true;me.wp[7]=1;me.abCd=0;G.abReady=0;__T.abQ()[0]++;await H.zz(300);
     __T.kill(me,null);for(let i=0;i<80&&!me.alive;i++)await H.zz(100);await H.zz(400);return{sperre:+(me.abCd||0).toFixed(2),anzeige:+(window.__abL||0).toFixed(2)}});
   check(a.sperre>20&&Math.abs(a.sperre-a.anzeige)<.5,'Nach Tod und Wiedereinstieg zeigt die Anzeige die echte Restzeit (Abweichung unter 0,5 s)',a);
   const b=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me();me.abCd=0;G.abReady=0;__T.abQ()[0]++;await H.zz(300);__T.pause(true);await H.zz(3000);__T.pause(false);await H.zz(300);
     return{sperre:+(me.abCd||0).toFixed(2),anzeige:+(window.__abL||0).toFixed(2)}});
   check(b.sperre>20&&Math.abs(b.sperre-b.anzeige)<.5,'Nach 3 s im Pausenmenü zeigt die Anzeige die echte Restzeit',b);
   await t.p.waitForTimeout(500);
   // Q drücken, während man tot ist: Beim Wiedereinstieg darf die Fähigkeit nicht losgehen (bis 0.27 ging sie los)
   await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();me.abCd=0;G.abReady=0;me.nitT=0;__T.kill(me,null)});await t.p.waitForTimeout(500);await t.p.keyboard.press('KeyQ');
   const c=await t.p.evaluate(async()=>{const H=window.__TH,me=__T.me();for(let i=0;i<80&&!me.alive;i++)await H.zz(100);await H.zz(400);return{lebt:me.alive,sperre:+(me.abCd||0).toFixed(2),nitro:+(me.nitT||0).toFixed(2)}});
   check(c.lebt&&!(c.sperre>0)&&!(c.nitro>0),'Q im Tod löst die Fähigkeit beim Wiedereinstieg nicht aus',c);
   // Orbitalschlag: Warnkreis von Anfang bis Ende so groß wie der Schadensbereich (1,5 m). Bis 0.27 schrumpfte er von 1,22 m auf 0,77 m.
   const d=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me(),L0=H.linie(900,60);if(!L0)return{fehlt:'keine freie Strecke'};const[mx,my]=L0.at(500);[me.x,me.y]=L0.at(0);
     const[qa,qb]=G.players.filter(p=>p!==me&&p.alive);const setz=(q,a)=>{[q.x,q.y]=L0.at(500+a);q.vx=q.vy=0;q.z=0;q.fz=0;q.hp=q.st.maxHp;q.spP=0;q.st.dodge=0;q.domeN=0;q.shUp=false};setz(qa,120);setz(qb,-182);
     // Bis zum Einschlag beide Gegner festhalten (die Spielzeit kann auf einem langsamen Rechner hinter der echten Zeit zurückbleiben)
     const m0={x:mx,y:my,t:1.4,o:me,str:1};G.meteors=[m0];const rs=[];for(let i=0;i<11&&G.meteors.includes(m0);i++){await H.zz(110);if(!G.meteors.includes(m0))break;setz(qa,120);setz(qb,-182);rs.push(...__T.ringR())}
     for(let i=0;i<80&&G.meteors.includes(m0);i++){await H.zz(50);if(G.meteors.includes(m0)){setz(qa,120);setz(qb,-182)}}
     await H.zz(300);return{ring:[Math.min(...rs),Math.max(...rs)],eingeschlagen:!G.meteors.includes(m0),schadenInnen:Math.round(qa.st.maxHp-qa.hp),schadenAussen:Math.round(qb.st.maxHp-qb.hp)}});
   check(d.ring&&d.ring[0]>=147&&d.ring[1]<=153,'Orbitalschlag: Der Warnkreis ist von Anfang an so groß wie der Schadensbereich (1,5 m)',d);
   check(d.eingeschlagen&&d.schadenInnen>0&&d.schadenAussen===0,'Gegenprobe: Schaden im Warnkreis, keiner ganz außerhalb',d);
   // Orbitalschlag auf eine Wand (6–20 m entfernt): Er schlägt direkt davor ein, nie dahinter. Bis 0.27 suchte der Strahl in 10-cm-Schritten und übersprang
   // manchmal eine Wandecke (0,7 % der Schüsse auf eine Wand). Geprüft auf 5 Karten mit je 300 Schüssen; die Wand sucht der Test in 5-cm-Schritten.
   const w=await t.p.evaluate(()=>{const me=__T.me(),G=__T.G(),out={versuche:0,daneben:[]};__T.pause(true);
     for(const k of['Neon-Distrikt','Frostfestung','Kristallhöhle','Großstadt','Schrottplatz']){const i=__T.MAPS.findIndex(m=>m.n===k);if(i<0)continue;__T.loadMap(i);
       for(const q of G.players)if(q!==me)q.alive=false;me.alive=true;const D=__T.dim(),R=me.st.radius,eye=43*__T.VS()*R/22;let n=0;
       for(let a0=0;a0<6000&&n<300;a0++){const x=80+Math.random()*(D.W-160),y=80+Math.random()*(D.H-160);if(__T.wallAt(x,y,R+8,20))continue;
         me.x=x;me.y=y;me.z=0;me.fz=0;me.cr=false;const a=Math.random()*Math.PI*2,ca=Math.cos(a),sa=Math.sin(a);let wd=0;
         for(let d=5;d<=2500;d+=5){const px=x+ca*d,py=y+sa*d;if(px<8||py<8||px>D.W-8||py>D.H-8)break;if(__T.wallAt(px,py,4,eye)){wd=d;break}}
         if(wd<600||wd>2000)continue;me.aim=a;me.pt=0;const s=__T.sa(me),e=Math.round(Math.hypot(s.x-x,s.y-y));n++;out.versuche++;if(!(e>=wd-25&&e<=wd))out.daneben.push({karte:k,wand:wd,einschlag:e})}}
     __T.pause(false);return out});
   check(w.versuche>=1000&&w.daneben.length===0,'Orbitalschlag auf eine Wand: schlägt direkt davor ein, nie dahinter (auch an Wandecken)',{versuche:w.versuche,daneben:w.daneben.length,bsp:w.daneben.slice(0,3)});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n4 · Perks: Sprünge, Adrenalin, Raketenstiefel, Minen');
  {const t=await open();await dm(t);await t.p.evaluate(HELP);
   const a=await t.p.evaluate(()=>{const f=id=>__T.UPS.find(u=>u.id===id).f;const s1={jumps:1,jumpV:430},s2={jumps:1,jumpV:430};f('triple')(s1);f('jump')(s1);f('jump')(s2);f('triple')(s2);return{dreifachDannFedern:s1.jumps,federnDannDreifach:s2.jumps}});
   check(a.dreifachDannFedern===3&&a.federnDannDreifach===3,'Dreifachsprung und Sprungfedern ergeben in jeder Reihenfolge 3 Sprünge',a);
   const b=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();G.admFreeze=true;const q=G.players.find(p=>p!==me&&p.alive);me.st.adren=1;me.adrT=6;__T.kill(q,me);return{kampfrausch:+me.adrT.toFixed(2)}});
   check(b.kampfrausch>=5.9,'Adrenalin kürzt einen laufenden Kampfrausch nicht (6 s bleiben 6 s)',b);
   // Raketenstiefel: Sprinten 25 % schneller – echt gelaufen (W und Umschalt gedrückt, 1,5 s Spielzeit auf freier Strecke)
   const lauf=async boots=>{await t.p.evaluate(boots=>{const H=window.__TH,G=__T.G(),me=__T.me();G.admFreeze=true;const L0=window.__LB||(window.__LB=H.linie(1200,40));[me.x,me.y]=L0.at(0);me.vx=me.vy=0;me.z=0;me.fz=0;me.aim=L0.ax?Math.PI/2:0;me.pt=0;
       me.st.boots=0;if(boots)__T.UPS.find(u=>u.id==='boots').f(me.st);window.__vmax=0;clearInterval(window.__vi);window.__vi=setInterval(()=>{window.__vmax=Math.max(window.__vmax,Math.hypot(me.vx,me.vy))},20)},boots);
     const g0=await t.p.evaluate(()=>__T.G().time);await t.p.keyboard.down('ShiftLeft');await t.p.keyboard.down('KeyW');await t.p.waitForFunction(g0=>__T.G().time-g0>1.5,g0,{timeout:15000}).catch(()=>{});await t.p.keyboard.up('KeyW');await t.p.keyboard.up('ShiftLeft');
     return t.p.evaluate(()=>{clearInterval(window.__vi);return Math.round(window.__vmax)})};
   const v0=await lauf(false),v1=await lauf(true);await t.p.waitForTimeout(300);const v2=await lauf(false);
   check(v0>0&&Math.abs(v0-v2)<=v0*.02&&Math.abs(v1/v0-1.25)<=.02,'Raketenstiefel: Sprinten ist 25 % schneller (bis 0.27: 19 %)',{ohne:v0,mit:v1,ohneNochmal:v2,faktor:+(v1/v0).toFixed(3)});
   // Minen: Eine Mine, auf die niemand tritt, zerfällt nach Ablauf, ohne zu explodieren (bis 0.27 explodierte sie und traf Gegner daneben)
   const m=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me(),L0=H.linie(600,40);[me.x,me.y]=L0.at(0);const q=G.players.find(p=>p!==me&&p.alive);
     const probe=async(abst,zeit)=>{const[mx,my]=L0.at(300);[q.x,q.y]=L0.at(300+abst);q.vx=q.vy=0;q.z=0;q.fz=0;q.alive=true;q.hp=q.st.maxHp;q.spP=0;q.st.dodge=0;q.domeN=0;q.shUp=false;
       G.grens.push({x:mx,y:my,vx:0,vy:0,r:9,t:zeit,mine:1,arm:0,o:me,ci:me.i});await H.zz(1000);return Math.round(q.st.maxHp-q.hp)};
     return{daneben:await probe(72,.4),drauf:await probe(30,20)}});
   check(m.daneben===0,'Abgelaufene Mine explodiert nicht (Gegner 72 cm daneben bleibt heil)',m);
   check(m.drauf>0,'Gegenprobe: Tritt ein Gegner darauf, geht die Mine hoch',m);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n5 · Waffen: Schutzkuppel, Feuerrate, Zielmodus nach dem Tod');
  {const t=await open(PR,Object.assign({},OP,{adsm:'toggle'}));await dm(t);await t.p.evaluate(HELP);
   // Ein Schuss ist ein Treffer für die Schutzkuppel – auch mit der Pump (8 Kugeln). Bis 0.27 leerte ein Pump-Schuss die Kuppel (2 Treffer).
   const a=await t.p.evaluate(async()=>{const H=window.__TH,G=__T.G(),me=__T.me();G.admFreeze=true;const q=G.players.find(p=>p!==me&&p.alive),L0=H.linie(300,40);
     __T.setWp(me,[__T.WPN.findIndex(w=>w.id==='pump'),0,0,0,0,0,0,0]);[me.x,me.y]=L0.at(0);me.z=0;me.fz=0;me.aim=L0.ax?Math.PI/2:0;me.pt=0;[q.x,q.y]=L0.at(80);q.z=me.z;q.fz=0;q.vx=q.vy=0;
     q.hp=q.st.maxHp;q.domeN=2;q.domeT=5;q.spP=0;me.cool=0;me.ammo=me.st.mag;__T.shoot(me);await H.zz(500);return{kuppelNachher:q.domeN|0,schaden:Math.round(q.st.maxHp-q.hp),kugeln:me.st.count}});
   check(a.kuppelNachher===1&&a.schaden===0,'Ein Pump-Schuss kostet die Schutzkuppel einen Treffer, dahinter kein Schaden',a);
   // Feuerrate: Taste F 3 s halten. Gemessen in Spielzeit vom ersten bis zum letzten Schuss, den Zeitpunkt jedes Schusses hält die Test-Kopie fest (bis 0.27 ging bei jedem Schuss der Rest des Bildschritts verloren: LMG 8,5 statt 9,5)
   const ok=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me();G.admFreeze=true;__T.setWp(me,[__T.WPN.findIndex(w=>w.id==='lmg'),0,0,0,0,0,0,0]);me.st.mag=500;me.ammo=500;me.rl=0;
     window.__stP=me;window.__st=[];return true});
   await t.p.waitForTimeout(300);await t.p.evaluate(()=>{window.__st.length=0});await t.p.keyboard.down('KeyF');await t.p.waitForTimeout(3000);await t.p.keyboard.up('KeyF');
   const b=await t.p.evaluate(()=>{const s=window.__st,me=__T.me();window.__st=null;return{soll:+me.st.rate.toFixed(2),schuesse:s.length,gemessen:s.length>10?+((s.length-1)/(s[s.length-1]-s[0])).toFixed(2):0}});
   check(ok&&b.gemessen>=b.soll*.97&&b.gemessen<=b.soll*1.03,'LMG schießt so schnell, wie angegeben (±3 %)',b);
   // Zielmodus „Umschalten“: Nach dem eigenen Abschuss ist man beim Wiedereinstieg nicht mehr im Zielmodus
   const c=await t.p.evaluate(async()=>{const H=window.__TH,me=__T.me();__T.setWp(me,[0,0,0,0,0,0,0,0]);__T.ads(true);await H.zz(300);const vor=!!me.ads;
     __T.hurt(me,99999,null,{});for(let i=0;i<80&&!me.alive;i++)await H.zz(100);await H.zz(400);return{vorher:vor,nachher:!!me.ads}});
   check(c.vorher&&!c.nachher,'Zielmodus endet mit dem eigenen Abschuss',c);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}

  console.log('\n6 · Texte sagen, was das Spiel macht (Deutsch und Englisch)');
  {const s=fs.readFileSync(L.FILE,'utf8');
   const da=['+3 Kugeln mit Streuung, −30 % Schaden je Kugel, −40 % Reichweite und Magazin','+3 bullets with spread, −30 % damage per bullet, −40 % range and magazine',
     'Klaut je Gegner 50 % Schrott (bis 500)','Steals 50 % scrap (max. 500 per enemy)',
     '· nur Deathmatch, Team-Deathmatch und Raketenkrieg','· Deathmatch, Team Deathmatch and Rocket War only',
     '+20 % Kugeltempo, fliegt 38 % weiter','+20 % bullet speed, flies 38 % farther','Sturmgewehr mit viel Wucht.','Events (nur Klassik)','Events (Classic only)'];
   const weg=['−30 % Streuung beim Dauerfeuer','−30 % spread on sustained fire','+20 % Kugeltempo, +15 % Reichweite','Sturmgewehr mit viel Durchschlag'];
   const fehlt=da.filter(x=>!s.includes(x)),noch=weg.filter(x=>s.includes(x));
   check(!fehlt.length&&!noch.length,'Perk Schrotflinte, Magnet, Fähigkeiten-Leiste, Langer Lauf, Kompensator, AK und Events beschreiben, was sie tun',{fehlt,noch})}

  console.log('\n7 · Raketenkrieg: Jede Karte im Basis-Menü zeigt ihren Text ganz (PC-Fenster, Deutsch und Englisch)');
  // Bis 0.27 war auf Englisch der Text der EMP-Karte abgeschnitten („… and shield for 12.“), und in drei Karten stand die Einheit allein in der nächsten Zeile („12“ / „s“).
  // Auf Deutsch trennte der Umbruch in der Magnet-Karte „50“ von „%“.
  for(const sp of['de','en']){const t=await L.open({vp:{width:1280,height:720},ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(Object.assign({},OP,{lang:sp}))}});await L.toMenu(t);
   const los=await L.start(t,'rak');await t.p.waitForTimeout(800);await t.p.keyboard.press('KeyB');await t.p.waitForTimeout(700);
   const r=await t.p.evaluate(()=>{const k=[...document.querySelectorAll('#rkMenu .rki')].filter(e=>e.offsetParent),x=[...document.querySelectorAll('#rkMenu .rki b,#rkMenu .rki small')].filter(e=>e.offsetParent);
     // Zahl und Einheit („12 s“, „50 %“): Steht die Einheit tiefer als die Zahl, hat der Zeilenumbruch sie getrennt
     let paare=0;const getrennt=x.filter(e=>e.tagName==='SMALL').flatMap(e=>{const n=e.firstChild;if(!n||n.nodeType!==3)return[];const s=n.textContent,re=/\d[ \u00a0](?:s|%)(?=[\s).,]|$)/g,o=[],g=document.createRange(),y=i=>{g.setStart(n,i);g.setEnd(n,i+1);return g.getBoundingClientRect().top};let m;
       while((m=re.exec(s))){paare++;if(Math.abs(y(m.index)-y(m.index+2))>2)o.push(s)}return o});
     return{karten:k.length,texte:x.length,abgeschnitten:x.filter(e=>e.scrollHeight>e.clientHeight+3||e.scrollWidth>e.clientWidth+2).map(e=>e.textContent),paare,getrennt}});
   check(los&&r.karten===14&&r.texte===28&&!r.abgeschnitten.length,sp==='de'?'Gegenprobe Deutsch: alle 14 Karten mit Namen und ganzem Text':'Englisch: alle 14 Karten mit Namen und ganzem Text',r);
   check(r.paare>=4&&!r.getrennt.length,(sp==='de'?'Deutsch: Zahl und Einheit (zum Beispiel „50 %“)':'Englisch: Zahl und Einheit (zum Beispiel „12 s“)')+' stehen in derselben Zeile',{paare:r.paare,getrennt:r.getrennt});
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close()}
  done()
})().catch(e=>{console.error(e);process.exit(1)});
