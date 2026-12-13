// Feste Dinge auf allen Karten (seit 0.48.1): Man läuft nicht durch Wände, Kisten, Häuser, Säulen und Möbel – auch nicht bei hohem Tempo.
// Geprüft: (1) Lauftest auf allen 24 Kartenplänen von vielen Startpunkten in vielen Richtungen bei 270–4800 cm/s mit der echten Kollision (`moveSolid`),
// (2) Engstellen schmaler als die Spielfigur sind dicht, (3) kleine Gegenstände im Blechbunker (`ZMX`) sind fest, (4) der echte Spielschritt hält einen
// harten Stoß an der Wand auf, (5) Gegenprobe: mit der alten Kollision (ein Durchgang, kein Teilschritt) geht dasselbe schief – der Test erkennt den Fehler also.
// Grenze: Geprüft wird die Bewegung der Spielfigur gegen die Flächen der Karte (`map.w`). Ob ein Gegenstand eine Fläche HAT, misst dieser Test nicht
// (das geschah einmalig mit einer Messung der sichtbaren Netze, siehe CHANGELOG 0.48.1); Kugeln, Sicht und echte Handys prüft er auch nicht.
// Aufruf: node tests/feste-dinge.js
const L=require('./lib.js');const{check,done}=L;
const OLDC="function(p){const r=p.st.radius,cl=climbs(p),az=cl?PZ(p):0;for(const w of G.map.w){if(cl&&az>=wTop(w)-(w.fl?STEPH:0))continue;const cx=clamp(p.x,w[0],w[0]+w[2]),cy=clamp(p.y,w[1],w[1]+w[3]);let dx=p.x-cx,dy=p.y-cy,d=dx*dx+dy*dy;if(d<r*r){if(d===0){const l=p.x-w[0],rt=w[0]+w[2]-p.x,t=p.y-w[1],b=w[1]+w[3]-p.y,m=Math.min(l,rt,t,b);if(m===l)p.x=w[0]-r;else if(m===rt)p.x=w[0]+w[2]+r;else if(m===t)p.y=w[1]-r;else p.y=w[1]+w[3]+r}else{d=Math.sqrt(d);p.x=cx+dx/d*r;p.y=cy+dy/d*r}}}p.x=clamp(p.x,r,W-r);p.y=clamp(p.y,r,H-r);if(cl)floorStep(p,az);else if(p.fz){p.z=(p.z||0)+p.fz;p.fz=0}}";
const PT=s=>s.replace('window.__T={','window.__T={SC:{MAPS,ZMX,zmDoorsReset,setMap:mi=>{G.mi=mi;G.map=MAPS[mi];buildGrid();return{W,H}},G:()=>G,collide,moveSolid:(p,dx,dy)=>moveSolid(p,dx,dy),OLDC:'+OLDC+',useOld:()=>{moveSolid=(p,dx,dy)=>{p.x+=dx;p.y+=dy;__T.SC.OLDC(p)}},mkP:()=>mkP(9,{name:\'T\',diff:\'normal\'})},');
const ZEIT=Date.now();
// Läuft in der Seite: Lauftest einer Karte. mod: 'neu' (echte moveSolid) oder 'alt' (alte Kollision). Liefert Zähler und Beispiele.
const LAUF=({mi,mod,speeds,gap})=>{const S=__T.SC,{W,H}=S.setMap(mi),map=S.MAPS[mi];if(map.n==='Blechbunker')S.zmDoorsReset();
  if(mod==='alt')S.useOld();
  const q=S.mkP();q.alive=true;q.z=0;q.vz=0;q.fz=0;const rad=q.st.radius;const out={n:map.n,rects:map.w.length,frames:0,innen:0,eng:0,worst:0,ex:[]};
  const inside=(x,y,sh)=>{for(const w of map.w)if(x>w[0]+sh&&x<w[0]+w[2]-sh&&y>w[1]+sh&&y<w[1]+w[3]-sh)return w;return null};
  const near=(x,y)=>{let m=1e9,ww=null;for(const w of map.w){const cx=Math.max(w[0],Math.min(x,w[0]+w[2])),cy=Math.max(w[1],Math.min(y,w[1]+w[3]));const d=Math.hypot(x-cx,y-cy);if(d<m){m=d;ww=w}}return[m,ww]};
  let seed=mi*7919+1;const rnd=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296};
  for(let x=rad+10;x<W-rad;x+=gap)for(let y=rad+10;y<H-rad;y+=gap){
    if(inside(x,y,0)||near(x,y)[0]<rad+2)continue; // Startpunkt muss frei sein
    for(const sp of speeds){const a=rnd()*Math.PI*2;q.x=x;q.y=y;q.z=0;q.vz=0;q.fz=0;let bad=null;
      for(let s=0;s<30;s++){S.moveSolid(q,Math.cos(a)*sp*.033,Math.sin(a)*sp*.033);out.frames++;
        const w=inside(q.x,q.y,3);if(w){bad='innen';if(out.ex.length<3)out.ex.push(['innen',sp,x,y,q.x|0,q.y|0,w.slice(0,5)]);break}
        const[d,ww]=near(q.x,q.y);if(d<rad-8){bad='eng';out.worst=Math.max(out.worst,Math.round(rad-d));if(out.ex.length<3)out.ex.push(['eng',sp,x,y,q.x|0,q.y|0,ww.slice(0,5)]);break}}
      if(bad)out[bad]++}}
  return out};
