// Hüte aus Blender (seit 0.49): Datenblock #mdl3d (Schlüssel h) – die Formen der Hüte (Stufe 1, 0.49: Hüte 1–9: Schleife, Blume, Katzen-, Hasen-, Bärenohren, Einhorn, Krone, Partyhut, Heiligenschein;
// Stufe 2, 0.50: Hüte 10–18: Propellermütze, Zylinder, Kochmütze, Cowboyhut, Irokese, Wikingerhelm, Zauberhut, Pilz, Kopfhörer;
// Stufe 3, 0.51: Hüte 19–27: Teufelshörner, Flammenkrone, Stirnband, Weihnachtsmütze, Piratenhut, Glaskuppel, Leuchtring, Stachelkrone, Mini-Rakete).
// Geprüft: die Teile selbst, Maße und Lage gegen die alten Formen (Rückfall), Materialien (keine neuen), Animation, Grafik-Programme, Speicher,
// Rückfall ohne Datenblock und bei fehlendem Teil. Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos: tools/kisten/README.md);
// auch nicht, wie flüssig es auf echten Handys läuft.
// Aufruf: node tests/huetemodelle.js
const L=require('./lib.js');const{check,done}=L;
const UM=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27]; // Hüte, die aus Blender kommen (seit 0.51 alle)
const TEILE=('h1_bow h2_stem h2_core h2_petA h2_petB h3_ear h3_in h4_ear h4_in h5_ear h5_in h6_horn h7_gold h7_gem h8_cone h8_pom h9_ring '+
  'h10_cap h10_stem h10_prop h11_hat h11_band h12_chef h13_hat h13_band h14_spike0 h14_spike1 h15_helm h15_rim h15_hornR h15_hornL h16_brim h16_cone h17_cap h18_band h18_cup h18_pad '+
  'h19_horn h20_band h20_flame h21_band h21_tail h22_brim h22_cone h22_pom h23_hat h23_trim h23_skull h24_dome h24_rim h24_ant h24_bulb h25_ring h26_dark h26_hot h27_body h27_red h27_glass h27_flame').split(' ');
