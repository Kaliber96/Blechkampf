// Stellt den Ordner app/ für die Desktop-Version zusammen (Spiel + Programmfenster + Icon)
const fs=require('fs'),path=require('path');const R=path.join(__dirname,'..'),A=path.join(R,'app');
fs.rmSync(A,{recursive:true,force:true});fs.mkdirSync(A);
for(const[f,t]of[['Blechduell.html','Blechduell.html'],['desktop/main.js','main.js'],['desktop/preload.js','preload.js'],['build/icon-256.png','icon.png']])fs.copyFileSync(path.join(R,f),path.join(A,t));
console.log('app/ bereit');
