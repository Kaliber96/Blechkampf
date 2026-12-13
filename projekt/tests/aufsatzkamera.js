// Arsenal: Kamera fährt zum gewählten Aufsatz (seit 0.46, Wunsch von Kaliber96).
// Im Reiter „Aufsätze“ fährt die Kamera nach dem Antippen eines Aufsatzes nah an Visier, Lauf, Magazin oder Griff,
// die Waffe hört auf, sich selbst zu drehen, und wendet die passende Seite zur Kamera. Geprüft wird:
// 1. Ohne Auswahl bleibt die Kamera in der Grundstellung und die Waffe dreht sich.
// 2. Für jede kaufbare Waffe (außer Blaster) und jeden der vier Plätze, am PC (1280×720) und hochkant am Handy (390×780):
//    der Aufsatz steht nah an der Mitte der freien Bildfläche (neben bzw. über dem Kasten), die Kamera ist deutlich näher dran,
//    die Waffe steht still.
// 3. Ein anderer Aufsatz am selben Platz: Die Waffe springt nicht in die Ausgangsdrehung zurück.
// 4. Ziehen dreht die Waffe von Hand, sie dreht danach nicht von selbst zurück.
// 5. Zurück zu „Waffen“ und „Panzer“: Kamera fährt in die Grundstellung, die Waffe dreht sich wieder.
// 6. Arsenal schließen, während die Kamera nah dran ist: Shop/Menü und das nächste Öffnen beginnen in der Grundstellung.
// 7. Blaster (keine Aufsätze): Kamera bleibt in der Grundstellung. Keine Fehlermeldungen.
// Mit 0.45.2 läuft der Test gar nicht erst (die Kamerafahrt und ihre Teile gibt es dort nicht). Mit 0.46.0 bestehen alle 34 Prüfungen;
// der erste Lauf mit festen Wartezeiten scheiterte am PC elfmal, weil der Testbrowser langsam rechnet – seitdem wartet der Test, bis die Kamera angekommen ist.
// Grenze: echte Handys und Finger-Ziehen auf dem Touchscreen prüft dieser Test nicht (Ziehen nur mit der Maus im Testbrowser).
// Aufruf: node tests/aufsatzkamera.js
const L=require('./lib.js');const{check}=L;
const save={'blechduell-prog':JSON.stringify({tut:2,xp:900000,coins:9000000,gems:45}),'blechduell-opt':JSON.stringify({nick:'Test'})};
// Nur in der Test-Kopie: Zugang zu den Werten des Spiels (das Spielskript gibt sie sonst nicht nach außen)
const PT=s=>s.replace('function gFocReset(){',"window.__AK={get G(){return G},get WPN(){return WPN},get ATT(){return ATT},get gCam(){return gCam},get aModel(){return aModel},ownsW:i=>ownsW(i),arsenalAct:a=>arsenalAct(a)};function gFocReset(){");
const PC={width:1280,height:720},HOCH={width:390,height:780};
// Messung im Browser: Abstand der Kamera zur Grundstellung, Drehung der Waffe, Lage des Aufsatz-Blickpunkts auf dem Bildschirm
const MESS=k=>{const{gCam,aModel}=window.__AK,c=gCam.position,r={base:+Math.hypot(c.x-2.5,c.y-1.42,c.z-2.5).toFixed(3),ry:aModel&&aModel.g?+aModel.g.rotation.y.toFixed(3):null,
    dist:+Math.hypot(c.x,c.y-.33,c.z).toFixed(2)};
  if(k&&aModel&&aModel.fp&&aModel.fp[k]){aModel.g.updateMatrixWorld(true);gCam.updateMatrixWorld(true);const w=aModel.g.localToWorld(aModel.fp[k].clone()),s=w.clone().project(gCam);
    const x=(s.x+1)/2*innerWidth,y=(1-s.y)/2*innerHeight,pn=document.querySelector('#arsenal .gpanel').getBoundingClientRect(),land=innerWidth>innerHeight*1.05;
    const fr=land?{l:pn.right,t:0,r:innerWidth,b:innerHeight}:{l:0,t:0,r:innerWidth,b:pn.top},cx=(fr.l+fr.r)/2,cy=(fr.t+fr.b)/2;
    Object.assign(r,{x:Math.round(x),y:Math.round(y),fr:[fr.l,fr.t,fr.r,fr.b].map(Math.round),ab:+gCam.position.distanceTo(w).toFixed(2),
      imFrei:x>fr.l&&x<fr.r&&y>fr.t&&y<fr.b,mitte:Math.abs(x-cx)<(fr.r-fr.l)*.2&&Math.abs(y-cy)<(fr.b-fr.t)*.2})}
  return r};
