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
  // Grafikspeicher (seit 0.26): Nach jedem Match blieben Formen und Bilder im Grafikspeicher liegen, die niemand mehr brauchte –
  // im Zombie-Modus Türen, Fenster und Stationen (rund 400 Teile pro Match), in allen Spielarten Hüte und Waffen der Roboter
  // und bei jedem Waffenwechsel die alte Waffe in der Hand. Am Handy läuft der Speicher dann irgendwann voll.
  // Geprüft wird: Alles, was die Grafikkarte nach mehreren Matches noch hält, hängt im Bild oder steht in einem Zwischenspeicher.
  // seit 0.43: Die Formen der Blender-Waffen (B3M.geo, je Waffe und Rolle einmal, gemeinsam benutzt) bleiben absichtlich im Zwischenspeicher – sie gelten als gehalten
  // seit 0.49: ebenso die Formen der Blender-Hüte (HB3.g, je Hutteil einmal) – welche davon nach den Matches übrig sind, hängt an den zufälligen Hüten der Bots
  console.log('\n9c) Grafikspeicher nach mehreren Matches');
  {const t=await L.open({vp:{width:640,height:360},patch:s=>{const x='window.__T={';if(!s.includes(x))throw new Error('Test-Haken nicht gefunden');
     return s.replace(x,'window.__T={toMenu:()=>toMenu(),gpuRef:()=>[[matCache,WMAT,WTX,M,GEO,texCache,envCache,glowMatC,bulMatC,trMatC,wskC,KG,KTX,WSKT,WSKM,WSKG,RFXG,SKINANIM,WSKANIM,ZM,RK3,glowTex,ovCache,B3M,HB3],[scene,vmScene,gScene,world]],')}});
   const{p}=t;await L.toMenu(t);
   // ab jetzt merken: welche Formen und Bilder neu entstehen und welche die Grafikkarte gerade hält (three.js meldet sich dafür mit „dispose“ an und wieder ab)
   await p.evaluate(()=>{const live=window.__live=new Set(),neu=window.__neu=new WeakSet();
     const BG=THREE.BufferGeometry.prototype,sa=BG.setAttribute;BG.setAttribute=function(...a){neu.add(this);return sa.apply(this,a)};
     const TX=THREE.Texture.prototype,d=Object.getOwnPropertyDescriptor(TX,'needsUpdate');Object.defineProperty(TX,'needsUpdate',{set(v){neu.add(this);d.set.call(this,v)},get:d.get,configurable:true});
     for(const P of[BG,TX]){const ad=P.addEventListener,rm=P.removeEventListener;P.addEventListener=function(ty,f){if(ty==='dispose')live.add(this);return ad.call(this,ty,f)};P.removeEventListener=function(ty,f){if(ty==='dispose')live.delete(this);return rm.call(this,ty,f)}}});
   const spiel=async(gm,mitte)=>{const ok=await L.start(t,gm);await p.waitForTimeout(1500);if(mitte)await mitte();await p.waitForTimeout(800);await p.evaluate(()=>__T.toMenu());await p.waitForTimeout(1200);
     for(let k=0;k<4;k++){const o=await t.ov();if(/rankUp/.test(o)){await p.click('#ruOk');await p.waitForTimeout(300);continue}if(/wkEnd/.test(o)){await p.click('#wkOk');await p.waitForTimeout(300);continue}if(/offPop/.test(o)){await p.evaluate(()=>document.querySelector('#opLater').click());await p.waitForTimeout(300);continue}break}return ok};
   const gestartet=[await spiel('zm'),await spiel('zm'),await spiel('gg',async()=>{for(const w of['pistol','smg','shotgun','ak','sniper']){await p.evaluate(w=>{__T.me().st.wm=w},w);await p.waitForTimeout(250)}}),await spiel('dm')];
   const w=await p.evaluate(()=>{const TXK=['map','emissiveMap','alphaMap','normalMap','roughnessMap','metalnessMap','aoMap','bumpMap','lightMap','envMap'],ref=new Set();
     const halten=o=>{if(o.geometry)ref.add(o.geometry);for(const m of(o.material?[].concat(o.material):[])){ref.add(m);for(const k of TXK)if(m[k])ref.add(m[k])}};
     const tief=(o,t)=>{if(!o||typeof o!=='object')return;if(o.isMaterial){ref.add(o);for(const k of TXK)if(o[k])ref.add(o[k]);return}if(o.isTexture||o.isBufferGeometry){ref.add(o);return}if(o.isObject3D)return o.traverse(halten);if(t>0)for(const v of Object.values(o))tief(v,t-1)};
     const[caches,scenes]=__T.gpuRef();tief(caches,3);for(const sc of scenes)if(sc){sc.traverse(halten);if(sc.environment)ref.add(sc.environment)}
     let geo=0,tex=0;for(const o of window.__live){if(!window.__neu.has(o)||ref.has(o))continue;if(o.isTexture)tex++;else geo++}return{verwaist:geo+tex,formen:geo,bilder:tex,gehalten:window.__live.size}});
   check(gestartet.every(Boolean),'Zombies, Zombies, Waffen-Wettlauf (mit 5 Waffenwechseln) und Jeder gegen jeden starten nacheinander',gestartet);
   check(w.verwaist<=3,'Danach hält die Grafikkarte keine verwaisten Formen und Bilder mehr (vor 0.26: über 1000 nach diesen vier Matches)',w);
   check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,5));await t.close()}
  L.done()})();
