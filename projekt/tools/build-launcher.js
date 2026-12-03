// Baut den Windows-Launcher: dist/launcher/win-unpacked und den Installer dist/<Name>-Setup-<Version>.exe
// Die Adresse der Website steht in website.json (url). Ohne Adresse entsteht ein Launcher, der nicht nach Updates sucht.
const {execFileSync}=require('child_process');const path=require('path'),fs=require('fs');
const {baueLauncher,config,setupName,launcherVersion,R}=require('./site.js');const {baue}=require('./build-installer.js');
const c=config();baueLauncher(path.join(R,'app-launcher'));
if(!c.url)console.warn('\nHINWEIS: In website.json ist noch keine Adresse (url) eingetragen – dieser Launcher sucht deshalb nicht nach Updates.\n');
const cfg=path.join(R,'dist','launcher-builder.json');fs.mkdirSync(path.dirname(cfg),{recursive:true});
fs.writeFileSync(cfg,JSON.stringify({extends:null,appId:'de.'+c.kennung.toLowerCase(),productName:c.name,directories:{app:'app-launcher',output:'dist/launcher',buildResources:'build'},files:['**/*'],
  extraFiles:[{from:'LIZENZEN.txt',to:'LIZENZEN.txt'}],afterPack:'tools/afterPack.js',win:{target:['dir'],icon:'build/icon.ico',signAndEditExecutable:false}},null,1));
execFileSync(process.execPath,[path.join(R,'node_modules','electron-builder','cli.js'),'--win','--x64','--dir','--config',cfg],{cwd:R,stdio:'inherit'});
baue({src:path.join(R,'dist','launcher','win-unpacked'),out:path.join(R,'dist',setupName(c)),app:c.name,exe:c.name+'.exe',kenn:c.kennung,autor:c.autor||c.name,version:launcherVersion()});
