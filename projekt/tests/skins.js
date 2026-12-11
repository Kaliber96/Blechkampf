// Tests für Skin-Ausstattung, Waffenskins und den Ausstellungsraum (Inventar und Arsenal).
// Aufruf: node tests/skins.js
const L=require('./lib.js');const{check}=L;
const all=n=>[...Array(n).keys()];
const save=(gfx,more,coins)=>({'blechduell-prog':JSON.stringify({tut:2,xp:500000,day:'x',coins:coins||5000,gems:50,wo:{ak47:{sight:[0],barrel:[0],mag:[0],grip:[0]}},own:{s:all(44),h:all(28),w:all(38),t:all(18),k:all(9),d:all(10)}}),'blechduell-opt':JSON.stringify(Object.assign({mode:'solo',nick:'Ben',gfx},more||{}))});
// Vorschaubilder in den Kacheln ausmessen: Bildgröße, Deckkraft der Ecken, Anteil deckender Randpunkte (in %), gezeigte Breite
const bilder=(p,sel)=>p.evaluate(async sel=>{const out=[];for(const el of[...document.querySelectorAll(sel)].slice(0,8)){const m=/url\("?([^")]+)"?\)/.exec(el.style.backgroundImage||'');if(!m)continue;
    const im=new Image();await new Promise(r=>{im.onload=r;im.onerror=r;im.src=m[1]});const w=im.naturalWidth,h=im.naturalHeight;if(!w||!h)continue;
    const c=document.createElement('canvas');c.width=w;c.height=h;const k=c.getContext('2d');k.drawImage(im,0,0);const d=k.getImageData(0,0,w,h).data;let rand=0;
    for(let x=0;x<w;x++){if(d[x*4+3]>=128)rand++;if(d[((h-1)*w+x)*4+3]>=128)rand++}for(let y=0;y<h;y++){if(d[y*w*4+3]>=128)rand++;if(d[(y*w+w-1)*4+3]>=128)rand++}
    out.push({w,h,ecke:Math.max(d[3],d[(w-1)*4+3],d[(h-1)*w*4+3],d[(h*w-1)*4+3]),rand:Math.round(rand/(2*(w+h))*100),breit:Math.round(el.getBoundingClientRect().width)})}return out},sel);
