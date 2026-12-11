// Kisten (seit 0.42) und alle elf Waffen (seit 0.43) aus Blender: Datenblock #mdl3d, Aufbau der vier Kisten, jede Waffe mit Aufsätzen und Waffenskins, Rückfall ohne Datenblock, Speicher.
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
  const IDS=['ak','blaster','deagle','jagd','lmg','m4','pistol','rpg','shotgun','smg','sniper'];
  const d=await p.evaluate(()=>{const M=__T.bx3Mdl(),el=document.getElementById('mdl3d'),w=M&&M.w&&M.w.k;return M?{k:Object.keys(M.k).join(),g:Object.keys(M.g).length,v:M.w&&M.w.v,waffen:w?Object.keys(w).sort().join():'',
    ohneTeile:w?Object.keys(w).filter(i=>!w[i].p||w[i].p.length<4||!w[i].p.some(x=>x.r==='shell')).join():'?',akRollen:w&&w.ak?[...new Set(w.ak.p.map(x=>x.r))].sort().join():'',leer:!el||el.textContent.length===0}:null});
  check(!!d&&d.k==='b,g,m,t'&&d.g>=5,'Die Daten der vier Kisten (Blech, Groß, Mega, Titan) sind da und lesbar',d);
  check(!!d&&d.v===2&&d.waffen===IDS.join(),'Alle elf Waffen stecken im Block (Blaster, Glock, MP5, Pump, AK, M4, Deagle, Scharfschütze, LMG, Raketenwerfer, Jagdgewehr)',d);
  check(!!d&&d.ohneTeile==='','Jede Waffe hat mehrere Teile und ein Gehäuse',d&&d.ohneTeile);
  check(!!d&&['body','dk','grip','hand','mag','metal','shell','stock','tip'].every(r=>d.akRollen.split(',').includes(r)),'Das Sturmgewehr hat alle Rollen (Gehäuse, Handschutz, Schaft, Griff, Magazin, Metall, Mündung, Unterteil, dunkle Teile)',d&&d.akRollen);
  check(!!d&&d.leer,'Der Block wird nach dem Lesen geleert (spart Arbeitsspeicher)');
  const gr=require('fs').statSync(L.FILE).size;
  check(gr<5.6e6,'Die Spiel-Datei bleibt unter 5,6 MB (eine einzige Datei, ohne nachladen)',Math.round(gr/1e5)/10+' MB');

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

  console.log('\n3 · Alle elf Waffen: Form, Aufsätze, Waffenskins, Speicher');
  const ALLE=await p.evaluate(()=>__T.sk.WPN.map(w=>w.m));
  check(ALLE.length===11&&IDS.every(i=>ALLE.includes(i)),'Das Spiel kennt dieselben elf Waffen',ALLE);
  const stat=`(m=>{const T=__T.THREE;let netze=0,tri=0,ohneFarbe=0,kaputt=0;m.g.traverse(o=>{if(!o.isMesh)return;netze++;const g=o.geometry;tri+=(g.index?g.index.count:g.attributes.position.count)/3;
      if(o.material.vertexColors&&!g.attributes.color)ohneFarbe++;const a=g.attributes.position.array;for(let i=0;i<a.length;i+=7)if(!isFinite(a[i]))kaputt++});
    const b=new T.Box3().setFromObject(m.g),z=b.getSize(new T.Vector3());return{netze,dreiecke:Math.round(tri),ohneFarbe,kaputt,laenge:+z.z.toFixed(3),hoehe:+z.y.toFixed(3),vorn:+b.min.z.toFixed(3),blender:!!m.bl}})`;
  const wf=await p.evaluate(({ALLE,stat})=>{const f=eval(stat),K=__T.sk,out=[];
    for(const mk of ALLE){try{const lo=f(K.wpnModel(mk,[0,0,0,0],K.COLS[0],0)),hi=f(K.wpnModel(mk,[0,0,0,0],K.COLS[0],1));out.push({mk,lo,hi})}catch(e){out.push({mk,fehler:String(e).slice(0,80)})}}return out},{ALLE,stat});
  check(wf.every(x=>!x.fehler),'Jede Waffe baut sich (nah und fern)',wf.filter(x=>x.fehler));
  check(wf.every(x=>x.hi&&x.hi.blender&&x.hi.dreiecke>1000&&x.hi.dreiecke<6500&&x.hi.netze>=7&&x.hi.netze<=16),'Jede Waffe hat die Blender-Form (1000 bis 6500 Dreiecke, 7 bis 16 Netze – wenige Zeichenaufrufe)',wf.map(x=>[x.mk,x.hi&&x.hi.dreiecke,x.hi&&x.hi.netze]));
  check(wf.every(x=>x.hi&&x.hi.ohneFarbe===0&&x.hi.kaputt===0&&x.lo.ohneFarbe===0&&x.lo.kaputt===0),'Keine Waffe hat Teile ohne Ecken-Schattierung (die wären schwarz) oder kaputte Zahlen',wf.filter(x=>x.hi&&(x.hi.ohneFarbe||x.hi.kaputt||x.lo.ohneFarbe||x.lo.kaputt)));
  check(wf.every(x=>x.lo&&x.lo.dreiecke<=x.hi.dreiecke&&x.lo.netze<=x.hi.netze),'Aus der Ferne (Roboter in der Hand) haben die Waffen nicht mehr Dreiecke als nah (feine Teile nur nah)',wf.map(x=>[x.mk,x.lo&&x.lo.dreiecke,x.hi&&x.hi.dreiecke]));
  check(wf.every(x=>x.hi&&x.hi.laenge>.25&&x.hi.laenge<1.3&&x.hi.vorn<-.12),'Maße passen: Länge 0,25 bis 1,3 m, Lauf zeigt nach vorn',wf.map(x=>[x.mk,x.hi&&x.hi.laenge,x.hi&&x.hi.vorn]));
  // Aufsätze: Visier, Mündung, Magazin, Griff – jeder baut sich, nichts ohne Farbfeld, Teile kommen dazu
  const au=await p.evaluate(({ALLE,stat})=>{const f=eval(stat),K=__T.sk,bad=[],mehr=[];
    for(const mk of ALLE){if(mk==='blaster')continue;const base=f(K.wpnModel(mk,[0,0,0,0],K.COLS[0],1)); // der Blaster hat keine Aufsätze (wie bisher)
      for(let slot=0;slot<4;slot++)for(let v=1;v<=3;v++){if(slot===0&&v>2)continue;const att=[0,0,0,0];att[slot]=v;try{const x=f(K.wpnModel(mk,att,K.COLS[0],1));if(x.ohneFarbe||x.kaputt)bad.push([mk,slot,v,'Farbe']);if(slot===1&&v===3&&x.netze<=base.netze)bad.push([mk,slot,v,'kein Teil dazu']);if(slot===1&&v===1&&x.laenge<=base.laenge)bad.push([mk,slot,v,'Lauf nicht länger']);mehr.push(x.netze-base.netze)}catch(e){bad.push([mk,slot,v,String(e).slice(0,50)])}}}
    return{bad,n:mehr.length}},{ALLE,stat});
  check(au.bad.length===0&&au.n>100,`Alle Aufsätze (${au.n} Fälle) bauen sich auf den zehn Waffen mit Aufsätzen (nicht beim Blaster); Schalldämpfer bringt ein Teil dazu, langer Lauf macht länger`,au.bad.slice(0,5));
  // Waffenskins auf jeder Waffe: Muster auf Gehäuse, Handschutz, Schaft; Griff und Magazin Zweitfarbe; Lauf Metallfarbe
  const ids=await p.evaluate(()=>Object.keys(__T.WSKD()).map(Number));
  const sk=await p.evaluate(({ALLE,ids})=>{const K=__T.sk,bad=[],mats=new Set();
    for(const mk of ALLE)for(const id of ids){try{const m=K.wpnModel(mk,[0,0,0,0],K.COLS[0],1),W=__T.wskMats(id);K.wskApply(m,id);const P=m.shell.material;
      if(!P.map||P.map!==W.P.map||!P.vertexColors||(P.userData&&P.userData.src)!==W.P)bad.push([mk,id,'Muster']);mats.add(P.uuid);
      let mp=0;m.g.traverse(o=>{if(o.isMesh&&o.material.map&&o.material.map===W.P.map)mp++});if(mp<(mk==='ak'?3:1))bad.push([mk,id,'Muster auf nur '+mp+' Teil'])}catch(e){bad.push([mk,id,String(e).slice(0,50)])}}
    return{bad,mats:mats.size,ids:ids.length}},{ALLE,ids});
  check(ids.length>=30&&sk.bad.length===0,`Alle ${ids.length} Waffenskins passen auf alle elf Waffen (Muster, Ecken-Schattierung, Kopie des Skin-Materials)`,sk.bad.slice(0,5));
  check(sk.mats===ids.length,'Jeder Waffenskin hat sein eigenes Muster-Material (je Skin eine Kopie, auf allen Waffen geteilt)',sk.mats);
  const s=await p.evaluate(()=>{const K=__T.sk,W=__T.wskMats(7),m=K.wpnModel('ak',[0,0,0,0],K.COLS[0],1);K.wskApply(m,7);const meshes=[];m.g.traverse(o=>{if(o.isMesh)meshes.push(o)});
    return{original:W.P.vertexColors===true||W.S.vertexColors===true||W.T.vertexColors===true,zweit:meshes.some(o=>o.material.color.equals(W.S.color)),metall:meshes.some(o=>o.material.color.equals(W.T.color))}});
  check(!s.original,'Die Skin-Materialien im Spiel bleiben unverändert (ohne Ecken-Schattierung – sonst wären Teile, die keine haben, schwarz)',s);
  check(s.zweit&&s.metall,'Griff und Magazin haben die Zweitfarbe, Lauf und Mündung die Metallfarbe des Skins',s);
  // Bewegte Skins: Leuchten der Kopie folgt dem Original
  const an=await p.evaluate(()=>{const K=__T.sk,id=Object.keys(__T.WSKD()).find(i=>{const a=__T.WSKD()[i].an;return a==='pulse'||a==='flick'||a==='blink'||a==='twinkle'});if(!id)return null;const W=__T.wskMats(+id),m=K.wpnModel('ak',[0,0,0,0],K.COLS[0],1);K.wskApply(m,+id);
    const w=new Set();for(const t of[.3,.9,1.7,2.6]){K.animateWsk(t);w.add(+m.shell.material.emissiveIntensity.toFixed(3));if(Math.abs(m.shell.material.emissiveIntensity-W.P.emissiveIntensity)>1e-6)return{id:+id,ok:false}}return{id:+id,an:__T.WSKD()[id].an,ok:w.size>=2}});
  check(!!an&&an.ok,'Bewegte Waffenskins leuchten und flackern auch auf der Kopie, die die Waffe trägt',an);
  // Beutestück in der Kisten-Animation: alle Skins auf dem Gewehr
  const w=await p.evaluate(({ids,stat})=>{const f=eval(stat),out={n:ids.length,schlecht:[],ohneSkin:null};
    for(const i of[0,...ids]){try{const m=__T.bx3Make({k:'i',t:'w',i}),x=f(m);
      if(i===0)out.ohneSkin=x;else if(x.netze<9||x.ohneFarbe)out.schlecht.push([i,x.netze,x.ohneFarbe]);m.free()}catch(e){out.schlecht.push([i,String(e).slice(0,60)])}}return out},{ids,stat});
  check(w.n>=30&&w.schlecht.length===0,`Alle ${w.n} Waffenskins und das Gewehr ohne Skin lassen sich als Beutestück bauen`,w.schlecht.slice(0,4));
  // Speicher: gemeinsame Formen und Materialien bleiben beim Aufräumen erhalten
  const sp=await p.evaluate(()=>{const K=__T.sk,mk=()=>{const m=K.wpnModel('m4',[0,0,0,0],K.COLS[0],1);K.wskApply(m,7);return m},a=mk(),b=mk(),ga=[],gb=[],ms=new Set();a.g.traverse(o=>{if(o.isMesh){ga.push(o.geometry);ms.add(o.material)}});b.g.traverse(o=>{if(o.isMesh)gb.push(o.geometry)});
    const gleich=ga.filter(x=>gb.includes(x)).length;let dg=0,dm=0;for(const x of ga)x.addEventListener('dispose',()=>dg++);for(const m of ms)m.addEventListener('dispose',()=>dm++);
    const mk2=__T.bx3Make({k:'i',t:'w',i:7});mk2.free();return{gleich,formen:ga.length,formenFrei:dg,materialienFrei:dm}});
  check(sp.gleich>=8&&sp.formenFrei===0,'Zwei gleiche Waffen teilen sich ihre Formen; sie werden beim Aufräumen eines Beutestücks nicht gelöscht',sp);
  check(sp.materialienFrei===0,'Die Skin-Materialien bleiben beim Aufräumen eines Beutestücks erhalten (sie gehören dem Spiel, nicht der Kiste)',sp);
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
     const m=__T.bx3Make({k:'i',t:'w',i:7}),x=f(m.g);o.gewehr={netze:x.netze,ecken:x.mitEckenfarbe,dreiecke:x.dreiecke};m.free();
     o.waffen=__T.sk.WPN.map(w=>{try{const q=__T.sk.wpnModel(w.m,[0,0,0,0],__T.sk.COLS[0],1);__T.sk.wskApply(q,7);return!q.bl&&!!q.g&&!!q.shell}catch(e){return String(e).slice(0,50)}});return o},{INFO});
   check(r.mdl,'Ohne Block meldet das Spiel „keine Modelle“ (kein Fehler)',r);
   check(['b','g','m','t'].every(k=>{const a=MAS[k],o=r.kisten[k];return a&&Math.abs(a.breite/o.b-1)<.3&&Math.abs(a.tiefe/o.t-1)<.3&&Math.abs(a.hoehe/o.h-1)<.3}),'Die Blender-Kisten sind so groß wie die Quader-Kisten (Breite, Tiefe, Höhe höchstens 30 % Unterschied; Griffe und Beschläge zählen mit)',{blender:MAS,quader:r.kisten});
   check(['b','g','m','t'].every(k=>r.kisten[k].netze>10&&r.kisten[k].ecken===0&&r.kisten[k].lid),'Alle vier Kisten bauen sich dann wie früher aus Quadern, Deckel klappt weiter',r.kisten);
   check(r.gewehr.netze>5&&r.gewehr.ecken===0&&r.gewehr.dreiecke<1500,'Das Gewehr der Waffenskins kommt dann aus dem alten Baukasten',r.gewehr);
   check(r.waffen.length===11&&r.waffen.every(x=>x===true),'Alle elf Waffen bauen sich ohne Block aus dem alten Baukasten (auch mit Waffenskin)',r.waffen);
   await q.evaluate(()=>__T.openBox('g',[{k:'i',t:'w',i:7},{k:'c',v:300}]));const idle=await wait(q,()=>__T.BX().ph==='idle',20000);
   for(let i=0;i<3;i++){await q.evaluate(()=>__T.bxTap());await q.waitForTimeout(300)}
   const sum=await durch(q);
   check(!!idle&&!!sum,'Auch ohne Blender-Daten lässt sich eine Kiste öffnen',{idle:!!idle,sum:!!sum});
   check(t3.errs.length===0,'keine Fehler im Rückfall',t3.errs.slice(0,3));await t3.close()}
  L.done()})().catch(e=>{check(false,'Test abgebrochen',String(e&&e.stack||e).slice(0,300));L.done()});
