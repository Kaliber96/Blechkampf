// Kisten-Arena und Rundfahrt (seit 0.38, Wunsch: Kisten so ähnlich animieren wie in einem Video von Kaliber96).
// Mit 0.37.1 schlagen die ersten beiden Prüfungen fehl, danach bricht der Test ab (es gibt keine Arena) – zusammen 3 Fehler.
// Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos); auch nicht, wie flüssig es auf echten Handys läuft.
// Aufruf: node tests/kiste.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={KA:()=>typeof KA==="undefined"?null:KA,gScene:()=>gScene,GLK,SND,');
const save=o=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify({nick:'Test'})});
(async()=>{
  const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);await t.p.waitForTimeout(500);const p=t.p;
  await p.evaluate(()=>{window.__snd=[];const o=__T.SND;for(const k of Object.keys(o)){const f=o[k];o[k]=function(...a){window.__snd.push(k);return f.apply(this,a)}}});
  const IT=[{k:'c',v:300},{k:'i',t:'s',i:30}];
  console.log('\n1 · Halle: Die Kiste steht in einer eigenen Arena');
  // Das Licht der Kiste (B3.lt) bleibt nach dem ersten Öffnen dauerhaft in der Szene – das war schon vor 0.38 so
  const n0=await p.evaluate(()=>__T.gScene().children.length+(__T.B3().lt&&__T.B3().lt.parent?0:1));
  await p.evaluate(IT=>__T.openBox('t',IT),IT);await wait(p,()=>__T.BX().ph==='idle',8000);
  const a=await p.evaluate(()=>{const K=__T.KA();return{da:!!(K&&K.g&&K.g.parent),fackeln:K?K.fk.length:0,ring:!!(K&&K.ring),versteckt:K&&K.vis?K.vis.every(([o])=>o.visible===false):false,sockel:K?K.peds.length:-1}});
  check(a.da&&a.fackeln>=6&&a.ring&&a.versteckt,'Arena mit Fackeln und Leuchtring steht, der runde Drehteller der Garage ist solange ausgeblendet',a);
  check(a.sockel===0,'Vor dem Öffnen stehen noch keine Sockel',a.sockel);
  console.log('\n2 · Rundfahrt nach dem Aufspringen');
  for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}
  const sh=await wait(p,()=>__T.BX().ph==='show',6000);
  const b=await p.evaluate(()=>{const K=__T.KA();let m=0;
    for(const q of K.peds)q.h.traverse(o=>{if(o.isMesh)m++});return{n:K.peds.length,teile:m,seltenheiten:[...new Set(K.peds.map(q=>q.ra))]}});
  check(!!sh&&b.n>=6&&b.teile>=b.n,'Nach dem Öffnen kommt die Rundfahrt: mindestens 6 Sockel mit je einem Modell',b);
  check(b.seltenheiten.includes('l'),'Bei der Titan-Kiste steht ein legendäres Teil im Kreis',b.seltenheiten);
  const won=await p.evaluate(()=>{const X=__T.BX(),K=__T.KA(),w=new Set(X.items.filter(r=>r.k==='i').map(r=>r.t+':'+r.i));return K.peds.filter(q=>w.has(q.key)).length});
  check(won===0,'Kein Gewinn dieser Kiste steht auf einem Sockel (die Überraschung bleibt)',won);
  // Die Rundfahrt läuft mit der Zeit der Bilder; der Testbrowser ist langsam. Deshalb hier die Uhr anhalten und Bilder abwarten.
  await p.evaluate(()=>clearTimeout(__T.BX().st));
  const c=await wait(p,()=>{const K=__T.KA();return K.orb>2.5&&K.sw>.5&&K.peds.every(q=>q.up>.8)?{orb:+K.orb.toFixed(2),abstand:+K.sw.toFixed(2)}:null},30000);
  check(!!c,'Die Kamera fährt im Kreis und weiter weg, die Sockel sind aus dem Boden gestiegen',c);
  const tick=await wait(p,()=>window.__snd.filter(k=>k==='bxtick').length>=2&&window.__snd.includes('bxsweep'),20000);
  check(!!tick,'Ein Rauschen zum Start, dann tickt es, wenn das Licht zum nächsten Sockel springt',await p.evaluate(()=>[...new Set(window.__snd)]));
  console.log('\n3 · Tippen überspringt die Rundfahrt');
  await p.evaluate(()=>__T.bxTap());const r=await wait(p,()=>__T.BX().ph==='rev'&&__T.BX().idx===0,3000);
  check(!!r,'Ein Tipper während der Rundfahrt führt gleich zum ersten Gewinn');
  const weg=await wait(p,()=>{const K=__T.KA();return K.peds.length===0&&K.sw<.05&&Math.abs(K.orb)<.01},30000);
  check(!!weg,'Danach versinken die Sockel und werden freigegeben, die Kamera steht wieder vorn');
  console.log('\n4 · Ohne Tippen geht es von selbst weiter');
  await p.evaluate(()=>{for(let i=0;i<20&&__T.BX().ph!=='sum';i++){__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()}});await wait(p,()=>__T.BX().ph==='sum',8000);
  await p.evaluate(()=>document.querySelector('#bxDone').click());await p.waitForTimeout(300);
  await p.evaluate(IT=>__T.openBox('b',IT),IT);await wait(p,()=>__T.BX().ph==='idle',8000);
  for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}
  const z0=Date.now(),s2=await wait(p,()=>__T.BX().ph==='show',6000),r2=await wait(p,()=>__T.BX().ph==='rev',8000);
  check(!!s2&&!!r2&&Date.now()-z0<7000,'Blechkiste: Rundfahrt, danach von selbst der erste Gewinn',{ms:Date.now()-z0});
  console.log('\n5 · Schließen: Fernseher-Blende, alles wieder frei');
  await p.evaluate(()=>{for(let i=0;i<20&&__T.BX().ph!=='sum';i++){__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()}});await wait(p,()=>__T.BX().ph==='sum',8000);
  await p.evaluate(()=>document.querySelector('#bxDone').click());await p.waitForTimeout(80);
  const d=await p.evaluate(()=>{const w=document.querySelector('#bxWipe'),K=__T.KA();return{blende:!!w&&w.classList.contains('go'),klick:w?getComputedStyle(w).pointerEvents:'',arena:!!(K&&K.g),sockel:K?K.peds.length:-1}});
  check(d.blende&&d.klick==='none','Beim Schließen klappt das Bild zu einem Strich zusammen (fängt keine Klicks ab)',d);
  check(!d.arena&&d.sockel===0,'Arena und Sockel sind nach dem Schließen weg',d);
  const e=await p.evaluate(()=>({n:__T.gScene().children.length}));await p.waitForTimeout(600);
  check(e.n===n0,'Die Szene der Garage hat wieder genauso viele Teile wie vorher',{vorher:n0,nachher:e.n});
  check(await p.evaluate(()=>__T.GLK.ped.visible===true),'Der Drehteller der Garage ist wieder zu sehen');
  check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close();L.done()})().catch(e=>{check(false,'Test abgebrochen (mit 0.37.1: keine Arena)',String(e&&e.message||e).slice(0,140));L.done()});
