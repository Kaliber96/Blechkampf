// Launcher für Windows (Electron): zeigt die Spiele, holt beim Start neue Versionen von der eigenen Website und startet sie.
// Spiele laufen in einem eigenen, abgeschotteten Fenster ohne Zugriff auf das System – wie eine Seite im Browser.
'use strict';
const {app,BrowserWindow,Menu,ipcMain,shell,session,net}=require('electron');
const path=require('path'),fs=require('fs'),crypto=require('crypto'),{pathToFileURL,fileURLToPath}=require('url');
const {gueltig,bauId,vergleiche}=require('./manifest.js');
const CFG=JSON.parse(fs.readFileSync(path.join(__dirname,'config.json'),'utf8'));
const DEV=!app.isPackaged; // nur beim Entwickeln/Testen dürfen Umgebungsvariablen Adresse und Speicherort ändern
// Spielstände: derselbe Ordner wie die bisherige Einzel-Version von Blechduell – so bleibt der Spielstand erhalten.
app.setPath('userData',DEV&&process.env.BD_USERDATA?process.env.BD_USERDATA:path.join(app.getPath('appData'),'Blechduell'));

// Adresse der Website: nur https (beim Testen auch der eigene Rechner)
function quelle(){let u=DEV&&process.env.BD_SITE!==undefined?process.env.BD_SITE:CFG.url||'';if(!u)return'';
  try{const x=new URL(u);const lokal=DEV&&x.protocol==='http:'&&(x.hostname==='127.0.0.1'||x.hostname==='localhost');if(x.protocol!=='https:'&&!lokal)return'';if(!x.pathname.endsWith('/'))x.pathname+='/';x.search='';x.hash='';return x.href}catch(e){return''}}
const SITE=quelle();

