// Anzeige und Englisch (seit 0.34): Symbole der Fähigkeiten, Perk-Tafel in der Lobby, groß geschriebene Namen auf Englisch, Esc im Hauptmenü,
// Pause-Fenster, Reiter im Arsenal und im Shop.
// Mit 0.33 schlagen 13 der 24 Prüfungen fehl; es bestehen dort nur die fünf Prüfungen, ob das Match startet, die drei Gegenproben (Tafel gemalt,
// Schilder gemalt, Esc im leeren Hauptmenü), „Pause-Fenster passt am kleinsten Handy ins Bild“, „Deutsch: Jeder Reiter steht in einer Zeile“
// (auf Deutsch ragte das Wort dort aus dem Knopf, statt umzubrechen) und „keine Fehlermeldungen“.
// Seit 0.35 Abschnitt 6: Hauptmenü mit Match-Auswahl (nach „Solo“ und nach jedem Match) – die linke Spalte steht ganz im Bild. Mit 0.34 schlagen beide Prüfungen fehl.
const L=require('./lib'),{check,done}=L;
// Vor dem Spiel geladen: schreibt mit, was wirklich gemalt wird – nach der Übersetzung des Spiels, mit Schrift und Größe der Zeichenfläche.
// Nur solange window.__mal eine Liste ist.
const VOR=`<script>(()=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;P.fillText=function(t){const m=window.__mal;if(m){const c=this.canvas;m.push({t:String(t),f:this.font,w:c?c.width:0,h:c?c.height:0})}return o.apply(this,arguments)}})();</script>`;
// Nur in der Test-Kopie: Fähigkeiten, Ereignisse, Wandwaffen und Gun-Game-Stufen lesen, übersetzen, Sprache wechseln, pausieren, zurück ins Menü
const HOOK='ups:()=>UPS.map(u=>({id:u.id,n:u.n,d:u.d,r:RAR[u.r].n})),evs:()=>EVENTS.map(e=>e.id),badge:id=>badgeImg(id),ev:id=>evImg(id),trx:s=>tr(s),lang:l=>setLang(l),'+
  'pause:v=>togglePause(v),zuMenue:()=>toMenu(),zwl:()=>ZWL.map(z=>z.n),ggl:()=>GGL.map((_,i)=>ggE(i).n),ggAuf:lv=>ggSet(localPlayers()[0],lv),';
const pat=s=>s.replace('<script>',()=>VOR+'<script>').replace('window.__T={','window.__T={'+HOOK);
const PR={tut:2,xp:900000,day:'x',coins:50000,gems:300},OP=lang=>({mode:'solo',nick:'Test',gfx:'schnell',lang,bots:1,diff:'leicht'});
const open=async(lang,o)=>{const t=await L.open(Object.assign({vp:{width:1280,height:720},patch:pat,ladeMs:90000,ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP(lang))}},o||{}));await L.toMenu(t);return t};
const warte=async(p,fn,arg,ms=15000)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const fehler=[];
// Perk-Tafel: die Texte des letzten Malgangs nach Karten ordnen (Name in Bungee, Seltenheit fett in 16 px – der Browser meldet „bold“ –, darunter die Beschreibung)
const TAFEL=()=>{const Z=window.__mal.filter(q=>q.w===2048&&q.h>=900);let s=-1;for(let i=0;i<Z.length;i++)if(/Bungee/.test(Z[i].f)&&parseFloat(Z[i].f)>30)s=i;if(s<0)return null;
  const K=[];let k=null;for(const q of Z.slice(s+1)){if(/Bungee/.test(q.f)){if(!k||k.s!==null){k={n:[],s:null,d:[]};K.push(k)}k.n.push(q.t)}else if(/^(700|bold) 16px/.test(q.f)){if(k)k.s=q.t}else if(k&&k.s!==null)k.d.push(q.t)}
  return{gaenge:Z.filter(q=>/Bungee/.test(q.f)&&parseFloat(q.f)>30).length,karten:K.map(k=>({n:k.n.reduce((a,b)=>a.endsWith('-')?a+b:a+' '+b),s:k.s,d:k.d.join(' ')}))}};
