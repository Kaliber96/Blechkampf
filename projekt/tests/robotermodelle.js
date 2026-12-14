// Roboter aus Blender (seit 0.48): Datenblock #mdl3d (Schlüssel b) – Sockel, Schweber, Füße, Hände, Schulterschalen, Gürtel, Kamm, Antenne.
// Geprüft: die Teile selbst, Maße und Lage gegen die alten Formen (Rückfall), Materialien (keine neuen), Animation, Grafik-Programme, Speicher, Rückfall ohne Datenblock.
// Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos: tools/kisten/README.md); auch nicht, wie flüssig es auf echten Handys läuft.
// Aufruf: node tests/robotermodelle.js
const L=require('./lib.js');const{check,done}=L;
const PT=s=>s.replace('window.__T={','window.__T={RBM:{THREE,mk:(c,sk,ht,ws,wp)=>mkRobot(c,sk,ht,ws,wp),batch:r=>robotBatch(r),free:r=>robotFree(r),anim:(p,r,dt,o)=>animRobot(p,r,dt,o),RB3:()=>RB3,mdl:()=>rb3Mdl(),bx3Mdl:()=>bx3Mdl(),warm:()=>vorwaermen(scene),draw:()=>{const c=new THREE.PerspectiveCamera(50,1.6,.1,300);c.position.set(0,1,4);c.lookAt(0,.3,0);c.updateMatrixWorld(true);renderer.render(scene,c)},progs:()=>renderer.info.programs.length,geos:()=>renderer.info.memory.geometries,scene:()=>scene,G:()=>G},');
const SIN=s=>PT(s).replace(/<script type="text\/plain" id="mdl3d">[^<]*<\/script>\n/,''); // ohne Datenblock
const ZEIT=Date.now();
const WP=[0,0,0,0,0,0,0];
(async()=>{
  console.log('\n1 · Datenblock #mdl3d: die elf Teile');
  let t=await L.open({patch:PT});await L.toMenu(t);let p=t.p;await p.waitForTimeout(400);
  const d=await p.evaluate(()=>{const R=__T.RBM,M=R.bx3Mdl(),b=M&&M.b;if(!b)return null;const m=R.mdl();if(!m)return{fehler:'kein Modell'};
    const out={teile:Object.keys(m).sort().join(),q:b.q,v:b.v,rollen:{},tri:0,kaputt:0,mitFarbe:0,ungeteilt:0,uvArm:{},radius:{},kisten:Object.keys(M.k).join(),waffen:M.w?Object.keys(M.w.k).length:0,raketen:M.r?Object.keys(M.r.k).length:0};
    for(const k in m){out.rollen[k]=Object.keys(m[k]).sort().join('');for(const r in m[k]){const g=m[k][r],P=g.attributes.position.array,N=g.attributes.normal.array,ix=g.index.array;out.tri+=ix.length/3;
      if(g.attributes.color)out.mitFarbe++;if(!g.userData.sh)out.ungeteilt++;for(let i=0;i<P.length;i++)if(!isFinite(P[i])||Math.abs(P[i])>.7)out.kaputt++;for(let i=0;i<ix.length;i++)if(ix[i]>=P.length/3)out.kaputt++;
      for(let i=0;i<N.length;i+=3){const l=Math.hypot(N[i],N[i+1],N[i+2]);if(l<.9||l>1.1){out.kaputt++;break}}
      if(!g.attributes.uv)out.kaputt++}}
    for(const k of['armL','armR']){const u=m[k].sk.attributes.uv.array;let mn=9,mx=-9;for(const v of u){mn=Math.min(mn,v);mx=Math.max(mx,v)}out.uvArm[k]=[+mn.toFixed(2),+mx.toFixed(2)]}
    const rad=(g,y0,y1)=>{const P=g.attributes.position.array;let lo=9,hi=0;for(let i=0;i<P.length;i+=3)if(P[i+1]>=y0&&P[i+1]<=y1){const r=Math.hypot(P[i],P[i+2]);lo=Math.min(lo,r);hi=Math.max(hi,r)}return[lo,hi]};
    out.rille=rad(m.base.dk,.007,.033)[0];out.ring=rad(m.hover.ac,-9,9)[1];return out});
  check(!!d&&!d.fehler&&d.v===1,'Der Block enthält die Roboterteile (Schlüssel b) und lässt sich lesen',d);
  check(!!d&&d.teile==='ant,armL,armR,ball,base,belt,crest,foot,hover,padL,padR'.split(',').sort().join(),'Alle elf Teile sind da: Sockel, Schweber, Fuß, zwei Hände, zwei Schulterschalen, Gürtel, Kamm, Antenne, Spitze',d&&d.teile);
  check(!!d&&d.rollen.base==='dk'&&d.rollen.hover==='ac'&&d.rollen.armL==='sk'&&d.rollen.armR==='sk'&&d.rollen.padL==='acarst'&&d.rollen.padR==='acarst'&&d.rollen.belt==='acar'&&d.rollen.crest==='acar','Jedes Teil hat die Rollen, die mkRobot den Materialien zuordnet (dunkel, Zierfarbe, Panzerung, Stahl, Skin)',d&&d.rollen);
  check(!!d&&d.kaputt===0,'Alle Zahlen sind gültig (Lage innerhalb 0,7 m, Indizes im Bereich, Normalen etwa Länge 1, Bildpunkte vorhanden)',d&&d.kaputt);
  check(!!d&&d.mitFarbe===0,'Keine Eckenfarbe: Die Teile benutzen die Materialien des Spiels (Skin-Materialien dürfen kein vertexColors haben)',d&&d.mitFarbe);
  check(!!d&&d.ungeteilt===0,'Alle Formen sind als geteilt markiert (werden beim Aufräumen eines Roboters nie gelöscht)',d&&d.ungeteilt);
  check(!!d&&d.uvArm.armL[0]>=0&&d.uvArm.armL[1]<=1&&d.uvArm.armL[1]>.2&&d.uvArm.armR[1]>.2,'Die Hände haben Bildpunkte im Bereich 0–1 (der Skin wird auf sie gemalt)',d&&d.uvArm);
  check(!!d&&d.tri>2500&&d.tri<5200,'Alle Teile zusammen haben 2.500 bis 5.200 Dreiecke',d&&d.tri);
  check(!!d&&d.ring-d.rille>=.02,'Das Leuchtband steht aus der Rille im Sockel heraus (sonst wäre es – wie in einer früheren Fassung – nicht zu sehen)',d&&[d.rille,d.ring]);
  check(!!d&&d.kisten==='b,g,m,t'&&d.waffen===11&&d.raketen===9,'Kisten, Waffen und Raketen sind weiterhin im Block (er wurde nur erweitert)',d);
  const gr=require('fs').statSync(L.FILE).size;
  check(gr<6.2e6,'Die Spiel-Datei bleibt unter 6,2 MB (eine einzige Datei, ohne nachladen)',Math.round(gr/1e5)/10+' MB');

  console.log('\n2 · Roboter im Spiel (mkRobot): Maße und Lage wie die alten Formen');
  // A = mit Blender-Teilen, B = Rückfall (RB3.d=null, die alten Formen). Gleiche Farbe, gleicher Skin.
  const R2=await p.evaluate(({WP})=>{const R=__T.RBM,T=R.THREE,box=o=>{o.updateMatrixWorld(true);return new T.Box3().setFromObject(o)},mk=(fb,sk,ht)=>{const keep=R.RB3().d;if(fb)R.RB3().d=null;try{return R.mk('#3a8dff',sk,ht,0,WP.slice())}finally{R.RB3().d=keep}};
    const sz=b=>b.getSize(new T.Vector3()),ct=b=>b.getCenter(new T.Vector3());const out=[];
    // Gesamtmaß ohne Schutzblase, Lichtstrahl, Aufblitzen und Schattenfleck (die würden alles andere überdecken und sind bei beiden gleich)
    const koerper=r=>{const b=new T.Box3(),aus=[r.sh,r.fl,r.beam,r.blob];r.g.updateMatrixWorld(true);r.g.traverse(o=>{if(o.isMesh&&!aus.includes(o)){const q=new T.Box3().setFromObject(o);if(!q.isEmpty())b.union(q)}});return b};
    for(const[sk,ht]of[[0,0],[9,0],[13,0],[0,1]]){const A=mk(false,sk,ht),B=mk(true,sk,ht),row={sk,ht,teile:{},ganz:null};
      for(const k of['hr','fL','fR','armL','armR','ant','ball']){const a=box(A[k]),b=box(B[k]),sa=sz(a),sb=sz(b),ca=ct(a),cb=ct(b);row.teile[k]={dc:+Math.max(Math.abs(ca.x-cb.x),Math.abs(ca.y-cb.y),Math.abs(ca.z-cb.z)).toFixed(3),ds:+Math.max(Math.abs(sa.x-sb.x),Math.abs(sa.y-sb.y),Math.abs(sa.z-sb.z)).toFixed(3)}}
      const ga=koerper(A),gb=koerper(B),za=sz(ga),zb=sz(gb);row.hoch=+za.y.toFixed(2);row.breit=+za.x.toFixed(2);row.ganz={dx:+Math.abs(za.x-zb.x).toFixed(3),dy:+Math.abs(za.y-zb.y).toFixed(3),dz:+Math.abs(za.z-zb.z).toFixed(3),dmin:+Math.abs(ga.min.y-gb.min.y).toFixed(3),dmax:+Math.abs(ga.max.y-gb.max.y).toFixed(3)};
      row.nA=0;row.nB=0;A.g.traverse(o=>{if(o.isMesh)row.nA++});B.g.traverse(o=>{if(o.isMesh)row.nB++});
      R.batch(A);R.batch(B);row.bA=0;row.bB=0;A.g.traverse(o=>{if(o.isMesh)row.bA++});B.g.traverse(o=>{if(o.isMesh)row.bB++});
      const mats=r=>{const s=new Set();r.g.traverse(o=>{if(o.isMesh){if(Array.isArray(o.material))o.material.forEach(m=>s.add(m));else s.add(o.material)}});return s};
      const ma=mats(A),mb=mats(B);row.matA=ma.size;row.matB=mb.size;row.vc=[...ma].filter(m=>m.vertexColors).length;
      const key=m=>[m.type,m.color&&m.color.getHexString(),m.roughness,m.metalness,!!m.map].join('|');const kb=new Set([...mb].map(key));row.fremd=[...ma].filter(m=>!kb.has(key(m))).map(key);
      row.armMat=A.armL.material===A.armR.material&&!!A.armL.material.isMeshStandardMaterial;row.rot=+B.hr.rotation.x.toFixed(2);row.rotA=+A.hr.rotation.x.toFixed(2);
      row.kamm=A.g.children.length>0;out.push(row)}return out},{WP});
  const kl=(x,f)=>x.every(f);
  check(kl(R2,r=>Object.values(r.teile).every(v=>v.dc<=.04&&v.ds<=.055)),'Schweber, Füße, Hände, Antenne und Spitze sitzen dort und sind so groß wie die alten Formen (Mitte höchstens 4 cm, Größe höchstens 5,5 cm daneben)',R2.map(r=>[r.sk,r.ht,JSON.stringify(r.teile)]));
  check(kl(R2,r=>r.ganz.dx<=.05&&r.ganz.dy<=.05&&r.ganz.dz<=.05&&r.ganz.dmin<=.03&&r.ganz.dmax<=.05),'Der ganze Roboter (ohne Schutzblase und Lichtstrahl) hat dieselben Maße wie vorher: Breite, Höhe, Tiefe, Boden und Spitze höchstens 5 cm daneben (Skins 0, 9, 13, auch mit Hut)',R2.map(r=>[r.sk,r.ht,r.hoch,r.breit,JSON.stringify(r.ganz)]));
  check(kl(R2,r=>r.bA<=r.bB+2),'Nicht mehr Zeichenaufrufe als vorher (nach dem Zusammenfassen höchstens zwei Netze mehr)',R2.map(r=>[r.sk,r.ht,r.nA,r.nB,r.bA,r.bB]));
  check(kl(R2,r=>r.matA===r.matB&&r.fremd.length===0&&r.vc===0),'Keine neuen Materialien: dieselbe Anzahl, dieselben Farben und Eigenschaften, keine Eckenfarbe',R2.map(r=>[r.sk,r.ht,r.matA,r.matB,r.fremd,r.vc]));
  check(kl(R2,r=>r.armMat),'Beide Hände tragen das Skin-Material',R2.map(r=>r.armMat));
  check(kl(R2,r=>Math.abs(r.rot-1.57)<.01&&r.rotA===0),'Das Leuchtband liegt von selbst richtig (die alte Form musste gedreht werden, die neue nicht)',R2.map(r=>[r.rot,r.rotA]));

  console.log('\n3 · Animation: Schweber pulsiert, Füße und Arme bewegen sich, Tänze laufen');
  const AN=await p.evaluate(({WP})=>{const R=__T.RBM,T=R.THREE,G=R.G(),out={fehler:null,nan:0,pulsMin:9,pulsMax:0,ballMin:9,ballMax:0,fuss:0,arm:0,tanz:0};
    try{const r=R.mk('#ff5a3a',9,0,0,WP.slice());R.batch(r);R.scene().add(r.g);const p0={i:1,vx:140,vy:60,aim:.4,z:0,cr:0,dip:0,kick:0,flash:0,local:false},y0=r.fL.position.y,a0=r.armL.position.x;
      for(let dn=0;dn<=8;dn++)for(let k=0;k<30;k++){G.time=(G.time||0)+.05;const p=Object.assign({},p0,{dn,cr:k%7===0?1:0});R.anim(p,r,.016,{dance:dn>0,dn,happy:true});
        const s=r.hr.scale;if(Math.abs(s.x-s.y)>1e-6||Math.abs(s.x-s.z)>1e-6)out.fehler='Schweber nicht gleichmäßig skaliert';out.pulsMin=Math.min(out.pulsMin,s.x);out.pulsMax=Math.max(out.pulsMax,s.x);
        out.ballMin=Math.min(out.ballMin,r.ball.scale.x);out.ballMax=Math.max(out.ballMax,r.ball.scale.x);if(Math.abs(r.fL.position.y-y0)>.005)out.fuss++;if(Math.abs(r.armL.position.x-a0)>.005||dn>0)out.arm++;if(dn>0)out.tanz++;
        const b=new T.Box3().setFromObject(r.g);if(![b.min.x,b.min.y,b.min.z,b.max.x,b.max.y,b.max.z].every(isFinite))out.nan++}
      R.scene().remove(r.g);R.free(r)}catch(e){out.fehler=String(e).slice(0,120)}return out},{WP});
  check(!AN.fehler,'Alle Animationen und acht Tänze laufen ohne Fehler',AN);
  check(AN.nan===0&&AN.pulsMin>.9&&AN.pulsMax<1.1,'Der Schweber pulsiert nur leicht und gleichmäßig; nichts wird ungültig',AN);
  check(AN.ballMin>=.99&&AN.ballMax<=1.3,'Die Antennenspitze pulsiert wie vorher (Faktor 1 bis 1,25)',AN);
  check(AN.fuss>0&&AN.arm>0,'Füße und Arme bewegen sich (sie sind eigene Netze, nicht mit dem Rest zusammengefasst)',AN);

  console.log('\n4 · Grafik-Programme und Speicher');
  // Erst Roboter mit den alten Formen, dann mit den neuen: Die neuen dürfen kein zusätzliches Grafik-Programm brauchen.
  const PG=await p.evaluate(({WP})=>{const R=__T.RBM,keep=R.RB3().d,ids=[0,1,2,3,9,12,13],os=[];
    const neuR=(c,sk,ht)=>{const r=R.mk(c,sk,ht,0,WP.slice());R.batch(r);r.g.traverse(o=>{o.frustumCulled=false});R.scene().add(r.g);return r};  // nie wegblenden: Es soll alles wirklich gezeichnet werden
    const bau=(fb)=>{R.RB3().d=fb?null:keep;const l=[];for(const sk of ids)l.push(neuR('#38c25a',sk,sk%3));return l};
    const alt=bau(true);R.warm();R.warm();R.warm();R.draw();const n0=R.progs();for(const r of alt){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();
    const g0=R.geos(),neu=bau(false);R.warm();R.warm();R.draw();const n1=R.progs();
    for(let k=0;k<40;k++)os.push(neuR('#ff9f1a',ids[k%ids.length],0));R.warm();R.draw();const g1=R.geos();
    for(const r of[...neu,...os]){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();const g2=R.geos();
    for(let k=0;k<40;k++)os[k]=neuR('#ff9f1a',ids[k%ids.length],0);R.warm();R.draw();
    for(const r of os){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();const g3=R.geos();R.RB3().d=keep;
    return{programmeAlt:n0,neu:n1-n0,geoMitRobotern:g1-g0,geoNachAufraeumen:g2-g0,geoNochmal:g3-g2}},{WP});
  check(PG.geoMitRobotern>40,'Die Messung zählt wirklich (mit 47 gezeichneten Robotern liegen deutlich mehr Formen im Grafikspeicher)',PG);
  check(PG.neu===0,'Roboter mit den Blender-Teilen brauchen kein neues Grafik-Programm (sieben Skins, mit und ohne Hut)',PG);
  check(PG.geoNachAufraeumen<=20,'Nach dem Aufräumen bleiben nur die geteilten Formen (höchstens 20) im Grafikspeicher',PG);
  check(PG.geoNochmal===0,'Noch einmal 47 Roboter bauen und aufräumen verbraucht keinen weiteren Grafikspeicher (kein Leck)',PG);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();

  console.log('\n5 · Ohne Datenblock: die alte Form kommt zurück');
  t=await L.open({patch:SIN});await L.toMenu(t);p=t.p;await p.waitForTimeout(400);
  const S=await p.evaluate(({WP})=>{const R=__T.RBM;let fehler=null,r=null,n=0;
    try{r=R.mk('#3a8dff',9,0,0,WP.slice());R.batch(r);r.g.traverse(o=>{if(o.isMesh)n++});R.scene().add(r.g);R.warm();R.anim({i:1,vx:90,vy:0,aim:0,z:0},r,.016,{});R.scene().remove(r.g);R.free(r)}catch(e){fehler=String(e).slice(0,100)}
    return{fehler,mdl:R.mdl(),block:!!R.bx3Mdl(),n,rot:r?+r.hr.rotation.x.toFixed(2):null,fuss:r?+r.fL.scale.x.toFixed(2):null}},{WP});
  check(!S.fehler&&S.mdl===null&&S.block===false,'Ohne Datenblock baut sich der Roboter ohne Fehler (rb3Mdl meldet nichts)',S);
  check(S.rot===1.57&&S.fuss===1.35&&S.n>=10,'Es sind die alten Formen: gedrehter Ring, gestauchte Füße',S);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();
  console.log(`\nFertig in ${Math.round((Date.now()-ZEIT)/1000)} s`);
  done();
})().catch(e=>{console.error(e);process.exit(1)});
