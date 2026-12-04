// Gemeinsame Bausteine für die Website (tools/build-site.js) und den Windows-Launcher (tools/prepare-launcher.js).
// Einstellungen: website.json (Name, Adresse der Website, Liste der Spiele).
'use strict';
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const {gueltig,bauId}=require('../launcher/manifest.js');
const R=path.join(__dirname,'..');
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const slug=s=>String(s).normalize('NFKD').replace(/[^A-Za-z0-9]+/g,'-').replace(/^-+|-+$/g,'')||'Launcher';
const schreibe=(f,d)=>{fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,d)};

function config(){const c=JSON.parse(fs.readFileSync(path.join(R,'website.json'),'utf8'));
  if(typeof c.name!=='string'||!c.name.trim())throw new Error('website.json: name fehlt');
  c.kurz=c.kurz||c.name;c.url=String(c.url||'').trim();c.autor=String(c.autor||'').trim();
  // kennung: Ordner- und Registry-Name unter Windows – nach der ersten Veröffentlichung nicht mehr ändern
  if(!/^[A-Za-z][A-Za-z0-9]{2,39}$/.test(c.kennung||''))throw new Error('website.json: kennung fehlt oder ist ungültig (nur Buchstaben und Ziffern)');
  if(c.url){if(!/^https:\/\/[^\s]+$/.test(c.url))throw new Error('website.json: url muss mit https:// beginnen');if(!c.url.endsWith('/'))c.url+='/'}
  if(!Array.isArray(c.spiele)||!c.spiele.length)throw new Error('website.json: keine Spiele eingetragen');
  for(const g of c.spiele)if(!/^[a-z0-9][a-z0-9-]{0,39}$/.test(g.id||''))throw new Error('website.json: ungültige Kennung '+g.id);
  return c}
const launcherVersion=()=>require('../launcher/package.json').version;
const setupName=c=>`${slug(c.name)}-Setup-${launcherVersion()}.exe`;

// Die beiden Schriften stecken schon im Spiel – von dort übernehmen, damit Seite und Spiel gleich aussehen
function schriften(){const s=fs.readFileSync(path.join(R,'Blechduell.html'),'utf8'),r={};
  for(const n of['Bungee','Rubik']){const m=s.match(new RegExp('@font-face\\{font-family:'+n+';[^}]*?url\\(data:font/woff2;base64,([A-Za-z0-9+/=]+)\\)'));if(!m)throw new Error('Schrift '+n+' nicht gefunden');r[n.toLowerCase()+'.woff2']=Buffer.from(m[1],'base64')}
  return r}

// Spielseite für die Website: App-Angaben, Rücksprung zur Übersicht, Offline-Speicher. Dieselbe Datei lädt auch der Windows-Launcher.
function spielSeite(html){const m=html.match(/<title>[^<]*<\/title>/);if(!m)throw new Error('Titel nicht gefunden');
  html=html.replace(m[0],m[0]+'\n<link rel="manifest" href="manifest.webmanifest">\n<link rel="icon" type="image/png" href="icon-192.png">\n<script>window.bdHome=function(){location.href="../../index.html"}</script>');
  const i=html.lastIndexOf('</body>');if(i<0)throw new Error('Seitenende nicht gefunden');
  return html.slice(0,i)+"<script>if('serviceWorker' in navigator&&(location.protocol==='https:'||location.hostname==='localhost'||location.hostname==='127.0.0.1'))addEventListener('load',()=>navigator.serviceWorker.register('../../sw.js',{updateViaCache:'none'}).catch(()=>{}))</script>\n"+html.slice(i)}

