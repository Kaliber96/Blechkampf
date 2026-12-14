// Liest Karten, Waffen und Tabellen aus dem Browser-Spiel (braucht Playwright wie die Spiel-Tests).
// Aufruf: node tools/daten-export.js <ziel.json>   danach: python3 tools/daten.py <ziel.json> <Version>
const L=require('../../tests/lib');const fs=require('fs');
const ACC='X:()=>({MAPS:MAPS.map(m=>({n:m.n,th:m.th,big:m.big|0,zmap:m.zmap|0,lobby:m.lobby|0,rmap:m.rmap|0,sz:m.sz||null,parts:m.parts.map(p=>[p.r[0],p.r[1],p.r[2],p.r[3],p.h0,p.h1]),floors:(m.floors||[]).map(f=>[f.r[0],f.r[1],f.r[2],f.r[3],f.h])})),WPN,ATT,ABIL,VEST,HELM,THEMES,HGT,RANKS,DIFF,COLS,TEAMC,BOTPOOL,HATS,SKINS:SKINS.map(s=>({n:s.n,g:s.g,bp:s.bp|0})),SKARM,ACH,W,H,BW,BH,xp:Array.from({length:101},(_,l)=>xpNeed(l)),base:base(),dc:dcWords(),ZDROP}),';
(async()=>{const t=await L.open({ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500}),'blechduell-opt':JSON.stringify({mode:'solo',nick:'T',gfx:'schnell'})},patch:s=>s.replace('window.__T={','window.__T={'+ACC)});
await L.toMenu(t);const d=await t.p.evaluate(()=>JSON.parse(JSON.stringify(__T.X(),(k,v)=>typeof v==='function'?undefined:v)));
fs.writeFileSync(process.argv[2]||'data.json',JSON.stringify(d));console.log(Object.keys(d).map(k=>k+':'+JSON.stringify(d[k]).length).join(' '));await t.close();process.exit(0)})().catch(e=>{console.error(e);process.exit(1)});
