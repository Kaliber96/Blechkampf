// Tests für den Zombie-Modus:  node tests/zombies.js
const L=require('./lib.js');const{check}=L;
(async()=>{
  console.log('8) Zombie-Modus');
  const t=await L.open({vp:{width:480,height:270},patch:s=>s.replace('window.__T={','window.__T={ZB,ZVB,ZVA,zvIdle:()=>!zvBusy&&!ZVQ.length,audNew,sfxT:sfx,SND,SVOL,AU:()=>AU,setAU:c=>{AU.ctx=c},setNow:v=>{NOW=v},zmDress,mkZombie,')});const p=t.p;await L.toMenu(t);check(await L.start(t,'zm'),'Zombie-Modus startet');
  const def=await p.evaluate(()=>{const d=__T.zm.Def(),Z=__T.G().zm;return{rooms:d.rooms.length,names:d.names.length,doors:d.doors.length,doorWalls:d.doors.filter(x=>x.w&&x.w[4]==='D').length,win:d.win.length,st:d.st.length,wb:d.st.filter(s=>s.t==='w').length,perk:d.st.filter(s=>s.t==='perk').length,W:__T.G().map.sz,wbN:Z.wb.length,dO:Z.dO.length}});
  check(def.rooms===14&&def.names===14&&def.doors===19&&def.doorWalls===19&&def.win===24&&def.wb===14&&def.perk===6&&def.wbN===24&&def.dO===19,'Karte: 14 Bereiche, 19 Türen, 24 Fenster, 14 Wandkäufe, 6 Getränke',def);
  // Erreichbarkeit über das Wegfindungs-Gitter: vor dem Öffnen nur die Zentrale, danach alle Bereiche
  const reach=()=>p.evaluate(()=>{const g=__T.grid(),d=__T.zm.Def(),{GW,GH,CS,block}=g;const seen=new Uint8Array(GW*GH);const sx=Math.floor(d.spawn[0]/CS),sy=Math.floor(d.spawn[1]/CS);const q=[[sx,sy]];seen[sy*GW+sx]=1;while(q.length){const[x,y]=q.pop();for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1]]){const nx=x+dx,ny=y+dy;if(nx<0||ny<0||nx>=GW||ny>=GH||seen[ny*GW+nx]||block[ny*GW+nx])continue;seen[ny*GW+nx]=1;q.push([nx,ny])}}
    const pt=(x,y)=>!!seen[Math.floor(y/CS)*GW+Math.floor(x/CS)];return{rooms:d.rooms.map((r0,ri)=>{for(const r of d.rects.filter(q=>q[4]===ri))for(let k=0;k<40;k++){const x=r[0]+r[2]*(.15+.7*((k*7)%10)/10),y=r[1]+r[3]*(.15+.7*((k*3)%10)/10);if(pt(x,y))return 1}return 0}),nRect:d.rects.length,win:d.win.map(w=>pt(w.bx,w.by)?1:0),st:d.st.map(s=>{for(const[dx,dy]of[[0,0],[60,0],[-60,0],[0,60],[0,-60],[60,60],[-60,-60],[60,-60],[-60,60]])if(pt(s.x+dx,s.y+dy))return 1;return 0})}});
  let r=await reach();check(r.rooms.join('')==='1'+'0'.repeat(13)&&r.nRect>14,'Türen zu: nur die Zentrale ist erreichbar (Bereiche bestehen aus mehreren Rechtecken – kein Raster mehr)',{rooms:r.rooms.join(''),rechtecke:r.nRect});
  // alle Türen kaufen
  const doors=await p.evaluate(()=>{const m=__T.me(),d=__T.zm.Def(),Z=__T.G().zm;m.pts=99999;m.adm={god:true};const res=[];for(const dr of d.doors){m.x=dr.x;m.y=dr.y;const c=__T.zm.Near(m);const before=m.pts;__T.zm.Use(m);res.push(c&&c.k==='d'&&Z.dO[dr.i]===1&&before-m.pts===dr.p?1:0)}return res.join('')});
  check(doors==='1'.repeat(19),'Alle 19 Türen lassen sich kaufen und öffnen',doors);
  r=await reach();check(r.rooms.every(Boolean)&&r.win.every(Boolean)&&r.st.every(Boolean),'Türen offen: alle Bereiche, Fenster und Stationen erreichbar',{rooms:r.rooms.join(''),win:r.win.join(''),st:r.st.join('')});
  // Waffen: jede Zombie-Waffe ergibt gültige Werte
  const wp=await p.evaluate(()=>{const m=__T.me(),bad=[];__T.ZWL.forEach((e,zi)=>{m.zw=[zi];m.zs=0;m.zpap=[];__T.zm.Give(m,zi);const s=m.st;for(const k of['dmg','rate','mag','reload','count','speed'])if(!(s[k]>0)||!isFinite(s[k]))bad.push(e.n+':'+k);if(m.wp[0]!==e.w)bad.push(e.n+':wp')});m.zw=[1];m.zs=0;__T.zm.Give(m,1);return{n:__T.ZWL.length,bad}});
  check(wp.n===19&&wp.bad.length===0,'19 Waffen mit gültigen Werten',wp);
  // Wandkäufe und Getränke kaufen (Strom zuerst)
  const buy=await p.evaluate(()=>{const m=__T.me(),d=__T.zm.Def(),Z=__T.G().zm,out={w:0,perkNoPow:0,pow:0,perk:0,pap:0};m.pts=999999;
    const go=s=>{m.x=s.x;m.y=s.y;const c=__T.zm.Near(m);if(!c||c.k!=='s'||c.s!==s)return false;__T.zm.Use(m);return true};
    for(const s of d.st.filter(s=>s.t==='w')){const had=m.zw.includes(s.wi);if(go(s)&&(had||m.zw.includes(s.wi)))out.w++}
    const pk=d.st.filter(s=>s.t==='perk');go(pk[0]);out.perkNoPow=Object.keys(m.zp).length;go(d.st.find(s=>s.t==='pow'));out.pow=Z.pow?1:0;
    for(const s of pk)go(s);out.perk=Object.keys(m.zp).length;const z0=m.st.dmg;go(d.st.find(s=>s.t==='pap'));out.pap=m.st.dmg>z0*1.9?1:0;return out});
  check(buy.w===14&&buy.perkNoPow===0&&buy.pow===1&&buy.perk===4&&buy.pap===1,'Wandkäufe, Strom, Getränke (max. 4) und Aufrüster funktionieren',buy);
  // Kiste
  await p.evaluate(()=>{const m=__T.me(),d=__T.zm.Def();const s=d.st.find(s=>s.t==='box');m.x=s.x;m.y=s.y+50;__T.zm.Use(m)});await p.waitForTimeout(6000);
  const bx=await p.evaluate(()=>({zw:__T.me().zw,t:__T.G().zm.box.t}));check(bx.zw.every(z=>z>=0&&z<19)&&bx.t<=0,'Wunderkiste gibt eine gültige Waffe',bx);
  // Zombie-Arten: Runde 8 erzwingen und viele spawnen lassen
  const ty=await p.evaluate(()=>{const Z=__T.G().zm;Z.r=7;Z.brk=0;__T.zm.Next();const n=Z.toSpawn;for(let i=0;i<n;i++)__T.zm.Spawn();const c=[0,0,0,0],ZZ=__T.G().zombies;for(const z of ZZ)c[z.ty]++;
    // Welche Art erscheint, würfelt das Spiel aus (Zünder in Runde 8: 9 % je Zombie). Fehlt eine Art zufällig, weiterwürfeln, bis sie kommt – sonst fällt der Test ab und zu grundlos durch.
    let extra=0;for(let ty=0;ty<4;ty++)for(let i=0;!c[ty]&&i<800;i++){const k=ZZ.length;__T.zm.Spawn();if(ZZ.length>k){extra++;if(ZZ[ZZ.length-1].ty===ty)c[ty]++;else ZZ.pop()}}
    return{c,extra,n:ZZ.length,bad:__T.G().zombies.filter(z=>!(z.hp>0)||!(z.spd>0)||!isFinite(z.x)).length}});
  check(ty.c[0]>0&&ty.c[1]>0&&ty.c[2]>0&&ty.c[3]>0&&ty.bad===0,'Runde 8: Schlurfer, Krabbler, Kolosse und Zünder erscheinen',ty);
  // Netz-Schnappschuss übersteht JSON und erhält die Arten
  const sn=await p.evaluate(()=>{const a=JSON.parse(JSON.stringify(__T.zm.Snap()));const ids=a.Z.length/6;const tys=[];for(let i=0;i<a.Z.length;i+=6)tys.push((a.Z[i+5]>>8)&7);return{ids,max:Math.max(...tys),D:a.D,W:a.W.length}});
  check(sn.ids===ty.n&&sn.max===3&&sn.W===24&&sn.D===(1<<19)-1,'Netz-Daten enthalten Arten, Türen und Fenster',sn);
  // Simulation laufen lassen: Zombies müssen den Spieler erreichen (Spieler unverwundbar)
  // (Kein Klick ins Bild: Mit gefangener Maus läuft der unsichtbare Test-Browser nur stockend – gemessen, im echten Fenster nicht.)
  const ton=await p.evaluate(()=>{window.__zg=[];for(const n of['zgroan','zglitch']){const f=__T.SND[n];__T.SND[n]=function(d,o){window.__zg.push({n,ty:o&&o.ty,d:o&&o.d,t:__T.G().time});return f.apply(this,arguments)}}window.__zs={};for(const n of['zatk','zhurt','zrise','zscream','zstomp','zskit','ztick','zglitch','zdie','awind','acreak','adrip','afire']){const h=__T.SND[n];__T.SND[n]=function(){window.__zs[n]=(window.__zs[n]||0)+1;return h.apply(this,arguments)}}const a=__T.AU().ctx;window.__zt0=__T.G().time;return a?a.state:'fehlt'});
  await p.evaluate(()=>{const m=__T.me(),d=__T.zm.Def();m.x=d.spawn[0];m.y=d.spawn[1]});await p.waitForTimeout(15000);
  const near=await p.evaluate(()=>{const m=__T.me();const zs=__T.G().zombies.filter(z=>z.hp>0);return{alive:zs.length,near:zs.filter(z=>Math.hypot(z.x-m.x,z.y-m.y)<200).length,inside:zs.filter(z=>z.win<0).length}});
  check(near.near>0&&near.inside>3,'Zombies klettern herein und erreichen den Spieler',near);
  // Zombie-Stimmen: kommen vor, aber nicht pausenlos; jede bringt Art und Entfernung des Zombies mit.
  // Stöhnen und Störgeräusch (zglitch, gut jede fünfte Stimme) kommen vom selben Zeitgeber – beide zählen als Stimme.
  const zg=await p.evaluate(()=>{const a=window.__zg,gap=a.slice(1).map((x,i)=>x.t-a[i].t);return{n:a.length,stoer:a.filter(x=>x.n==='zglitch').length,spielzeit:+(__T.G().time-window.__zt0).toFixed(1),minPause:gap.length?+Math.min(...gap).toFixed(2):null,ok:a.every(x=>x.ty>=0&&x.ty<=3&&isFinite(x.d)&&x.d>=0)}});
  if(ton!=='running')console.log('  – nicht geprüft: Tonausgabe läuft in dieser Umgebung nicht ('+ton+'), Zombie-Stimmen im Spielverlauf ungeprüft');
  else check(zg.n>=Math.max(1,Math.floor(zg.spielzeit/5))&&zg.n<=zg.spielzeit/1.3+1&&zg.ok&&(zg.minPause===null||zg.minPause>=1.3),'Zombie-Stimmen: regelmäßig, aber kein Dauerlärm (mind. 1,3 s Abstand), mit Art und Entfernung',zg);
  // Neue Laute (ab 0.14.0-beta): Angriff, Aufstehen, Art-Geräusche – ausgelöst aus dem, was man sieht
  {const zs=await p.evaluate(()=>window.__zs);const n=(zs.zatk||0)+(zs.zrise||0)+(zs.zhurt||0)+(zs.zstomp||0)+(zs.zskit||0)+(zs.ztick||0)+(zs.zscream||0);
   if(ton!=='running')console.log('  – nicht geprüft: neue Zombie-Laute im Spielverlauf (keine Tonausgabe in dieser Umgebung)');else check(n>0,'Neue Zombie-Laute erklingen im Spielverlauf (Angriff, Aufstehen, Schritte je Art)',zs)}
  // Einrichtung der Karte (hier in der einfachen Grafikstufe des Test-Browsers): Möbel ersetzen Kisten, ohne die Hindernisse zu ändern
  {const ed=await p.evaluate(()=>{const G=__T.G(),n=__T.zmDress.n||{},fx=G.map.w.filter(w=>w.zm);return{n,fx:fx.length,fest:fx.every(w=>G.map.solid.includes(w)),lk:+(__T.ZM().lk||0).toFixed(2),strom:!!G.zm.pow}});
   check(ed.fx===34&&ed.fest&&ed.n.moebel===34,'Einrichtung: 34 Kisten und Säulen sind Möbel geworden und bleiben feste Hindernisse (Wege unverändert, siehe Erreichbarkeit oben)',{moebel:ed.fx,fest:ed.fest});
   check(ed.n.teile>300&&ed.n.netze<=45&&ed.n.boeden===10&&ed.n.lampen>20&&ed.n.notlicht===38,'Einrichtung: viele Einzelteile in wenigen Netzen, 10 eigene Böden, Lampen und 38 Notlichter an den Türen',ed.n);
   check(ed.strom&&ed.lk>.8,'Strom an: die Lampen der Karte sind hochgefahren',{strom:ed.strom,helligkeit:ed.lk})}
  // Zünder explodiert, Power-ups
  const ex=await p.evaluate(()=>{const G=__T.G(),Z=G.zm,m=__T.me();let z=G.zombies.find(z=>z.ty===3&&z.hp>0),neu=false;
    // Die Zünder der Runde können sich in den 15 Sekunden davor schon am Spieler gesprengt haben – dann einen neuen erscheinen lassen (die Art würfelt das Spiel aus)
    for(let i=0;!z&&i<600;i++){const n=G.zombies.length;__T.zm.Spawn();if(G.zombies.length>n){const q=G.zombies[G.zombies.length-1];if(q.ty===3){z=q;neu=true}else G.zombies.pop()}}
    if(!z)return{no:1};z.win=-1;z.rise=0;const o=G.zombies.find(q=>q!==z&&q.hp>0&&q.ty===0);if(o){o.win=-1;o.rise=0;o.x=z.x+40;o.y=z.y}const h0=o?o.hp:0;__T.zm.Hurt(z,1e9,m,{});return{dead:z.hp<=0,hit:o?o.hp<h0:null,neu}});
  check(ex.dead&&ex.hit!==false,'Zünder explodiert und trifft Nachbarn',ex);
  // Abwürfe sind 3D-Modelle (keine Bildtafeln) und werden animiert
  const d3=await p.evaluate(async()=>{const G=__T.G(),Z=G.zm,m=__T.me(),w=ms=>new Promise(r=>setTimeout(r,ms)),ZM=__T.ZM(),n0=Z.drops.length;for(let k=0;k<5;k++)__T.zm.Drop(m.x+600+k*90,m.y+600,k);await w(900);
    const mine=Z.drops.slice(n0),os=mine.map(d=>ZM.dr.get(d.id)),info=os.map(o=>{if(!o)return null;let me=0,sp=0;o.userData.mdl.traverse(c=>{if(c.isMesh)me++;if(c.isSprite)sp++});return{me,sp,y:+o.userData.mdl.position.y.toFixed(2),sc:+o.userData.mdl.scale.x.toFixed(2),r:o.userData.mdl.rotation.y,inScene:!!o.parent}});
    await w(250);const turn=os.every((o,i)=>o&&o.userData.mdl.rotation.y!==info[i].r);
    const gone=mine[1];Z.drops.splice(Z.drops.indexOf(gone),1);await w(120);const fading=ZM.dout.length,pick=ZM.dout[0]&&ZM.dout[0].userData.pick;for(let i=0;i<60&&ZM.dout.length;i++)await w(100);
    const res={info,turn,fading,pick,after:ZM.dout.length,left:ZM.dr.size,drops:Z.drops.length};for(const d of mine)if(d!==gone)Z.drops.splice(Z.drops.indexOf(d),1);for(let i=0;i<60&&!(ZM.dr.size===Z.drops.length&&ZM.dout.length===0);i++)await w(100);res.clean=ZM.dr.size===Z.drops.length&&ZM.dout.length===0;return res});
  check(d3.info.every(i=>i&&i.me>=2&&i.sp===0&&i.inScene&&i.y>.25&&i.y<.6&&i.sc>.4),'Abwürfe sind echte 3D-Modelle aus mehreren Teilen und schweben über dem Boden',d3.info.map(i=>i&&[i.me,i.y]));
  check(d3.turn&&d3.fading===1&&d3.pick&&d3.after===0&&d3.clean,'Abwürfe drehen sich, die Einsammel-Animation läuft ab und räumt danach auf',{dreht:d3.turn,blendetAus:d3.fading,danach:d3.after,sauber:d3.clean});
  const dr=await p.evaluate(async()=>{const G=__T.G(),Z=G.zm,m=__T.me();const w=ms=>new Promise(r=>setTimeout(r,ms));const out={};
    for(const k of[0,1,3,4,2]){const p0=m.pts;if(k===3)Z.wb=Z.wb.map(()=>2);const a0=G.zombies.filter(z=>z.hp>0).length;__T.zm.Drop(m.x,m.y,k);await w(700);out[k]={gone:!Z.drops.some(d=>Math.hypot(d.x-m.x,d.y-m.y)<80),dbl:Z.dbl>0,ins:Z.ins>0,pts:m.pts-p0,wb:Math.min(...Z.wb),alive:G.zombies.filter(z=>z.hp>0).length,a0}}return out});
  check(dr[0].gone&&dr[0].dbl&&dr[1].ins&&dr[3].wb>=5&&dr[3].pts>=200&&dr[4].pts>=500&&dr[2].alive===0&&dr[2].a0>0,'Power-ups: Doppelte Punkte, Sofort-Kill, Zimmermann, Bonus, Schrottbombe',dr);
  let rd;for(let i=0;i<80;i++){rd=await p.evaluate(()=>({r:__T.G().zm.r,st:__T.G().state}));if(rd.r>=9&&rd.st==='play')break;await p.waitForTimeout(500)}check(rd.r>=9&&rd.st==='play','Nächste Runde beginnt nach der Schrottbombe',rd);
  if(process.env.BD_BILD)await p.screenshot({path:require('path').join(process.env.BD_BILD,'zombies.png')});
  // Klang der Zombie-Stimme, ohne Lautsprecher gerechnet: alle 4 Laute × 4 Zombie-Arten. Gemessen wird nur – ob es gruselig klingt, kann kein Test hören.
  // Ton-Begrenzung: Viele Zombie-Geräusche auf einmal dürfen die Tonausgabe nicht überlasten (sonst knackt und stockt der Ton)
  {const tb=await p.evaluate(()=>{const ZB=__T.ZB,AU=__T.AU(),S=__T.SND;if(!AU.ctx||AU.ctx.state!=='running')return{aus:AU.ctx?AU.ctx.state:'kein Ton'};const me=__T.G().players[0],n={zatk:0,zdie:0},alt={};
      for(const k in n){alt[k]=S[k];S[k]=function(){n[k]++}}const r={};
      try{ZB.q.length=0;for(let i=0;i<10;i++)__T.sfxT('zatk',me.x,me.y);r.gleichzeitig=n.zatk;r.last=ZB.q.reduce((a,e)=>a+e[1],0);
        __T.sfxT('zdie',me.x,me.y);r.wichtig=n.zdie;for(const e of ZB.q)e[0]=0;__T.sfxT('zatk',me.x,me.y);r.danach=n.zatk;__T.sfxT('shoot',me.x,me.y);r.max=ZB.max}
      finally{for(const k in n)S[k]=alt[k];ZB.q.length=0}return r});
    check(tb&&tb.gleichzeitig===2&&tb.last<=tb.max,'Ton-Begrenzung: von 10 gleichzeitigen Zombie-Angriffslauten spielen nur 2',tb);
    check(tb&&tb.wichtig===1,'Wichtige Geräusche (Zombie stirbt) kommen trotz voller Begrenzung durch',tb&&tb.wichtig);
    check(tb&&tb.danach===3,'Sind die Laute verklungen, ist wieder Platz für neue',tb&&tb.danach)}
  const kl=await p.evaluate(async()=>{const AU=__T.AU();if(!AU.ctx||!window.OfflineAudioContext)return null;const real=AU.ctx,sr=44100,res=[];
    for(let kind=0;kind<4;kind++)for(let ty=0;ty<4;ty++){const off=new OfflineAudioContext(2,sr*3,sr);let err=null;__T.setAU(off);
      try{const g=off.createGain(),m=off.createChannelMerger(2),hp=off.createBiquadFilter(),hp2=off.createBiquadFilter(),lp=off.createBiquadFilter(),lp2=off.createBiquadFilter();g.gain.value=__T.SVOL.zgroan;
        hp.type=hp2.type='highpass';hp.frequency.value=hp2.frequency.value=150;lp.type=lp2.type='lowpass';lp.frequency.value=lp2.frequency.value=1600;hp.Q.value=hp2.Q.value=lp.Q.value=lp2.Q.value=-3;g.connect(m,0,0);g.connect(hp);hp.connect(hp2);hp2.connect(lp);lp.connect(lp2);lp2.connect(m,0,1);m.connect(off.destination);
        __T.setNow(.02);__T.SND.zgroan(g,{kind,ty,d:200})}catch(e){err=String(e)}__T.setAU(real);
      const b=await off.startRendering(),A=b.getChannelData(0),B=b.getChannelData(1);let pk=0,ea=0,eb=0,last=0;for(let i=0;i<A.length;i++){const v=Math.abs(A[i]);if(v>pk)pk=v;if(v>.004)last=i;ea+=A[i]*A[i];eb+=B[i]*B[i]}
      res.push({kind,ty,err,pk:+pk.toFixed(3),stimme:+(eb/Math.max(1e-12,ea)).toFixed(2),dauer:+(last/sr).toFixed(2)})}
    return res});
  if(!kl)console.log('  – nicht geprüft: Klang der Zombie-Stimme (keine Tonausgabe in dieser Umgebung)');
  else{const bad=kl.filter(r=>r.err||!(r.pk>.03&&r.pk<.2)||!(r.stimme>=.5)||!(r.dauer>.3&&r.dauer<2.8));
    check(bad.length===0,'Zombie-Stimme: alle 16 Varianten erklingen ohne Fehler, nicht lauter als das alte Stöhnen (Spitze < 0,2), Kraft im Stimmbereich statt im Tiefbass',bad.length?bad:{spitze:[Math.min(...kl.map(r=>r.pk)),Math.max(...kl.map(r=>r.pk))],stimmanteil:[Math.min(...kl.map(r=>r.stimme)),Math.max(...kl.map(r=>r.stimme))],dauer:[Math.min(...kl.map(r=>r.dauer)),Math.max(...kl.map(r=>r.dauer))]})}
  // Alle neuen Laute einzeln gerechnet (ohne Lautsprecher): Sie müssen ohne Fehler erklingen, hörbar sein und dürfen nicht übersteuern.
  const nl=await p.evaluate(async()=>{const AU=__T.AU();if(!AU.ctx||!window.OfflineAudioContext)return null;const real=AU.ctx,sr=44100,res=[];
    const names=['zatk','zscream','zhurt','zrise','zroar','zstomp','zskit','zfuse','ztick','zglitch','zdie','awind','athunder','acreak','adrip','acrow','afire','agen','alamp','azap'];
    for(const n of names)for(let ty=0;ty<(n[0]==='z'?4:1);ty++){const off=new OfflineAudioContext(1,sr*4,sr);let err=null;__T.setAU(off);
      try{if(typeof __T.SND[n]!=='function')throw new Error('fehlt');const g=off.createGain();g.gain.value=__T.SVOL[n]==null?1:__T.SVOL[n];g.connect(off.destination);__T.setNow(.02);__T.SND[n](g,{ty,d:200})}catch(e){err=String(e)}__T.setAU(real);
      const b=await off.startRendering(),A=b.getChannelData(0);let pk=0,bad=0;for(let i=0;i<A.length;i++){const v=Math.abs(A[i]);if(v>pk)pk=v;if(!isFinite(A[i]))bad++}res.push({n,ty,err,pk:+pk.toFixed(3),bad})}
    return res});
  if(!nl)console.log('  – nicht geprüft: Klang der neuen Laute (keine Tonausgabe in dieser Umgebung)');
  else{const bad=nl.filter(r=>r.err||r.bad||!(r.pk>.004&&r.pk<.9));check(bad.length===0,'Neue Laute: alle '+nl.length+' Varianten (Zombies je Art, Umgebung) erklingen ohne Fehler, hörbar und ohne Übersteuern',bad.length?bad:{leiseste:nl.reduce((a,b)=>a.pk<b.pk?a:b),lauteste:nl.reduce((a,b)=>a.pk>b.pk?a:b)})}
  // Zombie-Modelle und Einrichtung in voller Grafik (eigener Durchlauf): jede Art in jeder Variante lässt sich bauen
  // Meldung „Ton-Aussetzer unter Windows, nur in Zombies“: Zombie-Stimmen werden vorberechnet und nur noch abgespielt (statt je Laut ~25 Tonbausteine neu zu bauen)
  {const vb=await p.evaluate(async()=>{const w=ms=>new Promise(r=>setTimeout(r,ms)),B=__T.ZVB,need=[0,1,2,3,4,6,7].map(k=>'0_'+k);
      for(let i=0;i<100&&!need.every(k=>B[k]&&B[k].length===3);i++)await w(200);
      const r={fertig:need.filter(k=>B[k]&&B[k].length===3).length,von:need.length,schlecht:[]};
      for(const k in B)for(const b of B[k]){const d=b.getChannelData(0);let pk=0,nan=0;for(let i=0;i<d.length;i++){const v=Math.abs(d[i]);if(v>pk)pk=v;if(!isFinite(d[i]))nan++}if(nan||!(pk>.02&&pk<.95))r.schlecht.push([k,+pk.toFixed(3),nan])}
      for(let i=0;i<100&&!__T.zvIdle();i++)await w(200);   // laufende Hintergrund-Berechnungen erst fertig werden lassen
      const AU=__T.AU();if(!AU.ctx)return r;const a=AU.ctx,M=['createOscillator','createBiquadFilter','createGain','createBufferSource','createStereoPanner'],alt={};let n=0;
      for(const m of M){alt[m]=a[m];a[m]=function(){n++;return alt[m].apply(a,arguments)}}
      try{const g=alt.createGain.call(a);g.gain.value=0;g.connect(a.destination);
        n=0;__T.SND.zvoc(g,{ty:0,kind:4,d:0});r.bausteineNah=n;n=0;__T.SND.zvoc(g,{ty:0,kind:0,d:800});r.bausteineFern=n;
        delete B['3_5'];delete __T.ZVA['3_5'];n=0;__T.SND.zvoc(g,{ty:3,kind:5,d:0});r.bausteineOhneVorrat=n}
      finally{for(const m of M)a[m]=alt[m]}
      for(let i=0;i<60&&!(B['3_5']&&B['3_5'].length===3);i++)await w(200);r.nachgeholt=B['3_5']?B['3_5'].length:0;return r});
    check(vb.fertig===vb.von&&vb.schlecht.length===0,'Zombie-Stimmen: die häufigen Laute sind kurz nach dem Start vorberechnet (je 3 Varianten), hörbar und ohne Übersteuern',vb);
    check(vb.bausteineNah<=2&&vb.bausteineFern<=3&&vb.bausteineOhneVorrat>=20,'Vorberechnete Zombie-Stimme braucht nur 1–2 Tonbausteine statt über 20',{nah:vb.bausteineNah,fern:vb.bausteineFern,ohneVorrat:vb.bausteineOhneVorrat});
    check(vb.nachgeholt===3,'Fehlt eine Stimme im Vorrat, erklingt sie sofort direkt und wird im Hintergrund nachberechnet',vb.nachgeholt)}
  // Gleicher Laut vorberechnet und direkt gerechnet: ähnlich laut und ähnlich lang (der Klang selbst kann kein Test hören)
  {const cmp=await p.evaluate(async()=>{const AU=__T.AU();if(!AU.ctx||!window.OfflineAudioContext)return null;const real=AU.ctx,sr=44100,B=__T.ZVB,out={};
      const one=async(kind)=>{const off=new OfflineAudioContext(1,sr*3,sr);__T.setAU(off);try{const g=off.createGain();g.gain.value=__T.SVOL.zgroan;g.connect(off.destination);__T.setNow(.02);__T.SND.zvoc(g,{ty:0,kind,d:200})}finally{__T.setAU(real)}
        const d=(await off.startRendering()).getChannelData(0);let pk=0,last=0,e=0;for(let i=0;i<d.length;i++){const v=Math.abs(d[i]);if(v>pk)pk=v;if(v>.004)last=i;e+=d[i]*d[i]}return{pk,dauer:last/sr,rms:Math.sqrt(e/d.length)}};
      for(const kind of[0,4,7]){const k='0_'+kind,keep=B[k];const v=await one(kind);delete B[k];__T.ZVA[k]=1;const l=await one(kind);B[k]=keep;out[kind]={vorrat:v,direkt:l}}return out});
    if(!cmp)console.log('  – nicht geprüft: Vergleich vorberechnet/direkt (keine Tonausgabe in dieser Umgebung)');
    else{const bad=Object.entries(cmp).filter(([k,o])=>!(o.vorrat.rms/o.direkt.rms>.6&&o.vorrat.rms/o.direkt.rms<1.6)||Math.abs(o.vorrat.dauer-o.direkt.dauer)>.9);
      check(bad.length===0,'Vorberechnete und direkt gerechnete Zombie-Stimme sind ähnlich laut und ähnlich lang (Stöhnen, Angriff, Sterbelaut)',bad.length?bad:Object.fromEntries(Object.entries(cmp).map(([k,o])=>[k,{lautVerh:+(o.vorrat.rms/o.direkt.rms).toFixed(2),dauer:[+o.vorrat.dauer.toFixed(2),+o.direkt.dauer.toFixed(2)]}])))}}
  // Zuschlag-Geräusch höchstens alle 70 ms (bei vielen Zombies gleichzeitig sonst Dutzende Laute pro Sekunde)
  {const sw=await p.evaluate(()=>{const AU=__T.AU();if(!AU.ctx||AU.ctx.state!=='running')return null;const S=__T.SND,alt=S.zswipe;let n=0;S.zswipe=function(){n++};
      try{const me=__T.G().players[0];for(let i=0;i<5;i++)__T.sfxT('zswipe',me.x,me.y)}finally{S.zswipe=alt}return n});
    if(sw===null)console.log('  – nicht geprüft: Zuschlag-Abstand (keine Tonausgabe in dieser Umgebung)');else check(sw===1,'Fünf Zuschläge im selben Augenblick: nur ein Zuschlag-Geräusch',sw)}
  // Unter Windows größerer Tonpuffer (Puffer-Wunsch 40 ms), sonst unverändert
  {const lh=await p.evaluate(()=>{const seen=[];function F(o){seen.push(o===undefined?'ohne':JSON.stringify(o))}const ua=Object.getOwnPropertyDescriptor(Navigator.prototype,'userAgent');
      try{Object.defineProperty(navigator,'userAgent',{configurable:true,get:()=>'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'});__T.audNew(F);Object.defineProperty(navigator,'userAgent',{configurable:true,get:()=>'Mozilla/5.0 (X11; Linux x86_64)'});__T.audNew(F)}
      finally{delete navigator.userAgent}return{seen,ua:navigator.userAgent.slice(0,20)}});
    check(lh.seen[0]==='{"latencyHint":0.04}'&&lh.seen[1]==='ohne','Tonpuffer: unter Windows 40 ms Wunsch-Puffer, auf anderen Systemen wie bisher',lh.seen)}
  {const t3=await L.open({txs:2,vp:{width:480,height:270},ls:{'blechduell-opt':JSON.stringify({mode:'solo',gm:'zm',nick:'Test',gfx:'ultra'})},patch:s=>s.replace('window.__T={','window.__T={zmDress,mkZombie,mapDetail,')});await L.toMenu(t3);check(await L.start(t3,'zm'),'Volle Grafik: Zombie-Modus startet');await t3.p.waitForTimeout(600);
   const mo=await t3.p.evaluate(()=>{const out=[];for(let ty=0;ty<4;ty++)for(let v=0;v<4;v++){let e=null,n=0,m=null;try{m=__T.mkZombie(ty,v);m.g.traverse(o=>{if(o.isMesh)n++})}catch(x){e=String(x)}out.push({ty,v,e,n,kopf:!!(m&&m.head&&m.jaw),arme:m&&m.arms?m.arms.length:0,beine:m&&m.legs?m.legs.length:0,pk:m&&m.pk})}return out});
   const mb=mo.filter(o=>o.e||o.n<6||!o.kopf||o.arme!==2||(o.ty===1&&o.beine!==6));check(mb.length===0&&new Set(mo.map(o=>o.pk)).size===16,'Zombie-Modelle: 4 Arten × 4 Varianten bauen ohne Fehler (Kopf mit Kiefer, zwei Arme, Krabbler mit sechs Beinen)',mb.length?mb:mo.map(o=>o.n).join(','));
   const e0=await t3.p.evaluate(()=>({n:__T.zmDress.n,d:__T.mapDetail.n,lk:+(__T.ZM().lk||0).toFixed(2)}));
   check(e0.n&&e0.n.moebel===34&&e0.n.teile>600&&e0.n.netze<=45&&e0.n.boeden===10&&e0.n.feuer>=1&&e0.d.dinge>25&&e0.d.wand>10,'Volle Grafik: Einrichtung mit Möbeln, Kleinteilen an den Wänden, Böden und Feuertonnen ist gebaut',e0);
   check(e0.lk<.1,'Ohne Strom sind die Lampen aus (nur Notlicht)',e0.lk);
   await t3.p.evaluate(()=>{const m=__T.me(),G=__T.G(),d=__T.zm.Def();m.adm={god:true};m.pts=99999;for(const dr of d.doors){m.x=dr.x;m.y=dr.y;__T.zm.Use(m)}const s=d.st.find(s=>s.t==='pow');m.x=s.x;m.y=s.y;__T.zm.Use(m)});await t3.p.waitForTimeout(5000);
   const e1=await t3.p.evaluate(()=>({pow:!!__T.G().zm.pow,lk:+(__T.ZM().lk||0).toFixed(2)}));check(e1.pow&&e1.lk>.8,'Strom eingeschaltet: die Lampen fahren hoch',e1);
   check(t3.errs.length===0,'Volle Grafik: keine JavaScript-Fehler',t3.errs.slice(0,4));await t3.close()}
  // Schwierigkeit der ersten Runden (ab 0.13.2-beta leichter: Rückmeldung „zu schwer, nur bis Runde 3 gekommen“).
  // Hält fest: wenige und schwache Zombies am Anfang, Sprinter erst ab Runde 4, Krabbler erst ab Runde 5, ein Treffer kostet anfangs unter 30 Leben.
  {const t2=await L.open({vp:{width:480,height:270}});await L.toMenu(t2);await L.start(t2,'zm');
   const sw=await t2.p.evaluate(()=>{const G=__T.G(),Z=G.zm,out=[];for(let r=1;r<=6;r++){G.zombies.length=0;Z.r=r-1;Z.brk=0;__T.zm.Next();const o={r:Z.r,n:Z.toSpawn,hp:Math.round(Z.zhp/(Z.dm||1)),lauf:0,krabbler:0,m:0};
       for(let i=0;i<400&&o.m<60;i++){const k=G.zombies.length;__T.zm.Spawn();if(G.zombies.length>k){const z=G.zombies[G.zombies.length-1];o.m++;if(z.ty===1)o.krabbler++;else if(z.run)o.lauf++}}out.push(o)}G.zombies.length=0;return out});
   const R=r=>sw[r-1];
   check(R(1).n<=7&&R(2).n<=10&&R(3).n<=12,'Erste Runden: wenige Zombies (höchstens 7, 10 und 12)',sw.slice(0,3).map(o=>o.n));
   check(R(1).hp<=90&&R(2).hp<=130&&R(3).hp<=175,'Erste Runden: Zombies halten wenig aus (höchstens 90, 130 und 175 Leben)',sw.slice(0,3).map(o=>o.hp));
   check(sw.slice(0,3).every(o=>o.m>=30&&o.lauf===0&&o.krabbler===0)&&R(4).krabbler===0,'Runde 1 bis 3: keine Sprinter und keine Krabbler; Krabbler frühestens ab Runde 5',sw.map(o=>({r:o.r,sprinter:o.lauf,krabbler:o.krabbler,von:o.m})));
   check(R(6).n>R(3).n&&R(6).hp>R(3).hp,'Danach wird es schwerer (Runde 6 hat mehr und zähere Zombies als Runde 3)',[R(3),R(6)].map(o=>[o.n,o.hp]));
   // Ein Treffer in Runde 1: Zombie steht direkt am Spieler und schlägt zu
   const hit=await t2.p.evaluate(async()=>{const G=__T.G(),Z=G.zm,m=__T.me();G.zombies.length=0;Z.r=0;Z.brk=0;__T.zm.Next();Z.toSpawn=Z.left=1;let z=null;for(let i=0;i<400&&!z;i++){__T.zm.Spawn();z=G.zombies[0]}if(!z)return null;
     m.adm=null;m.inv=0;m.hp=m.st.maxHp;const h0=m.hp;z.ty=0;z.rise=0;z.climb=0;z.win=-1;z.x=m.x+30;z.y=m.y;z.cd=0;z.atk=.05;const w=ms=>new Promise(r=>setTimeout(r,ms));
     for(let i=0;i<40&&m.hp>=h0;i++)await w(50);return{vorher:h0,nachher:Math.round(m.hp*10)/10,dm:Z.dm}});
   check(hit&&hit.nachher<hit.vorher&&hit.vorher-hit.nachher<=30*(hit.dm||1)+.01,'Ein Zombie-Treffer in Runde 1 kostet höchstens 30 Leben (vier Treffer bis zum Umfallen statt drei)',hit);
   check(t2.errs.length===0,'Schwierigkeit: keine JavaScript-Fehler',t2.errs.slice(0,4));await t2.close()}
  check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,6));await t.close();L.done()})().catch(e=>{console.error(e);process.exit(1)});
