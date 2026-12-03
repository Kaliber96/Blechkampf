// Baut einen Windows-Installer aus einem fertig gepackten Programmordner (braucht das Programm „makensis“ / NSIS).
//   node tools/build-installer.js            → dist/Blechduell-Setup-<Version>.exe aus dist/win-unpacked (das Spiel einzeln)
// Der Launcher ruft baue() aus tools/build-launcher.js mit eigenen Angaben auf.
const {execFileSync}=require('child_process');const path=require('path'),fs=require('fs');const R=path.join(__dirname,'..');
function baue({src,out,app,exe,kenn,autor,version}){if(!fs.existsSync(path.join(src,exe)))throw new Error(path.relative(R,src)+' fehlt – zuerst electron-builder ausführen');
  execFileSync('makensis',['-V2','-INPUTCHARSET','UTF8',`-DOUT=${out}`,`-DSRC=${src}`,`-DICON=${path.join(R,'build','icon.ico')}`,`-DVERSION=${version}`,`-DVERNUM=${version.split('-')[0]}`,`-DAPP=${app}`,`-DEXE=${exe}`,`-DKENN=${kenn}`,`-DAUTOR=${autor||app}`,path.join(__dirname,'installer.nsi')],{stdio:'inherit'});
  console.log('Installer:',out);return out}
module.exports={baue};
if(require.main===module){const V=require('../package.json').version;baue({src:path.join(R,'dist','win-unpacked'),out:path.join(R,'dist',`Blechduell-Setup-${V}.exe`),app:'Blechduell',exe:'Blechduell.exe',kenn:'Blechduell',autor:require('../package.json').author,version:V})}
