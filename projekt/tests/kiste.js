// Kisten-Arena und Rundfahrt (seit 0.38) – seit 0.40 hält die Kamera vor dem wertvollsten Gewinn (Wunsch: „Die Kamera soll stoppen bei dem, was man bekommt und am meisten Wert hat“).
// Mit 0.38 schlagen die Prüfungen zum Hauptgewinn fehl (dort steht kein Gewinn auf einem Sockel und die Kamera läuft einfach im Kreis zurück).
// Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos); auch nicht, wie flüssig es auf echten Handys läuft.
// Der Testbrowser rechnet langsam, deshalb hält der Test die Uhr der Rundfahrt an (window.__kaTs) und stellt die Zeitpunkte von Hand ein.
// Aufruf: node tests/kiste.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={KA:()=>typeof KA==="undefined"?null:KA,kaEase:()=>typeof kaEase==="undefined"?null:kaEase,kaWin:()=>typeof kaWin==="undefined"?null:kaWin,KAT:()=>typeof KAT1==="undefined"?null:[KAT1,KAT2,KAT3],gScene:()=>gScene,GLK,SND,')
  .replace('(performance.now()-KA.t0)/1000','(window.__kaTs!=null?window.__kaTs:(performance.now()-KA.t0)/1000)');
const save=o=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify({nick:'Test'})});
// Uhr der Rundfahrt auf s Sekunden stellen und warten, bis ein Bild gerechnet wurde
const zeit=async(p,s,fn)=>{await p.evaluate(s=>{window.__kaTs=s},s);return wait(p,fn,40000,s)};
(async()=>{
  const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);await t.p.waitForTimeout(500);const p=t.p;
  await p.evaluate(()=>{window.__snd=[];const o=__T.SND;for(const k of Object.keys(o)){const f=o[k];o[k]=function(...a){window.__snd.push(k);return f.apply(this,a)}}});
  // Hauptgewinn ist das legendäre Teil (Skin 9) – obwohl es vorn in der Liste steht; Skin 3 ist nur ungewöhnlich, dazu Münzen
  const IT=[{k:'i',t:'s',i:9},{k:'c',v:300},{k:'i',t:'s',i:3}];
  console.log('\n1 · Halle: Die Kiste steht in einer eigenen Arena');
  // Das Licht der Kiste (B3.lt) bleibt nach dem ersten Öffnen dauerhaft in der Szene – das war schon vor 0.38 so
  const n0=await p.evaluate(()=>__T.gScene().children.length+(__T.B3().lt&&__T.B3().lt.parent?0:1));
  await p.evaluate(IT=>__T.openBox('t',IT),IT);await wait(p,()=>__T.BX().ph==='idle',8000);
  const a=await p.evaluate(()=>{const K=__T.KA();return{da:!!(K&&K.g&&K.g.parent),fackeln:K?K.fk.length:0,ring:!!(K&&K.ring),versteckt:K&&K.vis?K.vis.every(([o])=>o.visible===false):false,sockel:K?K.peds.length:-1}});
  check(a.da&&a.fackeln>=6&&a.ring&&a.versteckt,'Arena mit Fackeln und Leuchtring steht, der runde Drehteller der Garage ist solange ausgeblendet',a);
  check(a.sockel===0,'Vor dem Öffnen stehen noch keine Sockel',a.sockel);

  console.log('\n2 · Welcher Gewinn der wertvollste ist');
  const W=await p.evaluate(()=>{const f=__T.kaWin();if(!f)return null;const X=__T.BX(),sv=X.items,fall=a=>{X.items=a;const r=f();return r?(r.k==='i'?r.t+':'+r.i:r.k):null},o={};
    o.leg=fall([{k:'i',t:'s',i:9},{k:'c',v:300},{k:'i',t:'s',i:3}]);               // Seltenheit zählt, nicht die Reihenfolge
    o.gem=fall([{k:'c',v:300},{k:'gem',v:60},{k:'i',t:'s',i:3}]);                    // 60 Juwelen gelten als episch, ein ungewöhnliches Teil darunter
    o.teil=fall([{k:'c',v:900},{k:'tok',v:100},{k:'i',t:'s',i:3}]);                  // bei gleicher Stufe gewinnt das Teil vor Münzen und Pass-Punkten
    o.gleich=fall([{k:'i',t:'s',i:3},{k:'i',t:'s',i:4}]);                             // bei Gleichstand der spätere
    o.muenze=fall([{k:'c',v:100}]);o.tok=fall([{k:'c',v:100},{k:'tok',v:50}]);X.items=sv;return o});
  check(W&&W.leg==='s:9'&&W.gem==='gem'&&W.teil==='s:3'&&W.gleich==='s:4'&&W.muenze==='c'&&W.tok==='tok','Wert: erst die Seltenheit, dann Teil vor Juwelen vor Pass-Punkten vor Münzen, bei Gleichstand der spätere',W);
  const E=await p.evaluate(()=>{const f=__T.kaEase();if(!f)return null;let ok=true,v0=f(0);for(let i=1;i<=200;i++)if(f(i/200)<f((i-1)/200)-1e-9)ok=false;const sl=u=>(f(u+.01)-f(u-.01))/.02;return{v0,v1:f(1),mono:ok,anfang:+f(.01).toFixed(5),schnell:+sl(.3).toFixed(2),mitte:+sl(.6).toFixed(2),spaet:+sl(.9).toFixed(2),ende:+sl(.99).toFixed(3)}});
  check(E&&E.v0===0&&Math.abs(E.v1-1)<1e-9&&E.mono&&E.anfang<.002&&E.spaet<E.schnell*.25&&E.ende<.2,'Kamerafahrt: sanfter Start, immer vorwärts, läuft am Ende wie beim Roulette aus und hält genau auf 100 %',E);

  console.log('\n3 · Rundfahrt: Sockel, Kamera, Halt');
  for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}
  const sh=await wait(p,()=>__T.BX().ph==='show',8000);
  await p.evaluate(()=>{clearTimeout(__T.BX().st);window.__kaTs=0});
  const b=await p.evaluate(()=>{const K=__T.KA(),X=__T.BX();let m=0;for(const q of K.peds)q.h.traverse(o=>{if(o.isMesh)m++});
    const won=new Set(X.items.filter(r=>r.k==='i').map(r=>r.t+':'+r.i)),keys=K.peds.map(q=>q.key);
    return{n:K.peds.length,teile:m,seltenheiten:[...new Set(K.peds.map(q=>q.ra))],sieger:K.peds.filter(q=>q.win).map(q=>q.key),th:K.th,thKey:K.peds[K.th]&&K.peds[K.th].key,
      andereGewinne:keys.filter(k=>won.has(k)&&k!=='s:9').length,doppelt:keys.length-new Set(keys).size}});
  check(!!sh&&b.n>=6&&b.teile>=b.n,'Nach dem Öffnen kommt die Rundfahrt: mindestens 6 Sockel mit je einem Modell',b);
  check(b.sieger.length===1&&b.sieger[0]==='s:9'&&b.thKey==='s:9','Genau ein Sockel trägt den wertvollsten Gewinn (das legendäre Teil), KA.th zeigt darauf',b);
  check(b.andereGewinne===0&&b.doppelt===0,'Die anderen Gewinne stehen nicht auf Sockeln (die Überraschung bleibt), nichts doppelt',b);
  check(b.seltenheiten.includes('l'),'Bei der Titan-Kiste steht ein legendäres Teil im Kreis',b.seltenheiten);
  const T=await p.evaluate(()=>__T.KAT?__T.KAT():null);
  // Die Uhr in Schritten vorstellen: dabei springt das Licht von Sockel zu Sockel
  let probe=null,mid=null;const tour=[.4,.7,1.0,1.3,1.6,1.9];
  for(const s of tour){probe=await zeit(p,s,s=>{const K=__T.KA();return K.ph===1&&Math.abs(K.ts-s)<1e-6?{orb:K.orb,tot:K.tot}:null});
    if(!probe)break}
  check(!!probe,'Test-Uhr der Rundfahrt lässt sich anhalten und vorstellen (Voraussetzung für die folgenden Prüfungen)',probe);
  mid=await p.evaluate(()=>{const K=__T.KA(),e=__T.kaEase(),T=__T.KAT();return{orb:+K.orb.toFixed(2),soll:+(K.tot*e(K.ts/T[0])).toFixed(2),abstand:+K.sw.toFixed(2),sockel:K.peds.map(q=>+q.up.toFixed(2))}});
  check(mid&&Math.abs(mid.orb-mid.soll)<.02,'Mitten in der Fahrt steht die Kamera auf dem Kurs der Auslauf-Kurve',mid);
  const oben=await wait(p,()=>{const K=__T.KA();return K.sw>.6&&K.peds.every(q=>q.up>.8)?1:0},40000);
  check(!!oben,'Die Kamera fährt weiter weg und die Sockel sind aus dem Boden gestiegen',await p.evaluate(()=>({sw:__T.KA().sw,up:__T.KA().peds.map(q=>+q.up.toFixed(2))})));
  const tick=await wait(p,()=>window.__snd.filter(k=>k==='bxtick').length>=2&&window.__snd.includes('bxsweep'),20000);
  check(!!tick,'Ein Rauschen zum Start, dann tickt es, wenn das Licht zum nächsten Sockel springt',await p.evaluate(()=>[...new Set(window.__snd)]));
  const lb=await wait(p,()=>document.querySelector('#box').classList.contains('kalb')&&parseFloat(getComputedStyle(document.querySelector('#bxLb'),'::before').height)>10,10000);
  check(!!lb,'Kinoleisten oben und unten sind eingeschaltet');
  // Halt
  const halt=await zeit(p,T[1]-.5,()=>{const K=__T.KA();return K.ph===2&&K.lk===2&&K.pi>.9&&K.peds[K.th].hl>.9?1:0});
  const h=await p.evaluate(()=>{const K=__T.KA(),w=K.peds[K.th],TAU=Math.PI*2,d=((Math.PI/4+K.orb-w.a)%TAU+TAU)%TAU,fehl=Math.min(d,TAU-d);
    return{winkelfehler:+fehl.toFixed(4),pi:+K.pi.toFixed(2),saeule:w.pil.visible,ring:w.rgw.visible||w.rs>0,groesse:+w.h.scale.x.toFixed(2),andere:K.peds.filter(q=>!q.win).map(q=>+q.hl.toFixed(2)),dunkel:+K.dm.toFixed(2),
      funken:__T.BX().parts.filter(q=>q.u).length,wellen:__T.BX().parts.filter(q=>q.rg).length,licht:+__T.B3().lt.intensity.toFixed(2),ton:window.__snd.includes('bxlock')}});
  check(!!halt&&h.winkelfehler<.01,'Die Kamera hält genau vor dem Sockel mit dem Hauptgewinn',h);
  check(h.saeule&&h.ring&&h.funken>=3&&h.wellen>=1&&h.licht>1&&h.ton,'Beim Halt: Lichtsäule, Druckwelle, Funken, Licht auf dem Gewinn und ein Aufprall-Ton',h);
  check(h.groesse>1.3&&h.andere.every(x=>x<.2)&&h.dunkel>.8,'Der Hauptgewinn wächst und leuchtet, die übrigen Sockel werden dunkel',h);
  // Flug in die Kiste
  const fl=await zeit(p,T[2]-.1,()=>{const K=__T.KA();return K.ph===3&&K.sk===2?1:0});
  const f2=await p.evaluate(()=>{const K=__T.KA();return{weg:K.peds[K.th].h.visible===false,ton:window.__snd.includes('bxsuck'),pi:+K.pi.toFixed(2)}});
  check(!!fl&&f2.weg&&f2.ton,'Danach fliegt der Gewinn in die Kiste (Ton, Modell verschwindet) und die Kamera fährt zurück',f2);
  // Uhr wieder laufen lassen: die Zeit ist längst um, es geht zum ersten Gewinn
  await p.evaluate(()=>{window.__kaTs=null});
  const r=await wait(p,()=>__T.BX().ph==='rev'&&__T.BX().idx===0,15000);
  check(!!r,'Ist die Fahrt vorbei, kommt der erste Gewinn aus der Kiste');
  check(await p.evaluate(()=>!document.querySelector('#box').classList.contains('kalb')),'Die Kinoleisten fahren wieder weg');
  const weg=await wait(p,()=>{const K=__T.KA();return K.peds.length===0&&K.sw<.05&&Math.abs(K.orb)<.01&&K.pi<.05},30000);
  check(!!weg,'Danach versinken die Sockel und werden freigegeben, die Kamera steht wieder vorn');

  console.log('\n4 · Tippen überspringt die Rundfahrt, ohne Tippen geht es von selbst weiter');
  await p.evaluate(()=>{for(let i=0;i<20&&__T.BX().ph!=='sum';i++){__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()}});await wait(p,()=>__T.BX().ph==='sum',8000);
  await p.evaluate(()=>document.querySelector('#bxDone').click());await p.waitForTimeout(300);
  await p.evaluate(IT=>__T.openBox('b',IT),IT);await wait(p,()=>__T.BX().ph==='idle',8000);
  for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}
  await wait(p,()=>__T.BX().ph==='show',8000);await wait(p,()=>__T.KA().ts>.6,20000);
  await p.evaluate(()=>__T.bxTap());const r1=await wait(p,()=>__T.BX().ph==='rev'&&__T.BX().idx===0,4000);
  check(!!r1,'Ein Tipper während der Rundfahrt führt gleich zum ersten Gewinn');
  const weg1=await wait(p,()=>{const K=__T.KA();return K.peds.length===0&&K.sw<.05&&Math.abs(K.orb)<.01&&K.pi<.05},30000);
  check(!!weg1,'Auch nach dem Überspringen versinken die Sockel und die Kamera steht wieder vorn');
  await p.evaluate(()=>{for(let i=0;i<20&&__T.BX().ph!=='sum';i++){__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()}});await wait(p,()=>__T.BX().ph==='sum',8000);
  await p.evaluate(()=>document.querySelector('#bxDone').click());await p.waitForTimeout(300);
  await p.evaluate(IT=>__T.openBox('b',IT),IT);await wait(p,()=>__T.BX().ph==='idle',8000);
  for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}
  const z0=Date.now(),s2=await wait(p,()=>__T.BX().ph==='show',8000),r2=await wait(p,()=>__T.BX().ph==='rev',20000);
  check(!!s2&&!!r2&&Date.now()-z0>3500,'Blechkiste: Rundfahrt mit Halt (rund 4,5 Sekunden), danach von selbst der erste Gewinn',{ms:Date.now()-z0});

  console.log('\n5 · Schließen: Fernseher-Blende, alles wieder frei');
  await p.evaluate(()=>{for(let i=0;i<20&&__T.BX().ph!=='sum';i++){__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()}});await wait(p,()=>__T.BX().ph==='sum',8000);
  await p.evaluate(()=>document.querySelector('#bxDone').click());await p.waitForTimeout(80);
  const d=await p.evaluate(()=>{const w=document.querySelector('#bxWipe'),K=__T.KA();return{blende:!!w&&w.classList.contains('go'),klick:w?getComputedStyle(w).pointerEvents:'',arena:!!(K&&K.g),sockel:K?K.peds.length:-1}});
  check(d.blende&&d.klick==='none','Beim Schließen klappt das Bild zu einem Strich zusammen (fängt keine Klicks ab)',d);
  check(!d.arena&&d.sockel===0,'Arena und Sockel sind nach dem Schließen weg',d);
  const e=await p.evaluate(()=>({n:__T.gScene().children.length}));await p.waitForTimeout(600);
  check(e.n===n0,'Die Szene der Garage hat wieder genauso viele Teile wie vorher',{vorher:n0,nachher:e.n});
  check(await p.evaluate(()=>__T.GLK.ped.visible===true),'Der Drehteller der Garage ist wieder zu sehen');
  check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close();L.done()})().catch(e=>{check(false,'Test abgebrochen (mit 0.38: kein Hauptgewinn auf den Sockeln)',String(e&&e.message||e).slice(0,140));L.done()});
