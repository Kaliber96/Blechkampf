// Feinschliff zu 0.30: Ruckeln im Raketenkrieg, Tasten in Hinweisen, Kreiselklingen, Schrott für zerstörte Bauwerke, Umweg-Server für Online.
// Mit 0.29 schlagen 19 der 28 Prüfungen fehl. Es bestehen dort nur die Gegenproben, die Zeilen „… startet“ und „keine Fehler“.
const L=require('./lib'),{check,done}=L;const crypto=require('crypto');
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
// Nur in der Test-Kopie: Zugriff auf Simulation, Kugeln, Menütext, Sprache, Tastenbelegung und die Effekte des Raketenkriegs
const ACC='MAPS,sim:dt=>sim(dt),mkB:(p,a,x,y)=>mkBullet(p,a,x,y),pause:v=>togglePause(v),sync:()=>syncMenu(),lang:l=>setLang(l),kbBuild:()=>kbBuild(),PAD,'+
  'tip:()=>rkWsTip().txt,R3:()=>({RK3,rk3Shock,rk3Beam,rk3ArcMesh,rk3FireDisc,rk3Mark,rkPS,rk3DropM,rk3Liv,rk3Geo,pooled,scene,THREE}),warm:()=>vorwaermen(scene),progs:()=>renderer.info.programs.length,wallAt:(x,y,r,h)=>wallAt(x,y,r,h),dim:()=>({W,H}),'+
  'hb:(b,a,p,r)=>rkHurtB(b,a,p,r),PEERCFG:()=>PEERCFG,nt:()=>netTest(),relayAuf:()=>(typeof relayAuf==="function"?relayAuf():null),';
