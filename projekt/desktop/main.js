// Blechduell – Desktop-Version (Electron). Lädt das Spiel aus der mitgelieferten HTML-Datei, komplett offline lauffähig.
const {app,BrowserWindow,Menu,ipcMain,shell}=require('electron');const path=require('path'),fs=require('fs');
if(!app.requestSingleInstanceLock()){app.quit()}else{
let win=null;const cfgFile=()=>path.join(app.getPath('userData'),'fenster.json');
const readCfg=()=>{try{return JSON.parse(fs.readFileSync(cfgFile(),'utf8'))||{}}catch(e){return{}}};
const writeCfg=c=>{try{fs.writeFileSync(cfgFile(),JSON.stringify(c))}catch(e){}};
const toggleFs=()=>{if(win&&!win.isDestroyed())win.setFullScreen(!win.isFullScreen())};
const flush=()=>{try{if(win&&!win.isDestroyed())win.webContents.session.flushStorageData()}catch(e){}};
function create(){const cfg=readCfg();
  win=new BrowserWindow({width:1280,height:720,minWidth:800,minHeight:480,backgroundColor:'#11151f',show:false,autoHideMenuBar:true,title:'Blechduell',
    icon:path.join(__dirname,'icon.png'),fullscreen:!!cfg.fullscreen,
    webPreferences:{preload:path.join(__dirname,'preload.js'),contextIsolation:true,nodeIntegration:false,sandbox:true,backgroundThrottling:false}});
  if(!cfg.fullscreen)win.maximize();
  win.once('ready-to-show',()=>win.show());
  win.loadFile(path.join(__dirname,'Blechduell.html'));
  // F11 / Alt+Enter: Vollbild umschalten
  win.webContents.on('before-input-event',(e,i)=>{if(i.type==='keyDown'&&(i.key==='F11'||(i.key==='Enter'&&i.alt))){e.preventDefault();toggleFs()}});
  win.on('enter-full-screen',()=>writeCfg({fullscreen:true}));win.on('leave-full-screen',()=>writeCfg({fullscreen:false}));
  // Das Spiel verlässt seine Seite nie; fremde Links öffnen im normalen Browser
  win.webContents.setWindowOpenHandler(({url})=>{if(/^https:\/\//.test(url))shell.openExternal(url);return{action:'deny'}});
  win.webContents.on('will-navigate',e=>e.preventDefault());
  win.on('close',flush);win.on('closed',()=>{win=null})}
Menu.setApplicationMenu(null);
// Spielstand sicher auf die Platte schreiben, bevor das Programm endet (der Browser-Speicher schreibt sonst verzögert)
ipcMain.on('bd-fullscreen',toggleFs);ipcMain.on('bd-quit',()=>{flush();app.quit()});app.on('before-quit',flush);setInterval(flush,15000);
app.on('second-instance',()=>{if(win){if(win.isMinimized())win.restore();win.focus()}});
app.whenReady().then(create);app.on('window-all-closed',()=>app.quit());
}
