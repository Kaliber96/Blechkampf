// Steam-Fassung: schmale, sichere Brücke zwischen Spiel und Programmfenster.
// Vor dem Spiel: Spielstand aus der Datei (spielstand.json, Steam Cloud) in den Browser-Speicher legen, wenn die Datei neuer ist.
const {contextBridge,ipcRenderer}=require('electron');
try{const d=ipcRenderer.sendSync('bd-save-load');
  if(d&&d.t&&d.ls&&typeof d.ls==='object'){const mein=+localStorage.getItem('bd-steam-t')||0;
    if(d.t>mein){localStorage.clear();for(const k of Object.keys(d.ls))if(typeof d.ls[k]==='string')localStorage.setItem(k,d.ls[k]);localStorage.setItem('bd-steam-t',String(d.t))}}}catch(e){}
contextBridge.exposeInMainWorld('bdDesktop',{steam:true,toggleFullscreen:()=>ipcRenderer.send('bd-fullscreen'),quit:()=>ipcRenderer.send('bd-quit')});
