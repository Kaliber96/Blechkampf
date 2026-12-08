// Raketenkrieg (Einzelspiel mit Bots): Aufstellungen, Schrott, Basis-Menü, Bauen, Raketen, Abwehr, Schild, EMP, Reparatur,
// Kampf zu Fuß gegen Kern und Türme, Endspurt, Sieg und Niederlage, Aufräumen beim Verlassen, Handy-Ansicht und Englisch.
// Seit 0.22 dazu: Ausbaustufen, Tarnkappe, Robo-Kapsel mit Kampfrobotern, Versorgungsabwurf.
// Seit 0.22.1: Explosions-Ton (Klänge je Art, Vorberechnung, Abklingen, ferne Explosionen dumpfer, passende Explosion je Rakete, kein Granaten-Knall dazu).
// Seit 0.23: Waffenständer – alle starten mit dem Blaster, bessere Waffen kauft man an leuchtenden Ständern (Aufstellung, Kaufen, Taste E, Hinweis, Tod, Bots, 3D, Englisch, Handy).
// Seit 0.24: Einzelspiel mit eigener Aufstellung – Bots je Seite, Spielzeit, Start-Schrott und Basis-Leben frei wählbar (Abschnitt 10).
// Seit 0.25: Rakete Inferno (Brandfeld), Rakete Magnet (klaut Schrott), Funkturm in der Kartenmitte, Match-Bilanz am Endbildschirm (Abschnitt 11).
// Seit 0.26: Rückmeldung an den Schützen – „Hammer trifft: 640 Schaden“ bzw. „Hammer abgefangen!“ mit Ton, Schwarm in einer Zeile (Abschnitt 12).
// Seit 0.26 auch: Balance (Inferno und Magnet halten 3 Abwehr-Treffer aus, Magnet klaut 50 %) in Abschnitt 11; Kampfroboter hängen nicht mehr vor dem Kern fest (Abschnitt 3b).
// Seit 0.35: Heilen am eigenen Kern gegen Schrott – Taste E, Hinweis, Pause, zu wenig Schrott, nicht beim Gegner, Tipp, Bots, Englisch, Handy-Knopf HEILEN (Abschnitt 13).
//   Mit 0.34 schlagen in Abschnitt 13 zehn der zwölf Prüfungen fehl (alle außer dem Start und der Gegenprobe am Kern des Gegners) – dort gab es kein Heilen.
// Seit 0.35 auch: Bots kaufen zuerst Turm, Abwehr und Presse, sparen nicht zu lange auf eine Rakete und kaufen Waffen am Ständer nur vom übrigen Schrott (Abschnitt 14).
//   Mit 0.34 schlagen in Abschnitt 14 die Prüfungen zu Reihenfolge, anfliegender Rakete, zu langem Sparen und Waffenständer fehl.
// Prüft die Spiel-Logik (Software-Rendering, wenige FPS) – Spielgefühl und Balance kann dieser Test nicht beurteilen.
const L=require('./lib.js');const{check,done}=L;
// Schritte direkt in der Spiel-Logik vorspulen (schneller als in Echtzeit); f: Prüfung nach jedem Schritt, true = anhalten
const run=(p,sek,f)=>p.evaluate(([n,fs])=>{__T.rk.run(n,1/60,fs?eval(fs):null);return __T.G().state},[Math.round(sek*60),f||null]);
const start=async(t,a)=>{const{p}=t;
  await p.evaluate(a=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="rak"]').click();
    // Seit 0.24 hat das Einzelspiel eigene Knöpfe: a = 1 (1 gegen 1), 2 und 3 (Team gegen Team: du + 1 bzw. 2 Bots gegen 2 bzw. 3 Bots), 4 (alle gegen alle mit 3 Gegnern)
    const k=(q,v)=>document.querySelector(`#menu [data-k="${q}"] [data-v="${v}"]`).click();k('rks',a===1?1:a===4?4:2);if(a===2||a===3){k('rkm',a-1);k('rke',a)}if(a===4)k('rkn',3);document.querySelector('#go').click()},a);
  for(let i=0;i<60;i++){if(await p.evaluate(()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play'&&!!__T.G().rk))return true;await p.waitForTimeout(300)}return false};  // erst nach der Blende (sonst gälte noch das alte Match)
// Endbildschirm abwarten: Fällt eine Basis, kommt er erst nach der Siegesszene (gut 5 Sekunden)
const endTitel=async p=>{for(let i=0;i<70;i++){const x=await p.evaluate(()=>document.querySelector('#end').classList.contains('on')?document.querySelector('#endT').textContent:'');if(x)return x;await p.waitForTimeout(200)}return''};
// Gegner stillstellen (stehen, kaufen nichts), alle Gebäude abräumen, Startgeld setzen; seit 0.22 auch: Kampfroboter weg, Ausbaustufen auf 1, kein Versorgungsabwurf
const ruhe=p=>p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();for(const q of G.players)if(q!==me&&q.bot){q.dummy=1;q.bot.rkShop=1e9}
  for(const s of R.sides)for(const z of s.slots)if(z.b)__T.rk.HurtB(z.b,1e6,null);R.R=[];R.S=[];R.D=[];R.fs=[];R.A=null;R.aN=1e9;for(const s of R.sides)s.lv=[1,1,1,1];for(const q of G.players)q.cash=0;
  for(const q of G.players){q.hp=q.st.maxHp}});
// Texte, die das Spiel in den nächsten 0,7 s auf den Bildschirm schreibt (der Kauf-Hinweis wird jedes Bild neu gezeichnet), auf Deutsch, vor der Übersetzung
const texte=async pg=>{await pg.evaluate(()=>{const P=CanvasRenderingContext2D.prototype;window.__ft={o:P.fillText,l:new Set()};P.fillText=function(x,...a){__ft.l.add(String(x));return __ft.o.call(this,x,...a)}});
  await pg.waitForTimeout(700);return pg.evaluate(()=>{CanvasRenderingContext2D.prototype.fillText=__ft.o;return[...__ft.l].filter(x=>/kaufen|Schrott –|Hast du|Buy /.test(x))})};
// Spieler neben einen Waffenständer der Art k stellen (k: 0 Pump, 1 MP5, 2 AK-47, 3 M4A1, 4 Scharfschützengewehr, 5 LMG)
const anStand=(pg,k,cash)=>pg.evaluate(([k,cash])=>{const G=__T.G(),me=__T.me(),q=G.map.rkWs.find(z=>z.k===k);__T.rk.Menu(false);me.x=q.x-30;me.y=q.y;me.vx=me.vy=0;me.z=0;if(cash!=null)me.cash=cash;return q.i},[k,cash]);

(async()=>{
  // rkx: Zugriff auf die Raketen-Explosionen (seit 0.22.1) – Klänge, Vorberechnung, Töne, Granaten-Explosion
  const t=await L.open({vp:{width:960,height:540},patch:s=>s.replace('window.__T={pub:','window.__T={rkx:{get B(){return RKXB},P:RKXP,K:RKXK,Buf:(k,v)=>rkXBuf(k,v),'+
    'Prep:()=>{for(const k in RKXB)delete RKXB[k];clearTimeout(rkXJ);rkXJ=null;rkXPrep()},SND,AU:()=>AU,setNow:v=>{NOW=v},explode:(x,y,r,d,q)=>explode(x,y,r,d,q)},pub:')});
  const{p}=t;await L.toMenu(t);

  console.log('\n1 · Start in allen Aufstellungen');
  for(const[a,n,ns,hp,teams,name]of[[1,2,2,4000,false,'1 gegen 1'],[2,4,2,5000,true,'2 gegen 2'],[4,4,4,4000,false,'Alle gegen alle']]){
    const ok=await start(t,a);
    const st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();return{map:G.map.n,n:G.players.length,ns:R.sides.length,a:R.a,hp:R.sides.map(s=>s.hp),mhp:R.sides[0].mhp,teams:!!G.teams,
      sides:G.players.map(q=>q.rkS),cash:G.players.map(q=>q.cash|0),zeit:Math.round(G.rtime),k3:__T.rk.K3(),btn:getComputedStyle(document.querySelector('#rkB')).display!=='none',
      home:G.players.map(q=>{const s=R.sides[q.rkS];return Math.round(Math.hypot(q.x-s.x,q.y-s.y))}),pills:document.querySelectorAll('#hud .rkp:not(.rkt)').length,tw:!!document.querySelector('#hud .rkt'),aN:R.aN,A:!!R.A}});
    check(ok&&st.map==='Raketenfeld'&&st.n===n&&st.ns===ns&&st.a===a,`${name}: startet auf dem Raketenfeld mit ${n} Spielern und ${ns} Basen`,{karte:st.map,spieler:st.n,basen:st.ns});
    check(st.hp.every(h=>h===hp)&&st.mhp===hp&&st.teams===teams,`${name}: jede Basis hat ${hp} Leben${teams?', zwei Teams':''}`,{leben:st.hp,teams:st.teams});
    const proSeite=st.sides.reduce((m,s)=>(m[s]=(m[s]||0)+1,m),{});
    check(Object.keys(proSeite).length===ns&&Object.values(proSeite).every(v=>v===n/ns),`${name}: Spieler gleichmäßig auf die Basen verteilt`,proSeite);
    check(st.cash[0]>=300&&st.cash[0]<=320&&st.zeit>=715&&st.zeit<=720,`${name}: Startgeld (300 Schrott) und 12 Minuten Spielzeit`,{schrott:st.cash,zeit:st.zeit});
    check(st.home.every(d=>d<400),`${name}: alle starten an der eigenen Basis`,st.home);
    check(st.k3.on&&st.k3.cores===ns&&st.btn&&st.pills===ns&&st.tw,`${name}: Kerne in 3D, Basis-Knopf, Anzeige der Basen und des Funkturms da`,{k3:st.k3,knopf:st.btn,anzeige:st.pills,funkturm:st.tw});
    check(st.aN>=95&&st.aN<=115&&!st.A,`${name}: erster Versorgungsabwurf nach 95–115 s geplant`,{geplant:st.aN});
  }
  // Seit 0.19 ist das Raketenfeld viel größer: Maße, jede freie Stelle erreichbar (Raster, nach dem die Bots laufen), Schrott-Stellen frei, Schatten über der ganzen Karte
  {const k=await p.evaluate(()=>{const G=__T.G(),m=G.map,s=G.rk.sides[0],{GW,GH,CS,block}=__T.grid(),cell=(x,y)=>Math.min(GH-1,Math.floor(y/CS))*GW+Math.min(GW-1,Math.floor(x/CS));
     const c0=cell(s.sp[0][0],s.sp[0][1]),seen=new Uint8Array(GW*GH),q=[c0];seen[c0]=1;
     for(let h=0;h<q.length;h++){const c=q[h],ci=c%GW,cj=(c/GW)|0;for(const[di,dj]of[[1,0],[-1,0],[0,1],[0,-1]]){const ni=ci+di,nj=cj+dj;if(ni<0||nj<0||ni>=GW||nj>=GH)continue;const n=nj*GW+ni;if(!seen[n]&&!block[n]){seen[n]=1;q.push(n)}}}
     let frei=0,weg=0;for(let i=0;i<GW*GH;i++)if(!block[i]){frei++;if(!seen[i])weg++}
     return{W:Math.round(m.sz[0]*1.25),H:Math.round(m.sz[1]*1.25),waende:m.w.length,huetten:(m.huts||[]).length,tuerme:m.w.filter(w=>w[4]==='T').length,frei,weg,
       schrott:m.rkScrap.length,schrottGesperrt:m.rkScrap.filter(([x,y])=>block[cell(x,y)]||!seen[cell(x,y)]).length,schatten:__T.sunOut()}});
   check(k.W===7000&&k.H===4375&&k.waende>150&&k.huetten===4&&k.tuerme===4,'Raketenfeld: viel größer (7000 × 4375) mit Dorf, vier Türmen und vier Hütten',k);
   check(k.weg===0&&k.schrott>=40&&k.schrottGesperrt===0,'Raketenfeld: jede freie Stelle ist von der Basis aus erreichbar, alle Schrott-Stellen liegen frei',k);
   check(k.schatten===0,'Raketenfeld: die Schatten der Sonne reichen über die ganze Karte',k)}

  // Die Leben-Einstellung anderer Spielarten (hier 200 %) gilt im Raketenkrieg nicht – für niemanden (früher bekam nur der eigene Spieler sie)
  await p.evaluate(()=>{__T.opt.hp=200});await start(t,1);
  const hpSt=await p.evaluate(()=>{const G=__T.G();return{mul:G.hpMul,leben:G.players.map(q=>q.st.maxHp)}});await p.evaluate(()=>{__T.opt.hp=100});
  check(hpSt.mul===1&&hpSt.leben.every(v=>v===hpSt.leben[0]),'Leben-Einstellung aus anderen Spielarten gilt nicht: alle haben gleich viel Leben',hpSt);

  console.log('\n2 · Schrott, Basis-Menü und Bauen (1 gegen 1)');
  await start(t,1);await ruhe(p);
  let st=await p.evaluate(()=>{const me=__T.me();me.cash=100;return me.cash});
  await run(p,10);
  st=await p.evaluate(()=>__T.me().cash);
  check(st>=148&&st<=152,'Schrott kommt von selbst: +5 pro Sekunde',{nach10s:st});
  await p.keyboard.press('KeyB');await p.waitForTimeout(300);
  st=await p.evaluate(()=>({on:__T.rk.MenuOn(),items:document.querySelectorAll('#rkMenu .rki').length}));
  check(st.on&&st.items===14,'Taste B öffnet das Basis-Menü mit 5 Bauteilen und 9 Raketen',st);
  await p.keyboard.press('Digit1');await p.waitForTimeout(250);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];return{cash:me.cash,b:s.slots.map(z=>z.b?z.b.ty:-1),wand:s.slots.filter(z=>z.b).every(z=>G.map.solid.includes(z.b.w)),msg:G.rkMsg&&G.rkMsg.txt}});
  check(st.b.filter(x=>x===0).length===0&&/fehlen/.test(st.msg||''),'Zu wenig Schrott: nichts gebaut, Hinweis „… fehlen“',st);
  await p.evaluate(()=>{__T.me().cash=2000});await p.keyboard.press('Digit1');await p.waitForTimeout(250);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];return{cash:me.cash,b:s.slots.map(z=>z.b?z.b.ty:-1),wand:s.slots.filter(z=>z.b).every(z=>G.map.solid.includes(z.b.w)),k3:__T.rk.K3().bld}});
  check(st.cash>=1750&&st.cash<=1758&&st.b.filter(x=>x===0).length===1&&st.wand&&st.k3===1,'Taste 1 baut einen Geschützturm (250 Schrott, steht als Hindernis und in 3D)',st);
  for(const k of['Digit1','Digit1'])await p.keyboard.press(k);await p.waitForTimeout(200);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];return{n:s.slots.filter(z=>z.b&&z.b.ty===0).length,cash:me.cash}});
  check(st.n===3,'Taste 1 baut bis zu 3 Geschütztürme',st);
  // Seit 0.22: Sind alle 3 Türme da, baut Taste 1 sie aus (Stufe 2 für 400 Schrott)
  await p.keyboard.press('Digit1');await p.waitForTimeout(200);
  st=await p.evaluate(c=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];return{n:s.slots.filter(z=>z.b&&z.b.ty===0).length,lv:__T.rk.Lv(s,0),kosten:c-me.cash,msg:G.rkMsg&&G.rkMsg.txt,karte:document.querySelector('#rkMenu .rki[data-k="0"]').classList.contains('up')}},st.cash);
  check(st.n===3&&st.lv===2&&st.kosten>=392&&st.kosten<=400&&/Stufe 2/.test(st.msg||'')&&st.karte,'Höchstens 3 Geschütztürme – danach baut Taste 1 sie aus (Stufe 2, 400 Schrott)',st);
  await p.evaluate(()=>{__T.me().cash=2000});
  for(const k of['Digit2','Digit3','Digit4'])await p.keyboard.press(k);await p.waitForTimeout(200);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];return{b:s.slots.map(z=>z.b?z.b.ty:-1),why:__T.rk.Why(me,1),k3:__T.rk.K3().bld}});
  check(st.b.every(x=>x>=0)&&st.why==='platz'&&st.k3===6,'Abwehr, Schild und Schrottpresse gebaut – alle 6 Bauplätze belegt',st);
  await p.keyboard.press('Escape');await p.waitForTimeout(300);
  st=await p.evaluate(()=>({on:__T.rk.MenuOn(),ov:[...document.querySelectorAll('.ov.on')].map(e=>e.id).join(),state:__T.G().state}));
  check(!st.on&&st.state==='play','Esc schließt das Basis-Menü, das Spiel läuft weiter (keine Pause)',st);
  await p.keyboard.press('Escape');await p.waitForTimeout(300);const c0=await p.evaluate(()=>__T.me().cash);
  await p.keyboard.press('KeyB');await p.waitForTimeout(200);await p.keyboard.press('Digit6');await p.waitForTimeout(200);
  st=await p.evaluate(c0=>({pause:document.querySelector('#pause').classList.contains('on'),menu:__T.rk.MenuOn(),c0,cash:__T.me().cash,raketen:__T.G().rk.R.length}),c0);
  check(st.pause&&!st.menu&&st.raketen===0&&st.cash===st.c0,'In der Pause öffnet B nichts, die Zahlen kaufen nichts',st);
  await p.keyboard.press('Escape');await p.waitForTimeout(300);
  const vorher=await p.evaluate(()=>__T.me().cash);await run(p,10);
  st=await p.evaluate(()=>__T.me().cash);
  check(st-vorher>=78&&st-vorher<=86,'Mit Schrottpresse: +8 pro Sekunde',{plus10s:st-vorher});

  console.log('\n3 · Raketen, Abwehr, Schild, EMP, Reparatur');
  await ruhe(p);
  const R0=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();me.cash=150;const foe=R.sides.find(s=>s.i!==me.rkS);return{foe:foe.i,hp:foe.hp}});
  await p.keyboard.press('KeyB');await p.waitForTimeout(200);await p.keyboard.press('Digit6');await p.waitForTimeout(200);await p.keyboard.press('KeyB');
  st=await p.evaluate(()=>{const R=__T.G().rk;return{n:R.R.length,ty:R.R[0]&&R.R[0].ty,to:R.R[0]&&R.R[0].to,cash:__T.me().cash,k3:__T.rk.K3().rk}});
  check(st.n===1&&st.ty===0&&st.to===R0.foe&&st.cash<=8,'Taste 6 startet einen Spatz auf die gegnerische Basis (150 Schrott)',st);
  await run(p,8,"()=>!__T.G().rk.R.length");
  st=await p.evaluate(f=>{const R=__T.G().rk;return{hp:R.sides[f].hp,R:R.R.length}},R0.foe);
  check(st.R===0&&R0.hp-st.hp>=200&&R0.hp-st.hp<=260,'Einschlag: der gegnerische Kern verliert Leben',{vorher:R0.hp,nachher:st.hp});
  // Abwehr: Mit sicherem Treffer (Zufall festgelegt) holen zwei Abwehrtürme jede Rakete herunter
  st=await p.evaluate(f=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS===f);foe.cash=1000;__T.rk.Buy(foe,1);__T.rk.Buy(foe,1);const hp=R.sides[f].hp;
    const o=Math.random;Math.random=()=>.1;try{me.cash=600;for(let k=0;k<4;k++){__T.rk.Buy(me,5);__T.rk.run(60,1/60)}__T.rk.run(9*60,1/60)}finally{Math.random=o}
    return{hp0:hp,hp:R.sides[f].hp,R:R.R.length,flak:R.sides[f].slots.filter(z=>z.b&&z.b.ty===1).length}},R0.foe);
  check(st.flak===2&&st.R===0&&st.hp===st.hp0,'Zwei Raketenabwehr-Türme schießen anfliegende Raketen ab (kein Schaden am Kern)',st);
  // Spieler können Raketen im Tiefflug abschießen
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);foe.cash=150;__T.rk.Buy(foe,5,me.rkS);const r=R.R.find(q=>q.to===me.rkS);
    // sobald die Rakete tief genug ist, fliegt ihr eine Kugel des Spielers in den Weg
    __T.rk.run(700,1/60,()=>{const P=__T.rk.Pos(r,r.t);if(!r.dead&&r.t>r.T*.8&&P.h<900)G.bullets.push({x:P.x,y:P.y,sx:P.x,sy:P.y,h:P.h,vh:0,vx:1,vy:0,r:6,dmg:10,pc:0,o:me,ci:me.i,l:.5,bn:0,gh:0,ex:0,hm:0,sp:0,hit:new Set()});return r.dead});
    return{weg:!!r.dead,abgeschossen:r.hp<=0,hp:R.sides[me.rkS].hp,mhp:R.sides[me.rkS].mhp}});
  check(st.weg&&st.abgeschossen&&st.hp===st.mhp,'Eine Kugel holt eine tief fliegende Rakete herunter',st);
  // Schild: schluckt Schaden, bis er leer ist; EMP schaltet Schild und Abwehr ab
  st=await p.evaluate(f=>{const G=__T.G(),R=G.rk,s=R.sides[f],foe=G.players.find(q=>q.rkS===f);foe.cash=450;__T.rk.Buy(foe,2);__T.rk.run(30*60,1/60);
    const sh=s.sh,hp=s.hp;__T.rk.HurtCore(s,300,__T.me());return{sh0:Math.round(sh),sh:Math.round(s.sh),hp0:Math.round(hp),hp:Math.round(s.hp)}},R0.foe);
  check(st.sh0===600&&st.sh===300&&st.hp===st.hp0,'Schildgenerator: 600 Schild, der zuerst den Schaden schluckt',st);
  st=await p.evaluate(f=>{const G=__T.G(),R=G.rk,s=R.sides[f],foe=G.players.find(q=>q.rkS===f),gen=s.slots.find(z=>z.b&&z.b.ty===2).b;__T.rk.HurtB(gen,1e6,null);__T.rk.run(2,1/60);const a=Math.round(s.sh);
    foe.cash=450;__T.rk.Buy(foe,2);__T.rk.run(2,1/60);return{nachZerstoerung:a,nachNeubau:Math.round(s.sh)}},R0.foe);
  check(st.nachZerstoerung===0&&st.nachNeubau<=5,'Schildgenerator zerstört: Schild ist weg, ein neuer lädt von vorn',st);
  st=await p.evaluate(f=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[f];me.cash=350;const o=Math.random;Math.random=()=>.9;try{__T.rk.Buy(me,8,f);__T.rk.run(7*60,1/60)}finally{Math.random=o}
    const a={emp:Math.round(s.emp),sh:s.sh};me.cash=150;__T.rk.Buy(me,5,f);let f2=0;const hp=s.hp;__T.rk.run(7*60,1/60,()=>{f2+=R.fs.length});return{...a,flakWaehrendEmp:f2,hp0:Math.round(hp),hp:Math.round(s.hp)}},R0.foe);
  check(st.emp>=9&&st.sh===0,'EMP trifft: Schild weg, Basis 12 s lahmgelegt',st);
  check(st.flakWaehrendEmp===0&&st.hp<st.hp0,'Während des EMP schießt die Abwehr nicht – die nächste Rakete trifft',st);
  st=await p.evaluate(()=>{const R=__T.G().rk,me=__T.me(),s=R.sides[me.rkS];s.hp=1000;me.cash=700;__T.rk.BuyLocal(4);const a=s.hp;__T.rk.BuyLocal(4);return{hp:a,hp2:s.hp,cash:me.cash,warte:Math.round(s.rep),msg:__T.G().rkMsg&&__T.G().rkMsg.txt}});
  check(st.hp===1500&&st.hp2===1500&&st.cash===350&&st.warte===30&&/Reparatur wieder/.test(st.msg||''),'Reparatur: +500 Leben, danach 30 s warten',st);

  console.log('\n3b · Neu in 0.22: Ausbaustufen, Tarnkappe, Kampfroboter, Versorgungsabwurf');
  await ruhe(p);
  // Ausbaustufen: gelten für alle Bauwerke einer Art (auch später gebaute), bringen mehr Leben, höchstens Stufe 3; ohne Bauwerk kein Ausbau
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS];me.cash=5000;const keins=__T.rk.Why(me,22);__T.rk.Buy(me,0);const b=s.slots.find(z=>z.b&&z.b.ty===0).b,hp=[b.mhp];
    __T.rk.Buy(me,20);hp.push(b.mhp);const lv2=__T.rk.Lv(s,0);__T.rk.Buy(me,20);hp.push(b.mhp);const lv3=__T.rk.Lv(s,0),kosten=5000-me.cash,voll=__T.rk.Why(me,20);
    __T.rk.Buy(me,0);return{keins,hp,lv:[lv2,lv3],kosten,voll,neu:s.slots.filter(z=>z.b&&z.b.ty===0).map(z=>z.b.mhp),V:__T.rk.Snap().V.slice(me.rkS*4,me.rkS*4+4)}});
  check(st.keins==='keins'&&st.lv[0]===2&&st.lv[1]===3&&st.kosten===1350,'Geschützturm ausbauen: Stufe 2 und 3 (400 + 700 Schrott); ohne Schildgenerator kein Schild-Ausbau',st);
  check(st.hp.join()==='300,400,500'&&st.neu.length===2&&st.neu.every(h=>h===500)&&st.voll==='voll','Jede Stufe bringt mehr Leben, auch später gebaute Türme haben sie; höchstens Stufe 3',st);
  check(st.V.join()==='3,1,1,1','Die Stufen stehen im Stand für die Gäste',st.V);
  await p.waitForTimeout(400);st=await p.evaluate(()=>__T.rk.K3().lv);
  check(st.length===2&&st.every(v=>v===3),'Türme zeigen ihre Stufe auch im 3D-Modell',st);
  // Stufe 3 („Doppelrohr“) schießt weiter: Gegner 740 Einheiten vor dem Turm (freie Sicht) wird beschossen, auf Stufe 1 nicht
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS),b=s.slots.find(z=>z.b&&z.b.ty===0).b;
    const frei=(x,y)=>!G.map.solid.some(w=>w!==b.w&&x>w[0]-30&&x<w[0]+w[2]+30&&y>w[1]-30&&y<w[1]+w[3]+30);let a=null;
    for(let k=0;k<48&&a==null;k++){const q=k/48*Math.PI*2;let ok=true;for(let i=1;i<=30;i++){const f=40+i/30*740;if(!frei(b.x+Math.cos(q)*f,b.y+Math.sin(q)*f)){ok=false;break}}if(ok)a=q}
    if(a==null)return{a:null};foe.x=b.x+Math.cos(a)*740;foe.y=b.y+Math.sin(a)*740;foe.alive=true;foe.spP=0;foe.hp=foe.st.maxHp=1e5;__T.rk.run(3,1/60);const t3=b.tgt===foe.i;
    s.lv[0]=1;__T.rk.run(3,1/60);const t1=b.tgt===foe.i;s.lv[0]=3;foe.x=R.sides[foe.rkS].x;foe.y=R.sides[foe.rkS].y;return{a:+a.toFixed(2),t3,t1}});
  check(st.t3&&!st.t1,'Stufe 3: Der Turm schießt weiter (740 Einheiten), auf Stufe 1 nicht',st);
  // Tarnkappe: kein Alarm beim Start; die Abwehr sieht sie erst ab 80 % der Strecke (mit Radar, Abwehr Stufe 3, ab 62 %)
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS);me.cash=600;__T.rk.Buy(me,1);__T.rk.Buy(me,1);G.rkAl=null;
    foe.cash=500;__T.rk.Buy(foe,10,me.rkS);const r=R.R.find(q=>q.ty===5);if(!r)return{r:false};const al=G.rkAl&&G.rkAl.txt,hid=[.5,.79,.81].map(q=>__T.rk.Hid(r,q));let q0=0;
    __T.rk.run(10*60,1/60,()=>{if(R.fs.length&&!q0)q0=+__T.rk.Pos(r,r.t).q.toFixed(2);return r.dead});
    me.cash=1200;__T.rk.Buy(me,21);__T.rk.Buy(me,21);foe.cash=500;__T.rk.Buy(foe,10,me.rkS);const r2=R.R.find(q=>q.ty===5&&!q.dead),radar=[.6,.7].map(q=>__T.rk.Hid(r2,q));
    return{r:true,al,hid,q0,radar,lv:__T.rk.Lv(s,1)}});
  check(st.r&&!st.al,'Tarnkappe gestartet: kein Alarm beim Gegner',st);
  check(st.hid&&st.hid.join()==='true,true,false'&&st.q0>=.8,'Tarnkappe: Die Abwehr sieht sie erst ab 80 % der Strecke und schießt erst dann',st);
  check(st.radar&&st.radar.join()==='true,false'&&st.lv===3,'Abwehr Stufe 3 (Radar): sieht Tarnkappen schon ab 62 %',st);
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);G.rkAl=null;foe.cash=500;__T.rk.Buy(foe,10,me.rkS);const r=R.R.find(q=>q.ty===5);
    __T.rk.run(10*60,1/60,()=>__T.rk.Pos(r,r.t).q>.84||r.dead);return{q:+__T.rk.Pos(r,r.t).q.toFixed(2),al:G.rkAl&&G.rkAl.txt}});
  await p.waitForTimeout(500);const spaet=await p.evaluate(()=>__T.G().rkAl&&__T.G().rkAl.txt);
  check(!st.al&&spaet==='TARNKAPPE ENTDECKT!','Alarm erst beim Entdecken: „Tarnkappe entdeckt!“',{vorher:st.al,danach:spaet,q:st.q});
  // Robo-Kapsel: landet in der Basis, 3 Kampfroboter steigen aus (Alarm), beschießen Bauwerke, stehen im Stand für die Gäste; nach 30 s ist der Akku leer
  await ruhe(p);
  // Kern vorher heilen: Seit 0.26 schießen festhängende Roboter auf den Kern, und nach den Raketen-Prüfungen oben hat er oft nur noch wenige hundert Leben (fiele er, wäre das Match vorbei)
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS);me.x=(R.sides[0].x+R.sides[1].x)/2;me.y=(R.sides[0].y+R.sides[1].y)/2;me.hp=me.st.maxHp=1e5;s.hp=s.mhp;
    me.cash=250;__T.rk.Buy(me,3);const pr=s.slots.find(z=>z.b&&z.b.ty===3).b,hp0=Math.round(pr.hp);G.rkAl=null;foe.cash=550;__T.rk.Buy(foe,11,me.rkS);const r=R.R.find(q=>q.ty===6);
    __T.rk.run(10*60,1/60,()=>r.dead);const D=(R.D||[]).filter(d=>!d.dead),ab=D.map(d=>Math.round(Math.hypot(d.x-s.x,d.y-s.y))),al=G.rkAl&&G.rkAl.txt,k0=Math.round(s.hp);
    __T.rk.run(12*60,1/60);const hp1=Math.round(pr.hp),n12=(R.D||[]).filter(d=>!d.dead).length,snap=__T.rk.Snap().D.length;
    const k1=Math.round(s.hp);__T.rk.run(20*60,1/60);return{n:D.length,ab,al,presse:[hp0,hp1],kern:[k0,k1],n12,snap,rest:(R.D||[]).filter(d=>!d.dead).length}});
  check(st.n===3&&st.ab.every(d=>d>=150&&d<=500),'Robo-Kapsel landet in der Basis: 3 Kampfroboter steigen aus',st);
  check(st.al==='KAMPFROBOTER IN DEINER BASIS!','Alarm „Kampfroboter in deiner Basis!“',st.al);
  // Seit 0.26 dürfen es auch Treffer am Kern sein: Kommen die Roboter nicht ans Bauwerk heran (Landung vor dem Kern, Presse dahinter), schießen sie nach 2 s auf den Kern
  check((st.presse[1]<st.presse[0]||st.kern[1]<st.kern[0])&&st.n12>0&&st.snap===8*st.n12,'Kampfroboter beschießen Bauwerke (kommen sie nicht hin, den Kern); sie stehen im Stand für die Gäste',st);
  check(st.rest===0,'Nach 30 s ist der Akku leer: alle Kampfroboter weg',st);
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);me.cash=2000;__T.rk.Buy(me,0);__T.rk.Buy(me,20);__T.rk.Buy(me,20);
    foe.cash=550;__T.rk.Buy(foe,11,me.rkS);const r=R.R.find(q=>q.ty===6);__T.rk.run(10*60,1/60,()=>r.dead);const n0=(R.D||[]).filter(d=>!d.dead).length;
    __T.rk.run(15*60,1/60);return{n0,n:(R.D||[]).filter(d=>!d.dead).length}});
  check(st.n0===3&&st.n<3,'Ein Geschützturm schießt Kampfroboter ab',st);
  // Seit 0.26: Kampfroboter hängen nicht mehr fest. Drei Roboter stehen vor dem Kern, das einzige Bauwerk (Presse) steht dahinter.
  // Bis 0.25 liefen sie gegen den Kern und schossen bis zum Ende ihres Akkus kein einziges Mal (in Bot-Messungen etwa jeder fünfte Einsatz).
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS);me.x=(R.sides[0].x+R.sides[1].x)/2;me.y=(R.sides[0].y+R.sides[1].y)/2;me.hp=me.st.maxHp=1e5;
    s.hp=s.mhp;me.cash=250;__T.rk.Buy(me,3);const pr=s.slots.find(z=>z.b&&z.b.ty===3).b,dx=s.x-pr.x,dy=s.y-pr.y,l=Math.hypot(dx,dy),ux=dx/l,uy=dy/l;R.D=[];R.did=R.did||1;
    for(const k of[-1,0,1])R.D.push({id:R.did++,s:foe.rkS,to:me.rkS,own:foe.i,x:s.x+ux*170-uy*k*45,y:s.y+uy*170+ux*k*45,a:Math.atan2(-uy,-ux),hp:200,mhp:200,cd:.2,t:1,vx:0,vy:0,fT:-9,mv:0,sg:1,sk:0});
    const h0=pr.hp,k0=s.hp;let t1=null,t=0;__T.rk.run(8*60,1/60,()=>{t+=1/60;if(t1==null&&(pr.hp<h0||s.hp<k0))t1=+t.toFixed(1);return false});const out={erster:t1,presse:Math.round(h0-pr.hp),kern:Math.round(k0-s.hp)};R.D=[];return out});
  check(st.erster!=null&&st.erster<6&&st.kern+st.presse>0,'Kampfroboter vor dem Kern, Bauwerk dahinter: Sie schießen nach kurzer Zeit (auf den Kern), statt festzuhängen',st);
  // Versorgungsabwurf: Landeplatz im Mittelfeld, frei nach oben, begehbar, gerecht für beide Basen, nicht immer derselbe
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,m=G.map,{GW,GH,CS,block}=__T.grid(),W=m.sz[0]*1.25,H=m.sz[1]*1.25,o={n:0,frei:0,geh:0,lo:1e9,diff:0,schnitt:0,mitte:0,orte:new Set()};
    for(let i=0;i<200;i++){const c=__T.rk.DropSpot();if(!c)continue;o.n++;const[x,y]=c;if(!m.parts.some(q=>{const w=q.r;return q.h0<1500&&x>w[0]-70&&x<w[0]+w[2]+70&&y>w[1]-70&&y<w[1]+w[3]+70}))o.frei++;
      if(!block[Math.min(GH-1,Math.floor(y/CS))*GW+Math.min(GW-1,Math.floor(x/CS))])o.geh++;const ds=R.sides.map(s=>Math.hypot(s.x-x,s.y-y)),d=Math.max(...ds)-Math.min(...ds);
      o.lo=Math.min(o.lo,Math.round(Math.min(...ds)));o.diff=Math.max(o.diff,Math.round(d));o.schnitt+=d/200;o.mitte=Math.max(o.mitte,Math.round(Math.hypot(x-W/2,y-H/2)));o.orte.add(Math.round(x/200)+','+Math.round(y/200))}
    o.orte=o.orte.size;o.schnitt=Math.round(o.schnitt);return o});
  check(st.n===200&&st.frei===200&&st.geh===200,'Versorgungsabwurf: Landeplätze frei nach oben (keine Dächer) und begehbar',st);
  // Gerecht: im Schnitt höchstens 2,5 m Unterschied zu den beiden Basen, auch der ungünstigste von 200 Abwürfen höchstens 8 m.
  // (Der Landeplatz hat absichtlich etwas Zufall. Gemessen in je 40 Durchgängen mit 0.22.1 und 0.23: im Schnitt knapp 1,9 m,
  // der ungünstigste je Durchgang zwischen etwa 4,9 und 6,7 m. Die frühere Grenze von 6,5 m schlug deshalb etwa jedes 20. Mal fehl, ohne dass etwas kaputt war.)
  check(st.mitte<=1500&&st.lo>=1300&&st.schnitt<=250&&st.diff<=800&&st.orte>=6,'Versorgungsabwurf: Landeplätze im Mittelfeld, für beide Basen etwa gleich weit, wechselnd',st);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();R.aN=R.t;G.annc=null;__T.rk.run(1,1/60);const A=R.A;if(!A)return{ok:false};me.x=A.x+600;me.y=A.y;
    return{ok:true,id:A.id,v:A.v,T:A.T,annc:G.annc&&G.annc.txt,snap:__T.rk.Snap().A}});
  check(st.ok&&st.v===400&&st.T===8&&st.annc==='VERSORGUNGSABWURF!','Versorgungsabwurf erscheint mit Ansage (400 Schrott, 8 s am Fallschirm)',st);
  check(Array.isArray(st.snap)&&st.snap.length===5&&st.snap[0]===st.id,'Der Abwurf steht im Stand für die Gäste',st.snap);
  await p.waitForTimeout(400);st=await p.evaluate(()=>__T.rk.K3().dr);
  check(st&&st.y>0&&st.ln&&st.ch>.5,'3D: Kiste sinkt am offenen Fallschirm',st);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),A=R.A;__T.rk.run(9*60,1/60,()=>A.ld);const land=+A.t.toFixed(2),c0=me.cash;me.x=A.x+30;me.y=A.y;me.z=0;me.alive=true;__T.rk.run(1,1/60);
    return{land,weg:!R.A,plus:me.cash-c0,msg:G.rkMsg&&G.rkMsg.txt,next:+(R.aN-R.t).toFixed(1)}});
  check(st.land>=8&&st.land<8.1&&st.weg&&st.plus>=400&&st.plus<=402&&st.msg==='Versorgungsabwurf geschnappt!','Landet nach 8 s; wer zuerst dort ist, bekommt 400 Schrott',st);
  check(st.next>=79&&st.next<=110,'Nächster Abwurf 80–110 s später',st.next);
  await p.waitForTimeout(400);st=await p.evaluate(()=>__T.rk.K3().dr);check(st===null,'3D: Kiste nach dem Einsammeln weg',st);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],{GW,GH,CS,block}=__T.grid();me.x=s.x;me.y=s.y;R.aN=R.t;__T.rk.run(1,1/60);let n=0;__T.rk.run(60*60,1/60,()=>{n++;return !R.A});const weg=+(n/60).toFixed(1);
    const rt=G.rtime;G.rtime=100;R.aN=R.t;__T.rk.run(1,1/60);const v=R.A&&R.A.v;R.A=null;G.rtime=rt;
    const bot=G.players.find(q=>q!==me&&q.bot);R.aN=R.t;__T.rk.run(1,1/60);const A=R.A;let px=null,py=null;
    for(let k=0;k<64&&px==null;k++){const a=k/64*Math.PI*2,x=A.x+Math.cos(a)*1300,y=A.y+Math.sin(a)*1300;if(!block[Math.min(GH-1,Math.max(0,Math.floor(y/CS)))*GW+Math.min(GW-1,Math.max(0,Math.floor(x/CS)))]){px=x;py=y}}
    bot.dummy=0;bot.bot.rkRole='atk';bot.bot.rkT=G.time+1e6;bot.x=px;bot.y=py;bot.alive=true;bot.hp=bot.st.maxHp;const c0=bot.cash;let m=0;
    __T.rk.run(40*60,1/60,()=>{m++;bot.bot.rkT=G.time+1e6;return !R.A});const res={weg,v,bot:!R.A,plus:bot.cash-c0,s:+(m/60).toFixed(1)};bot.dummy=1;R.A=null;R.aN=1e9;return res});
  check(st.weg>=47.9&&st.weg<=48.2,'Nicht abgeholt: nach 8 + 40 s verschwindet die Kiste',st);
  check(st.v===600,'Im Endspurt bringt der Abwurf 600 Schrott',st);
  check(st.bot&&st.plus>=400,'Bots laufen zum Abwurf und schnappen ihn',st);

  console.log('\n3c · Neu in 0.22.1: Explosions-Ton');
  // Raketen-Explosionen sind fertig berechnete Klänge: 6 Arten (S klein, M mittel, L groß, X riesig, C Kern, A Abschuss in der Luft), zusammen 9 Varianten.
  // Gemessen wird nur – ob es nach einer richtig fetten Explosion klingt, kann kein Test hören.
  await ruhe(p);
  // Reihenfolge: zuerst die Klänge, die früh im Match vorkommen. Fehlt eine Variante noch, springt eine fertige derselben Art ein; gibt es keine, wird sofort gerechnet.
  st=await p.evaluate(()=>{const X=__T.rkx;if(!X.AU().ctx)return{ton:false};X.Prep();const B=X.B,r={ton:true,n:Object.keys(B).length,sofort:Object.keys(B).filter(k=>B[k].ok).length,reihe:Object.keys(B).join(' ')};
    const m0=X.Buf('M',0);r.ersatz=!!m0&&B.M0.ok&&X.Buf('M',1)===m0&&!B.M1.ok;return r});
  {const t0=Date.now();let n=-1;while(st.ton&&Date.now()-t0<60000){n=await p.evaluate(()=>{const B=__T.rkx.B;return Object.keys(B).filter(k=>B[k].ok).length});if(n===9)break;await p.waitForTimeout(250)}
    st.fertig=n;st.sekunden=+((Date.now()-t0)/1000).toFixed(1)}
  check(st.ton&&st.n===9&&st.sofort===0&&st.fertig===9,'Beim Start werden 9 Explosions-Klänge nach und nach im Hintergrund berechnet',st);
  check(st.reihe==='M0 S0 A0 L0 M1 S1 A1 X0 C0'&&st.ersatz,'Die früh gebrauchten Klänge zuerst; fehlt eine Variante noch, spielt eine fertige derselben Art',{reihe:st.reihe,ersatz:st.ersatz});
  // Jeder Klang: gültige Zahlen, Spitze höchstens 1, kräftiger Anfang, Abklingen, Anteil 150–1500 Hz (den spielen auch Handy- und Laptop-Lautsprecher)
  st=await p.evaluate(()=>{const X=__T.rkx,o={};
    for(const k in X.P)for(let v=0;v<X.P[k].nv;v++){const b=X.Buf(k,v),sr=b.sampleRate,n=b.length,ch=[b.getChannelData(0),b.getChannelData(1)];
      const rms=(a,e)=>{let s=0,c=0;for(const d of ch)for(let i=Math.floor(a*sr);i<Math.min(n,Math.floor(e*sr));i++){s+=d[i]*d[i];c++}return Math.sqrt(s/Math.max(1,c))};
      let ok=true,pk=0,eT=0,eB=0;const kh=1/(1+2*Math.PI*150/sr),al=1/(1+sr/(2*Math.PI*1500));
      for(const d of ch){let h1=0,h2=0,x1=0,y1=0,l1=0,l2=0;for(let i=0;i<n;i++){const x=d[i];if(!Number.isFinite(x)){ok=false;continue}pk=Math.max(pk,Math.abs(x));eT+=x*x;
        const a=kh*(h1+x-x1);x1=x;const c=kh*(h2+a-y1);y1=a;h1=a;h2=c;l1+=al*(c-l1);l2+=al*(l1-l2);eB+=l2*l2}}
      const a=rms(0,.4);o[k+v]={s:+(n/sr).toFixed(2),ok,pk:+pk.toFixed(3),anfang:+a.toFixed(3),nach1s:+(rms(1,1.4)/a).toFixed(3),ende:+(rms(n/sr*.95,n/sr)/a).toFixed(4),mitte:+(eB/Math.max(1e-9,eT)).toFixed(3)}}
    return o});
  {const W=Object.entries(st),len=k=>st[k+'0']&&st[k+'0'].s,kurz=f=>W.map(([k,w])=>k+':'+f(w)).join(' ');
    check(W.length===9&&W.every(([,w])=>w.ok&&w.pk<=1&&w.anfang>=.15),'Alle 9 Klänge: gültig, nichts übersteuert, kräftiger Anfang',kurz(w=>w.pk+'/'+w.anfang));
    check(len('A')<len('S')&&len('S')<len('M')&&len('M')<len('L')&&len('L')<len('X')&&len('X')<len('C'),'Je größer die Explosion, desto länger der Klang (Abschuss in der Luft am kürzesten, Kern am längsten)',kurz(w=>w.s+'s'));
    check(W.every(([,w])=>w.nach1s<.7&&w.ende<.02),'Die Klänge klingen ab: nach 1 s leiser als am Anfang, am Ende fast still',kurz(w=>w.nach1s+'/'+w.ende));
    check(W.every(([,w])=>w.mitte>=.15),'Genug Klang zwischen 150 und 1500 Hz, nicht nur tiefes Grollen',kurz(w=>w.mitte))}
  // Ferne Explosionen: ohne Lautsprecher gerechnet (dieselbe Explosion aus 200 und aus 3500 Einheiten Entfernung)
  st=await p.evaluate(async()=>{const X=__T.rkx;if(!window.OfflineAudioContext)return null;const sr=44100,r={};
    for(const[n,d]of[['nah',200],['fern',3500]]){const off=new OfflineAudioContext(1,sr*2,sr),g=off.createGain();g.connect(off.destination);X.setNow(.02);X.SND.rkboom(g,{kind:'M',d,v:0});
      const x=(await off.startRendering()).getChannelData(0),k=1/(1+2*Math.PI*2000/sr);let e=0,h=0,h1=0,h2=0,x1=0,y1=0;
      for(let i=0;i<x.length;i++){e+=x[i]*x[i];const a=k*(h1+x[i]-x1);x1=x[i];const c=k*(h2+a-y1);y1=a;h1=a;h2=c;h+=c*c}r[n]={hoehen:+(h/Math.max(1e-9,e)).toFixed(4),pegel:+Math.sqrt(e/x.length).toFixed(3)}}
    return r});
  check(st&&st.nah.pegel>.01&&st.fern.pegel>.01&&st.fern.hoehen<st.nah.hoehen*.3,'Ferne Explosionen klingen dumpfer (deutlich weniger Höhen) als nahe',st);
  // Welche Explosion erklingt: je Rakete die passende, beim Abschuss in der Luft und bei zerstörten Bauwerken eigene – und kein Granaten-Knall mehr dazu
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),X=__T.rkx,S=X.SND,AU=X.AU();if(!AU.ctx||AU.ctx.state!=='running')return{aus:AU.ctx?AU.ctx.state:'kein Ton'};
    const foe=G.players.find(q=>q.rkS!==me.rkS),fs=R.sides[foe.rkS],ms=R.sides[me.rkS],log=[],alt={rkboom:S.rkboom,boom:S.boom},zuf=Math.random,r={};
    // Protokoll: Art der Explosion, „?“ = ohne passende Entfernung (die Basis des Gegners ist weit weg)
    S.rkboom=function(d,o){log.push(o.kind+(o.d>1500?'':'?'));return alt.rkboom.apply(this,arguments)};S.boom=function(){log.push('boom');return alt.boom.apply(this,arguments)};
    const los=k=>{log.length=0;fs.hp=fs.mhp;me.cash=5000;__T.rk.Buy(me,k);__T.rk.run(20*60,1/60,()=>!R.R.length);return log.join(' ')};
    try{me.x=ms.x;me.y=ms.y;r.spatz=los(5);r.hammer=los(6);r.schwarm=los(7);r.titan=los(9);r.tarnkappe=los(10);r.robo=los(11);R.D=[];
      // Abschuss: Der Gegner baut zwei Raketenabwehren, jeder Schuss trifft (Zufall festgelegt)
      foe.cash=600;__T.rk.Buy(foe,1);__T.rk.Buy(foe,1);Math.random=()=>.1;r.abschuss=los(5);Math.random=zuf;
      log.length=0;const b=fs.slots.find(z=>z.b);if(b)__T.rk.HurtB(b.b,1e6,null);r.bauwerk=log.join(' ');
      log.length=0;X.explode(me.x+300,me.y,100,0,null);r.granate=log.join(' ')}
    finally{S.rkboom=alt.rkboom;S.boom=alt.boom;Math.random=zuf}
    return r});
  check(st.spatz==='M'&&st.hammer==='L'&&st.schwarm==='S S S S S S'&&st.titan==='X'&&st.tarnkappe==='M'&&st.robo==='S',
    'Einschlag: je Rakete die passende Explosion (Schwarm 6× klein, Spatz und Tarnkappe mittel, Hammer groß, Titan riesig), ohne Granaten-Knall',st);
  check(st.abschuss==='A'&&st.bauwerk==='M','Abschuss in der Luft und zerstörtes Bauwerk: eigene Explosionen',{abschuss:st.abschuss,bauwerk:st.bauwerk});
  check(st.granate==='boom','Normale Granaten-Explosionen knallen wie bisher',st.granate);

  console.log('\n3d · Neu in 0.23: Waffenständer');
  // Im Arsenal die LMG (mit Aufsätzen) kaufen und auswählen: Im Raketenkrieg starten trotzdem alle mit dem Blaster ohne Aufsätze (im Deathmatch gilt sie weiter, siehe 7)
  const wpAlt=await p.evaluate(()=>{const P=__T.PROG,o=__T.opt,a={wpn:o.wpn,lmg:!!(P.wo&&P.wo.lmg),wat:o.wat&&o.wat.lmg};P.wo=P.wo||{};if(!a.lmg)P.wo.lmg={sight:[0,1],barrel:[0,1],mag:[0],grip:[0]};o.wpn='lmg';o.wat=o.wat||{};o.wat.lmg=[1,1,0,0];return a});
  await start(t,1);
  st=await p.evaluate(()=>{const G=__T.G();return{wp:G.players.map(q=>q.wp[0]),auf:G.players.map(q=>q.wp.slice(1,5).join('')),tipp:G.rkMsg&&G.rkMsg.txt}});
  check(st.wp.length===2&&st.wp.every(w=>w===0)&&st.auf.every(a=>a==='0000'),'Beide starten mit dem Blaster ohne Aufsätze, obwohl im Arsenal die LMG mit Aufsätzen ausgewählt ist',st);
  check(st.tipp==='Tipp: An den leuchtenden Waffenständern kaufst du mit E bessere Waffen','Zu Matchbeginn: Tipp zu den Waffenständern',st.tipp);
  // Aufstellung: 16 Ständer (Karte mit 6 Basen: 18), alle auf freien, von der Basis aus erreichbaren Feldern; jede Basis hat gleich weit zu jeder Waffenart
  st=await p.evaluate(()=>{const W=__T.rk.Ws,G=__T.G(),{GW,GH,CS,block}=__T.grid(),cell=(x,y)=>Math.min(GH-1,Math.floor(y/CS))*GW+Math.min(GW-1,Math.floor(x/CS));
    const s0=G.rk.sides[0],c0=cell(s0.sp[0][0],s0.sp[0][1]),seen=new Uint8Array(GW*GH),q=[c0];seen[c0]=1;
    for(let h=0;h<q.length;h++){const c=q[h],ci=c%GW,cj=(c/GW)|0;for(const[di,dj]of[[1,0],[-1,0],[0,1],[0,-1]]){const ni=ci+di,nj=cj+dj;if(ni<0||nj<0||ni>=GW||nj>=GH)continue;const n=nj*GW+ni;if(!seen[n]&&!block[n]){seen[n]=1;q.push(n)}}}
    const M=W.Maps(),m4=M.find(m=>!m.rk6),m6=M.find(m=>m.rk6),nah=(m,b)=>W.RKW.map((_,k)=>Math.round(Math.min(...m.ws.filter(z=>z.k===k).map(z=>Math.hypot(z.x-b[0],z.y-b[1])))));
    return{n:G.map.rkWs.length,n6:m6.ws.length,je:W.RKW.map((_,k)=>m4.ws.filter(z=>z.k===k).length).join(','),preise:W.Names().map((n,k)=>n+' '+W.RKW[k].p).join(', '),
      gesperrt:G.map.rkWs.filter(z=>block[cell(z.x,z.y)]||!seen[cell(z.x,z.y)]).length,nah4:m4.b.map(b=>nah(m4,b)),nah6:m6.b.map(b=>nah(m6,b)),
      abst:Math.round(Math.min(...m4.ws.flatMap((a,i)=>m4.ws.filter((_,j)=>j>i).map(c=>Math.hypot(a.x-c.x,a.y-c.y)))))}});
  check(st.n===16&&st.n6===18&&st.je==='4,2,4,2,2,2'&&st.gesperrt===0&&st.abst>400,'16 Waffenständer (Karte mit 6 Basen: 18), alle auf freien, erreichbaren Feldern, nicht zu dicht beieinander',{n:st.n,n6:st.n6,jeArt:st.je,gesperrt:st.gesperrt,abstand:st.abst});
  check(st.preise==='Pump-Schrotflinte 150, MP5 200, AK-47 300, M4A1 300, Scharfschützengewehr 400, LMG 450','Waffen und Preise in Schrott: Pump 150, MP5 200, AK-47 300, M4A1 300, Scharfschützengewehr 400, LMG 450',st.preise);
  {const gleich=(a,b)=>a.every((v,i)=>Math.abs(v-b[i])<=2);
   check(st.nah4.every(v=>gleich(v,st.nah4[0]))&&st.nah6.slice(0,4).every(v=>gleich(v,st.nah4[0]))&&gleich(st.nah6[4],st.nah6[5])&&st.nah4[0][0]<600&&st.nah6[4][0]<600,
     'Fair verteilt: Jede Eck-Basis hat gleich weit zu jeder Waffenart (die beiden mittleren Basen bei 6 Basen untereinander auch), jede Basis hat eine Pump in der Nähe',{ecke:st.nah4[0],mitte:st.nah6[4]})}
  // Kaufen am AK-47-Ständer: zu wenig Schrott → Meldung, was fehlt; genug → Waffe, Schrott weg, volles Magazin, Meldung; nochmal → „Hast du schon“
  await ruhe(p);await anStand(p,2);
  st=await p.evaluate(()=>{const G=__T.G(),W=__T.rk.Ws,me=__T.me(),q=W.Near(me),r={nah:!!q&&q.k===2};
    me.cash=100;r.why1=W.Why(me,q);G.rkMsg=null;W.Use(me);r.msg1=G.rkMsg&&G.rkMsg.txt;r.wp1=me.wp[0];r.cash1=me.cash;
    me.cash=500;me.ammo=1;r.why2=W.Why(me,q);W.Use(me);r.wp2=me.wp[0];r.cash2=me.cash;r.ammo=me.ammo;r.mag=me.st.mag;r.msg2=G.rkMsg&&G.rkMsg.txt;r.wm=me.st.wm;r.blitz=!!(G.rkWsT&&G.rkWsT[q.i]!=null);
    r.why3=W.Why(me,q);W.Use(me);r.msg3=G.rkMsg&&G.rkMsg.txt;r.cash3=me.cash;r.wp3=me.wp[0];return r});
  check(st.nah&&st.why1==='geld'&&st.wp1===0&&st.cash1===100&&st.msg1==='Zu wenig Schrott – noch 200 fehlen','Zu wenig Schrott: kein Kauf, Meldung „Zu wenig Schrott – noch 200 fehlen“',st);
  check(st.why2===''&&st.wp2===4&&st.wm==='ak'&&st.cash2===200&&st.ammo===st.mag&&st.msg2==='AK-47 gekauft!'&&st.blitz,'Mit 500 Schrott: AK-47 gekauft, 300 Schrott weg, volles Magazin, Meldung „AK-47 gekauft!“',st);
  check(st.why3==='hat'&&st.msg3==='Hast du schon: AK-47'&&st.cash3===200&&st.wp3===4,'Dieselbe Waffe nochmal: „Hast du schon: AK-47“, kein Schrott weg',st);
  // Taste E im Browser und der Hinweis unten in der Mitte
  await anStand(p,3,400);
  let tx=await texte(p);
  check(tx.includes('M4A1 kaufen · 300 Schrott  [E]'),'Am M4A1-Ständer steht unten „M4A1 kaufen · 300 Schrott [E]“',tx);
  await p.keyboard.press('KeyE');await p.waitForTimeout(400);
  st=await p.evaluate(()=>{const me=__T.me(),G=__T.G();return{wp:me.wp[0],cash:Math.round(me.cash),msg:G.rkMsg&&G.rkMsg.txt}});
  check(st.wp===5&&st.cash>=100&&st.cash<=115&&st.msg==='M4A1 gekauft!','Taste E kauft die M4A1 (statt der AK-47 – man trägt immer eine Waffe), 300 Schrott weg',st);
  tx=await texte(p);
  check(tx.includes('Hast du schon: M4A1')&&!tx.some(x=>/kaufen/.test(x)),'Danach steht dort „Hast du schon: M4A1“',tx);
  await anStand(p,5,100);tx=await texte(p);
  check(tx.some(x=>/^LMG · 450 Schrott – noch 3[45]\d fehlen$/.test(x))&&!tx.some(x=>/kaufen/.test(x)),'Zu wenig Schrott: Der Hinweis sagt gleich, wie viel fehlt („LMG · 450 Schrott – noch … fehlen“)',tx);
  // Die gekaufte Waffe hält bis zum nächsten Tod: danach wieder der Blaster, mit Hinweis
  st=await p.evaluate(()=>{const W=__T.rk.Ws,me=__T.me(),G=__T.G();W.Kill(me,null);const tot=!me.alive;W.Resp(me);return{tot,lebt:me.alive,wp:me.wp[0],ammo:me.ammo,mag:me.st.mag,msg:G.rkMsg&&G.rkMsg.txt}});
  check(st.tot&&st.lebt&&st.wp===0&&st.ammo===st.mag&&st.msg==='Wieder mit dem Blaster – neue Waffen gibt es an den Waffenständern','Nach dem Tod: wieder mit dem Blaster und Hinweis auf die Waffenständer',st);
  // Bot mit 1000 Schrott (nach den ersten 20 Sekunden) an seiner Basis: läuft zum nächsten Ständer (Pump, gut 5 m entfernt) und kauft eine bessere Waffe
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),bot=G.players.find(q=>q.bot&&q!==me),s=R.sides[bot.rkS];
    const q=G.map.rkWs.filter(z=>z.k===0).sort((a,b)=>Math.hypot(a.x-s.x,a.y-s.y)-Math.hypot(b.x-s.x,b.y-s.y))[0];R.t=Math.max(R.t,25);
    bot.dummy=0;bot.bot.diff='schwer';bot.bot.rkRole='def';bot.bot.rkShop=1e9;bot.bot.wsT=0;bot.alive=true;__T.setWp(bot,[0]);bot.hp=bot.st.maxHp;bot.x=s.sp[0][0];bot.y=s.sp[0][1];bot.vx=bot.vy=0;bot.z=0;bot.cash=1000;
    let n=0;__T.rk.run(40*60,1/60,()=>{n++;bot.hp=bot.st.maxHp;return bot.wp[0]!==0});const r={wp:bot.wp[0],cash:Math.round(bot.cash),s:+(n/60).toFixed(1),ws:G.map.rkWs.filter(z=>Math.hypot(z.x-bot.x,z.y-bot.y)<95).map(z=>z.k)};bot.dummy=1;return r});
  check(st.wp>0&&st.cash<=1000-150+200&&st.ws.length>0,'Bot mit 1000 Schrott läuft zu einem Waffenständer und kauft eine bessere Waffe',st);
  // 3D: 16 Ständer; die Waffe schwebt auf Augenhöhe und dreht sich; nahe Ständer zeigen Waffe und Schild, weit entfernte (über 30 m) nur Sockel und Lichtsäule
  await p.evaluate(()=>{const G=__T.G(),me=__T.me(),s=G.rk.sides[me.rkS];me.x=s.sp[0][0];me.y=s.sp[0][1];me.vx=me.vy=0;me.z=0;me.aim=0});await p.waitForTimeout(400);
  const w1=await p.evaluate(()=>__T.rk.Ws.K3());await p.waitForTimeout(800);const w2=await p.evaluate(()=>__T.rk.Ws.K3());
  check(w1&&w1.length===16&&w1.every(o=>o.teile>=2&&o.teile<=8),'3D: 16 Waffenständer, jede Waffe aus wenigen zusammengefassten Teilen',w1&&{n:w1.length,teile:w1.map(o=>o.teile)});
  check(w2&&w2.filter(o=>o.wg).length>=1&&w2.filter(o=>o.wg).every(o=>Math.abs(o.y-.56)<.06)&&w2.some((o,i)=>o.wg&&o.rot!==w1[i].rot),'3D: Die Waffen schweben auf Augenhöhe und drehen sich',w2&&w2.filter(o=>o.wg).map(o=>({y:o.y,dreh:o.rot})));
  check(w2&&w2.some(o=>!o.wg&&!o.lb)&&w2.some(o=>o.wg&&o.lb&&o.op>.9),'3D: Nahe Ständer mit Waffe und Schild, weit entfernte (über 30 m) nur mit Sockel und Lichtsäule',w2&&w2.map(o=>(o.wg?'W':'-')+(o.lb?'S':'-')).join(' '));
  await start(t,1);

  console.log('\n4 · Zu Fuß: Kern und Türme beschießen, Türme schießen zurück');
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=R.sides.find(s=>s.i!==me.rkS);const a=Math.atan2(G.map.sz[1]*.625-foe.y,G.map.sz[0]*.625-foe.x);
    me.x=foe.x+Math.cos(a)*300;me.y=foe.y+Math.sin(a)*300;me.aim=Math.atan2(foe.y-me.y,foe.x-me.x);me.pt=0;me.hp=me.st.maxHp=1e5;const hp=foe.hp;
    let n=0;__T.rk.run(240,1/60,()=>{if(++n%12===0){me.aim=Math.atan2(foe.y-me.y,foe.x-me.x);__T.shoot(me)}});return{hp0:hp,hp:Math.round(foe.hp)}});
  check(st.hp<st.hp0,'Schüsse auf den gegnerischen Kern machen Schaden',st);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS),s=R.sides[foe.rkS];foe.cash=250;__T.rk.Buy(foe,0);const b=s.slots.find(z=>z.b).b;
    me.x=b.x+Math.cos(s.f)*330;me.y=b.y+Math.sin(s.f)*330;me.st.maxHp=100;me.hp=100;me.spP=0;__T.rk.run(4*60,1/60);const hp=me.hp;
    me.hp=me.st.maxHp=1e5;me.aim=Math.atan2(b.y-me.y,b.x-me.x);const bh=b.hp;let n=0;__T.rk.run(360,1/60,()=>{if(++n%10===0){me.aim=Math.atan2(b.y-me.y,b.x-me.x);__T.shoot(me)}});
    return{spielerLeben:Math.round(hp),turmVorher:bh,turm:Math.round(b.hp)}});
  check(st.spielerLeben<100,'Geschützturm schießt auf Gegner in der Nähe',st);
  check(st.turm<st.turmVorher,'Schüsse auf einen Geschützturm machen ihm Schaden',st);
  // Schräg (45°) und mit 144 Bildern pro Sekunde: Die Schüsse dürfen nicht in der eigenen Turm-Wand stecken bleiben
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides.find(q=>q.i!==me.rkS),foe=G.players.find(q=>q.rkS===s.i);foe.cash=250;__T.rk.Buy(foe,0);const b=s.slots.find(z=>z.b&&z.b.ty===0).b;let res=null;
    for(const a of[1,3,5,7].map(k=>k*Math.PI/4)){me.x=b.x+Math.cos(a)*240;me.y=b.y+Math.sin(a)*240;me.vx=me.vy=0;me.st.maxHp=100;me.hp=100;me.spP=0;me.alive=true;b.a=a;b.cd=0;
      __T.rk.run(3,1/144);if(b.tgt!==me.i)continue;__T.rk.run(2*144,1/144);res={winkel:Math.round(a*180/Math.PI),leben:Math.round(me.hp)};break}
    me.hp=me.st.maxHp=1e5;return res||{winkel:null}});
  check(st.winkel!=null&&st.leben<100,'Geschützturm trifft auch schräg (45°) bei 144 Bildern pro Sekunde',st);

  console.log('\n5 · Endspurt, Zeit um, Sieg und Niederlage');
  await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),me=__T.me();G.rtime=245;const r0=__T.rk.Rush();me.cash=0;__T.rk.run(10*60,1/60);const c=me.cash|0;__T.rk.run(30,1/60);return{vorher:r0,jetzt:__T.rk.Rush(),cash:c,annc:G.annc&&G.annc.txt}});
  await p.waitForTimeout(400);const annc=await p.evaluate(()=>__T.G().annc&&__T.G().annc.txt);
  check(!st.vorher&&st.jetzt&&st.cash>=65&&st.cash<=80,'Endspurt in den letzten 4 Minuten: doppelter Schrott',st);
  check(/ENDSPURT/.test(annc||st.annc||''),'Ansage „Endspurt“ erscheint',annc||st.annc);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();const mine=R.sides[me.rkS],foe=R.sides.find(s=>s.i!==me.rkS);mine.hp=3000;foe.hp=1000;__T.rk.TimeUp();return{state:G.state,rw:G.rw&&G.rw.name,me:me.name}});
  const endTxt=await endTitel(p);
  check(st.rw===st.me&&/Zeit um/.test(endTxt),'Zeit um: die Basis mit mehr Leben (in Prozent) gewinnt',{sieger:st.rw,ende:endTxt.slice(0,120)});
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),mine=R.sides[me.rkS],h=mine.hp;__T.rk.HurtCore(mine,500,G.players.find(q=>q.rkS!==me.rkS));return{over:R.over,vorher:h,nachher:mine.hp}});
  check(st.over&&st.nachher===st.vorher,'Nach dem Matchende nimmt keine Basis mehr Schaden',st);
  for(const[a,name]of[[1,'1 gegen 1'],[2,'2 gegen 2']]){await start(t,a);await ruhe(p);
    // Ton der Zerstörung mitschreiben (seit 0.22.1: große Kern-Explosion, danach Folgeexplosionen)
    if(a===1)await p.evaluate(()=>{const S=__T.rkx.SND,f=S.rkboom,g=S.boom;window.__rkx={log:[],f,g};
      S.rkboom=function(d,o){__rkx.log.push(o.kind);return f.apply(this,arguments)};S.boom=function(){__rkx.log.push('boom');return g.apply(this,arguments)}});
    st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=R.sides.find(s=>s.i!==me.rkS);const fp=G.players.find(q=>q.rkS===foe.i);fp.cash=1000;__T.rk.Buy(fp,0);
      const w=foe.w,b=foe.slots.find(z=>z.b).b;__T.rk.HurtCore(foe,1e6,me);
      return{out:foe.out,wand:G.map.solid.includes(w)||G.map.solid.includes(b.w),geb:foe.slots.filter(z=>z.b).length,state:G.state,winTeam:G.winTeam,rw:G.rw&&G.rw.name,me:me.name,team:me.team,score:me.score}});
    const t0=Date.now();
    if(a===1){// Siegesszene: Zeitlupe, Kamera fliegt zur zerstörten Basis, Anzeigen weg, Endbildschirm noch nicht da
      await p.waitForTimeout(500);const f1=await p.evaluate(()=>__T.rk.Fin());
      await p.waitForTimeout(2000);const f2=await p.evaluate(()=>Object.assign(__T.rk.Fin(),{ende:document.querySelector('#end').classList.contains('on'),hud:getComputedStyle(document.querySelector('#hud')).opacity,knopf:getComputedStyle(document.querySelector('#rkB')).opacity}));
      const ab=Math.hypot(f2.cam[0]-f2.ziel[0],f2.cam[2]-f2.ziel[1]);
      check(f1.on&&f1.body&&f1.ts<.3,'Siegesszene startet: Zeitlupe und Kinobalken',f1);
      check(f2.on&&!f2.ende&&ab<11&&f2.cam[1]>2&&f2.hud==='0'&&f2.knopf==='0','Siegesszene: Kamera vor der zerstörten Basis, Anzeigen ausgeblendet, Endbildschirm noch nicht da',{...f2,abstand:+ab.toFixed(1)})}
    const tx=await endTitel(p),dauer=Date.now()-t0;
    if(a===1){const kl=await p.evaluate(()=>{const S=__T.rkx.SND,AU=__T.rkx.AU();S.rkboom=__rkx.f;S.boom=__rkx.g;return{ton:AU.ctx?AU.ctx.state:'kein Ton',log:__rkx.log.join(' ')}}),w=kl.log.split(' '),i=w.indexOf('C');
      check(i>=0&&w.length-i>=4&&!w.includes('boom'),'Basis zerstört: große Kern-Explosion, danach Folgeexplosionen (ohne Granaten-Knall)',kl)}
    if(a===1){const f3=await p.evaluate(()=>__T.rk.Fin());check(dauer>=4500&&dauer<9000&&!f3.body&&f3.ts===1,'Endbildschirm kommt nach der Siegesszene (gut 5 Sekunden), danach normale Geschwindigkeit',{ms:dauer,...f3})}
    check(st.out&&!st.wand&&st.geb===0,`${name}: zerstörter Kern – Basis raus, Gebäude und Hindernisse weg`,st);
    check(st.state==='over'&&(a===2?st.winTeam===st.team:st.rw===st.me)&&/Basis zerstört/.test(tx),`${name}: wer die letzte gegnerische Basis zerstört, gewinnt`,{winTeam:st.winTeam,sieger:st.rw,ende:tx.slice(0,100)});
  }
  await start(t,4);await ruhe(p);
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();const o=R.sides.filter(s=>s.i!==me.rkS);__T.rk.HurtCore(o[0],1e6,me);const a={state:G.state,out:R.sides.filter(s=>s.out).length};
    const dead=G.players.find(q=>q.rkS===o[0].i);__T.rk.run(8*60,1/60);a.tot=!dead.alive;
    __T.rk.HurtCore(R.sides[me.rkS],1e6,G.players.find(q=>q.rkS===o[1].i));a.state2=G.state;a.rw=G.rw&&G.rw.name;a.me=me.name;return a});
  check(st.state==='play'&&st.out===1&&st.tot,'Alle gegen alle: Eine Basis fällt, das Match geht weiter; deren Spieler kommt nicht wieder',st);
  check(st.state2==='over'&&st.rw&&st.rw!==st.me,'Alle gegen alle: Fällt die eigene Basis, ist das Match vorbei (Sieger: stärkste übrige Basis)',st);

  console.log('\n6 · Bots spielen selbst');
  await start(t,2);
  // Bauwerke: höchste Zahl während des Matches (fällt eine Basis vor Ablauf der 200 Sekunden, sind ihre Bauwerke am Ende weg – das kam auch mit 0.17.0 vor)
  st=await p.evaluate(()=>{const G=__T.G(),R=G.rk;let l=0,turm=null;const seen=new Set(),mg=R.sides.map(()=>0);__T.rk.run(200*60,1/60,()=>{for(const r of R.R)if(!seen.has(r.id)){seen.add(r.id);l++}R.sides.forEach((s,i)=>{mg[i]=Math.max(mg[i],s.slots.filter(z=>z.b).length)});if(turm==null&&R.tw&&R.tw.o>=0)turm={t:Math.round(R.t),seite:R.tw.o};return G.state!=='play'});
    return{turm,state:G.state,t:Math.round(R.t),geb:mg,gebEnde:R.sides.map(s=>s.slots.filter(z=>z.b).length),raketen:l,cash:G.players.map(q=>q.cash|0),hp:R.sides.map(s=>Math.round(s.hp)),kills:G.players.reduce((a,q)=>a+(q.kills|0),0)}});
  check(st.geb[1]>=2&&st.geb[0]>=1&&st.raketen>=4,'2 gegen 2, 200 Sekunden: Bots bauen ihre Basen aus und starten Raketen',st);
  check(st.hp.some(h=>h<5000),'… und richten Schaden an gegnerischen Basen an',st.hp);
  check(!!st.turm,'… und nehmen den Funkturm in der Kartenmitte ein (seit 0.25)',st.turm);

  console.log('\n6b · 3D-Darstellung (hohe Grafikstufe): Raketenmodelle, Silo, Zielmarke, Rauch, Trefferzone, Wracks, EMP-Blitze');
  const g=await L.open({vp:{width:960,height:540},txs:2});await L.toMenu(g);await start(g,1);await ruhe(g.p);
  await g.p.evaluate(()=>{const me=__T.me();me.cash=2000;__T.rk.Buy(me,6)});await g.p.waitForTimeout(700);
  let k3=await g.p.evaluate(()=>Object.assign(__T.rk.K3(),{ms:__T.me().rkS}));
  check(k3.silo[k3.ms]>.6&&k3.rk===1&&k3.teile[0]>=5,'Start: Silotore gehen auf, die Rakete ist ein Modell (Rumpf, Flossen, Flamme, Leuchten)',{tore:k3.silo,raketen:k3.rk,teile:k3.teile});
  await g.p.waitForTimeout(1800);k3=await g.p.evaluate(()=>__T.rk.K3());
  check(k3.dir.length===1&&k3.dir[0]>.97,'Im Flug zeigt die Rakete in Flugrichtung',k3.dir);
  await g.p.evaluate(()=>{const G=__T.G(),me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);foe.cash=2000;__T.rk.Buy(foe,5,me.rkS)});await g.p.waitForTimeout(500);
  k3=await g.p.evaluate(()=>__T.rk.K3());
  check(k3.mk===1&&k3.rk===2,'Zielmarke am Boden nur für die Rakete, die auf die eigene Basis fliegt',{marken:k3.mk,raketen:k3.rk});
  await g.p.evaluate(()=>{for(const r of __T.G().rk.R)r.t=Math.max(r.t,r.T-.05)});await g.p.waitForTimeout(600);k3=await g.p.evaluate(()=>__T.rk.K3());
  check(k3.ps&&k3.ps[0].n>20&&k3.ps[1].n>0&&k3.ps.every(P=>P.n<=P.N&&P.ok&&P.sicht),'Einschläge: Rauch und Feuer erscheinen, alle Teilchen an gültigen Stellen',k3.ps);
  // Basen vorher stärker machen: Auf einem schnellen Rechner landete das Sperrfeuer sonst schon in den 8 Sekunden ganz – die Gegner-Basis fiel,
  // und der Titan-Kauf für die Trefferzone weiter unten wurde abgelehnt (Abbruch mit „r is undefined“). Hier geht es nur um Rauch und Feuer.
  await g.p.evaluate(()=>{const G=__T.G(),me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);me.cash=foe.cash=99999;for(const s of G.rk.sides){s.mhp=Math.max(s.mhp,15000);s.hp=s.mhp}for(const k of[7,7,9,6,5,7])__T.rk.Buy(me,k);for(const k of[7,9,6])__T.rk.Buy(foe,k,me.rkS)});
  let mx=[0,0],bad=null;for(let i=0;i<16;i++){await g.p.waitForTimeout(500);const q=await g.p.evaluate(()=>__T.rk.K3().ps);q.forEach((P,j)=>{mx[j]=Math.max(mx[j],P.n);if(P.n>P.N||!P.ok)bad=P})}
  check(!bad&&mx[0]>100,'Viele Raketen auf einmal: Rauch- und Feuerspeicher bleiben in ihren Grenzen, alle Werte gültig',{max:mx,fehler:bad});
  // Trefferzone so lang wie das sichtbare Modell (Titan 3,2 m): Spitze, Mitte und Heck treffen, 1,4 m daneben nicht
  st=await g.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);R.R=[];foe.cash=2000;__T.rk.Buy(foe,9,me.rkS);const r=R.R[0];r.hp=99;
    __T.rk.run(3000,1/60,()=>{const P=__T.rk.Pos(r,r.t);return r.t>r.T*.85&&P.h<800});
    const shot=(fwd,side)=>{const P=__T.rk.Pos(r,r.t),sp=Math.hypot(P.vx,P.vy,P.vh),u=[P.vx/sp,P.vy/sp,P.vh/sp],nl=Math.hypot(u[0],u[1])||1,n=[-u[1]/nl,u[0]/nl];
      const x=P.x+u[0]*fwd+n[0]*side,y=P.y+u[1]*fwd+n[1]*side,h=P.h+u[2]*fwd,hp=r.hp;G.bullets.push({x,y,sx:x,sy:y,h,vh:0,vx:0,vy:0,r:6,dmg:10,pc:0,o:me,ci:me.i,l:.5,bn:0,gh:0,ex:0,hm:0,sp:0,hit:new Set()});__T.rk.run(1,1/60);return r.hp<hp};
    const a={spitze:shot(140,0),mitte:shot(0,0),heck:shot(-140,0),seite:shot(0,140),h:Math.round(__T.rk.Pos(r,r.t).h)};R.R=[];return a});
  check(st.spitze&&st.mitte&&st.heck&&!st.seite,'Trefferzone: Kugeln an Spitze, Mitte und Heck treffen, 1,4 m seitlich daneben nicht',st);
  // Die alte Trefferzone (0,61 m um die Mitte, 0,7 m nach oben und unten) gilt weiter: kleine Rakete, Kugel 0,5 m seitlich und 0,6 m über der Mitte
  st=await g.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);R.R=[];foe.cash=2000;__T.rk.Buy(foe,5,me.rkS);const r=R.R[0];r.hp=99;
    __T.rk.run(3000,1/60,()=>{const P=__T.rk.Pos(r,r.t);return r.t>r.T*.85&&P.h<800});
    const P=__T.rk.Pos(r,r.t+1/60),sp=Math.hypot(P.vx,P.vy)||1,x=P.x-P.vy/sp*50,y=P.y+P.vx/sp*50,h=P.h+60,hp=r.hp;
    G.bullets.push({x,y,sx:x,sy:y,h,vh:0,vx:0,vy:0,r:6,dmg:10,pc:0,o:me,ci:me.i,l:.5,bn:0,gh:0,ex:0,hm:0,sp:0,hit:new Set()});__T.rk.run(1,1/60);const a={treffer:r.hp<hp,h:Math.round(P.h)};R.R=[];return a});
  check(st.treffer,'Trefferzone: Die alte Zone um die Mitte trifft weiter (kleine Rakete, Kugel knapp über der Mitte)',st);
  st=await g.p.evaluate(()=>{const R=__T.G().rk,me=__T.me(),s=R.sides[me.rkS];me.cash=500;__T.rk.Buy(me,0);const b=s.slots.find(z=>z.b&&z.b.ty===0).b;__T.rk.HurtB(b,1e6,null);return __T.rk.K3().wk});
  check(st>=1,'Zerstörtes Bauwerk hinterlässt ein Wrack',{wracks:st});
  st=await g.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),s=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS);me.cash=500;__T.rk.Buy(me,0);foe.cash=2000;__T.rk.Buy(foe,8,me.rkS);
    const r=R.R.find(q=>q.ty===3);r.t=r.T-.02;const o=Math.random;Math.random=()=>.9;try{__T.rk.run(4,1/60)}finally{Math.random=o}return{emp:Math.round(s.emp),blitze:__T.rk.K3().arc}});
  check(st.emp>0&&st.blitze>=2,'EMP-Einschlag: Blitze springen auf Kern und Bauwerke über',st);
  await g.p.waitForTimeout(1500);k3=await g.p.evaluate(()=>__T.rk.K3());
  check(k3.arc===0,'EMP-Blitze verschwinden wieder',{blitze:k3.arc});
  // Matchende mitten in einer großen Welle: Die Raketen bleiben stehen, Rauch und Feuer laufen aus, alle Teilchen bleiben gültig.
  // Seit 0.19 läuft dabei die Siegesszene (Zeitlupe, Rauchsäule, gut 5 s) – deshalb rund 10 s beobachten statt 5
  await g.p.evaluate(()=>{const G=__T.G(),me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);me.cash=foe.cash=99999;for(const k of[7,7,9,6,5])__T.rk.Buy(me,k);for(const k of[7,9,6])__T.rk.Buy(foe,k,me.rkS)});
  await g.p.waitForTimeout(3000);
  await g.p.evaluate(()=>{const R=__T.G().rk,me=__T.me();__T.rk.HurtCore(R.sides.find(s=>s.i!==me.rkS),1e6,me)});
  let ps0=null,psE=null,ungueltig=0,vorbei=true;for(let i=0;i<40;i++){await g.p.waitForTimeout(250);const q=await g.p.evaluate(()=>({ps:__T.rk.K3().ps,over:!!__T.G().rk.over}));
    if(!ps0)ps0=q.ps.map(P=>P.n);psE=q.ps.map(P=>P.n);if(q.ps.some(P=>!P.ok||P.n>P.N))ungueltig++;if(!q.over)vorbei=false}
  check(vorbei&&ungueltig===0&&psE[0]<=Math.max(40,ps0[0]*.4)&&psE[1]<=Math.max(5,ps0[1]),'Nach dem Matchende: Rauch und Feuer laufen aus, keine neuen Düsenstrahlen, alle Teilchen gültig',{anfang:ps0,ende:psE,ungueltig,vorbei});
  const gErrs=g.errs.slice();await g.close();

  console.log('\n7 · Verlassen und andere Spielarten');
  await p.keyboard.press('KeyB');await p.waitForTimeout(200);
  await L.start(t,'dm');for(let i=0;i<40&&!(await p.evaluate(()=>__T.G().gm==='dm'&&!!__T.G().map));i++)await p.waitForTimeout(250);
  st=await p.evaluate(()=>{const G=__T.G();return{gm:G.gm,rk:!!G.rk,map:G.map.n,wand:(G.map.w||[]).filter(r=>r[4]==='R').length,menu:__T.rk.MenuOn(),btn:getComputedStyle(document.querySelector('#rkB')).display}});
  const k3d=await p.evaluate(()=>__T.rk.K3());
  check(!k3d.on&&k3d.cores===0&&k3d.bld===0&&k3d.rk===0&&k3d.wk===0&&k3d.mk===0&&(!k3d.ps||k3d.ps.every(P=>P.n===0&&!P.sicht)),'Danach Deathmatch: keine Raketenkrieg-3D-Reste (Basen, Raketen, Wracks, Rauch)',k3d);
  check(st.gm==='dm'&&!st.rk&&st.map!=='Raketenfeld'&&st.wand===0&&!st.menu&&st.btn==='none','Danach Deathmatch: kein Raketenkrieg-Rest (Karte, Hindernisse, Menü, Knopf)',st);
  st=await p.evaluate(()=>({staender:__T.rk.Ws.K3(),knopf:__T.rk.Ws.Btn(),wp:__T.me().wp.slice(0,5)}));
  check(st.staender===null&&st.knopf===null,'Danach Deathmatch: keine Waffenständer mehr',st);
  check(st.wp[0]===8,'Im Deathmatch gilt die Arsenal-Waffe (LMG) wie bisher',st.wp);
  await p.evaluate(a=>{const P=__T.PROG,o=__T.opt;o.wpn=a.wpn;if(!a.lmg)delete P.wo.lmg;if(a.wat===undefined)delete o.wat.lmg;else o.wat.lmg=a.wat},wpAlt);

  console.log('\n8 · Englisch');
  await p.evaluate(()=>__T.lang('en'));await start(t,4);await ruhe(p);
  // drei Türme: Karte 1 zeigt dann den Ausbau (Stufe 2)
  await p.evaluate(()=>{const me=__T.me();me.cash=750;for(let k=0;k<3;k++)__T.rk.Buy(me,0);me.cash=0});await p.keyboard.press('KeyB');await p.waitForTimeout(400);
  st=await p.evaluate(()=>{const m=document.querySelector('#rkMenu').innerText;return{m,de:(m.match(/Schrott|Geschützturm|Raketen|Verteidigung|Basis|Leben|Billig|Schwerer|lahm|gestartet|Tarnkappe|Kapsel|Kampfroboter|Stufe|Schießt|Höchste/g)||[])}});
  check(st.de.length===0&&/BASE MENU|Base menu/i.test(st.m)&&/Turret/.test(st.m)&&/Stealth/.test(st.m)&&/Robo Pod/.test(st.m)&&/Tier 2/.test(st.m),'Basis-Menü auf Englisch (auch neue Raketen und Ausbau), ohne deutsche Reste',st.de);
  await p.keyboard.press('KeyX');await p.waitForTimeout(150);
  st=await p.evaluate(()=>({tg:__T.G().rkTg,chips:document.querySelectorAll('#rkTgt [data-tg]').length}));
  check(st.tg!=null&&st.chips===3,'Alle gegen alle: X wechselt das Raketenziel (3 Gegner zur Auswahl)',st);
  // Waffenständer auf Englisch: Hinweis, Tipp, Kauf, „Hast du schon“, Neustart nach dem Tod
  await anStand(p,4,900);await p.evaluate(()=>{__T.setWp(__T.me(),[0])});tx=await texte(p);
  st=await p.evaluate(a=>{const W=__T.rk.Ws,T=W.Tr,me=__T.me(),G=__T.G(),r={hinweis:a.map(T),tipp:T(W.Tip().txt)};W.Use(me);r.kauf=T(G.rkMsg.txt);W.Use(me);r.hat=T(G.rkMsg.txt);
    me.cash=0;__T.setWp(me,[0]);const q=G.map.rkWs.find(z=>z.k===5);me.x=q.x-30;me.y=q.y;W.Use(me);r.geld=T(G.rkMsg.txt);me.wp[0]=4;W.Kill(me,null);W.Resp(me);r.tod=T(G.rkMsg.txt);return r},tx);
  {const de=JSON.stringify(st).match(/kaufen|Schrott|Hast du|fehlen|Waffenständ|Wieder mit|gekauft|Tipp|noch/g)||[];
   check(de.length===0&&st.hinweis.includes('Buy Sniper Rifle · 400 scrap [E]')&&st.kauf==='Sniper Rifle bought!'&&st.hat==='Already owned: Sniper Rifle'&&/^Tip: /.test(st.tipp)&&/^Back to the Blaster/.test(st.tod)&&/^Not enough scrap – 450 missing$/.test(st.geld),
     'Waffenständer auf Englisch (Hinweis, Tipp, Kauf, zu wenig Schrott, nach dem Tod), ohne deutsche Reste',{...st,deutsch:de})}
  await p.evaluate(()=>__T.lang('de'));await t.close();

  console.log('\n9 · Handy (Touch)');
  const h=await L.open({vp:{width:844,height:390},ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1}});await L.toMenu(h);
  await start(h,2);await ruhe(h.p);await h.p.evaluate(()=>{__T.me().cash=400});
  const bb=await h.p.evaluate(()=>{const r=document.querySelector('#rkB').getBoundingClientRect();return{x:r.x+r.width/2,y:r.y+r.height/2,w:r.width,h:r.height}});
  await h.p.touchscreen.tap(bb.x,bb.y);await h.p.waitForTimeout(400);
  st=await h.p.evaluate(()=>{const e=document.querySelector('#rkMenu'),r=e.getBoundingClientRect(),it=[...e.querySelectorAll('.rki')].map(b=>b.getBoundingClientRect());return{on:__T.rk.MenuOn(),r:[Math.round(r.left),Math.round(r.top),Math.round(r.right),Math.round(r.bottom)],klein:Math.min(...it.map(q=>q.height)),kbd:getComputedStyle(e.querySelector('kbd')).display}});
  check(bb.w>=36&&st.on&&st.r[2]<=844&&st.r[3]<=390&&st.r[1]>=0,'Knopf oben öffnet das Basis-Menü, es passt aufs Handy-Querformat',{knopf:bb,menu:st.r});
  check(st.klein>=34&&st.kbd==='none','Einträge groß genug zum Tippen, keine Tasten-Hinweise auf dem Handy',st);
  const it=await h.p.evaluate(()=>{const r=document.querySelector('#rkMenu .rki[data-k="0"]').getBoundingClientRect();return{x:r.x+r.width/2,y:r.y+r.height/2}});
  await h.p.touchscreen.tap(it.x,it.y);await h.p.waitForTimeout(300);
  st=await h.p.evaluate(()=>{const R=__T.G().rk,me=__T.me();return{cash:me.cash,tur:R.sides[me.rkS].slots.filter(z=>z.b&&z.b.ty===0).length}});
  check(st.tur===1&&st.cash>=150&&st.cash<=170,'Antippen im Menü baut (Geschützturm)',st);

  // Waffenständer am Handy: KAUFEN-Knopf nur, wenn Kaufen geht (sonst verdeckt er ohne Nutzen den Nachladen-Knopf); Antippen kauft
  await anStand(h.p,1,50);await h.p.waitForTimeout(300);
  let ub=await h.p.evaluate(()=>({knopf:__T.rk.Ws.Btn(),tipp:__T.rk.Ws.Tip().txt}));
  check(ub.knopf===null&&ub.tipp==='Tipp: An den leuchtenden Waffenständern kaufst du mit KAUFEN bessere Waffen','Handy: Der Tipp nennt den KAUFEN-Knopf; mit zu wenig Schrott erscheint der Knopf nicht',ub);
  await h.p.evaluate(()=>{__T.me().cash=300});await h.p.waitForTimeout(300);ub=await h.p.evaluate(()=>__T.rk.Ws.Btn());
  if(ub)await h.p.touchscreen.tap(ub.x,ub.y);await h.p.waitForTimeout(500);
  st=await h.p.evaluate(()=>({wp:__T.me().wp[0],cash:Math.round(__T.me().cash),danach:__T.rk.Ws.Btn()}));
  check(!!ub&&ub.ws&&st.wp===2&&st.cash>=100&&st.cash<=115&&st.danach===null,'Handy: Mit genug Schrott erscheint KAUFEN, Antippen kauft die MP5, danach ist der Knopf weg',{knopf:ub,...st});

  await h.close();

  console.log('\n10 · Einzelspiel (seit 0.24): Bots je Seite, Spielzeit, Start-Schrott und Basis-Leben selbst wählen');
  // Wer bisher „3 gegen 3“ gewählt hatte, bekommt das als Startwahl: Team gegen Team, 2 Mitspieler-Bots, 3 Gegner-Bots
  const es=await L.open({vp:{width:960,height:540},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',gfx:'schnell',rka:3})}});await L.toMenu(es);
  st=await es.p.evaluate(()=>{const o=__T.opt;return{rks:o.rks,rkm:o.rkm,rke:o.rke,rkn:o.rkn,rkt:o.rkt,rkc:o.rkc,rkh:o.rkh}});
  check(st.rks===2&&st.rkm===2&&st.rke===3&&st.rkn===3&&st.rkt===12&&st.rkc===300&&st.rkh===100,'Bisher „3 gegen 3“: Team gegen Team mit 2 Mitspieler- und 3 Gegner-Bots, sonst Standard (12 Min, 300 Schrott, 100 %)',st);
  // Menü: Welche Zeilen sind je nach Aufstellung zu sehen?
  const zeilen=()=>es.p.evaluate(()=>{const v=s=>{const x=document.querySelector(s);return!!x&&x.offsetParent!==null};
    return{rks:v('#menu [data-k="rks"]'),team:v('#menu .rkst'),aga:v('#menu .rksa'),zeit:v('#menu [data-k="rkt"]'),schrott:v('#menu [data-k="rkc"]'),leben:v('#menu [data-k="rkh"]'),regeln:v('#menu .rulesBtn'),rkaMenue:!!document.querySelector('#menu [data-k="rka"]'),rkaLobby:!!document.querySelector('#lobby [data-k="rka"]')}});
  await es.p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('#menu [data-k="gm"] [data-v="rak"]').click()});await es.p.waitForTimeout(300);
  const z2=await zeilen();await es.p.evaluate(()=>document.querySelector('#menu [data-k="rks"] [data-v="4"]').click());const z4=await zeilen();
  await es.p.evaluate(()=>document.querySelector('#menu [data-k="rks"] [data-v="1"]').click());const z1=await zeilen();
  check(z2.rks&&z2.team&&!z2.aga&&z2.zeit&&z2.schrott&&z2.leben&&!z2.regeln&&!z2.rkaMenue&&z2.rkaLobby,'Menü bei Team gegen Team: Mitspieler- und Gegner-Bots, Spielzeit, Start-Schrott, Basis-Leben (die Lobby behält ihre Aufstellung)',z2);
  check(z4.aga&&!z4.team&&z1.rks&&!z1.aga&&!z1.team&&z1.zeit,'Alle gegen alle: Zahl der Gegner wählbar; 1 gegen 1: keine Bot-Zeilen',{z4,z1});
  // Match mit diesen Knöpfen starten (wie ein Spieler: Knöpfe im Menü drücken, dann „Los geht’s“)
  const los=async o=>{await es.p.evaluate(o=>{const k=(q,v)=>document.querySelector(`#menu [data-k="${q}"] [data-v="${v}"]`).click();document.querySelector('#mpSolo').click();document.querySelector('#menu [data-k="gm"] [data-v="rak"]').click();for(const q in o)k(q,o[q]);document.querySelector('#go').click()},o);
    for(let i=0;i<60;i++){if(await es.p.evaluate(()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play'&&!!__T.G().rk))return true;await es.p.waitForTimeout(300)}return false};
  const lage=()=>es.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),tm=[0,0];for(const p of G.players)tm[p.team|0]++;
    return{spieler:G.players.length,teams:tm,meinTeam:me.team|0,n:R.n,seiten:G.players.map(p=>p.rkS).sort().join(),rk6:!!G.map.rk6,mhp:R.sides.map(s=>s.mhp),rlim:G.rlim,cash:Math.round(me.cash)}});
  check(await los({rks:2,team:0,rkm:0,rke:3,rkt:8,rkc:2000,rkh:50}),'Start: Team gegen Team, du allein gegen 3 Bots');st=await lage();
  check(st.teams[st.meinTeam]===1&&st.teams[st.meinTeam^1]===3&&st.n===2,'Du allein gegen 3 Bots (zwei Basen)',st);
  check(st.mhp.length===2&&st.mhp.every(v=>v===3750),'Basis-Leben 50 %: beide Kerne 3.750 statt 7.500 (größtes Team: 3)',st.mhp);
  check(st.rlim===480&&st.cash>=2000&&st.cash<2100,'Spielzeit 8 Minuten, Start-Schrott 2.000',{rlim:st.rlim,cash:st.cash});
  // Endspurt: höchstens das letzte Drittel der Spielzeit (bei 8 Minuten ab 2:40 Restzeit, bei 12 Minuten wie bisher die letzten 4)
  st=await es.p.evaluate(()=>{const G=__T.G(),a=[];for(const t of[170,150]){G.rtime=t;a.push(__T.rk.Rush())}G.rtime=400;return a});
  check(st[0]===false&&st[1]===true,'Endspurt bei 8 Minuten erst in den letzten 2:40',st);
  check(await los({rks:2,team:1,rkm:2,rke:1,rkt:12,rkc:300,rkh:100}),'Start: Team gegen Team, du + 2 Bots gegen 1 Bot');st=await lage();
  check(st.meinTeam===1&&st.teams[1]===3&&st.teams[0]===1&&st.mhp.every(v=>v===7500)&&st.rlim===720&&st.cash<400,'Blau mit 2 Mitspieler-Bots gegen 1 Bot: Kerne wie bei 3 gegen 3 (7.500), 12 Minuten, 300 Schrott',st);
  check(await los({rks:4,rkn:2,rkt:0}),'Start: alle gegen alle mit 2 Gegnern, ohne Zeitlimit');st=await lage();
  check(st.spieler===3&&st.n===3&&st.seiten==='0,1,2'&&!st.rk6&&st.mhp.every(v=>v===4000),'3 Spieler, jeder mit eigener Basis (Karte mit 4 Basen)',st);
  await run(es.p,4);const oz=await es.p.evaluate(()=>{const G=__T.G();G.rtime=0;return{rlim:G.rlim,state:G.state,rush:__T.rk.Rush()}});
  check(oz.rlim===0&&oz.state==='play'&&!oz.rush,'„Ohne“: kein Zeitlimit, kein Endspurt, das Match läuft weiter',oz);
  check(await los({rks:4,rkn:4,rkt:12}),'Start: alle gegen alle mit 4 Gegnern');st=await lage();
  check(st.spieler===5&&st.n===5&&st.rk6&&st.seiten==='0,1,2,3,4','5 Spieler: Karte mit 6 Basen, jeder eine eigene',st);
  check(await los({rks:4,rkn:5}),'Start: alle gegen alle mit 5 Gegnern');st=await lage();
  check(st.spieler===6&&st.n===6&&st.rk6,'6 Spieler: alle sechs Basen besetzt',st);
  check(await los({rks:1}),'Start: 1 gegen 1');st=await lage();
  check(st.spieler===2&&st.n===2&&st.mhp.every(v=>v===4000),'1 gegen 1: ein Bot, Kerne 4.000',st);
  // Die Wahl bleibt gespeichert
  await es.p.reload();await es.p.waitForTimeout(2500);
  st=await es.p.evaluate(()=>{const o=__T.opt;return{rks:o.rks,rkn:o.rkn,rkt:o.rkt,rkm:o.rkm,rke:o.rke}});
  check(st.rks===1&&st.rkn===5&&st.rkt===12&&st.rkm===2&&st.rke===1,'Die Einstellungen bleiben gespeichert (nach dem Neuladen)',st);
  await es.close();

  console.log('\n11 · Neu in 0.25: Inferno, Magnet, Funkturm, Match-Bilanz');
  const n5=await L.open({vp:{width:960,height:540}});await L.toMenu(n5);const q5=n5.p;
  check(await start(n5,1),'Start 1 gegen 1');await ruhe(q5);
  // Basis-Menü: neun Raketen; die zwei neuen liegen auf den Tasten rechts neben ß und ´ (deutsch Ü und +, englisch [ und ])
  st=await q5.evaluate(()=>{__T.rk.Menu(true);const c=[...document.querySelectorAll('#rkRak .rki')].map(b=>[b.dataset.k,b.querySelector('b').textContent,b.querySelector('kbd').textContent]);__T.rk.Menu(false);return c});
  check(st.length===9&&st[7][0]==='12'&&st[7][1]==='Inferno'&&st[8][0]==='13'&&st[8][1]==='Magnet'&&['Ü','['].includes(st[7][2])&&['+',']'].includes(st[8][2]),'Basis-Menü: neun Raketen, Inferno und Magnet auf den Tasten Ü und + (englisch [ ])',st.slice(7));
  // Inferno per Taste: Einschlag mitten auf den Kern, danach brennt die Basis 10 s.
  // Das Menü wurde eben erst geschlossen (die Maus wird dabei gefangen). Kommt das Fangen erst nach dem neuen Öffnen an, muss das Menü offen bleiben (bis 0.24 ging es wieder zu).
  await q5.evaluate(()=>{__T.me().cash=600});await q5.keyboard.press('KeyB');await q5.waitForTimeout(200);await q5.keyboard.press('BracketLeft');await q5.waitForTimeout(200);await q5.keyboard.press('KeyB');
  st=await q5.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),f=R.sides.find(s=>s.i!==me.rkS),foe=G.players.find(q=>q.rkS===f.i),r=R.R[R.R.length-1];if(!r)return{r:0};const ty=__T.rk.RKR[r.ty].id;
    r.x1=f.x;r.y1=f.y;foe.x=f.x+200;foe.y=f.y+60;foe.vx=foe.vy=0;foe.hp=foe.st.maxHp;let hp0=0,ph0=0,sn=null;
    __T.rk.run(10*60,1/60,()=>{if(R.F&&R.F.length){hp0=f.hp;ph0=foe.hp;sn=__T.rk.Snap().F;return true}return false});
    const z=R.F[0]||{};__T.rk.run(2*60,1/60);foe.x=600;foe.y=600;const ph1=foe.hp;__T.rk.run(8.6*60,1/60);
    return{ty,cash:me.cash,zonen:R.F.length,r:z.r,T:z.T,hp0:Math.round(hp0),hp:Math.round(f.hp),ph0:Math.round(ph0),ph1:Math.round(ph1),sn}});
  check(st.ty==='inferno'&&st.r===340&&st.T===10,'Taste Ü startet ein Inferno; am Einschlag entsteht ein Brandfeld (Radius 340, 10 s)',st);
  check(st.hp0-st.hp>=500&&st.hp0-st.hp<=600&&st.zonen===0,'Das Brandfeld kostet den Kern 10 s lang 55 Leben pro Sekunde, danach ist es aus',{vorher:st.hp0,nachher:st.hp,zonen:st.zonen});
  check(st.ph0-st.ph1>=20&&st.ph0-st.ph1<=40,'Ein Gegner im Feuer verliert Leben (12 pro Sekunde)',{vorher:st.ph0,nachher:st.ph1});
  check(Array.isArray(st.sn)&&st.sn.length===7,'Online-Stand: das Brandfeld wird an die Gäste geschickt (7 Zahlen)',st.sn);
  // Inferno auf die eigene Basis: Alarm beim Start, nach dem Einschlag „Deine Basis brennt“; die eigenen Leute verbrennen nicht am eigenen Feuer
  st=await q5.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),ms=R.sides[me.rkS],foe=G.players.find(q=>q.rkS!==me.rkS);foe.cash=600;__T.rk.Buy(foe,12,ms.i);const a1=G.rkAl&&G.rkAl.txt;const r=R.R[R.R.length-1];r.x1=ms.x;r.y1=ms.y;
    __T.rk.run(9*60,1/60,()=>R.F.length>0);const a2=G.rkAl&&G.rkAl.txt;foe.x=ms.x+150;foe.y=ms.y;foe.hp=foe.st.maxHp;const h=foe.hp;__T.rk.run(2*60,1/60);const d=Math.round(h-foe.hp);foe.x=600;foe.y=600;__T.rk.run(9*60,1/60);return{a1,a2,d,zonen:R.F.length}});
  check(st.a1==='INFERNO IM ANFLUG!'&&st.a2==='DEINE BASIS BRENNT!','Inferno auf die eigene Basis: Alarm beim Start und „Deine Basis brennt“ beim Einschlag',st);
  check(st.d===0,'Wer das Inferno gestartet hat, verbrennt nicht am eigenen Feuer',st);
  // Magnet: 50 % (bis 0.25: 30 %) vom Schrott jedes Spielers der getroffenen Seite (höchstens 500) gehen an den, der ihn gestartet hat
  const magnet=(von,cash)=>q5.evaluate(([von,cash])=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS),[a,b]=von==='ich'?[me,foe]:[foe,me];a.cash=400;__T.rk.Buy(a,13,b.rkS);a.cash=0;b.cash=cash;const r=R.R[R.R.length-1];
    let pa=a.cash,pb=b.cash,res=null;__T.rk.run(9*60,1/60,()=>{if(r.dead){res={vorher:pb,weg:pb-b.cash,dazu:a.cash-pa};return true}pa=a.cash;pb=b.cash;return false});return{...res,msg:G.rkMsg&&G.rkMsg.txt,al:G.rkAl&&G.rkAl.txt}},[von,cash]);
  // 800 statt 1.000: Mit 50 % läge die Beute sonst über der Obergrenze von 500
  st=await magnet('ich',800);
  // Die Beute ist die abgerundete Hälfte und steht in der Meldung. Das Einkommen im selben Bild (vor oder nach dem Magnet) kann jede Zahl um 1 verschieben.
  // Bis 0.28 verglich der Test mit der Hälfte des Schrotts vor diesem Bild; kam das Einkommen vor dem Magnet, lag der Gewinn um 2 darüber und der Test scheiterte.
  {const m=+((/^Magnet: \+(\d+) Schrott geklaut!$/.exec(st&&st.msg||'')||[])[1]);
   check(st&&m>0&&Math.abs(m-st.vorher*.5)<=.5&&Math.abs(st.weg-m)<=1&&Math.abs(st.dazu-m)<=1,'Magnet: 50 % vom Schrott des Gegners gehen an mich, mit Meldung',st)}
  st=await magnet('gegner',5000);
  check(st&&st.weg>=499&&st.weg<=501&&/^Magnet! Dir wurden 500 Schrott geklaut$/.test(st.msg||'')&&st.al==='−500 SCHROTT!','Magnet auf mich mit 5.000 Schrott: höchstens 500 weg, Meldung und Alarm',st);
  // Balance seit 0.26 (gemessen in Bot-Matches: Inferno wurde zu 45–57 % abgeschossen, der Magnet holte nur 50–80 Schrott pro Treffer):
  // Inferno und Magnet halten 3 Treffer der Raketenabwehr aus (vorher 2) – die ersten beiden Treffer holen sie nicht herunter
  st=await q5.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),fs=R.sides.find(s=>s.i!==me.rkS),foe=G.players.find(q=>q.rkS===fs.i),out={};
    for(const k of[12,13]){me.cash=9999;__T.rk.Buy(me,k,fs.i);me.cash=0;const r=R.R.filter(q=>q.own===me.i).pop(),id=__T.rk.RKR[r.ty].id;
      for(let i=0;i<2;i++)R.fs.push({rid:r.id,x:fs.x,y:fs.y,t:0,T:.1,s:fs.i,p:1,o:foe.i});__T.rk.run(30,1/60);const nach2={tot:!!r.dead,hp:r.hp};
      R.fs.push({rid:r.id,x:fs.x,y:fs.y,t:0,T:.1,s:fs.i,p:1,o:foe.i});__T.rk.run(30,1/60);out[id]={nach2,nach3:!!r.dead}}
    R.R=[];return out});
  check(st.inferno&&!st.inferno.nach2.tot&&st.inferno.nach3&&st.magnet&&!st.magnet.nach2.tot&&st.magnet.nach3,'Inferno und Magnet überstehen zwei Abwehr-Treffer, der dritte holt sie herunter',st);
  // Funkturm: allein im Kreis 7 s → eingenommen (+100 Schrott, +3 Schrott pro Sekunde); Gegner allein: 7 s neutralisieren, 7 s einnehmen; beide drin: umkämpft
  await ruhe(q5);
  st=await q5.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS),W=7000,H=4375,ms=me.rkS;foe.x=600;foe.y=600;
    const T0=JSON.stringify(R.tw);me.x=W/2+220;me.y=H/2;me.vx=me.vy=0;me.cash=0;let tCap=null;__T.rk.run(10*60,1/60,i=>{if(tCap==null&&R.tw.o===ms)tCap=i/60;return false});
    const cap={o:R.tw.o,tCap,cash:me.cash};me.x=W/2+900;me.cash=0;__T.rk.run(20*60,1/60);const inc=me.cash;
    foe.x=W/2-220;foe.y=H/2;foe.vx=foe.vy=0;let tN=null,tF=null;__T.rk.run(16*60,1/60,i=>{if(tN==null&&R.tw.o===-1)tN=i/60;if(tF==null&&R.tw.o===foe.rkS)tF=i/60;return false});
    me.x=W/2+220;me.y=H/2;const p0=R.tw.p;__T.rk.run(4*60,1/60);const kampf={k:R.tw.k,p0,p1:R.tw.p};foe.x=600;foe.y=600;me.x=W/2+900;
    return{T0,cap,inc,neu:{tN,tF},kampf,sn:__T.rk.Snap().W,pill:!!document.querySelector('#hud .rkt')}});
  check(st.T0==='{"o":-1,"c":-1,"p":0,"k":0}'&&st.pill,'Funkturm am Anfang neutral, Anzeige oben',st.T0);
  check(st.cap.o===0&&st.cap.tCap>6.5&&st.cap.tCap<7.5&&st.cap.cash>=100,'Allein im Kreis: nach 7 s eingenommen, +100 Schrott',st.cap);
  check(st.inc>=155&&st.inc<=165,'Mit Funkturm 8 statt 5 Schrott pro Sekunde (20 s → etwa 160)',st.inc);
  check(st.neu.tN>6.5&&st.neu.tN<7.5&&st.neu.tF>13.5&&st.neu.tF<14.6,'Gegner allein im Kreis: nach 7 s neutral, nach 14 s seiner',st.neu);
  check(st.kampf.k===1&&st.kampf.p0===st.kampf.p1,'Beide Seiten im Kreis: umkämpft, nichts ändert sich',st.kampf);
  check(Array.isArray(st.sn)&&st.sn.length===4,'Online-Stand enthält den Funkturm',st.sn);
  await n5.close();
  // Match-Bilanz: 2 gegen 2, Zahlen zählen mit, Endbildschirm zeigt Auszeichnungen und eine Zeile je Spieler
  const n6=await L.open({vp:{width:960,height:540}});await L.toMenu(n6);const q6=n6.p;
  check(await start(n6,2),'Start 2 gegen 2');await ruhe(q6);
  st=await q6.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),ms=me.rkS,mate=G.players.find(q=>q!==me&&q.rkS===ms),foe=G.players.find(q=>q.rkS!==ms),fs=R.sides[foe.rkS],W=7000,H=4375;
    const z0=G.players.map(q=>q.rkSt?{...q.rkSt}:null);for(const q of G.players){q.x=600+q.i*60;q.y=600}
    me.cash=9999;for(let i=0;i<3;i++)__T.rk.Buy(me,5,fs.i);me.cash=0;__T.rk.run(12*60,1/60);
    // Abfangen über ein Flak-Geschoss mit sicherem Treffer (Besitzer: der Gegner)
    me.cash=9999;__T.rk.Buy(me,5,fs.i);me.cash=0;const rr=R.R[R.R.length-1];rr.hp=1;R.fs.push({rid:rr.id,x:fs.x,y:fs.y,t:0,T:.1,s:fs.i,p:1,o:foe.i});__T.rk.run(12,1/60);
    mate.x=W/2+150;mate.y=H/2;mate.vx=mate.vy=0;__T.rk.run(20*60,1/60);mate.x=600;mate.y=900;
    const a={me:{...me.rkSt},foe:{...foe.rkSt},mate:{...mate.rkSt},verlust:fs.mhp-fs.hp};__T.rk.HurtCore(fs,1e9,me);
    return{z0,a,over:R.over,T:__T.rk.Snap().T,n:G.players.length}});
  check(st.z0.every(o=>o&&o.rl===0&&o.rs===0&&o.cd===0&&o.bk===0&&o.tw===0&&o.sc<10),'Am Anfang steht alles auf 0',st.z0);
  check(st.a.me.rl===4&&st.a.foe.rs===1,'Gestartete Raketen zählen beim Käufer, abgefangene beim Besitzer der Raketenabwehr',{ich:st.a.me,gegner:st.a.foe});
  check(st.a.me.cd>0&&Math.abs(st.a.me.cd-st.a.verlust)<1&&st.a.me.sc>=150,'Basis-Schaden = verlorene Leben des Kerns; Schrott verdient zählt das Einkommen',{schaden:st.a.me.cd,verlust:st.a.verlust,schrott:st.a.me.sc});
  check(st.a.mate.tw>=19,'Zeit am Funkturm zählt (Mitspieler 20 s im Kreis)',st.a.mate);
  check(st.over&&Array.isArray(st.T)&&st.T.length===st.n*6,'Online: zum Matchende 6 Zahlen je Spieler für die Gäste',st.T);
  // Einblenden des Endbildschirms abwarten (0,35 s), erst dann messen, wo der Knopf steht
  await endTitel(q6);await q6.waitForTimeout(600);
  st=await q6.evaluate(()=>{const e=document.querySelector('#endRk'),b=document.querySelector('#again').getBoundingClientRect();return{rows:e.querySelectorAll('tbody tr').length,me:!!e.querySelector('tr.me'),aw:[...e.querySelectorAll('.rkaw b')].map(x=>x.textContent),knopf:b.bottom<=innerHeight&&b.top>=0}});
  check(st.rows===4&&st.me&&st.aw.includes('Raketen-Ass')&&st.aw.includes('Funkturm-Held')&&st.aw.includes('Abfangjäger')===false,'Endbildschirm: Match-Bilanz mit einer Zeile je Spieler und Auszeichnungen (Abfangjäger erst ab 2)',st);
  check(st.knopf,'Revanche-Knopf bleibt im Bild, obwohl der Endbildschirm länger ist',st);
  st=await q6.evaluate(()=>{const q=__T.rk.Snap();q.T=q.T.slice();q.T[0]=77;q.T[1]=33;__T.rk.ApplySnap(q);const p=__T.G().players[0];return{st:{...p.rkSt},txt:document.querySelector('#endRk tbody').innerText}});
  check(st.st.rl===77&&st.st.rs===33&&/77/.test(st.txt),'Gast: übernimmt die Zahlen vom Gastgeber und zeichnet die Bilanz neu',st.st);
  // Englisch: Bilanz und alle neuen Meldungen
  await q6.evaluate(()=>{__T.lang('en');const q=__T.rk.Snap();q.T=q.T.slice();q.T[0]=78;__T.rk.ApplySnap(q)});await q6.waitForTimeout(200);
  st=await q6.evaluate(()=>{const T=__T.rk.Ws.Tr,m=['Setzt die Basis 10 s in Brand','Klaut den Gegnern 50 % ihres Schrotts','INFERNO IM ANFLUG!','MAGNET IM ANFLUG!','DEINE BASIS BRENNT!','Deine Basis brennt – noch 7 s','Magnet: +300 Schrott geklaut!',
      'Magnet: Die Gegner hatten keinen Schrott','Magnet! Dir wurden 500 Schrott geklaut','−500 SCHROTT!','FUNKTURM EINGENOMMEN!','FUNKTURM VERLOREN!','GEGNER HAT DEN FUNKTURM!','Funkturm umkämpft!','Funkturm gehalten · +3 Schrott/s','Funkturm neutralisieren …','Funkturm einnehmen: 45 %'].map(T);
    return{bilanz:document.querySelector('#endRk').innerText,m}});
  await q6.evaluate(()=>__T.lang('de'));
  {const de=/[äöüßÄÖÜ]|\b(Raketen|Schrott|SCHROTT|Bauwerke|abgefangen|gestartet|verdient|Funkturm|FUNKTURM|Basis|BASIS|Gegner|GEGNER|Bilanz|geklaut|Brand|brennt|noch|IM ANFLUG|HAT DEN)\b/;
   check(/Match summary/.test(st.bilanz)&&/Rockets launched/.test(st.bilanz)&&/Rocket Ace/.test(st.bilanz)&&!de.test(st.bilanz),'Match-Bilanz auf Englisch',st.bilanz.slice(0,160));
   const rest=st.m.filter(x=>de.test(x));check(rest.length===0,'Neue Meldungen (Inferno, Magnet, Funkturm) auf Englisch, ohne deutsche Reste',rest.length?rest:st.m.slice(0,4))}
  await n6.close();


  console.log('\n12 · Neu in 0.26: Rückmeldung an den Schützen (Treffer, abgefangen)');
  // Bis 0.25 erfuhr man nur an der Lebensanzeige der Gegner-Basis, ob die eigene Rakete getroffen hat. Jetzt: Meldung unten (grün = Treffer, rot = abgefangen) und ein Ton.
  // Töne mitschreiben: sfx() meldet jeden Namen (auch wenn der Testbrowser gerade keinen Ton ausgeben kann)
  const n7=await L.open({vp:{width:960,height:540},patch:s=>s.replace('function sfx(n,x,y,o){','function sfx(n,x,y,o){(window.__sfx=window.__sfx||[]).push(n);')});await L.toMenu(n7);const q7=n7.p;
  check(await start(n7,1),'Start 1 gegen 1');await ruhe(q7);
  // Eine eigene Rakete auf die Gegner-Basis (ohne Abwehr, siehe ruhe): Meldung, Schaden laut Meldung und tatsächlich verlorene Leben samt Schild, Töne
  const schuss=(k,cash,fang)=>q7.evaluate(([k,cash,fang])=>{const G=__T.G(),R=G.rk,me=__T.me(),fs=R.sides.find(s=>s.i!==me.rkS),foe=G.players.find(q=>q.rkS===fs.i),hp=s=>Math.max(0,s.hp)+Math.max(0,s.sh||0);
    // Der Rückmelde-Ton kommt höchstens alle 0,11 s (echte Zeit); die Schüsse hier folgen schneller aufeinander, daher die Sperre vor jedem Schuss lösen
    G.rkHit=null;G.rkHitS=0;window.__sfx=[];me.cash=cash;__T.rk.Buy(me,k,fs.i);me.cash=0;const n0=R.R.length,mine=R.R.filter(r=>r.own===me.i);
    if(fang){const r=mine[mine.length-1];r.hp=1;R.fs.push({rid:r.id,x:fs.x,y:fs.y,t:0,T:.1,s:fs.i,p:1,o:foe.i})}
    let hv=hp(fs),dm=0;__T.rk.run(14*60,1/60,()=>{const h=hp(fs);if(h<hv)dm+=hv-h;hv=h;return mine.every(r=>r.dead)});
    const h=G.rkHit;return{n0,h:h&&{n:h.n,x:h.x,dm:h.dm,txt:h.txt,t:h.t},verlust:Math.round(dm),ton:window.__sfx.filter(x=>x==='hm'||x==='rkmiss')}},[k,cash,!!fang]);
  st=await schuss(5,150);
  check(st.h&&st.h.n===1&&st.h.x===0&&st.h.dm>0&&Math.abs(st.h.dm-st.verlust)<=1&&/^Spatz trifft: [\d.]+ Schaden$/.test(st.h.txt)&&st.ton.includes('hm'),'Spatz trifft: „Spatz trifft: … Schaden“ – genau der Schaden, den die Gegner-Basis verliert, mit Treffer-Ton',st);
  st=await schuss(5,150,1);
  check(st.h&&st.h.n===0&&st.h.x===1&&st.h.txt==='Spatz abgefangen!'&&st.ton.includes('rkmiss')&&!st.ton.includes('hm'),'Abgefangen: „Spatz abgefangen!“ mit eigenem Ton',st);
  st=await schuss(7,500);
  check(st.h&&st.h.n===6&&st.h.x===0&&Math.abs(st.h.dm-st.verlust)<=6&&/^Schwarm: 6 Treffer · [\d.]+ Schaden$/.test(st.h.txt),'Schwarm: alle sechs Einschläge in einer Zeile („Schwarm: 6 Treffer · … Schaden“)',st);
  st=await schuss(8,350);
  check(st.h&&st.h.n===1&&st.h.txt==='EMP trifft: Abwehr und Schild 12 s lahm','EMP: „EMP trifft: Abwehr und Schild 12 s lahm“',st);
  // Die Meldung steht auch wirklich im Bild (unten, bei den Meldungen) – nächste Zeichnung mitschreiben
  await q7.evaluate(()=>{const P=CanvasRenderingContext2D.prototype;window.__ft={o:P.fillText,l:[]};P.fillText=function(x,...a){__ft.l.push([String(x),Math.round(a[1])]);return __ft.o.call(this,x,...a)};const h=__T.G().rkHit;if(h)h.t=2.6});
  await q7.waitForTimeout(600);
  st=await q7.evaluate(()=>{CanvasRenderingContext2D.prototype.fillText=__ft.o;const z=__ft.l.find(e=>e[0]==='EMP trifft: Abwehr und Schild 12 s lahm');return{z,h:innerHeight}});
  check(!!st.z&&st.z[1]>st.h*.5&&st.z[1]<st.h-100,'Die Meldung wird gezeichnet (untere Bildhälfte, über den Knöpfen)',st);
  // Gegnerische Rakete auf die eigene Basis: keine Treffermeldung (dafür gibt es die Warnungen)
  st=await q7.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),foe=G.players.find(q=>q.rkS!==me.rkS);G.rkHit=null;foe.cash=150;__T.rk.Buy(foe,5,me.rkS);const r=R.R[R.R.length-1];__T.rk.run(10*60,1/60,()=>r.dead);return{tot:r.dead,hit:G.rkHit}});
  check(st.tot&&!st.hit,'Rakete des Gegners: keine Treffermeldung bei mir',st);
  // Englisch
  await q7.evaluate(()=>__T.lang('en'));
  const en=[await schuss(5,150),await schuss(5,150,1),await schuss(7,500)].map(x=>x.h&&x.h.txt);
  await q7.evaluate(()=>__T.lang('de'));
  check(/^Sparrow hits: [\d,]+ damage$/.test(en[0]||'')&&en[1]==='Sparrow intercepted!'&&/^Swarm: 6 hits · [\d,]+ damage$/.test(en[2]||''),'Auf Englisch: „Sparrow hits: … damage“, „Sparrow intercepted!“, „Swarm: 6 hits · … damage“',en);
  await n7.close();

  console.log('\n13 · Neu in 0.35: Heilen am eigenen Kern (gegen Schrott)');
  const e13=[];{
  // Wunsch: „dass man sich in der Base healen kann für Schrott“. Bis 0.34 gab es im Raketenkrieg kein Heilen – verlorene Lebenspunkte kamen erst mit dem nächsten Leben zurück.
  // Preis: 1 Schrott je fehlendem Lebenspunkt (mindestens 20), danach 10 s Pause; nur am Kern der eigenen Basis (bis 95 vor der Kernwand)
  const n8=await L.open({vp:{width:960,height:540}});await L.toMenu(n8);const q8=n8.p;
  check(await start(n8,1),'Start 1 gegen 1');await ruhe(q8);
  // auf einen Zustand warten (Tasten wirken erst im nächsten Bild, das im Testbrowser dauern kann)
  const bis=async(pg,fn,ms=5000)=>{const t0=Date.now();for(;;){const v=await pg.evaluate(fn).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await pg.waitForTimeout(120)}};
  // ich an meinen Kern (Startplatz direkt vor dem Kern) bzw. an den Kern des Gegners, mit Lebenspunkten und Schrott.
  // Das Schrott-Einkommen (5 je Sekunde) ist dabei angehalten (cashF sehr klein), damit die Beträge genau stimmen.
  const anKern=(pg,eigen,hp,cash)=>pg.evaluate(([eigen,hp,cash])=>{const G=__T.G(),R=G.rk,me=__T.me(),s=eigen?R.sides[me.rkS]:R.sides.find(z=>z.i!==me.rkS),sp=s.sp[2];__T.rk.Menu(false);
    me.x=sp[0];me.y=sp[1];me.vx=me.vy=0;me.z=0;me.hp=hp;me.cash=cash;me.cashF=-1e9;G.rkMsg=null;return{abst:Math.round(Math.max(Math.abs(me.x-s.x),Math.abs(me.y-s.y)))}},[eigen,hp,cash]);
  const lage=pg=>pg.evaluate(()=>{const me=__T.me(),G=__T.G();return{hp:Math.round(me.hp),max:me.st.maxHp,cash:Math.round(me.cash),msg:G.rkMsg&&G.rkMsg.txt}});
  const taste=async(pg,neu)=>{await pg.keyboard.press('KeyE');await bis(pg,neu||(()=>{const G=__T.G();return!!(G.rkMsg&&G.rkMsg.txt)}),neu?5000:2500)};
  // Texte im Bild (nächste 0,7 s), nur die zum Heilen
  const heilTexte=async pg=>{await pg.evaluate(()=>{const P=CanvasRenderingContext2D.prototype;window.__ft={o:P.fillText,l:new Set()};P.fillText=function(x,...a){__ft.l.add(String(x));return __ft.o.call(this,x,...a)}});
    await pg.waitForTimeout(700);return pg.evaluate(()=>{CanvasRenderingContext2D.prototype.fillText=__ft.o;return[...__ft.l].filter(x=>/eil|EIL|Heal|HEAL/.test(x))})};
  let k8=await anKern(q8,true,40,500);
  let tx=await heilTexte(q8);
  check(tx.includes('Heilen · 60 Schrott  [E]'),'Verletzt am eigenen Kern (40 von 100 Lebenspunkten): Unten steht „Heilen · 60 Schrott [E]“',{texte:tx,abstand:k8.abst});
  await taste(q8,()=>__T.me().hp>40);st=await lage(q8);
  check(st.hp===st.max&&st.cash===440&&st.msg==='Geheilt! −60 Schrott','Taste E heilt: volle Lebenspunkte, 60 Schrott weg (1 Schrott je Lebenspunkt), Meldung „Geheilt! −60 Schrott“',st);
  // Gleich wieder getroffen: 10 s Pause, der Hinweis nennt die Wartezeit, E tut nichts
  await q8.evaluate(()=>{__T.me().hp=50;__T.G().rkMsg=null});
  tx=await heilTexte(q8);await taste(q8);st=await lage(q8);
  check(st.hp===50&&st.cash===440&&/^Heilen wieder in (9|10) s$/.test(st.msg||'')&&tx.some(x=>/^Heilen wieder in (9|10) s$/.test(x)),'Gleich danach: 10 s Pause – kein Heilen, kein Schrott weg, Hinweis „Heilen wieder in … s“',{...st,texte:tx});
  // Nach der Pause, aber zu wenig Schrott: Meldung, was fehlt
  await q8.evaluate(()=>{__T.rk.run(11*60,1/60);const me=__T.me();me.hp=50;me.cash=10;__T.G().rkMsg=null});
  tx=await heilTexte(q8);await taste(q8);st=await lage(q8);
  check(st.hp===50&&st.cash===10&&st.msg==='Zu wenig Schrott – noch 40 fehlen'&&tx.includes('Heilen · 50 Schrott – noch 40 fehlen'),'Zu wenig Schrott: kein Heilen, „Zu wenig Schrott – noch 40 fehlen“ (der Hinweis unten genauso)',{...st,texte:tx});
  // Nur leicht getroffen (95 von 100): Mindestpreis 20
  await anKern(q8,true,95,100);await taste(q8,()=>__T.me().hp>95);st=await lage(q8);
  check(st.hp===st.max&&st.cash===80,'Nur leicht getroffen (95 von 100): Heilen kostet mindestens 20 Schrott',st);
  // Volle Lebenspunkte: kein Hinweis; E kostet nichts und sagt, dass nichts zu heilen ist
  await q8.evaluate(()=>{__T.me().rkHealT=0;__T.G().rkMsg=null});tx=await heilTexte(q8);await taste(q8);st=await lage(q8);
  check(tx.length===0&&st.cash===80&&st.msg==='Deine Lebenspunkte sind schon voll','Volle Lebenspunkte: kein Hinweis, E kostet nichts („Deine Lebenspunkte sind schon voll“)',{...st,texte:tx});
  // Am Kern des Gegners: kein Heilen, kein Hinweis. Weil man dort schwer getroffen ist (40 von 100) und nicht am eigenen Kern steht, kommt einmal je Match ein Tipp.
  k8=await anKern(q8,false,40,500);await q8.evaluate(()=>{__T.me().rkHealT=0});
  const tipp=await bis(q8,()=>{const G=__T.G();return G.rkMsg&&G.rkMsg.txt},3000);await q8.evaluate(()=>{__T.G().rkMsg=null});
  tx=await heilTexte(q8);await q8.keyboard.press('KeyE');await q8.waitForTimeout(900);st=await lage(q8);
  check(st.hp===40&&st.cash===500&&tx.length===0,'Am Kern des Gegners: kein Heilen, kein Hinweis',{...st,texte:tx,abstand:k8.abst});
  check(tipp==='Tipp: Am eigenen Kern heilst du dich mit E – für Schrott'&&!st.msg,'Schwer getroffen und nicht am eigenen Kern: einmal je Match der Tipp „Am eigenen Kern heilst du dich mit E – für Schrott“',{tipp,danach:st.msg});
  // Bot verletzt an seinem Kern (30 von 100), mit Schrott: heilt sich selbst (70 Schrott)
  await anKern(q8,true,100,0);
  st=await q8.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),bot=G.players.find(q=>q.bot&&q!==me),s=R.sides[bot.rkS];
    bot.dummy=1;bot.bot.rkShop=0;bot.bot.diff='normal';bot.bot.ws=null;bot.alive=true;bot.x=s.sp[2][0];bot.y=s.sp[2][1];bot.vx=bot.vy=0;bot.z=0;bot.hp=30;bot.cash=1000;bot.cashF=-1e9;
    let n=0;__T.rk.run(8*60,1/60,()=>{n++;return bot.hp>=bot.st.maxHp});const r={hp:Math.round(bot.hp),max:bot.st.maxHp,cash:Math.round(bot.cash),s:+(n/60).toFixed(1)};bot.bot.rkShop=1e9;return r});
  check(st.hp===st.max&&st.cash===930,'Bot verletzt an seinem Kern (30 von 100) mit Schrott: heilt sich selbst (70 Schrott)',st);
  // Englisch
  await q8.evaluate(()=>{__T.lang('en');__T.me().rkHealT=0});await anKern(q8,true,40,500);tx=await heilTexte(q8);
  await taste(q8,()=>__T.me().hp>40);st=await lage(q8);await q8.evaluate(()=>{__T.me().hp=50});const tx2=await heilTexte(q8);
  await q8.evaluate(()=>__T.lang('de'));
  check(tx.includes('Heal · 60 scrap  [E]')&&st.msg==='Healed! −60 scrap'&&tx2.some(x=>/^Heal again in (9|10) s$/.test(x)),'Auf Englisch: „Heal · 60 scrap [E]“, „Healed! −60 scrap“, „Heal again in … s“',{texte:tx,msg:st.msg,danach:tx2});
  e13.push(...n8.errs);await n8.close();
  // Handy: Knopf HEILEN an der Stelle von KAUFEN (nur wenn Heilen geht), Antippen heilt
  const n9=await L.open({vp:{width:844,height:390},ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1}});await L.toMenu(n9);const q9=n9.p;
  await start(n9,1);await ruhe(q9);
  await anKern(q9,true,40,10);await q9.waitForTimeout(300);
  const ohne=await q9.evaluate(()=>__T.rk.Ws.Btn());
  await q9.evaluate(()=>{__T.me().cash=300});await q9.waitForTimeout(300);
  const kn=await q9.evaluate(()=>__T.rk.Ws.Btn());const ht=await heilTexte(q9);
  if(kn)await q9.touchscreen.tap(kn.x,kn.y);await bis(q9,()=>__T.me().hp>40,4000);
  st=await q9.evaluate(()=>{const me=__T.me();return{hp:Math.round(me.hp),max:me.st.maxHp,cash:Math.round(me.cash),danach:__T.rk.Ws.Btn()}});
  check(ohne===null&&!!kn&&!kn.ws&&ht.includes('HEILEN')&&ht.includes('Heilen · 60 Schrott')&&st.hp===st.max&&st.cash===240&&st.danach===null,
    'Handy: Mit genug Schrott erscheint am Kern der Knopf HEILEN (mit zu wenig nicht), Antippen heilt, danach ist der Knopf weg',{ohneSchrott:ohne,knopf:kn,texte:ht,...st});
  e13.push(...n9.errs);await n9.close()}

  console.log('\n14 · Neu in 0.35: Bots kaufen zuerst die Verteidigung und schießen öfter Raketen');
  const e14=[];{
  // Wunsch: „Erstmal Verteidigung kaufen, wie es Sinn macht, und öfter Raketen schießen, damit sie versuchen zu gewinnen.“
  // Der Bot steht still (er läuft nicht, sammelt nichts ein); er kauft nur. So hängt das Ergebnis nicht von Wegen und Kämpfen ab.
  const n10=await L.open({vp:{width:960,height:540}});await L.toMenu(n10);const q10=n10.p;
  check(await start(n10,1),'Start 1 gegen 1');await ruhe(q10);
  // Bot vorbereiten: Spielzeit T, Schrott, Bauwerke der Basis (Arten), kauft ab jetzt selbst
  const bot=(T,cash,bau)=>q10.evaluate(([T,cash,bau])=>{const G=__T.G(),R=G.rk,me=__T.me(),b=G.players.find(q=>q.bot&&q!==me),s=R.sides[b.rkS];
    for(const z of s.slots)if(z.b)__T.rk.HurtB(z.b,1e6,null);R.R=[];R.S=[];R.t=T;me.adm={god:true};me.dummy=1;me.cash=0;
    b.cash=1e5;for(const k of bau)__T.rk.Buy(b,k);b.cash=cash;Object.assign(b.bot,{diff:'normal',rkShop:0,rkGoal:null,rkGs:0,rkNx:0,ws:null,wsT:1e9});b.dummy=1;
    return s.slots.filter(z=>z.b).map(z=>z.b.ty)},[T,cash,bau]);
  // Was der Bot in n Sekunden kauft: Bauwerke in der Reihenfolge des Baus, gestartete Raketen (Art und Spielzeit)
  const kauf=(sek,halt)=>q10.evaluate(([sek,halt])=>{const G=__T.G(),R=G.rk,me=__T.me(),b=G.players.find(q=>q.bot&&q!==me),s=R.sides[b.rkS],seen=new Set(),rak=[],t0=G.time;
    __T.rk.run(sek*60,1/60,()=>{for(const r of R.R)if(r.s===s.i&&!seen.has(r.id)){seen.add(r.id);rak.push({ty:r.ty,t:Math.round(R.t)})}return halt==='rakete'?rak.length>0:halt?s.slots.filter(z=>z.b).length>=halt:false});
    const bau=s.slots.filter(z=>z.b).sort((a,c)=>a.b.born-c.b.born).map(z=>({ty:z.b.ty,t:Math.round(z.b.born-t0)}));b.bot.rkShop=1e9;
    return{bau,arten:bau.map(x=>x.ty).join(''),rak,cash:b.cash|0,T:Math.round(R.t)}},[sek,halt]);
  // a) Spielbeginn mit 300 Schrott: Geschützturm, dann Raketenabwehr, dann Schrottpresse (bis 0.34: Turm, Presse, Abwehr – die Abwehr kam zuletzt)
  await bot(0,300,[]);st=await kauf(150,3);
  check(st.arten==='013','Spielbeginn: Der Bot baut zuerst den Geschützturm, dann die Raketenabwehr, dann die Schrottpresse',st);
  check(!st.rak.length||st.rak[0].t>=st.bau[2].t,'Raketen erst, wenn diese drei stehen',st.rak);
  // b) Turm steht, eine Rakete fliegt heran, 320 Schrott: zuerst die Abwehr (bis 0.34 kaufte er die Presse)
  await bot(30,320,[0]);
  await q10.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),b=G.players.find(q=>q.bot&&q!==me);me.cash=150;__T.rk.Buy(me,5,b.rkS)});st=await kauf(5,2);
  check(st.arten==='01','Rakete im Anflug, noch keine Abwehr: Der Bot kauft zuerst die Raketenabwehr',st);
  // c) Basis voll ausgebaut, er spart seit 50 s auf ein Inferno (600) und hat 460: Er startet stattdessen einen Hammer (bis 0.34 sparte er weiter)
  await bot(200,460,[0,0,1,1,3,3]);await q10.evaluate(()=>{const G=__T.G(),me=__T.me(),b=G.players.find(q=>q.bot&&q!==me);b.bot.rkGoal=7;b.bot.rkGs=G.time-50});
  st=await kauf(6,'rakete');
  check(st.rak.length===1&&st.rak[0].ty===1&&st.cash<=20,'Spart der Bot zu lange (50 s auf ein Inferno), startet er die teuerste Rakete, die er bezahlen kann (Hammer)',st);
  // Gegenprobe: Er spart erst seit 10 s – dann wartet er noch
  await bot(200,460,[0,0,1,1,3,3]);await q10.evaluate(()=>{const G=__T.G(),me=__T.me(),b=G.players.find(q=>q.bot&&q!==me);b.bot.rkGoal=7;b.bot.rkGs=G.time-10});
  st=await kauf(6,'rakete');
  check(st.rak.length===0&&st.cash>=460,'Gegenprobe: Spart er erst seit 10 s, wartet er noch',st);
  // d) Waffenständer: Mit 500 Schrott und einer Rakete im Blick (Hammer, 450) geht der Bot nicht zum Ständer (bis 0.34 schon: 150 + 200 Rest reichten)
  const wsWahl=cash=>q10.evaluate(cash=>{const G=__T.G(),R=G.rk,me=__T.me(),b=G.players.find(q=>q.bot&&q!==me),s=R.sides[b.rkS];
    const q=G.map.rkWs.filter(z=>z.k===0).sort((a,c)=>Math.hypot(a.x-s.x,a.y-s.y)-Math.hypot(c.x-s.x,c.y-s.y))[0];b.x=q.x+150;b.y=q.y;b.vx=b.vy=0;b.cash=cash;b.bot.rkRole='def';b.bot.rkGoal=1;
    let n=0;for(let i=0;i<40;i++){b.bot.wsT=0;b.bot.ws=null;__T.rk.Ws.Bot(b,b.bot);if(b.bot.ws)n++}b.bot.ws=null;b.bot.wsT=1e9;return n},cash);
  await bot(200,0,[0,1,3]);
  const w500=await wsWahl(500),w1200=await wsWahl(1200);
  check(w500===0,'Waffenständer: Mit 500 Schrott und einem Hammer (450) im Blick geht der Bot nicht zum Ständer (40 Versuche)',{versuche:40,zumStaender:w500});
  check(w1200>=10,'Gegenprobe: Mit 1.200 Schrott geht er hin',{versuche:40,zumStaender:w1200});
  e14.push(...n10.errs);await n10.close()}
  const errs=[...t.errs,...gErrs,...h.errs,...es.errs,...n5.errs,...n6.errs,...n7.errs,...e13,...e14];if(errs.length)console.log('\n'+errs.slice(0,6).join('\n'));
  check(errs.length===0,'Keine JavaScript-Fehler',errs.slice(0,3));
  done()})();
