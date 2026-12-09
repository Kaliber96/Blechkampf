// Zombies zu zweit: Gastgeber und Gast in zwei Spielfenstern. Sieht der Gast die Zombies dort, wo der Gastgeber sie hat?
// Anlass: Bis 0.13.0-beta rutschten beim Gast alle Zombies an den oberen Kartenrand – das Feld für die Zombie-Art überschrieb
// beim Gast die Zielposition. Der Gast sah deshalb keine Zombies. Einzelspieler-Tests konnten das nicht bemerken.
// Der Vermittlungsserver läuft wie in tests/online.js im Testprozess selbst.
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
(async()=>{
  const PORT=9200+Math.floor(Math.random()*400),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  const patch=s=>{if(!s.includes('window.__T={'))throw new Error('Test-Haken nicht gefunden');return s.replace('window.__T={','window.__T={get ZMv(){return ZM},')};
  const mk=(nick,pid)=>L.open({peer,patch,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  const A=await mk('Anna','aaaaaa1111'),B=await mk('Ben','bbbbbb2222');await L.toMenu(A);await L.toMenu(B);

  console.log('\n1 · Lobby und Start');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
  check(!!code,'Gastgeber: Lobby erstellt',code);
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(joined===code,'Gast: Beitritt per Code klappt',joined);
  await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
  await A.p.evaluate(()=>{__T.opt.gm='zm';document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const hp=await wait(A.p,()=>__T.G().gm==='zm'&&__T.G().state==='play'&&__T.G().players.length,25000);
  const cp=await wait(B.p,()=>__T.G().gm==='zm'&&__T.G().state==='play'&&__T.G().players.length,25000);
  check(hp===2&&cp===2,'Zombie-Modus läuft bei beiden mit zwei Spielern',[hp,cp]);

  console.log('\n2 · Der Gast sieht die Zombies am richtigen Ort');
  // Spieler am Leben halten (nur beim Gastgeber – er rechnet das Spiel)
  const leben=()=>A.p.evaluate(()=>{for(const q of __T.G().players){q.hp=q.st.maxHp=1e5;q.down=false}});
  const genug=await wait(A.p,()=>{for(const q of __T.G().players){q.hp=q.st.maxHp=1e5}return(__T.G().zombies||[]).filter(z=>z.hp>0&&!(z.rise>0)).length>=4},45000);
  check(!!genug,'Beim Gastgeber sind mindestens vier Zombies unterwegs');
  // Zwei Zombies bekommen eine besondere Art (1 = Krabbler, 2 = Koloss): Genau die Art hatte beim Gast die Position zerstört.
  const arten=await A.p.evaluate(()=>{const Z=__T.G().zombies.filter(z=>z.hp>0);Z[0].ty=1;Z[1].ty=2;return Z.slice(0,2).map(z=>[z.id,z.ty])});
  await leben();await A.p.waitForTimeout(1800);await leben();
  const host=await A.p.evaluate(()=>__T.G().zombies.map(z=>[z.id,Math.round(z.x),Math.round(z.y),z.ty|0,z.hp>0?1:0]));
  const gast=await B.p.evaluate(()=>({z:__T.G().zombies.map(z=>[z.id,Math.round(z.x),Math.round(z.y),z.ty|0]),bild:[...__T.ZMv.live.values()].filter(m=>m.g.visible&&m.g.parent&&isFinite(m.g.position.x)&&isFinite(m.g.position.z)).length,H:__T.G().map?1:0}));
  const gm=new Map(gast.z.map(q=>[q[0],q])),gem=host.filter(q=>gm.has(q[0]));
  check(gem.length>=4&&gem.length>=host.length-2,'Der Gast hat dieselben Zombies wie der Gastgeber',{gastgeber:host.length,gast:gast.z.length,gemeinsam:gem.length});
  // Zwischen beiden Abfragen vergeht etwas Zeit, Zombies laufen weiter: 220 Einheiten Abstand sind erlaubt (der Fehler lag bei mehreren Tausend).
  const ab=gem.map(q=>Math.round(Math.hypot(q[1]-gm.get(q[0])[1],q[2]-gm.get(q[0])[2]))),weit=Math.max(0,...ab);
  check(gem.length>0&&weit<220,'Jeder Zombie steht beim Gast dort, wo er beim Gastgeber steht (größter Abstand unter 220)',{groessterAbstand:weit,beispiel:gem.slice(0,3).map(q=>({gastgeber:[q[1],q[2]],gast:[gm.get(q[0])[1],gm.get(q[0])[2]]}))});
  const rand=gast.z.filter(q=>q[2]<40).length,randH=host.filter(q=>q[2]<40).length;
  check(rand<=randH,'Kein Zombie klebt beim Gast am oberen Kartenrand',{gast:rand,gastgeber:randH});
  const artOk=arten.every(([id,ty])=>!gm.has(id)||gm.get(id)[3]===ty),artDa=arten.filter(([id])=>gm.has(id)).length;
  check(artOk&&artDa>0,'Die Zombie-Art (Krabbler, Koloss) kommt beim Gast an – und verschiebt den Zombie nicht',{gesetzt:arten,gast:arten.map(([id])=>gm.get(id)&&gm.get(id)[3])});
  check(gast.bild===gast.z.length&&gast.bild>0,'Für jeden Zombie steht beim Gast eine Figur im Bild',{figuren:gast.bild,zombies:gast.z.length});

  console.log('\n3 · Bewegung kommt an');
  // Ein Zombie, der beim Gastgeber läuft, bewegt sich auch beim Gast – und bleibt in dessen Nähe
  const vor=new Map(gast.z.map(q=>[q[0],q]));await leben();await A.p.waitForTimeout(2500);await leben();
  const host2=await A.p.evaluate(()=>__T.G().zombies.map(z=>[z.id,Math.round(z.x),Math.round(z.y)]));
  const gast2=await B.p.evaluate(()=>__T.G().zombies.map(z=>[z.id,Math.round(z.x),Math.round(z.y)]));
  const g2=new Map(gast2.map(q=>[q[0],q])),bewegt=gast2.filter(q=>vor.has(q[0])&&Math.hypot(q[1]-vor.get(q[0])[1],q[2]-vor.get(q[0])[2])>25).length;
  const ab2=host2.filter(q=>g2.has(q[0])).map(q=>Math.round(Math.hypot(q[1]-g2.get(q[0])[1],q[2]-g2.get(q[0])[2])));
  check(bewegt>0,'Zombies bewegen sich beim Gast',{bewegt,von:gast2.length});
  check(ab2.length>0&&Math.max(...ab2)<220,'… und bleiben dabei beim Gastgeber-Stand',{groessterAbstand:Math.max(0,...ab2)});

  console.log('\n4 · Vorrat und Getränke beim Gast (seit 0.39)');
  // Der Gastgeber rechnet Vorrat und Getränke; der Gast bekommt sie im Schnappschuss (Felder 31 und 32) und zeigt sie an.
  await leben();
  await A.p.evaluate(()=>{const rp=__T.G().players.find(q=>q.remote);__T.zm.Give(rp,4);rp.zr=77;rp.zp={stam:1,jug:1};__T.zm.Apply(rp,true)});
  const vg=await wait(B.p,()=>{const m=__T.me();return m.zr===77&&Array.isArray(m.zpo)&&m.zpo.join()==='4,0'?{zr:m.zr,zpo:m.zpo,ammo:m.ammo,mask:m.zpm}:null},12000);
  check(!!vg,'Der Gast sieht den Vorrat (77) und die Reihenfolge seiner Getränke (Sprinter-Sirup, Panzer-Pils)',vg);
  await A.p.evaluate(()=>{const rp=__T.G().players.find(q=>q.remote);rp.zr=-1+0;rp.zdel={k:0,t:__T.G().time+30}});
  const vg2=await wait(B.p,()=>{const m=__T.me();return m.zr===-1&&(m.zpm&64)?{zr:m.zr,mask:m.zpm}:null},12000);
  check(!!vg2,'Der Gast sieht „unbegrenzt“ (−1) und die Vormerkung zum Wegwerfen (Bit 64)',vg2);

  const errs=[...A.errs,...B.errs];if(errs.length)console.log('\n'+errs.slice(0,6).join('\n'));
  check(errs.length===0,'keine Fehlermeldungen bei Gastgeber und Gast',errs.slice(0,3));
  await A.close();await B.close();try{srv.close&&srv.close()}catch(e){}
  setTimeout(()=>done(),300)
})().catch(e=>{console.error(e);process.exit(1)});
