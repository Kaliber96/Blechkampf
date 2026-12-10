// Kisten und Sturmgewehr aus Blender (seit 0.42): Datenblock #mdl3d, Aufbau der vier Kisten, Waffenskins auf dem Gewehr, Rückfall ohne Datenblock, Speicher.
// Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos: tools/kisten/README.md); auch nicht, wie flüssig es auf echten Handys läuft.
// Aufruf: node tests/kistenmodelle.js
const L=require('./lib.js');const{check}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(100)}};
const PT=s=>s.replace('window.__T={','window.__T={THREE,bx3Init:()=>bx3Init(),bx3Crate:k=>bx3Crate(k,B3.GL),bx3Make:r=>bx3Make(r),bx3Mdl:()=>bx3Mdl(),wskMats:i=>wskMats(i),WSKD:()=>WSKD,B3:()=>B3,');
const SIN=s=>PT(s).replace(/<script type="text\/plain" id="mdl3d">[^<]*<\/script>\n/,''); // ohne Datenblock
// Tippt die Gewinne nacheinander weg (je Tipper ein Bild abwarten) und wartet auf die Übersicht
const durch=async(q,ms=60000)=>{const t0=Date.now();for(;;){if(await q.evaluate(()=>__T.BX().ph==='sum'))return true;if(Date.now()-t0>ms)return false;await q.evaluate(()=>{__T.BX().auf=true;__T.BX().rt=0;__T.bxTap()});await q.waitForTimeout(350)}};
const save=o=>({'blechduell-prog':JSON.stringify(Object.assign({tut:2,xp:500,coins:1000,gems:10},o)),'blechduell-opt':JSON.stringify({nick:'Test'})});
// Zählt Dreiecke, Netze und Eigenschaften einer Kiste oder eines Beutestücks (läuft in der Seite)
const INFO=`(g=>{let m=0,tri=0,vc=0,col=0;g.traverse(o=>{if(o.isMesh){m++;const ix=o.geometry.index;tri+=(ix?ix.count:o.geometry.attributes.position.count)/3;if(o.material.vertexColors)vc++;if(o.geometry.attributes.color)col++}});return{netze:m,dreiecke:Math.round(tri),mitEckenfarbe:vc,mitFarbfeld:col}})`;
const MAS={};
(async()=>{
  const t=await L.open({patch:PT,ls:save({})});await L.toMenu(t);await t.p.waitForTimeout(500);const p=t.p;
  await p.evaluate(()=>__T.bx3Init());

  console.log('\n1 · Datenblock #mdl3d');
  const d=await p.evaluate(()=>{const M=__T.bx3Mdl(),el=document.getElementById('mdl3d');return M?{k:Object.keys(M.k).join(),g:Object.keys(M.g).length,w:!!(M.w&&M.w.p&&M.w.p.length),rollen:M.w?M.w.p.map(x=>x.r).sort().join():'',leer:!el||el.textContent.length===0}:null});
  check(!!d&&d.k==='b,g,m,t'&&d.g>=5,'Die Daten der vier Kisten (Blech, Groß, Mega, Titan) sind da und lesbar',d);
  check(!!d&&d.w&&d.rollen==='body,dk,grip,hand,mag,metal,shell,stock,tip','Das Sturmgewehr steckt mit allen neun Teilen darin (Gehäuse, Handschutz, Schaft, Griff, Magazin, Metall, Mündung, Unterteil, dunkle Teile)',d&&d.rollen);
  check(!!d&&d.leer,'Der Block wird nach dem Lesen geleert (spart Arbeitsspeicher)');

  console.log('\n2 · Die vier Kisten kommen aus Blender');
  for(const k of['b','g','m','t']){
    const c=await p.evaluate(({k,INFO})=>{const TH=__T.THREE,c=__T.bx3Crate(k),f=eval(INFO),i=f(c.g),bs=()=>{c.g.updateMatrixWorld(true);return new TH.Box3().setFromObject(c.g).getSize(new TH.Vector3())},s=bs();
      const y0=c.lid.rotation.x;c.lid.rotation.x=-1.2;const h1=bs().y;c.lid.rotation.x=1.2;const h2=bs().y;c.lid.rotation.x=y0;
      return Object.assign(i,{breite:+s.x.toFixed(2),hoehe:+s.y.toFixed(2),tiefe:+s.z.toFixed(2),deckelHoch:+Math.max(h1,h2).toFixed(2),gem:!!c.gem,lid:c.lid.children.length})},{k,INFO});
    check(c.dreiecke>6000&&c.dreiecke<20000&&c.mitEckenfarbe>=12&&c.mitFarbfeld>=12,`Kiste ${k}: aus Blender (${c.dreiecke} Dreiecke, Schattierung in den Ecken)`,c);
    MAS[k]=c;
    check(c.lid>=2&&c.deckelHoch>c.hoehe+.03,`Kiste ${k}: Deckel hängt am Scharnier und klappt auf`,c);
    check((k==='m'||k==='t')===c.gem,`Kiste ${k}: Edelstein auf dem Deckel ${k==='m'||k==='t'?'(Mega, Titan)':'nur bei Mega und Titan'}`,c);
  }

  console.log('\n3 · Das Gewehr mit Waffenskins');
  const ids=await p.evaluate(()=>Object.keys(__T.WSKD()).map(Number));
  const w=await p.evaluate(({ids,INFO})=>{const f=eval(INFO),out={n:ids.length,schlecht:[],ohneSkin:null};
    for(const i of[0,...ids]){try{const m=__T.bx3Make({k:'i',t:'w',i}),x=f(m.g);
      if(i===0)out.ohneSkin=x;else if(x.netze<9||x.mitEckenfarbe<8)out.schlecht.push([i,x.netze,x.mitEckenfarbe]);m.free()}catch(e){out.schlecht.push([i,String(e).slice(0,60)])}}return out},{ids,INFO});
  check(w.n>=30&&w.schlecht.length===0,`Alle ${w.n} Waffenskins und das Gewehr ohne Skin lassen sich bauen (Netze, Ecken-Schattierung)`,w.schlecht.slice(0,4));
  check(w.ohneSkin&&w.ohneSkin.netze>=9&&w.ohneSkin.dreiecke>3000,'Das Gewehr hat die Blender-Form (über 3000 Dreiecke) – nicht das alte aus Quadern',w.ohneSkin);
  const s=await p.evaluate(()=>{const W=__T.wskMats(7),m=__T.bx3Make({k:'i',t:'w',i:7}),meshes=[];m.g.traverse(o=>{if(o.isMesh)meshes.push(o)});
    const mp=meshes.filter(o=>o.material.map&&o.material.map===W.P.map),eigene=meshes.filter(o=>o.material!==W.P&&o.material!==W.S&&o.material!==W.T);
    const r={muster:mp.length,original:W.P.vertexColors===true||W.S.vertexColors===true||W.T.vertexColors===true,zweit:meshes.some(o=>o.material.color.equals(W.S.color)),metall:meshes.some(o=>o.material.color.equals(W.T.color)),kopien:eigene.length===meshes.length};
    m.free();return r});
  check(s.muster>=3&&s.kopien,'Gehäuse, Handschutz und Schaft tragen das Muster des Skins (Kopie des Materials, gleiche Bilddatei)',s);
  check(!s.original,'Die Skin-Materialien der Waffe im Spiel bleiben unverändert (keine Ecken-Schattierung, sonst wären Waffen im Match schwarz)',s);
  check(s.zweit&&s.metall,'Griff und Magazin haben die Zweitfarbe, Lauf und Mündung die Metallfarbe des Skins',s);
  // Bewegte Skins: Leuchten der Kopie folgt dem Original
  const an=await p.evaluate(()=>{const id=Object.keys(__T.WSKD()).find(i=>{const a=__T.WSKD()[i].an;return a&&a!=='flow'&&a!=='holo'});if(!id)return null;const W=__T.wskMats(+id),m=__T.bx3Make({k:'i',t:'w',i:+id});
    W.P.emissiveIntensity=3.3;m.anim(0,0);let ok=false;m.g.traverse(o=>{if(o.isMesh&&o.material!==W.P&&o.material.map===W.P.map&&Math.abs(o.material.emissiveIntensity-3.3)<1e-6)ok=true});m.free();return{id:+id,an:__T.WSKD()[id].an,ok}});
  check(!!an&&an.ok,'Bewegte Waffenskins leuchten und flackern auch auf der Kopie',an);
  // Speicher: gemeinsame Formen bleiben, eigene Materialien werden frei gegeben
  const sp=await p.evaluate(()=>{const a=__T.bx3Make({k:'i',t:'w',i:7}),b=__T.bx3Make({k:'i',t:'w',i:7}),ga=[],gb=[],mats=[];a.g.traverse(o=>{if(o.isMesh)ga.push(o.geometry)});b.g.traverse(o=>{if(o.isMesh)gb.push(o.geometry)});
    const gleich=ga.filter(x=>gb.includes(x)).length;let dg=0,dm=0;for(const x of ga)x.addEventListener('dispose',()=>dg++);a.g.traverse(o=>{if(o.isMesh&&o.material.vertexColors&&mats.indexOf(o.material)<0){mats.push(o.material);o.material.addEventListener('dispose',()=>dm++)}});
    a.free();b.free();return{gleich,formen:ga.length,formenFrei:dg,materialien:mats.length,materialienFrei:dm}});
  check(sp.gleich>=8&&sp.formenFrei===0,'Zwei Gewehre teilen sich ihre Formen, beim Aufräumen werden sie nicht gelöscht',sp);
  check(sp.materialien>=3&&sp.materialienFrei===sp.materialien,'Die eigenen Materialien eines Gewehrs werden beim Aufräumen frei gegeben',sp);
  check(t.errs.length===0,'keine Fehler',t.errs.slice(0,3));await t.close();

  console.log('\n4 · Alle vier Kisten öffnen sich in der Kisten-Animation, auch mit Waffenskin');
  {const t2=await L.open({patch:PT,ls:save({})});await L.toMenu(t2);await t2.p.waitForTimeout(500);const q=t2.p;
   const IT=[{k:'i',t:'w',i:7},{k:'c',v:300},{k:'i',t:'w',i:34}];
   for(const k of['b','g','m','t']){
     await q.evaluate(({k,IT})=>__T.openBox(k,IT),{k,IT});const idle=await wait(q,()=>__T.BX().ph==='idle',20000);
     for(let i=0;i<3;i++){await q.evaluate(()=>__T.bxTap());await q.waitForTimeout(300)}
     await wait(q,()=>__T.BX().ph==='show',20000);
     const st=await q.evaluate(()=>{const B=__T.B3();return{kiste:!!(B.a&&B.a.g&&B.a.g.parent)}});
     const sum=await durch(q);
     check(!!idle&&!!sum&&st.kiste,`Kiste ${k}: öffnet sich, zeigt die Gewinne bis zur Übersicht`,{idle:!!idle,sum:!!sum,st});
     await q.evaluate(()=>document.querySelector('#bxDone').click());await q.waitForTimeout(700)}
   check(t2.errs.length===0,'keine Fehler beim Öffnen',t2.errs.slice(0,3));await t2.close()}

  console.log('\n5 · Ohne Datenblock: Rückfall auf die Quader-Kisten und das alte Gewehr');
  {const t3=await L.open({patch:SIN,ls:save({})});await L.toMenu(t3);await t3.p.waitForTimeout(500);const q=t3.p;await q.evaluate(()=>__T.bx3Init());
   const r=await q.evaluate(({INFO})=>{const f=eval(INFO),o={mdl:__T.bx3Mdl()===false,kisten:{}};for(const k of['b','g','m','t']){const c=__T.bx3Crate(k),i=f(c.g);c.g.updateMatrixWorld(true);const z=new __T.THREE.Box3().setFromObject(c.g).getSize(new __T.THREE.Vector3());o.kisten[k]={netze:i.netze,ecken:i.mitEckenfarbe,lid:!!c.lid,b:z.x,h:z.y,t:z.z}}
     const m=__T.bx3Make({k:'i',t:'w',i:7}),x=f(m.g);o.gewehr={netze:x.netze,ecken:x.mitEckenfarbe,dreiecke:x.dreiecke};m.free();return o},{INFO});
   check(r.mdl,'Ohne Block meldet das Spiel „keine Modelle“ (kein Fehler)',r);
   check(['b','g','m','t'].every(k=>{const a=MAS[k],o=r.kisten[k];return a&&Math.abs(a.breite/o.b-1)<.3&&Math.abs(a.tiefe/o.t-1)<.3&&Math.abs(a.hoehe/o.h-1)<.3}),'Die Blender-Kisten sind so groß wie die Quader-Kisten (Breite, Tiefe, Höhe höchstens 30 % Unterschied; Griffe und Beschläge zählen mit)',{blender:MAS,quader:r.kisten});
   check(['b','g','m','t'].every(k=>r.kisten[k].netze>10&&r.kisten[k].ecken===0&&r.kisten[k].lid),'Alle vier Kisten bauen sich dann wie früher aus Quadern, Deckel klappt weiter',r.kisten);
   check(r.gewehr.netze>5&&r.gewehr.ecken===0&&r.gewehr.dreiecke<1500,'Das Gewehr der Waffenskins kommt dann aus dem alten Baukasten',r.gewehr);
   await q.evaluate(()=>__T.openBox('g',[{k:'i',t:'w',i:7},{k:'c',v:300}]));const idle=await wait(q,()=>__T.BX().ph==='idle',20000);
   for(let i=0;i<3;i++){await q.evaluate(()=>__T.bxTap());await q.waitForTimeout(300)}
   const sum=await durch(q);
   check(!!idle&&!!sum,'Auch ohne Blender-Daten lässt sich eine Kiste öffnen',{idle:!!idle,sum:!!sum});
   check(t3.errs.length===0,'keine Fehler im Rückfall',t3.errs.slice(0,3));await t3.close()}
  L.done()})().catch(e=>{check(false,'Test abgebrochen',String(e&&e.stack||e).slice(0,300));L.done()});
