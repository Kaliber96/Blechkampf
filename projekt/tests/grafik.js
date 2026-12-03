// Tests für Texturschärfe, abgerundete Geometrie und die Welt-Animationen.
// Aufruf: node tests/grafik.js
const L=require('./lib.js');const{check}=L;
(async()=>{
  console.log('9) Grafik: Texturschärfe, runde Kanten, Animationen');
  {const t=await L.open({txs:2});await L.toMenu(t);const ok=await L.start(t,'dm');check(ok,'Match startet mit 2-facher Texturschärfe');
   check(await t.p.evaluate(()=>__T.txs())===2,'Texturfaktor ist 2');
   // Form der runden Quader: bleibt innerhalb des Kollisionsquaders
   const shapes=await t.p.evaluate(()=>{const out={};for(const k in __T.RST){const[r,a]=__T.RST[k];const g=__T.rbox(2,1.3,.5,r,a);out[k]={n:g.n,ok:g.min[0]>=-1.0001&&g.max[0]<=1.0001&&g.min[1]>=-.6501&&g.max[1]<=.6501&&g.min[2]>=-.2501&&g.max[2]<=.2501}}return out});
   check(Object.values(shapes).every(s=>s.ok&&s.n>24),'Runde Quader aller 8 Wandarten bleiben innerhalb der Trefferfläche',Object.fromEntries(Object.entries(shapes).map(([k,v])=>[k,v.n])));
   // Roboter: Zerfallen und Erscheinen
   const rob=await t.p.evaluate(async()=>{const G=__T.G(),b=G.players.find(p=>!p.local);const w=ms=>new Promise(r=>setTimeout(r,ms));const s0=__T.robot(b);b.alive=false;let seen=0,gone=0;for(let i=0;i<60;i++){await w(150);const r=__T.robot(b);if(!r)break;if(r.vis&&r.dT>0&&r.sc<s0.sc)seen=1;if(!r.vis){gone=1;break}if(b.alive)break}
     b.alive=true;let pop=0,back=0;for(let i=0;i<60;i++){await w(150);const r=__T.robot(b);if(!r)break;if(r.spT>0)pop=1;if(r.spT<=0&&Math.abs(r.sc-s0.sc)<1e-6&&r.vis){back=1;break}}return{seen,gone,pop,back}});
   check(rob.seen&&rob.gone,'Abgeschossener Roboter zerfällt sichtbar und verschwindet dann',rob);check(rob.pop&&rob.back,'Roboter erscheint mit Animation und hat danach wieder Normalgröße');
   // Jede Karte aufbauen und einige Bilder lang laufen lassen
   const n=await t.p.evaluate(()=>__T.nMaps());const res=[];
   for(let i=0;i<n;i++){const r=await t.p.evaluate(i=>__T.loadMap(i),i);await t.p.waitForTimeout(700);r.tris=await t.p.evaluate(()=>__T.tris());res.push(r)}
   check(res.length===n&&res.every(r=>r.anims>=5),`Alle ${n} Karten bauen sich auf, jede hat laufende Animationen`,res.map(r=>r.n+':'+r.anims).join(' '));
   console.log('  Dreiecke je Karte (Info): '+res.map(r=>r.th+' '+Math.round(r.tris/1000)+'k').join(', '));
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  {const t=await L.open({});await L.toMenu(t);const ok=await L.start(t,'rounds');
   const n=await t.p.evaluate(()=>__T.nMaps());let bad=0;for(let i=0;i<n;i+=3){await t.p.evaluate(i=>__T.loadMap(i),i);await t.p.waitForTimeout(400)}
   check(ok&&await t.p.evaluate(()=>__T.txs())===1&&t.errs.length===0,'Ohne Grafikkarte (Software-Rendering): einfache Texturen, keine Fehler',t.errs.slice(0,5));await t.close()}
  L.done()})();
