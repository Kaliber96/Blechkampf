// Setzt Icon und Versionsinfos in die Windows-exe (reines JavaScript, braucht kein Wine)
const fs=require('fs'),path=require('path');
exports.default=async function(ctx){if(ctx.electronPlatformName!=='win32')return;
  const {NtExecutable,NtExecutableResource,Resource,Data}=await import('resedit').then(m=>m.default||m).catch(()=>require('resedit'));
  const exe=path.join(ctx.appOutDir,ctx.packager.appInfo.productFilename+'.exe');const pkg=ctx.packager.appInfo;
  const nt=NtExecutable.from(fs.readFileSync(exe),{ignoreCert:true});const res=NtExecutableResource.from(nt);
  const ico=Data.IconFile.from(fs.readFileSync(path.join(__dirname,'..','build','icon.ico')));
  const groups=Resource.IconGroupEntry.fromEntries(res.entries);const id=groups.length?groups[0].id:1,lang=groups.length?groups[0].lang:1033;
  Resource.IconGroupEntry.replaceIconsForResource(res.entries,id,lang,ico.icons.map(i=>i.data));
  const vi=Resource.VersionInfo.fromEntries(res.entries)[0];const [a,b,c]=pkg.version.split('-')[0].split('.').map(Number);
  vi.setFileVersion(a,b,c,0,1033);vi.setProductVersion(a,b,c,0,1033);
  const n=pkg.productName,au=pkg.companyName||n;vi.setStringValues({lang:1033,codepage:1200},{ProductName:n,FileDescription:n,CompanyName:au,LegalCopyright:'© '+au,OriginalFilename:pkg.productFilename+'.exe',InternalName:n});
  vi.outputToResourceEntries(res.entries);res.outputResource(nt);fs.writeFileSync(exe,Buffer.from(nt.generate()));console.log('  • Icon und Versionsinfo gesetzt:',path.basename(exe))};
