// Schmale Brücke zwischen Spiel und Programmfenster: Vollbild umschalten, das Spiel schließen (zurück zum Launcher) und ein Update anstoßen.
const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('bdDesktop',{toggleFullscreen:()=>ipcRenderer.send('bd-fullscreen'),quit:()=>ipcRenderer.send('bd-quit'),update:()=>ipcRenderer.send('bd-update')});
