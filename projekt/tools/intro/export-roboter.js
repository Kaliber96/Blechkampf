// Holt die Roboter aus dem Spiel (mkRobot) und schreibt sie als JSON für Blender: Teile, Formen, Farben, Bilder.
// Aufruf (aus projekt/): node tools/intro/export-roboter.js <Ausgabeordner>
const L=require('../../tests/lib.js');const fs=require('fs'),path=require('path');
const OUT=process.argv[2]||path.join(__dirname,'rob');fs.mkdirSync(OUT,{recursive:true});
const PT=s=>s.replace('window.__T={','window.__T={mkRobot,COLS,SKR,HTR,THREE,gSk,gHt,gPrev,CATL,WPN,SKN:()=>typeof SKINS!=="undefined"?SKINS:null,');
(async()=>{const t=await L.open({txs:2,vp:{width:960,height:540},patch:PT});const p=t.p;await p.waitForTimeout(2500);
  const info=await p.evaluate(()=>({cols:__T.COLS,skr:__T.SKR.length,htr:__T.HTR.length,wpn:__T.WPN.map(w=>w.m+':'+(w.n||'')).slice(0,12),skin:__T.gSk(),hat:__T.gHt(),prev:__T.gPrev('w')}));
  console.log(JSON.stringify(info).slice(0,900));
  const wl=process.argv[3]?JSON.parse(process.argv[3]):[{n:'a',col:0,sk:0,ht:0},{n:'b',col:1,sk:0,ht:0}];
  for(const w of wl){
    const d=await p.evaluate(w=>{const T=__T,THREE=T.THREE;
      const r=T.mkRobot(T.COLS[w.col],w.sk|0,w.ht|0,w.ws|0,w.wp);r.g.updateMatrixWorld(true);
      const nodes=[],geos=[],mats=[],map=new Map(),gm=new Map(),mm=new Map(),tex=[],tm=new Map();
      const texId=t=>{if(!t||!t.image)return -1;if(tm.has(t))return tm.get(t);let url=null;const im=t.image;try{const c=document.createElement('canvas');c.width=im.width||im.naturalWidth||64;c.height=im.height||im.naturalHeight||64;c.getContext('2d').drawImage(im,0,0);url=c.toDataURL('image/png')}catch(e){url=null}
        if(!url)return -1;tex.push({url,flipY:t.flipY,rep:[t.repeat.x,t.repeat.y],wrapS:t.wrapS,wrapT:t.wrapT});tm.set(t,tex.length-1);return tex.length-1};
      const matId=m=>{if(mm.has(m))return mm.get(m);const o={type:m.type,color:m.color?m.color.getHex():16777215,emissive:m.emissive?m.emissive.getHex():0,ei:m.emissiveIntensity==null?1:m.emissiveIntensity,rough:m.roughness==null?.5:m.roughness,metal:m.metalness==null?0:m.metalness,
          op:m.opacity==null?1:m.opacity,transp:!!m.transparent,map:texId(m.map),emap:texId(m.emissiveMap),side:m.side,tm:m.toneMapped!==false,blend:m.blending,vc:!!m.vertexColors,alphaTest:m.alphaTest||0};mats.push(o);mm.set(m,mats.length-1);return mats.length-1};
      const geoId=g=>{if(gm.has(g))return gm.get(g);const a=n=>g.attributes[n]?Array.from(g.attributes[n].array,v=>Math.round(v*10000)/10000):null;
        const o={pos:a('position'),nor:a('normal'),uv:a('uv'),col:g.attributes.color?Array.from(g.attributes.color.array,v=>Math.round(v*1000)/1000):null,colN:g.attributes.color?g.attributes.color.itemSize:0,idx:g.index?Array.from(g.index.array):null};geos.push(o);gm.set(g,geos.length-1);return geos.length-1};
      const walk=(o,par)=>{const i=nodes.length;map.set(o,i);const n={i,par,name:o.name||'',type:o.isMesh?'mesh':o.isPoints?'points':o.isSprite?'sprite':'group',vis:o.visible,pos:o.position.toArray(),q:o.quaternion.toArray(),sc:o.scale.toArray()};nodes.push(n);
        if(o.isMesh&&o.geometry&&o.material&&!Array.isArray(o.material)){n.geo=geoId(o.geometry);n.mat=matId(o.material)}else if(o.isMesh&&Array.isArray(o.material)){n.type='group'}
        for(const c of o.children)walk(c,i)};
      walk(r.g,-1);
      const parts={};for(const k of['upG','gun','armL','armR','fL','fR','ant','ball','hat','hr','face','kit'])if(r[k]&&map.has(r[k]))parts[k]=map.get(r[k]);
      const res={nodes,geos,mats,tex,parts,mz:r.mz,eye:r.eyeCol||null,name:w.n};return res},w);
    const f=path.join(OUT,w.n+'.json');fs.writeFileSync(f,JSON.stringify(d));
    console.log(w.n,'Knoten',d.nodes.length,'Formen',d.geos.length,'Stoffe',d.mats.length,'Bilder',d.tex.length,'Teile',JSON.stringify(d.parts),'KB',Math.round(fs.statSync(f).size/1024))}
  console.log('Fehler',t.errs.slice(0,3));await t.close();process.exit(0)})().catch(e=>{console.error(e);process.exit(1)});
