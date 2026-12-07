// Prüfung gegen den ECHTEN Online-Dienst (öffentlicher PeerJS-Vermittlungsdienst, 0.peerjs.com) mit zwei getrennten Browsern:
// Freundesanfrage, Annahme, Lobby per Code, Match, öffentliche Lobby (Aushang beim Dienst, Liste, Beitritt durch Antippen). Aufruf: npm run test:dienst
//
// Warum es diesen Test gibt: tests/online.js benutzt einen eigenen Vermittlungsserver. Der öffentliche Dienst verhält sich aber strenger
// (er trennt z. B. die Verbindung bei Nachrichten mit unbekanntem Aufbau). Was nur dort scheitert, sieht man nur hier.
//
// Grenzen: Beide Browser laufen auf demselben Rechner. Geprüft ist also der Weg über den Dienst und die Spiellogik –
// NICHT, ob zwei Geräte in verschiedenen Netzen (Mobilfunk, strenge Router) eine Direktverbindung zustande bringen.
// Ohne Internetzugang zum Dienst bricht der Test mit Code 2 ab und sagt ausdrücklich, dass nichts geprüft wurde.
const {execFileSync}=require('child_process');const L=require('./lib'),{check,done}=L;
const PX=process.env.HTTPS_PROXY||process.env.https_proxy||'';
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
const rnd=()=>Array.from({length:10},()=>'abcdefghjkmnpqrstuvwxyz23456789'[Math.random()*31|0]).join('');
(async()=>{
  let da=false;try{const o=execFileSync('curl',['-s','-m','15','https://0.peerjs.com/peerjs/id'],{encoding:'utf8'});da=/^[0-9a-f-]{20,}$/i.test(o.trim())}catch(e){}
  if(!da){console.log('NICHT GEPRÜFT: Der öffentliche Online-Dienst (0.peerjs.com) ist von diesem Rechner aus nicht erreichbar.');process.exit(2)}
  const mk=(nick,pid)=>L.open({proxy:PX||undefined,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  const A=await mk('Anna',rnd()),B=await mk('Ben',rnd());await L.toMenu(A);await L.toMenu(B);
  const oben=t=>t.p.evaluate(()=>!!(__T.FR.ok&&__T.FR.peer&&__T.FR.peer.open&&!__T.FR.peer.disconnected));

  console.log('\n1 · Anmeldung beim Dienst');
  const fa=await A.p.evaluate(()=>__T.frCode()),fb=await B.p.evaluate(()=>__T.frCode());
  const an=await wait(A.p,()=>__T.FR.ok,20000)&&await wait(B.p,()=>__T.FR.ok,20000);
  check(!!an,'Beide Spiele melden sich von selbst beim Dienst an',[fa,fb]);

  console.log('\n2 · Freundesanfrage');
  await B.p.evaluate(()=>document.querySelector('#toFr').click());await B.p.fill('#frIn',fa);const t1=Date.now();await B.p.press('#frIn','Enter');
  const req=await wait(A.p,()=>__T.FR.req.length&&__T.FR.req[0].c,12000);
  check(req===fb,'Anfrage kommt beim anderen an',req?(Date.now()-t1)+' ms':null);
  const sent=await wait(B.p,()=>/gesendet/.test(document.querySelector('#toast').textContent)&&document.querySelector('#toast').textContent,8000);
  check(!!sent&&/Anna/.test(sent),'Absender bekommt die Bestätigung mit dem Namen des Freundes',sent);
  await A.p.evaluate(c=>__T.frAccept(c),fb);
  const fr=await wait(B.p,c=>__T.FR.list.some(f=>f.c===c&&!f.p),12000,fa);
  check(!!fr&&await A.p.evaluate(c=>__T.FR.list.some(f=>f.c===c&&!f.p),fb),'Annahme kommt zurück: beide sind Freunde');
  await B.p.fill('#frIn','ZZ9ZZ9');await B.p.press('#frIn','Enter');
  const off=await wait(B.p,()=>/nicht online/.test(document.querySelector('#toast').textContent)&&document.querySelector('#toast').textContent,14000);
  check(!!off,'Unbekannter Code: klare Meldung „nicht online, Anfrage gespeichert“',off&&off.slice(0,50));
  await B.p.evaluate(()=>{__T.FR.list=__T.FR.list.filter(f=>f.c!=='ZZ9ZZ9');document.querySelector('#frDone').click()});
  await A.p.waitForTimeout(4000);
  check(await oben(A)&&await oben(B),'Danach sind beide weiter beim Dienst angemeldet (niemand wurde hinausgeworfen)');

  console.log('\n3 · Lobby per Code');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code,25000);
  check(!!code&&/^[A-Z0-9]{4}$/.test(code),'Gastgeber: Lobby erstellt',code||await A.p.evaluate(()=>document.querySelector('#netErr').textContent));
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);
  const wrong=code==='ZZZZ'?'YYYY':'ZZZZ';await B.p.fill('#code',wrong);await B.p.press('#code','Enter');
  const e1=await wait(B.p,()=>document.querySelector('#netErr').textContent,25000);
  check(/Keine Lobby/.test(e1||''),'Falscher Code: Meldung „Keine Lobby mit diesem Code“',e1&&e1.slice(0,60));
  await wait(B.p,()=>!document.querySelector('#joinBtn').disabled,8000);
  const t0=Date.now();await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,30000);
  check(joined===code,'Gast: Beitritt klappt',joined?((Date.now()-t0)/1000).toFixed(1)+' s':await B.p.evaluate(()=>document.querySelector('#netErr').textContent));
  const seenH=await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,12000);
  check(seenH===1,'Gastgeber sieht den Gast in der Lobby',seenH);

  console.log('\n4 · Match');
  await A.p.evaluate(()=>{__T.opt.gm='dm';__T.opt.dmb=1;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const hp=await wait(A.p,()=>__T.G().gm==='dm'&&__T.G().state==='play'&&__T.G().players.length,25000);
  check(hp>=2,'Gastgeber: Match läuft',hp);
  const cp=await wait(B.p,()=>__T.G().gm==='dm'&&__T.G().players.length>=2&&__T.G().state==='play'&&__T.G().players.length,25000);
  check(!!cp&&cp===hp,'Gast: bekommt denselben Spielstand (Spielerzahl)',[hp,cp]);
  const pos=()=>A.p.evaluate(()=>{const p=__T.G().players.find(p=>p.remote);return p?[p.x,p.y]:null});
  const p0=await pos();await B.p.keyboard.down('KeyW');await B.p.waitForTimeout(2500);await B.p.keyboard.up('KeyW');const p1=await pos();
  check(!!p0&&!!p1&&Math.hypot(p1[0]-p0[0],p1[1]-p0[1])>20,'Eingaben des Gastes kommen beim Gastgeber an',[p0&&p0.map(Math.round),p1&&p1.map(Math.round)]);

  console.log('\n5 · Öffentliche Lobby');
  // Gastgeber holt alle zurück in die Lobby, der Gast verlässt sie. Dann „Öffentlich“: Der Gast findet sie in der Liste und tritt durch Antippen bei.
  // Hinweis: Die Aushang-Plätze sind beim echten Dienst für alle Spieler gleich – die Prüfung sucht deshalb nur nach dem eigenen Code.
  await A.p.evaluate(()=>document.querySelector('#quit').click());await wait(A.p,()=>__T.G().gm==='lobby',20000);
  await B.p.evaluate(()=>document.querySelector('#quit').click());await wait(B.p,()=>!__T.NET,15000);await B.p.waitForTimeout(600);
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.add('on');document.querySelector('[data-k="lpub"] [data-v="1"]').click()});
  const pk=await wait(A.p,()=>__T.NET.pub&&__T.NET.pub.k>=0&&'Platz '+__T.NET.pub.k,25000);
  check(!!pk,'„Öffentlich“: Lobby belegt einen Platz in der Liste beim Dienst',pk||await A.p.evaluate(()=>document.querySelector('#pubSt').textContent));
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());
  let ein=null;for(let i=0;i<4&&!ein;i++){ein=await wait(B.p,c=>{const b=document.querySelector(`#pubList button[data-pc="${c}"]`);return!__T.pub.L.busy&&b?b.textContent:null},20000,code);if(!ein)await B.p.click('#pubRef')}
  check(!!ein&&/Anna/.test(ein),'Liste zeigt die öffentliche Lobby (Abfrage über den echten Dienst)',ein||await B.p.evaluate(()=>document.querySelector('#pubList').textContent.slice(0,80)));
  if(ein){const t2=Date.now();await B.p.click(`#pubList button[data-pc="${code}"]`);
    const j2=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,30000);
    check(j2===code,'Antippen in der Liste: Beitritt klappt',j2?((Date.now()-t2)/1000).toFixed(1)+' s':await B.p.evaluate(()=>document.querySelector('#netErr').textContent))}
  check(await A.p.evaluate(()=>!!(__T.NET.pub&&__T.NET.pub.pr&&__T.NET.pub.pr.open&&!__T.NET.pub.pr.disconnected)),'Aushang bleibt beim Dienst angemeldet (wurde nicht hinausgeworfen)');
  const slot=await A.p.evaluate(()=>__T.pub.PFX()+__T.NET.pub.k);
  await A.p.evaluate(()=>document.querySelector('[data-k="lpub"] [data-v="0"]').click());
  let frei=null;for(let i=0;i<5&&!frei;i++){await B.p.waitForTimeout(1500);frei=await B.p.evaluate(([id,c])=>__T.pub.Ask(id,6000).then(m=>m&&m.c===c?null:'frei'),[slot,code])}
  check(frei==='frei','„Privat“: Die Lobby verschwindet sofort wieder aus der Liste',frei);
  check(await oben(A)&&await oben(B),'Am Ende sind beide weiter beim Dienst angemeldet');
  const errs=[...A.errs,...B.errs];if(errs.length)console.log('\n'+errs.slice(0,8).join('\n'));
  check(errs.length===0,'keine Fehlermeldungen im Verlauf',errs.slice(0,3));
  await A.close();await B.close();done();
})().catch(e=>{console.error(e);process.exit(1)});
