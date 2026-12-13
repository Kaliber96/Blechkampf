// Raketen aus Blender (seit 0.47): Datenblock #mdl3d (Schlüssel r), Form jeder der neun Raketen, Teamfarbe, Leuchtteile, Rückfall ohne Datenblock, Grafik-Programme, Speicher.
// Grenze: Wie es aussieht, prüft dieser Test nicht (dafür Fotos: tools/kisten/README.md, im Spiel `L.open({txs:2})`); auch nicht, wie flüssig es auf echten Handys läuft.
// Aufruf: node tests/raketenmodelle.js
const L=require('./lib.js');const{check,done}=L;
const PT=s=>s.replace('window.__T={','window.__T={RKM:{THREE,RK3:()=>RK3,mdl:t=>rk3Mdl(t),rocket:r=>rk3Rocket(r),mats:()=>rk3RMats(),RKRD:()=>RKRD,RKR:()=>RKR,RKSC:()=>RKSC,bx3Mdl:()=>bx3Mdl(),warm:()=>vorwaermen(scene),rkWarm:()=>rk3Warm(),progs:()=>renderer.info.programs.length,geos:()=>renderer.info.memory.geometries,scene:()=>scene},');
const SIN=s=>PT(s).replace(/<script type="text\/plain" id="mdl3d">[^<]*<\/script>\n/,''); // ohne Datenblock
const IDS=['spatz','hammer','schwarm','emp','titan','tarn','robo','inferno','magnet'];
const ZEIT=Date.now();
// Maße und Dreiecke aller Netze einer Rakete (läuft in der Seite)
const INFO=`((g,skip)=>{const T=__T.RKM.THREE;let netze=0,tri=0,ohneFarbe=0,kaputt=0,leucht=0,team=0,schatten=true;const B=new T.Box3();g.updateMatrixWorld(true);g.traverse(o=>{if(!o.isMesh||(skip&&skip.includes(o)))return;netze++;if(!o.castShadow)schatten=false;B.union(new T.Box3().setFromObject(o));const ge=o.geometry;tri+=(ge.index?ge.index.count:ge.attributes.position.count)/3;
    if(o.material.vertexColors&&!ge.attributes.color)ohneFarbe++;if(o.material.emissiveIntensity>1.5)leucht++;if(o.material.vertexColors&&o.material.color.getHex()!==0xffffff)team++;const a=ge.attributes.position.array;for(let i=0;i<a.length;i+=5)if(!isFinite(a[i]))kaputt++});
  const b=B,z=b.getSize(new T.Vector3());return{netze,schatten,dreiecke:Math.round(tri),ohneFarbe,kaputt,leucht,team,laenge:+z.z.toFixed(3),breite:+z.x.toFixed(3),hoehe:+z.y.toFixed(3),hinten:+b.min.z.toFixed(3),vorn:+b.max.z.toFixed(3)}})`;
