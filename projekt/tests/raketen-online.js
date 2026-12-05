// Raketenkrieg zu zweit (2 gegen 2: Gastgeber und Gast in einem Team gegen zwei Bots), zwei Spielfenster, eigener Vermittlungsserver.
// Prüft: Start bei beiden, Basen und Anzeige beim Gast, Kaufen und Raketen vom Gast aus (der Gastgeber rechnet), viele Raketen auf einmal
// (Paketgröße), Schaden an Basen kommt beim Gast an, Matchende bei beiden (mit Explosion beim Gast).
// Dazu mit neuen Fenstern: Gast verlässt ein 1 gegen 1 (seine Basis gibt auf), alle gegen alle (sind alle Menschen raus, endet das Match).
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
(async()=>{
  const PORT=9600+Math.floor(Math.random()*300),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  const mk=(nick,pid)=>L.open({peer,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  // Zwei neue Fenster: Lobby, Beitritt, Raketenkrieg in der gewünschten Aufstellung starten
  const paar=async(na,pa,nb,pb,rka)=>{const H=await mk(na,pa),C=await mk(nb,pb);await L.toMenu(H);await L.toMenu(C);
    await H.p.evaluate(()=>document.querySelector('#mpOnline').click());await H.p.waitForTimeout(300);await H.p.click('#mkLobby');const c=await wait(H.p,()=>__T.NET&&__T.NET.code);
    await C.p.evaluate(()=>document.querySelector('#mpOnline').click());await C.p.waitForTimeout(300);await C.p.fill('#code',c||'');await C.p.press('#code','Enter');
    await wait(C.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);await wait(H.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
    await H.p.evaluate(a=>{__T.opt.gm='rak';__T.opt.rka=a;__T.opt.team=0;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()},rka);
    const ok=!!await wait(H.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&!!G.rk},25000)&&!!await wait(C.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&!!G.rk&&!!G.rk.sides},25000);
    return{H,C,ok}};
  const A=await mk('Anna','aaaaaa3333'),B=await mk('Ben','bbbbbb4444');await L.toMenu(A);await L.toMenu(B);

  console.log('\n1 · Lobby und Start (2 gegen 2)');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(!!code&&joined===code,'Gast tritt der Lobby bei',{code,joined});
  await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
  await A.p.evaluate(()=>{__T.opt.gm='rak';__T.opt.rka=2;__T.opt.team=0;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const hs=await wait(A.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&G.rk&&{n:G.players.length,sides:G.rk.sides.length,teams:G.teams,me:__T.me().rkS,gast:G.players.find(p=>p.remote).rkS}},25000);
  const cs=await wait(B.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&G.rk&&G.rk.sides&&{n:G.players.length,sides:G.rk.sides.length,teams:G.teams,me:__T.me().rkS,cash:__T.me().cash,pills:document.querySelectorAll('#hud .rkp').length,knopf:getComputedStyle(document.querySelector('#rkB')).display!=='none',k3:__T.rk.K3()}},25000);
  check(hs&&hs.n===4&&hs.sides===2&&hs.teams&&hs.me===hs.gast,'Gastgeber: 2 gegen 2, Gast im eigenen Team',hs);
  check(cs&&cs.n===4&&cs.sides===2&&cs.teams&&cs.me===hs.me&&cs.cash>0,'Gast: gleiche Aufstellung, eigene Basis und Schrott vom Gastgeber',cs);
  check(cs&&cs.pills===2&&cs.knopf&&cs.k3.on&&cs.k3.cores===2,'Gast: Anzeige der Basen, Basis-Knopf, Kerne in 3D',cs);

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

  if(errs.length)console.log('\n'+errs.slice(0,6).join('\n'));
  check(errs.length===0,'keine Fehlermeldungen bei Gastgeber und Gast (alle Fenster)',errs.slice(0,3));
  try{srv.close&&srv.close()}catch(e){}
  setTimeout(()=>done(),300)
})().catch(e=>{console.error(e);process.exit(1)});
