// Stellt den Ordner app-launcher/ für den Windows-Launcher zusammen (Programm, Launcher-Seite, mitgelieferte Spiele).
const path=require('path');const {baueLauncher,R}=require('./site.js');
const r=baueLauncher(path.join(R,'app-launcher'));console.log('app-launcher/ bereit:',r.liste.spiele.map(g=>g.name+' '+g.version).join(', '));
