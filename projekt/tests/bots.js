// Bots und Wände (Fehler aus der Bestandsaufnahme zu 0.29): Sicht, Ausweichen, Reichweite und Gedächtnis der Bots; Explosionen und Kugeln an Wänden.
// Jede Prüfung (außer den Gegenproben) schlug mit 0.28 fehl. Die Bot-Steuerung ruft der Test direkt auf, während das Spiel pausiert ist. Ob eine Wand
// zwischen Bot und Gegner steht, legt er selbst fest (window.__LOS: true = freie Sicht, false = Wand dazwischen). So hängt das Ergebnis weder von der Karte
// noch vom Zufall ab. Explosionen und Kugeln prüft er an echten Wänden der Karten.
const L=require('./lib'),{check,done}=L;
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10},OP={mode:'solo',nick:'Test',gfx:'schnell'};
// Nur in der Test-Kopie: Zugriff auf Bot-Steuerung, Wiedereinstieg und neue Runde; Sicht von außen festlegbar; Höhe jeder Explosion mitschreiben
const ACC='MAPS,botIn:(p,dt)=>botInput(p,dt),resp:p=>respawn(p),newRound:()=>newRound(),pause:v=>togglePause(v),wallAt:(x,y,r,h)=>wallAt(x,y,r,h),dim:()=>({W,H}),boom:(x,y,r,d,s,h)=>explode(x,y,r,d,s,h),mb:(o,dt)=>moveBounce(o,dt,false,false),cone:(p,a)=>coneEnemy(p,a),';
const pat=s=>s.replace('window.__T={','window.__T={'+ACC).replace('function losRaw(a,b){','function losRaw(a,b){if(window.__LOS!=null)return window.__LOS;')
  .replace('function explode(x,y,rad,dmg,src,h){','function explode(x,y,rad,dmg,src,h){if(window.__EX)window.__EX.push(h||0);');
// Hilfen im Browser. Bot B und ich stehen auf einer Linie (ich rechts von ihm), alle anderen sind aus dem Spiel.
// Die Waffe des Bots: Kugeln mit 800 px/s, 0,8 s Flugzeit (Reichweite 640 px), Einzelfeuer.
const HELP=()=>{const G=__T.G(),me=__T.me(),B=G.players.find(p=>p.bot&&p!==me);
  window.__B={G,me,B,
    setz(abst,diff,geist){for(const q of G.players)if(q!==me&&q!==B)q.alive=false;if(G.event==='fog')G.event=null;G.bullets=[];
      B.alive=true;me.alive=true;me.hp=me.st.maxHp;B.x=600;B.y=600;me.x=B.x+abst;me.y=B.y;me.vx=me.vy=B.vx=B.vy=0;
      B.st=Object.assign({},B.st,{ghost:geist?1:0,bspd:800,range:.8,rate:3,explode:0});
      Object.assign(B.bot,{diff,t:0,tgt:null,los:false,seeT:0,lsT:0,lsx:null,lsy:null,seen:null})},
    // n Schritte zu je dt Sekunden; Ergebnis: Spielzeiten der Schritte, in denen der Bot schießen will
    lauf(n,dt){const z=[];for(let i=0;i<n;i++){G.time+=dt;if(__T.botIn(B,dt).fire)z.push(G.time)}return z}}};
