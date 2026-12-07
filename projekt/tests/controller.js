// Controller-Steuerung (seit 0.21, Gamepad-API). Aufruf: node tests/controller.js
// Der Test baut einen unechten Xbox-Controller nach (navigator.getGamepads liefert ihn) und drückt dessen Tasten und Sticks.
// Geprüft: Menü (Rahmen, Steuerkreuz, A drückt), im Spiel alle Tasten (laufen, umsehen, schießen, zielen, springen, ducken,
// nachladen, Granate, Punktestand, Pause), Trennen pausiert, Maus oder Tastatur übernehmen wieder, Zielhilfe bremst nur,
// Einstellungen, am Handy verschwinden die Touch-Knöpfe, solange der Controller benutzt wird. Englische Texte.
// Seit 0.23: Im Raketenkrieg kauft X am Waffenständer (wenn Kaufen geht), sonst lädt X nach.
// Seit 0.25: Im Basis-Menü des Raketenkriegs führt das Steuerkreuz auch zu den neuen Raketen Inferno und Magnet, A kauft sie.
// Seit 0.26: Blech-Pass mit dem Controller (Rahmen auf der nächsten Stufe, Karte am Rand ganz sichtbar); nach B steht der Rahmen wieder auf dem Knopf, der das Fenster geöffnet hat.
const L=require('./lib'),{check,done}=L;
const K={A:0,B:1,X:2,Y:3,LB:4,RB:5,LT:6,RT:7,VIEW:8,START:9,L3:10,R3:11,UP:12,DOWN:13,LEFT:14,RIGHT:15};
const hook=s=>s.replace('window.__T={','window.__T={PAD,GPS,gpRead:()=>gpRead(),gpLook:(p,dt)=>gpLook(p,dt),gpSet:e=>gpSet(e),gpStatus:()=>gpStatus(),btns:()=>btns(),los:(a,b)=>los(a,b),wallAt:(x,y,r,h)=>wallAt(x,y,r,h),get paused(){return paused},get adsHold(){return adsHold},');
const opt=lang=>JSON.stringify({mode:'solo',gm:'dm',nick:'Test',gfx:'schnell',dmb:1,bots:1,diff:'leicht',lang});
const LS=lang=>({'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':opt(lang)});
// unechter Controller im Browser: __padOn() schließt ihn an, __padOff() trennt ihn
const PADJS=()=>{if(window.__padOn)return;
  const mk=()=>({id:'Xbox Wireless Controller (STANDARD GAMEPAD Vendor: 045e Product: 0b13)',index:0,connected:true,mapping:'standard',timestamp:0,
    buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0})),axes:[0,0,0,0]});
  window.__pad=null;Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[window.__pad,null,null,null]});
  window.__padOn=()=>{window.__pad=mk();const e=new Event('gamepadconnected');e.gamepad=window.__pad;dispatchEvent(e)};
  window.__padOff=()=>{const g=window.__pad;window.__pad=null;const e=new Event('gamepaddisconnected');e.gamepad=g;dispatchEvent(e)}};