// Alle Spiele aus website.json einlesen. Für Tests: opts.patch(id,html) und opts.version ändern Inhalt bzw. Versionsnummer, opts.config(c) die Einstellungen.
function spiele(c,opts={}){return c.spiele.map(g=>{let html=fs.readFileSync(path.resolve(R,g.quelle),'utf8');if(opts.patch)html=opts.patch(g.id,html);
  const version=g.version==='package.json'?(opts.version||require('../package.json').version):g.version;
  const dateien=[{pfad:'index.html',buf:Buffer.from(spielSeite(html),'utf8')}];let bild;
  if(g.bild){bild='kachel'+path.extname(g.bild).toLowerCase();dateien.push({pfad:bild,buf:fs.readFileSync(path.resolve(R,g.bild))})}
  const eintrag={id:g.id,name:g.name,version,text:g.text||{},tags:g.tags||{},pfad:`spiele/${g.id}/`,start:'index.html',dateien:dateien.map(f=>({pfad:f.pfad,sha256:sha(f.buf),groesse:f.buf.length}))};
  if(bild)eintrag.bild=bild;return{eintrag,dateien}})}

function seite(c,ziel,liste){const W=path.join(R,'website');
  let h=fs.readFileSync(path.join(W,'index.html'),'utf8').replace(/%%NAME%%/g,esc(c.name)).replace(/%%KURZ%%/g,esc(c.kurz)).replace(/%%TEXT%%/g,esc(c.text&&c.text.de||'')).replace('%%LISTE%%',()=>JSON.stringify(liste||null).replace(/</g,'\\u003c'));
  schreibe(path.join(ziel,'index.html'),h);for(const f of['seite.css','seite.js'])fs.copyFileSync(path.join(W,f),path.join(ziel,f));
  const s=schriften();for(const n in s)schreibe(path.join(ziel,'schrift',n),s[n]);
  fs.copyFileSync(path.join(R,'build','icon-192.png'),path.join(ziel,'icon-192.png'))}

// ---- Website nach opts.out (Standard: dist/website) ----
function baueWebsite(opts={}){const c=config();if(opts.config)opts.config(c);const Z=opts.out||path.join(R,'dist','website');fs.rmSync(Z,{recursive:true,force:true});fs.mkdirSync(Z,{recursive:true});
  const sp=spiele(c,opts),cache=[];const icons=[{src:'icon-192.png',sizes:'192x192',type:'image/png'},{src:'icon-512.png',sizes:'512x512',type:'image/png'},{src:'icon-512.png',sizes:'512x512',type:'image/png',purpose:'maskable'}];
  for(const{eintrag:g,dateien}of sp){const D=path.join(Z,'spiele',g.id);for(const f of dateien){schreibe(path.join(D,f.pfad),f.buf);cache.push(g.pfad+f.pfad)}
    schreibe(path.join(D,'manifest.webmanifest'),JSON.stringify({name:g.name,short_name:g.name,description:g.text.de||'',lang:'de',start_url:'./index.html',scope:'./',display:'fullscreen',orientation:'landscape',background_color:'#11151f',theme_color:'#11151f',icons},null,1));
    for(const n of[192,512]){fs.copyFileSync(path.join(R,'build',`icon-${n}.png`),path.join(D,`icon-${n}.png`));cache.push(`${g.pfad}icon-${n}.png`)}cache.push(g.pfad+'manifest.webmanifest')}
  // Windows-Launcher mit anbieten, wenn er gebaut wurde
  const d=new Date(),stand=`${String(d.getDate()).padStart(2,'0')}.${String(d.getMonth()+1).padStart(2,'0')}.${d.getFullYear()}`;
  // name und seite sind nur für die Launcher-Seite da; der Windows-Launcher liest spiele und launcher
  const liste={format:1,name:c.name,seite:{text:c.text||{},links:{impressum:c.impressum||'',datenschutz:c.datenschutz||''},stand,autor:c.autor},spiele:sp.map(x=>x.eintrag)};let win=null;const exe=opts.setup===undefined?path.join(R,'dist',setupName(c)):opts.setup;
  if(exe&&fs.existsSync(exe)){const b=fs.readFileSync(exe);win={datei:'downloads/'+path.basename(exe),sha256:sha(b),groesse:b.length};schreibe(path.join(Z,win.datei),b)}
  liste.launcher={version:opts.launcherVersion||launcherVersion()};if(win)liste.launcher.windows=win;
  gueltig(liste);schreibe(path.join(Z,'spiele.json'),JSON.stringify(liste,null,1));
  seite(c,Z,liste);
  fs.copyFileSync(path.join(R,'build','icon-512.png'),path.join(Z,'icon-512.png'));fs.copyFileSync(path.join(R,'LIZENZEN.txt'),path.join(Z,'LIZENZEN.txt'));schreibe(path.join(Z,'.nojekyll'),'');
  // Alte oder vertippte Adressen (z. B. frühere Uploads) führen zur Launcher-Seite statt zu einer Fehlerseite. GitHub Pages zeigt 404.html für alles, was es nicht gibt.
  if(c.url){const basis=new URL(c.url).pathname;schreibe(path.join(Z,'404.html'),`<!DOCTYPE html>\n<html lang="de"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'"><meta http-equiv="refresh" content="0; url=${esc(basis)}"><title>${esc(c.name)}</title><style>body{background:#11151f;color:#f3f1ea;font:16px system-ui,sans-serif;text-align:center;padding:3em 1em}a{color:#ffc23a}</style></head><body><p>Diese Seite gibt es nicht (mehr). / This page does not exist (any more).</p><p><a href="${esc(basis)}">${esc(c.name)}</a></p></body></html>\n`)}
  schreibe(path.join(Z,'manifest.webmanifest'),JSON.stringify({name:c.name,short_name:c.kurz,description:c.text&&c.text.de||'',lang:'de',start_url:'./index.html',scope:'./',display:'fullscreen',orientation:'any',background_color:'#11151f',theme_color:'#11151f',icons},null,1));
  cache.push('index.html','seite.css','seite.js','spiele.json','manifest.webmanifest','icon-192.png','icon-512.png','schrift/bungee.woff2','schrift/rubik.woff2');
  const marke=sha(cache.sort().map(f=>f+':'+sha(fs.readFileSync(path.join(Z,f)))).join('\n')).slice(0,16);
  const ver={};for(const x of sp)ver[x.eintrag.id]=x.eintrag.version;
  schreibe(path.join(Z,'sw.js'),fs.readFileSync(path.join(R,'website','sw.js'),'utf8').replace("'%%MARKE%%'",()=>JSON.stringify(marke)).replace("'%%DATEIEN%%'",()=>JSON.stringify(cache)).replace("'%%GROESSEN%%'",()=>JSON.stringify(cache.map(f=>fs.statSync(path.join(Z,f)).size))).replace("'%%SPIELE%%'",()=>JSON.stringify(ver)));
  return{ziel:Z,liste,marke}}