if(!app.requestSingleInstanceLock()){app.quit()}else{
const LDIR=()=>path.join(app.getPath('userData'),'launcher'),LAGER=()=>path.join(LDIR(),'spiele'),STANDF=()=>path.join(LDIR(),'stand.json');
const SEITE=path.join(__dirname,'seite','index.html');
let lwin=null,gwin=null,gid=null,laeuft=false,online=null,geprueft=0,lNeu=null,server=null,nachUpdate=null,wieder=0; // nachUpdate: Spiel, das nach der Update-Suche von selbst wieder startet
// Nach so langer Zeit sucht der Launcher von selbst neu, wenn sein Fenster wieder nach vorn kommt (er bleibt oft tagelang offen)
const ALT=DEV&&process.env.BD_ALT?+process.env.BD_ALT:600000;
const Z={}; // Anzeige-Zustand je Spiel: {zustand,fortschritt,meldung,neu}
const lies=(f,d)=>{try{return JSON.parse(fs.readFileSync(f,'utf8'))}catch(e){return d}};
// Unter Windows halten Virenscanner und Suchindex frisch geschriebene Dateien kurz fest – Umbenennen schlägt dann mit EPERM/EBUSY fehl. Deshalb mehrmals versuchen.
const FEST=['EPERM','EBUSY','EACCES','ENOTEMPTY'],ZAEH={recursive:true,force:true,maxRetries:12,retryDelay:150};
async function zaeh(fn){for(let i=0;;i++){try{return fn()}catch(e){if(i>=14||!FEST.includes(e&&e.code))throw e;await new Promise(r=>setTimeout(r,200))}}}
const schreibeSicher=async(f,o)=>{fs.mkdirSync(path.dirname(f),{recursive:true});const t=f+'.neu';fs.writeFileSync(t,JSON.stringify(o));await zaeh(()=>fs.renameSync(t,f))};
// Kurzer Grund für die Anzeige, wenn ein Update scheitert (damit man ihn weitersagen kann)
const grund=e=>{const m=String(e&&(e.name==='AbortError'?'Zeitüberschreitung':e.code||e.message)||e||'');return m.replace(/[^\wäöüÄÖÜß .:,\/-]/g,'').slice(0,70)};
const sha=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
let BUNDLE={format:1,spiele:[]};try{BUNDLE=gueltig(lies(path.join(__dirname,'spiele.json'),null))}catch(e){}
let STAND={spiele:{}};

// Vollständig und unverändert? (Größe und Prüfsumme jeder Datei)
function heil(dir,g){try{return g.dateien.every(f=>{const p=path.join(dir,f.pfad);return fs.statSync(p).size===f.groesse&&sha(p)===f.sha256})}catch(e){return false}}
function ladeStand(){const s=lies(STANDF(),null);STAND={spiele:{}};if(!s||typeof s.spiele!=='object'||!s.spiele)return;
  for(const id of Object.keys(s.spiele)){try{const e=s.spiele[id],g=gueltig({format:1,spiele:[e.eintrag]}).spiele[0];if(g.id!==id||typeof e.ordner!=='string'||!/^[0-9a-f]{16}$/.test(e.ordner))continue;
    if(heil(path.join(LAGER(),id,e.ordner),g))STAND.spiele[id]={eintrag:g,ordner:e.ordner,lv:typeof e.lv==='string'?e.lv:''}}catch(x){}}}
// Welche Fassung eines Spiels wird gestartet? Die heruntergeladene (die Website entscheidet, auch bei einem Schritt zurück) –
// außer der Launcher wurde seit dem Download erneuert und bringt eine neuere Fassung mit.
function fassung(id){const d=STAND.spiele[id],b=BUNDLE.spiele.find(g=>g.id===id);
  const dl=d?{g:d.eintrag,dir:path.join(LAGER(),id,d.ordner)}:null,bd=b?{g:b,dir:path.join(__dirname,'spiele',id)}:null;
  if(dl&&bd)return d.lv!==app.getVersion()&&vergleiche(bd.g.version,dl.g.version)>0?bd:dl;return dl||bd}
// Alte Fassungen und abgebrochene Downloads wegräumen (nur beim Start – ein laufendes Spiel braucht seine Dateien)
function raeumeAuf(){try{for(const id of fs.readdirSync(LAGER())){const d=path.join(LAGER(),id),behalte=STAND.spiele[id]&&STAND.spiele[id].ordner;
  for(const o of fs.readdirSync(d))if(o!==behalte)fs.rmSync(path.join(d,o),{recursive:true,force:true})}}catch(e){}}

/* ---- Anzeige ---- */
function liste(){const ids=server?server.spiele.map(g=>g.id):[...new Set([...BUNDLE.spiele.map(g=>g.id),...Object.keys(STAND.spiele)])];
  return ids.map(id=>{const f=fassung(id),g=f?f.g:server&&server.spiele.find(x=>x.id===id);if(!g)return null;const z=Z[id]||{};
    return{id,name:g.name,version:g.version,text:g.text,tags:g.tags,bild:f&&g.bild?pathToFileURL(path.join(f.dir,g.bild)).href:'',
      zustand:f?(z.zustand||'bereit'):(z.zustand==='laden'||z.zustand==='pruefen'?z.zustand:'fehlt'),fortschritt:z.fortschritt||0,meldung:z.meldung||'',grund:z.grund||'',neu:z.neu||''}}).filter(Boolean)}
const bild=()=>({name:CFG.name,text:CFG.text||{},spiele:liste(),app:{version:app.getVersion(),quelle:SITE,pruefen:laeuft,online,geprueft,neu:lNeu}});
let sendeT=0;function sende(gleich){const jetzt=()=>{sendeT=0;if(lwin&&!lwin.isDestroyed())lwin.webContents.send('l-neu',bild())};
  if(gleich){clearTimeout(sendeT);jetzt()}else if(!sendeT)sendeT=setTimeout(jetzt,90)}
const setze=(id,o)=>{Z[id]=Object.assign(Z[id]||{},o)};

/* ---- Updates ---- */
async function hole(url,ms,auf){const ac=new AbortController();let t=setTimeout(()=>ac.abort(),ms);
  try{const r=await net.fetch(url,{cache:'no-store',credentials:'omit',redirect:'follow',signal:ac.signal});if(!r.ok)throw new Error('HTTP '+r.status);
    if(!DEV&&!/^https:/.test(r.url))throw new Error('unsichere Weiterleitung');
    return await auf(r,()=>{clearTimeout(t);t=setTimeout(()=>ac.abort(),ms)})}finally{clearTimeout(t)}}
// Lädt höchstens max Bytes; bricht ab, wenn die Gegenseite mehr schickt oder 20 Sekunden nichts kommt
async function strom(r,max,takt,stueck){const rd=r.body.getReader();let n=0;for(;;){const{done,value}=await rd.read();if(done)break;n+=value.length;if(n>max){try{rd.cancel()}catch(e){}throw new Error('zu groß')}takt();stueck(Buffer.from(value))}return n}
async function holeListe(){const txt=await hole(new URL('spiele.json',SITE).href,7000,async(r,takt)=>{const t=[];await strom(r,262144,takt,b=>t.push(b));return Buffer.concat(t).toString('utf8')});
  try{return gueltig(JSON.parse(txt))}catch(e){e.liste=true;throw e}} // Liste kam an, ist aber unbrauchbar: als Fehler melden, nicht als „keine Verbindung“
async function ladeSpiel(g){const id=g.id,ordner=bauId(g).slice(0,16),ziel=path.join(LAGER(),id,ordner),tmp=ziel+'.teil';
  fs.rmSync(tmp,{recursive:true,force:true});const gesamt=g.dateien.reduce((a,f)=>a+f.groesse,0);let da=0;
  try{for(const f of g.dateien){const url=new URL(g.pfad+f.pfad,SITE).href;if(!url.startsWith(SITE))throw new Error('fremde Adresse');
      const dst=path.join(tmp,f.pfad);fs.mkdirSync(path.dirname(dst),{recursive:true});const h=crypto.createHash('sha256'),fd=fs.openSync(dst,'w');
      try{const n=await hole(url,20000,(r,takt)=>strom(r,f.groesse,takt,b=>{h.update(b);fs.writeSync(fd,b);da+=b.length;setze(id,{fortschritt:da/gesamt});sende()}));
        if(n!==f.groesse)throw new Error('Größe stimmt nicht: '+f.pfad)}finally{fs.closeSync(fd)}
      if(h.digest('hex')!==f.sha256)throw new Error('Prüfsumme stimmt nicht: '+f.pfad)}
    fs.rmSync(ziel,ZAEH);await zaeh(()=>fs.renameSync(tmp,ziel));STAND.spiele[id]={eintrag:g,ordner,lv:app.getVersion()};await schreibeSicher(STANDF(),STAND)}
  catch(e){try{fs.rmSync(tmp,ZAEH)}catch(x){}throw e}}
async function pruefen(){if(laeuft||!SITE)return;laeuft=true;let gut=true;const ids=liste().map(g=>g.id);for(const id of ids)setze(id,{zustand:'pruefen',meldung:'',grund:''});sende(true);
  try{const m=await holeListe();server=m;online=true;
    lNeu=m.launcher&&vergleiche(m.launcher.version,app.getVersion())>0?{version:m.launcher.version}:null;
    for(const id of Object.keys(Z))if(!m.spiele.some(g=>g.id===id))delete Z[id];
    for(const g of m.spiele)setze(g.id,{zustand:'pruefen',meldung:'',grund:''});
    for(const g of m.spiele){const f=fassung(g.id);
      if(f&&bauId(f.g)===bauId(g)){setze(g.id,{zustand:'bereit',meldung:'aktuell'});sende();continue}
      setze(g.id,{zustand:'laden',fortschritt:0,neu:g.version});sende(true);
      try{await ladeSpiel(g);setze(g.id,{zustand:'bereit',meldung:'neu'})}catch(e){console.error('Update',g.id,String(e&&e.message||e));gut=false;setze(g.id,{zustand:'bereit',meldung:'fehler',grund:grund(e)})}sende(true)}}
  catch(e){gut=false;online=!!(e&&e.liste);console.error('Update-Suche:',String(e&&e.message||e));for(const id of ids)setze(id,{zustand:'bereit',meldung:online?'fehler':'offline',grund:grund(e)})}
  finally{laeuft=false;geprueft=Date.now();sende(true);
    // Schlug die Suche fehl (das Netz ist gleich nach dem Start oft noch nicht bereit, ein Virenscanner hält eine Datei fest …), nach 30, 60 und 90 Sekunden noch einmal versuchen – nicht erst nach 10 Minuten
    if(gut)wieder=0;else if(wieder<3){wieder++;setTimeout(()=>{if(!gwin&&!laeuft)pruefen()},(DEV&&process.env.BD_WIEDER?+process.env.BD_WIEDER:30000)*wieder)}}}

/* ---- Fenster ---- */
const cfgFile=()=>path.join(app.getPath('userData'),'fenster.json'),readCfg=()=>lies(cfgFile(),{})||{},writeCfg=c=>{try{fs.writeFileSync(cfgFile(),JSON.stringify(c))}catch(e){}};
const toggleFs=()=>{if(gwin&&!gwin.isDestroyed())gwin.setFullScreen(!gwin.isFullScreen())};
const flush=()=>{try{if(gwin&&!gwin.isDestroyed())gwin.webContents.session.flushStorageData()}catch(e){}};
const ERLAUBT=['fullscreen','pointerLock','keyboardLock','clipboard-sanitized-write'];
const geschuetzt=new WeakSet();function schuetze(ses){if(geschuetzt.has(ses))return;geschuetzt.add(ses);ses.setPermissionRequestHandler((wc,p,cb)=>cb(ERLAUBT.includes(p)))}
function launcherFenster(){lwin=new BrowserWindow({width:1120,height:780,minWidth:420,minHeight:520,backgroundColor:'#11151f',show:false,autoHideMenuBar:true,title:CFG.name,icon:path.join(__dirname,'icon.png'),
    webPreferences:{preload:path.join(__dirname,'preload.js'),contextIsolation:true,nodeIntegration:false,sandbox:true,partition:'persist:launcher'}});
  schuetze(lwin.webContents.session);lwin.once('ready-to-show',()=>lwin.show());lwin.loadFile(SEITE);
  lwin.webContents.setWindowOpenHandler(()=>({action:'deny'}));lwin.webContents.on('will-navigate',e=>e.preventDefault());
  lwin.on('focus',()=>{if(!gwin&&!laeuft&&geprueft&&Date.now()-geprueft>ALT)pruefen()});
  lwin.on('closed',()=>{lwin=null;if(gwin&&!gwin.isDestroyed())gwin.destroy();app.quit()})}
function spielen(id){if(gwin||laeuft)return;const f=fassung(id);if(!f||(Z[id]&&Z[id].zustand&&Z[id].zustand!=='bereit'))return;const cfg=readCfg();gid=id;
  // Blechduell nutzt den bisherigen Speicher (Spielstand der Einzel-Version); jedes weitere Spiel bekommt einen eigenen, getrennten
  const web={preload:path.join(__dirname,'spiel-preload.js'),contextIsolation:true,nodeIntegration:false,sandbox:true,backgroundThrottling:false};if(id!=='blechduell')web.partition='persist:spiel-'+id;
  gwin=new BrowserWindow({width:1280,height:720,minWidth:800,minHeight:480,backgroundColor:'#11151f',show:false,autoHideMenuBar:true,title:f.g.name,icon:path.join(__dirname,'icon.png'),fullscreen:!!cfg.fullscreen,webPreferences:web});
  const w=gwin;schuetze(w.webContents.session);if(!cfg.fullscreen)w.maximize();
  w.once('ready-to-show',()=>{w.show();if(lwin&&!lwin.isDestroyed())lwin.hide()});w.loadFile(path.join(f.dir,f.g.start));
  w.webContents.on('before-input-event',(e,i)=>{if(i.type==='keyDown'&&(i.key==='F11'||(i.key==='Enter'&&i.alt))){e.preventDefault();toggleFs()}});
  w.on('enter-full-screen',()=>writeCfg({fullscreen:true}));w.on('leave-full-screen',()=>writeCfg({fullscreen:false}));
  w.webContents.setWindowOpenHandler(({url})=>{if(/^https:\/\//.test(url))shell.openExternal(url);return{action:'deny'}});w.webContents.on('will-navigate',e=>e.preventDefault());
  w.on('close',flush);// Nach jedem Spiel nachsehen, ob es etwas Neues gibt (früher nur, wenn die letzte Suche über 10 Minuten her war – wer das Spiel schloss, um ein Update
  // zu bekommen, bekam deshalb keins). Kam der Wunsch aus dem Spiel („Jetzt aktualisieren“), startet es danach von selbst wieder, sobald die neue Fassung da ist.
  w.on('closed',()=>{const auto=nachUpdate===id;nachUpdate=null;gwin=null;gid=null;if(!lwin||lwin.isDestroyed())return;
    pruefen().then(()=>{if(auto&&!gwin&&Z[id]&&Z[id].meldung==='neu')spielen(id)});lwin.show();lwin.focus()})}

Menu.setApplicationMenu(null);
// Befehle der Launcher-Seite: nur von genau dieser Seite im Launcher-Fenster annehmen
const vonL=e=>{try{return!!lwin&&!lwin.isDestroyed()&&e.sender===lwin.webContents&&!!e.senderFrame&&path.normalize(fileURLToPath(e.senderFrame.url))===path.normalize(SEITE)}catch(x){return false}};
const vomSpiel=e=>!!gwin&&!gwin.isDestroyed()&&e.sender===gwin.webContents;
ipcMain.handle('l-stand',e=>vonL(e)?bild():null);
ipcMain.on('l-spielen',(e,id)=>{if(vonL(e)&&typeof id==='string')spielen(id)});
ipcMain.on('l-pruefen',e=>{if(vonL(e))pruefen()});
ipcMain.on('l-website',e=>{if(vonL(e)&&/^https:\/\//.test(SITE))shell.openExternal(SITE)});
ipcMain.on('bd-fullscreen',e=>{if(vomSpiel(e))toggleFs()});
ipcMain.on('bd-quit',e=>{if(vomSpiel(e)){flush();gwin.close()}}); // „Spiel beenden“ führt zurück zum Launcher
ipcMain.on('bd-update',e=>{if(vomSpiel(e)){nachUpdate=gid;flush();gwin.close()}}); // „Jetzt aktualisieren“ im Spiel: schließen, suchen, laden, wieder starten
app.on('before-quit',flush);setInterval(flush,15000);
app.on('web-contents-created',(e,wc)=>{wc.on('will-attach-webview',ev=>ev.preventDefault())});
app.on('second-instance',()=>{const w=gwin||lwin;if(w){if(w.isMinimized())w.restore();w.show();w.focus()}});
app.whenReady().then(()=>{ladeStand();raeumeAuf();launcherFenster();pruefen()});
app.on('window-all-closed',()=>app.quit());
}
