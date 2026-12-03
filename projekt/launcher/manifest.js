// Prüft die Spiele-Liste (spiele.json) streng, bevor ihr geglaubt wird – sie kommt aus dem Netz.
// Wird vom Launcher (beim Laden) und von den Bauskripten (beim Erzeugen) benutzt.
'use strict';
const crypto=require('crypto');
const RES=new Set(['con','prn','aux','nul','com1','com2','com3','com4','com5','com6','com7','com8','com9','lpt1','lpt2','lpt3','lpt4','lpt5','lpt6','lpt7','lpt8','lpt9']);
const MAXDATEI=100*1048576,MAXSPIEL=300*1048576,MAXTEXT=600;
const fehler=m=>{throw new Error('Spiele-Liste ungültig: '+m)};
// Relativer Pfad ohne „..“, ohne führenden Punkt, ohne Laufwerk, ohne unter Windows gesperrte Namen
function sicher(p,max=6){if(typeof p!=='string'||!p||p.length>200)return false;const t=p.split('/');if(t.length>max)return false;
  return t.every(s=>/^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$/.test(s)&&!s.endsWith('.')&&!RES.has(s.split('.')[0].toLowerCase()))}
const str=(v,max)=>typeof v==='string'&&v.length>0&&v.length<=max;
function sprach(o,max){const r={};if(o&&typeof o==='object')for(const l of['de','en'])if(typeof o[l]==='string')r[l]=o[l].slice(0,max);return r}
function tags(o){const r={};if(o&&typeof o==='object')for(const l of['de','en'])if(Array.isArray(o[l]))r[l]=o[l].filter(x=>typeof x==='string').slice(0,6).map(x=>x.slice(0,30));return r}
function spiel(g){if(!g||typeof g!=='object')fehler('Eintrag fehlt');
  if(typeof g.id!=='string'||!/^[a-z0-9][a-z0-9-]{0,39}$/.test(g.id))fehler('Kennung');
  if(!str(g.name,60))fehler('Name von '+g.id);if(typeof g.version!=='string'||!/^[0-9A-Za-z][0-9A-Za-z.+-]{0,39}$/.test(g.version))fehler('Version von '+g.id);
  if(typeof g.pfad!=='string'||!g.pfad.endsWith('/')||!sicher(g.pfad.slice(0,-1)))fehler('Pfad von '+g.id);
  if(!sicher(g.start))fehler('Startdatei von '+g.id);
  if(!Array.isArray(g.dateien)||g.dateien.length<1||g.dateien.length>200)fehler('Dateiliste von '+g.id);
  let sum=0;const seen=new Set();const dateien=g.dateien.map(f=>{if(!f||!sicher(f.pfad))fehler('Dateipfad in '+g.id);const k=f.pfad.toLowerCase();if(seen.has(k))fehler('Datei doppelt in '+g.id);seen.add(k);
    if(typeof f.sha256!=='string'||!/^[0-9a-f]{64}$/.test(f.sha256))fehler('Prüfsumme in '+g.id);
    if(!Number.isInteger(f.groesse)||f.groesse<1||f.groesse>MAXDATEI)fehler('Dateigröße in '+g.id);sum+=f.groesse;return{pfad:f.pfad,sha256:f.sha256,groesse:f.groesse}});
  if(sum>MAXSPIEL)fehler('Spiel zu groß: '+g.id);if(!seen.has(g.start.toLowerCase()))fehler('Startdatei nicht in der Dateiliste von '+g.id);
  const r={id:g.id,name:g.name,version:g.version,pfad:g.pfad,start:g.start,dateien,text:sprach(g.text,MAXTEXT),tags:tags(g.tags)};
  if(g.bild!==undefined){if(!sicher(g.bild)||!seen.has(g.bild.toLowerCase()))fehler('Bild von '+g.id);r.bild=g.bild}
  return r}
// Gibt eine bereinigte Kopie zurück (nur bekannte Felder) oder wirft einen Fehler
function gueltig(m){if(!m||typeof m!=='object'||m.format!==1)fehler('Format');
  if(!Array.isArray(m.spiele)||m.spiele.length<1||m.spiele.length>50)fehler('Anzahl der Spiele');
  const spiele=m.spiele.map(spiel);if(new Set(spiele.map(g=>g.id)).size!==spiele.length)fehler('Kennung doppelt');
  const r={format:1,spiele};
  if(m.launcher&&typeof m.launcher==='object'&&typeof m.launcher.version==='string'&&/^[0-9][0-9A-Za-z.+-]{0,39}$/.test(m.launcher.version))r.launcher={version:m.launcher.version};
  return r}
// Kennung eines Spielstands der Dateien: ändert sich genau dann, wenn sich eine Datei ändert
function bauId(g){return crypto.createHash('sha256').update(g.dateien.map(f=>f.pfad+':'+f.sha256).sort().join('\n')).digest('hex')}
// Versionsvergleich „1.2.3“ / „1.2.3-beta“ (eine Vorab-Version ist kleiner als die fertige)
function vergleiche(a,b){const z=v=>{const[k,...p]=String(v).split('-');return{n:k.split('.').map(x=>parseInt(x,10)||0),p:p.join('-')}};const x=z(a),y=z(b);
  for(let i=0;i<Math.max(x.n.length,y.n.length);i++){const d=(x.n[i]||0)-(y.n[i]||0);if(d)return d<0?-1:1}
  if(x.p===y.p)return 0;if(!x.p)return 1;if(!y.p)return -1;return x.p<y.p?-1:1}
module.exports={gueltig,bauId,vergleiche,sicher};
