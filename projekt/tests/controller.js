// Controller-Steuerung (seit 0.21, Gamepad-API). Aufruf: node tests/controller.js
// Der Test baut einen unechten Xbox-Controller nach (navigator.getGamepads liefert ihn) und drückt dessen Tasten und Sticks.
// Geprüft: Menü (Rahmen, Steuerkreuz, A drückt), im Spiel alle Tasten (laufen, umsehen, schießen, zielen, springen, ducken,
// nachladen, Granate, Punktestand, Pause), Trennen pausiert, Maus oder Tastatur übernehmen wieder, Zielhilfe bremst nur,
// Einstellungen, am Handy verschwinden die Touch-Knöpfe, solange der Controller benutzt wird. Englische Texte.
// Seit 0.23: Im Raketenkrieg kauft X am Waffenständer (wenn Kaufen geht), sonst lädt X nach.
// Seit 0.25: Im Basis-Menü des Raketenkriegs führt das Steuerkreuz auch zu den neuen Raketen Inferno und Magnet, A kauft sie.
// Seit 0.26: Blech-Pass mit dem Controller (Rahmen auf der nächsten Stufe, Karte am Rand ganz sichtbar); nach B steht der Rahmen wieder auf dem Knopf, der das Fenster geöffnet hat.
// Seit 0.33: Kisten gehen mit A auf, in der Upgrade-Wahl sitzt der Rahmen von selbst auf einer Karte, das Tutorial nennt die Controller-Tasten (auch PlayStation, auch Englisch).
// Dazu am PC: Der Hinweis „Klick ins Bild …“ steht über der Anzeige für Leben und Munition und passt auch ins kleine Fenster.
// Mit 0.32 schlagen 13 der 16 Prüfungen im Abschnitt 7 fehl; es bestehen dort nur „Steuerkreuz nach rechts, dann A“ und die zwei Zeilen „keine Fehlermeldungen“.
// Seit 0.33 auch: Die Einladung eines Freundes und das Update-Angebot lassen sich mit dem Controller beantworten (Abschnitt 8; mit 0.32 schlagen dort 6 der 9 Prüfungen fehl).
// Seit 0.45: Im Shop erreicht der Controller die Waffenauswahl über den Waffenskins, A wählt, der Rahmen bleibt auf der Waffe (Abschnitt 9).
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
// läuft im Spiel: drei Bilder lang mitlesen, wohin der Hinweis „Klick ins Bild …“ gezeichnet wird (Waffenanzeige: Kasten ab Fensterhöhe − 66)
const KLICK=()=>new Promise(res=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;let h=null;
  P.fillText=function(t,x,y){t=String(t);if(/^Klick ins Bild/.test(t)){const m=this.measureText(t);h={unten:Math.round(y+m.actualBoundingBoxDescent),links:Math.round(x-m.width/2),rechts:Math.round(x+m.width/2),lang:t.length>40}}return o.apply(this,arguments)};
  requestAnimationFrame(()=>requestAnimationFrame(()=>requestAnimationFrame(()=>{P.fillText=o;res(h&&Object.assign(h,{anzeigeOben:innerHeight-66,breite:innerWidth}))})))});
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

  console.log('\n7 · Kiste, Upgrade-Karten und Tutorial mit dem Controller (seit 0.33)');
  {const hook7=s=>hook(s).replace('window.__T={','window.__T={tutShow:()=>tutShow(),');
   const m=await L.open({vp:{width:1280,height:720},patch:hook7,ls:LS('de')});await L.toMenu(m);const r=m.p;
   await r.evaluate(PADJS);await r.evaluate(()=>__padOn());await frames(r);await tap(r,K.A);
   // Eine Kiste mit zwei Gewinnen öffnen und nur mit A bis zur Übersicht gehen; dabei die Hinweise unter der Kiste mitschreiben
   // Alle Hinweise unter der Kiste werden mitgeschrieben, sobald sie gesetzt werden (nur ab und zu nachsehen reicht nicht: „A für mehr“ steht manchmal nur einen Augenblick da)
   const kiste=async()=>{await r.evaluate(()=>{const e=document.querySelector('#bxH'),H=window.__hin=new Set();if(window.__hinB)window.__hinB.disconnect();
       window.__hinB=new MutationObserver(()=>{if(e.textContent)H.add(e.textContent)});window.__hinB.observe(e,{childList:true,characterData:true,subtree:true});__T.openBox('b',[{k:'c',v:50},{k:'c',v:60}])});
     const erst=await wait(r,()=>__T.BX().ph==='idle'&&document.querySelector('#bxH').textContent,5000);
     for(let i=0;i<3;i++){await tap(r,K.A);await r.waitForTimeout(200)}
     const auf=await r.evaluate(()=>({ph:__T.BX().ph,taps:__T.BX().taps}));let sum=false;
     // Vor jedem A warten, bis der gezeigte Gewinn aufgedeckt ist (Karte umgedreht, Hinweis gesetzt) – wie ein Spieler, der sich jeden Gewinn ansieht.
     // Mit festem Takt (alle 0,6 s) hing die Prüfung vom Zufall ab: A zählt 450 ms nach dem Erscheinen eines Gewinns wieder, aufgedeckt wird er nach 430 ms.
     // Dauert ein Bild im Testbrowser lange, kam ein A manchmal genau dazwischen an; dann sprang das Spiel weiter, ohne dass der Hinweis „A für mehr“ je dastand.
     if(auf.taps===3)for(let i=0;i<25&&!sum;i++){await wait(r,()=>__T.BX().ph==='sum'||document.querySelector('#bxCard').classList.contains('flip'),4000);await r.waitForTimeout(250);
       await tap(r,K.A);sum=await r.evaluate(()=>__T.BX().ph==='sum')}
     return{erst,auf,sum,hin:await r.evaluate(()=>{window.__hinB.disconnect();return[...window.__hin]})}};
   // Übersicht mit A schließen (klappt das nicht, schließt der Test sie selbst, damit es weitergehen kann)
   const zuKiste=async()=>{await r.waitForTimeout(800);await tap(r,K.A);const zu=!!await wait(r,()=>!document.querySelector('#box').classList.contains('on'),3000);
     if(!zu)await r.evaluate(()=>document.querySelector('#bxDone').click());return zu};
   let k=await kiste();
   check(k.erst==='Drück A!','Kiste: Der Hinweis nennt die Controller-Taste („Drück A!“ statt „Tippen!“)',k.erst);
   check(k.auf.taps===3&&k.auf.ph!=='idle','Dreimal A öffnet die Kiste (bis 0.32 ging sie mit dem Controller nicht auf)',k.auf);
   const vor=k.sum&&await wait(r,()=>{const e=document.querySelector('.gpf');return e&&(e.id||'anderer Knopf')},4000);
   check(k.sum&&vor==='bxDone'&&k.hin.includes('A für mehr')&&k.hin.includes('Drück A'),'Mit A durch die Gewinne bis zur Übersicht, der Rahmen steht dort auf „Weiter“',{uebersicht:k.sum,rahmen:vor,hinweise:k.hin});
   // Wer schnell drückt, klickt die Übersicht nicht versehentlich weg: A zählt erst einen Augenblick nach ihrem Erscheinen
   await r.evaluate(()=>{__T.BX().sumT=performance.now()});await tap(r,K.A);const bleibt=await r.evaluate(()=>document.querySelector('#box').classList.contains('on'));
   const zu=await zuKiste();
   check(k.sum&&bleibt&&zu,'A gleich nach dem Erscheinen der Übersicht schließt sie noch nicht, einen Augenblick später schon',{uebersicht:k.sum,bleibt,zu});
   await r.evaluate(()=>__T.lang('en'));k=await kiste();await zuKiste();await r.evaluate(()=>__T.lang('de'));
   check(k.erst==='Press A!'&&k.hin.includes('A for more')&&k.hin.includes('Press A'),'Englisch: „Press A!“, „A for more“, „Press A“',{erst:k.erst,hinweise:k.hin});

   // Hinweis „Klick ins Bild …“ am PC – er steht nur da, solange die Maus noch nicht gefangen ist und nicht der Controller steuert.
   // Kleines Fenster, Maus statt Controller: Im Countdown steht der lange Hinweis (bis 0.32 ragte er links und rechts aus dem Bild und lag auf der Waffenanzeige)
   await r.setViewportSize({width:640,height:360});await r.mouse.move(200,200);await r.mouse.move(320,260,{steps:4});await frames(r);
   await r.evaluate(()=>{document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="rounds"]').click();document.querySelector('#go').click()});
   let cd=null;for(let i=0;i<150&&!cd;i++){const st=await r.evaluate(()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state);if(st==='count')cd=await r.evaluate(KLICK);else if(st==='play')break;else await r.waitForTimeout(100)}
   const laeuft=!!await wait(r,()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play',25000);
   check(laeuft&&!!cd&&cd.lang&&cd.links>=0&&cd.rechts<=cd.breite&&cd.unten<=cd.anzeigeOben,'Kleines PC-Fenster (640×360), Countdown: Der lange Hinweis „Klick ins Bild …“ passt ins Bild und steht über der Waffenanzeige',cd);
   // danach im Spiel (wieder 1280×720, die Maus ist noch nicht gefangen): der kurze Hinweis (bis 0.32 lag er 40 Bildpunkte tief in der Waffenanzeige)
   await r.setViewportSize({width:1280,height:720});await r.waitForTimeout(400);const kh=await r.evaluate(KLICK);
   check(!!kh&&!kh.lang&&kh.unten<=kh.anzeigeOben,'Im Spiel (1280×720): Der Hinweis „Klick ins Bild: Maus fängt den Blick“ steht über der Anzeige für Leben und Munition',kh);
   await ax(r,2,.4);await frames(r);await ax(r,2,0);await frames(r,4);

   // Upgrade-Wahl in einem echten Klassik-Match: Die Karten blenden erst ein – der Rahmen muss trotzdem von selbst erscheinen
   const karte=()=>r.evaluate(()=>{const e=document.querySelector('#pick .gpf');return e&&e.textContent.trim().replace(/\s+/g,' ').slice(0,24)});
   await r.evaluate(()=>{const G=__T.G(),me=__T.me();me.adm={god:true};for(const q of G.players)if(q!==me&&q.alive)__T.hurt(q,99999,me)});
   const offen=!!await wait(r,()=>{const c=__T.G().curPick;return document.querySelector('#pick').classList.contains('on')&&!!c&&(c.p===__T.me()||c.p.tag==='DU')},20000);
   const k1=await wait(r,()=>{const e=document.querySelector('#pick .gpf');return e&&e.textContent.trim().replace(/\s+/g,' ').slice(0,24)},3000);
   check(offen&&!!k1&&await r.evaluate(()=>__T.PAD.act),'Upgrade-Wahl nach der Runde: Der Rahmen sitzt von selbst auf einer Karte (bis 0.32 erst nach einem Tastendruck)',{offen,karte:k1});
   const u0=await r.evaluate(()=>Object.keys(__T.me().ups||{}).length);await tap(r,K.RIGHT);const k2=await karte();
   await tap(r,K.A);const weg=!!await wait(r,()=>!document.querySelector('#pick').classList.contains('on'),5000),u1=await r.evaluate(()=>Object.keys(__T.me().ups||{}).length);
   check(!!k2&&k2!==k1&&weg&&u1===u0+1,'Steuerkreuz nach rechts, dann A: Die zweite Karte wird gewählt',{erste:k1,zweite:k2,upgrades:[u0,u1]});
   if(m.errs.length)console.log(m.errs.slice(0,5).join('\n'));
   check(m.errs.length===0,'keine Fehlermeldungen (Kiste und Upgrade-Wahl)',m.errs.slice(0,3));await m.close();

   // Tutorial beim allerersten Start (neuer Spielstand): Wer mit dem Controller spielt, liest Controller-Tasten statt Maus und Tastatur
   const u=await L.open({vp:{width:1280,height:720},patch:hook7,ls:{'blechduell-opt':opt('de')}});const v=u.p;
   await v.keyboard.press('Enter');await v.waitForTimeout(1600);await v.evaluate(PADJS);await v.evaluate(()=>__padOn());await frames(v);
   await tap(v,K.A);const ja=await foc(v);await tap(v,K.A);
   const t1=await wait(v,()=>__T.TUT.on&&document.querySelector('#tut').classList.contains('on')&&__T.PAD.act&&document.querySelector('#tutD').textContent,25000);
   check(ja==='tutYes'&&t1==='Bewege den rechten Stick, um dich umzusehen.','Erster Start: A auf „Ja“ startet das Tutorial, der erste Schritt nennt den rechten Stick (bis 0.32 stand dort der Text für die Maus)',{rahmen:ja,text:t1});
   const td=()=>v.evaluate(()=>document.querySelector('#tutD').textContent);
   await v.mouse.move(300,300);await v.mouse.move(420,360,{steps:4});await frames(v,4);const tm=await td();
   await ax(v,0,.6);await frames(v,3);await ax(v,0,0);await frames(v,4);const tp=await td();
   check(/Maus/.test(tm)&&/rechten Stick/.test(tp),'Maus bewegt: Der Text nennt wieder die Maus; Stick bewegt: wieder der Controller-Text',{maus:tm,controller:tp});
   // alle acht Schritte nacheinander anzeigen lassen und die Texte einsammeln (jeweils einen Augenblick später – erst dann ist auch die Übersetzung durch)
   const texte=()=>v.evaluate(async()=>{const o=[],T=__T.TUT;for(let i=0;i<8;i++){T.i=i;T.v=0;T.ok=0;__T.tutShow();await new Promise(r=>setTimeout(r,40));o.push(document.querySelector('#tutD').textContent)}
     T.i=0;T.v=0;T.ok=0;__T.tutShow();return o});
   const DE=['Bewege den rechten Stick, um dich umzusehen.','Laufe mit dem linken Stick durch die Halle.','Springe zweimal mit A.','Schiebe den linken Stick ganz nach vorn, um zu sprinten.',
     'Halte B gedrückt, um dich zu ducken. Geduckt bist du schwerer zu treffen.','Ziele auf eine Zielscheibe und schieße mit RT. Triff dreimal.','Lade deine Waffe mit X nach.','Halte LT gedrückt, um genauer zu zielen.'];
   const EN=['Move the right stick to look around.','Walk through the hall with the left stick.','Jump twice with A.','Push the left stick all the way forward to sprint.',
     'Hold B to crouch. Crouching makes you harder to hit.','Aim at a target and shoot with RT. Hit it three times.','Reload your weapon with X.','Hold LT to aim more precisely.'];
   const de=await texte();
   check(de.join('|')===DE.join('|'),'Alle acht Schritte haben einen eigenen Text für den Controller',de.filter((x,i)=>x!==DE[i]));
   await v.evaluate(()=>{window.__pad.id='DualSense Wireless Controller (STANDARD GAMEPAD Vendor: 054c Product: 0ce6)'});await frames(v,4);const ps=await texte();
   check(ps[2]==='Springe zweimal mit ✕.'&&/^Halte ○ /.test(ps[4])&&/ mit R2\. /.test(ps[5])&&ps[6]==='Lade deine Waffe mit □ nach.'&&/^Halte L2 /.test(ps[7]),'PlayStation-Controller: Die Texte zeigen dessen Zeichen (✕, ○, □, L2, R2)',ps.slice(2));
   await v.evaluate(()=>{window.__pad.id='Xbox Wireless Controller (STANDARD GAMEPAD Vendor: 045e Product: 0b13)';__T.lang('en')});await frames(v,4);const en=await texte();
   check(en.join('|')===EN.join('|'),'Englisch: alle acht Controller-Texte übersetzt',en.filter((x,i)=>x!==EN[i]));
   if(u.errs.length)console.log(u.errs.slice(0,5).join('\n'));
   check(u.errs.length===0,'keine Fehlermeldungen (Tutorial)',u.errs.slice(0,3));await u.close()}

  console.log('\n8 · Einladung eines Freundes und Update-Angebot mit dem Controller (seit 0.33)');
  {const hook8=s=>hook(s).replace('window.__T={','window.__T={einladung:(n,c)=>showInvite(n,c),angebot:(v,w)=>verOffer(v,w),');
   const m=await L.open({vp:{width:1280,height:720},patch:hook8,ls:LS('de')});await L.toMenu(m);const r=m.p;
   await r.evaluate(PADJS);await r.evaluate(()=>__padOn());await frames(r);await tap(r,K.A);await tap(r,K.UP);
   const vorher=await foc(r),offen=()=>r.evaluate(()=>document.querySelector('#invPop').classList.contains('on'));
   const rahmenAuf=id=>wait(r,`(()=>{const e=document.querySelector('.gpf');return e&&e.id==='${id}'&&e.id})()`,3000);
   // Einladung im Menü. „Beitreten“ zählt im Test nur mit – sonst ginge es in eine echte Lobby.
   await r.evaluate(()=>{__T.einladung('Kumpel','ABCD');window.__ja=0;document.querySelector('#invYes').onclick=()=>{window.__ja++}});
   const f1=await rahmenAuf('invYes')||await foc(r);
   check(f1==='invYes','Einladung im Menü: Der Rahmen springt auf „Beitreten“ (bis 0.32 kam der Controller nicht an die Knöpfe)',{vorher,rahmen:f1});
   // Die Einladung erscheint von selbst: Ein Druck, der noch dem Menü galt, darf sie weder annehmen noch wegwischen
   await r.evaluate(()=>{__T.PAD.popT=performance.now()});await tap(r,K.A);await r.evaluate(()=>{__T.PAD.popT=performance.now()});await tap(r,K.B);
   const frueh={ja:await r.evaluate(()=>window.__ja),offen:await offen()};
   await r.waitForTimeout(800);await tap(r,K.RIGHT);const f2=await foc(r);await tap(r,K.LEFT);const f3=await foc(r);await tap(r,K.A);const ja=await r.evaluate(()=>window.__ja);
   check(frueh.ja===0&&frueh.offen&&f2==='invNo'&&f3==='invYes'&&ja===1,'A und B gleich nach dem Erscheinen zählen noch nicht; danach wechselt das Steuerkreuz zwischen „Beitreten“ und „Später“, A drückt „Beitreten“',{frueh,rechts:f2,links:f3,ja});
   await tap(r,K.B);const zu=!(await offen()),f4=await foc(r);
   check(zu&&f4===vorher,'B heißt „Später“: Die Einladung verschwindet, der Rahmen steht wieder auf dem Knopf von vorher',{zu,vorher,rahmen:f4});
   await r.evaluate(()=>__T.angebot('9.9.9-beta','Mit der alten Version kannst du nicht online mit anderen spielen.'));
   const f5=await rahmenAuf('updYes')||await foc(r);await r.waitForTimeout(800);await tap(r,K.B);const zu2=!(await offen()),f6=await foc(r);
   check(f5==='updYes'&&zu2&&f6===vorher,'Update-Angebot: Rahmen auf „Jetzt aktualisieren“, B heißt „Später“',{rahmen:f5,zu:zu2,danach:f6});
   if(!zu2)await r.evaluate(()=>document.querySelector('#invPop').classList.remove('on'));
   // Mitten im Match: Der Controller bleibt beim Spiel. Erst nach Start (Pause) gehört er der Einladung – so wie man mit der Maus erst Esc drückt.
   await r.evaluate(()=>{for(const e of document.querySelectorAll('.ov.on'))if(e.id!=='menu')e.classList.remove('on');document.querySelector('#mpSolo').click();document.querySelector('[data-k="gm"] [data-v="dm"]').click();__T.gpSet(document.querySelector('#go'))});await tap(r,K.A);
   const los=!!await wait(r,()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play',25000);
   await r.evaluate(()=>{__T.G().admFreeze=true;__T.me().adm={god:true};__T.einladung('Kumpel','ABCD')});await frames(r,4);
   const mv=async(i,v)=>{const a=await r.evaluate(()=>[__T.me().x,__T.me().y]);await ax(r,i,v);await r.waitForTimeout(700);await ax(r,i,0);await frames(r);const b=await r.evaluate(()=>[__T.me().x,__T.me().y]);return Math.hypot(b[0]-a[0],b[1]-a[1])};
   let weg=await mv(1,-1);if(weg<30)weg=Math.max(weg,await mv(1,1));if(weg<30)weg=Math.max(weg,await mv(0,1));
   const im=await r.evaluate(()=>({rahmen:!!document.querySelector('.gpf'),einladung:document.querySelector('#invPop').classList.contains('on'),pause:__T.paused}));
   check(los&&weg>=30&&!im.rahmen&&im.einladung&&!im.pause,'Einladung mitten im Match: Der Controller steuert weiter den Roboter (kein Rahmen, keine Pause)',{weg:Math.round(weg)+' cm',...im});
   await tap(r,K.START);const f7=await rahmenAuf('invYes')||await foc(r);
   check(f7==='invYes'&&await r.evaluate(()=>__T.paused),'Start (Pause): Jetzt steht der Rahmen auf „Beitreten“ (bis 0.32 auf „Weiter“, die Einladung blieb unerreichbar)',f7);
   await r.waitForTimeout(500);await tap(r,K.START);const w=await r.evaluate(()=>({pause:__T.paused,einladung:document.querySelector('#invPop').classList.contains('on')}));
   check(!w.pause&&w.einladung,'Noch einmal Start: zurück ins Spiel, auch wenn die Einladung noch dasteht',w);
   await r.waitForTimeout(500);await tap(r,K.START);await rahmenAuf('invYes');await r.waitForTimeout(800);await tap(r,K.B);
   const e=await r.evaluate(()=>({einladung:document.querySelector('#invPop').classList.contains('on'),pause:__T.paused,rahmen:(document.querySelector('.gpf')||{}).id||null}));
   check(!e.einladung&&e.pause&&e.rahmen==='resume','B in der Pause: Die Einladung verschwindet, das Spiel bleibt in der Pause, der Rahmen steht auf „Weiter“',e);
   if(m.errs.length)console.log(m.errs.slice(0,5).join('\n'));
   check(m.errs.length===0,'keine Fehlermeldungen (Einladung und Update-Angebot)',m.errs.slice(0,3));await m.close()}

  console.log('\n9 · Shop, Waffenskins je Waffe (seit 0.45): Waffenauswahl mit dem Controller');
  {const pr={tut:2,xp:500,day:'x',coins:5000,own:{s:[0],h:[0],w:[0,1,2,3],v:[1000+5*32+1]},wo:{glock:1,mp5:1}};
   const m=await L.open({vp:{width:1280,height:720},patch:hook,ls:{'blechduell-prog':JSON.stringify(pr),'blechduell-opt':JSON.stringify(Object.assign(JSON.parse(opt('de')),{gtab2:'wsk'}))}});await L.toMenu(m);const r=m.p;
   await r.evaluate(PADJS);await r.evaluate(()=>document.querySelector('#toGarage').click());await r.waitForTimeout(900);await r.evaluate(()=>window.__padOn());await frames(r,6);
   const wvf=()=>r.evaluate(()=>{const e=document.querySelector('.gpf');return e&&e.dataset.wv!=null?+e.dataset.wv:null});
   let n=0;for(;n<40&&(await wvf())==null;n++){await tap(r,K.DOWN);await frames(r,4)}
   const a=await wvf();await tap(r,K.RIGHT);await frames(r,4);const b=await wvf();await tap(r,K.A);await r.waitForTimeout(500);
   const c=await r.evaluate(()=>({on:(document.querySelector('[data-wv].on')||{}).textContent,f:(document.querySelector('.gpf')||{dataset:{}}).dataset.wv}));
   check(a===0&&b===1,'Mit dem Steuerkreuz nach unten erreicht man die Waffenauswahl, nach rechts die nächste Waffe',{runter:n,a,b});
   check(c.on==='Glock'&&c.f==='1','A wählt die Glock, der Rahmen bleibt auf ihr (springt nicht nach oben)',c);
   check(m.errs.length===0,'keine Fehlermeldungen (Waffenauswahl)',m.errs.slice(0,3));await m.close()}
  done();
})().catch(e=>{console.error(e);process.exit(1)});
