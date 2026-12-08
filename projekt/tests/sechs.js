// Sechs Spieler online (Gastgeber + 5 Gäste) und öffentliche Lobbys. Eigener Vermittlungsserver im Testprozess (wie tests/online.js),
// genauso streng wie der öffentliche Dienst. Die Prüfung gegen den echten Dienst macht tests/dienst.js.
// Geprüft: Lobby ist standardmäßig privat und steht nicht in der Liste; „Öffentlich“ → steht in der Liste (Name, Spielerzahl), Antippen tritt bei,
// die Zahl zählt mit, volle Lobby wird als „voll“ angezeigt, „Privat“ bzw. Verlassen nimmt sie wieder heraus.
// Dann mit allen sechs: Klassik, Zombies, Raketenkrieg 3 gegen 3, Raketenkrieg alle gegen alle (6 Basen), Deathmatch und (seit 0.36) Gun Game – alle sechs spielen mit
// (niemand muss zuschauen), Startplätze liegen nicht aufeinander, die Anzeige oben überdeckt keine Knöpfe.
// Die fünf Gäste zeichnen kein 3D-Bild: Sechs Spielfenster mit Software-Grafik wären für die Testmaschine (ohne Grafikkarte) viel zu langsam.
// Spiellogik, Netz und alle HTML-Anzeigen laufen bei ihnen ganz normal. Auf echten Geräten (sechs Handys/PCs) nicht nachgeprüft.
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(250)}};
(async()=>{
  const PORT=9910+Math.floor(Math.random()*80),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  let kaputt=0;const okMsg=m=>{if(!['OFFER','ANSWER','CANDIDATE'].includes(m.type))return true;const q=m.payload;
    return!!q&&typeof q==='object'&&typeof q.connectionId==='string'&&(q.type==='data'||q.type==='media')&&(m.type==='CANDIDATE'?!!q.candidate&&typeof q.candidate==='object':!!q.sdp&&typeof q.sdp==='object')};
  srv.on('message',(client,m)=>{if(okMsg(m))return;kaputt++;m.type='UNGUELTIG';try{client.getSocket().close()}catch(e){}});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  const NAMES=['Anna','Ben','Cem','Dora','Emil','Fiona'];
  const ohneBild=s=>s.replace('renderer.render(scene,c);','/* Test: Gast ohne 3D-Bild */');
  // Bis zu 2 Minuten Ladezeit je Fenster: Die schon offenen Fenster laufen weiter, auf dem Testrechner reichten 30 s nicht immer.
  const mk=k=>L.open({peer,ladeMs:120000,ohneFangen:true,vp:k?{width:740,height:360}:{width:900,height:420},...(k?{patch:ohneBild}:{}),
    ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid:'abcdef'.charAt(k).repeat(6)+'770'+k}),'blechduell-opt':JSON.stringify({mode:'solo',nick:NAMES[k],gfx:'schnell'})}});
  const W=[];for(let k=0;k<6;k++)W.push(await mk(k));for(const t of W)await L.toMenu(t);
  const [A,B]=W,F=W[5];
  const eintrag=(T,c)=>wait(T.p,c=>{const b=document.querySelector(`#pubList button[data-pc="${c}"]`);return!__T.pub.L.busy&&b?{t:b.textContent,dis:b.disabled}:null},20000,c);

  console.log('\n1 · Öffentliche Lobbys: Liste, Beitritt durch Antippen');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code,20000);
  check(!!code,'Gastgeber: Lobby erstellt',code);
  const priv=await A.p.evaluate(()=>({lpub:+__T.opt.lpub,aushang:!!__T.NET.pub,hinweis:document.querySelector('#pubSt').textContent,knopf:(document.querySelector('[data-k="lpub"] button.on')||{}).textContent}));
  check(priv.lpub===0&&!priv.aushang&&/Code kennt/.test(priv.hinweis)&&priv.knopf==='Privat','Neue Lobby ist privat (Standard), Hinweis „Nur wer den Code kennt …“',priv);
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());
  const leer=await wait(B.p,()=>!__T.pub.L.busy&&__T.pub.L.t&&document.querySelector('#pubList').textContent,20000);
  check(/keine öffentliche Lobby/.test(leer||''),'Private Lobby steht nicht in der Liste',leer&&leer.slice(0,80));
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.add('on');document.querySelector('[data-k="lpub"] [data-v="1"]').click()});
  const drin=await wait(A.p,()=>__T.NET.pub&&__T.NET.pub.k>=0&&document.querySelector('#pubSt').textContent,15000);
  check(/Steht in der Liste/.test(drin||''),'„Öffentlich“: Lobby kommt in die Liste (Hinweis beim Gastgeber)',drin);
  check(await A.p.evaluate(()=>+JSON.parse(localStorage.getItem('blechduell-opt')||'{}').lpub===1),'Die Wahl „Öffentlich“ wird gemerkt');
  await B.p.click('#pubRef');
  const e1=await eintrag(B,code);
  check(!!e1&&!e1.dis&&/Anna/.test(e1.t)&&/1\/6/.test(e1.t)&&/Klassik/.test(e1.t),'Liste zeigt die Lobby: Name, Spielart, 1/6 Spieler',e1);
  await B.p.click(`#pubList button[data-pc="${code}"]`);
  const j1=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(j1===code,'Antippen in der Liste: Beitritt klappt',j1);
  for(let k=2;k<5;k++){const T=W[k];await T.p.evaluate(()=>document.querySelector('#mpOnline').click());
    // Die Liste fragt bei der aktuellen Lobby nach: Der Beitritt des Vorgängers muss schon mitgezählt sein
    let e=null;for(let i=0;i<6;i++){e=await eintrag(T,code);if(e&&e.t.includes(k+'/6'))break;await T.p.waitForTimeout(1500);await T.p.click('#pubRef')}
    check(!!e&&e.t.includes(k+'/6'),`${NAMES[k]} sieht die Lobby mit ${k}/6 Spielern`,e&&e.t);
    if(e)await T.p.click(`#pubList button[data-pc="${code}"]`);
    const j=await wait(T.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
    check(j===code,`${NAMES[k]} tritt über die Liste bei`,j)}
  await F.p.evaluate(()=>document.querySelector('#mpOnline').click());await F.p.waitForTimeout(300);await F.p.fill('#code',code);await F.p.press('#code','Enter');
  const jf=await wait(F.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(jf===code,'6. Spieler tritt per Code bei (geht auch bei öffentlichen Lobbys)',jf);
  const n5=await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length===5&&5,20000);
  check(n5===5,'Gastgeber sieht alle 5 Gäste in der Lobby-Halle',n5||await A.p.evaluate(()=>__T.G().players.length));
  // Volle Lobby: Ein Gast fragt den Aushang direkt ab (in der Liste wäre sie „voll“ und nicht antippbar)
  const slot=await A.p.evaluate(()=>__T.pub.PFX()+__T.NET.pub.k);
  const voll=await F.p.evaluate(id=>__T.pub.Ask(id),slot);
  const vz=voll&&await F.p.evaluate(m=>{const q=__T.pub.Clean(m);__T.pub.L.list=[q];__T.pub.Render();const b=document.querySelector('#pubList button');const r={h:q.h,x:q.x,dis:b.disabled,t:b.textContent};__T.pub.L.list=[];__T.pub.Render();return r},voll);
  check(!!vz&&vz.h===6&&vz.x===6&&vz.dis&&/voll/.test(vz.t),'Volle Lobby: Aushang meldet 6/6, Eintrag „voll“ ist nicht antippbar',vz||voll);

  console.log('\n2 · Mit sechs Spielern in jeder Spielart');
  const hinein=async(o,name,ms=45000)=>{
    await A.p.evaluate(o=>{Object.assign(__T.opt,o);document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()},o);
    const r=[];for(const T of W)r.push(await wait(T.p,gm=>{const G=__T.G();return G.gm===gm&&G.state==='play'&&G.players.length&&!document.querySelector('#blende.on')?{n:G.players.length,mitDabei:G.players.some(p=>p.tag==='DU'||p.local),bots:G.players.filter(p=>p.bot).length}:null},ms,o.gm));
    const ok=r.every(x=>x&&x.n===r[0].n&&x.mitDabei);
    check(ok&&r[0].n>=6,`${name}: Match startet in allen sechs Fenstern, alle sechs spielen mit`,r.map(x=>x?x.n+(x.mitDabei?'':' (zuschauen!)'):'–').join(' '));
    return ok};
  // Startplätze: kein Roboter steht auf einem anderen (Gastgeber rechnet)
  const abstand=async name=>{const d=await A.p.evaluate(()=>{const P=__T.G().players.filter(p=>p.alive!==false);let m=1e9;for(let i=0;i<P.length;i++)for(let j=i+1;j<P.length;j++)m=Math.min(m,Math.hypot(P[i].x-P[j].x,P[i].y-P[j].y));return Math.round(m)});
    check(d>=40,`${name}: Startplätze liegen nicht aufeinander (kleinster Abstand ${d})`,d)};
  // Anzeige oben: keine Pille unter einem Knopf (Gastgeber 900×420 und ein Gast im Handy-Format 740×360)
  const anzeige=async(name,soll)=>{for(const[T,wo]of[[A,'PC'],[W[3],'Handy']]){
    const r=await wait(T.p,soll=>{__T.hudFit();const ps=[...document.querySelectorAll('#hud .pill')];if(ps.length<soll)return null;const bs=[...document.querySelectorAll('.ib.on')].map(b=>b.getBoundingClientRect());
      const hit=ps.some(p=>{const a=p.getBoundingClientRect();return a.right>innerWidth||a.left<0||bs.some(b=>a.left<b.right&&a.right>b.left&&a.top<b.bottom&&a.bottom>b.top)});
      return{n:ps.length,hit,zeilen:new Set(ps.map(p=>Math.round(p.getBoundingClientRect().top))).size,many:document.querySelector('#hud').classList.contains('many')}},8000,soll);
    check(!!r&&!r.hit,`${name}: Anzeige oben (${wo}) – ${r?r.n:0} Einträge, überdeckt keine Knöpfe`,r)}};
  const zurueck=async()=>{await A.p.evaluate(()=>document.querySelector('#quit').click());
    const r=[];for(const T of W)r.push(!!await wait(T.p,()=>__T.G().gm==='lobby'&&__T.G().state!=='end',30000));return r.every(Boolean)};

  if(await hinein({gm:'rounds',bots:0},'Klassik')){await abstand('Klassik');await anzeige('Klassik',6)}
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');
  if(await hinein({gm:'zm'},'Zombies')){await abstand('Zombies');await anzeige('Zombies',7)}
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');
  if(await hinein({gm:'rak',rka:3,team:0},'Raketenkrieg 3 gegen 3')){
    const r=await A.p.evaluate(()=>{const G=__T.G(),R=G.rk;return{seiten:R.sides.length,proSeite:R.sides.map((s,i)=>G.players.filter(p=>p.rkS===i).length),menschen:R.sides.map((s,i)=>G.players.filter(p=>p.rkS===i&&!p.bot).length),hp:R.sides.map(s=>s.mhp),soll:__T.rk.CoreHp(2,3)}});
    check(r.seiten===2&&r.proSeite.join()==='3,3'&&r.menschen.join()==='3,3'&&r.hp.every(h=>h===r.soll),'3 gegen 3: zwei Basen, je drei Menschen, Basis hält mehr aus',r);
    const g=await wait(W[2].p,()=>{const G=__T.G();return G.rk&&G.rk.sides&&{seiten:G.rk.sides.length,ts:G.rk.ts,ich:__T.me()&&__T.me().rkS}},15000);
    check(!!g&&g.seiten===2&&g.ts===3&&(g.ich===0||g.ich===1),'Gast: sieht 3 gegen 3 (zwei Basen, eigene Seite)',g);
    await abstand('3 gegen 3');await anzeige('3 gegen 3',2)}
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');
  if(await hinein({gm:'rak',rka:4},'Raketenkrieg alle gegen alle')){
    const r=await A.p.evaluate(()=>{const G=__T.G(),R=G.rk;return{karte:G.map.n,sechs:!!G.map.rk6,seiten:R.sides.length,eigene:new Set(G.players.map(p=>p.rkS)).size,bots:G.players.filter(p=>p.bot).length}});
    check(r.sechs&&r.seiten===6&&r.eigene===6&&r.bots===0,'Alle gegen alle mit 6: Karte mit 6 Basen, jeder hat seine eigene',r);
    const g=await wait(W[4].p,()=>{const G=__T.G();return G.rk&&G.rk.sides&&{seiten:G.rk.sides.length,sechs:!!G.map.rk6,farben:G.rk.sides.map(s=>s.col).join(' ')}},15000);
    check(!!g&&g.seiten===6&&g.sechs,'Gast: bekommt dieselbe Karte mit 6 Basen',g);
    await abstand('Alle gegen alle');await anzeige('Alle gegen alle',6)}
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');
  if(await hinein({gm:'dm',dmb:0},'Deathmatch'))await abstand('Deathmatch');
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');
  // Seit 0.36: Gun Game würfelt die Reihenfolge der Waffen; der Gastgeber schickt sie mit, alle sechs haben dieselbe. Mit 0.35 schlägt diese Prüfung fehl.
  if(await hinein({gm:'gg'},'Gun Game')){const host=await A.p.evaluate(()=>(__T.G().ggO||[]).join());
    const r=[];for(const T of W)r.push(await wait(T.p,h=>{const o=(__T.G().ggO||[]).join();return o===h?o:null},15000,host));
    check(host.split(',').length===22&&r.every(x=>x===host),'Gun Game: Alle sechs haben dieselbe gewürfelte Reihenfolge der Waffen (22 Stufen)',{gastgeber:host.slice(0,30),gleich:r.filter(x=>x===host).length})}
  check(await zurueck(),'Zurück in die Lobby (alle sechs)');

  console.log('\n3 · Lobby wieder privat / verlassen');
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.add('on');document.querySelector('[data-k="lpub"] [data-v="0"]').click()});
  const weg=await wait(A.p,()=>!__T.NET.pub&&document.querySelector('#pubSt').textContent,8000);
  check(/Code kennt/.test(weg||''),'„Privat“: Aushang wird sofort geräumt',weg);
  // Ein Gast verlässt die Lobby und schaut in die Liste: Sie steht nicht mehr drin
  await F.p.evaluate(()=>document.querySelector('#quit').click());
  await wait(F.p,()=>!__T.NET,15000);await F.p.waitForTimeout(600);await F.p.evaluate(()=>document.querySelector('#mpOnline').click());
  await F.p.waitForTimeout(500);await F.p.click('#pubRef');
  const raus=await wait(F.p,()=>!__T.pub.L.busy&&__T.pub.L.t&&document.querySelector('#pubList').textContent,20000);
  check(!!raus&&!raus.includes('Anna'),'Nach „Privat“ steht die Lobby nicht mehr in der Liste',raus&&raus.slice(0,80));
  // Wieder öffentlich, dann verlässt der Gastgeber die Lobby: Platz wird frei
  await A.p.evaluate(()=>document.querySelector('[data-k="lpub"] [data-v="1"]').click());
  const wieder=await wait(A.p,()=>__T.NET.pub&&__T.NET.pub.k>=0&&'Platz '+__T.NET.pub.k,15000);
  check(wieder!==null,'Wieder „Öffentlich“: Lobby kommt zurück in die Liste',wieder);
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.remove('on');document.querySelector('#quit').click()});
  await wait(A.p,()=>!__T.NET,15000);
  let frei=null;for(let i=0;i<5&&!frei;i++){await F.p.waitForTimeout(1500);frei=await F.p.evaluate(id=>__T.pub.Ask(id,4000).then(m=>m?null:'frei'),slot)}
  check(frei==='frei','Gastgeber verlässt die Lobby: Platz in der Liste wird frei',frei);

  const errs=W.flatMap((t,k)=>t.errs.map(e=>NAMES[k]+': '+e));
  check(!errs.length,'keine Fehler in den sechs Fenstern',errs.slice(0,6));
  check(kaputt===0,'Vermittlungsserver: keine ungültigen Nachrichten',kaputt);
  for(const t of W)await t.close();srv.close&&srv.close();done();
})().catch(e=>{console.error(e);process.exit(1)});
