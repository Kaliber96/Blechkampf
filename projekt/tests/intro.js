// Tests für das Start-Intro (3D-Szene mit zwei Robotern, Schriftzug, Übergang ins Menü):  node tests/intro.js
const L=require('./lib.js');const{check}=L;
const PT=s=>s.replace('window.__T={','window.__T={INTRO,ITL,introProj,unlock,getNow:()=>NOW,gS:()=>gScene,gB:()=>gBot,SND,SVOL,SREV,AU:()=>AU,setAU:c=>{AU.ctx=c},setNow:v=>{NOW=v},aw:()=>audWake,');
// Die Uhr des Intros von außen stellen (Sekunden seit Intro-Beginn), damit jeder Zeitpunkt unabhängig vom Tempo des Test-Browsers geprüft werden kann
const uhr=p=>p.evaluate(()=>{const I=__T.INTRO;window.__CLK=I.now();I.now=()=>window.__CLK});
const echt=p=>p.evaluate(()=>{__T.INTRO.now=()=>performance.now()/1000});
const bild=p=>p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));
const stelle=async(p,t)=>{await p.evaluate(t=>{window.__CLK=__T.INTRO.t0+t},t);await bild(p)};
const stelleG=async(p,g)=>{await p.evaluate(g=>{const I=__T.INTRO;window.__CLK=I.t0+I.go+g},g);await bild(p)}; // g: Sekunden nach dem Antippen
const weg=async p=>{for(let i=0;i<40;i++){if(await p.evaluate(()=>!document.querySelector('#splash')))return true;await p.waitForTimeout(100)}return false};
const roboter=p=>p.evaluate(()=>{const I=__T.INTRO,sub=document.querySelector('.sp-sub').getBoundingClientRect();
  return I.bots.map(r=>{const v=r.g.position,q=__T.introProj(v.x,v.y+.3,v.z);return{x:Math.round(q[0]),y:Math.round(q[1]),px:+v.x.toFixed(3),pz:+v.z.toFixed(3),imBild:q[0]>0&&q[0]<innerWidth&&q[1]>sub.bottom&&q[1]<innerHeight}})});