// ---- Inhalt des Windows-Launchers nach ziel (app-launcher/) ----
function baueLauncher(ziel,opts={}){const c=config();if(opts.config)opts.config(c);fs.rmSync(ziel,{recursive:true,force:true});fs.mkdirSync(ziel,{recursive:true});const L=path.join(R,'launcher');
  for(const f of['main.js','preload.js','spiel-preload.js','manifest.js'])fs.copyFileSync(path.join(L,f),path.join(ziel,f));
  const pkg=JSON.parse(fs.readFileSync(path.join(L,'package.json'),'utf8'));pkg.productName=c.name;if(c.autor)pkg.author=c.autor;if(opts.launcherVersion)pkg.version=opts.launcherVersion;schreibe(path.join(ziel,'package.json'),JSON.stringify(pkg,null,1));
  schreibe(path.join(ziel,'config.json'),JSON.stringify({name:c.name,url:c.url,text:c.text||{}},null,1));
  fs.copyFileSync(path.join(R,'build','icon-256.png'),path.join(ziel,'icon.png'));
  const sp=spiele(c,opts);for(const{eintrag:g,dateien}of sp)for(const f of dateien)schreibe(path.join(ziel,'spiele',g.id,f.pfad),f.buf);
  const liste={format:1,spiele:sp.map(x=>x.eintrag)};gueltig(liste);schreibe(path.join(ziel,'spiele.json'),JSON.stringify(liste,null,1));
  seite(c,path.join(ziel,'seite'));return{ziel,liste}}

module.exports={config,baueWebsite,baueLauncher,setupName,launcherVersion,slug,bauId,R};
