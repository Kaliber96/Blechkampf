// Waffen und Ausrüstung zu 0.31: Aufsätze wirken auch bei Pump und Scharfschützengewehr, Weste und Helm zählen auch in Gun Game und Zombies,
// Kugeln kommen sichtbar aus der Waffe (statt aus der Körpermitte) und ihr Leuchtschweif ragt nicht mehr nach hinten durch den Roboter.
// Mit 0.30 schlagen 19 der 33 Prüfungen fehl. Es bestehen dort nur die Gegenproben, die Zeilen „… startet“ und „Keine JavaScript-Fehler“.
const L=require('./lib'),{check,done}=L;
// Weste 3 (Kampfpanzer: 26 % weniger Schaden) und Helm 1 (Kopftreffer nur +10 %) gehören dem Test-Spieler und sind angelegt
const PR={tut:2,xp:500,day:'x',coins:1000,gems:10,arm:{v:[3],h:[1]}},OP={mode:'solo',nick:'Test',gfx:'schnell',vest:3,helm:1};
// Nur in der Test-Kopie: Zugriff auf Ausrüstung und die Zeichnung der Kugeln (Schießen und Schaden bringt tests/lib.js schon mit)
const ACC='al:w=>applyLoadout(base(),w),mkB:(p,a,x,y)=>mkBullet(p,a,x,y),ggSet:(p,l)=>ggSet(p,l,true),zmEq:p=>zmEquip(p),'+
  'uw:()=>updateWorld(0),BP:()=>bulPool,dim:()=>({W,H}),VSr:()=>VS,';
