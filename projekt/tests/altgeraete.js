// Ältere iPhones und ältere Browser (seit 0.34):  node tests/altgeraete.js
// iPhone 6s, 7 und das erste SE bekommen nichts Neueres als iOS 15. Dort – und auf iPhones mit iOS 16.0 bis 16.3 – blieb das englische Spiel
// bis 0.33 komplett deutsch, und in Shop, Kisten-Fenster und Pass fehlten Farben, Rahmen und Hintergründe.
// Der Testbrowser kann alles, was diesen Geräten fehlt. Die Prüfung stellt deshalb ein älteres Gerät nach (alt()):
//   – Suchmuster mit „Blick zurück“ (?<!…) lassen sich nicht anlegen (Safari vor 16.4),
//   – Farbangaben mit color-mix() gelten nicht (Safari vor 16.2). Weil sie var() enthalten, fällt die Eigenschaft dann auf „unset“,
//   – @container-Regeln und die Einheiten cqw/cqh gibt es nicht (Safari vor 16.0).
// Grenze: Das ist eine Nachstellung. Ein echtes älteres iPhone hat diese Prüfung nie gesehen.
// Mit 0.33 schlagen 9 der 14 Prüfungen fehl; es bestehen dort nur die drei Gegenproben auf dem heutigen Gerät, die Suche nach fest eingebauten
// Suchmustern und „keine Fehlermeldungen“.
const fs=require('fs'),path=require('path');const L=require('./lib'),{check,done}=L;
const PR={tut:2,xp:900000,day:'x',coins:50000,gems:300},OP=lang=>({mode:'solo',nick:'Test',gfx:'schnell',lang,bots:1,diff:'leicht'});
// Vor dem Spiel geladen: schreibt mit, welche Texte gemalt werden – nach der Übersetzung des Spiels. Nur solange window.__mal eine Liste ist.
const VOR=`<script>(()=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;P.fillText=function(t){const m=window.__mal;if(m)m.push(String(t));return o.apply(this,arguments)}})();</script>`;
const alt=s=>{const i=s.indexOf('<script>');
  const c=s.slice(0,i).replace(/([;{]\s*)([\w-]+)(\s*:)([^;{}]*color-mix\([^;{}]*)/g,(m,a,p,d)=>a+p+d+'unset')
     .replace(/@supports not \((color:color-mix\(in srgb,red,blue\)|container-type:inline-size)\)/g,'@supports (color:red)')      // die Rückfall-Regeln des Spiels greifen auf solchen Geräten
     .replace(/@container[^{]*\{/g,'@media not all{').replace(/container-type:[^;}]*;?/g,'').replace(/(?<=[;{])\s*[\w-]+\s*:[^;{}]*\d(?:cqw|cqh|cqi|cqb|cqmin|cqmax)\b[^;{}]*;?/g,'');
  return c+s.slice(i).replace('<script>',()=>"<script>(()=>{const R=RegExp,F=function(p,f){if(typeof p==='string'&&/\\(\\?<[!=]/.test(p))throw new SyntaxError('Invalid regular expression: invalid group specifier name');return new R(p,f)};F.prototype=R.prototype;Object.setPrototypeOf(F,R);window.RegExp=F})();</script><script>")};
// Nur in der Test-Kopie: Sprache wechseln, zurück ins Menü, feste Angebote im Tagesshop, beide Übersetzungswege vergleichen
const HOOK='lang:l=>setLang(l),zuMenue:()=>toMenu(),dOff:v=>{dailyOffers.d=dayStr(new Date());dailyOffers.v=v},'+
  'trVgl:()=>{const ks=Object.keys(I18N_EN),S=[];for(const k of ks)S.push(k,k+" – "+k,"("+k+")","x"+k,k+"x","7"+k,"Ä"+k,"🎮 "+k,"🎮"+k);const o=opt.lang;opt.lang="en";'+
    'I18N.re=null;I18N.cache.clear();const a=S.map(tr),blick=!I18N.alt;trBuild(true);I18N.cache.clear();const zweit=!!I18N.alt,b=S.map(tr);I18N.re=null;I18N.cache.clear();opt.lang=o;'+
    'let ab=0,bsp=null,ueb=0;for(let i=0;i<S.length;i++){if(a[i]!==S[i])ueb++;if(a[i]!==b[i]){ab++;bsp=bsp||[S[i],a[i],b[i]]}}return{n:S.length,ueb,ab,bsp,blick,zweit}},';
const pat=f=>s=>f(s.replace('<script>',()=>VOR+'<script>').replace('window.__T={','window.__T={'+HOOK));
const open=async(lang,f)=>{const t=await L.open({vp:{width:667,height:375},ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1},patch:pat(f),ladeMs:90000,
  ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP(lang))}});await L.toMenu(t);return t};
const warte=async(p,fn,arg,ms=15000)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const TEXTE=()=>['#go','#toGarage','#toArs','#toInv','#toBox','#toBp','#toSet','#mpSolo','#mpOnline'].map(s=>{const e=document.querySelector(s);return e?e.textContent.replace(/\s+/g,' ').trim():null});
// Deathmatch starten und die Zeile unter dem Kartennamen lesen, die im Countdown gemalt wird („DEATHMATCH · ZIEL: 10 KILLS“)
const zeile=async t=>{await t.p.evaluate(()=>{window.__mal=[]});const ok=await L.start(t,'dm');const l=await t.p.evaluate(()=>{const l=window.__mal||[];window.__mal=null;return[...new Set(l.filter(x=>/DEATHMATCH/.test(x)))]});return{ok,l}};
// Sprache auf Deutsch stellen und warten, bis das Menü umgeschrieben ist
const deutsch=async(p,vorher)=>{await p.evaluate(()=>{__T.zuMenue();__T.lang('de')});let de=null;for(let k=0;k<60;k++){de=await p.evaluate(TEXTE);if(de.join('|')!==vorher.join('|'))break;await p.waitForTimeout(150)}return de};
const groesse=async(p,w,h)=>{await p.setViewportSize({width:w,height:h});await warte(p,w=>innerWidth===w&&new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true)))),w,5000)};
// Blech-Pass: Größe der Zeichen (✺ usw.) im Verhältnis zu ihrem Kästchen, in zwei Fenstergrößen
const pass=async p=>{await p.evaluate(()=>document.querySelector('#toBp').click());const da=await warte(p,()=>document.querySelector('#bp').classList.contains('on')&&document.querySelectorAll('#bp .bpc .sw.sym').length>0,null,8000);
  const r={da:!!da};for(const[w,h]of[[568,320],[1024,768]]){await groesse(p,w,h);
    r[w+'x'+h]=await p.evaluate(()=>{const e=[...document.querySelectorAll('#bp .bpc .sw.sym')].filter(e=>e.getClientRects().length)[0];if(!e)return null;const b=e.getBoundingClientRect();return{schrift:+parseFloat(getComputedStyle(e).fontSize).toFixed(1),kasten:+b.height.toFixed(1)}})}
  await groesse(p,667,375);await p.evaluate(()=>document.querySelector('#bpX').click());await warte(p,()=>!document.querySelector('#bp').classList.contains('on'),null,5000);return r};
