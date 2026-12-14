// Stellt den Ordner steam-app/ für die Steam-Fassung zusammen: Spiel (mit Steam-Schalter an), Programmfenster, Brücke, Icon, steam.json, steamworks.js.
// Danach baut electron-builder daraus Programmordner für Windows und Linux (npm run build:steam).
const fs=require('fs'),path=require('path');const R=path.join(__dirname,'..'),A=path.join(R,'steam-app');
const pkg=require(path.join(R,'package.json'));
fs.rmSync(A,{recursive:true,force:true});fs.mkdirSync(A);
// Spiel: genau ein Schalter, der auf 1 gesetzt wird – sonst abbrechen (dann hat sich das Spiel geändert und dieses Skript muss mit)
const src=fs.readFileSync(path.join(R,'Blechduell.html'),'utf8');const n=(src.match(/const STEAM=0;/g)||[]).length;
if(n!==1)throw new Error('Steam-Schalter „const STEAM=0;“ muss genau einmal im Spiel stehen, gefunden: '+n);
fs.writeFileSync(path.join(A,'Blechduell.html'),src.replace('const STEAM=0;','const STEAM=1;'));
for(const[f,t]of[['steam/main.js','main.js'],['steam/preload.js','preload.js'],['steam/steam.json','steam.json'],['build/icon-256.png','icon.png']])fs.copyFileSync(path.join(R,f),path.join(A,t));
// Eigene App-ID nur für diesen Bau: BD_STEAM_APPID=<Nummer> npm run build:steam (sonst bleibt 0 = ohne Steam-Anbindung)
if(+process.env.BD_STEAM_APPID>0){const c=JSON.parse(fs.readFileSync(path.join(A,'steam.json'),'utf8'));c.appId=+process.env.BD_STEAM_APPID;fs.writeFileSync(path.join(A,'steam.json'),JSON.stringify(c,null,2)+'\n')}
const SWV=pkg.devDependencies['steamworks.js'];
fs.writeFileSync(path.join(A,'package.json'),JSON.stringify({name:'blechduell-steam',productName:'Blechduell',version:pkg.version,description:'Blechduell',author:'Kaliber96',main:'main.js',dependencies:{'steamworks.js':SWV}},null,2));
fs.cpSync(path.join(R,'node_modules','steamworks.js'),path.join(A,'node_modules','steamworks.js'),{recursive:true});
console.log('steam-app/ bereit (Version '+pkg.version+', Steam-Schalter an'+(+process.env.BD_STEAM_APPID>0?', App-ID '+process.env.BD_STEAM_APPID:'')+')');
