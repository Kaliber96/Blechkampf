// Schmale, sichere Brücke zwischen Spiel und Programmfenster
const {contextBridge,ipcRenderer}=require('electron');
contextBridge.exposeInMainWorld('bdDesktop',{toggleFullscreen:()=>ipcRenderer.send('bd-fullscreen'),quit:()=>ipcRenderer.send('bd-quit')});