// Vergleich mit der Vorlage: Jede Fähigkeit hat genau eine Karte mit vollem Namen, ihrer Seltenheit und der ganzen Beschreibung
const tafelPruef=async(p,en)=>{await warte(p,()=>window.__mal.filter(q=>q.w===2048&&q.h>=900&&/Bungee/.test(q.f)&&parseFloat(q.f)>30).length>=2,null,20000);
  const T=await p.evaluate(TAFEL);await p.evaluate(()=>{window.__mal=null});if(!T)return null;
  return p.evaluate(([en,T])=>{const U=__T.ups(),x=s=>(en?__T.trx(s):s).replace(/\u00ad/g,'');
    const schlecht=[];for(const u of U){const k=T.karten.find(k=>k.n===x(u.n));if(!k)schlecht.push(u.id+': Name fehlt oder ist gekürzt');else if(k.d!==x(u.d))schlecht.push(u.id+': Beschreibung endet mit „'+k.d.slice(-30)+'“');else if(k.s!==x(u.r))schlecht.push(u.id+': Seltenheit '+k.s)}
    return{karten:T.karten.length,soll:U.length,gaenge:T.gaenge,schlecht,deutsch:en?T.karten.filter(k=>/[äöüß]|\b(und|der|die|mit|für|wieder|nach|durch|Schaden|Leben|Kugeln|dein|deine|eine|wird|bei|auf|nur|alle)\b/.test(k.n+' '+k.d)).map(k=>k.n):[]}},[en,T])};
// Reiter: kleinster Abstand zwischen Text und Knopfrand (über 0 = Text liegt ganz im Knopf), Zahl der Textzeilen und Höhe des Knopfs
const REITER=sel=>[...document.querySelectorAll(sel+' button')].filter(b=>b.getClientRects().length).map(b=>{const g=document.createRange();g.selectNodeContents(b);const a=g.getBoundingClientRect(),r=b.getBoundingClientRect();
  return{t:b.textContent,rand:Math.round(Math.min(a.left-r.left,r.right-a.right)*10)/10,zeilen:new Set([...g.getClientRects()].map(q=>Math.round(q.top))).size,h:Math.round(r.height)}});
