// Erfolgsliste und Bilder für Steamworks: node tools/steam-erfolge.js
// Schreibt steam/erfolge.csv (Steam-Name, Name und Beschreibung auf Deutsch und Englisch, Belohnung im Spiel) und je Erfolg zwei Bilder
// (64 × 64, farbig = geschafft, grau = offen) nach steam/erfolge-bilder/. Die Liste kommt direkt aus dem Spiel (ACH), Texte über die Übersetzung des Spiels.
// Steam-Name = BD_ + Kennung im Spiel (dieselbe Regel steht in steam/main.js). Nach jeder Änderung an ACH neu ausführen; tests/steam.js prüft, dass die Liste passt.
const L=require('../tests/lib.js');const fs=require('fs'),path=require('path');
const apiName=id=>'BD_'+String(id).toUpperCase().replace(/[^A-Z0-9_]/g,'_');
const HOOK='ACHL:()=>ACH.map(a=>({id:a.id,n:a.n,d:a.d,tr:a.tr,ti:a.ti,tn:a.tn,c:a.c,g:a.g,b:a.b})),trx:s=>tr(s),';
const OUT=path.join(__dirname,'..','steam'),IMG=path.join(OUT,'erfolge-bilder');
// Zeichnet ein Abzeichen: Farbe nach Stufe (Bronze … Diamant), große römische Zahl, Anfangsbuchstaben der Reihe
const MALEN=(A)=>{const ROM=['I','II','III','IV','V','VI','VII','VIII'];const FARBE=[['#e8a265','#7a4520'],['#e6edf5','#6f7c8c'],['#ffd86a','#a8700c'],['#9ef3ff','#1d7d9c'],['#d7b6ff','#6a3bb5'],['#ff9fb0','#a3263f'],['#b0ffbf','#1f8a3a'],['#ffffff','#56607a']];
  const bild=(a,grau)=>{const c=document.createElement('canvas');c.width=c.height=64;const k=c.getContext('2d');const [h,d]=FARBE[Math.min(a.ti,FARBE.length-1)];
    const g=k.createLinearGradient(0,0,0,64);g.addColorStop(0,grau?'#8a8f99':h);g.addColorStop(1,grau?'#3a3e46':d);
    k.fillStyle='#10131b';k.beginPath();k.roundRect(0,0,64,64,12);k.fill();k.fillStyle=g;k.beginPath();k.roundRect(3,3,58,58,10);k.fill();
    k.strokeStyle='rgba(255,255,255,.35)';k.lineWidth=2;k.beginPath();k.roundRect(6,6,52,52,8);k.stroke();
    k.fillStyle=grau?'#d9dce2':'#141821';k.textAlign='center';k.textBaseline='middle';const r=ROM[a.ti]||String(a.ti+1);
    k.font='bold '+(r.length>2?20:26)+'px Bungee, Rubik, sans-serif';k.fillText(r,32,27);
    const kurz=a.tr.replace(/[^A-Za-zÄÖÜäöü ]/g,'').split(/\s+/).map(w=>w.slice(0,1)).join('').slice(0,2).toUpperCase()||a.tr.slice(0,2).toUpperCase();
    const t=a.tr.length<=9?a.tr.toUpperCase():kurz;let fs=13;k.font='bold '+fs+'px Rubik, sans-serif';while(fs>8&&k.measureText(t).width>48){fs--;k.font='bold '+fs+'px Rubik, sans-serif'}k.fillText(t,32,48);return c.toDataURL('image/png')};
  return A.map(a=>({id:a.id,an:bild(a,false),aus:bild(a,true)}))};
(async()=>{const liste={};for(const lang of['de','en']){
  const t=await L.open({patch:s=>s.replace('window.__T={','window.__T={'+HOOK),ls:{'blechduell-opt':JSON.stringify({mode:'solo',nick:'X',lang}),'blechduell-prog':JSON.stringify({tut:2,day:'x'})}});
  liste[lang]=await t.p.evaluate(()=>__T.ACHL().map(a=>({...a,N:__T.trx(a.n),D:__T.trx(a.d),T:__T.trx(a.tr)})));
  if(lang==='de'){fs.rmSync(IMG,{recursive:true,force:true});fs.mkdirSync(IMG,{recursive:true});
    const B=await t.p.evaluate(MALEN,liste.de);for(const b of B){fs.writeFileSync(path.join(IMG,apiName(b.id)+'.png'),Buffer.from(b.an.split(',')[1],'base64'));fs.writeFileSync(path.join(IMG,apiName(b.id)+'_grau.png'),Buffer.from(b.aus.split(',')[1],'base64'))}}
  await t.close()}
  const de=liste.de,en=liste.en;if(de.length!==en.length||de.some((a,i)=>a.id!==en[i].id))throw new Error('Deutsche und englische Liste passen nicht zusammen');
  const namen=de.map(a=>apiName(a.id));if(new Set(namen).size!==namen.length)throw new Error('Steam-Namen doppelt');
  const q=v=>'"'+String(v).replace(/"/g,'""')+'"';const lohn=a=>[a.c?a.c+' Coins':'',a.g?a.g+' Juwelen':'',a.b?'Kiste '+a.b:''].filter(Boolean).join(' + ');
  const rows=[['Steam-Name','Name (Deutsch)','Beschreibung (Deutsch)','Name (Englisch)','Beschreibung (Englisch)','Belohnung im Spiel','Bild geschafft','Bild offen']]
    .concat(de.map((a,i)=>[namen[i],a.N,a.D,en[i].N,en[i].D,lohn(a),'erfolge-bilder/'+namen[i]+'.png','erfolge-bilder/'+namen[i]+'_grau.png']));
  fs.writeFileSync(path.join(OUT,'erfolge.csv'),'﻿'+rows.map(r=>r.map(q).join(';')).join('\r\n')+'\r\n');
  console.log(de.length+' Erfolge → steam/erfolge.csv, '+(de.length*2)+' Bilder → steam/erfolge-bilder/')})().catch(e=>{console.error(e);process.exit(1)});