const MIT_UV=['h6_horn','h8_cone','h16_brim','h16_cone','h17_cap'],HOCH_UV=['h6_horn','h8_cone','h16_cone','h17_cap']; // HOCH_UV: Bildpunkte decken die Höhe von 0 bis 1 ab (Krempe des Zauberhuts: von oben gelegt)
const PT=s=>s.replace('window.__T={','window.__T={HAT:{THREE,hb3:k=>hb3(k),HB3:()=>HB3,bx3Mdl:()=>bx3Mdl(),mk:(id,col)=>mkHat(id,col),mkR:(c,sk,ht)=>mkRobot(c,sk,ht,0,[0,0,0,0,0,0,0]),batch:r=>robotBatch(r),free:r=>robotFree(r),warm:()=>vorwaermen(scene),draw:()=>{const c=new THREE.PerspectiveCamera(50,1.6,.1,300);c.position.set(0,1,4);c.lookAt(0,.3,0);c.updateMatrixWorld(true);renderer.render(scene,c)},progs:()=>renderer.info.programs.length,geos:()=>renderer.info.memory.geometries,scene:()=>scene,G:()=>G},');
const SIN=s=>PT(s).replace(/<script type="text\/plain" id="mdl3d">[^<]*<\/script>\n/,''); // ohne Datenblock
const ZEIT=Date.now();
(async()=>{
  console.log('\n1 · Datenblock #mdl3d: die Hutteile');
  let t=await L.open({patch:PT});await L.toMenu(t);let p=t.p;await p.waitForTimeout(400);
  const d=await p.evaluate(({TEILE,MIT_UV})=>{const R=__T.HAT,M=R.bx3Mdl(),h=M&&M.h;if(!h)return null;
    const out={teile:Object.keys(h.p).sort().join(' '),q:h.q,v:h.v,tri:0,kaputt:0,mitFarbe:0,ungeteilt:0,fehlt:[],uv:{},hoch:{},kisten:Object.keys(M.k).join(),waffen:M.w?Object.keys(M.w.k).length:0,raketen:M.r?Object.keys(M.r.k).length:0,roboter:M.b?Object.keys(M.b.p).length:0};
    for(const k of TEILE){const g=R.hb3(k);if(!g){out.fehlt.push(k);continue}const P=g.attributes.position.array,N=g.attributes.normal.array,ix=g.index.array;out.tri+=ix.length/3;
      if(g.attributes.color)out.mitFarbe++;if(!g.userData.sh)out.ungeteilt++;for(let i=0;i<P.length;i++)if(!isFinite(P[i])||Math.abs(P[i])>.7)out.kaputt++;for(let i=0;i<ix.length;i++)if(ix[i]>=P.length/3)out.kaputt++;
      for(let i=0;i<N.length;i+=3){const l=Math.hypot(N[i],N[i+1],N[i+2]);if(l<.9||l>1.1){out.kaputt++;break}}
      if(!g.attributes.uv)out.kaputt++;
      if(MIT_UV.includes(k)){const u=g.attributes.uv.array;let a=9,b=-9,c=9,e=-9;for(let i=0;i<u.length;i+=2){a=Math.min(a,u[i]);b=Math.max(b,u[i]);c=Math.min(c,u[i+1]);e=Math.max(e,u[i+1])}out.uv[k]=[+a.toFixed(2),+b.toFixed(2),+c.toFixed(2),+e.toFixed(2)]}
      g.computeBoundingBox();out.hoch[k]=+(g.boundingBox.max.y-g.boundingBox.min.y).toFixed(3)}
    return out},{TEILE,MIT_UV});
  check(!!d&&d.v===1&&d.q>0,'Der Block enthält die Hutteile (Schlüssel h) und lässt sich lesen',d);
  check(!!d&&d.teile===TEILE.slice().sort().join(' ')&&d.fehlt.length===0,'Alle '+TEILE.length+' Teile der Hüte 1–27 sind da',d&&[d.teile,d.fehlt]);
  check(!!d&&d.kaputt===0,'Alle Zahlen sind gültig (Lage innerhalb 0,7 m, Indizes im Bereich, Normalen etwa Länge 1, Bildpunkte vorhanden)',d&&d.kaputt);
  check(!!d&&d.mitFarbe===0,'Keine Eckenfarbe: Die Teile benutzen die Materialien des Spiels',d&&d.mitFarbe);
  check(!!d&&d.ungeteilt===0,'Alle Formen sind als geteilt markiert (werden beim Aufräumen eines Roboters nie gelöscht)',d&&d.ungeteilt);
  check(!!d&&MIT_UV.every(k=>d.uv[k]&&d.uv[k][0]>=-.01&&d.uv[k][1]<=1.01&&d.uv[k][2]>=-.01&&d.uv[k][3]<=1.01)&&HOCH_UV.every(k=>d.uv[k][2]<=.05&&d.uv[k][3]>=.95),'Einhornhorn, Partyhut, Zauberhut und Pilz haben Bildpunkte im Bild (0 bis 1); Horn, Partyhut, Spitze des Zauberhuts und Pilz decken die Höhe ganz ab (Streifen, Sterne und Punkte kommen aus dem gemalten Bild)',d&&d.uv);
  check(!!d&&d.tri>30000&&d.tri<40000,'Alle Teile zusammen haben 30.000 bis 40.000 Dreiecke',d&&d.tri);
  check(!!d&&d.hoch.h4_ear>.2&&d.hoch.h8_cone>.24&&d.hoch.h6_horn>.18&&d.hoch.h7_gold>.12&&d.hoch.h11_hat>.17&&d.hoch.h16_cone>.3&&d.hoch.h12_chef>.2&&d.hoch.h22_cone>.24&&d.hoch.h26_dark>.19&&d.hoch.h27_body>.19,'Die Teile haben die Höhe der alten Formen (Hasenohr, Partyhut, Horn, Krone, Zylinder, Zauberhut, Kochmütze, Weihnachtsmütze, Stachelkrone, Rakete)',d&&d.hoch);
  check(!!d&&d.kisten==='b,g,m,t'&&d.waffen===11&&d.raketen===9&&d.roboter===11,'Kisten, Waffen, Raketen und Roboterteile sind weiterhin im Block (er wurde nur erweitert)',d);
  const gr=require('fs').statSync(L.FILE).size;
  check(gr<6.4e6,'Die Spiel-Datei bleibt unter 6,4 MB (eine einzige Datei, ohne nachladen)',Math.round(gr/1e5)/10+' MB');

  console.log('\n2 · Hüte im Spiel (mkHat): Maße, Materialien, Aufbau – mit Blender-Teilen (A) gegen die alten Formen (B)');
  const R2=await p.evaluate(({UM})=>{const R=__T.HAT,T=R.THREE,H=R.HB3();R.hb3('h1_bow');const keep=H.d,out=[];
    const mk=(id,fb)=>{if(fb)H.d=null;try{return R.mk(id,'#3a8dff')}finally{H.d=keep}};
    const box=g=>{g.updateMatrixWorld(true);return new T.Box3().setFromObject(g)};
    const mats=g=>{const s=new Set();g.traverse(o=>{if(o.isMesh){const m=o.material;s.add([m.type,m.color&&m.color.getHexString(),m.roughness,m.metalness,!!m.map,m.emissive&&m.emissive.getHexString(),m.side].join('|'))}});return s};
    const cnt=g=>{let n=0;g.traverse(o=>{if(o.isMesh)n++});return n};
    for(const id of UM){const A=mk(id,false),B=mk(id,true),a=box(A),b=box(B);let d=0,dh=0;
      for(const k of['x','y','z']){d=Math.max(d,Math.abs(a.min[k]-b.min[k]),Math.abs(a.max[k]-b.max[k]))}dh=Math.abs((a.max.y-a.min.y)-(b.max.y-b.min.y));
      const ma=mats(A),mb=mats(B);out.push({id,d:+d.toFixed(3),dh:+dh.toFixed(3),nA:cnt(A),nB:cnt(B),fremd:[...ma].filter(k=>!mb.has(k)),anim:typeof A.userData.anim===typeof B.userData.anim,
        hoch:+(a.max.y-a.min.y).toFixed(3),gruppen:A.children.filter(c=>c.isGroup).length})}
    return out},{UM});
  const tol={1:.12};for(const id of UM)if(!tol[id])tol[id]=.07;
  check(R2.every(r=>r.d<=tol[r.id]),'Jeder Hut liegt dort und ist so groß wie die alte Form (jede Kante des Umrisskastens höchstens 7 cm daneben, die Schleife 12 cm wegen der Bänder)',R2.map(r=>[r.id,r.d]));
  check(R2.every(r=>r.nA<=r.nB),'Nie mehr Netze als vorher (weniger Zeichenaufrufe)',R2.map(r=>[r.id,r.nA,r.nB]));
  check(R2.every(r=>r.fremd.length===0),'Keine neuen Materialien: dieselben Farben und Eigenschaften wie vorher',R2.map(r=>[r.id,r.fremd]));
  check(R2.every(r=>r.anim)&&R2.filter(r=>[3,4,5].includes(r.id)).every(r=>r.gruppen===2),'Animationen sind noch da; die Ohren sind weiterhin zwei eigene Gruppen',R2.map(r=>[r.id,r.anim,r.gruppen]));
  const SO={1:[1,3],2:[4,8],7:[2,10],12:[1,7],10:[3,4],23:[3,6],25:[1,5],26:[2,17],27:[4,7]};
  check(Object.keys(SO).every(k=>{const r=R2.find(x=>x.id==k);return r.nA===SO[k][0]&&r.nB===SO[k][1]}),'Schleife, Blume, Krone, Kochmütze, Propellermütze, Piratenhut, Leuchtring, Stachelkrone und Rakete bestehen aus 1, 4, 2, 1, 3, 3, 1, 2 und 4 Netzen (vorher 3, 8, 10, 7, 4, 6, 5, 17 und 7)',R2.map(r=>[r.id,r.nA,r.nB]));
  const TX=await p.evaluate(()=>{const R=__T.HAT,out={};for(const id of[6,8,16,17]){const g=R.mk(id,'#3a8dff');let m=null,geo=null;g.traverse(o=>{if(o.isMesh&&o.material.map&&!m){m=o.material;geo=o.geometry}});out[id]={map:!!m,uv:!!(geo&&geo.attributes.uv),sh:!!(geo&&geo.userData.sh)}}return out});
  check([6,8,16,17].every(id=>TX[id].map&&TX[id].uv&&TX[id].sh),'Einhornhorn, Partyhut, Zauberhut und Pilz tragen weiterhin ihr gemaltes Bild (Blender-Form mit Bildpunkten)',TX);

  console.log('\n3 · Animation: alle '+UM.length+' Hüte aus Blender laufen ohne Fehler');
  const AN=await p.evaluate(({UM})=>{const R=__T.HAT,T=R.THREE,out={fehler:null,nan:0,n:0};
    try{for(const id of UM){const A=R.mk(id,'#ff5a3a');R.scene().add(A);for(let k=0;k<80;k++)for(const mv of[0,1]){if(A.userData.anim)A.userData.anim(k*.1,mv);const b=new T.Box3().setFromObject(A);out.n++;if(![b.min.x,b.min.y,b.min.z,b.max.x,b.max.y,b.max.z].every(isFinite))out.nan++}R.scene().remove(A)}}catch(e){out.fehler=String(e).slice(0,120)}return out},{UM});
  check(!AN.fehler&&AN.nan===0&&AN.n===UM.length*160,'160 Animationsschritte je Hut (stehend und laufend) ohne Fehler, nichts wird ungültig',AN);

  console.log('\n4 · Grafik-Programme und Speicher');
  const PG=await p.evaluate(({UM})=>{const R=__T.HAT,H=R.HB3();R.hb3('h1_bow');const keep=H.d,os=[];
    const neuR=(c,sk,ht)=>{const r=R.mkR(c,sk,ht);R.batch(r);r.g.traverse(o=>{o.frustumCulled=false});R.scene().add(r.g);return r};
    const bau=fb=>{H.d=fb?null:keep;return UM.map((ht,i)=>neuR('#38c25a',i%4,ht))};
    const alt=bau(true);R.warm();R.warm();R.warm();R.draw();const n0=R.progs();for(const r of alt){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();
    const g0=R.geos(),neu=bau(false);R.warm();R.warm();R.draw();const n1=R.progs();
    for(let k=0;k<40;k++)os.push(neuR('#ff9f1a',k%4,UM[k%UM.length]));R.warm();R.draw();const g1=R.geos();
    for(const r of[...neu,...os]){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();const g2=R.geos();
    for(let k=0;k<40;k++)os[k]=neuR('#ff9f1a',k%4,UM[k%UM.length]);R.warm();R.draw();
    for(const r of os){R.scene().remove(r.g);R.free(r)}R.warm();R.draw();const g3=R.geos();H.d=keep;
    return{programmeAlt:n0,neu:n1-n0,geoMitRobotern:g1-g0,geoNachAufraeumen:g2-g0,geoNochmal:g3-g2}},{UM});
  check(PG.geoMitRobotern>40,'Die Messung zählt wirklich (mit '+(UM.length+40)+' gezeichneten Robotern mit Hut liegen deutlich mehr Formen im Grafikspeicher)',PG);
  check(PG.neu===0,'Hüte mit den Blender-Teilen brauchen kein neues Grafik-Programm',PG);
  // seit 0.51 59 Hutteile: die Zahl hängt davon ab, welche Teile schon vorher gezeichnet waren (0.51: 48); ein Leck wären Hunderte (vor dem Aufräumen über 300)
  check(PG.geoNachAufraeumen<=90,'Nach dem Aufräumen bleiben nur die geteilten Formen (Roboterteile und Hutteile, höchstens 90) im Grafikspeicher',PG);
  check(PG.geoNochmal===0,'Noch einmal 40 Roboter mit Hut bauen und aufräumen verbraucht keinen weiteren Grafikspeicher (kein Leck)',PG);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();

  console.log('\n5 · Ohne Datenblock: die alten Formen kommen zurück');
  t=await L.open({patch:SIN});await L.toMenu(t);p=t.p;await p.waitForTimeout(400);
  const S=await p.evaluate(({UM})=>{const R=__T.HAT;const out={fehler:null,teil:R.hb3('h1_bow'),block:!!R.bx3Mdl(),n:{}};
    try{for(let id=0;id<=27;id++){const g=R.mk(id,'#3a8dff');let n=0;g.traverse(o=>{if(o.isMesh)n++});out.n[id]=n;if(g.userData.anim)g.userData.anim(1.3,.5)}}catch(e){out.fehler=String(e).slice(0,100)}return out},{UM});
  check(!S.fehler&&S.teil===null&&S.block===false,'Ohne Datenblock bauen sich alle 28 Hüte ohne Fehler (hb3 meldet nichts)',S);
  check(S.n[1]===3&&S.n[2]===8&&S.n[7]===10&&S.n[12]===7&&S.n[10]===4&&S.n[26]===17&&S.n[27]===7,'Es sind die alten Formen: Schleife 3, Blume 8, Krone 10, Kochmütze 7, Propellermütze 4, Stachelkrone 17, Rakete 7 Netze',S.n);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();

  console.log('\n6 · Fehlt nur ein Teil, nimmt nur dieser Hut die alte Form');
  t=await L.open({patch:PT});await L.toMenu(t);p=t.p;await p.waitForTimeout(400);
  const F=await p.evaluate(()=>{const R=__T.HAT,M=R.bx3Mdl();delete M.h.p.h2_core;const H=R.HB3();H.d=undefined;H.g={};const cnt=g=>{let n=0;g.traverse(o=>{if(o.isMesh)n++});return n};
    return{blume:cnt(R.mk(2,'#3a8dff')),schleife:cnt(R.mk(1,'#3a8dff')),krone:cnt(R.mk(7,'#3a8dff'))}});
  check(F.blume===8&&F.schleife===1&&F.krone===2,'Ohne „h2_core“ baut sich die Blume aus den alten Formen (8 Netze), Schleife und Krone bleiben aus Blender',F);
  check(t.errs&&t.errs.length===1&&/Hutteil fehlt: h2_core/.test(String(t.errs[0])),'Der fehlende Teil wird genau einmal in der Konsole gemeldet',t.errs);
  await t.close();
  console.log(`\nFertig in ${Math.round((Date.now()-ZEIT)/1000)} s`);
  done();
})().catch(e=>{console.error(e);process.exit(1)});