(async()=>{
  console.log('\n1 · Lauftest auf allen Kartenplänen (neue Kollision, Tempo 270 bis 4800 cm/s)');
  let t=await L.open({patch:PT});await L.toMenu(t);let p=t.p;await p.waitForTimeout(400);
  const nM=await p.evaluate(()=>__T.SC.MAPS.length);
  check(nM===24,'Es gibt 24 Kartenpläne (0–19 Arenen, 20 Lobby, 21 Blechbunker, 22 und 23 Raketenfeld)',nM);
  let sumF=0,sumI=0,sumE=0,bad=[];
  for(let mi=0;mi<nM;mi++){
    const big=mi>=21?150:mi>=14&&mi<=18?120:90;
    const r=await p.evaluate(LAUF,{mi,mod:'neu',speeds:[270,600,1200,2400,4800],gap:big});
    sumF+=r.frames;sumI+=r.innen;sumE+=r.eng;
    if(r.innen||r.eng||r.frames<5000)bad.push(r);
    console.log('   ',String(mi).padStart(2),(r.n||'').padEnd(15),String(r.rects).padStart(3),'Flächen',String(r.frames).padStart(7),'Schritte  innen',r.innen,' eng',r.eng)}
  check(sumF>300000,'Genug Schritte gelaufen (über 300 000)',sumF);
  check(sumI===0,'Nirgends landet die Mitte der Figur in einer festen Fläche (kein Durchlaufen, auch bei 4800 cm/s)',bad.filter(b=>b.innen).map(b=>b.n+' '+JSON.stringify(b.ex)));
  check(sumE===0,'Nirgends steckt die Figur mehr als 8 cm in einer Wand (Ecken, Engstellen, Arena-Rand)',bad.filter(b=>b.eng).map(b=>b.n+' '+b.worst+' cm '+JSON.stringify(b.ex)));
  check(!bad.some(b=>b.frames<5000),'Jede Karte hat genug freie Startpunkte (mindestens 5000 Schritte)',bad.filter(b=>b.frames<5000).map(b=>b.n+' '+b.frames));

  console.log('\n2 · Engstellen schmaler als die Spielfigur sind dicht');
  const E=await p.evaluate(()=>{const S=__T.SC,out={paare:0,offen:[]};for(let mi=0;mi<S.MAPS.length;mi++){const{}=S.setMap(mi);const m=S.MAPS[mi];if(m.n==='Blechbunker')S.zmDoorsReset();
    const ws=m.w.filter(w=>w[4]!=='D'&&w[4]!=='S'&&w[4]!=='R');
    for(let i=0;i<ws.length;i++)for(let j=i+1;j<ws.length;j++){const a=ws[i],b=ws[j],gx=Math.max(a[0]-b[0]-b[2],b[0]-a[0]-a[2]),gy=Math.max(a[1]-b[1]-b[3],b[1]-a[1]-a[3]),
      x0=Math.max(a[0],b[0]),x1=Math.min(a[0]+a[2],b[0]+b[2]),y0=Math.max(a[1],b[1]),y1=Math.min(a[1]+a[3],b[1]+b[3]);let c=null;
      if(gx>0&&gx<44&&y1-y0>8)c=[Math.min(a[0]+a[2],b[0]+b[2])+gx/2,(y0+y1)/2];else if(gy>0&&gy<44&&x1-x0>8)c=[(x0+x1)/2,Math.min(a[1]+a[3],b[1]+b[3])+gy/2];
      if(!c)continue;out.paare++;const zu=m.w.some(w=>w!==a&&w!==b&&c[0]>w[0]&&c[0]<w[0]+w[2]&&c[1]>w[1]&&c[1]<w[1]+w[3]);if(!zu)out.offen.push([m.n,a.slice(0,5),b.slice(0,5)])}}return out});
  check(E.paare>=8,'Es gibt Engstellen auf den Karten (Großstadt 2, Atomsiedlung 4, Blechbunker 3 …) – der Test prüft also etwas',E.paare);
  check(E.offen.length===0,'Jede Engstelle unter 44 cm ist mit einer festen Fläche gefüllt',E.offen);

  console.log('\n3 · Blechbunker: kleine Gegenstände (Bänke, Stühle, Pfosten) sind fest');
  const Z=await p.evaluate(()=>{const S=__T.SC,mi=S.MAPS.findIndex(m=>m.n==='Blechbunker');S.setMap(mi);const m=S.MAPS[mi];const s0=m.solid.length,p0=m.parts.length;S.zmDoorsReset();const n1=m.w.length,d1=m.zxs.filter(r=>m.w.includes(r)).length;S.zmDoorsReset();const n2=m.w.length;
    const q=S.mkP();q.alive=true;q.z=0;q.fz=0;q.vz=0;let weich=0,tot=0;for(const z of S.ZMX['Blechbunker']){const r=[z[0],z[1],z[2],z[3]];tot++;q.x=r[0]+r[2]/2;q.y=r[1]+r[3]/2;S.collide(q);const rad=q.st.radius;const cx=Math.max(r[0],Math.min(q.x,r[0]+r[2])),cy=Math.max(r[1],Math.min(q.y,r[1]+r[3]));if(Math.hypot(q.x-cx,q.y-cy)<rad-1.5)weich++}
    return{n1,n2,drin:d1,add:S.ZMX['Blechbunker'].length,solid:m.solid.length-s0,parts:m.parts.length-p0,weich,tot}});
  check(Z.add===20&&Z.drin===20,'zmDoorsReset legt alle 20 Flächen in die Karte (zusammen mit den Türen)',Z);
  check(Z.n2===Z.n1,'Zweimal aufrufen legt nichts doppelt an',Z);
  check(Z.solid===0&&Z.parts===0,'Sie blocken nur das Laufen, nicht Kugeln und Sicht (wie bisher) – Dekoration und Zufallswerte bleiben gleich',Z);
  check(Z.weich===0,'Jede der 20 Flächen schiebt die Figur heraus',Z);

  console.log('\n4 · Echter Spielschritt: ein harter Stoß gegen eine Wand geht nicht hindurch');
  await L.start(t,'dm');
  const stoss=(pg,alt)=>pg.evaluate(({alt})=>{const S=__T.SC,G=__T.G(),me=__T.me();__T.loadMap(0);if(alt)S.useOld();G.players=[me];me.alive=true;me.down=false;me.hp=me.st.maxHp;me.z=0;me.fz=0;me.vz=0;me.vx=me.vy=0;
      const w=G.map.w[0];me.x=w[0]-90;me.y=w[1]+w[3]/2;me.kx=6000;me.ky=0;__T.rk.run(4,.033);return{x:+me.x.toFixed(1),links:w[0],rechts:w[0]+w[2],r:me.st.radius}},{alt});
  const N=await stoss(p,false);
  check(N.x<=N.links-N.r+.6,'Neu: Mit Stoß 6000 cm/s auf die erste Wand der Werkhalle bleibt die Figur davor stehen',N);
  console.log('\n5 · Gegenprobe: dieselbe Lage mit der alten Kollision');
  await t.close();
  t=await L.open({patch:PT});await L.toMenu(t);p=t.p;await p.waitForTimeout(400);await L.start(t,'dm');
  const O=await stoss(p,true);
  check(O.x>O.rechts,'Alt: Die Figur würde mit demselben Stoß durch die Wand hindurch gerissen – der Test erkennt den alten Fehler',O);
  const G2=await p.evaluate(LAUF,{mi:3,mod:'alt',speeds:[1200,2400],gap:90});
  check(G2.innen>0,'Alt: Der Lauftest findet auf der Mondbasis Fälle, in denen die Mitte in einer Fläche landet',G2.innen);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();
  console.log(`\nFertig in ${Math.round((Date.now()-ZEIT)/1000)} s`);
  done();
})().catch(e=>{console.error(e);process.exit(1)});