(async()=>{
  console.log('\n1 · Datenblock #mdl3d');
  let t=await L.open({patch:PT});await L.toMenu(t);let p=t.p;await p.waitForTimeout(400);
  const d=await p.evaluate(()=>{const R=__T.RKM,M=R.bx3Mdl(),r=M&&M.r;if(!r)return null;const ids=R.RKR().map(x=>x.id);
    return{v:r.v,q:r.q,pal:r.pal,ids:Object.keys(r.k).sort().join(),spiel:ids.slice().sort().join(),oMitM:ids.filter(i=>!r.k[i]||!r.k[i].m).join(),kisten:Object.keys(M.k).join(),waffen:M.w?Object.keys(M.w.k).length:0}});
  check(!!d&&d.v===1&&d.ids===IDS.slice().sort().join()&&d.ids===d.spiel,'Alle neun Raketen stecken im Block, mit denselben Namen wie im Spiel',d);
  check(!!d&&d.oMitM===''&&d.pal.length>=8,'Jede Rakete hat ein bemaltes Netz, dazu die Farbliste',d&&d.oMitM);
  check(!!d&&d.kisten==='b,g,m,t'&&d.waffen===11,'Kisten und Waffen sind weiterhin da (der Block wurde nur erweitert)',d);
  const gr=require('fs').statSync(L.FILE).size;
  check(gr<5.9e6,'Die Spiel-Datei bleibt unter 5,9 MB (eine einzige Datei, ohne nachladen)',Math.round(gr/1e5)/10+' MB');

  console.log('\n2 · Jede Rakete: Form, Maße, Farben');
  const F=await p.evaluate(({INFO,IDS})=>{const R=__T.RKM,f=eval(INFO),D=R.RKRD(),out=[];
    for(let ty=0;ty<IDS.length;ty++){try{const m=R.mdl(ty);if(!m){out.push({id:IDS[ty],fehler:'kein Modell'});continue}
      const g=new R.THREE.Group();for(const k of['m','s','g'])if(m[k])g.add(new R.THREE.Mesh(m[k],R.mats()[k]));
      const i=f(g),rm=Math.max(...D[ty].p.map(q=>q[0]));out.push(Object.assign({id:IDS[ty],L:D[ty].L,rb:rm,fl:D[ty].fins.reduce((a,q)=>Math.max(a,q[3]),0),teile:Object.keys(m).filter(k=>m[k]).join('')},i))}catch(e){out.push({id:IDS[ty],fehler:String(e).slice(0,100)})}}return out},{INFO,IDS});
  check(F.every(x=>!x.fehler),'Alle neun Modelle bauen sich',F.filter(x=>x.fehler));
  check(F.every(x=>x.dreiecke>300&&x.dreiecke<2500),'Jede Rakete hat 300 bis 2.500 Dreiecke',F.map(x=>[x.id,x.dreiecke]));
  check(F.every(x=>x.ohneFarbe===0&&x.kaputt===0),'Kein Netz ohne Eckenfarbe (wäre schwarz) und keine kaputten Zahlen',F.filter(x=>x.ohneFarbe||x.kaputt));
  // Länge wie im Spiel (RKRD.L): Hinten bei −L/2 (Düse), Spitze bei +L/2, Fühler und Düsenlippe dürfen gut 10 cm überstehen
  check(F.every(x=>x.laenge>x.L*.97&&x.laenge<x.L+.2&&Math.abs(x.hinten+x.L/2)<.03),'Länge und Lage stimmen mit dem Spiel überein (Düse hinten, Spitze vorn, Mitte im Ursprung)',F.map(x=>[x.id,x.L,x.laenge,x.hinten]));
  check(F.every(x=>x.vorn>x.L/2-.03&&x.vorn<x.L/2+.16),'Die Spitze zeigt nach +z',F.map(x=>[x.id,x.vorn]));
  check(F.every(x=>x.breite>=x.rb*2*.95&&x.breite<=(x.rb+x.fl)*2.2+.1),'Breite passt zu Rumpf und Flossen (nicht dicker, nicht dünner als bisher)',F.map(x=>[x.id,x.rb,x.fl,x.breite]));
  const teile=Object.fromEntries(F.map(x=>[x.id,x.teile]));
  check(['spatz','hammer','schwarm','tarn','robo','magnet','titan'].every(i=>/s/.test(teile[i]))&&['emp','inferno','magnet'].every(i=>/g/.test(teile[i]))&&!/g/.test(teile.spatz),'Teamfarbe (s) und Leuchtteile (g) gibt es genau bei den Raketen, die sie im Spiel haben',teile);

  console.log('\n3 · Rakete im Spiel (rk3Rocket): Netze, Teamfarbe, Leuchtpunkte');
  const G=await p.evaluate(({INFO,IDS})=>{const R=__T.RKM,f=eval(INFO),out=[];
    for(let ty=0;ty<IDS.length;ty++)for(const c of[0,3]){const o=R.rocket({ty,s:c,id:-1}),i=f(o.g,[o.f1,o.f2]),sc=[];o.g.traverse(m=>{if(m.isMesh&&m.material.vertexColors&&m.material.color.getHex()!==0xffffff)sc.push(m.material.color.getHexString())});
      const want=new R.THREE.Color(R.RKSC()[c]).convertSRGBToLinear().getHexString();
      out.push({id:IDS[ty],c,netze:i.netze,leucht:i.leucht,teamOk:sc.length?sc[0]===want:null,ex:o.ex.length,fl:o.fl,gs:+o.gs.toFixed(2),schatten:i.schatten,davon:o.g.children.length});R.scene().remove(o.g)}return out},{INFO,IDS});
  check(G.every(x=>x.netze>=1&&x.netze<=3&&x.schatten),'Jede Rakete besteht aus 1 bis 3 Rumpf-Netzen (wenige Zeichenaufrufe, ohne die zwei Flammen) und wirft Schatten',G.filter(x=>x.netze>3||!x.schatten||x.netze<1));
  check(G.every(x=>x.teamOk!==false),'Das Teamfarben-Netz trägt die Farbe des Teams (Rot und Grün geprüft)',G.filter(x=>x.teamOk===false));
  check(G.filter(x=>x.c===0).every(x=>(x.id==='emp'||x.id==='inferno'||x.id==='magnet')===(x.leucht>0)),'Leuchtende Teile nur bei EMP, Inferno und Magnet',G.filter(x=>x.c===0).map(x=>[x.id,x.leucht]));
  check(G.filter(x=>x.c===0).every(x=>x.ex===(x.id==='emp'||x.id==='magnet'?1:x.id==='titan'?2:0)),'Leuchtpunkte (EMP, Magnet: einer, Titan: zwei) und Flamme sind wie vorher',G.filter(x=>x.c===0).map(x=>[x.id,x.ex]));

  console.log('\n4 · Grafik-Programme und Speicher');
  // Alle Materialien werden beim Vorübersetzen mit erfasst: Eine neue Rakete im Match darf kein neues Programm brauchen
  const P=await p.evaluate(({IDS})=>{const R=__T.RKM;R.rkWarm();R.warm();R.warm();const n0=R.progs(),g0=R.geos(),os=[]; // rkWarm = Vorübersetzen wie beim Matchstart; der zweite Durchgang fängt Nachladen im Hintergrundbild ab
    for(let ty=0;ty<IDS.length;ty++)for(const c of[1,4])os.push(R.rocket({ty,s:c,id:-1}));R.warm();const n1=R.progs(),g1=R.geos();
    for(let k=0;k<40;k++){const o=R.rocket({ty:k%9,s:k%6,id:-1});R.scene().remove(o.g)}R.warm();const g2=R.geos();for(const o of os)R.scene().remove(o.g);
    return{programmeVorher:n0,neu:n1-n0,geoNeu:g1-g0,geoMehr:g2-g1}},{IDS});
  check(P.neu===0,'Keine Rakete braucht mitten im Match ein neues Grafik-Programm',P);
  check(P.geoMehr===0,'40 weitere Raketen brauchen keinen weiteren Grafikspeicher (Formen werden geteilt)',P);
  await t.close();

  console.log('\n5 · Ohne Datenblock: die alte Form kommt zurück');
  t=await L.open({patch:SIN});await L.toMenu(t);p=t.p;await p.waitForTimeout(400);
  const S=await p.evaluate(({INFO,IDS})=>{const R=__T.RKM,f=eval(INFO),out=[];let fehler=null;
    try{for(let ty=0;ty<IDS.length;ty++){const o=R.rocket({ty,s:0,id:-1}),i=f(o.g,[o.f1,o.f2]);out.push({id:IDS[ty],netze:i.netze,dreiecke:i.dreiecke,laenge:i.laenge});R.scene().remove(o.g)}}catch(e){fehler=String(e).slice(0,100)}
    return{out,fehler,mdl:!!R.bx3Mdl(),mats:Object.keys(R.mats()).length,warm:(()=>{try{R.rkWarm();R.warm();return true}catch(e){return false}})()}},{INFO,IDS});
  check(!S.fehler&&S.out.length===9&&S.out.every(x=>x.netze===2&&x.dreiecke>100),'Alle neun Raketen bauen sich wie vor 0.47 (Drehkörper und Flossen, zwei Netze), ohne Fehler',S);
  check(S.warm&&S.mats===0,'Vorübersetzen klappt auch ohne Datenblock',S);
  check(!t.errs||t.errs.length===0,'Keine Fehlermeldung im Browser',t.errs);
  await t.close();
  console.log(`\nFertig in ${Math.round((Date.now()-ZEIT)/1000)} s`);
  done();
})().catch(e=>{console.error(e);process.exit(1)});