// n Bilder abwarten (das Spiel liest den Controller einmal pro Bild – so geht kein Tastendruck verloren, auch wenn die Testmaschine langsam ist)
const frames=(p,n=3)=>p.evaluate(n=>new Promise(r=>{let k=0;const f=()=>{if(++k>=n)r();else requestAnimationFrame(f)};requestAnimationFrame(f)}),n);
const btn=(p,i,on)=>p.evaluate(([i,on])=>{const b=window.__pad.buttons[i];b.pressed=!!on;b.value=on?1:0},[i,on]);
const tap=async(p,i)=>{await btn(p,i,1);await frames(p,3);await btn(p,i,0);await frames(p,3)};
const ax=(p,i,v)=>p.evaluate(([i,v])=>{window.__pad.axes[i]=v},[i,v]);
const wait=async(p,fn,ms=8000)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const foc=p=>p.evaluate(()=>{const e=document.querySelector('.gpf');return e?(e.id||e.textContent.trim().slice(0,18)):null});
(async()=>{
  const t=await L.open({vp:{width:1280,height:720},patch:hook,ls:LS('de')});await L.toMenu(t);const{p}=t;
  await p.evaluate(PADJS);

  console.log('\n1 · Menü mit dem Controller');
  check(await p.evaluate(()=>!__T.PAD.act&&!document.querySelector('.gpf')&&!document.body.classList.contains('gpOn')),'Ohne Controller: kein Auswahlrahmen');
  await p.evaluate(()=>__padOn());await frames(p);
  check(await p.evaluate(()=>/Controller verbunden: Xbox Wireless Controller$/.test(document.querySelector('#toast').textContent)),'Meldung „Controller verbunden“ mit Namen',await p.evaluate(()=>document.querySelector('#toast').textContent));
  check(await p.evaluate(()=>document.querySelector('#gpSt').textContent)==='Verbunden: Xbox Wireless Controller','Einstellungen zeigen den verbundenen Controller');
  check(await p.evaluate(()=>!__T.PAD.act),'Nur angeschlossen (keine Taste gedrückt): Maus und Touch bleiben zuständig');
  await p.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="dm"]').click()});
  await tap(p,K.A);
  const f1=await p.evaluate(()=>({id:(document.querySelector('.gpf')||{}).id,n:document.querySelectorAll('.gpf').length,act:__T.PAD.act,body:document.body.classList.contains('gpOn'),demo:__T.G().mode==='demo'}));
  check(f1.act&&f1.body&&f1.id==='go'&&f1.n===1&&f1.demo,'Erster Druck auf A: Rahmen auf „Los geht’s“, es startet noch nichts',f1);
  const seen=[];for(const d of[K.UP,K.UP,K.UP,K.DOWN,K.DOWN,K.DOWN]){await tap(p,d);seen.push(await foc(p))}
  const sicht=await p.evaluate(()=>{const e=document.querySelector('.gpf');if(!e)return false;const r=e.getBoundingClientRect();return r.width>5&&r.height>5&&!!e.closest('#menu')});
  check(new Set(seen.filter(Boolean)).size>=3&&sicht,'Steuerkreuz wandert durch das Menü (Rahmen bleibt sichtbar und im Menü)',seen.join(' → '));
  check(await p.evaluate(()=>document.querySelectorAll('.gpf').length)===1,'Immer nur ein Rahmen');
  await p.evaluate(()=>{document.querySelector('[data-k="gm"] [data-v="dm"]').click();__T.gpSet(document.querySelector('#go'))});
  await tap(p,K.A);
  const los=!!await wait(p,()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play',20000);
  check(los,'A auf „Los geht’s“ startet das Match');

  console.log('\n2 · Im Spiel');
  await p.evaluate(()=>{__T.G().admFreeze=true});   // Bots stehen still
  check(await p.evaluate(()=>__T.PAD.act&&!document.querySelector('.gpf')),'Im Spiel: Controller aktiv, kein Rahmen');
  const mv=async(i,v,ms)=>{const a=await p.evaluate(()=>[__T.me().x,__T.me().y]);await ax(p,i,v);await p.waitForTimeout(ms);await ax(p,i,0);await frames(p);const b=await p.evaluate(()=>[__T.me().x,__T.me().y]);return Math.hypot(b[0]-a[0],b[1]-a[1])};
  let weg=await mv(1,-1,700);if(weg<30)weg=Math.max(weg,await mv(1,1,700));if(weg<30)weg=Math.max(weg,await mv(0,1,700));
  check(weg>=30,'Linker Stick: Roboter läuft',Math.round(weg)+' cm');
  await p.waitForTimeout(500);const kl=await mv(1,-.1,500);
  check(kl<3,'Totzone: ganz leichtes Antippen des Sticks bewegt nichts',+kl.toFixed(1));
  await p.evaluate(()=>{__T.me().pt=0});
  const a0=await p.evaluate(()=>__T.me().aim);await ax(p,2,1);await p.waitForTimeout(500);await ax(p,2,0);await frames(p);
  const da=await p.evaluate(a0=>{const d=__T.me().aim-a0;return Math.atan2(Math.sin(d),Math.cos(d))},a0);
  check(da>.4,'Rechter Stick nach rechts: Blick dreht nach rechts',+da.toFixed(2)+' rad');
  await ax(p,3,-1);await p.waitForTimeout(300);await ax(p,3,0);await frames(p);
  const pt=await p.evaluate(()=>__T.me().pt);
  check(pt>.15,'Rechter Stick nach vorn: Blick nach oben',+pt.toFixed(2));
  await p.evaluate(()=>{__T.me().pt=0});

  // Zielhilfe: bremst das Umsehen, wenn ein Gegner im Visier ist – zieht aber nie selbst zum Gegner
  const as=await p.evaluate(()=>{const T=__T,me=T.me(),G=T.G(),b=G.players.find(q=>q.bot&&q.alive);if(!b)return null;let ok=false;
    for(let k=0;k<16&&!ok;k++){const a=k*Math.PI/8;b.x=me.x+Math.cos(a)*220;b.y=me.y+Math.sin(a)*220;b.vx=b.vy=0;me.aim=a;ok=T.los(me,b)&&!T.wallAt(b.x,b.y,b.st.radius,40)}
    if(!ok)return null;const o={gs:T.opt.gsens,ga:T.opt.gassist},r={};
    window.__pad.axes[2]=.6;T.gpRead();
    T.opt.gassist=1;T.opt.gsens=1;r.mit=T.gpLook(me,.05)[0];T.opt.gassist=0;r.ohne=T.gpLook(me,.05)[0];T.opt.gsens=2;r.doppelt=T.gpLook(me,.05)[0];
    T.opt.gsens=1;T.opt.gassist=1;me.aim+=Math.PI/2;r.daneben=T.gpLook(me,.05)[0];me.aim-=Math.PI/2;
    window.__pad.axes[2]=0;T.gpRead();r.ruhig=T.gpLook(me,.05);T.opt.gsens=o.gs;T.opt.gassist=o.ga;return r});
  check(!!as&&Math.abs(as.mit/as.ohne-.6)<.01&&as.mit>0,'Zielhilfe: Gegner im Visier → Umsehen langsamer (60 %), gleiche Richtung',as);
  check(!!as&&Math.abs(as.daneben/as.ohne-1)<.01,'Zielhilfe: ohne Gegner im Visier keine Bremse',as&&as.daneben);
  check(!!as&&as.ruhig[0]===0&&as.ruhig[1]===0,'Zielhilfe zieht nie von selbst: Stick in Ruhe → Blick bleibt',as&&as.ruhig);
  check(!!as&&Math.abs(as.doppelt/as.ohne-2)<.01,'Einstellung „Controller: Umsehen“ 200 % → doppelt so schnell',as&&as.doppelt);

  const am0=await p.evaluate(()=>{const m=__T.me();m.ammo=Math.max(m.ammo,6);return m.ammo});
  await btn(p,K.RT,1);await p.waitForTimeout(450);await btn(p,K.RT,0);await frames(p);
  const am1=await p.evaluate(()=>__T.me().ammo);
  check(am1<am0,'RT: schießt',{vorher:am0,nachher:am1});
  await tap(p,K.X);
  check(await p.evaluate(()=>__T.me().rl>0),'X: lädt nach');
  await p.evaluate(()=>{window.__zmax=0;window.__zi=setInterval(()=>{window.__zmax=Math.max(window.__zmax,__T.me().z||0)},10)});
  await tap(p,K.A);await p.waitForTimeout(400);
  const zm=await p.evaluate(()=>{clearInterval(window.__zi);return window.__zmax});
  check(zm>10,'A: springt',Math.round(zm)+' cm hoch');
  await p.waitForTimeout(500);
  await btn(p,K.B,1);await frames(p,4);const cr1=await p.evaluate(()=>__T.me().cr);await btn(p,K.B,0);await frames(p,4);const cr0=await p.evaluate(()=>__T.me().cr);
  check(cr1===true&&!cr0,'B gehalten: duckt sich, losgelassen: steht wieder',{gehalten:cr1,los:cr0});
  const gn0=await p.evaluate(()=>__T.me().gn);await tap(p,K.LB);
  check(await p.evaluate(()=>__T.G().grens.some(g=>g.th&&g.o===__T.me()))&&await p.evaluate(()=>__T.me().gn)===gn0-1,'LB: wirft eine Granate',gn0);
  await btn(p,K.LT,1);await frames(p,4);const ads1=await p.evaluate(()=>__T.adsHold);await btn(p,K.LT,0);await frames(p,4);const ads0=await p.evaluate(()=>__T.adsHold);
  check(ads1===true&&ads0===false,'LT gehalten: zielt, losgelassen: zielt nicht mehr',{gehalten:ads1,los:ads0});
  await btn(p,K.VIEW,1);await frames(p,4);const sb1=await p.evaluate(()=>document.querySelector('#sb').classList.contains('on'));await btn(p,K.VIEW,0);await frames(p,4);
  const sb0=await p.evaluate(()=>document.querySelector('#sb').classList.contains('on'));
  check(sb1&&!sb0,'View gehalten: Punktestand, losgelassen: weg',{gehalten:sb1,los:sb0});
  await p.waitForTimeout(1900);   // Granate ist hochgegangen

  console.log('\n3 · Pause und Fenster');
  await tap(p,K.START);
  const pz=await p.evaluate(()=>({on:document.querySelector('#pause').classList.contains('on'),paused:__T.paused,f:(document.querySelector('.gpf')||{}).id}));
  check(pz.on&&pz.paused&&pz.f==='resume','Start: Pause auf, Rahmen auf „Weiter“',pz);
  await p.waitForTimeout(400);await tap(p,K.B);
  check(await p.evaluate(()=>!document.querySelector('#pause').classList.contains('on')&&!__T.paused),'B: zurück ins Spiel');
  await p.waitForTimeout(400);await tap(p,K.START);await p.waitForTimeout(400);await tap(p,K.START);
  check(await p.evaluate(()=>!document.querySelector('#pause').classList.contains('on')&&!__T.paused),'Start, nochmal Start: zurück ins Spiel');
  // Die Pause-Knöpfe stehen je nach Breite neben- oder untereinander: erst rechts/links versuchen, sonst runter/hoch
  await p.waitForTimeout(400);await tap(p,K.START);await p.waitForTimeout(300);let f2=null,f3=null;
  for(const[a,b]of[[K.RIGHT,K.LEFT],[K.DOWN,K.UP]]){await tap(p,a);f2=await foc(p);if(f2&&f2!=='resume'){await tap(p,b);f3=await foc(p);break}}
  check(f2&&f2!=='resume'&&f3==='resume','In der Pause wählt das Steuerkreuz die Knöpfe',[f2,f3]);
  await tap(p,K.A);
  check(await p.evaluate(()=>!document.querySelector('#pause').classList.contains('on')&&!__T.paused&&__T.G().mode!=='demo'),'A auf „Weiter“: zurück ins Spiel');
  await p.waitForTimeout(400);
  await p.evaluate(()=>__padOff());await frames(p);
  check(await p.evaluate(()=>document.querySelector('#pause').classList.contains('on')&&__T.paused),'Controller getrennt mitten im Spiel: Pause');
  check(await p.evaluate(()=>/Controller getrennt/.test(document.querySelector('#toast').textContent)&&/^Kein Controller verbunden/.test(document.querySelector('#gpSt').textContent)),'Meldung „Controller getrennt“, Einstellungen zeigen „Kein Controller verbunden“');
  await p.evaluate(()=>__padOn());await frames(p,4);
  check(await foc(p)==='resume','Wieder angeschlossen: Rahmen auf „Weiter“');
  await tap(p,K.A);
  check(await p.evaluate(()=>!document.querySelector('#pause').classList.contains('on')&&!__T.paused),'A: weiter geht’s');

  console.log('\n4 · Maus und Tastatur übernehmen wieder');
  await p.mouse.move(300,300);await p.mouse.move(420,360,{steps:4});await frames(p);
  check(await p.evaluate(()=>!__T.PAD.act&&!document.body.classList.contains('gpOn')),'Maus bewegt: Controller-Anzeige aus, Mauszeiger zurück');
  await ax(p,2,.5);await frames(p);await ax(p,2,0);await frames(p);
  check(await p.evaluate(()=>__T.PAD.act&&document.body.classList.contains('gpOn')),'Stick bewegt: wieder Controller');
  await p.keyboard.press('KeyR');await frames(p);
  check(await p.evaluate(()=>!__T.PAD.act),'Taste gedrückt: wieder Tastatur');
  // Controller ohne Standard-Belegung, dessen Stick in Ruhe schief meldet: steuert nichts (sonst drehte sich der Blick dauernd)
  await p.evaluate(()=>{__padOff();window.__pad={id:'Generic USB Joystick (Vendor: 0079 Product: 0006)',index:0,connected:true,mapping:'',timestamp:0,
    buttons:Array.from({length:12},()=>({pressed:false,touched:false,value:0})),axes:[0,0,-1,-1,0]};const e=new Event('gamepadconnected');e.gamepad=window.__pad;dispatchEvent(e)});
  const ns0=await p.evaluate(()=>__T.me().aim);await p.waitForTimeout(600);
  const ns=await p.evaluate(a0=>({dreh:+Math.abs(__T.me().aim-a0).toFixed(3),act:__T.PAD.act,st:document.querySelector('#gpSt').textContent,toast:document.querySelector('#toast').textContent}),ns0);
  check(ns.dreh===0&&!ns.act&&/^Controller erkannt, aber nicht unterstützt/.test(ns.st)&&/Controller nicht unterstützt/.test(ns.toast),'Controller ohne Standard-Belegung: steuert nichts, Hinweis „nicht unterstützt“',ns);
  await p.evaluate(()=>__padOff());
  const ein=await p.evaluate(()=>({gsens:__T.opt.gsens,gassist:__T.opt.gassist,sl:!!document.querySelector('[data-k="gsens"] input'),seg:document.querySelectorAll('[data-k="gassist"] button').length,map:(document.querySelector('.gpmap')||{}).textContent||''}));
  check(ein.gsens===1&&ein.gassist===1&&ein.sl&&ein.seg===2&&/^Linker Stick: laufen/.test(ein.map),'Einstellungen: „Controller: Umsehen“ (100 %) und „Controller: Zielhilfe“ (An), Tastenbelegung steht da',{...ein,map:ein.map.slice(0,30)});

  console.log('\n4b · Raketenkrieg: X kauft am Waffenständer, sonst lädt X nach');
  check(await L.start(t,'rak'),'Raketenkrieg läuft');
  await p.evaluate(()=>{__T.G().admFreeze=true;__padOn()});await frames(p,4);await ax(p,2,.4);await frames(p);await ax(p,2,0);await frames(p,4);
  const an=(k,cash)=>p.evaluate(([k,cash])=>{const G=__T.G(),me=__T.me(),q=G.map.rkWs.find(z=>z.k===k);me.x=q.x-30;me.y=q.y;me.vx=me.vy=0;me.z=0;me.cash=cash;me.ammo=1;me.rl=0;return __T.PAD.act},[k,cash]);
  const wx=()=>p.evaluate(()=>{const me=__T.me();return{wp:me.wp[0],cash:Math.round(me.cash),laedt:me.rl>0}});
  const aktiv=await an(2,500);
  const hw=await p.evaluate(()=>new Promise(r=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText,l=new Set();P.fillText=function(x,...a){l.add(String(x));return o.call(this,x,...a)};
    setTimeout(()=>{P.fillText=o;r([...l].filter(x=>/kaufen|Hast du|fehlen/.test(x)))},700)}));
  check(aktiv&&hw.includes('AK-47 kaufen · 300 Schrott  [X]'),'Am Waffenständer zeigt der Hinweis die Controller-Taste: „AK-47 kaufen · 300 Schrott [X]“',{aktiv,hw});
  await tap(p,K.X);let w=await wx();
  check(w.wp===4&&w.cash>=200&&w.cash<=215,'X am Ständer mit genug Schrott: kauft die AK-47',w);
  await an(2,500);await tap(p,K.X);w=await wx();
  check(w.wp===4&&w.cash>=500&&w.laedt,'X am Ständer der Waffe, die man schon hat: lädt nach, kauft nichts',w);
  await an(5,100);await tap(p,K.X);w=await wx();
  check(w.wp===4&&w.cash>=100&&w.cash<=115&&w.laedt,'X am Ständer mit zu wenig Schrott: lädt nach, kauft nichts',w);

  console.log('\n4c · Raketenkrieg: Basis-Menü mit dem Controller (seit 0.25 mit Inferno und Magnet)');
  // ↓ öffnet das Menü, das Steuerkreuz wandert über die Karten (erst nach unten ins Raketen-Regal, dann zur Seite), A kauft, B schließt
  const rkF=()=>p.evaluate(()=>{const e=document.querySelector('#rkMenu .gpf');return e&&e.dataset.k!=null?+e.dataset.k:null});
  await tap(p,K.DOWN);await frames(p,6);const rkM=await p.evaluate(()=>({on:__T.rk.MenuOn(),n:document.querySelectorAll('#rkMenu .rki').length})),rkK0=await rkF();
  check(rkM.on&&rkM.n===14&&rkK0!=null,'↓ öffnet das Basis-Menü, der Auswahlrahmen sitzt auf einer Karte',{...rkM,k0:rkK0});
  const rkHin=async k=>{const rkWeg=[];for(let i=0;i<30;i++){const c=await rkF();rkWeg.push(c);if(c===k)break;await tap(p,c!=null&&c<5?K.DOWN:(c!=null&&c<k?K.RIGHT:K.LEFT))}return rkWeg};
  for(const[k,ty,preis,name]of[[12,7,600,'Inferno'],[13,8,400,'Magnet']]){
    await p.evaluate(()=>{__T.me().cash=2000});const rkWeg=await rkHin(k),rkZ=ty=>p.evaluate(ty=>({cash:__T.me().cash,n:__T.G().rk.R.filter(r=>r.ty===ty&&!r.dead).length}),ty);
    const rkV=await rkZ(ty);await tap(p,K.A);await frames(p,4);const rkN=await rkZ(ty);
    check(rkWeg[rkWeg.length-1]===k&&rkN.n===rkV.n+1&&rkV.cash-rkN.cash>=preis-20&&rkV.cash-rkN.cash<=preis+5,`Rahmen bis zur Karte „${name}“, A kauft und startet sie (${preis} Schrott)`,{weg:rkWeg.join(' → '),vorher:rkV,nachher:rkN})}
  await tap(p,K.B);await frames(p,6);check(await p.evaluate(()=>!__T.rk.MenuOn()),'B schließt das Basis-Menü wieder');
  await p.evaluate(()=>__padOff());await frames(p);

  if(t.errs.length)console.log(t.errs.slice(0,5).join('\n'));
  check(t.errs.length===0,'keine Fehlermeldungen',t.errs.slice(0,3));
  await t.close();

  console.log('\n5 · Am Handy (Englisch): Touch-Knöpfe weg, solange der Controller benutzt wird');
  const h=await L.open({vp:{width:844,height:390},patch:hook,ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1},ls:LS('en')});await L.toMenu(h);const q=h.p;
  await q.evaluate(PADJS);
  check(await L.start(h,'dm'),'Deathmatch am Handy läuft');
  await q.evaluate(()=>{__T.G().admFreeze=true});
  const px=()=>q.evaluate(()=>{const c=document.querySelector('#ui'),x=c.getContext('2d'),k=c.width/innerWidth,b=__T.btns().fire;let n=0;
    for(let dx=-15;dx<=15;dx+=5)for(let dy=-15;dy<=15;dy+=5){const d=x.getImageData(Math.round((b.x+dx)*k),Math.round((b.y+dy)*k),1,1).data;if(d[3]>30)n++}return n});
  await frames(q);const k0=await px();
  await q.evaluate(()=>__padOn());await ax(q,2,.5);await frames(q);await ax(q,2,0);await frames(q,4);const k1=await px();
  check(k0>=20&&k1<=k0/4,'Controller benutzt: Feuerknopf verschwindet',{vorher:k0,mitController:k1});
  await q.touchscreen.tap(300,200);await frames(q,4);const k2=await px();
  check(await q.evaluate(()=>!__T.PAD.act)&&k2>=k0*.75,'Bildschirm berührt: Touch-Knöpfe sind wieder da',{nachher:k2});
  const en=await q.evaluate(()=>({st:document.querySelector('#gpSt').textContent,toast:document.querySelector('#toast').textContent,map:(document.querySelector('.gpmap')||{}).textContent||''}));
  check(en.st==='Connected: Xbox Wireless Controller'&&/Controller connected: Xbox Wireless Controller$/.test(en.toast)&&/^Left stick: move/.test(en.map),'Englisch: Anzeige, Meldung und Tastenbelegung übersetzt',{...en,map:en.map.slice(0,24)});
  await q.evaluate(()=>__padOff());await frames(q);
  check(await q.evaluate(()=>document.querySelector('#gpSt').textContent)==='No controller connected. Connect one via USB or Bluetooth and press a button.','Englisch: „No controller connected“');
  if(h.errs.length)console.log(h.errs.slice(0,5).join('\n'));
  check(h.errs.length===0,'keine Fehlermeldungen (Handy)',h.errs.slice(0,3));
  await h.close();
  console.log('\n6 · Fenster im Menü (seit 0.26): Blech-Pass mit dem Controller, Rahmen kehrt zum Knopf zurück');
  {const m=await L.open({vp:{width:1280,height:720},patch:hook,ls:LS('de')});await L.toMenu(m);const r=m.p;
   await r.evaluate(PADJS);await r.evaluate(()=>__padOn());await frames(r);await tap(r,K.A);
   await r.evaluate(()=>__T.gpSet(document.querySelector('#toBp')));await tap(r,K.A);
   const bp=await wait(r,()=>{const e=document.querySelector('.gpf'),l=document.querySelector('#bp.on');return l&&e&&l.contains(e)&&{cls:e.className,next:!!e.closest('.bpcol.next')}},5000);
   check(bp&&/\bbpc\b/.test(bp.cls)&&bp.next,'Pass mit A geöffnet: Rahmen auf der nächsten Stufe (bis 0.25 auf dem Schließen-Knopf)',bp);
   // bis 0.25 zog das Einrasten der Leiste die gewählte Karte am rechten Rand wieder halb hinaus
   const rand=[];for(let i=0;i<9;i++){await tap(r,K.RIGHT);await r.waitForTimeout(450);
     rand.push(await r.evaluate(()=>{const e=document.querySelector('.gpf'),a=e.getBoundingClientRect(),b=document.querySelector('#bpTrack').getBoundingClientRect();return a.left>=b.left-1&&a.right<=b.right+1?'':e.textContent.trim().slice(0,14)+' '+Math.round(a.right)+'>'+Math.round(b.right)}))}
   check(rand.every(x=>!x),'Steuerkreuz nach rechts durch die Leiste: die gewählte Karte ist immer ganz zu sehen',rand.filter(Boolean));
   await tap(r,K.B);const zu=await wait(r,()=>!document.querySelector('#bp.on')&&document.querySelector('.gpf')&&document.querySelector('.gpf').id,4000);
   check(zu==='toBp','B schließt den Pass, der Rahmen steht wieder auf „Blech-Pass“',zu);
   await r.evaluate(()=>__T.gpSet(document.querySelector('#toArs')));await tap(r,K.A);await wait(r,()=>document.querySelector('#arsenal.on'),4000);await r.waitForTimeout(300);
   await tap(r,K.B);const zu2=await wait(r,()=>!document.querySelector('#arsenal.on')&&document.querySelector('.gpf')&&document.querySelector('.gpf').id,4000);
   check(zu2==='toArs','B schließt das Arsenal, der Rahmen steht wieder auf „Arsenal“ (bis 0.25 auf einem anderen Knopf)',zu2);
   if(m.errs.length)console.log(m.errs.slice(0,5).join('\n'));
   check(m.errs.length===0,'keine Fehlermeldungen (Fenster im Menü)',m.errs.slice(0,3));await m.close()}
  done();
})().catch(e=>{console.error(e);process.exit(1)});
