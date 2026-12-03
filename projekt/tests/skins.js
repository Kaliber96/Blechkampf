// Tests für Skin-Ausstattung, Waffenskins und den Ausstellungsraum (Inventar und Arsenal).
// Aufruf: node tests/skins.js
const L=require('./lib.js');const{check}=L;
const all=n=>[...Array(n).keys()];
const save=(gfx,more)=>({'blechduell-prog':JSON.stringify({tut:2,xp:500000,day:'x',coins:5000,gems:50,wo:{ak47:{sight:[0],barrel:[0],mag:[0],grip:[0]}},own:{s:all(39),h:all(28),w:all(33),t:all(18),k:all(9),d:all(10)}}),'blechduell-opt':JSON.stringify(Object.assign({mode:'solo',nick:'Ben',gfx},more||{}))});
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
    // Waffenskin anprobieren: Waffe wird neu gebaut
    const k0=wt.gw&&wt.gw.key;await p.evaluate(()=>{const b=document.querySelector('#gTabs [data-v="wsk"]');b&&b.click()});await p.waitForTimeout(500);
    await p.evaluate(()=>{__T.opt.wsk=7});await p.waitForTimeout(700);const k1=await p.evaluate(()=>__T.sk.gw());
    check(!!k1&&k1.key!==k0&&/\/7$/.test(k1.key),`${name}: anderer Waffenskin → die schwebende Waffe wechselt`,k1);
    await p.evaluate(()=>document.querySelector('#gDone').click());await p.waitForTimeout(500);
    // Arsenal: Waffe schwebt, Reiter „Panzer“ zeigt den Roboter
    await p.evaluate(()=>document.querySelector('#toArs').click());await p.waitForTimeout(900);const a1=await p.evaluate(()=>({am:__T.sk.am(),env:__T.sk.env(),gw:__T.sk.gw()}));
    check(!!a1.am&&a1.am.base&&!a1.gw&&a1.env,`${name}: im Arsenal schwebt die gewählte Waffe (mit Umgebungslicht)`,a1);
    await p.evaluate(()=>{const b=document.querySelector('#arsenal [data-w="4"]');b&&b.click()});await p.waitForTimeout(600);
    await p.evaluate(()=>{const b=document.querySelector('#aTabs [data-v="v"]');b&&b.click()});await p.waitForTimeout(700);const a2=await p.evaluate(()=>__T.sk.am());
    check(!!a2&&!a2.base,`${name}: Reiter „Panzer“ zeigt den Roboter`,a2);
    await p.evaluate(()=>document.querySelector('#aDone').click());await p.waitForTimeout(400);
    check(t.errs.length===0,`${name}: keine JavaScript-Fehler`,t.errs.slice(0,5));await t.close()}
  // Im Match: eigene Waffe mit Skin in der Ich-Ansicht, Bots mit Waffenskins
  {const t=await L.open({txs:2,ls:save('hoch',{wpn:'ak47',wsk:8})});await L.toMenu(t);const ok=await L.start(t,'dm');const p=t.p;
   const r=await p.evaluate(()=>{const G=__T.G(),m=__T.me();let i=0;for(const q of G.players){if(q===m)continue;q.ws=1+(i*5)%22;q.wp=[1+i%8,0,0,0,0,0,0];i++}return{ws:m.ws,wm:m.st&&m.st.wm,n:i}});await p.waitForTimeout(2500);
   check(ok&&r.ws===8&&r.wm==='ak'&&t.errs.length===0,'Match mit Waffenskin (eigene Waffe und Bots) läuft ohne Fehler',Object.assign(r,{errs:t.errs.slice(0,3)}));await t.close()}
  L.done()})();
