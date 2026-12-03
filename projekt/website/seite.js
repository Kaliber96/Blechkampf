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
  neu:'gerade aktualisiert',offline:'keine Verbindung – Updates beim nächsten Start',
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
  neu:'just updated',offline:'no connection – updates at the next start',
  fehler:'update failed – will try again later',
  fehlt:'Not downloaded yet – please check your internet connection',holen:'Download',
  suchen:'Check for updates',geprueft:'Last checked: {t}',keineQuelle:'Updates are off: no website has been set yet.',
  netz:'The list of games could not be loaded. Please check your connection and reload the page.',lNeu:'A new version of the launcher ({v}) is available.',zurSeite:'Open website',launcher:'Launcher {v}',leer:'No games yet.'}};
let D=null,lang='de',instEvt=null,ohneListe=false;const TEILE=new Map();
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
  else{kn=el('a','big');if(okUrl(g.start))kn.href=g.start}
  kn.appendChild(svg(PLAY));kn.appendChild(el('span','',t('spielen')));f.appendChild(kn);k.appendChild(f);
  TEILE.set(g.id,{st,ba,kn});zeigeStand(g);return k}

function zeigeStand(g){const p=TEILE.get(g.id);if(!p)return;const{st,ba,kn}=p;st.textContent='';const v=el('span','',t('version')+' ');v.appendChild(el('b','',g.version||'–'));
  if(!APP){st.appendChild(v);return}
  const z=g.zustand||'bereit',m=g.meldung||'';kn.dataset.z=z;const punkt=c=>st.appendChild(el('i','punkt '+c));let txt=t('spielen');
  ba.hidden=z!=='laden';
  if(z==='pruefen'){punkt('dreh');st.appendChild(el('span','',t('pruefe')))}
  else if(z==='laden'){const pr=Math.max(0,Math.min(100,Math.round((g.fortschritt||0)*100)));punkt('dreh');st.appendChild(el('span','',t('lade',{v:g.neu||'',p:pr})));ba.firstChild.style.width=pr+'%';txt=pr+' %'}
  else if(z==='fehlt'){punkt('warn');st.appendChild(el('span','',t('fehlt')));txt=t('holen')}
  else{punkt(m==='offline'||!m?'aus':m==='fehler'?'warn':'');st.appendChild(v);if(m)st.appendChild(el('span','','· '+t(m)))}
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

$('#sprache').addEventListener('click',e=>{const b=e.target.closest('button[data-l]');if(!b)return;lang=b.dataset.l==='en'?'en':'de';try{localStorage.setItem('launcher-sprache',lang)}catch(x){}zeige()});
if(APP){document.body.classList.add('app');APP.on(d=>setze(d));APP.stand().then(d=>setze(d)).catch(()=>{})}
else{
  // Sofort mit der eingebetteten Liste anzeigen, dann die Liste frisch holen (am Zwischenspeicher des Browsers vorbei) und bei Abweichung neu anzeigen
  const ausListe=m=>({name:m.name,text:m.seite&&m.seite.text,links:m.seite&&m.seite.links,stand:m.seite&&m.seite.stand,autor:m.seite&&m.seite.autor,launcher:m.launcher,
    spiele:(Array.isArray(m.spiele)?m.spiele:[]).map(g=>({id:g.id,name:g.name,version:g.version,text:g.text,tags:g.tags,bild:g.bild?g.pfad+g.bild:'',start:g.pfad+g.start}))});
  let roh='';try{roh=document.getElementById('liste').textContent;const m=JSON.parse(roh);if(m&&m.spiele)D=ausListe(m)}catch(e){}
  (async()=>{for(const cache of['no-store','default']){try{const r=await fetch('spiele.json',{cache});if(!r.ok)throw 0;const txt=await r.text(),m=JSON.parse(txt);if(D&&JSON.stringify(m)===JSON.stringify(JSON.parse(roh)))return;D=ausListe(m);zeige();return}catch(e){}}if(!D){ohneListe=true;zeige()}})();
  addEventListener('beforeinstallprompt',e=>{e.preventDefault();instEvt=e;zeigeInst()});addEventListener('appinstalled',()=>{instEvt=null;$('#inst').hidden=true});
  // Offline-fähig machen und Updates holen (nur über https oder beim lokalen Testen)
  if('serviceWorker' in navigator&&(location.protocol==='https:'||location.hostname==='localhost'||location.hostname==='127.0.0.1'))addEventListener('load',()=>navigator.serviceWorker.register('sw.js',{updateViaCache:'none'}).catch(()=>{}))}
zeige();
})();
