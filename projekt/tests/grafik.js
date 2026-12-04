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
  // Wandbilder der Karten: Jedes Motiv lässt sich malen. Stern, Blitz, Schneeflocke und die Zacken-Zeichen der Höhle sind ab 0.13.2-beta entfernt.
  // Ein fehlendes Motiv fiele sonst nicht auf: Das Spiel fängt den Fehler ab und zeigt die Karte dann einfach ohne Bilder.
  console.log('\n9b) Wandbilder der Karten');
  {const t=await L.open({patch:s=>{const x='window.__T={';if(!s.includes(x))throw new Error('Test-Haken nicht gefunden');return s.replace(x,'window.__T={DETAIL,detailAtlas,')}});await L.toMenu(t);
   const wb=await t.p.evaluate(()=>{const out={};for(const key in __T.DETAIL){const D=__T.DETAIL[key];try{const c=document.createElement('canvas');c.width=c.height=1024;const k=c.getContext('2d');k.drawImage(__T.detailAtlas(key).image,0,0,1024,1024);const leer=[];
       const voll=(x,y,w,h)=>{const d=k.getImageData(x,y,w,h).data;let n=0;for(let i=3;i<d.length;i+=4)if(d[i]>40)n++;return n/(d.length/4)};
       for(let i=0;i<4;i++){if(voll((i%2)*512,((i/2)|0)*256,512,256)<.02)leer.push('breit'+i);if(voll(i*256,512,256,256)<.02)leer.push('bild'+i);if(voll(i*256,768,256,256)<.004)leer.push('boden'+i)}
       out[key]={leer,ic:D.ic,st:D.st,wd:D.wd}}catch(e){out[key]={fehler:String(e),ic:D.ic,st:D.st,wd:D.wd}}}return out});
   const K=Object.keys(wb);
   check(K.length>=12&&K.every(k=>!wb[k].fehler),`Wandbilder aller ${K.length} Welten lassen sich malen`,K.filter(k=>wb[k].fehler).map(k=>k+': '+wb[k].fehler));
   check(K.every(k=>wb[k].leer&&!wb[k].leer.length),'Jedes der 12 Bilder je Welt ist wirklich gemalt (kein leeres Feld)',K.filter(k=>wb[k].leer&&wb[k].leer.length).map(k=>k+': '+wb[k].leer));
   const WEG=['star','bolt','flocke'],WORT=['ZAPP','VOLT','BZZT'];
   check(K.every(k=>wb[k].st!=='rune'&&!wb[k].ic.some(i=>WEG.includes(i))&&!wb[k].wd.some(w=>WORT.includes(w))),'Stern, Blitz, Schneeflocke und Zacken-Zeichen kommen in keiner Welt mehr vor',K.map(k=>k+':'+wb[k].st+':'+wb[k].ic.join('/')).join(' '));
   check(['zrobot','biohaz','kralle','auge','maul','schrauber'].every(m=>K.some(k=>wb[k].ic.includes(m)))&&['kralle','biohaz','schaedel','hand'].every(m=>wb.zmb.ic.includes(m)),'Die neuen Motive (Zombie-Roboter, Gefahrenzeichen, Krallen, Auge, Maul, Roboter-Schädel) hängen an den Wänden – auch auf der Zombie-Karte');
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  L.done()})();
