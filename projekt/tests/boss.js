// Zombie-Boss (seit 0.54): Jede zehnte Runde kommt der Schrottkoloss (Zombie-Art 4).
// Geprüft: Erscheinen in Runde 10, Leben, Stampfer (Schaden, in der Luft kein Schaden), Helfer bei 2/3 Leben, Wut unter 30 %,
// Belohnung (Punkte, Abwürfe), Rundenende, Lebensbalken und Ansage – allein und online beim Gast.
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
const FOTO=process.env.BOSS_FOTO||'';
const patch=s=>{if(!s.includes('window.__T={'))throw new Error('Test-Haken nicht gefunden');return s.replace('function zmRelocate(z){','function zmRelocate(z){window.__reln=(window.__reln|0)+1;').replace('window.__T={','window.__T={zmNextRound:()=>zmNextRound(),relN:()=>window.__reln|0,zBossSlam:(z)=>zBossSlam(z,G.zm),zHurt:(z,d,s,o)=>zHurt(z,d,s,o),ZTY,get ZMv(){return ZM},toastTxt:()=>document.querySelector("#toast").textContent,')};
// Spieler unverwundbar halten und eine Boss-Runde vorbereiten (beim Rechnenden)
const bossRunde=p=>p.evaluate(()=>{const G=__T.G(),Z=G.zm;for(const q of G.players){q.hp=q.st.maxHp=1e5;q.down=false}G.zombies.length=0;Z.toSpawn=0;Z.brk=0;Z.r=9;__T.zmNextRound();return{r:Z.r,bossP:Z.bossP,left:Z.left}});
(async()=>{
  console.log('1 · Allein: Boss in Runde 10');
  {const t=await L.open({patch,ohneFangen:true,vp:{width:1280,height:720},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:900000,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test'})}});
   const p=t.p;await L.toMenu(t);check(await L.start(t,'zm'),'Zombie-Modus startet');
   await wait(p,()=>__T.G().zm&&__T.G().zm.r>=1,30000);
   const r0=await bossRunde(p);check(r0.r===10&&r0.bossP===1,'Runde 10 ist eine Boss-Runde',r0);
   const b=await wait(p,()=>{for(const q of __T.G().players)q.hp=1e5;const z=__T.G().zombies.find(z=>z.ty===4);return z&&{hp:Math.round(z.hp),max:Math.round(z.max),r:z.st.radius}},20000);
   check(!!b&&b.max>3000,'Der Schrottkoloss erscheint mit viel Leben',b);
   // vor den Spieler stellen, Foto
   await p.evaluate(()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4);z.win=-1;z.climb=0;z.rise=0;z.x=me.x+Math.cos(me.a)*520;z.y=me.y+Math.sin(me.a)*520;z.bossT=99;z.a=me.a+Math.PI});
   await p.waitForTimeout(1500);
   const hud=await p.evaluate(()=>({toast:__T.toastTxt(),seen:__T.G().zm.bSeen}));check(hud.seen===1&&/BOSS/.test(hud.toast),'Ansage „Boss-Runde“ erscheint',hud);
   if(FOTO)await p.screenshot({path:FOTO+'boss-pc.png'});
   // Stampfer: am Boden Schaden, in der Luft keiner
   const st=await p.evaluate(()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4);me.hp=me.st.maxHp=1e5;z.x=me.x+150;z.y=me.y;const h0=me.hp;__T.zBossSlam(z);const d1=h0-me.hp;
     me.hp=1e5;me.z=60;__T.zBossSlam(z);const d2=1e5-me.hp;me.z=0;return{boden:Math.round(d1),luft:Math.round(d2)}});
   check(st.boden>20&&st.luft===0,'Stampfer trifft am Boden, wer springt, bleibt verschont',st);
   // Stampfer wird von selbst angesagt und ausgeführt
   const ans=await p.evaluate(()=>{const z=__T.G().zombies.find(z=>z.ty===4);z.bossT=0;return true});
   const sa=await wait(p,()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4);me.hp=Math.max(me.hp,5e4);return z&&(z.stomp>0||z.cw>0||z.chg>0)?'ja':null},8000);check(sa==='ja','Boss greift von selbst an (Stampfer oder Sturm)',sa);
   // Helfer und Wut
   const k=await p.evaluate(()=>{const G=__T.G(),z=G.zombies.find(z=>z.ty===4),n0=G.zombies.filter(q=>q.ty===1).length;z.hp=z.max*.6;return n0});
   const kids=await wait(p,(n0)=>{for(const q of __T.G().players)q.hp=1e5;const n=__T.G().zombies.filter(q=>q.ty===1).length;return n>=n0+3?n-n0:null},6000,k);check(kids>=3,'Bei 2/3 Leben ruft er Krabbler',kids);
   await p.evaluate(()=>{const z=__T.G().zombies.find(z=>z.ty===4);z.hp=z.max*.25});const wut=await wait(p,()=>{const z=__T.G().zombies.find(z=>z.ty===4);return z&&z.rage?1:null},6000);check(wut===1,'Unter 30 % wird er wütend',wut);
   if(FOTO){await p.waitForTimeout(500);await p.screenshot({path:FOTO+'boss-pc-wut.png'})}
   // Sieg
   const w=await p.evaluate(()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4),p0=me.pts|0,d0=G.zm.drops.length;__T.zHurt(z,1e9,me,{w:1});return{pts:(me.pts|0)-p0,drops:G.zm.drops.length-d0,dieT:z.dieT}});
   check(w.pts>=1000&&w.drops>=2,'Boss besiegt: über 1.000 Punkte und zwei Abwürfe',w);
   const tt=await wait(p,()=>/Boss/.test(__T.toastTxt())&&!/RUNDE/.test(__T.toastTxt())?__T.toastTxt():null,8000);check(!!tt,'Ansage „Boss besiegt“',tt);
   await p.evaluate(()=>{for(const z of __T.G().zombies)if(z.ty!==4)z.hp=0;__T.G().zm.toSpawn=0});
   const nx=await wait(p,()=>{const G=__T.G();for(const q of G.players)q.hp=1e5;for(const z of G.zombies)if(z.hp>0)z.hp=0;G.zm.toSpawn=0;return G.zm.brk>0||G.zm.r===11?G.zm.r:null},20000);check(nx>=10,'Runde endet nach dem Boss',nx);
   // Ohne Hilfe: Der Boss findet von seinem Fenster bis zum Spieler (Türen, Gänge) – höchstens einmal umgesetzt
   {await p.evaluate(()=>{const G=__T.G();G.zombies=G.zombies.filter(z=>z.ty!==4);window.__rel=0;});
    const r1=await p.evaluate(()=>{const G=__T.G(),Z=G.zm;G.zombies.length=0;Z.toSpawn=0;Z.brk=0;Z.r=19;__T.zmNextRound();return Z.r});
    const t0=Date.now();let best=1e9,gz=0;for(;;){const s=await p.evaluate(()=>{const G=__T.G(),me=__T.me();for(const q of G.players){q.hp=q.st.maxHp=1e5;q.down=false;q.vx=q.vy=0}for(const z of G.zombies)if(z.ty!==4&&z.hp>0)z.hp=0;const b=G.zombies.find(z=>z.ty===4);return b?{d:Math.hypot(b.x-me.x,b.y-me.y),rel:__T.relN(),t:G.time}:null});
      if(s){best=Math.min(best,s.d);gz=s}if(best<300||Date.now()-t0>240000)break;await p.waitForTimeout(500)}
    check(best<300&&gz.rel<=1,'Ohne Hilfe: Boss kommt bis auf Stampf-Abstand heran (höchstens einmal umgesetzt)',{abstand:Math.round(best),umgesetzt:gz.rel,runde:r1,sekunden:Math.round((Date.now()-t0)/1000)})}
   // Englisch
   await p.evaluate(()=>__T.lang('en'));const en=await p.evaluate(()=>{const G=__T.G(),Z=G.zm;G.zombies.length=0;Z.r=19;Z.brk=0;Z.toSpawn=0;Z.bSeen=0;__T.zmNextRound();return Z.r});
   const te=await wait(p,()=>{for(const q of __T.G().players)q.hp=1e5;return /BOSS ROUND/.test(__T.toastTxt())?__T.toastTxt():null},20000);check(en===20&&!!te,'Englisch: Ansage übersetzt (Runde 20)',te);
   check(t.errs.length===0,'Keine Fehlermeldungen',t.errs.slice(0,5));await t.close()}

  console.log('\n2 · Handy: Lebensbalken im Bild');
  {const t=await L.open({patch,ohneFangen:true,vp:{width:568,height:320},ctx:{hasTouch:true,isMobile:true},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:900000,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test'})}});
   const p=t.p;await L.toMenu(t);check(await L.start(t,'zm'),'Zombie-Modus startet am Handy');await wait(p,()=>__T.G().zm&&__T.G().zm.r>=1,30000);await bossRunde(p);
   const b=await wait(p,()=>{for(const q of __T.G().players)q.hp=1e5;return __T.G().zombies.some(z=>z.ty===4)},20000);check(!!b,'Boss erscheint');
   await p.evaluate(()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4);z.win=-1;z.climb=0;z.rise=0;z.x=me.x+Math.cos(me.a)*520;z.y=me.y+Math.sin(me.a)*520;z.bossT=99});await p.waitForTimeout(1500);
   if(FOTO)await p.screenshot({path:FOTO+'boss-handy.png'});check(t.errs.length===0,'Keine Fehlermeldungen',t.errs.slice(0,5));await t.close()}

  console.log('\n3 · Online: Der Gast sieht Boss, Ansage, Wut und Lebensbalken');
  {const PORT=9200+Math.floor(Math.random()*400),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
   const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
   const mk=(nick,pid)=>L.open({peer,patch,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
   const A=await mk('Anna','aaaaaa1111'),B=await mk('Ben','bbbbbb2222');await L.toMenu(A);await L.toMenu(B);
   await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);await A.p.click('#mkLobby');
   const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
   await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);await B.p.fill('#code',code||'');await B.p.press('#code','Enter');
   const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);check(joined===code,'Gast tritt bei',joined);
   await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
   await A.p.evaluate(()=>{__T.opt.gm='zm';document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
   const hp=await wait(A.p,()=>__T.G().gm==='zm'&&__T.G().state==='play'&&__T.G().players.length,25000),cp=await wait(B.p,()=>__T.G().gm==='zm'&&__T.G().state==='play'&&__T.G().players.length,25000);
   check(hp===2&&cp===2,'Zombie-Modus läuft bei beiden',[hp,cp]);
   await wait(A.p,()=>__T.G().zm&&__T.G().zm.r>=1,30000);const r0=await bossRunde(A.p);check(r0.r===10,'Gastgeber: Boss-Runde',r0);
   const hb=await wait(A.p,()=>{for(const q of __T.G().players)q.hp=1e5;const z=__T.G().zombies.find(z=>z.ty===4);return z&&Math.round(z.max)},20000);
   const gb=await wait(B.p,()=>{const z=(__T.G().zombies||[]).find(z=>z.ty===4);return z&&{r:z.st.radius,seen:__T.G().zm.bSeen,toast:__T.toastTxt()}},15000);
   check(!!hb&&!!gb&&gb.r===38&&gb.seen===1&&/BOSS/.test(gb.toast),'Gast sieht den Boss mit Ansage',{hb,gb});
   await A.p.evaluate(()=>{const z=__T.G().zombies.find(z=>z.ty===4);z.hp=z.max*.2;z.bossT=99});
   const gw=await wait(B.p,()=>{const z=(__T.G().zombies||[]).find(z=>z.ty===4);return z&&z.rage&&z.hp<30?z.hp:null},10000);check(gw>0,'Gast sieht Wut und Lebensstand',gw);
   const pa=await A.p.evaluate(()=>__T.G().players.map(q=>q.pts|0));
   await A.p.evaluate(()=>{const G=__T.G(),me=__T.me(),z=G.zombies.find(z=>z.ty===4);__T.zHurt(z,1e9,me,{w:1})});
   const gt=await wait(B.p,()=>/Boss/.test(__T.toastTxt())&&!/RUNDE/.test(__T.toastTxt())?__T.toastTxt():null,10000);check(!!gt,'Gast: Ansage „Boss besiegt“',gt);
   const pb=await wait(B.p,(pa)=>{const me=__T.me();return me&&(me.pts|0)>=Math.min(...pa)+1000?me.pts:null},8000,pa);check(!!pb,'Gast bekommt die 1.000 Punkte',{pa,pb});
   check(A.errs.length===0&&B.errs.length===0,'Keine Fehlermeldungen',[...A.errs,...B.errs].slice(0,5));await A.close();await B.close();try{srv.close()}catch(e){}}
  done()})().catch(e=>{console.error(e);process.exit(1)});
