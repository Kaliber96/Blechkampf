// Raketenkrieg zu zweit (2 gegen 2: Gastgeber und Gast in einem Team gegen zwei Bots), zwei Spielfenster, eigener Vermittlungsserver.
// Prüft: Start bei beiden, Basen und Anzeige beim Gast, Kaufen und Raketen vom Gast aus (der Gastgeber rechnet), viele Raketen auf einmal
// (Paketgröße), Schaden an Basen kommt beim Gast an, Matchende bei beiden (mit Explosion beim Gast).
// Seit 0.22 beim Gast: Ausbau per Taste, Tarnkappe (unsichtbar, später Alarm), Kampfroboter (Alarm, 3D, Bewegung, Akku), Versorgungsabwurf (Ansage, Kiste, Einsammeln).
// Seit 0.22.1 beim Gast: Raketen-Einschlag mit dem neuen Explosions-Ton, ohne Granaten-Knall dazu.
// Seit 0.23: Alle starten mit dem Blaster (auch ein Gast mit anderer Arsenal-Waffe); der Gast kauft an Waffenständern mit E – der Gastgeber rechnet;
// nach dem Tod kommt der Gast mit dem Blaster zurück und bekommt den Hinweis dazu.
// Dazu mit neuen Fenstern: Gast verlässt ein 1 gegen 1 (seine Basis gibt auf), alle gegen alle (sind alle Menschen raus, endet das Match).
// Seit 0.24: Admin-Gast drückt „+100 Schrott“ – der Gastgeber bucht es, niemand bekommt eine Meldung; ohne Admin-Code bringt ein selbst gesetzter Zähler nichts.
// Seit 0.25 beim Gast: Funkturm (Farbe, Anzeige, Ansage), Brandfeld des Inferno, Magnet per Taste (der Gastgeber rechnet), Match-Bilanz am Endbildschirm.
// Seit 0.26 beim Gast: Rückmeldung zur eigenen Rakete („Hammer trifft: … Schaden“, „Spatz abgefangen!“) – Besitzer und Schaden kommen im Ereignis vom Gastgeber.
// Seit 0.28 beim Gast: „Abgeschossen!“ und +40 Schrott, wenn er eine Rakete herunterholt; ein Kauf, für den der Schrott nicht mehr reicht, heißt nicht „gebaut“; Magazine über 99 Schuss.
// Seit 0.35 beim Gast: Heilen am eigenen Kern mit E – der Gastgeber heilt und bucht ab, danach 10 s Pause (Abschnitt 3e). Mit 0.34 schlagen diese 3 Prüfungen fehl.
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
(async()=>{
  const PORT=9600+Math.floor(Math.random()*300),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  const mk=(nick,pid,https,xo)=>L.open({peer,https:!!https,ohneFangen:true,vp:{width:900,height:420},patch:s=>s.replace('window.__T={pub:','window.__T={SND,AU:()=>AU,mkB:(p,a,x,y)=>mkBullet(p,a,x,y),sideOf:p=>rkSideOf(p),pub:'),ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell',...(xo||{})})}});
  // Zwei neue Fenster: Lobby, Beitritt, Raketenkrieg in der gewünschten Aufstellung starten
  const paar=async(na,pa,nb,pb,rka,https,xo)=>{const H=await mk(na,pa,https,xo),C=await mk(nb,pb,https);await L.toMenu(H);await L.toMenu(C);
    await H.p.evaluate(()=>document.querySelector('#mpOnline').click());await H.p.waitForTimeout(300);await H.p.click('#mkLobby');const c=await wait(H.p,()=>__T.NET&&__T.NET.code);
    await C.p.evaluate(()=>document.querySelector('#mpOnline').click());await C.p.waitForTimeout(300);await C.p.fill('#code',c||'');await C.p.press('#code','Enter');
    await wait(C.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);await wait(H.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
    await H.p.evaluate(a=>{__T.opt.gm='rak';__T.opt.rka=a;__T.opt.team=0;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()},rka);
    const ok=!!await wait(H.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&!!G.rk},25000)&&!!await wait(C.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&!!G.rk&&!!G.rk.sides},25000);
    return{H,C,ok}};
  const A=await mk('Anna','aaaaaa3333'),B=await mk('Ben','bbbbbb4444');await L.toMenu(A);await L.toMenu(B);
  // Der Gast hat im Arsenal die LMG gekauft und ausgewählt – im Raketenkrieg zählt sie nicht (seit 0.23)
  await B.p.evaluate(()=>{const P=__T.PROG;P.wo=P.wo||{};P.wo.lmg={sight:[0],barrel:[0],mag:[0],grip:[0]};__T.opt.wpn='lmg'});

  console.log('\n1 · Lobby und Start (2 gegen 2)');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(!!code&&joined===code,'Gast tritt der Lobby bei',{code,joined});
  await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
  await A.p.evaluate(()=>{__T.opt.gm='rak';__T.opt.rka=2;__T.opt.team=0;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const hs=await wait(A.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&G.rk&&{n:G.players.length,sides:G.rk.sides.length,teams:G.teams,me:__T.me().rkS,gast:G.players.find(p=>p.remote).rkS,wp:G.players.map(p=>p.wp[0])}},25000);
  const cs=await wait(B.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&G.rk&&G.rk.sides&&{n:G.players.length,sides:G.rk.sides.length,teams:G.teams,me:__T.me().rkS,cash:__T.me().cash,pills:document.querySelectorAll('#hud .rkp:not(.rkt)').length,tw:!!document.querySelector('#hud .rkt'),knopf:getComputedStyle(document.querySelector('#rkB')).display!=='none',k3:__T.rk.K3(),wp:__T.me().wp[0],wm:__T.me().st.wm}},25000);
  check(hs&&hs.n===4&&hs.sides===2&&hs.teams&&hs.me===hs.gast,'Gastgeber: 2 gegen 2, Gast im eigenen Team',hs);
  check(cs&&cs.n===4&&cs.sides===2&&cs.teams&&cs.me===hs.me&&cs.cash>0,'Gast: gleiche Aufstellung, eigene Basis und Schrott vom Gastgeber',cs);
  check(cs&&cs.pills===2&&cs.tw&&cs.knopf&&cs.k3.on&&cs.k3.cores===2,'Gast: Anzeige der Basen und des Funkturms, Basis-Knopf, Kerne in 3D',cs);
  check(hs&&hs.wp.length===4&&hs.wp.every(w=>w===0)&&cs&&cs.wp===0&&cs.wm==='blaster','Alle starten mit dem Blaster – auch der Gast, der im Arsenal die LMG ausgewählt hat',{gastgeber:hs&&hs.wp,gast:cs&&[cs.wp,cs.wm]});

  console.log('\n2 · Der Gast kauft – der Gastgeber baut');
  // Bots kaufen in diesem Test nichts (sonst sind die Bauplätze unvorhersehbar belegt), Spieler bleiben am Leben
  const ruhe=()=>A.p.evaluate(()=>{const G=__T.G();for(const q of G.players){if(q.bot)q.bot.rkShop=1e9;q.hp=q.st.maxHp=1e5}});
  await ruhe();await A.p.evaluate(()=>{const G=__T.G(),R=G.rk;for(const s of R.sides)for(const z of s.slots)if(z.b)__T.rk.HurtB(z.b,1e6,null);for(const q of G.players)q.cash=q.remote?2000:0});
  await wait(B.p,()=>__T.me().cash>=1900,8000);
  await B.p.keyboard.press('KeyB');await B.p.waitForTimeout(300);await B.p.keyboard.press('Digit1');
  const bau=await wait(A.p,()=>{const G=__T.G(),R=G.rk,g=G.players.find(p=>p.remote),s=R.sides[g.rkS],b=s.slots.find(z=>z.b&&z.b.ty===0);return b&&{own:b.b.own,gast:g.i,cash:g.cash}},10000);
  check(bau&&bau.own===bau.gast&&bau.cash<=1760,'Taste 1 beim Gast: Geschützturm steht beim Gastgeber (gehört dem Gast, Schrott abgezogen)',bau);
  const sieht=await wait(B.p,()=>{const R=__T.G().rk,me=__T.me(),s=R.sides[me.rkS];return s.slots.some(z=>z.b&&z.b.ty===0)&&{cash:me.cash,k3:__T.rk.K3().bld,q:(__T.NET.rkq||[]).length}},8000);
  check(sieht&&sieht.k3>=1&&sieht.cash<=1760,'Gast sieht seinen Turm (auch in 3D) und den neuen Schrott-Stand',sieht);
  await B.p.waitForTimeout(800);
  const einmal=await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,g=G.players.find(p=>p.remote);return R.sides[g.rkS].slots.filter(z=>z.b).length});
  check(einmal===1,'Ein Tastendruck kauft genau einmal (auch wenn das Paket mehrfach ankommt)',{gebaeude:einmal});
  check(sieht&&sieht.q===0,'Gast: Kaufwunsch wurde bestätigt und ist erledigt',sieht);

  console.log('\n3 · Raketen vom Gast');
  // Ton beim Gast mitschreiben (seit 0.22.1): Der Einschlag spielt die große Raketen-Explosion, nicht zusätzlich den Granaten-Knall (Größe 300)
  await B.p.evaluate(()=>{const S=__T.SND,f=S.rkboom,g=S.boom;window.__rkx={log:[],f,g};S.rkboom=function(d,o){__rkx.log.push(o.kind);return f.apply(this,arguments)};
    S.boom=function(d,o){__rkx.log.push('boom'+Math.round(o&&o.size||0));return g.apply(this,arguments)}});
  await B.p.keyboard.press('Digit7');await B.p.waitForTimeout(150);await B.p.keyboard.press('KeyB');
  const rH=await wait(A.p,()=>{const G=__T.G(),R=G.rk,g=G.players.find(p=>p.remote);const r=R.R.find(q=>q.own===g.i);return r&&{ty:r.ty,to:r.to,von:r.s,gast:g.rkS}},10000);
  check(rH&&rH.ty===1&&rH.von===rH.gast&&rH.to!==rH.gast,'Taste 7 beim Gast: Hammer startet beim Gastgeber auf die gegnerische Basis',rH);
  const rC=await wait(B.p,()=>{const R=__T.G().rk;return R.R.length&&{n:R.R.length,k3:__T.rk.K3().rk,menu:__T.rk.MenuOn()}},8000);
  check(rC&&rC.n>=1&&rC.k3>=1,'Gast sieht die Rakete fliegen (auch in 3D)',rC);
  const silo=await B.p.evaluate(()=>{const k=__T.rk.K3(),me=__T.me();return{lt:k.lt[me.rkS],tore:k.silo[me.rkS],modell:k.teile[0]||0}});
  check(silo.lt!=null&&silo.lt!==-99&&silo.modell>=5,'Gast: Startablauf am eigenen Silo läuft, die Rakete ist ein Modell',silo);
  const hp0=await A.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote);return G.rk.sides.find(s=>s.i!==g.rkS).hp});
  const trf=await wait(A.p,h=>{const G=__T.G(),g=G.players.find(p=>p.remote),s=G.rk.sides.find(q=>q.i!==g.rkS);return s.hp<h&&!G.rk.R.length&&Math.round(s.hp)},20000,hp0);
  const trfC=await wait(B.p,h=>{const G=__T.G(),me=__T.me(),s=G.rk.sides.find(q=>q.i!==me.rkS);return s.hp<h&&Math.round(s.hp)},8000,hp0);
  check(trf&&trfC&&Math.abs(trf-trfC)<5,'Einschlag: Schaden an der gegnerischen Basis – beim Gast derselbe Stand',{gastgeber:trf,gast:trfC,vorher:hp0});
  await wait(B.p,()=>window.__rkx.log.includes('L'),4000);
  const tonC=await B.p.evaluate(()=>{const S=__T.SND,AU=__T.AU();S.rkboom=__rkx.f;S.boom=__rkx.g;return{ton:AU.ctx?AU.ctx.state:'kein Ton',log:__rkx.log.join(' ')}});
  check(tonC.log.split(' ').includes('L')&&!tonC.log.split(' ').includes('boom300'),'Gast hört beim Einschlag die große Raketen-Explosion, ohne Granaten-Knall',tonC);
  // Seit 0.26: Rückmeldung an den Schützen auch beim Gast – der Gastgeber schickt im Einschlag-Ereignis mit, wem die Rakete gehört und wie viel Schaden sie gemacht hat
  const fbC=await wait(B.p,()=>{const h=__T.G().rkHit;return h&&h.n>=1&&{txt:h.txt,n:h.n,x:h.x,dm:h.dm}},6000);
  check(fbC&&/^(Hammer trifft: [\d.]+ Schaden|Hammer hits: [\d,]+ damage)$/.test(fbC.txt)&&fbC.dm>=hp0-trf-1,'Gast: Treffermeldung für seinen Hammer mit dem Schaden vom Gastgeber',{...fbC,kernVerlust:Math.round(hp0-trf)});
  await B.p.evaluate(()=>{__T.G().rkHit=null});
  await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,g=G.players.find(p=>p.remote),fs=R.sides.find(s=>s.i!==g.rkS),fb=G.players.find(q=>q.rkS===fs.i);g.cash+=150;__T.rk.Buy(g,5,fs.i);
    const r=R.R.filter(q=>q.own===g.i).pop();r.hp=1;R.fs.push({rid:r.id,x:fs.x,y:fs.y,t:0,T:.1,s:fs.i,p:1,o:fb?fb.i:-1})});
  const fbX=await wait(B.p,()=>{const h=__T.G().rkHit;return h&&h.x>=1&&{txt:h.txt,n:h.n,x:h.x}},8000);
  check(fbX&&fbX.n===0&&/^(Spatz abgefangen!|Sparrow intercepted!)$/.test(fbX.txt),'Gast: eigene Rakete abgefangen – Meldung „Spatz abgefangen!“',fbX);

  console.log('\n3b · Neu in 0.22 beim Gast: Ausbau, Tarnkappe, Kampfroboter, Versorgungsabwurf');
  // Gegner-Bots stehen still (sie sollen den Abwurf nicht wegschnappen)
  await A.p.evaluate(()=>{const G=__T.G(),me=__T.me();for(const q of G.players)if(q.bot&&q.rkS!==me.rkS)q.dummy=1});
  // Ausbau: Mit drei Türmen baut Taste 1 beim Gast aus – der Gastgeber rechnet, der Gast sieht die Stufe
  await A.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote);g.cash=3000;__T.rk.Buy(g,0);__T.rk.Buy(g,0)});
  await wait(B.p,()=>{const R=__T.G().rk,me=__T.me();return R.sides[me.rkS].slots.filter(z=>z.b&&z.b.ty===0).length===3&&me.cash>=2400},8000);
  await B.p.keyboard.press('KeyB');await B.p.waitForTimeout(300);await B.p.keyboard.press('Digit1');await B.p.waitForTimeout(150);await B.p.keyboard.press('KeyB');
  const upH=await wait(A.p,()=>{const G=__T.G(),g=G.players.find(p=>p.remote),s=G.rk.sides[g.rkS];return __T.rk.Lv(s,0)===2&&{lv:2,cash:g.cash}},10000);
  const upC=await wait(B.p,()=>{const R=__T.G().rk,s=R.sides[__T.me().rkS],k=__T.rk.K3().lv;return __T.rk.Lv(s,0)===2&&k.filter(v=>v===2).length>=3&&{lv:2,k3:k}},8000);
  check(upH&&upC,'Taste 1 beim Gast mit 3 Türmen: Ausbau auf Stufe 2 beim Gastgeber, der Gast sieht die Stufe (auch am 3D-Modell)',{gastgeber:upH,gast:upC});
  // Tarnkappe auf unsere Basis: beim Gast kein Alarm, im Flug nicht zu sehen (kein Modell, keine Zielmarke); Alarm erst beim Entdecken
  await B.p.evaluate(()=>{__T.G().rkAl=null});
  await A.p.evaluate(()=>{const G=__T.G(),me=__T.me(),bot=G.players.find(p=>p.bot&&p.rkS!==me.rkS);bot.cash=500;__T.rk.Buy(bot,10,me.rkS)});
  const tC=await wait(B.p,()=>{const R=__T.G().rk,r=R.R.find(q=>q.ty===5);if(!r||r.t<.5)return null;const q=__T.rk.Pos(r,r.t).q,k=__T.rk.K3();return q<.7&&{q:+q.toFixed(2),al:__T.G().rkAl&&__T.G().rkAl.txt,sichtbar:k.dir.length,marken:k.mk}},10000);
  check(tC&&!tC.al&&tC.sichtbar===0&&tC.marken===0,'Gast: Tarnkappe auf die eigene Basis – kein Alarm, im Flug nicht zu sehen (keine Zielmarke)',tC);
  const tC2=await wait(B.p,()=>{const G=__T.G();return G.rkAl&&G.rkAl.txt==='TARNKAPPE ENTDECKT!'&&G.rkAl.txt},12000);
  check(tC2==='TARNKAPPE ENTDECKT!','Gast: Alarm „Tarnkappe entdeckt!“ erst kurz vor dem Einschlag',tC2);
  // Robo-Kapsel auf unsere Basis (Türme kurz aus): Gast sieht Alarm und 3 Kampfroboter, sie laufen; ist der Akku leer, sind sie auch beim Gast weg
  await wait(B.p,()=>!__T.G().rk.R.length,12000);await B.p.evaluate(()=>{__T.G().rkAl=null});
  await A.p.evaluate(()=>{const G=__T.G(),me=__T.me(),R=G.rk,bot=G.players.find(p=>p.bot&&p.rkS!==me.rkS);for(const z of R.sides[me.rkS].slots)if(z.b)z.b.cd=1e9;bot.cash=550;__T.rk.Buy(bot,11,me.rkS)});
  const rbC=await wait(B.p,()=>{const G=__T.G(),R=G.rk,n=(R.D||[]).length;return n===3&&__T.rk.K3().rb===3&&{n,k3:__T.rk.K3().rb,al:G.rkAl&&G.rkAl.txt}},15000);
  check(rbC&&rbC.al==='KAMPFROBOTER IN DEINER BASIS!','Gast: Robo-Kapsel landet – Alarm und 3 Kampfroboter (auch in 3D)',rbC);
  // Die Kapsel landet meist in Schussweite eines Bauwerks – dann bleiben die Roboter stehen und schießen. Damit sie laufen müssen,
  // setzt der Gastgeber sie ein Stück weiter vom Kern weg (auf freie Felder, außer Sichtweite unserer Spieler).
  const weg=await A.p.evaluate(()=>{const G=__T.G(),me=__T.me(),R=G.rk,s=R.sides[me.rkS],D=R.D||[],g=__T.grid();if(D.length!==3)return null;
    const frei=(x,y)=>{for(const[ox,oy]of[[0,0],[35,0],[-35,0],[0,35],[0,-35]]){const cx=Math.floor((x+ox)/g.CS),cy=Math.floor((y+oy)/g.CS);if(cx<0||cy<0||cx>=g.GW||cy>=g.GH||g.block[cy*g.GW+cx])return false}return true};
    const bw=s.slots.filter(z=>z.b).map(z=>[z.b.x,z.b.y]);
    // Mittelpunkt rund um den Kern suchen: alle drei Plätze frei, kein Bauwerk in Schussweite, unsere Spieler außer Sicht
    for(const dist of[700,800,620,900])for(let k=0;k<32;k++){const a=k/32*Math.PI*2,cx=s.x+Math.cos(a)*dist,cy=s.y+Math.sin(a)*dist;
      const P=[[cx,cy],[cx+60,cy],[cx,cy+60]];if(!P.every(q=>frei(q[0],q[1])))continue;
      if(P.some(q=>bw.some(b=>Math.hypot(b[0]-q[0],b[1]-q[1])<300)))continue;
      if(G.players.some(p=>p.rkS===me.rkS&&!p.gone&&P.some(q=>Math.hypot(p.x-q[0],p.y-q[1])<400)))continue;
      D.forEach((d,i)=>{d.x=P[i][0];d.y=P[i][1]});return{dist,winkel:k}}return null});
  await B.p.waitForTimeout(700);
  const p1=await B.p.evaluate(()=>(__T.G().rk.D||[]).map(d=>[Math.round(d.x),Math.round(d.y)]));await B.p.waitForTimeout(2500);
  const p2=await B.p.evaluate(()=>(__T.G().rk.D||[]).map(d=>[Math.round(d.x),Math.round(d.y)]));
  const pH=await A.p.evaluate(()=>(__T.G().rk.D||[]).map(d=>[Math.round(d.x),Math.round(d.y)]));
  check(!!weg&&p1.length===3&&p2.some((q,i)=>p1[i]&&Math.hypot(q[0]-p1[i][0],q[1]-p1[i][1])>20),'Gast: Kampfroboter laufen (vom Kern weg gesetzt, sie laufen zurück zu den Bauwerken)',{weg,vorher:p1,nachher:p2});
  check(pH.length===3&&p2.length===3&&pH.every((q,i)=>Math.hypot(q[0]-p2[i][0],q[1]-p2[i][1])<80),'Gast: Kampfroboter stehen dort, wo der Gastgeber sie hat',{gastgeber:pH,gast:p2});
  const wk0=await B.p.evaluate(()=>__T.rk.K3().wk);
  await A.p.evaluate(()=>{const G=__T.G(),me=__T.me(),R=G.rk;for(const d of R.D||[])d.t=Math.max(d.t,29.6);for(const z of R.sides[me.rkS].slots)if(z.b)z.b.cd=0});
  const rbE=await wait(B.p,()=>{const R=__T.G().rk;return!(R.D||[]).length&&__T.rk.K3().rb===0&&{wracks:__T.rk.K3().wk}},8000);
  check(rbE&&rbE.wracks>wk0,'Akku leer: Kampfroboter verschwinden auch beim Gast (Wracks bleiben liegen)',{vorher:wk0,nachher:rbE});
  // Versorgungsabwurf: beim Gast Ansage und Kiste am Fallschirm; der Gast schnappt ihn – der Gastgeber bucht den Schrott, beim Gast Meldung
  await B.p.evaluate(()=>{__T.G().annc=null});
  await A.p.evaluate(()=>{const R=__T.G().rk;R.aN=R.t});
  const dC=await wait(B.p,()=>{const G=__T.G(),A=G.rk.A;return A&&__T.rk.K3().dr&&{id:A.id,v:A.v,x:A.x,y:A.y,annc:G.annc&&G.annc.txt}},10000);
  check(dC&&dC.v===400&&dC.annc==='VERSORGUNGSABWURF!','Gast: Versorgungsabwurf erscheint mit Ansage und Kiste am Fallschirm',dC);
  await A.p.evaluate(()=>{const A=__T.G().rk.A;if(A)A.t=Math.max(A.t,A.T-.2)});
  const c0=await A.p.evaluate(()=>__T.G().players.find(p=>p.remote).cash);
  // Online bestimmt der Gastgeber, wo jeder steht: Der Gast wird dort neben die Kiste gesetzt (nur am Gast-Gerät versetzt, käme es beim Gastgeber nie an)
  await A.p.evaluate(d=>{const g=__T.G().players.find(p=>p.remote);g.x=d.x+20;g.y=d.y;g.z=0;g.vx=g.vy=0},dC||{x:0,y:0});
  const dH=await wait(A.p,c=>{const G=__T.G(),g=G.players.find(p=>p.remote);return!G.rk.A&&g.cash-c>=400&&{plus:g.cash-c}},10000,c0);
  const dC2=await wait(B.p,()=>{const G=__T.G();return!G.rk.A&&!__T.rk.K3().dr&&G.rkMsg&&G.rkMsg.txt==='Versorgungsabwurf geschnappt!'&&{msg:G.rkMsg.txt}},8000);
  check(dH&&dH.plus>=400&&dH.plus<=440,'Gast schnappt den Abwurf: +400 Schrott, vom Gastgeber gebucht',dH);
  check(!!dC2,'Gast: Meldung „Versorgungsabwurf geschnappt!“, Kiste verschwindet',dC2);
  await A.p.evaluate(()=>{const R=__T.G().rk;R.aN=1e9});

  console.log('\n3c · Neu in 0.23 beim Gast: Waffenständer');
  // Der Gastgeber stellt den Gast neben den AK-47-Ständer (online bestimmt der Gastgeber, wo jeder steht) und gibt ihm 1000 Schrott; der Gast drückt E
  const wsQ=await A.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote),q=G.map.rkWs.find(z=>z.k===2);g.cash=1000;g.x=q.x-30;g.y=q.y;g.z=0;g.vx=g.vy=0;return{i:q.i,x:q.x,y:q.y}});
  const da=await wait(B.p,q=>{const me=__T.me();return Math.hypot(me.x-q.x,me.y-q.y)<80&&me.cash>=950&&{d:Math.round(Math.hypot(me.x-q.x,me.y-q.y))}},8000,wsQ);
  await B.p.keyboard.press('KeyE');
  const wsH=await wait(A.p,()=>{const g=__T.G().players.find(p=>p.remote);return g.wp[0]===4&&{wp:g.wp[0],cash:Math.round(g.cash),mag:g.ammo===g.st.mag}},8000);
  const wsC=await wait(B.p,()=>{const me=__T.me(),G=__T.G();return me.wp[0]===4&&G.rkMsg&&G.rkMsg.txt==='AK-47 gekauft!'&&{wp:me.wp[0],wm:me.st.wm,msg:G.rkMsg.txt,blitz:!!(G.rkWsT&&Object.keys(G.rkWsT).length)}},8000);
  check(!!da&&wsH&&wsH.cash>=700&&wsH.cash<=740&&wsH.mag,'Taste E beim Gast: Der Gastgeber verkauft ihm die AK-47 (300 Schrott weg, volles Magazin)',{da,gastgeber:wsH});
  check(wsC&&wsC.wm==='ak'&&wsC.blitz,'Gast hält die AK-47 (auch in der Hand) und bekommt die Meldung „AK-47 gekauft!“',wsC);
  // Zu wenig Schrott am LMG-Ständer: Der Gast sagt es gleich selbst, der Gastgeber verkauft nichts
  const wsQ2=await A.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote),q=G.map.rkWs.find(z=>z.k===5);g.cash=50;g.x=q.x-30;g.y=q.y;g.z=0;g.vx=g.vy=0;return{x:q.x,y:q.y}});
  await wait(B.p,q=>{const me=__T.me();return Math.hypot(me.x-q.x,me.y-q.y)<80&&me.cash<100},8000,wsQ2);
  await B.p.evaluate(()=>{__T.G().rkMsg=null});await B.p.keyboard.press('KeyE');
  const wsC2=await wait(B.p,()=>{const G=__T.G();return G.rkMsg&&/^Zu wenig Schrott – noch \d+ fehlen$/.test(G.rkMsg.txt)&&G.rkMsg.txt},4000);
  await B.p.waitForTimeout(800);
  const wsH2=await A.p.evaluate(()=>{const g=__T.G().players.find(p=>p.remote);return{wp:g.wp[0],cash:Math.round(g.cash)}});
  check(!!wsC2&&wsH2.wp===4&&wsH2.cash<100,'Zu wenig Schrott: Der Gast sieht sofort „Zu wenig Schrott – noch … fehlen“, der Gastgeber verkauft nichts',{gast:wsC2,gastgeber:wsH2});
  // Ein Bot erwischt den Gast: Die gekaufte AK-47 ist weg, er kommt mit dem Blaster zurück und bekommt den Hinweis dazu (Ereignis 35 vom Gastgeber)
  await B.p.evaluate(()=>{__T.G().rkMsg=null});
  await A.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote),b=G.players.find(p=>p.bot);__T.rk.Ws.Kill(g,b)});
  const tdH=await wait(A.p,()=>{const g=__T.G().players.find(p=>p.remote);return g.alive&&{wp:g.wp[0],mag:g.ammo===g.st.mag}},15000);
  const tdC=await wait(B.p,()=>{const me=__T.me(),G=__T.G();return me.alive&&me.wp[0]===0&&G.rkMsg&&/^Wieder mit dem Blaster/.test(G.rkMsg.txt)&&{wp:me.wp[0],wm:me.st.wm,msg:G.rkMsg.txt}},15000);
  check(tdH&&tdH.wp===0&&tdH.mag&&tdC&&tdC.wm==='blaster','Gast stirbt: Er kommt mit dem Blaster zurück und bekommt den Hinweis „Wieder mit dem Blaster …“',{gastgeber:tdH,gast:tdC});

  console.log('\n3e · Neu in 0.35 beim Gast: Heilen am eigenen Kern');
  // Das Schrott-Einkommen des Gasts ist dabei angehalten (cashF sehr klein), damit die Beträge genau stimmen
  // Der Gastgeber stellt den Gast vor den Kern seiner Basis, verletzt (40 von 100), mit 500 Schrott; der Gast drückt E – der Gastgeber heilt und bucht 60 Schrott ab
  const hlQ=await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,g=G.players.find(p=>p.remote),sp=R.sides[g.rkS].sp[2];g.cash=500;g.cashF=-1e9;g.hp=40;g.rkHealT=0;g.x=sp[0];g.y=sp[1];g.z=0;g.vx=g.vy=0;return{x:sp[0],y:sp[1]}});
  const hda=await wait(B.p,q=>{const me=__T.me();return Math.hypot(me.x-q.x,me.y-q.y)<80&&me.cash>=450&&me.hp<=45&&{d:Math.round(Math.hypot(me.x-q.x,me.y-q.y)),hp:Math.round(me.hp)}},8000,hlQ);
  await B.p.evaluate(()=>{__T.G().rkMsg=null});await B.p.keyboard.press('KeyE');
  const hlH=await wait(A.p,()=>{const g=__T.G().players.find(p=>p.remote);return g.hp>=g.st.maxHp&&{hp:Math.round(g.hp),cash:Math.round(g.cash)}},8000);
  const hlC=await wait(B.p,()=>{const me=__T.me(),G=__T.G();return me.hp>=me.st.maxHp&&G.rkMsg&&G.rkMsg.txt==='Geheilt! −60 Schrott'&&{hp:Math.round(me.hp),msg:G.rkMsg.txt,cash:Math.round(me.cash)}},8000);
  check(!!hda&&hlH&&hlH.cash===440,'Taste E beim Gast am eigenen Kern: Der Gastgeber heilt ihn (volle Lebenspunkte, 60 Schrott weg)',{da:hda,gastgeber:hlH});
  check(hlC&&hlC.cash===440,'Der Gast hat volle Lebenspunkte und bekommt die Meldung „Geheilt! −60 Schrott“',hlC);
  // Gleich wieder getroffen: Pause – der Gast sagt es selbst, der Gastgeber heilt nicht
  await A.p.evaluate(()=>{const g=__T.G().players.find(p=>p.remote);g.hp=50});
  await wait(B.p,()=>__T.me().hp<=55,8000);await B.p.evaluate(()=>{__T.G().rkMsg=null});await B.p.keyboard.press('KeyE');
  const hlC2=await wait(B.p,()=>{const G=__T.G();return G.rkMsg&&/^Heilen wieder in \d+ s$/.test(G.rkMsg.txt)&&G.rkMsg.txt},4000);
  await B.p.waitForTimeout(800);
  const hlH2=await A.p.evaluate(()=>{const g=__T.G().players.find(p=>p.remote);return{hp:Math.round(g.hp),cash:Math.round(g.cash)}});
  check(!!hlC2&&hlH2.hp===50&&hlH2.cash===440,'Gleich danach: Der Gast sieht „Heilen wieder in … s“, der Gastgeber heilt nicht',{gast:hlC2,gastgeber:hlH2});
  await ruhe();

  console.log('\n3d · Neu in 0.25 beim Gast: Funkturm, Inferno, Magnet');
  // Bots stehen still und weit weg; der Gastgeber stellt sich allein in den Funkturm-Kreis
  await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me();R.R=[];R.D=[];for(const q of G.players)if(q.bot){q.dummy=1;q.x=700+q.i*60;q.y=700}me.x=3500+200;me.y=2187;me.vx=me.vy=0});
  const twC=await wait(B.p,()=>{const G=__T.G(),R=G.rk,me=__T.me(),b=document.querySelector('#hud .rkt b');return R.tw&&R.tw.o===me.rkS&&{o:R.tw.o,pill:b&&b.textContent,annc:G.annc&&G.annc.txt}},15000);
  check(twC&&twC.pill&&twC.pill!=='–'&&twC.annc==='FUNKTURM EINGENOMMEN!','Gastgeber nimmt den Funkturm ein: Der Gast sieht den Turm in seiner Farbe, die Anzeige und die Ansage',twC);
  await A.p.evaluate(()=>{const me=__T.me();me.x=900;me.y=900});
  // Inferno vom Gastgeber mitten auf die gegnerische Basis: Der Gast sieht das Brandfeld
  await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),f=R.sides.find(s=>s.i!==me.rkS);for(const z of f.slots)if(z.b)__T.rk.HurtB(z.b,1e6,null);me.cash=600;__T.rk.Buy(me,12,f.i);const r=R.R[R.R.length-1];r.x1=f.x;r.y1=f.y});
  const fC=await wait(B.p,()=>{const R=__T.G().rk;return R.F&&R.F.length&&{n:R.F.length,r:R.F[0].r,rest:Math.round(R.F[0].T-R.F[0].t)}},15000);
  check(fC&&fC.n===1&&fC.r===340&&fC.rest>=8,'Inferno des Gastgebers: Der Gast sieht das Brandfeld (Radius 340, gut 10 s)',fC);
  // Magnet vom Gast (Taste rechts neben Ü): Der Gastgeber rechnet, der Gast bekommt den Schrott und die Meldung
  await A.p.evaluate(()=>{const G=__T.G();for(const q of G.players){if(q.remote)q.cash=400;else if(q.bot&&q.rkS!==__T.me().rkS)q.cash=1000}});
  await wait(B.p,()=>__T.me().cash>=400,8000);const mc0=await B.p.evaluate(()=>__T.me().cash);
  await B.p.keyboard.press('KeyB');await B.p.waitForTimeout(300);await B.p.keyboard.press('BracketRight');await B.p.waitForTimeout(300);await B.p.keyboard.press('KeyB');
  const mH=await wait(A.p,()=>{const R=__T.G().rk;return R.R.some(r=>__T.rk.RKR[r.ty].id==='magnet')&&{ok:1}},8000);
  const mC=await wait(B.p,()=>{const G=__T.G();return G.rkMsg&&/^Magnet: \+/.test(G.rkMsg.txt)&&{msg:G.rkMsg.txt,cash:__T.me().cash}},15000);
  check(mH&&mC&&mC.cash>=500,'Gast startet einen Magneten: Der Gastgeber rechnet, der Gast bekommt den geklauten Schrott und die Meldung',{start:!!mH,vorher:mc0,...(mC||{})});
  await A.p.evaluate(()=>{const G=__T.G();for(const q of G.players)if(q.bot)q.dummy=0});

  console.log('\n4 · Viele Raketen auf einmal (Paketgröße)');
  const viel=await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),f=R.sides.find(s=>s.i!==me.rkS),bot=G.players.find(p=>p.bot&&p.rkS===f.i);
    for(const[p,k,to]of[[me,7,f.i],[me,7,f.i],[me,7,f.i],[bot,7,me.rkS],[bot,9,me.rkS],[me,9,f.i]]){p.cash=2000;__T.rk.Buy(p,k,to)}return R.R.length});
  await A.p.waitForTimeout(2500);
  const vC=await B.p.evaluate(()=>{const R=__T.G().rk;return{n:R.R.length,k3:__T.rk.K3().rk}});
  const vH=await A.p.evaluate(()=>__T.G().rk.R.length);
  check(viel>=24&&vC.n>=10,'Über 20 Raketen gleichzeitig: Der Gast sieht weiterhin Raketen fliegen',{gastgeber:vH,gast:vC});
  const lebt=await wait(B.p,()=>__T.G().state==='play'&&__T.NET&&__T.NET.role==='client',3000);
  check(!!lebt,'Verbindung bleibt stehen',lebt);

  console.log('\n5 · Matchende bei beiden');
  await A.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),f=R.sides.find(s=>s.i!==me.rkS);__T.rk.HurtCore(f,1e6,me)});
  const endH=await wait(A.p,()=>__T.G().state==='over'||__T.G().state==='end'?{w:__T.G().winTeam}:null,8000);
  const endC=await wait(B.p,()=>document.querySelector('#end').classList.contains('on')&&document.querySelector('#endT').textContent,12000);
  check(endH&&endH.w===hs.me,'Gastgeber: Basis zerstört, unser Team gewinnt',endH);
  check(endC&&/gewinnt/.test(endC)&&/Basis zerstört/.test(endC),'Gast: Ergebnis mit „Basis zerstört“',endC);
  // Beim Matchende leert der Gastgeber seine Ereignisliste – die Explosion des letzten Kerns muss beim Gast trotzdem kommen
  const fx=await B.p.evaluate(()=>{const R=__T.G().rk,s=R&&R.sides.find(q=>q.out);return{fxd:s?s.fxd|0:-1}});
  check(fx.fxd===1,'Gast sieht die Explosion des zerstörten Kerns, auch wenn das Match damit endet',fx);
  // Match-Bilanz (seit 0.25): Der Gast bekommt die Zahlen vom Gastgeber – auch seinen eigenen Magneten
  const bil=await wait(B.p,()=>{const e=document.querySelector('#endRk'),me=__T.me();return e&&e.querySelectorAll('tbody tr').length&&me.rkSt&&{zeilen:e.querySelectorAll('tbody tr').length,titel:e.querySelector('h3').textContent,gestartet:me.rkSt.rl,schrott:me.rkSt.sc}},8000);
  check(bil&&bil.zeilen===4&&bil.titel==='Match-Bilanz'&&bil.gestartet>=1&&bil.schrott>=500,'Gast: Match-Bilanz mit allen 4 Spielern, seine Rakete und sein Schrott zählen mit',bil);
  const errs=[...A.errs,...B.errs];await A.close();await B.close();

  console.log('\n6 · Gast verlässt ein 1 gegen 1: seine Basis gibt auf');
  {const{H,C,ok}=await paar('Hanna','hhhhhh5555','Carl','cccccc6666',1);
   const gs=await H.p.evaluate(()=>{const G=__T.G();return{n:G.players.length,gast:G.players.find(p=>p.remote).rkS,ich:__T.me().rkS}});
   check(ok&&gs.n===2&&gs.gast!==gs.ich,'1 gegen 1 online: Gastgeber und Gast mit je einer Basis',gs);
   await C.p.evaluate(()=>document.querySelector('#quit').click());
   const e=await wait(H.p,g=>{const G=__T.G(),R=G.rk;return!!R&&R.sides[g].out&&(G.state==='over'||G.state==='end')&&{sieger:G.rw&&G.rw.tag,state:G.state}},20000,gs.gast);
   check(!!e&&e.sieger==='DU','Gast verlässt das Match: Seine Basis gibt auf, der Gastgeber gewinnt',e);
   errs.push(...H.errs,...C.errs);await H.close();await C.close()}

  console.log('\n7 · Alle gegen alle online: Sind alle Menschen raus, endet das Match');
  {const{H,C,ok}=await paar('Ida','iiiiii7777','Jan','jjjjjj8888',4);
   check(ok,'Alle gegen alle online startet bei beiden');
   const r=await H.p.evaluate(()=>{const G=__T.G(),R=G.rk,me=__T.me(),g=G.players.find(p=>p.remote);for(const q of G.players)if(q.bot)q.bot.rkShop=1e9;
     __T.rk.HurtCore(R.sides[me.rkS],1e6,null);const a={state:G.state,raus:R.sides.filter(s=>s.out).length};
     __T.rk.HurtCore(R.sides[g.rkS],1e6,null);return{...a,state2:G.state,raus2:R.sides.filter(s=>s.out).length,stehen:R.sides.filter(s=>!s.out).length}});
   check(r.state==='play'&&r.raus===1,'Eigene Basis fällt, der Gast ist noch drin: Das Match geht weiter',r);
   check(r.state2==='over'&&r.raus2===2&&r.stehen===2,'Auch die Basis des Gastes fällt: Das Match endet, obwohl noch zwei Bot-Basen stehen',r);
   const endC=await wait(C.p,()=>document.querySelector('#end').classList.contains('on')&&document.querySelector('#endT').textContent,12000);
   check(!!endC,'Gast bekommt das Ergebnis',endC);
   errs.push(...H.errs,...C.errs);await H.close();await C.close()}

  console.log('\n8 · Admin-Gast: +100 Schrott (seit 0.24) – nur für ihn, ohne Meldung');
  // Der Gastgeber hat im Einzelspiel ganz andere Raketenkrieg-Einstellungen gewählt – online gelten sie nicht
  {const{H,C,ok}=await paar('Kai','kkkkkk9999','Lea','llllll1010',1,true,{rks:4,rkn:5,rkt:8,rkc:2000,rkh:50});
   check(ok,'1 gegen 1 online (gesicherte Seite, nötig für Admin) startet bei beiden');
   const fest=await H.p.evaluate(()=>{const G=__T.G(),R=G.rk;return{rlim:G.rlim,n:R.n,spieler:G.players.length,mhp:R.sides.map(s=>s.mhp),gast:Math.round(G.players.find(p=>p.remote).cash)}});
   check(fest.rlim===720&&fest.n===2&&fest.spieler===2&&fest.mhp.every(v=>v===4000)&&fest.gast<600,'Online gelten die Einzelspiel-Einstellungen nicht: 1 gegen 1 aus der Lobby, 12 Minuten, 300 Start-Schrott, normales Basis-Leben',fest);
   await H.p.evaluate(()=>{for(const q of __T.G().players)if(q.bot){q.dummy=1;q.bot.rkShop=1e9}});
   const geld=()=>H.p.evaluate(()=>__T.G().players.find(p=>p.remote).cash);
   // Ohne Admin-Code: Der Gast setzt den Zähler selbst hoch – beim Gastgeber kommt nichts an
   let c0=await geld(),t0=Date.now();await C.p.evaluate(()=>{__T.NET.sc=5;__T.NET.r.presence({sc:5})});await C.p.waitForTimeout(2000);let c1=await geld();
   check(c1-c0<100,'Ohne Admin-Code: Ein selbst gesetzter Zähler bringt keinen Schrott',{vorher:Math.round(c0),nachher:Math.round(c1),sek:(Date.now()-t0)/1000});
   const frei=await L.code(C,L.ADM);check(/freigeschaltet/.test(frei),'Gast schaltet Admin frei (Test-Code der Test-Kopie)',frei.slice(0,40));
   const f0=await H.p.evaluate(()=>__T.G().feed.length),g0=await C.p.evaluate(()=>__T.G().feed.length);
   c0=await geld();t0=Date.now();
   const knopf=await C.p.evaluate(()=>{__T.openAdm();const v=getComputedStyle(document.querySelector('#admRk')).display;const b=document.querySelector('#admScr');b.click();b.click();document.querySelector('#admDone').click();return v});
   const c2=await wait(H.p,c=>{const g=__T.G().players.find(p=>p.remote);return g.cash-c>=200&&g.cash},20000,c0),sek=(Date.now()-t0)/1000;
   check(knopf!=='none'&&!!c2&&c2-c0<200+6*sek+40,'Admin-Gast drückt zweimal „+100 Schrott“: Der Gastgeber bucht 200 Schrott dazu',{knopf,vorher:Math.round(c0),nachher:Math.round(c2||0),sek});
   const cg=await wait(C.p,c=>__T.me().cash>=c&&__T.me().cash,10000,c2-20);
   check(!!cg,'Der Gast sieht seinen neuen Schrott',{gast:Math.round(cg||0)});
   const still=await H.p.evaluate(f0=>{const G=__T.G(),t=document.querySelector('#toast');return{feed:G.feed.length-f0,toast:t.classList.contains('on')?t.textContent:'',ansage:(G.rkMsg&&G.rkMsg.txt)||''}},f0);
   const stillG=await C.p.evaluate(g0=>__T.G().feed.length-g0,g0);
   check(still.feed===0&&stillG===0&&!/Schrott/.test(still.toast+still.ansage),'Der Gastgeber bekommt keine Meldung, im Verlauf steht nichts',{...still,feedGast:stillG});
   await L.code(C,'AUS');errs.push(...H.errs,...C.errs);await H.close();await C.close()}

  console.log('\n9 · Seit 0.28 beim Gast: eigene Abschüsse, ehrliche Kaufbestätigung, große Magazine');
  {const{H,C,ok}=await paar('Mia','mmmmmm1212','Nils','nnnnnn1313',1);
   check(ok,'1 gegen 1 online startet bei beiden');
   await H.p.evaluate(()=>{for(const q of __T.G().players)if(q.bot)q.bot.rkShop=1e9});
   // Zwei Käufe kurz hintereinander, der Schrott reicht nur für den ersten: Der Gast darf für den zweiten kein „gebaut“ lesen (bis 0.27 stand dort „Geschützturm gebaut“)
   await H.p.evaluate(()=>{const g=__T.G().players.find(p=>p.remote);g.cash=300});
   await wait(C.p,()=>{const c=__T.me().cash;return c>=300&&c<540},8000);
   const kauf=await C.p.evaluate(()=>{const c0=__T.me().cash,B=__T.rk.RKB;__T.rk.BuyLocal(1);const m1=__T.G().rkMsg&&__T.G().rkMsg.txt;__T.rk.BuyLocal(0);const m2=__T.G().rkMsg&&__T.G().rkMsg.txt;return{m1,m2,fehlt:B[0].p-(c0-B[1].p)}});
   await C.p.waitForTimeout(2500);
   const gebaut=await H.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote),s=G.rk.sides[__T.sideOf(g)];return s.slots.filter(q=>q.b).map(q=>__T.rk.RKB[q.b.ty].n)});
   const spaeter=await C.p.evaluate(()=>__T.G().rkMsg&&__T.G().rkMsg.txt);
   check(/gebaut/.test(kauf.m1||'')&&!/gebaut/.test(kauf.m2||'')&&!/gebaut/.test(spaeter||'')&&gebaut.length===1,'Zweiter Kauf ohne genug Schrott: Der Gast liest kein „gebaut“, der Gastgeber baut nur den ersten',{...kauf,spaeter,gebaut});
   check(kauf.m2==='Zu wenig Schrott – noch '+kauf.fehlt+' fehlen','Die Meldung nennt den Betrag, der nach dem ersten Kauf fehlt',kauf);
   // Der Gast holt eine Rakete des Gastgebers herunter: Er sieht „Abgeschossen!“ und „+40“ (bis 0.27 nur der Gastgeber)
   const r=await H.p.evaluate(async()=>{const G=__T.G(),R=G.rk,me=__T.me(),g=G.players.find(p=>p.remote);me.cash=2000;const why=__T.rk.Buy(me,5,null);
     let q=null;for(let i=0;i<60&&!q;i++){await new Promise(z=>setTimeout(z,100));q=R.R.find(o=>!o.dead&&o.s===__T.sideOf(me)&&o.t>.6)}
     if(!q)return{fehlt:'keine Rakete',why};const P=__T.rk.Pos(q,q.t),b=__T.mkB(g,0,P.x,P.y);b.h=P.h;b.vx=b.vy=b.vh=0;G.bullets.push(b);
     await new Promise(z=>setTimeout(z,600));return{raketeWeg:!!q.dead}});
   const sieht=await wait(C.p,()=>{const G=__T.G(),tx=G.texts.map(x=>String(x.t));return(tx.some(s=>/Abgeschossen/.test(s))||(G.rkPop&&G.rkPop.v===40))&&{texte:tx.slice(-4),pop:G.rkPop&&G.rkPop.v}},4000);
   check(r.raketeWeg&&!!sieht,'Gast holt eine Rakete herunter: Er sieht „Abgeschossen!“ bzw. „+40“',{...r,gast:sieht});
   // LMG mit Trommelmagazin (über 99 Schuss): Der Gast sieht die echte Magazingröße (bis 0.27 „102 / 99“)
   const lmg=await H.p.evaluate(()=>{const G=__T.G(),g=G.players.find(p=>p.remote),wi=__T.sk.WPN.findIndex(w=>w.id==='lmg');for(let m=1;m<=4;m++){__T.setWp(g,[wi,0,0,m,0,0,0,0]);if(g.st.mag>99)return{mag:g.st.mag,stufe:m}}return{mag:g.st.mag}});
   const gm=await wait(C.p,m=>__T.me().st.mag===m&&{mag:__T.me().st.mag,schuss:__T.me().ammo},6000,lmg.mag);
   check(lmg.mag>99&&!!gm,'Magazin über 99 Schuss: Der Gast sieht dieselbe Magazingröße wie der Gastgeber',{gastgeber:lmg,gast:gm});
   errs.push(...H.errs,...C.errs);await H.close();await C.close()}

  if(errs.length)console.log('\n'+errs.slice(0,6).join('\n'));
  check(errs.length===0,'keine Fehlermeldungen bei Gastgeber und Gast (alle Fenster)',errs.slice(0,3));
  try{srv.close&&srv.close()}catch(e){}
  setTimeout(()=>done(),300)
})().catch(e=>{console.error(e);process.exit(1)});
