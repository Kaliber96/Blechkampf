// Schmale Brücke zwischen Spiel und Programmfenster: nur Vollbild umschalten und das Spiel schließen (zurück zum Launcher).
const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('bdDesktop',{toggleFullscreen:()=>ipcRenderer.send('bd-fullscreen'),quit:()=>ipcRenderer.send('bd-quit')});
