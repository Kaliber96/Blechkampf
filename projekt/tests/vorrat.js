// Zombie-Modus: Vorrat an Munition, Munition kaufen, Getränke beschreiben, ersetzen und wegwerfen (seit 0.39, Wunsch von Kaliber96:
// „gegen Runde 15 zu viel Geld … Muni kaufen zwischendurch … Fähigkeiten kurz beschreiben … löschen oder austauschen“).
// Mit 0.38 schlagen fast alle Prüfungen fehl (es gibt weder Vorrat noch Beschreibung noch Wegwerfen).
// Grenze: Wie es aussieht und klingt, prüft dieser Test nicht (dafür Fotos); auch nicht, ob die Menge an Munition sich beim Spielen gut anfühlt, und nicht den Gast
// (dessen Anzeige prüft tests/zombies-online.js, Abschnitt Vorrat).
// Aufruf: node tests/vorrat.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={ZV:()=>typeof zResMax==="function"?{max:zResMax,full:zmAmmoFull,ord:zpOrd,mask:zpMask,sw:zmSwitch}:null,');
const save=o=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify({nick:'Test'})});
(async()=>{
  const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);const p=t.p;
  check(await L.start(t,'zm'),'Zombie-Modus läuft');
  await p.evaluate(()=>{const m=__T.me();m.adm={god:true};m.pts=99999;__T.G().zm.dm=0.01});
  // Hilfen im Seiten-Kontext
  const stat=()=>p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{zi:m.zw,cur:m.zw[m.zs|0],zr:m.zr,ammo:m.ammo,mag:m.st.mag,rl:m.rl,max:Z?Z.max(m):null,pts:m.pts}});
  const stehe=(typ,k)=>p.evaluate(([typ,k])=>{const m=__T.me(),d=__T.zm.Def(),s=d.st.find(s=>s.t===typ&&(k==null||(typ==='perk'?s.k===k:s.wi===k)));if(!s)return false;m.x=s.x;m.y=s.y;const c=__T.zm.Near(m);return!!c&&c.k==='s'&&c.s===s},[typ,k]);
  const gebe=zi=>p.evaluate(zi=>{__T.zm.Give(__T.me(),zi)},zi);
  const benutze=()=>p.evaluate(()=>{__T.zm.Use(__T.me())});

  console.log('\n1 · Vorrat: Nachladen kostet Munition aus dem Vorrat');
  const s0=await stat();
  check(s0.zr===-1,'Die Startpistole hat immer genug (Vorrat unbegrenzt)',s0);
  await gebe(4);const s1=await stat();
  check(s1.cur===4&&s1.max>0&&s1.zr===s1.max&&s1.max===s1.mag*8,'Eine andere Waffe hat 8 Ersatz-Magazine Vorrat',s1);
  await p.evaluate(()=>{__T.me().ammo=0});await p.keyboard.press('KeyR');
  const r1=await wait(p,()=>{const m=__T.me();return m.rl===0&&m.ammo===m.st.mag?{ammo:m.ammo,zr:m.zr}:null},12000);
  check(!!r1&&r1.zr===s1.max-s1.mag,'Nachladen: Magazin voll, der Vorrat sinkt um ein Magazin',r1);
  // Teilweise: nur 5 Schuss im Vorrat
  await p.evaluate(()=>{const m=__T.me();m.ammo=0;m.zr=5});await p.keyboard.press('KeyR');
  const r2=await wait(p,()=>{const m=__T.me();return m.rl===0&&m.ammo>0?{ammo:m.ammo,zr:m.zr}:null},12000);
  check(!!r2&&r2.ammo===5&&r2.zr===0,'Reicht der Vorrat nicht, kommen die letzten Schuss ins Magazin',r2);
  // Leer: kein Nachladen mehr
  await p.evaluate(()=>{const m=__T.me();m.ammo=0;m.zr=0});await p.keyboard.press('KeyR');await p.waitForTimeout(1500);
  const r3=await stat();
  check(r3.rl===0&&r3.ammo===0&&r3.zr===0,'Ohne Vorrat startet das Nachladen nicht (Magazin bleibt leer)',r3);
  const hud=await p.evaluate(()=>__T.G().zhint||'');
  // Waffenwechsel: jede Waffe behält ihren Vorrat
  await p.evaluate(()=>{const m=__T.me();m.zr=17;m.ammo=4});await gebe(2);
  await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();Z.sw(m,0)});const sp=await stat();
  await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();Z.sw(m,1)});const sa=await stat();
  check(sp.cur===1&&sp.zr===-1&&sa.cur===4&&sa.zr===17&&sa.ammo===4,'Beim Wechseln behält jede Waffe ihr Magazin und ihren Vorrat',{pistole:sp,ak:sa});

  console.log('\n2 · Munition kaufen: Wandwaffe, die man schon hat, kostet die Hälfte');
  const w=await p.evaluate(()=>{const d=__T.zm.Def(),s=d.st.find(s=>s.t==='w'&&s.wi!==1&&s.p>0);return s?{wi:s.wi,p:s.p}:null});
  check(!!w,'Es gibt eine Wandwaffe zum Testen',w);
  await gebe(w.wi);
  await p.evaluate(()=>{const m=__T.me();m.zr=7;m.ammo=3;m.pts=5000});
  check(await stehe('w',w.wi),'Ich stehe an der Wandwaffe');
  await p.waitForTimeout(700);
  const hint=await p.evaluate(()=>__T.G().zhint||'');
  const preis=Math.max(50,Math.round(w.p/100)*50);
  await benutze();const k1=await stat();
  check(5000-k1.pts===preis&&k1.zr===k1.max&&k1.ammo===k1.mag,'Nochmal kaufen: halber Preis, Vorrat und Magazin wieder voll',{preis,bezahlt:5000-k1.pts,k1});
  check(/Munition/.test(hint)&&hint.includes(String(preis).replace(/\B(?=(\d{3})+(?!\d))/g,'.')),'Der Hinweis nennt „Munition“ und den halben Preis',hint);
  await benutze();const k2=await stat();
  check(k2.pts===k1.pts,'Ist alles voll, kostet es nichts („Munition ist voll“)',[k1.pts,k2.pts]);
  await p.evaluate(()=>{const m=__T.me();m.zr=3;m.pts=10});await benutze();const k3=await stat();
  check(k3.zr===3&&k3.pts===10,'Zu wenig Punkte: nichts passiert',k3);
  // Dieselbe Waffe nochmal aus der Wunderkiste füllt den Vorrat auch
  await p.evaluate(()=>{const m=__T.me();m.zr=2});await gebe(w.wi);const k4=await stat();
  check(k4.zr===k4.max,'Dieselbe Waffe nochmal aus der Wunderkiste: Vorrat wieder voll',k4);
  // Aufrüster
  await p.evaluate(()=>{const m=__T.me();m.zr=2;m.ammo=1;m.pts=99999;__T.G().zm.pow=true});
  if(await stehe('pap')){await benutze();const k5=await stat();check(k5.zr===k5.max&&k5.ammo===k5.mag&&k5.mag>0,'Aufrüster: Magazin und Vorrat wieder voll',k5)}else check(false,'Aufrüster erreichbar');
  // Munitionskiste (Abwurf Nr. 5): füllt alle Waffen
  await p.evaluate(()=>{const m=__T.me();m.zr=1;m.zrm={};m.zrm[1]=0;m.zrm[2]=3;m.x+=0;__T.zm.Drop(m.x,m.y,5)});
  const gone=await wait(p,()=>{const Z=__T.G().zm,m=__T.me();return!Z.drops.some(d=>Math.hypot(d.x-m.x,d.y-m.y)<80)},8000);
  const k6=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{zr:m.zr,max:Z.max(m),rest:Object.keys(m.zrm||{}).length}});
  check(!!gone&&k6.zr===k6.max&&k6.rest===0,'Munitionskiste: wird eingesammelt, Vorrat aller Waffen wieder voll',k6);

  console.log('\n3 · Getränke: beschrieben, ersetzbar, wegwerfbar');
  await p.evaluate(()=>{const m=__T.me();m.zp={};m.zdel=null;__T.zm.Apply(m,true);m.pts=99999});
  const ks=await p.evaluate(()=>__T.zm.Def().st.filter(s=>s.t==='perk').map(s=>s.k));
  check([0,1,2,3,4].every(k=>ks.includes(k)),'Die Karte hat mindestens fünf Getränke-Automaten',ks);
  // Beschreibung am Automaten (erst wenn der Strom an ist)
  await p.evaluate(()=>{__T.G().zm.pow=true});
  check(await stehe('perk',1),'Ich stehe am Turbo-Tonic');await p.waitForTimeout(700);
  const ds=await p.evaluate(()=>({d:__T.G().zdsc,l:__T.G().zhint,soll:__T.ZPERK[1].d}));
  check(!!ds.d&&ds.d===ds.soll&&ds.soll.length>5,'Am Getränke-Automaten steht eine kurze Beschreibung',ds);
  // Vier Getränke kaufen: Panzer-Pils zuerst
  for(const k of[0,1,2,3]){await stehe('perk',k);await benutze()}
  const v4=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{ord:Z.ord(m),max:m.st.maxHp,hp:m.hp}});
  check(v4.ord.join()==='0,1,2,3'&&v4.max>=200,'Vier Getränke gekauft, Panzer-Pils zuerst (Reihenfolge wird gemerkt)',v4);
  // Fünftes: ersetzt das älteste (Panzer-Pils), kostet den normalen Preis
  await stehe('perk',4);await p.waitForTimeout(700);
  const sh=await p.evaluate(()=>__T.G().zhint||'');
  const pts0=(await stat()).pts;await benutze();
  const v5=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{ord:Z.ord(m),max:m.st.maxHp,hp:m.hp,pts:m.pts}});
  check(v5.ord.join()==='1,2,3,4'&&pts0-v5.pts===2000,'Das fünfte Getränk ersetzt das älteste und kostet den normalen Preis',{v5,bezahlt:pts0-v5.pts});
  check(v5.max<v4.max&&v5.hp<=v5.max,'Die +100 Leben von Panzer-Pils sind weg, die Lebenspunkte passen zum neuen Höchstwert',[v4.max,v5.max,v5.hp]);
  check(/ersetzt/.test(sh)&&sh.includes('Panzer-Pils'),'Der Hinweis sagt vorher, was ersetzt wird',sh);
  // Wegwerfen: zwei Tipps
  await stehe('perk',2);await p.waitForTimeout(500);
  await benutze();const w1=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{ord:Z.ord(m),bit:!!(Z.mask(m)&64)}});
  await p.waitForTimeout(600);const hw=await p.evaluate(()=>__T.G().zhint||'');
  check(w1.ord.join()==='1,2,3,4'&&w1.bit&&/Nochmal/.test(hw),'Erster Tipp am eigenen Getränk: nichts geht verloren, es wird nur vorgemerkt („Nochmal drücken“)',{w1,hw});
  await benutze();const w2=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{ord:Z.ord(m),bit:!!(Z.mask(m)&64)}});
  check(w2.ord.join()==='1,3,4'&&!w2.bit,'Zweiter Tipp: Getränk ist weg',w2);
  // Vorgemerkt verfällt
  await stehe('perk',3);await benutze();
  await p.evaluate(()=>{const m=__T.me();m.zdel.t=__T.G().time-1});await benutze();
  const w3=await p.evaluate(()=>{const m=__T.me(),Z=__T.ZV();return{ord:Z.ord(m),bit:!!(Z.mask(m)&64)}});
  check(w3.ord.join()==='1,3,4'&&w3.bit,'Nach Ablauf der Vormerkung wird nichts weggeworfen, es wird neu vorgemerkt',w3);
  // Englisch
  await p.evaluate(()=>{__T.opt.lang='en'});await p.waitForTimeout(600);
  const en=await p.evaluate(()=>__T.G().zhint||'');
  await p.evaluate(()=>{__T.opt.lang='de'});
  check(/Press again/.test(en),'Englisch: „Press again …“',en);
  check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close();L.done()
})().catch(e=>{check(false,'Test abgebrochen',String(e&&e.message||e).slice(0,160));L.done()});