const fertig=async p=>{let th=null;for(let i=0;i<160;i++){th=await p.evaluate(()=>__T.sk.th());if(th.q===0)break;await p.waitForTimeout(250)}await p.waitForTimeout(400);return th};
(async()=>{
  console.log('12) Skins, Waffenskins, Ausstellungsraum');
  for(const[name,o]of[['volle Grafik',{txs:2,ls:save('hoch')}],['Grafikstufe „Schnell“',{ls:save('schnell')}]]){
    const t=await L.open(o);await L.toMenu(t);const p=t.p;
    // Jede Skin-Ausstattung bauen: ohne Hut, mit Hut, mit Helm – zusammengefasst und bewegt
    const kits=await p.evaluate(()=>{const K=__T.sk,bad=[],cnt=[];let n=0;
      for(let id=0;id<K.SKINS.length;id++)for(const[ht,wp]of[[0,undefined],[3,undefined],[0,[0,0,0,0,0,0,1]]]){try{let r=K.mkRobot(K.COLS[0],id,ht,0,wp);if(!r.kit)throw new Error('ohne Ausstattung');const kids=r.kit.children.length;r=K.robotBatch(r);
          K.animRobot(Object.assign({},K.GP),r,.016,{});if(r.kit.userData.anim)for(let q=0;q<5;q++)r.kit.userData.anim(2+q*.3,.3);let m=0;r.g.traverse(x=>{if(x.isMesh)m++});if(!ht&&!wp)cnt.push(kids);K.robotFree(r);n++}catch(e){bad.push(id+'/'+ht+(wp?'h':'')+': '+e.message)}}
      return{n,bad,empty:cnt.map((c,i)=>c?-1:i).filter(i=>i>0),lq:K.lq(),skins:K.SKINS.length}});
    check(kits.bad.length===0&&kits.n===kits.skins*3,`${name}: alle ${kits.skins} Skins lassen sich mit Ausstattung bauen (ohne Hut, mit Hut, mit Helm)`,kits.bad.slice(0,4));
    check(kits.empty.length===0,`${name}: jeder Skin außer „Standard“ hat eigene Anbauteile`,kits.empty);
    // Jeder Waffenskin auf jeder Waffe
    const ws=await p.evaluate(()=>{const K=__T.sk,bad=[],mats=new Set(),parts=[];
      for(let id=1;id<K.WSK.length;id++)for(let wi=0;wi<K.WPN.length;wi++){try{const m=K.wpnModel(K.WPN[wi].m,[0,0,0,0],K.COLS[0],1),s0=m.shell.material;K.wskApply(m,id);if(m.shell.material===s0||!m.shell.material.map)throw new Error('kein Muster');mats.add(m.shell.material.uuid);
          if(wi===4){let n=0;m.g.traverse(x=>{if(x.isMesh&&x.material===m.shell.material)n++});parts.push(n)}}catch(e){bad.push(K.WSK[id].n+'/'+K.WPN[wi].id+': '+e.message)}}
      K.animateWsk(1.3);K.animateSkins(1.3);return{bad,mats:mats.size,n:K.WSK.length-1,parts:Math.min(...parts)}});
    check(ws.bad.length===0,`${name}: alle ${ws.n} Waffenskins passen auf alle 9 Waffen`,ws.bad.slice(0,4));
    check(ws.mats===ws.n,`${name}: jeder Waffenskin hat ein eigenes Muster`,ws.mats);
    check(ws.parts>=3,`${name}: das Muster überzieht bei der AK-47 Gehäuse, Handschutz und Schaft`,ws.parts);
    // Inventar: jeden Reiter öffnen
    await p.evaluate(()=>document.querySelector('#toInv').click());await p.waitForTimeout(900);const tabs=[];
    for(const tab of['skin','hat','wsk','trl','kfx','dnc']){await p.evaluate(tab=>{const b=document.querySelector('#gTabs [data-v="'+tab+'"]');b&&b.click()},tab);await p.waitForTimeout(700);tabs.push([tab,await p.evaluate(()=>({gw:__T.sk.gw(),bot:__T.sk.bot(),n:document.querySelectorAll('#gList button, #gGrid button, #garage .gi').length}))])}
    const wt=tabs.find(x=>x[0]==='wsk')[1],st=tabs.find(x=>x[0]==='dnc')[1];
    check(!!wt.gw&&wt.bot===false,`${name}: im Reiter „Waffenskins“ schwebt die Waffe, der Roboter ist ausgeblendet`,wt);
    check(!!wt.gw&&wt.gw.mir===!kits.lq,`${name}: Spiegelbild der Waffe ${kits.lq?'ist auf „Schnell“ abgeschaltet':'ist da'}`);
    check(!st.gw&&st.bot===true,`${name}: in den anderen Reitern steht wieder der Roboter da`,st);
    // Vorschaubilder werden fertig
    let th=null;for(let i=0;i<120;i++){th=await p.evaluate(()=>__T.sk.th());if(th.q===0&&th.n>20)break;await p.waitForTimeout(250)}
    check(th.q===0&&th.n>20,`${name}: Vorschaubilder der Skins werden gezeichnet`,th);
    // Seit 0.31 (Wunsch: „Icons so, dass man sie erkennt“): Die Bilder werden mit mindestens 192 Punkten gezeichnet (bis 0.30: 128) und sind freigestellt
    // (bis 0.30: dunkler Kasten bis an den Rand). In der Liste sind sie etwa doppelt so groß zu sehen (bei diesem Fenster bis 0.30: 58 Punkte breit).
    await p.evaluate(()=>{const b=document.querySelector('#gTabs [data-v="skin"]');b&&b.click()});await p.waitForTimeout(600);await fertig(p);const bs=await bilder(p,'#gopts .opt .sw.th');
    check(bs.length>=6&&bs.every(b=>b.w>=192&&b.h===b.w&&b.ecke<8&&b.rand<=3),`${name}: Vorschaubilder sind groß gezeichnet (mindestens 192 Punkte) und freigestellt (Ecken durchsichtig, nichts stößt an den Rand)`,bs.slice(0,3));
    check(bs.length>=6&&bs.every(b=>b.breit>=80),`${name}: in der Liste sind die Bilder groß zu sehen (mindestens 80 Punkte breit)`,bs.map(b=>b.breit));
    // Seit 0.31 ist die Liste eine Karte mit runden Ecken über der Bühne (bis 0.30: Fläche von ganz oben bis ganz unten mit harter Kante zur Vorschau)
    const karte=await p.evaluate(()=>{const g=document.querySelector('#garage .gpanel'),cs=getComputedStyle(g),b=g.getBoundingClientRect();return{ecken:parseFloat(cs.borderTopRightRadius)||0,links:Math.round(b.left),oben:Math.round(b.top),unten:Math.round(innerHeight-b.bottom)}});
    check(karte.ecken>=20&&karte.links>=8&&karte.oben>=8&&karte.unten>=8,`${name}: die Liste ist eine Karte mit runden Ecken und Abstand zum Bildrand`,karte);
    // Waffenskin anprobieren: Waffe wird neu gebaut
    const k0=wt.gw&&wt.gw.key;await p.evaluate(()=>{const b=document.querySelector('#gTabs [data-v="wsk"]');b&&b.click()});await p.waitForTimeout(500);
    await fertig(p);const bw=await bilder(p,'#gopts .opt .sw.th');
    check(bw.length>=6&&bw.every(b=>b.w>=384&&b.w===2*b.h&&b.ecke<8&&b.breit>=100),`${name}: Waffenskins haben breite, freigestellte Bilder (mindestens 384 × 192 Punkte, in der Liste mindestens 100 Punkte breit)`,bw.slice(0,2));
    await p.evaluate(()=>{__T.opt.wsk=7});await p.waitForTimeout(700);const k1=await p.evaluate(()=>__T.sk.gw());
    check(!!k1&&k1.key!==k0&&/\/7$/.test(k1.key),`${name}: anderer Waffenskin → die schwebende Waffe wechselt`,k1);
    await p.evaluate(()=>document.querySelector('#gDone').click());await p.waitForTimeout(500);
    // Arsenal: Waffe schwebt, Reiter „Panzer“ zeigt den Roboter
    await p.evaluate(()=>document.querySelector('#toArs').click());await p.waitForTimeout(900);const a1=await p.evaluate(()=>({am:__T.sk.am(),env:__T.sk.env(),gw:__T.sk.gw()}));
    check(!!a1.am&&a1.am.base&&!a1.gw&&a1.env,`${name}: im Arsenal schwebt die gewählte Waffe (mit Umgebungslicht)`,a1);
    // Seit 0.27 dreht sich die Waffe um ihre Mitte (bis 0.26 lag der Drehpunkt nahe am Lauf: Abstand zur Mitte etwa ein Fünftel der Länge, der Kolben ragte zeitweise aus dem Bild)
    check(!!a1.am&&a1.am.mitte!=null&&a1.am.mitte<.02,`${name}: im Arsenal dreht sich die Waffe um ihre Mitte`,a1.am);
    // Seit 0.27: eigene Bühne mit Drehteller; Boden und Wand ohne Filmlook-Tonung (die machte die Farben blass).
    // Seit 0.31 (Wunsch: neuer Hintergrund für Skins und Waffenskins): Showbühne in tiefem Violettblau, Lichtring um den Drehteller und
    // ein Strahlenfächer hinter Roboter oder Waffe (in der Farbe der Seltenheit).
    // Seit 0.35 (Wunsch: Hintergrund komplett neu): Arcade-Bühne im Sonnenuntergang – vor dem Strahlenfächer steht eine große Retro-Sonne genau hinter
    // Roboter oder Waffe. Mit 0.34 schlägt diese Prüfung fehl (keine Sonne).
    const b1=await p.evaluate(()=>__T.sk.buehne());
    check(b1.hell===1&&b1.platte===true&&b1.ring===true&&b1.strahlen===true&&b1.sonne===true&&b1.boden===false&&b1.wand===false,`${name}: Arsenal zeigt die Bühne mit Drehteller, Lichtring, Strahlenfächer und Sonne`,b1);
    await p.evaluate(()=>{const b=document.querySelector('#arsenal [data-w="4"]');b&&b.click()});await p.waitForTimeout(600);
    await p.evaluate(()=>{const b=document.querySelector('#aTabs [data-v="v"]');b&&b.click()});await p.waitForTimeout(700);const a2=await p.evaluate(()=>__T.sk.am());
    check(!!a2&&!a2.base,`${name}: Reiter „Panzer“ zeigt den Roboter`,a2);
    await p.evaluate(()=>document.querySelector('#aDone').click());await p.waitForTimeout(400);
    // Kiste öffnen nutzt denselben Raum dunkel: dort keine Platte, kein Lichtring, kein Strahlenfächer, keine Sonne, Boden und Wand wie bisher
    await p.evaluate(()=>__T.openBox('b',[{k:'c',v:50}]));await p.waitForTimeout(1500);const b2=await p.evaluate(()=>__T.sk.buehne());
    check(b2.hell===0&&b2.platte===false&&b2.ring===false&&b2.strahlen===false&&b2.sonne===false&&b2.boden===true&&b2.wand===true,`${name}: beim Kisten-Öffnen bleibt der Raum dunkel wie bisher (ohne Platte, Lichtring, Strahlenfächer und Sonne)`,b2);
    await p.evaluate(()=>{document.querySelector('#box').classList.remove('on')});await p.waitForTimeout(500);
    check(t.errs.length===0,`${name}: keine JavaScript-Fehler`,t.errs.slice(0,5));await t.close()}
  // Im Match: eigene Waffe mit Skin in der Ich-Ansicht, Bots mit Waffenskins
  {const t=await L.open({txs:2,ls:save('hoch',{wpn:'ak47',wsk:8})});await L.toMenu(t);const ok=await L.start(t,'dm');const p=t.p;
   const r=await p.evaluate(()=>{const G=__T.G(),m=__T.me();let i=0;for(const q of G.players){if(q===m)continue;q.ws=1+(i*5)%22;q.wp=[1+i%8,0,0,0,0,0,0];i++}return{ws:m.ws,wm:m.st&&m.st.wm,n:i}});await p.waitForTimeout(2500);
   check(ok&&r.ws===8&&r.wm==='ak'&&t.errs.length===0,'Match mit Waffenskin (eigene Waffe und Bots) läuft ohne Fehler',Object.assign(r,{errs:t.errs.slice(0,3)}));await t.close()}
  // Titan-Skins: Sie sollen sich wirklich bewegen (Muster wandert oder Leuchten ändert sich), Anbauteile ebenso
  {const t=await L.open({txs:2,patch:s=>s.replace('window.__T={','window.__T={SKINANIM,WSKANIM,dOff:v=>{dailyOffers.d=dayStr(new Date());dailyOffers.v=v},'),ls:save('hoch',null,5000000)});await L.toMenu(t);const p=t.p;
   const a=await p.evaluate(()=>{const K=__T.sk,out={skins:[],waffen:[],kit:[]};const wert=m=>[m.map?+m.map.offset.x.toFixed(4):0,m.map?+m.map.offset.y.toFixed(4):0,+(+m.emissiveIntensity).toFixed(3)].join('/');
     for(let id=39;id<=43;id++){const n0=__T.SKINANIM.length;let r=K.mkRobot(K.COLS[0],id,0,0);const neu=__T.SKINANIM.slice(n0).filter(x=>x.id===id);const w=new Set();for(const tt of[.3,.9,1.7,2.6,3.1]){K.animateSkins(tt);for(const x of neu)w.add(wert(x.m))}
       const pos=()=>{const o=[];r.kit.traverse(x=>{o.push(x.visible?1:0,x.position.x.toFixed(3),x.position.y.toFixed(3),x.rotation.x.toFixed(3),x.rotation.y.toFixed(3),x.rotation.z.toFixed(3),x.scale.x.toFixed(3),(x.material&&x.material.opacity!=null?x.material.opacity:1).toFixed(3))});return o.join()};
       let bew=false;if(r.kit.userData.anim){const st=new Set();for(const tt of[1,1.1,1.25,1.8,2.3,2.9]){r.kit.userData.anim(tt,.016);st.add(pos())}bew=st.size>=2}
       out.skins.push({id,n:K.SKINS[id].n,anim:neu.length,werte:w.size});out.kit.push(bew);K.robotFree(r)}
     for(let id=33;id<=37;id++){const m=K.wpnModel(K.WPN[4].m,[0,0,0,0],K.COLS[0],1);K.wskApply(m,id);const P=m.shell.material,Q=(P.userData&&P.userData.src)||P,w=new Set();for(const tt of[.3,.9,1.7,2.6,3.1]){K.animateWsk(tt);w.add(wert(P))}out.waffen.push({id,n:K.WSK[id].n,an:(__T.WSKANIM.find(x=>x.P===Q)||{d:{}}).d.an||'',werte:w.size})}
     return out});
   check(a.skins.every(x=>x.anim>=1&&x.werte>=2),'Titan-Skins: bei allen fünf bewegt sich die Oberfläche (Muster wandert oder Leuchten pulsiert)',a.skins);
   check(a.kit.every(x=>x),'Titan-Skins: bei allen fünf bewegen sich auch die Anbauteile',a.kit);
   check(a.waffen.every(x=>x.an&&x.werte>=2),'Titan-Waffenskins: alle fünf sind bewegt',a.waffen);
   // Tagesshop (seit 0.31): Das große Angebot bekommt ein eigenes, größeres Bild. Bis 0.30 wurde das kleine Bild (128 Punkte) vergrößert gezeigt und war unscharf.
   // Die Angebote wechseln täglich; für die Prüfung werden drei feste Angebote eingesetzt (ein Skin als großes Angebot, ein Hut, ein Waffenskin).
   await p.evaluate(()=>__T.dOff([{t:'s',i:9,r:'l',ex:true,off:.2,feat:1,price:800},{t:'h',i:5,r:'e',ex:true,off:.3,price:300},{t:'w',i:7,r:'r',ex:true,off:.15,price:200}]));
   await p.evaluate(()=>document.querySelector('#toGarage').click());await p.waitForTimeout(1200);await fertig(p);
   const gf=await bilder(p,'#gDaily .dopt.feat .sw.th'),gn=await bilder(p,'#gDaily .dopt:not(.feat) .sw.th');
   check(gf.length===1&&gn.length>=1&&gf[0].w>=gn[0].w*1.4&&gf[0].breit>=100,'Tagesshop: Das große Angebot hat ein eigenes, größeres Bild',{gross:gf[0],normal:gn[0]});
   // Kleines Fenster (640 × 360): In den schmalen Kacheln des Tagesshops überdeckten sich die Schilder „Nur hier“ und Rabatt (bis 0.30 um rund
   // 18 Punkte). Seit 0.31 sind beide Schilder in schmalen Kachelreihen etwas kleiner und haben Abstand.
   const sch=await p.evaluate(()=>[...document.querySelectorAll('#gDaily .dopt:not(.feat)')].map(d=>{const a=d.querySelector('.exb'),b=d.querySelector('.off');return a&&b?Math.round((b.getBoundingClientRect().left-a.getBoundingClientRect().right)*10)/10:null}).filter(x=>x!==null));
   check(sch.length>=2&&sch.every(x=>x>=1),'Tagesshop im kleinen Fenster: Die Schilder „Nur hier“ und Rabatt überdecken sich nicht',sch);
   await p.evaluate(()=>document.querySelector('#gDone').click());await p.waitForTimeout(500);
   // Kleines Handy im Querformat (640 × 360) mit sehr hohem Kontostand (5 Millionen Münzen): Bis 0.30 lag die Münzanzeige im Inventar über dem
   // Titel (gemessen: 77 Punkte weit). Seit 0.31 rutscht sie in eine eigene Zeile, wenn der Platz nicht reicht.
   // Gemessen wird am Text des Titels (waagerecht) und an seinem Kasten (senkrecht; der Kasten ist leicht gedreht, darum bis zu 8 Punkte Spiel).
   await p.evaluate(()=>document.querySelector('#toInv').click());await p.waitForTimeout(900);
   const kz=await p.evaluate(()=>{const h=document.querySelector('#garage .ghead'),t=h.querySelector('h2'),c=h.querySelector('.coins'),ra=document.createRange();ra.selectNodeContents(t);const tx=ra.getBoundingClientRect(),tb=t.getBoundingClientRect(),cb=c.getBoundingClientRect();
     return{titel:t.textContent,nebeneinander:Math.round(Math.min(tx.right,cb.right)-Math.max(tx.left,cb.left)),uebereinander:Math.round(Math.min(tb.bottom,cb.bottom)-Math.max(tb.top,cb.top)),muenzen:c.textContent.trim().slice(0,12)}});
   check(!(kz.nebeneinander>2&&kz.uebereinander>8),'Kleines Handy quer, 5 Millionen Münzen: Titel und Münzanzeige im Inventar überdecken sich nicht',kz);
   await p.evaluate(()=>document.querySelector('#gDone').click());await p.waitForTimeout(300);
   check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close()}
  L.done()})();
