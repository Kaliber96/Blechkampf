// Baut die eigene Website nach dist/website: Launcher-Seite, alle Spiele, Spiele-Liste (spiele.json) für den Windows-Launcher.
// Den Inhalt von dist/website so, wie er ist, auf den Webspace laden (HTTPS nötig). Einstellungen: website.json
const {baueWebsite}=require('./site.js');const fs=require('fs'),path=require('path');
const r=baueWebsite();let n=0,b=0;(function z(d){for(const f of fs.readdirSync(d,{withFileTypes:true})){const p=path.join(d,f.name);if(f.isDirectory())z(p);else{n++;b+=fs.statSync(p).size}}})(r.ziel);
console.log(`dist/website bereit: ${n} Dateien, ${(b/1048576).toFixed(1)} MB`);
for(const g of r.liste.spiele)console.log(`  ${g.name} ${g.version}`);
console.log(r.liste.launcher.windows?`  Windows-Launcher ${r.liste.launcher.version}: ${r.liste.launcher.windows.datei}`:'  Windows-Launcher: noch nicht gebaut (npm run build:launcher), wird deshalb nicht angeboten');