const pat=s=>s.replace('window.__T={','window.__T={'+ACC);
const open=async(o)=>{const t=await L.open(Object.assign({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)},patch:pat},o||{}));await L.toMenu(t);return t};
const zz=ms=>new Promise(r=>setTimeout(r,ms)),fehler=[];
(async()=>{
  console.log('\n1 · Raketenkrieg: Effekte sind ab dem Start vorbereitet');
  // Bis 0.29 bekam jeder Effekt sein Grafik-Programm erst beim ersten Einsatz, mitten im Match (Bild steht kurz, auf schwachen Handys deutlich).
  // Gemessen mit 0.29 in einem lebhaften Match (6 Basen, 9.999 Schrott, Basen mit 25 % Leben): 4 Programme erst im Spiel übersetzt, mit 0.30 keins.
  // Der Test erzeugt jeden Effekt einmal und lässt danach alles übersetzen: Es darf kein neues Programm dazukommen.
  let t=await open();
  // Tastenbelegung für Abschnitt 3: Benutzen auf F, Basis-Menü auf N
  await t.p.evaluate(()=>{const o=__T.opt;o.kb={KeyE:'KeyF',KeyB:'KeyN'};__T.kbBuild()});
  check(await L.start(t,'rak'),'Raketenkrieg startet');
  for(let i=0;i<40&&!await t.p.evaluate(()=>__T.R3().RK3.on);i++)await zz(250);await zz(1500);
  {const r=await t.p.evaluate(()=>{const R=__T.R3(),K=R.RK3,o={};__T.warm();const n0=__T.progs();let n=n0;
     const neu=(name,f)=>{f();__T.warm();const m=__T.progs();o[name]=m-n;n=m};
     neu('Druckwelle',()=>R.rk3Shock(0,1,0,1,1));neu('Lichtsäule',()=>R.rk3Beam(0,0));neu('Zielmarke',()=>{if(!K.rings.length)K.rings.push(R.rk3Mark())});
     neu('Brandfeld',()=>R.pooled(K.fg,0,R.rk3FireDisc));neu('Blitz',()=>R.pooled(K.arcL,0,R.rk3ArcMesh));neu('Rauch und Funken',()=>R.rkPS());
     // Versorgungsabwurf und Raketen-Lackierung: ihre Materialien einmal kurz in die Szene
     neu('Versorgungsabwurf und Rakete',()=>{const g=new R.THREE.Group(),L0=R.rk3Liv(0,1);for(const m of[...Object.values(R.rk3DropM()),L0.b,L0.f])g.add(new R.THREE.Mesh(R.rk3Geo().box,m));R.scene.add(g);__T.warm();R.scene.remove(g)});
     return{vorher:n0,neu:o,summe:n-n0}});
   check(r.vorher>20,'Gegenprobe: Die Szene ist aufgebaut und übersetzt',{programme:r.vorher});
   check(r.summe===0,'Kein Effekt braucht mitten im Match ein neues Grafik-Programm',r.neu)}

  console.log('\n2 · Tasten in Hinweisen: eingestellte Taste statt immer E');
  // Bis 0.29 nannten die Hinweise immer E (Benutzen) und B (Basis-Menü), auch wenn man die Taste unter „Steuerung“ geändert hatte, und mit Controller
  // nannte der Raketenkrieg-Tipp E statt X. Auf Englisch stand mit Controller bei der Wunderkiste „at the box with X aufnehmen“.
  {const r=await t.p.evaluate(async()=>{const P=__T.PAD,o={};o.tipp=__T.tip();const a=P.act;P.act=true;o.tippPad=__T.tip();__T.opt.lang='en';o.tippPadEn=__T.tip();P.act=a;o.tippEn=__T.tip();__T.opt.lang='de';
     // Hinweis am Waffenständer (im Bild gezeichnet): alle Texte mitschreiben, die im nächsten Bild gezeichnet werden
     const G=__T.G(),me=__T.me(),q=(G.map.rkWs||[])[0];if(!q)return Object.assign(o,{fehlt:'kein Waffenständer'});me.x=q.x+30;me.y=q.y;me.vx=me.vy=0;me.cash=9999;
     const C=CanvasRenderingContext2D.prototype,f=C.fillText,z=[];C.fillText=function(s,...x){if(/\]$/.test(String(s)))z.push(String(s));return f.call(this,s,...x)};
     await new Promise(r=>setTimeout(r,600));C.fillText=f;o.staender=[...new Set(z)];return o});
   check(/mit F bessere Waffen/.test(r.tipp)&&/with F$/.test(r.tippEn),'Raketenkrieg-Tipp nennt die eingestellte Taste (F), auch auf Englisch',[r.tipp,r.tippEn]);
   check(/mit X bessere Waffen/.test(r.tippPad)&&/with X$/.test(r.tippPadEn),'Mit Controller nennt er den Knopf X',[r.tippPad,r.tippPadEn]);
   check(!r.fehlt&&r.staender.length>0&&r.staender.every(s=>/\[F\]$/.test(s)),'Hinweis am Waffenständer: [F]',r.fehlt||r.staender)}
  // Hilfetext im Menü
  fehler.push(...t.errs);await t.close();
  t=await open();
  {const r=await t.p.evaluate(async()=>{const o=__T.opt;o.kb={KeyE:'KeyF',KeyB:'KeyN'};__T.kbBuild();o.gm='rak';o.mode='solo';__T.sync();const de=document.querySelector('#ctlHint').textContent;
     __T.lang('en');await new Promise(r=>setTimeout(r,300));const en=document.querySelector('#ctlHint').textContent;__T.lang('de');return{de,en}});
   check(/\(Taste N oder Raketen-Knopf\)/.test(r.de)&&/\(hingehen, F drücken\)/.test(r.de),'Hilfetext im Menü nennt die eingestellten Tasten (N und F)',r.de.slice(0,400));
   check(/\(N key or rocket button\)/.test(r.en)&&/\(walk up, press F\)/.test(r.en)&&!/drücken|Taste/.test(r.en),'Auf Englisch ebenso, ohne deutsche Reste',r.en.slice(0,400))}
  // Zombies: Meldung der Wunderkiste, wenn die Waffe bereitliegt
  await t.p.evaluate(()=>{const o=__T.opt;o.kb={KeyE:'KeyF'};__T.kbBuild()});
  check(await L.start(t,'zm'),'Zombies startet');
  {const r=await t.p.evaluate(async()=>{const G=__T.G(),me=__T.me(),P=__T.PAD,o={};
     const kiste=async()=>{const bx=G.zm.box;bx.oi=me.i;bx.t=.05;bx.sw=1;bx.wi=2;bx.ot=0;await new Promise(r=>setTimeout(r,700));return document.querySelector('#toast').textContent};
     o.de=await kiste();const a=P.act;P.act=true;o.pad=await kiste();__T.lang('en');o.padEn=await kiste();P.act=a;o.en=await kiste();__T.lang('de');return o});
   check(/an der Kiste mit F aufnehmen$/.test(r.de),'Wunderkiste: „an der Kiste mit F aufnehmen“',r.de);
   check(/an der Kiste mit X aufnehmen$/.test(r.pad),'Gegenprobe: Mit Controller nennt die Meldung den Knopf X (war auf Deutsch schon richtig)',r.pad);
   check(/pick it up at the crate with X$/.test(r.padEn)&&/pick it up at the crate with F$/.test(r.en),'Auf Englisch vollständig, mit Controller und Tastatur',[r.padEn,r.en])}
  fehler.push(...t.errs);await t.close();

  console.log('\n3 · Kreiselklingen fangen nur Kugeln von Gegnern ab');
  // Bis 0.29 fingen die Klingen jede fremde Kugel ab, auch die von Mitspielern im eigenen Team und bei Zombies. Der Test legt eine Kugel genau
  // auf die Klinge und rechnet einen winzigen Schritt (das Spiel ist dabei angehalten).
  t=await open();await t.p.evaluate(()=>{__T.opt.bots=3});
  check(await L.start(t,'tdm'),'Team-Deathmatch startet');
  {const r=await t.p.evaluate(()=>{__T.pause(true);const G=__T.G(),me=__T.me();G.admFreeze=true;
     const team=G.players.find(p=>p!==me&&p.team===me.team),feind=G.players.find(p=>p!==me&&p.team!==me.team);if(!team||!feind)return{fehlt:'Team unvollständig'};
     me.alive=true;me.st=Object.assign({},me.st,{orbit:1});me.orbA=0;me.orbHit={};
     for(const q of G.players)if(q!==me){q.x=me.x+900;q.y=me.y+900}
     const probe=von=>{G.bullets=[];const bx=me.x+me.st.radius+30,by=me.y,b=__T.mkB(von,0,bx,by);b.vx=b.vy=b.vh=0;b.h=40;G.bullets.push(b);me.orbA=0;__T.sim(1e-4);return!!b.dead};
     // freie Stelle: weder an mir noch an der Klinge eine Wand (sonst endet die Kugel dort aus einem anderen Grund)
     const D=__T.dim();let ok=false;for(let i=0;i<4000&&!ok;i++){const x=200+Math.random()*(D.W-400),y=200+Math.random()*(D.H-400);
       ok=![0,20,40,60,80].some(d=>[5,40,80].some(h=>__T.wallAt(x+d,y,30,h)));if(ok){me.x=x;me.y=y;me.z=0;me.fz=0}}if(!ok)return{fehlt:'keine freie Stelle'};for(const q of G.players)if(q!==me){q.x=me.x+900;q.y=me.y+900}
     return{team:probe(team),feind:probe(feind)}});
   check(!r.fehlt&&r.team===false,'Kugel eines Mitspielers fliegt durch die eigene Klinge',r);
   check(!r.fehlt&&r.feind===true,'Gegenprobe: Kugel eines Gegners wird abgefangen',r)}
  fehler.push(...t.errs);await t.close();

  console.log('\n4 · Raketenkrieg: mehr Schrott für zerstörte gegnerische Bauwerke');
  // Wunsch von Kaliber96: etwas mehr Schrott für abgeschossene Geschütze und andere Bauwerke, damit Matches schneller enden.
  // Bis 0.29 gab es 100 (mit Waffe oder Granate) und 40 (mit einer Rakete). Der Test lässt einen Bot jedes Bauwerk bauen und zerstört es im Namen des Spielers.
  t=await open();check(await L.start(t,'rak'),'Raketenkrieg startet');await zz(1500);
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),R=G.rk,foe=R.sides.find(s=>s.i!==me.rkS&&!s.out),bot=G.players.find(p=>p.rkS===foe.i),o={};
     for(const q of foe.slots)if(q.b)__T.hb(q.b,1e6,null,0);
     const bau=(p,s,ty)=>{p.cash=9999;const vor=new Set(s.slots.map(q=>q.b).filter(Boolean));__T.rk.Buy(p,ty);const q=s.slots.find(q=>q.b&&!vor.has(q.b));return q?q.b:null};
     const mess=(ty,rk)=>{const b=bau(bot,foe,ty);if(!b)return null;me.cash=0;__T.hb(b,1e6,me,rk);return me.cash};
     o.waffe=[0,1,2,3].map(ty=>mess(ty,0));o.rakete=[0,1,2,3].map(ty=>mess(ty,1));
     const ich=R.sides[me.rkS];for(const q of ich.slots)if(q.b)__T.hb(q.b,1e6,null,0);const b=bau(me,ich,0);me.cash=0;if(b)__T.hb(b,1e6,me,0);o.eigenes=b?me.cash:null;return o});
   check(r.waffe.every(v=>v===150),'Mit Waffe oder Granate zerstört: 150 Schrott je Bauwerk (bis 0.29: 100)',r.waffe);
   check(r.rakete.every(v=>v===60),'Mit einer Rakete zerstört: 60 Schrott (bis 0.29: 40)',r.rakete);
   check(r.eigenes===0,'Gegenprobe: Für ein eigenes Bauwerk gibt es nichts',r.eigenes)}
  fehler.push(...t.errs);await t.close();

  console.log('\n5 · Online: Umweg-Server für Netze ohne direkte Verbindung');
  // Bis 0.29 stand in der Liste ein Umweg-Server, dessen fester Zugang (Name und Kennwort für alle) abgeschaltet wurde. Im Verbindungstest stand
  // deshalb „nicht verfügbar“, ohne Hinweis auf die Ursache. Seit 0.30 berechnet das Spiel einen zeitlich begrenzten Zugang, und der Test nennt
  // die Antworten der Server. Der Zugang lässt sich nur auf einer gesicherten Seite berechnen – wie die echte Website eine ist.
  // Grenze: Ob die Umweg-Server im Internet wirklich antworten, prüft dieser Test NICHT. Dafür braucht es ein Gerät im offenen Netz.
  t=await open({https:true});await zz(400);
  {const ice=await t.p.evaluate(()=>JSON.parse(JSON.stringify(__T.PEERCFG().config.iceServers))),adr=s=>[].concat(s.urls).join(' '),st=ice.find(s=>/staticauth\.openrelay/.test(adr(s)));
   check(!ice.some(s=>s.username==='openrelayproject'),'Der abgeschaltete feste Zugang steht nicht mehr in der Liste',ice.map(adr));
   const soll=st&&crypto.createHmac('sha1','openrelayprojectsecret').update(st.username).digest('base64'),rest=st?(parseInt(st.username)-Date.now()/1000)/3600:0;
   check(!!st&&st.credential===soll,'Der zeitlich begrenzte Zugang ist richtig berechnet (Vergleich mit Node)');
   check(rest>40&&rest<50,'Er gilt rund 48 Stunden',rest.toFixed(1)+' h');
   const n=await t.p.evaluate(async()=>{await __T.relayAuf();await __T.relayAuf();return __T.PEERCFG().config.iceServers.length});
   check(!!st&&n===ice.length,'Erneuern ersetzt den Eintrag, statt ihn zu verdoppeln',[ice.length,n]);
   await t.p.evaluate(()=>document.querySelector('#mpOnline').click());await zz(400);
   const r=await t.p.evaluate(async()=>{const w=ms=>new Promise(r=>setTimeout(r,ms)),e=document.querySelector('#netDg');await __T.nt();const de=e.innerText;__T.lang('en');await w(300);await __T.nt();await w(300);const en=e.innerText;__T.lang('de');return{de,en,o:__T.netLast()}});
   check(!!r.o&&r.o.tn>=2&&Array.isArray(r.o.terr),'Verbindungstest zählt die Umweg-Adressen und merkt sich ihre Antworten',r.o&&{adressen:r.o.tn,antworten:r.o.terr});
   if(r.o&&r.o.turn)console.log('    (Ein Umweg-Server antwortet von diesem Rechner aus: Die Zeile für die Fehlersuche entfällt, 2 Prüfungen übersprungen)');
   else{check(/Für die Fehlersuche: \d+ Umweg-Adressen geprüft/.test(r.de),'Antwortet kein Umweg-Server, zeigt der Test eine Zeile für die Fehlersuche',r.de.trim().split('\n').pop());
     check(/For troubleshooting: \d+ relay addresses checked/.test(r.en)&&!/Fehlersuche|geprüft/.test(r.en),'Auf Englisch ebenso, ohne deutsche Reste',r.en.trim().split('\n').pop())}
   if(r.o&&r.o.srv)check(/reachable in \d\.\d s/.test(r.en),'Englisch: Die Zeit steht mit Punkt statt Komma da',(/reachable in [^\n]*/.exec(r.en)||[''])[0])}
  fehler.push(...t.errs);check(fehler.length===0,'keine Fehler',fehler.slice(0,2));await t.close();done()})();
