// Gemeinsame Helfer für die automatischen Tests (Playwright + Chromium).
// Das Spiel kapselt alles in einem Block; für Tests wird eine temporäre Kopie mit einem Lese-Zugang (window.__T) erzeugt.
// Die ausgelieferte Blechduell.html bleibt unverändert.
const {chromium}=require('playwright');const fs=require('fs'),path=require('path'),os=require('os');
const SRC=process.env.BD_SRC||path.join(__dirname,'..','Blechduell.html'); // BD_SRC: andere Spieldatei testen (z. B. einen älteren Stand)
exports.FILE=SRC;
// Admin in den Tests: Der echte Admin-Code steht nirgends im Projekt. Die Test-Kopie des Spiels bekommt deshalb einen eigenen Schlüsselsatz
// zu einem Test-Code (exports.ADM). Er gilt nur in dieser Kopie – im veröffentlichten Spiel ist er ein falscher Code (tests/run.js prüft das).
// Die eingebaute Verschlüsselung gibt es im Browser nur auf gesicherten Seiten: Tests, die Admin brauchen, öffnen das Spiel mit {https:true}.
const AC=require('../tools/dev/admin-code.js');exports.ADM='TEST-NUR-FUER-TESTS';
let TSATZ=null;const testSatz=()=>TSATZ||(TSATZ=AC.satz(exports.ADM));
exports.admK=async()=>(await testSatz()).d; // geheimer Test-Schlüssel, um Admin über den Browser-Speicher vorzugeben
exports.open=async function(opts={}){
  let s=fs.readFileSync(SRC,'utf8');const i=s.lastIndexOf('}\n\n</script>');if(i<0)throw new Error('Skript-Ende nicht gefunden');
  s=s.slice(0,i)+"window.__T={get PROG(){return PROG},get opt(){return opt},gems:()=>gems(),G:()=>G,get TUT(){return TUT},fovNow:()=>vfov(sw/sh),ads:d=>adsPress(d),ZM:()=>ZM,zm:{Near:zmNear,Use:zmUse,Hurt:zHurt,Drop:zmDrop,Def:zmDef,Snap:zmSnap,ApplySnap:zmApplySnap,Next:zmNextRound,Apply:zmApply,Give:zmGive,Spawn:zmSpawn},ZWL,ZPERK,grid:()=>({GW,GH,CS,block:G.block}),me:()=>localPlayers()[0],dyn:()=>DYN,look:(dx,dy)=>{look[0]+=dx;lookY[0]+=dy},loadMap:i=>{G.mi=i;G.map=MAPS[i];buildGrid();buildMap(i);return{n:MAPS[i].n,th:MAPS[i].th,anims:ANIMS.length,kids:world.children.length}},nMaps:()=>MAPS.length,robot:p=>{const r=robots.get(p);return r?{vis:r.g.visible,sc:r.g.scale.x,dT:r.dT||0,spT:r.spT||0}:null},rbox:(w,h,d,r,a)=>{const g=rboxGeo(w,h,d,r,a,3,0,5,0);return{n:g.attributes.position.count,min:g.boundingBox.min.toArray(),max:g.boundingBox.max.toArray()}},RST,tris:()=>{let n=0;scene.traverse(o=>{if(o.isMesh&&o.visible&&o.geometry){const g=o.geometry,c=g.index?g.index.count:g.attributes.position?g.attributes.position.count:0;n+=c/3*(o.isInstancedMesh?o.count:1)}});return Math.round(n)},resize:()=>resize(),txs:()=>TXS,anims:()=>ANIMS.length,get progLost(){return progLost},box:(k,st)=>openBox(k,!!st),BX:()=>BX,B3:()=>B3,openBox:(k,items)=>{const o=boxRoll;if(items){PROG.boxes=PROG.boxes||{};PROG.boxes[k]=(PROG.boxes[k]|0)+1;boxRoll=()=>items.map(r=>Object.assign({},r))}try{openBox(k,!!items)}finally{boxRoll=o}},bxTap:()=>bxTap(),get NET(){return NET},FR,frCode:()=>frCode(),frAdd:c=>frAddCode(c),frAccept:c=>frAccept(c),frPing:f=>frPing(f),netDiag:()=>netDiag(),netLast:()=>netTest.last||null,hurt:(t,a,s,o)=>hurt(t,a,s,o),shoot:p=>shoot(p),MS:()=>MS(),bDmg:b=>bDmg(b),setWp:(p,w)=>{p.wp=wpArr(w);p.st=applyLoadout(base(),p.wp);p.ammo=p.st.mag;p.rl=0},hud:()=>hudCfg(),btns:()=>btns(),adsBtn:()=>adsBtn(),lang:l=>setLang(l),admSet:v=>admSetAcc(v),admAcc:()=>admAcc(),admOn:()=>admOn(),myPeer:()=>myPeer(),applyAdm:()=>applyAdmLocal(),admSign:m=>admSign(m),admMsgK:(a,b,o,v)=>admMsgK(a,b,o,v),admMsgL:(c,p)=>admMsgL(c,p),award:()=>awardMatch(null),onl:()=>playedOnline(),wk:{no:()=>wkNo(),board:(w,rr,fin)=>wkBoard(w,rr,fin),bots:(w,f)=>wkBots(w,f),check:()=>wkCheck(),left:()=>wkLeft(),week:()=>rrWeek(),REW:WKREW,up:(o,w,r)=>{wrUp(o,w,r);return o},BOARD:()=>BOARD,tiers:RTIERS},rrInfo:r=>rrInfo(r),rkRes:(p,w)=>rankedResult(p,w),openAdm:t=>openAdm(t),frAsk:(c,m,ms)=>frAsk(c,m,ms),frMe:()=>frMe(),sunOut:()=>{sun.updateMatrixWorld();sun.target.updateMatrixWorld();sun.shadow.updateMatrices(sun);const c=sun.shadow.camera,V=new THREE.Vector3();let n=0;for(const fx of[0,.25,.5,.75,1])for(const fz of[0,.25,.5,.75,1])for(const h of[0,3]){V.set((fx-.5)*W/100,h,(fz-.5)*H/100).project(c);if(Math.abs(V.x)>1||Math.abs(V.y)>1||V.z<-1||V.z>1)n++}return n},rk:{Buy:(p,k,t)=>rkBuy(p,k,t),BuyLocal:k=>rkBuyLocal(k),Menu:o=>rkMenu(o),MenuOn:()=>rkMenuOn(),Snap:()=>rkSnap(),ApplySnap:q=>rkApplySnap(q),Pos:(r,t)=>rkPos(r,t),HurtCore:(s,a,p)=>rkHurtCore(s,a,p),HurtB:(b,a,p)=>rkHurtB(b,a,p),Why:(p,k,t)=>rkWhy(p,k,t),TimeUp:()=>rkTimeUp(),RKB,RKR,CoreHp:a=>rkCoreHp(a),Fin:()=>({on:FIN.on,t:+finT().toFixed(2),ts:+finTs().toFixed(2),body:document.body.classList.contains('fin'),cam:cams[0].position.toArray().map(v=>+v.toFixed(2)),ziel:[+X(FIN.x).toFixed(2),+Z(FIN.y).toFixed(2)]}),Rush:()=>rkRush(),run:(n,dt,f)=>{for(let i=0;i<n;i++){step(dt);if(f&&f(i))break}},K3:()=>({on:RK3.on,cores:RK3.cores.length,bld:RK3.bld.size,rk:RK3.rk.size,sc:RK3.sc.size,silo:RK3.cores.map(o=>o.p?+o.p.op.toFixed(2):null),lt:RK3.cores.map(o=>o.p?o.p.lt:null),ps:RK3.ps?RK3.ps.map(P=>({n:P.n,N:P.N,sicht:P.me.visible,ok:Array.from(P.x.subarray(0,P.n)).every(Number.isFinite)&&Array.from(P.y.subarray(0,P.n)).every(v=>Number.isFinite(v)&&v>=0)})):null,mk:RK3.rings.filter(m=>m.g.visible).length,wk:RK3.wk.length,em:RK3.em.length,arc:RK3.arc.length,dir:[...RK3.rk.entries()].map(([id,o])=>{const r=G.rk&&G.rk.R.find(q=>q.id===id);if(!r||r.t<=0||!o.g.visible)return null;const P=rkPos(r,r.t),v=new THREE.Vector3(P.vx,P.vh,P.vy).normalize(),f=new THREE.Vector3(0,0,1).applyQuaternion(o.g.quaternion);return +f.dot(v).toFixed(3)}).filter(v=>v!=null),teile:[...RK3.rk.values()].map(o=>o.g.children.length)})},sk:{mkRobot,robotBatch,animRobot,robotFree,wpnModel,wskApply,animateWsk,animateSkins,WPN,WSK,SKINS,HATS,COLS,GP,lq:()=>LQ(),gw:()=>gWpn?{mir:!!gWpn.g2,key:gWpn.key}:null,am:()=>aModel?{base:!!aModel.base,mir:!!aModel.g2}:null,bot:()=>gBot?gBot.g.visible:null,th:()=>({q:TH.q.length,n:Object.keys(TH.c).filter(k=>TH.c[k]).length}),env:()=>!!gScene.environment}};\n"+s.slice(i);
  // Online-Tests: eigener Vermittlungsserver statt des öffentlichen (opts.peer = PeerJS-Einstellungen)
  // opts.patch: Spieldatei für diesen Test abwandeln (z. B. eine andere Versionsnummer für den Versionsvergleich im Online-Modus)
  if(!opts.echtAdm&&AC.hat(s))s=AC.einsetzen(s,await testSatz()); // opts.echtAdm: Schlüsselsatz des echten Spiels behalten
  if(opts.patch){const q=opts.patch(s);if(q===s)throw new Error('opts.patch hat nichts geändert');s=q}
  if(opts.peer){const q=s.replace(/const PEERCFG=\{[^;]*\};/,'const PEERCFG='+JSON.stringify(opts.peer)+';');if(q===s)throw new Error('PEERCFG nicht gefunden');s=q}
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'bdtest-'));const tmp=path.join(dir,'t.html');fs.writeFileSync(tmp,s);
  // opts.ctx: zusätzliche Browser-Einstellungen, z. B. {hasTouch:true,isMobile:true} für die Handy-Ansicht
  // opts.proxy: Adresse eines Proxys (nur für Prüfungen gegen den echten Online-Dienst aus einer abgeschotteten Umgebung)
  // opts.headed: echtes Browserfenster (unter xvfb) – nötig für alles, was der Browser selbst regelt (Maus fangen, Esc gibt die Maus frei)
  const b=await chromium.launch({headless:!opts.headed,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--disable-features=WebRtcHideLocalIpsWithMdns,LocalNetworkAccessChecks,BlockInsecurePrivateNetworkRequests'],...(opts.proxy?{proxy:{server:opts.proxy}}:{})});
  const ctx=await b.newContext({viewport:opts.vp||{width:640,height:360},locale:opts.locale||'de-DE',...(opts.ctx||{})});const p=await ctx.newPage();const errs=[];
  p.on('pageerror',e=>errs.push('PAGEERR '+e.message));
  p.on('console',m=>{if(m.type()==='error'&&!/peerjs|WebSocket|ERR_|Failed to load resource/.test(m.text()))errs.push('CONSOLE '+m.text())});
  // Startwerte für localStorage nur beim allerersten Laden setzen (nicht bei reload).
  // Der Merker liegt bewusst in localStorage: sessionStorage überlebt das Neuladen einer file://-Seite nicht zuverlässig.
  await p.addInitScript(ls=>{if(!localStorage.getItem('_bdtest')){localStorage.setItem('_bdtest','1');localStorage.setItem('bd-swwarn','1');for(const k in ls)localStorage.setItem(k,ls[k])}},opts.ls||{});
  if(opts.txs)await p.addInitScript(v=>{window.__TXS=v},opts.txs);
  // Das Spiel wird wie im Netz über eine Web-Adresse geladen (die Datei kommt direkt von der Platte, es läuft kein Server).
  // Grund: Als file://-Seite verliert der Test-Browser nach einem Neuladen gelegentlich den kompletten localStorage – auch mit der Originaldatei.
  // opts.https: als gesicherte Adresse laden – manche Browser-Funktionen (z. B. die Tastatur-Sperre im Vollbild) gibt es nur dort.
  const adr=(opts.https?'https':'http')+'://blechduell.test/';
  await p.route(adr+'**',r=>new URL(r.request().url()).pathname==='/'?r.fulfill({path:tmp,contentType:'text/html; charset=utf-8'}):r.fulfill({status:404,body:''}));
  await p.goto(adr);await p.waitForTimeout(2500);
  return{b,p,errs,file:tmp,ov:()=>p.evaluate(()=>[...document.querySelectorAll('.ov.on')].map(e=>e.id).join()),close:async()=>{await b.close();fs.rmSync(dir,{recursive:true,force:true})}};
};
// Startbildschirm wegtippen und Start-Popups schließen
exports.toMenu=async function(t){const{p,ov}=t;await p.keyboard.press('Enter');await p.waitForTimeout(1500);
  for(let k=0;k<6;k++){const o=await ov();
    if(o.includes('tutAsk')){await p.evaluate(()=>document.querySelector('#tutNo').click());await p.waitForTimeout(1300);continue}
    if(o.includes('offPop')){await p.click('#offPop button:text-matches("^(Später|Later)$")');await p.waitForTimeout(600);continue}
    if(o.includes('daily')){await p.click('#daily button.big');await p.waitForTimeout(900);continue}break}};
// Einzelspieler-Match in der Spielart gm starten und warten, bis gespielt wird
exports.start=async function(t,gm){const{p}=t;
  await p.evaluate(gm=>{document.querySelector('#mpSolo').click();document.querySelector(`[data-k="gm"] [data-v="${gm}"]`).click();document.querySelector('#go').click()},gm);
  // Seit 0.19 startet das Match hinter einer kurzen Blende (#blende.on): erst danach zählt „es wird gespielt“ – sonst gälte noch das alte Match
  for(let i=0;i<60;i++){if(await p.evaluate(()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state==='play'))return true;await p.waitForTimeout(300)}return false};
// Code im Feld „Code einlösen“ eingeben; liefert die Meldung. Lange Codes prüft das Spiel über den Admin-Schlüssel – das dauert einen Augenblick („Prüfe …“).
exports.code=async function(t,c){await t.p.evaluate(v=>{document.querySelector('#admCode').value=v;document.querySelector('#admGo').click()},c);
  for(let i=0;i<100;i++){const m=await t.p.evaluate(()=>document.querySelector('#admMsg').textContent);if(!/^Prüfe/.test(m))return m;await t.p.waitForTimeout(100)}return'Prüfe … (keine Antwort)'};
let fail=0;exports.check=(ok,name,info)=>{console.log((ok?'  ✓ ':'  ✗ ')+name+(info!==undefined?'  → '+(typeof info==='string'?info:JSON.stringify(info)):''));if(!ok)fail++};
exports.done=()=>{console.log(fail?`\n${fail} Test(s) FEHLGESCHLAGEN`:'\nAlle Tests bestanden');process.exit(fail?1:0)};
