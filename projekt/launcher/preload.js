// Brücke zwischen Launcher-Seite und Programm: nur diese fünf Befehle, kein Node-Zugriff für die Seite.
const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('launcher',{
  stand:()=>ipcRenderer.invoke('l-stand'),
  spielen:id=>ipcRenderer.send('l-spielen',String(id)),
  pruefen:()=>ipcRenderer.send('l-pruefen'),
  website:()=>ipcRenderer.send('l-website'),
  on:cb=>{if(typeof cb==='function')ipcRenderer.on('l-neu',(e,d)=>cb(d))}});