const mess=(p,k)=>p.evaluate(MESS,k||null);
// Warten auf einen Zustand statt auf die Uhr (der Testbrowser rechnet ohne Grafikkarte, einzelne Bilder dauern lange):
// ruhig = Waffe dreht sich zwischen zwei Messungen (0,4 s) kaum noch und die Kamera bewegt sich nicht mehr; grund = Kamera in der Grundstellung
const ruhig=async(p,k,ms=15000)=>{const t0=Date.now();let a=await mess(p,k);for(;;){await p.waitForTimeout(400);const b=await mess(p,k);
  if(Math.abs(b.ry-a.ry)<.01&&Math.abs(b.base-a.base)<.01||Date.now()-t0>ms)return[a,b];a=b}};
const grund=async(p,ms=15000)=>{const t0=Date.now();for(;;){const a=await mess(p);if(a.base<.01||Date.now()-t0>ms)return a;await p.waitForTimeout(300)}};
const tab=(p,v)=>p.evaluate(v=>document.querySelector(`#aTabs [data-v="${v}"]`).click(),v);
const waffe=(p,i)=>p.evaluate(i=>{document.querySelector(`#aList [data-w="${i}"]`).click();const A=window.__AK;if(!A.ownsW(A.WPN[i].id))A.arsenalAct('buyw')},i);
const aufsatz=(p,k,i)=>p.evaluate(([k,i])=>{const b=document.querySelector(`#aList .aopt[data-k="${k}"][data-i="${i}"]`);if(!b)return false;b.click();return true},[k,i]);
const SLOTS=['sight','barrel','mag','grip'];
(async()=>{
  for(const [vn,vp] of [['PC',PC],['hochkant',HOCH]]){
    console.log(`\n${vn} (${vp.width}×${vp.height})`);
    const t=await L.open({vp,ls:save,patch:PT});const p=t.p;await L.toMenu(t);
    await p.evaluate(()=>openArsenal());await p.waitForTimeout(900);
    const ws=await p.evaluate(()=>window.__AK.WPN.map((W,i)=>W.gg||W.m==='blaster'?-1:i).filter(i=>i>=0));
    // 1. Grundstellung
    await waffe(p,ws[3]);await tab(p,'a');await p.waitForTimeout(900);
    let a=await mess(p);await p.waitForTimeout(500);let b=await mess(p);
    check(a.base<.01&&b.base<.01&&Math.abs(b.ry-a.ry)>.1,`${vn}: ohne Auswahl Kamera in Grundstellung, Waffe dreht sich`,{a,b});
    // 2. Alle Waffen × alle Plätze
    for(const wi of ws){await tab(p,'w');await waffe(p,wi);await tab(p,'a');await p.waitForTimeout(300);const name=await p.evaluate(i=>window.__AK.WPN[i].n,wi);const bad=[];
      for(const k of SLOTS){const n=await p.evaluate(k=>window.__AK.ATT[k].length,k);if(!await aufsatz(p,k,n-1)){bad.push(k+': kein Knopf');continue}
        const[m1,m2]=await ruhig(p,k);
        if(!(m2.imFrei&&m2.mitte&&m2.ab<2.4&&m2.dist<3.2&&Math.abs(m2.ry-m1.ry)<.03))bad.push({k,m1,m2})}
      check(!bad.length,`${vn}: ${name} – Visier, Lauf, Magazin und Griff stehen nah in der Mitte der freien Fläche, Waffe steht still`,bad)}
    // 3. Anderer Aufsatz am selben Platz: keine Sprungdrehung
    await tab(p,'w');await waffe(p,ws[4]);await tab(p,'a');await aufsatz(p,'sight',1);
    a=(await ruhig(p,'sight'))[1];await aufsatz(p,'sight',2);await p.waitForTimeout(60);b=await mess(p,'sight');
    check(a.ry!=null&&Math.abs(b.ry-a.ry)<.2,`${vn}: anderer Aufsatz am selben Platz – Waffe behält ihre Drehung`,{a,b});
    // 4. Ziehen (Maus) dreht von Hand und bleibt so
    a=(await ruhig(p,'sight'))[1];
    const px=vp.width>vp.height?Math.round(vp.width*.78):Math.round(vp.width/2),py=vp.width>vp.height?Math.round(vp.height/2):90;
    await p.mouse.move(px,py);await p.mouse.down();for(let s=1;s<=8;s++){await p.mouse.move(px+s*14,py);await p.waitForTimeout(16)}await p.mouse.up();
    b=(await ruhig(p,'sight'))[1];await p.waitForTimeout(1500);const c=await mess(p,'sight');
    check(Math.abs(b.ry-a.ry)>.3&&Math.abs(c.ry-b.ry)<.15&&c.base>.5,`${vn}: Ziehen dreht die Waffe von Hand, sie dreht nicht von selbst zurück`,{a,b,c});
    // 5. Zurück zu „Waffen“, dann Zoom und „Panzer“
    await tab(p,'w');a=await grund(p);await p.waitForTimeout(500);b=await mess(p);
    for(let i=0;i<10&&!(Math.abs(b.ry-a.ry)>.1);i++){await p.waitForTimeout(500);b=await mess(p)} // wartet auf den Zustand: bei langsamen Bildern dreht sich die Waffe in 0,5 s weniger als 0,1
    check(a.base<.01&&Math.abs(b.ry-a.ry)>.1,`${vn}: Reiter „Waffen“ – Kamera zurück in Grundstellung, Waffe dreht sich wieder`,{a,b});
    await tab(p,'a');await aufsatz(p,'mag',1);a=(await ruhig(p,'mag'))[1];await tab(p,'v');b=await grund(p);
    check(a.base>.5&&b.base<.01,`${vn}: Reiter „Panzer“ – Kamera zurück in Grundstellung`,{a,b});
    // 6. Schließen, während die Kamera nah dran ist; danach Shop und erneutes Öffnen
    await tab(p,'a');await aufsatz(p,'barrel',1);a=(await ruhig(p,'barrel'))[1];
    await p.evaluate(()=>document.querySelector('#aX').click());await p.waitForTimeout(100);b=await mess(p);
    const r=await p.evaluate(()=>new Promise(res=>{const{G,gCam}=window.__AK;openArsenal();const m0=Math.hypot(gCam.position.x-2.5,gCam.position.y-1.42,gCam.position.z-2.5);requestAnimationFrame(()=>requestAnimationFrame(()=>res({tab:G.aTab,m0:+m0.toFixed(3),m1:+Math.hypot(gCam.position.x-2.5,gCam.position.y-1.42,gCam.position.z-2.5).toFixed(3)})))}));
    check(a.base>.5&&b.base<.001&&r.m0<.001&&r.m1<.001,`${vn}: Arsenal schließen und neu öffnen – Kamera beginnt in der Grundstellung`,{a,b,r});
    await p.evaluate(()=>document.querySelector('#aX').click());await p.waitForTimeout(300);
    const sh=await p.evaluate(()=>new Promise(res=>{const{gCam}=window.__AK,b=document.querySelector('#toGarage')||document.querySelector('[data-open="garage"]');if(b)b.click();setTimeout(()=>res({auf:!!document.querySelector('#garage.on'),base:+Math.hypot(gCam.position.x-2.5,gCam.position.y-1.42,gCam.position.z-2.5).toFixed(3)}),600)}));
    check(sh.base<.001,`${vn}: Shop danach mit Kamera in Grundstellung`,sh);
    await p.evaluate(()=>{document.querySelectorAll('.ov.on').forEach(o=>o.classList.remove('on'));document.querySelector('#menu').classList.add('on');window.__AK.G.view='';openArsenal()});await p.waitForTimeout(600);
    // 7. Blaster: keine Aufsätze, keine Fahrt
    await tab(p,'w');await p.evaluate(()=>document.querySelector('#aList [data-w="0"]').click());await tab(p,'a');await p.waitForTimeout(1500);
    a=await mess(p);const n=await p.evaluate(()=>document.querySelectorAll('#aList .aopt').length);
    check(n===0&&a.base<.01,`${vn}: Blaster ohne Aufsätze – Kamera bleibt in Grundstellung`,{n,a});
    check(t.errs.length===0,`${vn}: keine Fehlermeldungen`,t.errs.slice(0,3));await t.close()}
  L.done()})();
