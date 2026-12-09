// Launcher-Seite. Läuft auf der Website (Spiele-Liste eingebettet und frisch aus spiele.json) und im Windows-Launcher (Daten und Befehle über window.launcher).
// Alle Inhalte werden als Text gesetzt, nie als HTML – im Launcher stammen Namen und Beschreibungen aus dem Netz.
(()=>{'use strict';
const APP=window.launcher&&typeof window.launcher.stand==='function'?window.launcher:null;
const TX={
de:{spielen:'Spielen',version:'Version',mehr:'Weitere Spiele',inst:'Als App installieren',
  instP:'Einmal installieren, danach startet alles wie eine normale App. Updates kommen von selbst.',
  dein:'Dein Gerät',ios:'iPhone & iPad',and:'Android',win:'Windows',
  iosS:['Diese Seite in Safari öffnen','Auf „Teilen“ tippen (Quadrat mit Pfeil)','„Zum Home-Bildschirm“ wählen'],
  andS:['Diese Seite in Chrome öffnen','Oben rechts das Menü ⋮ öffnen','„App installieren“ oder „Zum Startbildschirm hinzufügen“ wählen'],
  jetzt:'Jetzt installieren',
  winP:'Launcher herunterladen und installieren. Beim Start holt er sich neue Versionen der Spiele automatisch.',
  winL:'Für Windows herunterladen',
  winW:'Das Programm ist nicht signiert. Windows warnt deshalb beim ersten Start: „Weitere Informationen“ und dann „Trotzdem ausführen“ wählen.',
  winB:'In Chrome oder Edge auf das Installieren-Symbol in der Adressleiste klicken – oder einfach hier im Browser spielen.',
  liz:'Lizenzen',imp:'Impressum',dat:'Datenschutz',
  pruefe:'Suche nach Updates …',lade:'Aktualisiere auf Version {v} … {p} %',aktuell:'aktuell',
  neu:'gerade aktualisiert',offline:'keine Verbindung – wird später erneut versucht',
  fehler:'Update fehlgeschlagen – wird später erneut versucht',
  fehlt:'Noch nicht geladen – bitte Internetverbindung prüfen',holen:'Herunterladen',
  suchen:'Nach Updates suchen',geprueft:'Zuletzt geprüft: {t}',keineQuelle:'Updates sind aus: Es ist noch keine Website eingetragen.',
  netz:'Die Spiele-Liste konnte nicht geladen werden. Bitte Verbindung prüfen und die Seite neu laden.',lNeu:'Eine neue Version des Launchers ({v}) ist da.',zurSeite:'Zur Website',launcher:'Launcher {v}',leer:'Noch keine Spiele vorhanden.'},
en:{spielen:'Play',version:'Version',mehr:'More games',inst:'Install as an app',
  instP:'Install once and everything starts like a normal app. Updates arrive on their own.',
  dein:'Your device',ios:'iPhone & iPad',and:'Android',win:'Windows',
  iosS:['Open this page in Safari','Tap “Share” (the square with an arrow)','Choose “Add to Home Screen”'],
  andS:['Open this page in Chrome','Open the ⋮ menu in the top right','Choose “Install app” or “Add to Home screen”'],
  jetzt:'Install now',
  winP:'Download and install the launcher. At every start it fetches new versions of the games automatically.',
  winL:'Download for Windows',
  winW:'The program is not signed, so Windows shows a warning at first start: choose “More info” and then “Run anyway”.',
  winB:'In Chrome or Edge, click the install icon in the address bar – or simply play here in the browser.',
  liz:'Licences',imp:'Legal notice',dat:'Privacy',
  pruefe:'Checking for updates …',lade:'Updating to version {v} … {p} %',aktuell:'up to date',
  neu:'just updated',offline:'no connection – will try again later',
  fehler:'update failed – will try again later',
  fehlt:'Not downloaded yet – please check your internet connection',holen:'Download',
  suchen:'Check for updates',geprueft:'Last checked: {t}',keineQuelle:'Updates are off: no website has been set yet.',
  netz:'The list of games could not be loaded. Please check your connection and reload the page.',lNeu:'A new version of the launcher ({v}) is available.',zurSeite:'Open website',launcher:'Launcher {v}',leer:'No games yet.'}};
let D=null,lang='de',instEvt=null,ohneListe=false;const TEILE=new Map();
// Update-Zustand auf der Website und in der Handy-App: z = '' | 'pruefen' | 'laden', m = Meldung danach ('aktuell', 'neu', 'offline', 'fehler'), p = Fortschritt 0..1
const WEB={z:'',m:'',p:0,zeit:0,reg:null,wach:0,lauf:false,hatte:false,fertig:''};
try{const l=localStorage.getItem('launcher-sprache');lang=l==='de'||l==='en'?l:(/^de/i.test(navigator.language||'de')?'de':'en')}catch(e){lang=/^de/i.test(navigator.language||'de')?'de':'en'}
const $=s=>document.querySelector(s);
const t=(k,o)=>{let s=TX[lang][k];if(s===undefined)s=TX.de[k];if(o&&typeof s==='string')for(const n in o)s=s.replace('{'+n+'}',o[n]);return s};
const lt=o=>o&&typeof o==='object'?(o[lang]||o.de||o.en||''):(typeof o==='string'?o:'');
function el(tag,cls,txt){const e=document.createElement(tag);if(cls)e.className=cls;if(txt!==undefined&&txt!==null)e.textContent=txt;return e}
const NS='http://www.w3.org/2000/svg';
function svg(d,vb){const s=document.createElementNS(NS,'svg');s.setAttribute('viewBox',vb||'0 0 24 24');s.setAttribute('aria-hidden','true');for(const p of[].concat(d)){const e=document.createElementNS(NS,'path');e.setAttribute('d',p);s.appendChild(e)}return s}
const PLAY='M7 4.5v15a1 1 0 0 0 1.5.86l12.5-7.5a1 1 0 0 0 0-1.72L8.5 3.64A1 1 0 0 0 7 4.5z';
const mb=n=>(n/1048576).toFixed(n<10485760?1:0).replace('.',lang==='de'?',':'.')+' MB';
// Nur eigene, relative Adressen zulassen (Bilder, Spielstart) – im Launcher zusätzlich file:
const okUrl=u=>typeof u==='string'&&u.length<600&&(APP?/^file:\/\//.test(u):/^[A-Za-z0-9._\-\/]+$/.test(u)&&!u.includes('..')&&u[0]!=='/');

function karte(g,gross){const k=el('article','karte');k.dataset.id=g.id;
  const b=el('div','bild');if(okUrl(g.bild)){const i=el('img');i.alt='';i.decoding='async';i.src=g.bild;b.appendChild(i)}k.appendChild(b);
  const f=el('div','info');f.appendChild(el(gross?'h1':'h3','titel',g.name));
  const tg=lt(g.tags)||[];if(Array.isArray(tg)&&tg.length){const u=el('ul','tags');for(const x of tg.slice(0,6))u.appendChild(el('li','',String(x)));f.appendChild(u)}
  const tx=lt(g.text);if(tx)f.appendChild(el('p','text',tx));
  const st=el('p','stand'),ba=el('div','balken');ba.appendChild(el('i'));ba.hidden=true;f.appendChild(st);f.appendChild(ba);
  let kn;if(APP){kn=el('button','big');kn.type='button';kn.addEventListener('click',()=>{const z=kn.dataset.z;if(z==='fehlt')APP.pruefen();else if(z==='bereit')APP.spielen(g.id)})}
  else{kn=el('a','big');if(okUrl(g.start))kn.href=g.start;kn.addEventListener('click',e=>{if(WEB.z==='laden')e.preventDefault()})}
  kn.appendChild(svg(PLAY));kn.appendChild(el('span','',t('spielen')));f.appendChild(kn);k.appendChild(f);
  TEILE.set(g.id,{st,ba,kn});zeigeStand(g);return k}

function zeigeStand(g){const p=TEILE.get(g.id);if(!p)return;const{st,ba,kn}=p;st.textContent='';const v=el('span','',t('version')+' ');v.appendChild(el('b','',g.version||'–'));
  if(!APP){const z=WEB.z,m=WEB.m,pr=Math.max(0,Math.min(100,Math.round(WEB.p*100))),punkt=c=>st.appendChild(el('i','punkt'+(c?' '+c:'')));ba.hidden=z!=='laden';kn.classList.toggle('aus',z==='laden');
    if(z==='laden'){punkt('dreh');st.appendChild(el('span','',t('lade',{v:g.version||'',p:pr})));ba.firstChild.style.width=pr+'%'}
    else{if(z==='pruefen')punkt('dreh');else if(m)punkt(m==='offline'?'aus':m==='fehler'?'warn':'');st.appendChild(v);if(z==='pruefen')st.appendChild(el('span','','· '+t('pruefe')));else if(m)st.appendChild(el('span','','· '+t(m)))}
    kn.lastChild.textContent=z==='laden'?pr+' %':t('spielen');kn.firstChild.style.display=z==='laden'?'none':'';if(z==='laden')kn.setAttribute('aria-disabled','true');else kn.removeAttribute('aria-disabled');return}
  const z=g.zustand||'bereit',m=g.meldung||'';kn.dataset.z=z;const punkt=c=>st.appendChild(el('i','punkt '+c));let txt=t('spielen');
  ba.hidden=z!=='laden';
  if(z==='pruefen'){punkt('dreh');st.appendChild(el('span','',t('pruefe')))}
  else if(z==='laden'){const pr=Math.max(0,Math.min(100,Math.round((g.fortschritt||0)*100)));punkt('dreh');st.appendChild(el('span','',t('lade',{v:g.neu||'',p:pr})));ba.firstChild.style.width=pr+'%';txt=pr+' %'}
  else if(z==='fehlt'){punkt('warn');st.appendChild(el('span','',t('fehlt')));txt=t('holen')}
  else{punkt(m==='offline'||!m?'aus':m==='fehler'?'warn':'');st.appendChild(v);if(m)st.appendChild(el('span','','· '+t(m)+((m==='fehler'||m==='offline')&&typeof g.grund==='string'&&g.grund?' ('+g.grund.slice(0,70)+')':'')))}
  kn.lastChild.textContent=txt;kn.disabled=z==='pruefen'||z==='laden';kn.firstChild.style.display=z==='laden'||z==='fehlt'?'none':''}

/* ---- Installieren (nur Website) ---- */
const ua=navigator.userAgent||'',IOS=/iPad|iPhone|iPod/.test(ua)||(navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1),AND=/Android/i.test(ua),WIN=/Windows/i.test(ua);
const alsApp=()=>{try{return matchMedia('(display-mode: standalone)').matches||matchMedia('(display-mode: fullscreen)').matches||navigator.standalone===true}catch(e){return false}};
const IC={ios:['M8 3h8a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z','M11 18h2'],and:['M7 3h10a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z','M10 6h4'],win:['M3 5h18v11H3z','M9 20h6','M12 16v4']};
function geraet(k){const c=el('div','geraet');const h=el('h3');h.appendChild(svg(IC[k]));h.appendChild(el('span','',t(k)));c.appendChild(h);
  const liste=a=>{const o=el('ol');for(const s of a)o.appendChild(el('li','',s));c.appendChild(o)};
  const knopf=()=>{if(!instEvt)return;const b=el('button','big blue klein',t('jetzt'));b.type='button';b.addEventListener('click',()=>{const e=instEvt;if(!e)return;instEvt=null;try{e.prompt()}catch(x){}b.remove()});c.appendChild(b)};
  if(k==='ios')liste(t('iosS'));
  else if(k==='and'){liste(t('andS'));knopf()}
  else{const w=D&&D.launcher&&D.launcher.windows;
    if(w&&okUrl(w.datei)){c.appendChild(el('p','',t('winP')));c.appendChild(el('small','',t('winW')));const a=el('a','big blue klein',t('winL')+(w.groesse?' ('+mb(w.groesse)+')':''));a.href=w.datei;a.setAttribute('download','');c.appendChild(a)}
    else{c.appendChild(el('p','',t('winB')));knopf()}}
  return c}
function zeigeInst(){const s=$('#inst');if(APP||alsApp()||!D){s.hidden=true;return}
  s.hidden=false;$('#instH').textContent=t('inst');$('#instP').textContent=t('instP');const g=$('#geraete');g.textContent='';
  const ich=IOS?'ios':AND?'and':WIN?'win':'';const r=['ios','and','win'].sort((a,b)=>(b===ich)-(a===ich));
  for(const k of r){const c=geraet(k);if(k===ich){c.classList.add('ich');c.appendChild(el('span','dein',t('dein')))}g.appendChild(c)}}

function zeigeFuss(){const f=$('#fuss');f.textContent='';const link=(txt,href)=>{const a=el('a','',txt);a.href=href;f.appendChild(a)};
  if(APP){const a=D&&D.app||{};const b=el('button','still',t('suchen'));b.type='button';b.disabled=!a.quelle||!!a.pruefen;b.addEventListener('click',()=>APP.pruefen());f.appendChild(b);
    f.appendChild(el('span','',!a.quelle?t('keineQuelle'):a.geprueft?t('geprueft',{t:new Date(a.geprueft).toLocaleTimeString(lang==='de'?'de-DE':'en-GB',{hour:'2-digit',minute:'2-digit'})}):''));
    const r=el('span','rechts',t('launcher',{v:a.version||''}));f.appendChild(r);
    if(a.quelle){const w=el('button','still',t('zurSeite'));w.type='button';w.addEventListener('click',()=>APP.website());f.appendChild(w)}return}
  if(SWOK){const b=el('button','still',t('suchen'));b.type='button';b.id='suchen';b.disabled=!!WEB.z;b.addEventListener('click',()=>webPruefen());f.appendChild(b);
    if(WEB.zeit)f.appendChild(el('span','',t('geprueft',{t:new Date(WEB.zeit).toLocaleTimeString(lang==='de'?'de-DE':'en-GB',{hour:'2-digit',minute:'2-digit'})})))}
  if(D&&typeof D.autor==='string'&&D.autor)f.appendChild(el('span','','© '+D.autor.slice(0,40)));link(t('liz'),'LIZENZEN.txt');const L=D&&D.links||{};if(okUrl(L.impressum))link(t('imp'),L.impressum);if(okUrl(L.datenschutz))link(t('dat'),L.datenschutz);
  if(D&&D.stand)f.appendChild(el('span','rechts',D.stand))}

function zeigeHinweis(){const h=$('#hinweis');const n=APP&&D&&D.app&&D.app.neu;if(!n){h.hidden=true;return}
  h.hidden=false;h.textContent='';h.appendChild(el('span','',t('lNeu',{v:n.version||''})));const b=el('button','big blue klein',t('zurSeite'));b.type='button';b.addEventListener('click',()=>APP.website());h.appendChild(b)}

function zeige(){document.documentElement.lang=lang;for(const b of document.querySelectorAll('#sprache button')){b.classList.toggle('on',b.dataset.l===lang);b.setAttribute('aria-pressed',b.dataset.l===lang?'true':'false')}
  if(!D){if(ohneListe)$('#lead').textContent=t('netz');return}if(D.name){$('#marke').textContent=D.name;document.title=D.name}$('#lead').textContent=lt(D.text);
  TEILE.clear();const sp=Array.isArray(D.spiele)?D.spiele:[],held=$('#held'),regal=$('#regal');held.textContent='';regal.textContent='';
  if(sp.length)held.appendChild(karte(sp[0],true));else held.appendChild(el('p','lead',t('leer')));
  $('#mehr').hidden=sp.length<2;$('#mehrH').textContent=t('mehr');for(const g of sp.slice(1))regal.appendChild(karte(g,false));
  zeigeInst();zeigeFuss();zeigeHinweis()}

// Im Launcher kommen laufend Zustände (Prüfen, Laden, fertig). Nur neu aufbauen, wenn sich die Spieleliste ändert – sonst nur die Zeilen auffrischen.
const sig=d=>d&&Array.isArray(d.spiele)?d.spiele.map(g=>[g.id,g.name,g.bild].join('|')).join(';'):'';
function setze(d){const neuBau=sig(d)!==sig(D)||!TEILE.size;D=d;if(neuBau)zeige();else{for(const g of D.spiele)zeigeStand(g);zeigeFuss();zeigeHinweis()}}

/* ---- Updates auf der Website und in der Handy-App ----
   Der Offline-Speicher (sw.js) holt jede neue Fassung komplett (Launcher-Seite und Spiele). Hier wird das sichtbar gemacht
   und lässt sich von Hand anstoßen: „Nach Updates suchen“ → „Aktualisiere auf Version … 40 %“ → „gerade aktualisiert“. */
const SWOK=!APP&&'serviceWorker' in navigator&&(location.protocol==='https:'||location.hostname==='localhost'||location.hostname==='127.0.0.1');
let webListe=async()=>false;
function webSetze(o){Object.assign(WEB,o);clearTimeout(WEB.wach);
  // Kommt 40 Sekunden lang kein Fortschritt, den Spielen-Knopf wieder freigeben (das Laden läuft im Hintergrund weiter)
  if(WEB.z==='laden')WEB.wach=setTimeout(()=>webSetze({z:'',m:'fehler',zeit:Date.now()}),40000);
  if(D&&Array.isArray(D.spiele)){for(const g of D.spiele)zeigeStand(g);zeigeFuss()}}
function webFertig(marke){if(marke)WEB.fertig=marke;webSetze({z:'',m:'neu',zeit:Date.now()});webListe()}
function webPost(e){const d=e.data;if(!d||d.launcher!==1||!WEB.hatte)return; // ohne bisherigen Offline-Speicher ist es die erste Einrichtung – die läuft still
  if(d.z==='laden'){if(d.marke!==WEB.fertig&&(!WEB.reg||WEB.reg.installing)&&(WEB.z!=='laden'||(d.p||0)>=WEB.p))webSetze({z:'laden',p:Math.max(d.p||0,WEB.z==='laden'?WEB.p:0)})}
  else if(d.z==='fertig')webFertig(d.marke);
  else if(d.z==='fehler'&&WEB.z==='laden')webSetze({z:'',m:'fehler',zeit:Date.now()})}
function webHorch(reg){if(reg.bdHorcht)return;reg.bdHorcht=true;
  const an=w=>{if(!w||w.bdHorcht)return;w.bdHorcht=true;w.addEventListener('statechange',()=>{if(!WEB.hatte)return;if(w.state==='activated'&&WEB.m!=='neu')webFertig();else if(w.state==='redundant'&&WEB.z==='laden')webSetze({z:'',m:'fehler',zeit:Date.now()})})};
  reg.addEventListener('updatefound',()=>{an(reg.installing);if(WEB.hatte&&WEB.z!=='laden')webSetze({z:'laden',p:0,m:''})});an(reg.installing)}
async function webPruefen(schon){if(WEB.lauf||WEB.z==='laden')return;WEB.lauf=true;let m='aktuell';
  try{if(WEB.z!=='laden')webSetze({z:'pruefen',m:''});
    // Ist das Netz wirklich da? Ein Teilabruf geht am Offline-Speicher vorbei (der würde sonst mit der gespeicherten Fassung antworten)
    if(SWOK){let on=navigator.onLine!==false;if(on){const ac=new AbortController(),tm=setTimeout(()=>ac.abort(),6000);try{on=(await fetch('spiele.json',{cache:'no-store',headers:{range:'bytes=0-0'},signal:ac.signal})).ok}catch(e){on=false}clearTimeout(tm)}
      if(!on){if(WEB.z!=='laden')webSetze({z:'',m:'offline',zeit:Date.now()});return}}
    if(!schon)await webListe();
    const reg=SWOK?WEB.reg||await navigator.serviceWorker.getRegistration():null;
    if(reg){WEB.reg=reg;webHorch(reg);
      // Die Datei sw.js ändert sich mit jedem Inhalt der Website: Findet der Browser eine neue, lädt er alles frisch in den Offline-Speicher
      if(!reg.installing){try{await Promise.race([reg.update(),new Promise((z,n)=>setTimeout(n,15000))])}catch(e){m='offline'}}
      if(WEB.z==='laden')return;if(WEB.m==='neu'&&WEB.z===''){return}
      if(reg.installing&&WEB.hatte){webHorch(reg);webSetze({z:'laden',p:0,m:''});return}}
    else if(navigator.onLine===false)m='offline';
    webSetze({z:'',m,zeit:Date.now()})}
  catch(e){webSetze({z:'',m:'fehler',zeit:Date.now()})}finally{WEB.lauf=false}}

$('#sprache').addEventListener('click',e=>{const b=e.target.closest('button[data-l]');if(!b)return;lang=b.dataset.l==='en'?'en':'de';try{localStorage.setItem('launcher-sprache',lang)}catch(x){}zeige()});
if(APP){document.body.classList.add('app');APP.on(d=>setze(d));APP.stand().then(d=>setze(d)).catch(()=>{})}
else{
  // Sofort mit der eingebetteten Liste anzeigen, dann die Liste frisch holen (am Zwischenspeicher des Browsers vorbei) und bei Abweichung neu anzeigen
  const ausListe=m=>({name:m.name,text:m.seite&&m.seite.text,links:m.seite&&m.seite.links,stand:m.seite&&m.seite.stand,autor:m.seite&&m.seite.autor,launcher:m.launcher,
    spiele:(Array.isArray(m.spiele)?m.spiele:[]).map(g=>({id:g.id,name:g.name,version:g.version,text:g.text,tags:g.tags,bild:g.bild?g.pfad+g.bild:'',start:g.pfad+g.start}))});
  let roh='';try{roh=document.getElementById('liste').textContent;const m=JSON.parse(roh);if(m&&m.spiele){D=ausListe(m);roh=JSON.stringify(m)}}catch(e){}
  webListe=async()=>{for(const cache of['no-store','default']){const ac=new AbortController(),tm=setTimeout(()=>ac.abort(),8000);
    try{const r=await fetch('spiele.json',{cache,signal:ac.signal});if(!r.ok)throw 0;const m=JSON.parse(await r.text()),n=JSON.stringify(m);if(!D||n!==roh){roh=n;D=ausListe(m);zeige()}return true}catch(e){}finally{clearTimeout(tm)}}return false};
  webListe().then(ok=>{if(!ok&&!D){ohneListe=true;zeige()}});
  addEventListener('beforeinstallprompt',e=>{e.preventDefault();instEvt=e;zeigeInst()});addEventListener('appinstalled',()=>{instEvt=null;$('#inst').hidden=true});
  // Offline-fähig machen und Updates holen (nur über https oder beim lokalen Testen)
  if(SWOK){const S=navigator.serviceWorker;WEB.hatte=!!S.controller;S.addEventListener('message',webPost);
    addEventListener('load',()=>S.register('sw.js',{updateViaCache:'none'}).then(r=>{WEB.reg=r;webHorch(r);if(WEB.z==='laden'&&!r.installing)webSetze({z:''});webPruefen(true)}).catch(()=>{}));
    // Die Handy-App bleibt oft tagelang offen im Hintergrund: beim Zurückkommen von selbst nachsehen
    const wieder=()=>{if(document.visibilityState==='visible'&&Date.now()-WEB.zeit>60000)webPruefen()};document.addEventListener('visibilitychange',wieder);addEventListener('pageshow',e=>{if(e.persisted)webPruefen()})}}
zeige();
})();
