// Seit 0.37: (1) Matchlänge im Mehrspieler per Schieberegler bis 20 Minuten – Raketenkrieg, Blitz, Deathmatch, Team-Deathmatch, Gun Game.
//   Gastgeber stellt ein, das Match läuft bei Gastgeber und Gast so lange.
// (2) Admin-Menü mit 7 neuen Kräften: Dauerheilung, Lebensraub, Wegschleudern, Zeitlupe, Endlos-Granaten, Fähigkeit ohne Pause, Uhr anhalten.
// Mit 0.36.1 schlagen alle Prüfungen außer den Starts fehl.
// Aufruf: node tests/regler.js
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
// Regler ganz nach rechts schieben (wie mit dem Finger: input, dann change)
const schiebe=(p,k)=>p.evaluate(k=>{const w=document.querySelector(`#lhost .sld[data-k="${k}"]`);if(!w||w.offsetParent===null)return null;const i=w.querySelector('input');i.value=i.max;i.dispatchEvent(new Event('input'));i.dispatchEvent(new Event('change'));return w.querySelector('output').textContent},k);
(async()=>{
  const PORT=9600+Math.floor(Math.random()*300),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  const mk=(nick,pid)=>L.open({peer,ohneFangen:true,vp:{width:900,height:520},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  const A=await mk('Anna','aaaaaa5555'),B=await mk('Ben','bbbbbb6666');await L.toMenu(A);await L.toMenu(B);

  console.log('\n1 · Lobby: Matchlänge per Schieberegler');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
  check(!!code&&joined===code,'Gast tritt der Lobby bei',{code,joined});
  const reg={};for(const[gm,k]of[['dm','rt'],['tdm','rt'],['gg','rt'],['bz','mlb'],['rak','mlr']]){await A.p.evaluate(gm=>document.querySelector(`#lhost .gmseg [data-v="${gm}"]`).click(),gm);await A.p.waitForTimeout(150);reg[gm]=await schiebe(A.p,k)}
  const opt=await A.p.evaluate(()=>({rt:__T.opt.rt,mlb:__T.opt.mlb,mlr:__T.opt.mlr}));
  check(reg.dm==='20:00 min'&&reg.tdm==='20:00 min'&&reg.gg==='20:00 min'&&reg.bz==='20 Min'&&reg.rak==='20 Min'&&opt.rt===1200&&opt.mlb===20&&opt.mlr===20,'Regler „Matchlänge“ in Deathmatch, Team-Deathmatch, Gun Game, Blitz und Raketenkrieg reicht bis 20 Minuten',{reg,opt});
  const zero=await A.p.evaluate(()=>{const w=document.querySelector('#lhost .sld[data-k="mlr"]'),i=w.querySelector('input');i.value=i.min;i.dispatchEvent(new Event('input'));const t=w.querySelector('output').textContent;i.value=i.max;i.dispatchEvent(new Event('input'));i.dispatchEvent(new Event('change'));return t});
  check(zero==='Ohne Limit','Raketenkrieg geht auch ganz ohne Zeitlimit',zero);
  const zm=await A.p.evaluate(()=>{document.querySelector('#lhost .gmseg [data-v="zm"]').click();return[...document.querySelectorAll('#lhost .sld')].filter(w=>w.offsetParent!==null&&/^(rt|mlb|mlr)$/.test(w.dataset.k)).length});
  check(zm===0,'Zombies (endlose Wellen) hat keinen Regler für die Länge',zm);
  await A.p.evaluate(()=>{document.querySelector('#lhost .gmseg [data-v="rak"]').click();__T.opt.rka=2;__T.opt.team=0});
  // (Die Wartezeile des Gastes zeigt die Länge auch, wird in der Lobby-Halle aber nicht laufend erneuert – geprüft wird deshalb die Uhr im Match.)

  console.log('\n2 · Raketenkrieg online läuft so lange wie eingestellt');
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const h=await wait(A.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&!!G.rk&&{rlim:G.rlim,rtime:Math.round(G.rtime)}},25000);
  const c=await wait(B.p,()=>{const G=__T.G();return G.gm==='rak'&&G.state==='play'&&G.rlim>0&&{rlim:G.rlim,rtime:G.rtime}},25000);
  check(!!h&&h.rlim===1200&&h.rtime>1100,'Gastgeber: 20 Minuten Spielzeit (bis 0.36: immer 12)',h);
  check(!!c&&c.rlim===1200,'Gast: die Uhr zeigt dieselben 20 Minuten',c);
  await A.close();await B.close();

  console.log('\n3 · Admin-Menü: neue Kräfte');
  const T=await L.open({https:true,vp:{width:1000,height:640},patch:s=>s.replace('window.__T={','window.__T={hurt,moveStep,ADMK,'),ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Admin',gfx:'schnell',dmb:1,diff:'leicht'})}});
  await L.toMenu(T);const frei=await L.code(T,L.ADM);check(/freigeschaltet/.test(frei),'Admin mit dem Test-Code freigeschaltet',frei.slice(0,30));
  check(await L.start(T,'dm'),'Deathmatch mit einem Bot startet');
  const p=T.p,an=a=>p.evaluate(a=>{__T.opt.admA=Object.assign({god:true},a);__T.applyAdm()},a);
  const knoepfe=await p.evaluate(()=>{document.querySelector('#admB').click();const n=document.querySelectorAll('#admGrid button').length,t=document.querySelector('#admGrid').textContent;document.querySelector('#admDone').click();return{n,t}});
  check(knoepfe.n===21&&['Dauerheilung','Lebensraub','Wegschleudern','Zeitlupe','Endlos-Granaten','Fähigkeit ohne Pause','Uhr anhalten'].every(w=>knoepfe.t.includes(w)),'Das Admin-Menü zeigt 21 Kräfte (bis 0.36: 14)',{n:knoepfe.n});
  // Uhr anhalten: Zeitlimit setzen, Uhr muss stehen bleiben
  await an({clock:true});await p.evaluate(()=>{const G=__T.G();G.rlim=G.rtime=300});await p.waitForTimeout(3000);
  const uhr=await p.evaluate(()=>__T.G().rtime);check(uhr===300,'Uhr anhalten: die Matchzeit bleibt stehen',uhr);
  await an({});await p.waitForTimeout(2500);const uhr2=await p.evaluate(()=>__T.G().rtime);check(uhr2<300,'… und läuft weiter, sobald die Kraft aus ist',uhr2);
  // Dauerheilung
  await an({heal:true});await p.evaluate(()=>{__T.opt.admA.god=false;__T.applyAdm();const m=__T.me();m.hp=5});
  const hp=await wait(p,()=>{const m=__T.me();return m.hp>=m.st.maxHp*.9&&Math.round(m.hp)},8000);check(!!hp,'Dauerheilung: Leben füllt sich von selbst wieder auf',hp);
  // Lebensraub, Wegschleudern (direkt über die Schadensrechnung)
  await an({vamp:true,fling:true});
  const r=await p.evaluate(()=>{const m=__T.me(),b=__T.G().players.find(q=>q.bot);b.hp=9999;b.kx=b.ky=0;m.hp=20;__T.hurt(b,30,m,{dir:0});return{hp:Math.round(m.hp),kx:Math.round(b.kx)}});
  check(r.hp>=50,'Lebensraub: ein Treffer mit 30 Schaden heilt 30 Leben',r);check(r.kx>=800,'Wegschleudern: der Getroffene fliegt weg',r);
  // Zeitlupe: dieselbe Laufbewegung eines Bots mit und ohne Kraft
  const lauf=a=>p.evaluate(a=>{__T.opt.admA=a;__T.applyAdm();const b=__T.G().players.find(q=>q.bot);b.vx=b.vy=0;for(let k=0;k<30;k++)__T.moveStep(b,{mx:1,my:0},.05);return Math.round(Math.hypot(b.vx,b.vy))},a);
  const v0=await lauf({god:true}),v1=await lauf({god:true,slow:true});check(v1>0&&v1<v0*.5,'Zeitlupe: Bots laufen deutlich langsamer',{ohne:v0,mit:v1});
  // Endlos-Granaten und Fähigkeit ohne Pause
  await an({nade:true,abil:true});await p.evaluate(()=>{const m=__T.me();m.gn=0;m.abCd=30});
  const ga=await wait(p,()=>{const m=__T.me();return m.gn>=1&&m.abCd<=0&&{gn:m.gn,cd:m.abCd}},6000);
  check(!!ga,'Endlos-Granaten und Fähigkeit ohne Pause: Granate wieder da, keine Wartezeit',ga||await p.evaluate(()=>({gn:__T.me().gn,cd:__T.me().abCd})));
  check(!T.errs.length&&!A.errs.length&&!B.errs.length,'Keine Fehler im Browser',[...T.errs,...A.errs,...B.errs].slice(0,3));
  await T.close();srv.close&&srv.close();done()})();
