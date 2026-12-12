// Tests für das Start-Intro: Film aus Blender (seit 0.41) und als Rückfall die 3D-Szene mit zwei Robotern, Schriftzug, Übergang ins Menü:  node tests/intro.js
const L=require('./lib.js');const{check}=L;const fs=require('fs'),path=require('path');
// Der Film steckt als Datenblock im Spiel. Der Testbrowser (Chromium ohne H.264) spielt ihn nicht ab, ein Chrome mit H.264 dagegen schon – deshalb nehmen die
// 3D-Prüfungen den Block heraus (ohneVideo), und die Film-Prüfungen setzen einen kleinen WebM-Film mit gleichem Zeitplan ein (mitVideo).
const BLOCK=/<script type="text\/plain" id="introVid"[^>]*>[^<]*<\/script>\n/;
const ohneVideo=s=>s.replace(BLOCK,'');
const WEBM=fs.readFileSync(path.join(__dirname,'intro-test.webm')).toString('base64');
const mitVideo=(typ,daten)=>s=>{const b='<script type="text/plain" id="introVid" data-type="'+typ+'">'+daten+'</script>\n';return s.includes('id="introVid"')?s.replace(BLOCK,b):s.replace('<script>/* three.js',b+'<script>/* three.js')};
const PT=s=>ohneVideo(s).replace('window.__T={','window.__T={INTRO,ITL,introProj,unlock,getNow:()=>NOW,gS:()=>gScene,gB:()=>gBot,SND,SVOL,SREV,AU:()=>AU,setAU:c=>{AU.ctx=c},setNow:v=>{NOW=v},aw:()=>audWake,');
// Die Uhr des Intros von außen stellen (Sekunden seit Intro-Beginn), damit jeder Zeitpunkt unabhängig vom Tempo des Test-Browsers geprüft werden kann
const uhr=p=>p.evaluate(()=>{const I=__T.INTRO;window.__CLK=I.now();I.now=()=>window.__CLK});
const echt=p=>p.evaluate(()=>{__T.INTRO.now=()=>performance.now()/1000});
const bild=p=>p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));
const stelle=async(p,t)=>{await p.evaluate(t=>{window.__CLK=__T.INTRO.t0+t},t);await bild(p)};
const stelleG=async(p,g)=>{await p.evaluate(g=>{const I=__T.INTRO;window.__CLK=I.t0+I.go+g},g);await bild(p)}; // g: Sekunden nach dem Antippen
// seit 0.43: Die Kinobalken fahren nach dem Schriftzug ganz aus dem Bild (bis 0.42 blieben oben 12 px schwarz stehen: Die allgemeine Textregel .t gab dem oberen Balken einen Abstand)
const balkenWeg=p=>p.waitForFunction(()=>{const sp=document.querySelector('#splash');if(!sp||!/lbx/.test(sp.className))return false;return[...document.querySelectorAll('.sp-lb')].every(e=>{const r=e.getBoundingClientRect();return r.bottom<=.5||r.top>=innerHeight-.5})},null,{timeout:8000,polling:100}).then(()=>true,()=>false);
const balkenInfo=p=>p.evaluate(()=>[...document.querySelectorAll('.sp-lb')].map(e=>{const r=e.getBoundingClientRect();return{top:Math.round(r.top*10)/10,bottom:Math.round(r.bottom*10)/10,mt:getComputedStyle(e).marginTop}}));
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
    check(await balkenWeg(p),'Hochkant: Die Kinobalken sind nach dem Schriftzug ganz aus dem Bild (kein schwarzer Streifen oben)',await balkenInfo(p));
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

  // 7) Film-Weg (WebM-Ersatzfilm mit dem Zeitplan des echten Intros, Querformat): läuft bis zum Standbild, wartet aufs Tippen, dann Ausgang ins Menü
  const film=p=>p.evaluate(()=>{const v=document.querySelector('.sp-vid'),sp=document.querySelector('#splash');return v?{t:+v.currentTime.toFixed(2),pause:v.paused,ende:v.ended,muted:v.muted,klasse:sp?sp.className:'',sp:!!sp}:{kein:true,klasse:sp?sp.className:'',sp:!!sp}});
  const warte=(p,f,arg,ms)=>p.waitForFunction(f,arg,{timeout:ms||25000,polling:100}).then(()=>true,()=>false);
  {const t=await L.open({vp:{width:960,height:540},patch:s=>mitVideo('video/webm',WEBM)(PT(s))});const p=t.p;
    const a=await p.evaluate(()=>{const sp=document.querySelector('#splash'),v=document.querySelector('.sp-vid');return{vid:sp.classList.contains('vid'),film:!!v,erstes:sp.firstChild===v,on:__T.INTRO.on,body:document.body.classList.contains('intro3d'),still:v&&v.muted,block:(document.getElementById('introVid')||{}).textContent.length}});
    check(a.vid&&a.film&&a.erstes&&!a.on&&!a.body&&a.still&&a.block===0,'Film-Weg: Film liegt im Startbildschirm (stumm), kein 3D-Intro, der Datenblock ist nach dem Lesen geleert',a);
    check(await warte(p,()=>document.querySelector('#splash').classList.contains('run')),'Der Film startet von selbst (stumm, ohne Tippen)',await film(p));
    // Titel: Buchstaben blenden erst nach dem Kampf ein, am Standbild sind alle da und der Start-Knopf steht
    const vor=await p.evaluate(()=>{const v=document.querySelector('.sp-vid');return{t:v.currentTime,op:[...document.querySelectorAll('.sp-title span')].map(s=>+s.style.opacity||0).reduce((a,b)=>a+b,0),bereit:document.querySelector('#splash').classList.contains('ready')}});
    check(vor.t<4.7?vor.op===0&&!vor.bereit:true,'Vor dem Schriftzug (Film unter 4,7 s) sind Buchstaben und Knopf noch weg',vor);
    check(await warte(p,()=>{const v=document.querySelector('.sp-vid');return v&&v.paused&&Math.abs(v.currentTime-137/24)<.12&&document.querySelector('#splash').classList.contains('ready')}),'Der Film hält am Standbild (5,7 s) und wartet aufs Tippen; „Tippen zum Starten“ ist da',await film(p));
    const st=await p.evaluate(()=>{const k=document.querySelector('#spGo').getBoundingClientRect(),tt=document.querySelector('.sp-title').getBoundingClientRect();return{buchstaben:[...document.querySelectorAll('.sp-title span')].every(s=>+s.style.opacity===1),knopf:k.width>40&&k.top>=0&&k.bottom<=innerHeight,titel:tt.left>=0&&tt.right<=innerWidth&&tt.top>=0,sichtbar:document.querySelector('.sp-vid').videoWidth>0}});
    check(st.buchstaben&&st.knopf&&st.titel&&st.sichtbar,'Standbild: Schriftzug vollständig im Bild, Start-Knopf sichtbar, Film hat ein Bild',st);
    await p.waitForTimeout(700);const still=await film(p);check(still.pause&&Math.abs(still.t-137/24)<.12,'Das Standbild bleibt stehen (der Film läuft nicht weiter)',still);
    check(await balkenWeg(p),'Film: Am Standbild sind die Kinobalken ganz aus dem Bild (kein schwarzer Streifen oben)',await balkenInfo(p));
    const t1=Date.now();await p.keyboard.press('Enter');
    check(await warte(p,()=>/going/.test(document.querySelector('#splash')?.className||'')),'Tippen: der Ausgang beginnt',await film(p));
    const fertig=await warte(p,()=>!document.querySelector('#splash'),null,8000),ms=Date.now()-t1;
    const z=await p.evaluate(()=>({gl:getComputedStyle(document.querySelector('#gl')).zIndex,body:document.body.classList.contains('intro3d'),video:!!document.querySelector('.sp-vid')}));
    check(fertig&&ms<4500&&(await t.ov()).includes('menu')&&z.gl==='auto'&&!z.video,'Danach ist der Startbildschirm weg und das Menü da',{ms,...z});
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 8) Film: sofort antippen, solange er noch läuft – springt ans Standbild, der Schriftzug steht, dann Ausgang
  {const t=await L.open({vp:{width:960,height:540},patch:s=>mitVideo('video/webm',WEBM)(PT(s))});const p=t.p;
    await warte(p,()=>{const v=document.querySelector('.sp-vid');return v&&!v.paused&&v.currentTime>.3});await p.evaluate(()=>document.fonts?document.fonts.ready.then(()=>0):0);
    const f0=await film(p);await p.keyboard.press('Enter');await p.waitForTimeout(250);const f1=await film(p);
    const l=await p.evaluate(()=>({buchstaben:[...document.querySelectorAll('.sp-title span')].every(s=>+s.style.opacity===1),bereit:document.querySelector('#splash')?.classList.contains('going')}));
    check(f0.t<4&&f1.t>=5.6&&l.buchstaben&&l.bereit,'Frühes Antippen: springt zum Schluss des Hauptteils, Schriftzug steht sofort, Ausgang läuft',{vorher:f0.t,nachher:f1.t,...l});
    const fertig=await warte(p,()=>!document.querySelector('#splash'),null,8000);
    check(fertig&&(await t.ov()).includes('menu'),'Danach ist das Menü da',await t.ov());
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 9) Film kaputt (Daten sind kein Film): nach kurzer Zeit läuft das 3D-Intro wie bisher, Antippen führt ins Menü
  {const t=await L.open({vp:{width:960,height:540},patch:s=>mitVideo('video/webm','AAAA'.repeat(60))(PT(s))});const p=t.p;
    const ok=await warte(p,()=>{const sp=document.querySelector('#splash');return sp&&!sp.classList.contains('vid')&&!document.querySelector('.sp-vid')&&__T.INTRO.on},null,15000);
    const a=await p.evaluate(()=>{const sp=document.querySelector('#splash');return{s3d:sp.classList.contains('s3d'),body:document.body.classList.contains('intro3d'),bots:__T.INTRO.bots.length}});
    check(ok&&a.s3d&&a.body&&a.bots===2,'Defekter Film: Rückfall auf das 3D-Intro (zwei Roboter in der Szene)',a);
    await p.keyboard.press('Enter');const w=await weg(p);check(w&&(await t.ov()).includes('menu'),'… und Antippen führt ins Menü',await t.ov());
    check(!t.errs.filter(e=>!/media|video|decode|Failed to load/i.test(String(e))).length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 10) Browser, der den Film-Typ nicht abspielen kann (z. B. kein H.264): gleich das 3D-Intro, ohne Wartezeit
  {const t=await L.open({vp:{width:960,height:540},patch:s=>mitVideo('video/x-nicht-abspielbar',WEBM)(PT(s))});const p=t.p;
    const a=await p.evaluate(()=>{const sp=document.querySelector('#splash');return{vid:sp.classList.contains('vid'),film:!!document.querySelector('.sp-vid'),on:__T.INTRO.on,s3d:sp.classList.contains('s3d')}});
    check(!a.vid&&!a.film&&a.on&&a.s3d,'Kann der Browser den Film nicht abspielen, läuft sofort das 3D-Intro',a);
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 11) Handy hochkant bleibt beim 3D-Intro (der Film ist für Querformat gerechnet)
  {const t=await L.open({vp:{width:390,height:844},patch:s=>mitVideo('video/webm',WEBM)(PT(s)),ctx:{hasTouch:true,isMobile:true}});const p=t.p;
    const a=await p.evaluate(()=>({vid:document.querySelector('#splash').classList.contains('vid'),film:!!document.querySelector('.sp-vid'),on:__T.INTRO.on}));
    check(!a.vid&&!a.film&&a.on,'Hochkant: kein Film, das 3D-Intro läuft',a);
    check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}
  // 12) Der eingebettete echte Film (MP4) in Blechduell.html: echte H.264-Datei, stumm, startet beim Laden, steht vor dem Spiel-Skript, passt in die Datei
  {const h=fs.readFileSync(path.join(__dirname,'..','Blechduell.html'),'utf8'),m=h.match(BLOCK);
    check(!!m&&h.indexOf(m[0])<h.indexOf('<script>/* three.js'),'Datenblock #introVid steht in der Spiel-Datei, vor allen Skripten',{da:!!m});
    if(m){const typ=(m[0].match(/data-type="([^"]+)"/)||[])[1],b=Buffer.from(m[0].replace(/^[^>]*>|<\/script>\n$/g,''),'base64'),kopf=b.slice(0,4096).toString('latin1');
      const moov=b.indexOf('moov'),mdat=b.indexOf('mdat');
      check(typ==='video/mp4'&&b.slice(4,8).toString()==='ftyp'&&kopf.includes('avc1')&&!b.includes('mp4a')&&moov>0&&moov<mdat,'Der Film ist eine stumme H.264-MP4 mit Anfang vorn (spielt schon beim Laden)',{typ,kb:Math.round(b.length/1024),moov,mdat});
      check(b.length>150e3&&b.length<1.5e6,'Der Film ist weder leer noch zu groß für die Spiel-Datei',{kb:Math.round(b.length/1024)})}}
  // 13) Der echte eingebettete Film (MP4, 1280×720) im Browser – nur wo der Browser H.264 kann (der Testbrowser kann es meist, manche Linux-Builds nicht)
  {const t=await L.open({vp:{width:960,height:540},film:true});const p=t.p;
    const h264=await p.evaluate(()=>!!document.createElement('video').canPlayType('video/mp4; codecs="avc1.64001F"'));
    if(!h264){check(true,'Echter Film: übersprungen – dieser Browser spielt kein H.264 (3D-Intro als Ersatz)');await t.close()}
    else{
      const a=await p.evaluate(()=>{const sp=document.querySelector('#splash'),v=document.querySelector('.sp-vid');return{vid:sp.classList.contains('vid'),film:!!v}});
      check(a.vid&&a.film,'Echter Film: der Startbildschirm nimmt den eingebetteten MP4-Film (kein 3D-Intro)',a);
      check(await warte(p,()=>{const v=document.querySelector('.sp-vid');return v&&v.paused&&Math.abs(v.currentTime-137/24)<.12&&document.querySelector('#splash').classList.contains('ready')},null,30000),'Der Film läuft bis zum Standbild (5,7 s) und wartet aufs Tippen',await film(p));
      const m=await p.evaluate(()=>{const v=document.querySelector('.sp-vid');return{w:v.videoWidth,h:v.videoHeight,dauer:+v.duration.toFixed(2),fehler:v.error?v.error.code:0}});
      check(m.w===1280&&m.h===720&&Math.abs(m.dauer-6.54)<.1&&!m.fehler,'Der Film ist 1280×720 und 6,5 s lang, ohne Wiedergabefehler',m);
      // Standbild ist nicht schwarz: ein Bild des Films in eine Zeichenfläche kopieren und die Helligkeit messen
      const hell=await p.evaluate(()=>{const v=document.querySelector('.sp-vid'),c=document.createElement('canvas');c.width=64;c.height=36;const k=c.getContext('2d');k.drawImage(v,0,0,64,36);const d=k.getImageData(0,0,64,36).data;let s=0,mx=0;for(let i=0;i<d.length;i+=4){const l=(d[i]+d[i+1]+d[i+2])/3;s+=l;if(l>mx)mx=l}return{mittel:+(s/(d.length/4)).toFixed(1),hellste:mx}});
      check(hell.mittel>8&&hell.mittel<225&&hell.hellste>150,'Das Standbild zeigt die Halle mit den Robotern (nicht schwarz, nicht weiß; seit 0.45.2 heller Tag statt dunkler Halle)',hell);
      await p.keyboard.press('Enter');const fertig=await warte(p,()=>!document.querySelector('#splash'),null,10000);
      check(fertig&&(await t.ov()).includes('menu'),'Tippen: der Film läuft aus, danach ist das Menü da',await t.ov());
      check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}}
  // 14) Wie auf dem iPhone (Safari): Ein Video wird dort erst über die Metadaten hinaus geladen, wenn play() gerufen wurde – readyState bleibt bei 1, bis das Spiel selbst abspielt.
  //     Früher wartete das Spiel auf readyState 3, rief nie play() und fiel nach 4 s aufs 3D-Intro zurück (gemeldet von Kaliber96 am iPhone, 0.41.0). Hier wird dieses Verhalten nachgestellt.
  {const t=await L.open({vp:{width:960,height:540},film:true,init:()=>{
      const d=Object.getOwnPropertyDescriptor(HTMLMediaElement.prototype,'readyState'),pl=HTMLMediaElement.prototype.play;window.__plays=0;
      Object.defineProperty(HTMLMediaElement.prototype,'readyState',{get(){const r=d.get.call(this);return this.__pl?r:Math.min(r,1)}});
      HTMLMediaElement.prototype.play=function(){this.__pl=1;window.__plays++;return pl.apply(this,arguments)}}});const p=t.p;
    const h264=await p.evaluate(()=>!!document.createElement('video').canPlayType('video/mp4; codecs="avc1.64001F"'));
    if(!h264){check(true,'Wie auf dem iPhone: übersprungen – dieser Browser spielt kein H.264');await t.close()}
    else{
      check(await warte(p,()=>{const v=document.querySelector('.sp-vid');return v&&v.paused&&Math.abs(v.currentTime-137/24)<.12&&document.querySelector('#splash').classList.contains('ready')},null,40000),'Wie auf dem iPhone (Video lädt erst nach play()): Der Film startet von selbst und läuft bis zum Standbild',await p.evaluate(()=>({plays:window.__plays,cls:document.querySelector('#splash')&&document.querySelector('#splash').className,ct:document.querySelector('.sp-vid')&&document.querySelector('.sp-vid').currentTime})));
      const z=await p.evaluate(()=>({vid:document.querySelector('#splash').classList.contains('vid'),d3:document.body.classList.contains('intro3d'),plays:window.__plays}));
      check(z.vid&&!z.d3&&z.plays>=1,'Es bleibt beim Film (kein Rückfall aufs 3D-Intro), das Spiel hat selbst abgespielt',z);
      check(!t.errs.length,'Keine Skriptfehler',t.errs.slice(0,3));await t.close()}}
  L.done();
})().catch(e=>{console.error(e);process.exit(1)});
