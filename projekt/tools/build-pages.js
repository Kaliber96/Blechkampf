// Baut die Website und legt sie in den Hauptordner des Repositorys (eine Ebene über diesem Projektordner).
// Von dort veröffentlicht GitHub Pages sie. Danach: Änderungen committen und pushen – Browser, Handy-App und
// Windows-Launcher holen sich die neue Fassung dann von selbst.
'use strict';
const fs=require('fs'),path=require('path');const {baueWebsite,config,setupName,R}=require('./site.js');
const W=path.join(R,'..');
// Was im Hauptordner neben der Website liegen bleibt
const BLEIBT=new Set(['.git','.gitignore','.gitattributes','README.md','CLAUDE.md',path.basename(R)]);
// Was zur Website gehört und deshalb ersetzt werden darf (auch wenn eine neue Fassung es nicht mehr enthält)
const SEITE=['index.html','404.html','seite.css','seite.js','spiele.json','sw.js','manifest.webmanifest','icon-192.png','icon-512.png','LIZENZEN.txt','.nojekyll','schrift','spiele','downloads'];
if(!fs.existsSync(path.join(W,'.git')))throw new Error('Der Ordner über dem Projekt ist kein Git-Repository: '+W);
const c=config();if(!c.url)throw new Error('website.json: url fehlt');
// Windows-Launcher: frisch gebaut aus dist/, sonst der schon veröffentlichte derselben Version
const name=setupName(c),neu=path.join(R,'dist',name),alt=path.join(W,'downloads',name);
const setup=fs.existsSync(neu)?neu:fs.existsSync(alt)?alt:null;
const r=baueWebsite({setup});
const inhalt=fs.readdirSync(r.ziel);
for(const n of inhalt)if(BLEIBT.has(n))throw new Error('Die Website enthält einen Namen, der im Hauptordner geschützt ist: '+n);
for(const n of new Set([...SEITE,...inhalt]))fs.rmSync(path.join(W,n),{recursive:true,force:true});
for(const n of inhalt)fs.cpSync(path.join(r.ziel,n),path.join(W,n),{recursive:true});
const fremd=fs.readdirSync(W).filter(n=>!BLEIBT.has(n)&&!inhalt.includes(n));
console.log('Website liegt im Hauptordner des Repositorys: '+c.url);
for(const g of r.liste.spiele)console.log(`  ${g.name} ${g.version}`);
console.log(r.liste.launcher.windows?`  Windows-Launcher ${r.liste.launcher.version}: ${r.liste.launcher.windows.datei}${setup===alt?' (unverändert übernommen)':''}`:'  Windows-Launcher: nicht gebaut, wird nicht angeboten');
if(fremd.length)console.log('  Hinweis – gehört weder zur Website noch zum Projekt und bleibt unberührt: '+fremd.join(', '));
