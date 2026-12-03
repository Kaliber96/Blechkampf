// Rendert build/icon.svg zu PNGs und baut daraus icon.ico (PNG-komprimierte Einträge)
const {chromium}=require('playwright');const fs=require('fs'),path=require('path');const dir=process.argv[2];
(async()=>{const b=await chromium.launch();const svg=fs.readFileSync(path.join(dir,'icon.svg'),'utf8');const pngs={};
for(const n of[16,24,32,48,64,128,192,256,512]){const p=await b.newPage({viewport:{width:n,height:n}});await p.setContent(`<body style="margin:0;background:transparent">${svg.replace('<svg ','<svg width="'+n+'" height="'+n+'" ')}</body>`);pngs[n]=await p.screenshot({omitBackground:true});await p.close()}
await b.close();for(const n of[192,256,512])fs.writeFileSync(path.join(dir,`icon-${n}.png`),pngs[n]);
const sz=[16,24,32,48,64,128,256];const hdr=Buffer.alloc(6+16*sz.length);hdr.writeUInt16LE(0,0);hdr.writeUInt16LE(1,2);hdr.writeUInt16LE(sz.length,4);let off=hdr.length;
sz.forEach((n,i)=>{const o=6+16*i,d=pngs[n];hdr[o]=n===256?0:n;hdr[o+1]=n===256?0:n;hdr[o+2]=0;hdr[o+3]=0;hdr.writeUInt16LE(1,o+4);hdr.writeUInt16LE(32,o+6);hdr.writeUInt32LE(d.length,o+8);hdr.writeUInt32LE(off,o+12);off+=d.length});
fs.writeFileSync(path.join(dir,'icon.ico'),Buffer.concat([hdr,...sz.map(n=>pngs[n])]));console.log('ok')})();