const abstand=r=>Math.hypot(r[0].px-r[1].px,r[0].pz-r[1].pz);
(async()=>{
  console.log('Start-Intro');
  // 1) Normaler Start im Querformat
  {const t=await L.open({vp:{width:960,height:540},patch:PT});const p=t.p;
    const a=await p.evaluate(()=>{const I=__T.INTRO,g=__T.gS();return{on:I.on,bots:I.bots.length,inSzene:I.bots.every(r=>r.g.parent===g),s3d:document.querySelector('#splash').classList.contains('s3d'),
      body:document.body.classList.contains('intro3d'),bilder:I.frames,z:getComputedStyle(document.querySelector('#gl')).zIndex}});
    check(a.on&&a.bots===2&&a.inSzene&&a.s3d&&a.body&&a.bilder>0&&a.z==='59','Beim Start läuft das 3D-Intro: zwei Roboter in der Showroom-Szene, das 3D-Bild liegt über dem Spiel',a);
    // Ausgangswerte merken: Lampen mit Grundhelligkeit, Showroom-Effekte mit Sichtbarkeit, Roboter, Leucht-Teile, Hintergrund
    await p.evaluate(()=>{const I=__T.INTRO;window.__L=I.L.map(x=>[x[0],x[1]]);window.__V=I.vis.map(x=>[x[0],x[1]]);window.__B=I.bots.concat(I.mir).map(r=>r.g);window.__G=I.glow.map(x=>[x[0],x[1]]);window.__bg=I.bgC?I.bgC.getHex():null});
    await uhr(p);
    const zust=()=>p.evaluate(()=>{const I=__T.INTRO;return{licht:+Math.max(...I.L.map(x=>x[0].intensity)).toFixed(3),augen:I.bots.map(r=>+r.fm.color.r.toFixed(2)),leuchtAn:I.glow.filter(x=>x[0].visible).length,leuchtTeile:I.glow.length,hintergrund:__T.gS().background.getHex()}});
    await stelle(p,.05);const d0=await zust();
    check(d0.licht===0&&d0.augen.every(x=>x===0)&&d0.leuchtAn===0&&d0.leuchtTeile>0&&d0.hintergrund===0,'Anfang: alles dunkel – Lampen aus, Augen aus, auch die Leucht-Teile der Roboter (nichts schimmert vorher durch)',d0);
    await stelle(p,.5);const d1=await zust();
    check(d1.licht===0&&d1.augen[0]===1&&d1.augen[1]<1,'Dann gehen nacheinander die Augen an, das Licht ist noch aus',d1);
    await stelle(p,2.5);
    // Leucht-Teile, die ein Skin absichtlich blinken lässt (z. B. „Hochspannung“, userData.an), zählen hier nicht: Sie sind je nach Augenblick an oder aus
    const d2=await p.evaluate(()=>{const I=__T.INTRO;return{lampen:__L.every(([l,v])=>Math.abs(l.intensity-v)<1e-6),leucht:__G.every(([o,v])=>o.userData.an||o.visible===v),hintergrund:__bg==null||__T.gS().background.getHex()===__bg,augen:I.bots.map(r=>+r.fm.color.r.toFixed(2)),
      bereit:document.querySelector('#splash').classList.contains('ready'),knopf:(()=>{const r=document.querySelector('#spGo').getBoundingClientRect();return r.width>40&&r.top>=0&&r.bottom<=innerHeight})(),
      buchstaben:[...document.querySelectorAll('.sp-title span')].every(s=>+s.style.opacity===1),titel:(()=>{const r=document.querySelector('.sp-title').getBoundingClientRect();return r.left>=0&&r.right<=innerWidth&&r.top>=0})()}});
    check(d2.lampen&&d2.leucht&&d2.hintergrund&&d2.augen.every(x=>x===1),'Danach Licht an: jede Lampe wieder in ihrer Grundhelligkeit, Leucht-Teile sichtbar, Augen an',d2);
    check(d2.bereit&&d2.knopf&&d2.buchstaben&&d2.titel,'Schriftzug vollständig im Bild, Start-Knopf sichtbar',d2);
    const pos=await roboter(p);check(pos.every(x=>x.imBild)&&pos[0].x<pos[1].x,'Beide Roboter stehen ganz im Bild, unter dem Schriftzug',pos);
    // Der Einschlag-Ton: hörbar, ohne Übersteuern (offline gerendert)
    const ton=await p.evaluate(async()=>{const has=typeof __T.SND.introhit==='function'&&__T.SVOL.introhit>0&&__T.SREV.introhit!=null;if(!window.OfflineAudioContext)return{has,pk:null};
      const AU=__T.AU(),real=AU.ctx,sr=44100,off=new OfflineAudioContext(1,sr*2,sr);let err=null;__T.setAU(off);
      try{const g=off.createGain();g.gain.value=__T.SVOL.introhit;g.connect(off.destination);__T.setNow(.02);__T.SND.introhit(g)}catch(e){err=String(e)}__T.setAU(real);
      const b=await off.startRendering(),A=b.getChannelData(0);let pk=0,bad=0;for(let i=0;i<A.length;i++){const v=Math.abs(A[i]);if(v>pk)pk=v;if(!isFinite(A[i]))bad++}return{has,err,pk:+pk.toFixed(3),bad}});
    check(ton.has&&!ton.err&&!ton.bad&&ton.pk>.1&&ton.pk<1,'Einschlag-Ton vorhanden, kräftig und ohne Übersteuern',ton);
    // Antippen in Echtzeit: nach rund einer Sekunde ist das Menü da, und die Garage ist wieder wie vorher
    await echt(p);const t1=Date.now();await p.keyboard.press('Enter');const ok=await weg(p);const ms=Date.now()-t1;
    const z=await p.evaluate(()=>({an:__T.INTRO.on,roboterWeg:__B.every(g=>!g.parent),lampen:__L.every(([l,v])=>Math.abs(l.intensity-v)<1e-6),effekte:__V.every(([o,v])=>o.visible===v),
      hintergrund:__bg==null||__T.gS().background.getHex()===__bg,body:document.body.classList.contains('intro3d'),z:getComputedStyle(document.querySelector('#gl')).zIndex}));
    check(ok&&ms<2500&&!z.an&&z.roboterWeg&&z.lampen&&z.effekte&&z.hintergrund&&!z.body&&z.z==='auto','Enter: Intro endet nach rund einer Sekunde, Intro-Roboter entfernt, Lampen/Effekte/Hintergrund wie vorher, 3D-Bild wieder unter dem Spiel',{ms,...z});
    let ov=await t.ov();check(ov.includes('menu'),'Danach ist das Menü da',ov);
    if(ov.includes('tutAsk')){await p.evaluate(()=>document.querySelector('#tutNo').click());await p.waitForTimeout(1300)}
    await p.evaluate(()=>document.querySelector('#toGarage').click());await p.waitForTimeout(2500);
    const gar=await p.evaluate(()=>{const b=__T.gB();return{ov:[...document.querySelectorAll('.ov.on')].map(e=>e.id).join(),roboter:!!b&&b.g.visible&&b.g.parent===__T.gS()}});
    check(gar.roboter&&!t.errs.length,'Garage öffnet danach normal, mit dem eigenen Roboter',gar);
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 2) Sofort antippen, solange es noch dunkel ist: springt in die fertige Einstellung und geht dann ins Menü
  {const t=await L.open({vp:{width:960,height:540},patch:PT});const p=t.p;await uhr(p);await stelle(p,.3);
    // Tonausgabe anhalten, wie beim allerersten Antippen in manchen Browsern: Der Einschlag-Ton muss trotzdem kommen
    // Das Spiel weckt eine angehaltene Tonausgabe von selbst wieder (audWake, z. B. für die Musik, höchstens einmal pro Sekunde) – das hier für 10 s
    // aussetzen, sonst läuft sie je nach Tempo schon vor dem Antippen wieder, und es gibt nichts vorzuspulen.
    const st=await p.evaluate(async()=>{window.__snd=[];const f=__T.SND.introhit;__T.SND.introhit=function(){window.__snd.push({t:performance.now(),vor:__T.AU().ctx.currentTime+.005-__T.getNow()});return f.apply(this,arguments)};let c=__T.AU().ctx;if(!c){__T.unlock();c=__T.AU().ctx}if(!c)return'keine';await c.suspend();__T.aw().t=performance.now()+1e4;return c.state});
    // Erst antippen, wenn die Schriften geladen sind: Davor wartet das Intro mit dem Ausgang bis zum nächsten Bild – bis dahin läuft die Tonausgabe
    // meist schon (das Antippen selbst startet sie), und der Ton kommt ohne Vorspulen im Takt. Geprüft werden soll aber der Fall, dass sie beim Ausgang noch steht.
    await p.evaluate(()=>document.fonts?document.fonts.ready.then(()=>0):0);
    const r0=await roboter(p);const tk=await p.evaluate(()=>performance.now());await p.keyboard.press('Enter');await bild(p);await p.waitForTimeout(300);
    const s0=await p.evaluate(()=>{const I=__T.INTRO;return{go:+(I.go-__T.ITL.cam1).toFixed(2),klasse:document.querySelector('#splash').className}});
    check(s0.go>=0&&s0.go<.1&&/going/.test(s0.klasse),'Frühes Antippen: springt direkt zur weiten Einstellung, der Ausgang startet',s0);
    const ton=await p.evaluate(tk=>({mal:__snd.length,nachMs:__snd.length?Math.round(__snd[0].t-tk):null,vorgespult:__snd.length?+__snd[0].vor.toFixed(3):null,jetzt:__T.AU().ctx.state}),tk);
    await p.evaluate(()=>{__T.aw().t=0});
    check(st==='suspended'&&ton.mal===1&&ton.vorgespult>0&&ton.vorgespult<.3&&ton.jetzt==='running','Lief die Tonausgabe beim Antippen noch nicht, kommt der Einschlag-Ton trotzdem – einmal, um die Wartezeit vorgespult (Einschlag bleibt im Takt)',{vorher:st,...ton});
    await stelleG(p,.25);const r1=await roboter(p);
    check(abstand(r1)<abstand(r0)-.2,'Die Roboter stürmen aufeinander zu',{vorher:+abstand(r0).toFixed(2),nachher:+abstand(r1).toFixed(2)});
    await stelleG(p,.42);const bl=await p.evaluate(()=>+getComputedStyle(document.querySelector('.sp-flash')).opacity);
    check(bl>.5&&bl<=.9,'Beim Zusammenprall blitzt es (nicht reinweiß)',bl);
    await stelleG(p,.6);const an=await p.evaluate(()=>__T.INTRO.on);
    await stelleG(p,1.05);const fertig=await p.evaluate(()=>!document.querySelector('#splash'));const ov=await t.ov();
    check(!an&&fertig&&ov.includes('menu'),'Danach endet das Intro und das Menü ist da',{introAn:an,fertig,ov});
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 3) „Bewegung reduzieren“ im System: keine Kamerafahrt, kein Losstürmen, kein Wackeln – nur Überblenden
  {const t=await L.open({vp:{width:960,height:540},patch:PT,ctx:{reducedMotion:'reduce'}});const p=t.p;await uhr(p);await stelle(p,2.5);
    const a=await p.evaluate(()=>({rm:__T.INTRO.rm,fov:+__T.INTRO.cam.fov.toFixed(2),buchstaben:[...document.querySelectorAll('.sp-title span')].map(s=>s.style.transform||'').filter(Boolean).length}));
    const r0=await roboter(p);await p.keyboard.press('Enter');await stelleG(p,.3);const r1=await roboter(p);
    const b=await p.evaluate(()=>({fov:+__T.INTRO.cam.fov.toFixed(2),wackeln:document.querySelector('.sp-center').style.transform||''}));
    await stelleG(p,.42);const bl=await p.evaluate(()=>+getComputedStyle(document.querySelector('.sp-flash')).opacity);
    check(a.rm&&a.buchstaben===0&&Math.abs(abstand(r1)-abstand(r0))<1e-3&&a.fov===b.fov&&!b.wackeln&&bl<=.5,'Bewegung reduziert: Schrift blendet nur ein, Roboter und Kamera bleiben stehen, nur sanftes Aufhellen',{...a,fovNachher:b.fov,wackeln:b.wackeln,blitz:bl});
    await stelleG(p,1.05);check(await p.evaluate(()=>!document.querySelector('#splash'))&&(await t.ov()).includes('menu'),'… und das Menü kommt trotzdem');
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 4) Handy hochkant: alles passt ins schmale Bild; Antippen per Finger
  {const t=await L.open({vp:{width:390,height:844},patch:PT,ctx:{hasTouch:true,isMobile:true}});const p=t.p;await uhr(p);await stelle(p,.6);
    const nah=await p.evaluate(()=>{const I=__T.INTRO,f=I.bots[0].face,v=new (I.cam.position.constructor)();f.getWorldPosition(v);const q=__T.introProj(v.x,v.y,v.z);return{x:Math.round(q[0]),y:Math.round(q[1])}});
    check(nah.x>390*.3&&nah.x<390*.7,'Hochkant: In der Nahaufnahme ist das Gesicht mittig im Bild',nah);
    await stelle(p,2.5);const pos=await roboter(p);
    const lay=await p.evaluate(()=>{const tt=document.querySelector('.sp-title').getBoundingClientRect(),k=document.querySelector('#spGo').getBoundingClientRect();return{asp:+__T.INTRO.cam.aspect.toFixed(2),titel:tt.left>=0&&tt.right<=innerWidth,knopf:k.top>=0&&k.bottom<=innerHeight&&k.width>40}});
    check(pos.every(x=>x.imBild)&&lay.asp<1&&lay.titel&&lay.knopf,'Hochkant: Roboter, Schriftzug und Start-Knopf ganz im Bild',{pos,...lay});
    await echt(p);await p.touchscreen.tap(195,700);const ok=await weg(p);
    check(ok&&(await t.ov()).includes('menu'),'Antippen mit dem Finger führt ins Menü');
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 5) Englisch
  {const t=await L.open({vp:{width:960,height:540},ls:{'blechduell-opt':JSON.stringify({mode:'solo',lang:'en'})}});const p=t.p;
    const en=await p.evaluate(()=>({knopf:document.querySelector('#spGo').textContent,tipp:document.querySelector('#spTip').textContent}));
    check(en.knopf==='Tap to start'&&/^Tip:/.test(en.tipp),'Englisch: Start-Knopf und Tipp sind übersetzt',en);
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 6) Ohne 3D (alte Grafikkarte, 3D nicht verfügbar): der bisherige Startbildschirm als Ersatz
  {const t=await L.open({vp:{width:960,height:540},patch:s=>PT(s).replace('function introStart(rm){','function introStart(rm){return false;')});const p=t.p;
    const a=await p.evaluate(()=>({s3d:document.querySelector('#splash').classList.contains('s3d'),an:__T.INTRO.on,bot:getComputedStyle(document.querySelector('.sp-bot')).display!=='none',z:getComputedStyle(document.querySelector('#gl')).zIndex}));
    await p.keyboard.press('Enter');const ok=await weg(p);
    check(!a.s3d&&!a.an&&a.bot&&a.z==='auto'&&ok&&(await t.ov()).includes('menu'),'Ohne 3D: gezeichneter Startbildschirm, Antippen führt ins Menü',a);
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  L.done();
})().catch(e=>{console.error(e);process.exit(1)});