const pat=s=>s.replace('window.__T={','window.__T={'+ACC);
const open=async(o)=>{const t=await L.open(Object.assign({ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)},patch:pat},o||{}));await L.toMenu(t);return t};
const zz=ms=>new Promise(r=>setTimeout(r,ms)),fehler=[];
const r3=v=>Math.round(v*1000)/1000,r1=v=>Math.round(v*10)/10;
(async()=>{
  console.log('\n1 · Aufsätze wirken auch bei Pump und Scharfschützengewehr');
  // Bis 0.30 hatten beide Waffen die Streuung 0: Visier, Kompensator und Griff („−30 % Streuung“) änderten nichts, obwohl sie Münzen kosten.
  // Seit 0.31 machen sie die Schrotgarbe der Pump enger. Das Scharfschützengewehr streut aus der Hüfte leicht (wie die Pistolen), die Aufsätze
  // verringern das; beim Zielen trifft es weiter punktgenau.
  let t=await open();
  check(await L.start(t,'train'),'Training startet');await zz(600);
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),o={};me.cr=false;me.z=0;me.sprV=0;me.aim=0;me.pt=0;
     // Größte Abweichung der Kugeln von der Zielrichtung über 60 Schüsse
     const streu=(wp,ads)=>{me.st=__T.al(wp);me.ads=!!ads;let mx=0;for(let i=0;i<60;i++){G.bullets.length=0;__T.shoot(me);for(const b of G.bullets)mx=Math.max(mx,Math.abs(Math.atan2(b.vy,b.vx)))}G.bullets.length=0;me.ads=false;return mx};
     o.pump=streu([3,0,0,0,0,0,0,0]);o.pumpAuf=streu([3,2,2,0,2,0,0,0]); // Holo-Visier ×0,6 · Kompensator ×0,7 · Laser ×0,7 = ×0,29
     o.pumpGriff=streu([3,0,0,0,1,0,0,0]); // nur Vordergriff: ×0,8
     o.sn=streu([7,0,0,0,0,0,0,0]);o.snAuf=streu([7,3,2,0,2,0,0,0]); // Zielfernrohr ×0,4 · Kompensator ×0,7 · Laser ×0,7 = ×0,2
     o.snZiel=streu([7,0,0,0,0,0,0,0],true);o.ak=streu([4,0,0,0,0,0,0,0]);o.akAuf=streu([4,2,2,0,2,0,0,0]);
     me.st=__T.al(me.wp);me.ammo=me.st.mag;return o});
   const z=Object.fromEntries(Object.entries(r).map(([k,v])=>[k,r3(v)]));
   check(r.pump>.05&&r.pump<=.0701,'Gegenprobe: Die Pump streut ohne Aufsätze wie bisher (Garbe bis 0,07)',z.pump);
   check(r.pumpAuf<r.pump*.4&&r.pumpAuf>.01,'Pump: Holo-Visier, Kompensator und Laser machen die Garbe deutlich enger',{ohne:z.pump,mit:z.pumpAuf});
   check(r.pumpGriff<r.pump*.9&&r.pumpGriff>r.pump*.7,'Pump: Der Vordergriff allein bringt seine −20 %',{ohne:z.pump,mit:z.pumpGriff});
   check(r.sn>.012&&r.sn<=.0201,'Scharfschützengewehr: aus der Hüfte leichte Streuung (bis 0,02, wie die Pistolen)',z.sn);
   check(r.snAuf<r.sn*.35&&r.sn>0,'Scharfschützengewehr: Zielfernrohr, Kompensator und Laser verringern sie',{ohne:z.sn,mit:z.snAuf});
   check(r.snZiel<1e-9,'Gegenprobe: Beim Zielen trifft das Scharfschützengewehr punktgenau',z.snZiel);
   check(r.akAuf<r.ak*.45&&r.ak>.03,'Gegenprobe: Bei der AK-47 wirken die Aufsätze wie bisher',{ohne:z.ak,mit:z.akAuf})}

  console.log('\n2 · Kugeln kommen sichtbar aus der Waffe');
  // Bis 0.30 wurden Kugeln auf der Ziellinie vor der Körpermitte gezeichnet: Bei anderen Robotern sah das aus wie „aus dem Mund“, in der eigenen
  // Ich-Sicht kamen sie mittig von unten, obwohl die Waffe rechts im Bild ist. Dazu ragte der Leuchtschweif in den ersten Bildern nach hinten durch
  // den Roboter. Seit 0.31 erscheint die gezeichnete Kugel sofort an der Mündung, wächst aus ihr heraus und läuft auf den ersten 2,4 m auf ihre echte
  // Bahn. Die Flugbahn selbst (und damit jeder Treffer) bleibt unverändert.
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),D=__T.dim(),o={};
     // Ein zweiter Roboter, von außen gesehen: Übungsziel oder Bot
     const bot=G.players.find(p=>p!==me&&p.alive);if(!bot)return{fehlt:'kein zweiter Roboter'};
     me.cr=false;me.z=0;me.aim=.3;me.pt=0;me.ads=false;me.adsV=0;bot.aim=1.1;bot.pt=0;bot.cr=false;bot.crV=0;
     // Kugel fd Pixel vor dem Schützen auf seiner Ziellinie; gemessen wird, wo und wie lang sie gezeichnet wird:
     // seit = nach rechts, vor = weiter vorn, tief = unter der echten Höhe, ende = so weit vor dem Schützen liegt das hintere Ende von Kugel und Schweif
     const mess=(p,fd,roh,ab)=>{const a=p.aim,x=p.x+Math.cos(a)*fd,y=p.y+Math.sin(a)*fd;let b=__T.mkB(p,a,x,y);if(roh)b={x:b.x,y:b.y,vx:b.vx,vy:b.vy,r:b.r,ci:b.ci,gh:false,h:b.h,vh:b.vh}; // roh: so kommt die Kugel beim Online-Gast an
       if(ab)b.mo=1; // ab: Die Kugel ist schon von einer Wand abgeprallt
       G.bullets.length=0;G.bullets.push(b);__T.uw();const M=__T.BP()[0],m=M.position,gx=m.x*100+D.W/2,gy=m.z*100+D.H/2,dx=gx-b.x,dy=gy-b.y;G.bullets.length=0;
       const vor=Math.cos(a)*dx+Math.sin(a)*dy,voll=b.r/100*1.1*Math.min(10,Math.max(2.6,Math.hypot(b.vx,b.vy,b.vh||0)/720*5));
       return{seit:-Math.sin(a)*dx+Math.cos(a)*dy,vor,tief:b.h-m.y*100,ende:fd+vor-2.8*M.scale.x*100,voll:M.scale.x/voll,sicht:M.visible?1:0,echt:Math.abs(b.x-x)+Math.abs(b.y-y)}};
     o.bot33=mess(bot,33);o.bot45=mess(bot,45);o.bot150=mess(bot,150);o.bot260=mess(bot,260);o.bot470=mess(bot,470);o.gast45=mess(bot,45,true);o.ab150=mess(bot,150,false,true);
     o.ich33=mess(me,33);o.ich45=mess(me,45);o.ich150=mess(me,150);o.ich260=mess(me,260);me.adsV=1;o.ziel45=mess(me,45);me.adsV=0;
     // Echte Schüsse: Die Kugel startet wie bisher auf der Ziellinie vor der Körpermitte
     G.bullets.length=0;me.st=__T.al([4,0,0,0,0,0,0,0]);me.st.inacc=0;me.ammo=9;__T.shoot(me);const b=G.bullets[0];o.start=b?{seit:-Math.sin(me.aim)*(b.x-me.x)+Math.cos(me.aim)*(b.y-me.y),vor:Math.cos(me.aim)*(b.x-me.x)+Math.sin(me.aim)*(b.y-me.y),richtung:Math.atan2(b.vy,b.vx)-me.aim}:null;G.bullets.length=0;
     // Mündungsfeuer eines anderen Roboters: letzter Lichtfleck nach seinem Schuss
     const n0=G.parts.length;bot.st=__T.al([4,0,0,0,0,0,0,0]);bot.ammo=9;__T.shoot(bot);const g=G.parts.slice(n0).find(q=>q.k==='g');G.bullets.length=0;
     o.feuer=g?{seit:-Math.sin(bot.aim)*(g.x-bot.x)+Math.cos(bot.aim)*(g.y-bot.y),vor:Math.cos(bot.aim)*(g.x-bot.x)+Math.sin(bot.aim)*(g.y-bot.y),h:g.h}:null;
     o.radius=bot.st.radius;o.vs=__T.VSr();me.st=__T.al(me.wp);me.ammo=me.st.mag;
     // Echter Abpraller: eine Kugel mit einem Abpraller kurz vor dem rechten Kartenrand – das Spiel lässt sie gleich selbst an der Wand abprallen
     const ab=__T.mkB(bot,0,D.W-40,D.H/2);ab.bn=1;ab.l=5;ab.dmg=0;G.bullets.push(ab);window.__ab=ab;return o});
   await zz(350);const ab=await t.p.evaluate(()=>{const b=window.__ab,G=__T.G();G.bullets.length=0;return{abgeprallt:b.vx<0,gemerkt:b.mo|0}});
   const k=o=>o&&Object.fromEntries(Object.entries(o).map(([a,b])=>[a,r1(b)]));
   if(r.fehlt)check(false,'Zweiter Roboter fürs Messen vorhanden',r.fehlt);
   else{const m=r.vs*r.radius/22,soll=25*m,mue=41*m; // Am Modell sitzt die Waffe 25 cm rechts der Mitte, die Mündung des Blasters 41 cm vor ihr
     check(Math.abs(r.bot33.seit-soll)<2&&r.bot33.tief>3&&Math.abs(33+r.bot33.vor-mue)<3&&r.bot33.sicht===1,'Anderer Roboter: Die Kugel erscheint sofort an der Mündung seiner Waffe statt vor der Körpermitte',{sollSeit:r1(soll),sollVor:r1(mue),...k(r.bot33)});
     check(r.bot150.seit>4&&r.bot150.seit<r.bot33.seit-6,'… und läuft dann zur echten Bahn',k(r.bot150));
     check(Math.abs(r.bot260.seit)<.5&&Math.abs(r.bot260.tief)<.5&&Math.abs(r.bot260.vor)<.5,'Gegenprobe: Ab 2,4 m wird sie genau dort gezeichnet, wo sie ist',k(r.bot260));
     check(Math.abs(r.gast45.seit-r.bot45.seit)<.5&&r.gast45.seit>soll*.8,'Auch beim Online-Gast (Kugel ohne Zusatzangaben) kommt sie aus der Waffe',k(r.gast45));
     check(r.bot45.ende>mue-2&&r.ich45.ende>40,'Kugel und Leuchtschweif ragen nicht mehr nach hinten durch den Roboter (sie wachsen aus der Mündung heraus)',{andererRoboter:r1(r.bot45.ende),ichSicht:r1(r.ich45.ende),muendung:r1(mue)});
     check(Math.abs(r.bot470.voll-1)<.01&&r.bot470.sicht===1,'Gegenprobe: Weiter draußen hat die Kugel ihre volle Länge wie bisher',r3(r.bot470.voll));
     // Ein Abpraller, der dicht an seinem Schützen vorbeifliegt, darf nicht wie ein neuer Schuss aus der Waffe aussehen
     check(ab.abgeprallt&&ab.gemerkt===1,'Prallt eine Kugel von einer Wand ab, merkt sie sich das',ab);
     check(Math.abs(r.ab150.seit)<.5&&Math.abs(r.ab150.vor)<.5&&Math.abs(r.ab150.tief)<.5&&Math.abs(r.ab150.voll-1)<.01,'Gegenprobe: Eine abgeprallte Kugel wird auch dicht bei ihrem Schützen dort gezeichnet, wo sie ist',k(r.ab150));
     check(r.ich33.seit>12&&r.ich33.seit<22&&r.ich33.tief>10&&r.ich33.tief<22&&r.ich33.sicht===1,'Eigene Ich-Sicht: Die Kugel erscheint unten rechts an der Waffe',k(r.ich33));
     check(r.ich150.seit>2&&r.ich150.seit<r.ich33.seit-4&&Math.abs(r.ich260.seit)<.5&&Math.abs(r.ich260.tief)<.5,'… läuft ins Fadenkreuz und fliegt ab 2,4 m auf ihrer echten Bahn',{bei150:k(r.ich150),bei260:k(r.ich260)});
     check(Math.abs(r.ziel45.seit)<1&&r.ziel45.tief>5&&r.ziel45.tief<14,'Gegenprobe: Beim Zielen kommt sie weiter mittig von unten (die Waffe ist dann in der Bildmitte)',k(r.ziel45));
     check(Math.max(r.bot45.echt,r.ich45.echt,r.bot150.echt)<1e-6&&r.start&&Math.abs(r.start.seit)<.01&&Math.abs(r.start.richtung)<1e-6&&Math.abs(r.start.vor-(r.radius+10))<.5,'Gegenprobe: Die Flugbahn ist unverändert (Start auf der Ziellinie, genau in Zielrichtung)',k(r.start));
     check(r.feuer&&Math.abs(r.feuer.seit-soll)<3&&r.feuer.vor>mue-3,'Das Mündungsfeuer anderer Roboter sitzt an der Mündung',k(r.feuer))}}
  fehler.push(...t.errs);await t.close();

  console.log('\n3 · Weste und Helm zählen auch im Gun Game');
  // Bis 0.30 setzten Gun Game und Zombies beim Austauschen der Waffe auch Weste und Helm auf „keine“.
  t=await open();
  check(await L.start(t,'gg'),'Gun Game startet');await zz(500);
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),o={};o.wp=me.wp.slice(0,7);o.armor=me.st.armor||1;o.headM=me.st.headM;
     me.spT=0;me.shUp=false;me.spP=0;me.hp=me.st.maxHp;__T.hurt(me,50,null,{dodge:false,block:false});o.schaden=me.st.maxHp-me.hp;
     me.hp=me.st.maxHp;__T.hurt(me,40,null,{dodge:false,block:false,head:true});o.kopf=me.st.maxHp-me.hp;me.hp=me.st.maxHp;
     __T.ggSet(me,5);o.nachWechsel={wp:me.wp.slice(0,7),armor:me.st.armor||1,headM:me.st.headM};__T.ggSet(me,0);
     o.bots=G.players.filter(p=>p!==me).map(p=>p.wp[5]+'/'+p.wp[6]).join(' ');return o});
   check(r.wp[5]===3&&r.wp[6]===1,'Die eigene Weste und der eigene Helm sind angelegt',r.wp);
   check(Math.abs(r.schaden-37)<.6,'50 Schaden werden mit dem Kampfpanzer zu 37',r1(r.schaden));
   check(Math.abs(r.kopf-40*1.1*.74)<.6,'Kopftreffer: mit Helm nur +10 % statt +35 %',r1(r.kopf));
   check(r.nachWechsel.wp[5]===3&&r.nachWechsel.wp[6]===1&&Math.abs(r.nachWechsel.armor-.74)<.001,'Nach dem Aufstieg zur nächsten Waffe bleiben beide',r.nachWechsel);
   check(/^(0\/0 ?)+$/.test(r.bots+' '),'Gegenprobe: Bots auf „Normal“ tragen weiter weder Weste noch Helm',r.bots)}
  fehler.push(...t.errs);await t.close();

  console.log('\n4 · Weste und Helm zählen auch bei Zombies');
  t=await open();
  check(await L.start(t,'zm'),'Zombies startet');await zz(500);
  {const r=await t.p.evaluate(()=>{const G=__T.G(),me=__T.me(),o={};o.wp=me.wp.slice(0,7);o.armor=me.st.armor||1;
     me.spT=0;me.shUp=false;me.spP=0;me.hp=me.st.maxHp;__T.hurt(me,50,null,{dodge:false,block:false});o.schaden=me.st.maxHp-me.hp;me.hp=me.st.maxHp;
     __T.zmEq(me);o.nachWechsel={wp:me.wp.slice(0,7),armor:me.st.armor||1};o.waffe=me.st.wm;return o});
   check(r.wp[5]===3&&r.wp[6]===1,'Die eigene Weste und der eigene Helm sind angelegt',r.wp);
   check(Math.abs(r.schaden-37)<.6,'50 Schaden werden mit dem Kampfpanzer zu 37',r1(r.schaden));
   check(r.nachWechsel.wp[5]===3&&Math.abs(r.nachWechsel.armor-.74)<.001,'Nach einem Waffenwechsel bleibt die Weste',r.nachWechsel);
   check(r.waffe==='pistol','Gegenprobe: Gestartet wird weiter mit der Glock',r.waffe)}
  fehler.push(...t.errs);await t.close();
  check(fehler.length===0,'Keine JavaScript-Fehler',fehler.slice(0,3));
  done();
})();