(async()=>{
  const t=await L.open({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)},patch:pat});await L.toMenu(t);
  await t.p.evaluate(()=>{const o=__T.opt;o.gm='dm';o.map=__T.MAPS.findIndex(m=>m.n==='Vulkankrater')});
  check(await L.start(t,'dm'),'Deathmatch startet');
  await t.p.evaluate(()=>{__T.pause(true)});await t.p.evaluate(HELP);
  const bot=await t.p.evaluate(()=>!!window.__B.B);check(bot,'Bot gefunden');if(!bot){await t.close();return done()}

  console.log('\n1 · Sicht: Wände verdecken den Blick, auch mit dem Perk Geisterkugeln');
  // Bis 0.28 sah ein Bot mit Geisterkugeln durch jede Wand: Er zielte und schoss auf Gegner, die er nie gesehen hatte.
  // Gemessen im echten Spiel mit 0.28 (Bot schwer, Spieler hinter einer Mauer, 3 × 8 s): 148 Schüsse, davon 131 ohne Sicht in den 1,6 s davor.
  {const r=await t.p.evaluate(()=>{const H=window.__B,o={};
     window.__LOS=false;H.setz(320,'normal',1);o.nieGesehen=H.lauf(60,.05).length;
     window.__LOS=true;H.setz(320,'normal',1);o.freieSicht=H.lauf(60,.05).length;
     // Erst sichtbar, dann hinter der Wand: Mit Geisterkugeln darf er noch kurz dorthin schießen (bis 1,5 s), danach nicht mehr
     H.setz(320,'normal',1);o.vorher=H.lauf(40,.05).length;window.__LOS=false;const t0=H.G.time,z=H.lauf(80,.05);
     o.danach=z.length;o.letzterSchussNachS=z.length?+(z[z.length-1]-t0).toFixed(2):null;
     // Ohne Geisterkugeln: Schluss, sobald der Gegner hinter der Wand ist – auch wenn der Bot gerade kein neues Ziel sucht
     window.__LOS=true;H.setz(320,'normal',0);H.lauf(40,.05);H.B.bot.t=99;window.__LOS=false;o.ohneGeistDanach=H.lauf(10,.05).length;
     // Mit Geisterkugeln: Geht der Gegner hinter der Wand 3 m zur Seite, zielt der Bot weiter auf den Punkt, wo er ihn zuletzt gesehen hat
     const ad=(a,b)=>Math.abs(Math.atan2(Math.sin(a-b),Math.cos(a-b)));window.__LOS=true;H.setz(320,'normal',1);H.lauf(40,.05);window.__LOS=false;H.me.y+=300;H.lauf(16,.05);
     o.zielZuletztGesehen=+ad(H.B.bot.aim,0).toFixed(2);o.zielEchterOrt=+ad(H.B.bot.aim,Math.atan2(H.me.y-H.B.y,H.me.x-H.B.x)).toFixed(2);
     // Zielhilfe für Spieler (Controller, Touch) mit Geisterkugeln: Bot steht genau in Blickrichtung, einmal hinter einer Wand, einmal frei
     const me=H.me,st0=me.st;me.st=Object.assign({},st0,{ghost:1});H.setz(320,'normal',0);me.aim=Math.PI;
     window.__LOS=false;o.zielhilfeWand=__T.cone(me,.3)===H.B;window.__LOS=true;o.zielhilfeFrei=__T.cone(me,.3)===H.B;me.st=st0;
     window.__LOS=null;return o});
   check(r.nieGesehen===0,'Bot mit Geisterkugeln schießt nicht auf einen Gegner hinter einer Wand, den er nie gesehen hat',r);
   check(r.freieSicht>0,'Gegenprobe: Bei freier Sicht schießt er',r);
   check(r.vorher>0&&r.danach>0&&r.letzterSchussNachS<=1.55,'Verschwindet der Gegner hinter einer Wand, schießt der Bot mit Geisterkugeln höchstens 1,5 s weiter',r);
   check(r.ohneGeistDanach===0,'Bot ohne Geisterkugeln hört sofort auf, wenn der Gegner hinter einer Wand verschwindet',r);
   check(r.zielZuletztGesehen<.3&&r.zielEchterOrt>.45,'Mit Geisterkugeln zielt er dorthin, wo er den Gegner zuletzt gesehen hat, nicht auf den verdeckten Gegner',r);
   check(r.zielhilfeWand===false,'Zielhilfe (Controller, Touch) mit Geisterkugeln erfasst keinen Gegner hinter einer Wand',r);
   check(r.zielhilfeFrei===true,'Gegenprobe: Ohne Wand erfasst die Zielhilfe den Gegner',r)}

  console.log('\n2 · Ausweichen: nur vor Kugeln, die von vorn kommen');
  // Bis 0.28 wich ein Bot auch Kugeln aus, die ihn von hinten anflogen. Verglichen wird ein Schritt der Bot-Steuerung ohne Kugel,
  // mit einer Kugel 1,5 m hinter ihm und mit einer Kugel 1,5 m vor ihm (Zufall dabei festgelegt).
  {const r=await t.p.evaluate(()=>{const H=window.__B,G=H.G,B=H.B,me=H.me;window.__LOS=true;H.setz(320,'schwer',0);H.lauf(10,.05);B.bot.aim=0;B.bot.t=99;B.bot.strafe=-1;
     const snap=Object.assign({},B.bot),t0=G.time,R=Math.random;
     const eins=q=>{for(const k of Object.keys(B.bot))if(!(k in snap))delete B.bot[k];Object.assign(B.bot,snap);G.time=t0;Math.random=()=>.5;
       if(q)G.bullets.push(Object.assign({o:me},q));try{const r=__T.botIn(B,.1);return[r.mx,r.my]}finally{if(q)G.bullets.pop();Math.random=R}};
     const ohne=eins(null),hinten=eins({x:B.x-150,y:B.y,vx:900,vy:0}),vorn=eins({x:B.x+150,y:B.y,vx:-900,vy:0});
     const d=a=>+Math.hypot(a[0]-ohne[0],a[1]-ohne[1]).toFixed(3);window.__LOS=null;return{hinten:d(hinten),vorn:d(vorn)}});
   check(r.hinten<.01,'Eine Kugel von hinten ändert die Bewegung des Bots nicht',r);
   check(r.vorn>.05,'Gegenprobe: Einer Kugel von vorn weicht er aus',r)}

  console.log('\n3 · Reichweite: Der Bot schießt nur, wenn die Kugel ankommt');
  // Bis 0.28 schoss er bis 115 % der Reichweite; die Kugeln verschwanden vor dem Ziel.
  {const r=await t.p.evaluate(()=>{const H=window.__B,R=800*.8;window.__LOS=true;
     H.setz(Math.round(R*1.08),'normal',0);const weit=H.lauf(60,.05).length;H.setz(Math.round(R*.9),'normal',0);const nah=H.lauf(60,.05).length;
     window.__LOS=null;return{reichweitePx:R,weit,nah}});
   check(r.weit===0,'Gegner knapp außer Reichweite (108 %): Der Bot schießt nicht',r);
   check(r.nah>0,'Gegenprobe: In Reichweite (90 %) schießt er',r)}

  console.log('\n4 · Explosionen: Wände und Türme halten die Druckwelle auf');
  // Bis 0.28 prüfte eine Explosion nur den Abstand: Sie traf durch Wände hindurch und vom Fuß eines Turms bis hinauf.
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),D=__T.dim(),o={};
     const frei=(x,y,r)=>x>r+10&&y>r+10&&x<D.W-r-10&&y<D.H-r-10&&!__T.wallAt(x,y,r+4,20);
     const offen=(ax,ay,bx,by)=>{const n=Math.ceil(Math.hypot(bx-ax,by-ay)/8);for(let i=0;i<=n;i++)for(const h of[5,40,80,120])if(__T.wallAt(ax+(bx-ax)*i/n,ay+(by-ay)*i/n,2,h))return false;return true};
     for(const q of G.players)if(q!==me)q.alive=false;me.st=Object.assign({},me.st,{dodge:0,block:0,maxHp:1000});me.shUp=false;me.domeN=0;me.alive=true;
     const setz=(x,y,fz)=>{me.x=x;me.y=y;me.z=0;me.fz=fz||0;me.vx=me.vy=0;me.cr=false;me.spP=0;me.hp=1000};
     // Explosion mit Radius 150 (so groß wie die Todesbombe), damit Mauer und Gegenprobe sicher im Radius liegen
     const knall=(x,y,h)=>{const h0=me.hp;__T.boom(x,y,150,32,null,h||0);return Math.round(h0-me.hp)};
     // Mauer: ich 40 px hinter der Mauer, Explosion 30 px davor; der Abstand liegt im Radius der Explosion
     for(const q of G.map.parts.filter(q=>q.h0<=0&&q.h1>=130&&Math.max(q.r[2],q.r[3])>=200&&Math.min(q.r[2],q.r[3])<=70)){const w=q.r,hz=w[2]>=w[3],cx=w[0]+w[2]/2,cy=w[1]+w[3]/2,half=(hz?w[3]:w[2])/2;
       for(const sg of[1,-1]){const nx=hz?0:sg,ny=hz?sg:0,mx=cx+nx*(half+40),my=cy+ny*(half+40),ex=cx-nx*(half+30),ey=cy-ny*(half+30);if(!frei(mx,my,24)||!frei(ex,ey,10))continue;
         setz(mx,my);o.mauer={dicke:hz?w[3]:w[2],abstand:Math.round(Math.hypot(mx-ex,my-ey)),schaden:knall(ex,ey)};break}if(o.mauer)break}
     // Gegenprobe: gleicher Abstand auf freier Fläche
     const A=o.mauer?o.mauer.abstand:100;for(let i=0;i<3000&&!o.frei;i++){const x=150+Math.random()*(D.W-300),y=150+Math.random()*(D.H-300);if(!frei(x,y,24)||!frei(x+A,y,10)||!offen(x,y,x+A,y))continue;setz(x,y);o.frei={abstand:A,schaden:knall(x+A,y)}}
     // Turm oder Kiste: ich oben in der Mitte, Explosion am Boden 20 px neben der Kante
     for(const f of(G.map.floors||[]).filter(f=>f.h>=70&&f.r[2]>=60&&f.r[3]>=60&&f.r[2]<=200&&f.r[3]<=200)){const w=f.r,cx=w[0]+w[2]/2,cy=w[1]+w[3]/2;
       for(const[ex,ey]of[[w[0]-20,cy],[w[0]+w[2]+20,cy],[cx,w[1]-20],[cx,w[1]+w[3]+20]]){if(!frei(ex,ey,10))continue;
         setz(cx,cy,f.h);o.turm={hoehe:f.h,abstand:Math.round(Math.hypot(cx-ex,cy-ey)),schaden:knall(ex,ey)};
         // Gegenprobe: Explosion oben auf demselben Turm
         setz(cx,cy,f.h);o.turmOben={schaden:knall(cx+Math.min(30,w[2]/2-5),cy,f.h)};
         // Geworfene Granate liegt oben auf demselben Turm: Sie explodiert dort oben (bis 0.28 in Bodenhöhe darunter)
         window.__EX=[];setz(cx+60,cy,0);G.grens.push({x:cx,y:cy,vx:0,vy:0,r:8,t:.03,th:1,h:f.h+5,vh:0,o:me,ci:me.i});__T.rk.run(4,1/60);
         o.granate={turm:f.h,explosionshoehe:window.__EX.length?window.__EX[0]:null};window.__EX=null;break}if(o.turm)break}
     setz(me.x,me.y,0);return o});
   check(!!r.mauer&&r.mauer.abstand<150&&r.mauer.schaden===0,'Explosion vor einer Mauer: Wer dahinter steht, bekommt keinen Schaden',r.mauer||'keine passende Mauer');
   check(!!r.frei&&r.frei.schaden>0,'Gegenprobe: Im selben Abstand ohne Wand gibt es Schaden',r.frei||'keine freie Fläche');
   check(!!r.turm&&r.turm.schaden===0,'Explosion am Fuß eines Turms: Wer oben steht, bekommt keinen Schaden',r.turm||'kein Turm');
   check(!!r.turmOben&&r.turmOben.schaden>0,'Gegenprobe: Explosion oben auf dem Turm trifft',r.turmOben||'kein Turm');
   check(!!r.granate&&r.granate.explosionshoehe===r.granate.turm,'Granate oben auf dem Turm explodiert dort oben, nicht in Bodenhöhe',r.granate||'kein Turm')}

  console.log('\n5 · Gedächtnis: nach dem eigenen Tod und in einer neuen Runde');
  // Bis 0.28 behielt ein Bot über Tod und Runden hinweg Ziel, Sicht und Reaktionszeit: Nach dem Wiedereinstieg konnte er ohne Reaktionszeit schießen.
  {const r=await t.p.evaluate(()=>{const H=window.__B,B=H.B,me=H.me,m=()=>({ziel:B.bot.tgt===me,sicht:!!B.bot.los,seeT:+(B.bot.seeT||0).toFixed(2),lsT:+Math.max(0,B.bot.lsT||0).toFixed(2)});
     window.__LOS=true;H.setz(320,'normal',0);H.lauf(40,.05);const vor=m();__T.resp(B);const nachTod=m();
     H.setz(320,'normal',0);H.lauf(40,.05);window.__LOS=null;__T.newRound();return{vor,nachTod,nachRunde:m()}});
   check(r.vor.ziel&&r.vor.sicht&&r.vor.seeT>1,'Gegenprobe: Vorher hat der Bot sein Ziel im Blick',r.vor);
   const leer=x=>!x.ziel&&!x.sicht&&x.seeT===0&&x.lsT===0;
   check(leer(r.nachTod),'Nach dem eigenen Tod fängt der Bot von vorn an (kein altes Ziel, Reaktionszeit gilt wieder)',r.nachTod);
   check(leer(r.nachRunde),'In einer neuen Runde ebenso',r.nachRunde)}

  console.log('\n6 · Kugeln: Sie fliegen nicht durch dünne Wände');
  // Bis 0.28 prüfte eine Kugel nur, wo sie nach einem Schritt landet. Ein Schritt dauert bis zu 33 ms (niedrige Bildrate, schwache Geräte); eine schnelle
  // Kugel kommt darin weiter, als eine dünne Wand dick ist, und sprang darüber. Die dünnste Wand aller Karten ist 20 cm dick (Blechbunker).
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),o={};
     const ki=__T.MAPS.findIndex(m=>m.n==='Blechbunker');__T.loadMap(ki);for(const q of G.players)if(q!==me)q.alive=false;
     const w=G.map.parts.filter(q=>q.h0<=40&&q.h1>=40&&Math.min(q.r[2],q.r[3])<=20&&Math.max(q.r[2],q.r[3])>=200).map(q=>q.r)[0];if(!w)return{fehlt:true};
     const vert=w[2]<w[3],mid=vert?w[1]+w[3]/2:w[0]+w[2]/2,hinter=b=>vert?b.x>w[0]+w[2]+b.r:b.y>w[1]+w[3]+b.r;o.wand={dicke:Math.min(w[2],w[3])};
     // a) Kugel fliegt aus 1,2 m auf die Wand zu: 1600 und 2400 px/s, Kugel und Schrotkugel, je 40 Startpunkte, Schritte von 33 ms
     let n=0,durch=0;for(const v of[1600,2400])for(const rr of[6,2.4])for(let k=0;k<40;k++){const ph=k/40*v*.033;
       const b=vert?{x:w[0]-120-ph,y:mid,vx:v,vy:0,r:rr,h:40}:{x:mid,y:w[1]-120-ph,vx:0,vy:v,r:rr,h:40};let hit=false;
       for(let i=0;i<20&&!hit;i++)hit=!!__T.mb(b,.033);n++;if(!hit||hinter(b))durch++}
     o.flug={schuesse:n,durch};
     // b) Roboter steht direkt an der Wand und schießt darauf (echter Schuss, Kugel startet 32 cm vor seiner Mitte, also in der Wand)
     me.alive=true;me.z=0;me.fz=0;me.cr=false;me.ads=false;me.sprV=0;me.pt=0;const R=me.st.radius;let m=0,mdurch=0;
     me.st=Object.assign({},me.st,{bspd:1600,count:1,sg:0,spread:0,inacc:0,bigshot:0,explode:0,ghost:0});
     for(const dt of[1/60,.033])for(let k=0;k<20;k++){const off=(k-10)*8;
       if(vert){me.x=w[0]-R-.5;me.y=mid+off;me.aim=0}else{me.x=mid+off;me.y=w[1]-R-.5;me.aim=Math.PI/2}
       G.bullets=[];__T.shoot(me);for(const b of G.bullets){let hit=false;for(let i=0;i<20&&!hit;i++)hit=!!__T.mb(b,dt);m++;if(!hit||hinter(b))mdurch++}}
     G.bullets=[];o.anWand={schuesse:m,durch:mdurch};return o});
   check(!r.fehlt&&r.flug.schuesse===160&&r.flug.durch===0,'Schnelle Kugeln bei niedriger Bildrate fliegen nicht durch die dünnste Wand',r);
   check(!r.fehlt&&r.anWand.schuesse===40&&r.anWand.durch===0,'Wer direkt an einer dünnen Wand steht, schießt nicht hindurch',r)}

  check(t.errs.length===0,'keine Fehler',t.errs.slice(0,2));await t.close();done()})();
