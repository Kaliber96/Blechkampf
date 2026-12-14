// Blechduell – Steam-Fassung (Electron). Wie desktop/main.js (Spiel aus der mitgelieferten Datei, ohne eigene Updates – die kommen über Steam), dazu:
// • Eigener Ordner für Spielstand und Einstellungen (Blechduell-Steam) – getrennt von der PC-Version (desktop/, Ordner Blechduell).
// • Spielstand als Datei (userData/spielstand.json) – diese Datei synchronisiert Steam Cloud (Einstellung in Steamworks, siehe steam/README.md).
// • Steam-Erfolge über steamworks.js, wenn steam.json eine App-ID hat und Steam läuft. Klappt das nicht, läuft das Spiel ganz normal weiter.
const {app,BrowserWindow,Menu,ipcMain,shell}=require('electron');const path=require('path'),fs=require('fs');
const readJson=f=>{try{return JSON.parse(fs.readFileSync(f,'utf8'))||{}}catch(e){return{}}};
const CFG=readJson(path.join(__dirname,'steam.json'));// App-ID: beim Bau (steam.json) oder – wenn dort 0 steht – die Nummer, die Steam beim Start selbst mitgibt (Umgebungsvariable SteamAppId)
const APPID=+process.env.BD_STEAM_APPID||+CFG.appId||+process.env.SteamAppId||0;
let SW=null,ST=null;const log=(...a)=>{if(process.env.BD_STEAM_LOG)console.log('[steam]',...a)};
// Test-Hilfe: BD_STEAM_MOCK=<Datei> ersetzt Steam durch eine Attrappe, die jeden freigeschalteten Erfolg (und mit „-“ jede Ablehnung, BD_STEAM_MOCK_FAIL) in diese Datei schreibt und sich – wie Steam – über Neustarts merkt (tests/steam.js)
if(process.env.BD_STEAM_MOCK){const fail=new Set((process.env.BD_STEAM_MOCK_FAIL||'').split(',').filter(Boolean)),f=process.env.BD_STEAM_MOCK,got=new Set(fs.existsSync(f)?fs.readFileSync(f,'utf8').split('\n').filter(l=>l&&l[0]!=='-'):[]);ST={achievement:{isActivated:n=>got.has(n),activate:n=>{if(fail.delete(n)){fs.appendFileSync(f,'-'+n+'\n');return false}got.add(n);fs.appendFileSync(f,n+'\n');return true}}}}
else if(APPID>0){try{SW=require('steamworks.js');if(CFG.overlay!==false)SW.electronEnableSteamOverlay()}catch(e){SW=null;log('steamworks.js fehlt:',e.message)}}
app.setPath('userData',path.join(app.getPath('appData'),'Blechduell-Steam'));
if(!app.requestSingleInstanceLock()){app.quit()}else{
let win=null,saved=false,lastSave='';const ud=()=>app.getPath('userData');
const cfgFile=()=>path.join(ud(),'fenster.json'),saveFile=()=>path.join(ud(),'spielstand.json');
const writeCfg=c=>{try{fs.writeFileSync(cfgFile(),JSON.stringify(c))}catch(e){}};
const toggleFs=()=>{if(win&&!win.isDestroyed())win.setFullScreen(!win.isFullScreen())};
const flush=()=>{try{if(win&&!win.isDestroyed())win.webContents.session.flushStorageData()}catch(e){}};
// Steam-Name eines Erfolgs: BD_ + Kennung im Spiel (Großbuchstaben, nur A–Z, 0–9, _). Dieselbe Regel steht in tools/steam-erfolge.js.
const apiName=id=>'BD_'+String(id).toUpperCase().replace(/[^A-Z0-9_]/g,'_');
const done=new Set();
function steamAch(prog){if(!ST)return;let ach={};try{ach=JSON.parse(prog||'{}').ach||{}}catch(e){return}
  for(const id of Object.keys(ach)){const n=apiName(id);if(done.has(n))continue;try{if(ST.achievement.isActivated(n)||ST.achievement.activate(n))done.add(n);else log('Erfolg noch nicht angenommen, nächster Versuch beim nächsten Speichern:',n)}catch(e){log('Erfolg',n,e.message)}}}
// Browser-Speicher lesen und als Datei ablegen (nur wenn sich etwas geändert hat; erst Zwischendatei, dann umbenennen – nie halb geschrieben)
async function saveNow(){if(!win||win.isDestroyed())return;let ls;
  try{ls=await win.webContents.executeJavaScript('(()=>{const o={};for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(k!=="bd-steam-t")o[k]=localStorage.getItem(k)}return o})()',true)}catch(e){return}
  if(!ls||typeof ls!=='object')return;steamAch(ls['blechduell-prog']);const s=JSON.stringify(ls);if(s===lastSave)return;
  const t=Date.now(),f=saveFile();try{fs.writeFileSync(f+'.tmp',JSON.stringify({v:1,t,ls}));fs.renameSync(f+'.tmp',f);lastSave=s;
    await win.webContents.executeJavaScript(`localStorage.setItem('bd-steam-t','${t}')`,true).catch(()=>{})}catch(e){log('Speichern:',e.message)}}
ipcMain.on('bd-save-load',e=>{const d=readJson(saveFile());e.returnValue=d&&d.ls?d:null});
function create(){const cfg=readJson(cfgFile());
  win=new BrowserWindow({width:1280,height:720,minWidth:800,minHeight:480,backgroundColor:'#11151f',show:false,autoHideMenuBar:true,title:'Blechduell',
    icon:path.join(__dirname,'icon.png'),fullscreen:cfg.fullscreen!==false,
    webPreferences:{preload:path.join(__dirname,'preload.js'),contextIsolation:true,nodeIntegration:false,sandbox:true,backgroundThrottling:false}});
  if(cfg.fullscreen===false)win.maximize();
  win.once('ready-to-show',()=>win.show());
  win.loadFile(path.join(__dirname,'Blechduell.html'));
  win.webContents.on('before-input-event',(e,i)=>{if(i.type==='keyDown'&&(i.key==='F11'||(i.key==='Enter'&&i.alt))){e.preventDefault();toggleFs()}});
  win.on('enter-full-screen',()=>writeCfg({fullscreen:true}));win.on('leave-full-screen',()=>writeCfg({fullscreen:false}));
  win.webContents.setWindowOpenHandler(({url})=>{if(/^https:\/\//.test(url))shell.openExternal(url);return{action:'deny'}});
  win.webContents.on('will-navigate',e=>e.preventDefault());
  // Beim Schließen erst den Spielstand in die Datei schreiben (höchstens 3 s warten)
  win.on('close',e=>{if(saved)return;e.preventDefault();flush();Promise.race([saveNow(),new Promise(r=>setTimeout(r,3000))]).finally(()=>{saved=true;if(win&&!win.isDestroyed())win.close()})});
  win.on('closed',()=>{win=null})}
Menu.setApplicationMenu(null);
ipcMain.on('bd-fullscreen',toggleFs);ipcMain.on('bd-quit',()=>{if(win&&!win.isDestroyed())win.close();else app.quit()});
setInterval(()=>{flush();saveNow()},15000);
app.on('second-instance',()=>{if(win){if(win.isMinimized())win.restore();win.focus()}});
app.whenReady().then(()=>{if(SW&&!ST){try{ST=SW.init(APPID);log('Steam bereit, App',APPID)}catch(e){ST=null;log('Steam nicht erreichbar:',e.message)}}create()});
app.on('window-all-closed',()=>app.quit());
}