// Kiste: warten, bis der gezeigte Gewinn aufgedeckt ist (oder die Übersicht da ist), dann weitertippen – wie ein Spieler
const aufgedeckt=p=>warte(p,()=>{const X=__T.BX();return X.ph==='sum'?'sum':X.ph==='rev'&&document.querySelector('#bxCard').classList.contains('flip')&&performance.now()>(X.rt||0)+470},null,12000);
const durchtippen=async(p,max)=>{for(let i=0;i<max;i++){const a=await aufgedeckt(p);if(a==='sum')return true;if(a)await p.evaluate(()=>__T.bxTap())}return await aufgedeckt(p)==='sum'};
// Fester Tagesshop wie im Spiel: ein großes Angebot, fünf kleine; alle „Nur hier“ und mit Rabatt (so stehen beide Schilder nebeneinander)
const ANGEBOTE=[{t:'s',i:9,ex:true,off:.2,feat:1,price:800},{t:'h',i:5,ex:true,off:.15,price:300},{t:'w',i:7,ex:true,off:.15,price:200},{t:'s',i:10,ex:true,off:.15,price:300},{t:'h',i:6,ex:true,off:.15,price:300},{t:'w',i:8,ex:true,off:.15,price:200}];
// Abstand zwischen „Nur hier“ und dem Rabatt-Schild in den kleinen Kacheln (negativ = sie überdecken sich)
const SCHILDER=()=>[...document.querySelectorAll('#garage .daily .dopt:not(.feat)')].map(d=>{const a=d.querySelector('.exb'),b=d.querySelector('.off');return a&&b?Math.round((b.getBoundingClientRect().left-a.getBoundingClientRect().right)*10)/10:null}).filter(x=>x!==null);
const fehler=[];
(async()=>{
  console.log('\n1 · Heutiges Gerät (zum Vergleich)');
  let heute,de,zHeute,pHeute;
  {const t=await open('en',s=>s),p=t.p;heute=await p.evaluate(TEXTE);
   const v=await p.evaluate(()=>__T.trVgl()).catch(e=>({fehler:String(e).slice(0,120)}));
   check(v.blick&&v.zweit&&v.ab===0&&v.ueb>v.n/2,'Beide Übersetzungswege (mit und ohne „Blick zurück“) liefern für alle Wörterbuch-Einträge in neun Satzmustern dasselbe',{texte:v.n,uebersetzt:v.ueb,abweichend:v.ab,beispiel:v.bsp,zweiterWeg:v.zweit,fehler:v.fehler});
   zHeute=await zeile(t);check(zHeute.ok&&zHeute.l.length===1&&!/ZIEL/.test(zHeute.l[0]),'Gegenprobe heutiges Gerät, Englisch: Die Zeile im Countdown ist englisch',zHeute.l);
   de=await deutsch(p,heute);check(de.join('|')!==heute.join('|'),'Gegenprobe: Deutsche und englische Menü-Texte unterscheiden sich',{de:de.slice(0,4),en:heute.slice(0,4)});
   // Dort greift keine der Rückfall-Regeln – die Kachel hat ihre gemischten Farben, keine Grundfarbe darunter.
   await p.evaluate(a=>__T.dOff(a),ANGEBOTE);await p.evaluate(()=>document.querySelector('#toGarage').click());await warte(p,()=>document.querySelectorAll('#garage .daily .dopt:not(.feat)').length===5,null,8000);
   const sh=await p.evaluate(()=>{const d=document.querySelector('#garage .daily .dopt:not(.feat)'),cs=getComputedStyle(d);return{kann:CSS.supports('color','color-mix(in srgb,red,blue)'),bild:cs.backgroundImage.slice(0,40),farbe:cs.backgroundColor}});
   check(sh.kann&&sh.bild!=='none'&&sh.farbe==='rgba(0, 0, 0, 0)','Gegenprobe heutiges Gerät: Die Rückfall-Regeln greifen nicht (Kachel unverändert)',sh);
   // Am kleinsten Handy berührten sich die Schilder bis 0.33 auch auf heutigen Geräten (gemessen: bis 2 px Überdeckung).
   await groesse(p,568,320);const sch=await p.evaluate(SCHILDER);
   check(sch.length===5&&sch.every(x=>x>=1),'Tagesshop am kleinsten Handy (568 × 320), heutiges Gerät: Die Schilder „Nur hier“ und Rabatt überdecken sich nicht (Abstand in px)',sch);
   await groesse(p,667,375);await p.evaluate(()=>document.querySelector('#gX').click());await warte(p,()=>!document.querySelector('#garage').classList.contains('on'),null,5000);
   pHeute=await pass(p);fehler.push(...t.errs);await t.close()}

  console.log('\n2 · Älteres iPhone: Englisch');
  const t=await open('en',alt),p=t.p;
  {const en=await p.evaluate(TEXTE);
   check(en.join('|')===heute.join('|')&&en.join('|')!==de.join('|'),'Das Menü ist übersetzt – dieselben Texte wie auf einem heutigen Gerät (bis 0.33 blieb alles deutsch)',{alt:en.slice(0,5),heute:heute.slice(0,5)});
   const z=await zeile(t);check(z.ok&&z.l.length===1&&z.l[0]===zHeute.l[0],'Auch im Match: Die Zeile im Countdown ist englisch wie auf einem heutigen Gerät',{alt:z.l,heute:zHeute.l});
   // Ein fest eingebautes Suchmuster mit „Blick zurück“ ließe auf diesen Geräten das ganze Spiel nicht starten. Erlaubt ist nur das eine,
   // abgesicherte Muster der Übersetzung (als Text, in trBuild) und die Erklärung im Kommentar davor.
   const src=fs.readFileSync(process.env.BD_SRC||path.join(__dirname,'..','Blechduell.html'),'utf8'),alle=(src.match(/\(\?<[!=]/g)||[]).length,erlaubt=(src.match(/new RegExp\('\(\?<!|„Blick zurück“ \(\?<!…\)/g)||[]).length;
   check(alle>=1&&alle===erlaubt,'Im Spiel steht kein fest eingebautes Suchmuster mit „Blick zurück“',{gefunden:alle,erlaubt})}

  console.log('\n3 · Älteres iPhone: Farben ohne color-mix() – Shop, Kisten-Fenster, Blech-Pass');
  {await deutsch(p,heute);
   await p.evaluate(a=>__T.dOff(a),ANGEBOTE);
   await p.evaluate(()=>document.querySelector('#toGarage').click());const da=await warte(p,()=>document.querySelectorAll('#garage .daily .dopt:not(.feat)').length,null,8000);
   const sh=await p.evaluate(()=>{const d=document.querySelector('#garage .daily .dopt:not(.feat)');if(!d)return null;const cs=getComputedStyle(d);return{bild:cs.backgroundImage.slice(0,40),farbe:cs.backgroundColor}});
   check(da===5&&!!sh&&sh.bild!=='none'&&sh.farbe!=='rgba(0, 0, 0, 0)','Shop: Die Kacheln haben ihren farbigen Hintergrund (bis 0.33 fehlte er ganz)',{kacheln:da,...sh});
   // Kleinstes iPhone (568 × 320, erstes SE): Ohne @container überdeckten sich in den schmalen Kacheln die Schilder „Nur hier“ und Rabatt.
   await groesse(p,568,320);
   const sch=await p.evaluate(SCHILDER);
   check(sch.length===5&&sch.every(x=>x>=1),'Tagesshop am kleinsten iPhone (568 × 320): Die Schilder „Nur hier“ und Rabatt überdecken sich nicht (Abstand in px)',sch);
   await groesse(p,667,375);await p.evaluate(()=>document.querySelector('#gX').click());await warte(p,()=>!document.querySelector('#garage').classList.contains('on'),null,5000);
   // Kiste: Gewinn-Kasten und Übersicht
   await p.evaluate(()=>__T.openBox('b',[{k:'i',t:'s',i:17},{k:'i',t:'h',i:5},{k:'c',v:150}]));await warte(p,()=>document.querySelector('#box').classList.contains('on')&&__T.BX().ph==='idle',null,8000);
   for(let i=0;i<3;i++){await p.evaluate(()=>__T.bxTap());await p.waitForTimeout(300)}await warte(p,()=>__T.BX().ph==='rev',null,9000);await aufgedeckt(p);
   const k2=await p.evaluate(()=>{const f=document.querySelector('#box .bxfr'),b=f&&f.querySelector('b');if(!f)return null;const cs=getComputedStyle(f),cb=b?getComputedStyle(b):null;
     return{d3:document.querySelector('#box').classList.contains('d3'),kasten:cs.backgroundImage.slice(0,40),rahmen:parseFloat(cs.borderTopWidth),name:b?b.textContent:null,nameBild:cb?cb.backgroundImage.slice(0,40):null,nameFarbe:cb?(cb.webkitTextFillColor||cb.color):null}});
   check(!!k2&&k2.kasten!=='none'&&k2.rahmen>=1&&(k2.nameBild!=='none'||!/rgba\(0, 0, 0, 0\)|transparent/.test(k2.nameFarbe)),'Kiste: Der Gewinn-Kasten hat Hintergrund und Rahmen, der Name des Gewinns ist zu lesen (bis 0.33: kein Kasten, Name unsichtbar)',k2);
   const su=await durchtippen(p,8);await warte(p,()=>document.querySelectorAll('#box .bxs').length===3,null,6000);
   const k3=await p.evaluate(()=>{const e=document.querySelector('#box .bxs');if(!e)return null;const cs=getComputedStyle(e),l=e.querySelector('.bxsr'),cl=l?getComputedStyle(l):null;return{n:document.querySelectorAll('#box .bxs').length,karte:cs.backgroundImage.slice(0,40),rahmen:parseFloat(cs.borderTopWidth),leiste:cl?cl.backgroundImage.slice(0,40):null}});
   check(su&&!!k3&&k3.n===3&&k3.karte!=='none'&&k3.rahmen>=1&&k3.leiste!=='none','Kiste, Übersicht: Die Karten der Gewinne haben Hintergrund, Rahmen und die farbige Leiste der Seltenheit',k3);
   await p.evaluate(()=>{const b=document.querySelector('#bxDone');if(b)b.click()});await warte(p,()=>!document.querySelector('#box').classList.contains('on'),null,6000);
   // Blech-Pass: Die Zeichen (✺ usw.) richten sich nach der Höhe ihres Kästchens (Einheit cqh). Ohne diese Einheit blieb es überall bei 22 px:
   // am kleinsten iPhone größer als das Kästchen breit ist, am iPad verloren klein.
   const pa=await pass(p),v=k=>pa[k]&&pHeute[k]?+(pa[k].schrift/pHeute[k].schrift).toFixed(2):null,v1=v('568x320'),v2=v('1024x768');
   check(pa.da&&v1!==null&&v2!==null&&v1>=.6&&v1<=1.4&&v2>=.6&&v2<=1.4,'Blech-Pass: Die Zeichen sind am kleinsten iPhone und am iPad ungefähr so groß wie auf einem heutigen Gerät (Verhältnis 0,6 bis 1,4)',{alt:pa,heute:pHeute,verhaeltnis:[v1,v2]});
   fehler.push(...t.errs);await t.close()}
  check(fehler.length===0,'keine Fehlermeldungen',fehler.slice(0,4));
  done();
})().catch(e=>{console.error(e);process.exit(1)});