(async()=>{
  console.log('\n1 · Symbole der Fähigkeiten laden als Bild');
  // Bis 0.33 hatten 15 der 44 Zeichnungen eine doppelte Angabe (stroke-width). Auf den Upgrade-Karten stört das nicht, als eigenständiges Bild ist die
  // Zeichnung damit ungültig: Im Match fehlte das Abzeichen unten links, auf der Perk-Tafel stand ein leeres Feld, zwei Ereignisse hatten kein Bild.
  let t=await open('de'),p=t.p;
  {const r=await p.evaluate(()=>{const lade=(id,im)=>new Promise(res=>{if(!im)return res([id,0]);const f=()=>res([id,im.naturalWidth]);if(im.complete)f();else{im.addEventListener('load',f);im.addEventListener('error',f);setTimeout(f,8000)}});
     return Promise.all([Promise.all(__T.ups().map(u=>lade(u.id,__T.badge(u.id)))),Promise.all(__T.evs().map(id=>lade(id,__T.ev(id))))])});
   const f0=r[0].filter(x=>!x[1]).map(x=>x[0]),f1=r[1].filter(x=>!x[1]).map(x=>x[0]);
   check(r[0].length>=44&&f0.length===0,`Alle ${r[0].length} Abzeichen laden (bis 0.33 fehlten 15)`,f0);
   check(r[1].length>=6&&f1.length===0,`Alle ${r[1].length} Ereignis-Bilder laden (bis 0.33 fehlten Mondschwerkraft und Mini-Roboter)`,f1)}

  console.log('\n2 · Perk-Tafel in der Lobby: Namen und Beschreibungen ganz und in der richtigen Sprache');
  // Die Tafel steht in der Trainings-Karte, im Tutorial und in der Online-Lobby. Bis 0.33: Namen Buchstabe für Buchstabe gekürzt („Geisterkug“),
  // Beschreibungen nach zwei Zeilen mitten im Satz beendet, auf Englisch halb deutsche Sätze (erst in Zeilen geteilt, dann zeilenweise übersetzt).
  await p.evaluate(()=>{window.__mal=[]});check(await L.start(t,'train'),'Training startet');
  {const r=await tafelPruef(p,false);check(!!r&&r.gaenge>=2&&r.karten===r.soll,'Gegenprobe: Die Tafel ist gemalt, eine Karte je Fähigkeit',r&&{karten:r.karten,soll:r.soll});
   check(!!r&&r.schlecht.length===0,'Deutsch: Jede Karte zeigt den ganzen Namen und die ganze Beschreibung (bis 0.33: 29 von 44 Karten gekürzt)',r&&{anzahl:r.schlecht.length,beispiele:r.schlecht.slice(0,3)})}
  await p.evaluate(()=>{__T.zuMenue()});await warte(p,()=>__T.G().mode==='demo'&&document.querySelector('#menu').classList.contains('on'));
  await p.evaluate(()=>{__T.lang('en');window.__mal=[]});check(await L.start(t,'train'),'Training startet auf Englisch');
  {const r=await tafelPruef(p,true);
   check(!!r&&r.karten===r.soll&&r.schlecht.length===0,'Englisch: Jede Karte zeigt den ganzen englischen Namen und die ganze englische Beschreibung',r&&{karten:r.karten,anzahl:r.schlecht.length,beispiele:r.schlecht.slice(0,3)});
   check(!!r&&r.deutsch.length===0,'Englisch: keine deutschen Wörter auf der Tafel',r&&r.deutsch.slice(0,5))}
  fehler.push(...t.errs);await t.close();

  console.log('\n3 · Englisch: Namen, die groß geschrieben gemalt werden');
  // Die Zeichenfläche übersetzt ganze Texte. Bis 0.33 wurde der deutsche Name erst in Großbuchstaben verwandelt und stand dann nicht mehr im Wörterbuch:
  // „SCHARFSCHÜTZENGEWEHR“ auf den Kreide-Schildern im Zombie-Modus, „M4 TAKTISCH“ beim Aufstieg im Gun Game.
  t=await open('en');p=t.p;
  await p.evaluate(()=>{window.__mal=[]});check(await L.start(t,'zm'),'Zombies startet auf Englisch');
  {const r=await p.evaluate(()=>{const de=__T.zwl(),gem=new Set(window.__mal.map(q=>q.t)),o={de:[],en:[]};for(const n of de){const D=n.toUpperCase(),E=__T.trx(n).toUpperCase();if(D!==E&&gem.has(D))o.de.push(D);if(gem.has(E))o.en.push(E)}window.__mal=null;return o});
   check(r.en.length>=3,'Gegenprobe: Die Kreide-Schilder der Wandwaffen sind gemalt',r.en.slice(0,4));
   check(r.de.length===0,'Zombies: Kein Schild trägt einen deutschen Waffennamen',r.de)}
  await p.evaluate(()=>{__T.zuMenue()});await warte(p,()=>__T.G().mode==='demo'&&document.querySelector('#menu').classList.contains('on'));
  check(await L.start(t,'gg'),'Gun Game startet auf Englisch');
  {const st=await p.evaluate(()=>{const l=__T.ggl();for(let i=1;i<l.length-1;i++)if(l[i].toUpperCase()!==__T.trx(l[i]).toUpperCase())return{i,de:l[i].toUpperCase(),en:__T.trx(l[i]).toUpperCase()};return null});
   await p.evaluate(i=>{window.__mal=[];__T.ggAuf(i)},st?st.i:1);
   const r=st&&await warte(p,st=>{const g=new Set(window.__mal.map(q=>q.t));return g.has(st.de)||g.has(st.en)?{de:g.has(st.de),en:g.has(st.en)}:null},st,8000);
   await p.evaluate(()=>{window.__mal=null});
   check(!!r&&r.en&&!r.de,'Gun Game: Der Waffenname beim Aufstieg ist englisch',{stufe:st,gemalt:r})}
  fehler.push(...t.errs);await t.close();

  console.log('\n4 · Hauptmenü: Esc schließt das oberste Fenster; Pause-Fenster');
  // Bis 0.33 tat Esc im Hauptmenü nichts. Jetzt schließt es das oberste Fenster über denselben Knopf wie B am Controller.
  // (Die Lobby bleibt ausgenommen – geprüft in tests/online.js; echte Tasten im Browserfenster prüft tests/maus.js.)
  t=await open('de');p=t.p;
  {const zu=[];for(const[knopf,fenster,schliessen]of[['#toArs','arsenal','#aX'],['#toGarage','garage','#gX'],['#toSet','settings','#setDone'],['#prof','prog','#progDone'],['#toFr','friends','#frDone']]){
     await p.evaluate(s=>document.querySelector(s).click(),knopf);const auf=await warte(p,f=>document.querySelector('#'+f).classList.contains('on'),fenster,5000);
     if(!auf){zu.push(fenster+' ging nicht auf');continue}
     await p.keyboard.press('Escape');
     if(!await warte(p,f=>!document.querySelector('#'+f).classList.contains('on'),fenster,3000)){zu.push(fenster+' blieb offen');   // dann über den eigenen Knopf schließen, damit es weitergeht
       await p.evaluate(s=>document.querySelector(s).click(),schliessen);await warte(p,f=>!document.querySelector('#'+f).classList.contains('on'),fenster,3000)}}
   check(zu.length===0,'Esc schließt Arsenal, Shop, Optionen, Profil und Freunde',zu);
   await p.keyboard.press('Escape');await p.waitForTimeout(400);
   check(await p.evaluate(()=>document.querySelector('#menu').classList.contains('on')&&document.querySelectorAll('.ov.on').length===1),'Gegenprobe: Im Hauptmenü ohne offenes Fenster ändert Esc nichts',await t.ov())}
  // Pause-Fenster: „EINSTELLUNGEN“ stieß am PC an beide Knopfränder (Fenster 420 px breit: Knopf 205 px, Schrift rund 200 px)
  check(await L.start(t,'dm'),'Deathmatch startet');
  await p.evaluate(()=>__T.pause(true));await warte(p,()=>document.querySelector('#pause').classList.contains('on'));
  {const r=await p.evaluate(REITER,'#pause .row');const eng=r.filter(k=>k.rand<8);
   check(r.length===3&&eng.length===0,'Pause-Fenster am PC: Jeder Knopftext hat mindestens 8 px Abstand zum Knopfrand (bis 0.33: „Einstellungen“ 2 px)',r);
   await p.setViewportSize({width:568,height:320});await p.waitForTimeout(500);
   const k=await p.evaluate(()=>[...document.querySelectorAll('#pause .row button')].map(b=>{const r=b.getBoundingClientRect();return r.left>=0&&r.right<=innerWidth&&r.top>=0&&r.bottom<=innerHeight}));
   check(k.length===3&&k.every(Boolean),'Pause-Fenster passt am kleinsten Handy (568 × 320) ins Bild',k);await p.setViewportSize({width:1280,height:720})}
  fehler.push(...t.errs);await t.close();

  console.log('\n5 · Reiter im Arsenal und im Shop: Jeder Text passt in seinen Knopf');
  // Gemessen mit 0.33: „Attachments“ ragte in jeder Fenstergröße über den Knopf hinaus (am Handy 667 × 375 um 32 px, zu lesen war „Attachme“),
  // „Aufsätze“ auf Handys bis 667 px Breite (bis 15 px), „Waffenskins“ im Shop am kleinsten Handy (15 px). „Weapon skins“ stand auf Handys in zwei
  // Zeilen; die obere Reihe der Shop-Reiter war dann höher als die untere.
  for(const lang of['de','en']){t=await open(lang,{vp:{width:667,height:375},ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1}});p=t.p;const eng=[],hoch=[];let n=0;
    for(const[knopf,reiter,zu]of[['#toArs','#aTabs','#aX'],['#toGarage','#gTabs','#gX']]){await p.evaluate(s=>document.querySelector(s).click(),knopf);await warte(p,s=>!!document.querySelector(s).getClientRects().length,reiter,5000);
      for(const[w,h]of[[568,320],[667,375],[844,390],[1280,720],[375,667]]){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(350);
        const K=await p.evaluate(REITER,reiter);for(const k of K){n++;if(k.rand<4)eng.push(`${w}×${h} ${k.t.replace(/\u00ad/g,'')} ${k.rand} px`)}
        if(K.some(k=>k.zeilen!==1||k.h!==K[0].h))hoch.push(`${w}×${h} ${K.filter(k=>k.zeilen!==1).map(k=>k.t.replace(/\u00ad/g,'')+' '+k.zeilen+' Zeilen').join(', ')||'ungleich hoch'} (Knöpfe ${[...new Set(K.map(k=>k.h))].join('/')} px hoch)`)}
      await p.setViewportSize({width:667,height:375});await p.evaluate(s=>document.querySelector(s).click(),zu);await p.waitForTimeout(400)}
    check(n===50&&eng.length===0,(lang==='de'?'Deutsch':'Englisch')+': In fünf Fenstergrößen liegt jeder der zehn Reiter ganz in seinem Knopf (mindestens 4 px bis zum Rand)',eng.length?eng:n+' Messungen');
    check(n===50&&hoch.length===0,lang==='de'?'Deutsch: Jeder Reiter steht in einer Zeile, alle Knöpfe einer Reiter-Gruppe sind gleich hoch':'Englisch: Jeder Reiter steht in einer Zeile, alle Knöpfe einer Reiter-Gruppe sind gleich hoch (bis 0.33 stand „Weapon skins“ auf Handys in zwei Zeilen)',hoch.length?hoch:n+' Messungen');
    if(lang==='en'){const kb=await p.evaluate(()=>[...document.querySelectorAll('#settings kbd')].map(k=>k.textContent));
      check(kb.some(x=>/Mouse wheel/.test(x))&&!kb.some(x=>/Mausrad/.test(x)),'Englisch: In der Tastenliste steht „Mouse wheel“ (bis 0.33 „Mausrad“)',kb.filter(x=>/Maus|Mouse/.test(x)))}
    fehler.push(...t.errs);await t.close()}
  console.log('\n6 · Hauptmenü mit Match-Auswahl: Die linke Spalte steht ganz im Bild (seit 0.35)');
  // Nach „Solo“ (und nach jedem Match – das Menü kehrt dorthin zurück) steht rechts die Match-Auswahl, rund 880 px hoch. Bis 0.34 stand die linke
  // Spalte mittig daneben und rutschte nach unten: Bei 1280 × 720 lag die untere Knopfreihe (Arsenal, Optionen …) 16 px unter dem Bildrand, bei 1000 × 600 136 px.
  t=await open('de');p=t.p;
  {await p.evaluate(()=>document.querySelector('#mpSolo').click());await warte(p,()=>getComputedStyle(document.querySelector('#mSetup')).display!=='none');await p.waitForTimeout(800);
   const lage=()=>p.evaluate(()=>{const r=q=>document.querySelector(q).getBoundingClientRect(),z=b=>[Math.round(b.top),Math.round(b.bottom)],m=document.querySelector('#menu');
     return{links:z(r('#menu .box>div:first-child')),arsenal:z(r('#toArs')),optionen:z(r('#toSet')),start:z(r('#go')),hoehe:innerHeight,gerollt:Math.round(m.scrollTop),auswahl:Math.round(r('#mSetup').height)}});
   const ganz=l=>l.links[0]>=0&&l.links[1]<=l.hoehe&&l.arsenal[1]<=l.hoehe&&l.optionen[1]<=l.hoehe;
   const A=[];for(const[w,h]of[[1000,600],[1280,720],[1366,768],[1920,1080]]){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(500);
     await p.evaluate(()=>{document.querySelector('#menu').scrollTop=0});await p.waitForTimeout(200);const l=await lage();l.g=w+'×'+h;A.push(l)}
   check(A.every(ganz),'Mit Match-Auswahl liegt die linke Spalte samt Arsenal und Optionen ohne Rollen ganz im Bild (1000 × 600 bis 1920 × 1080)',A);
   // Ganz nach unten gerollt, bis der Start-Knopf der Match-Auswahl im Bild ist: Die linke Spalte bleibt stehen
   await p.setViewportSize({width:1000,height:600});await p.waitForTimeout(400);await p.evaluate(()=>{document.querySelector('#menu').scrollTop=1e6});await p.waitForTimeout(300);
   const B=await lage();
   check(B.gerollt>0&&B.start[1]<=B.hoehe&&ganz(B),'Bei 1000 × 600 ganz nach unten gerollt (Start-Knopf im Bild): Die linke Spalte bleibt ganz sichtbar',B);
   await p.setViewportSize({width:1280,height:720})}
  fehler.push(...t.errs);await t.close();
  check(fehler.length===0,'keine Fehlermeldungen',fehler.slice(0,3));
  done();
})().catch(e=>{console.error(e);process.exit(1)});
