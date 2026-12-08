// Speicher für Bilder (0.30): Absturz beim Öffnen einer Titankiste nach längerem Spielen.
// Bis 0.29 blieb jedes gemalte Bild doppelt im Speicher (als Zeichenfläche und im Grafikspeicher), und nichts wurde je wieder freigegeben:
// nicht die Karten früherer Matches, nicht die Vorschaubilder des Shops, nicht die Bilder einer geöffneten Kiste. Der Speicher für Bilder wuchs
// so mit jedem Match. Gemessen bei normaler Qualität nach 24 Matches, Shop und Titankiste: mit 0.29 2.314 MB, mit 0.30 963 MB (enger Rahmen: 443 MB).
// Der Absturz selbst ließ sich im Testbrowser nicht nachstellen (er hat genug Speicher); ein voller Speicher für Bilder ist die wahrscheinliche
// Ursache, bewiesen ist sie nicht. Deshalb prüft der Test auch, was passiert, wenn die Grafik trotzdem ausfällt (Abschnitt 6).
// Der Test misst bei normaler Qualität (wie auf echten Geräten; der Testbrowser nähme sonst von selbst die kleinen Bilder).
// Mit 0.29 schlagen 19 bis 22 der 34 Prüfungen fehl. Dort bestehen Starts, Gegenproben und „keine Fehlermeldungen“. Drei Prüfungen fallen mit 0.29
// mal so, mal so aus: die nach dem Schließen der Kiste (0.29 gibt nichts frei, die Kiste selbst belegt aber nur wenige MB) und die zwei zum Bild
// nach der Rückkehr der Grafik (0.29 läuft dann weiter, aber ohne Spiegelungen und dunkler – je nach Blickrichtung reicht das oder nicht).
const L=require('./lib'),{check,done}=L;
const PR={tut:2,xp:900000,day:'x',coins:5000000,gems:99999},OP={mode:'solo',nick:'Test',gfx:'hoch',gl:Date.now()-36e5};
// gl: In den Einstellungen des Tests steht ein Grafik-Ausfall von vor einer Stunde. Damit gilt der enge Speicher-Rahmen (330 MB) – so wie 14 Tage
// lang nach einem echten Ausfall und auf Geräten mit wenig Arbeitsspeicher. Ohne Ausfall behält ein PC alle Kartenwelten (Abschnitt 3).
// Läuft vor dem Spiel: zählt mit, wie viel Speicher die Bilder im Grafikspeicher belegen und wie viele Zeichenflächen noch leben
const HOOK=()=>{const S=window.__GM={tex:new Map(),cvs:[],lost:0},P=WebGL2RenderingContext.prototype,o={};for(const f of['bindTexture','texImage2D','texStorage2D','deleteTexture','generateMipmap'])o[f]=P[f];
  P.bindTexture=function(t,x){(this.__b||(this.__b={}))[t]=x;return o.bindTexture.call(this,t,x)};
  const setT=(gl,target,w,h)=>{const base=target>=0x8515&&target<=0x851A?0x8513:target,x=gl.__b&&gl.__b[base];if(!x)return;let e=S.tex.get(x);if(!e){e={b:0,f:{},mip:0};S.tex.set(x,e)}
    const b=w*h*4;if(base===0x8513){e.f[target]=b;e.b=Object.values(e.f).reduce((a,c)=>a+c,0)}else e.b=b;e.mip=0};
  P.texImage2D=function(...a){try{const lv=a[1];let w,h;if(a.length>=9){w=a[3];h=a[4]}else{const s=a[5];w=s&&(s.width||s.videoWidth||s.naturalWidth)||0;h=s&&(s.height||s.videoHeight||s.naturalHeight)||0}if(lv===0)setT(this,a[0],w,h)}catch(e){}return o.texImage2D.apply(this,a)};
  P.texStorage2D=function(...a){try{setT(this,a[0],a[3],a[4])}catch(e){}return o.texStorage2D.apply(this,a)};
  P.generateMipmap=function(t){try{const x=this.__b&&this.__b[t],e=x&&S.tex.get(x);if(e)e.mip=1}catch(e){}return o.generateMipmap.call(this,t)};
  P.deleteTexture=function(x){S.tex.delete(x);return o.deleteTexture.call(this,x)};
  const ce=document.createElement.bind(document);document.createElement=function(n,...r){const e=ce(n,...r);if(String(n).toLowerCase()==='canvas'){S.cvs.push(new WeakRef(e));e.addEventListener('webglcontextlost',()=>{S.lost++;S.tex.clear()})}return e};
  window.__mess=()=>{let b=0;for(const e of S.tex.values())b+=e.b*(e.mip?4/3:1);let px=0;for(const w of S.cvs){const c=w.deref();if(c)px+=c.width*c.height}return{grafik:Math.round(b/1048576),flaechen:Math.round(px*4/1048576),verloren:S.lost}}};
// Nur in der Test-Kopie: Karten, Vorschau-Warteschlange, Sprache, Shop, Menü, Zähler der Freigaben, Grafik-Kontext, Welten im Speicher, Karten für die Vorführung
const ACC="MAPS,TH,lang:l=>setLang(l),openGarage:m=>openGarage(m),zuMenue:()=>toMenu(),zahl:()=>(typeof TXF!=='undefined'?{frei:TXF.n,neu:TXF.re,fehlt:TXF.miss}:null),gl:()=>renderer.getContext(),"+
  "welten:()=>(typeof weltMB==='function'&&buildMap.W?[...buildMap.W.keys()]:null),weltenMB:()=>Math.round([...buildMap.W.values()].reduce((a,l)=>a+weltMB(l),0)),demoPool:p=>(typeof demoPool==='function'?demoPool(p):null),"+
  "neuNach:i=>{if(typeof aufMark!=='function')return null;const m=aufMark();G.mi=i;G.map=MAPS[i];buildGrid();buildMap(i);return aufNeu(m).map(e=>e[0]+':'+e[1])},"+
  // Rahmen für ein gedachtes Gerät: dm = Arbeitsspeicher in GB, den der Browser meldet (0 = keine Angabe), tage = letzter Grafik-Ausfall vor so vielen Tagen
  // (0 = nie), q = Bildgröße (1 normal, .5 klein, 2 „Ultra“). ausfall(tage) stellt nur den Merker für den Ausfall, qFest(q) die Bildgröße (0 = wie vorher).
  "rahmen:(dm,tage,q)=>{if(typeof kartenRahmen!=='function')return null;const d=Object.getOwnPropertyDescriptor(navigator,'deviceMemory'),g0=opt.gl,q0=MW.q;"+
  "try{Object.defineProperty(navigator,'deviceMemory',{value:dm||undefined,configurable:true});opt.gl=tage?Date.now()-tage*864e5:0;MW.q=()=>q;return kartenRahmen()}"+
  "finally{if(d)Object.defineProperty(navigator,'deviceMemory',d);else delete navigator.deviceMemory;opt.gl=g0;MW.q=q0}},"+
  "ausfall:tage=>{opt.gl=tage?Date.now()-tage*864e5:0},optGl:()=>opt.gl||0,qFest:q=>{if(!MW.__q)MW.__q=MW.q;MW.q=q?()=>q:MW.__q},"+
  "umgebung:()=>{const e=scene.environment;return e?{id:e.uuid,da:!!renderer.properties.get(e).__webglTexture}:null},";
const zz=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{
  const t=await L.open({txs:2,ohneFangen:true,vp:{width:1280,height:720},ladeMs:90000,ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)},patch:s=>s.replace('window.__T={','window.__T={'+ACC)});
  await t.p.addInitScript(HOOK);await t.p.reload();await zz(2500);await L.toMenu(t);
  const cdp=await t.p.context().newCDPSession(t.p);
  // Messen: erst den Speicher aufräumen lassen (sonst zählen Zeichenflächen mit, die schon niemand mehr braucht)
  const mess=async()=>{for(let i=0;i<3;i++){try{await cdp.send('HeapProfiler.collectGarbage')}catch(e){}await zz(350)}return t.p.evaluate(()=>__mess())};
  const leer=async()=>{for(let i=0;i<150;i++){if(!await t.p.evaluate(()=>__T.TH.q.length))break;await zz(200)}await zz(600)};

  console.log('\n1 · Gemalte Bilder liegen nicht mehr doppelt im Speicher');
  await zz(3000);const m0=await mess();
  check(m0.grafik>60,'Gegenprobe: Die Messung sieht die Bilder im Grafikspeicher',m0);
  check(m0.flaechen<=40,'Im Menü belegen Zeichenflächen höchstens 40 MB (0.29: rund 160 MB)',m0.flaechen+' MB');

  console.log('\n2 · Kartenwechsel: Nur die zuletzt gespielten Kartenwelten bleiben im Grafikspeicher');
  // Bis 0.29 blieben die Bilder jeder Kartenwelt (Halle, Tempel, Eis …) für immer im Grafikspeicher, dazu jedes Bild noch einmal als Zeichenfläche.
  // Seit 0.30 bleiben so viele Welten, wie in einen Rahmen passen. Hier gilt der enge Rahmen (330 MB, das sind 3 bis 4 Welten): Die Welt, die am
  // längsten nicht gespielt wurde, geht.
  check(await L.start(t,'dm'),'Deathmatch startet');await zz(2500);
  const karten=await t.p.evaluate(()=>{const s=new Set(),o=[];__T.MAPS.forEach((m,i)=>{if(!m.rmap&&!m.zmap&&!m.lobby&&!s.has(m.th)){s.add(m.th);o.push(i)}});return o.slice(0,9)});
  const m1=await mess();const verlauf=[m1.grafik];
  for(const i of karten){await t.p.evaluate(i=>{__T.loadMap(i)},i);await zz(900);verlauf.push((await mess()).grafik)}
  const m2=await mess(),hoch=Math.max(...verlauf);
  check(karten.length>=9,'Gegenprobe: 9 verschiedene Kartenwelten nacheinander geladen',karten.length);
  check(hoch-m1.grafik<=250,'Dabei wird der Grafikspeicher höchstens 250 MB voller (0.29: rund 60 MB je Welt, ohne Grenze)',verlauf.join(' → ')+' MB');
  check(m2.flaechen<=60,'Zeichenflächen bleiben dabei unter 60 MB',m2.flaechen+' MB');
  {const r=await t.p.evaluate(karten=>{const W=__T.welten(),M=__T.MAPS,o={welten:W,letzte:M[karten[karten.length-1]].th};if(!W)return o;
     // zurück auf die vorletzte Welt: Ihre Bilder müssen noch da sein. Neu entstehen dürfen nur das eine Schilder-Bild der Karte (davon bleibt wie
     // bisher immer nur eines im Speicher: „1:detail…“) und einfarbige Materialien ohne Bild („0:pd#…“).
     o.neu=__T.neuNach(karten[karten.length-2]);
     // Menü-Hintergrund: Karten für die Vorführung, wenn der Rahmen voll ist
     const pool=M.map((m,k)=>k).filter(k=>!M[k].big&&!M[k].lobby&&!M[k].zmap&&!M[k].rmap),p=__T.demoPool(pool),S=new Set(__T.welten());
     o.demo={alle:pool.length,bleibt:p.length,fremd:p.filter(k=>!S.has(M[k].th)).length};return o},karten);
   check(!!r.welten&&r.welten.length>=2&&r.welten.length<=6&&r.welten[r.welten.length-1]===r.letzte,'Im Speicher liegen nur noch die letzten Welten (2 bis 6 von 9)',r.welten);
   {const n=r.neu||[],schild=n.filter(k=>/^1:detail/.test(k)).length,rest=n.filter(k=>!/^1:detail/.test(k)&&!/^0:pd#/.test(k));
    check(!!r.neu&&rest.length===0&&schild<=1,'Zurück auf die vorletzte Welt: Wände, Böden und Kulissen werden nicht neu gemalt (nur das eine Schilder-Bild)',r.neu?n.length+' neu, davon '+rest.length+' Wand-, Boden- oder Kulissenbilder':'fehlt')}
   check(!!r.demo&&r.demo.bleibt>1&&r.demo.bleibt<r.demo.alle&&r.demo.fremd===0,'Ist der Rahmen voll, läuft der Menü-Hintergrund nur auf Karten dieser Welten (sonst stockt das Menü beim Neumalen)',r.demo)}

  console.log('\n3 · Der Rahmen richtet sich nach dem Gerät');
  // Eine Welt neu zu malen dauert am PC 1 bis 3 Sekunden. Wo Platz ist, bleibt deshalb jede Welt im Speicher – eng wird der Rahmen nur, wenn der
  // Browser wenig Arbeitsspeicher meldet oder die Grafik auf diesem Gerät in den letzten 14 Tagen ausgefallen ist.
  const R=await t.p.evaluate(()=>{const r=__T.rahmen;return r&&r(0,0,1)!=null?{pc:[r(0,0,1),r(8,0,1),r(4,0,1),r(8,1,1),r(8,15,1)],klein:[r(0,0,.5),r(4,0,.5),r(0,1,.5)],ultra:[r(0,0,2),r(8,0,2),r(4,0,2),r(0,1,2)]}:null});
  check(!!R&&R.pc.join()==='1000,1000,330,330,1000','PC, normale Qualität: 1.000 MB (genug für alle 12 Welten); mit weniger als 8 GB Arbeitsspeicher oder bis 14 Tage nach einem Ausfall 330 MB',R&&R.pc.join(' · '));
  check(!!R&&R.klein.join()==='280,130,80'&&R.ultra.join()==='1800,3600,600,600','Kleine Bilder („Schnell“) und „Ultra“ haben eigene Rahmen; nach einem Ausfall gilt jeweils der engste',R&&{klein:R.klein.join(' · '),ultra:R.ultra.join(' · ')});
  {const r=await t.p.evaluate(karten=>{const W0=__T.welten();if(!W0||!__T.ausfall)return null;const M=__T.MAPS,o={vorher:W0.length};
     // Ohne Ausfall: drei Welten laden, die nicht mehr im Speicher liegen. Keine darf eine andere verdrängen.
     __T.ausfall(0);const frisch=karten.filter(i=>!W0.includes(M[i].th)).slice(0,3);for(const i of frisch)__T.neuNach(i);o.geladen=frisch.length;o.gross=__T.welten().length;o.grossMB=__T.weltenMB();
     // Der Ausfall ist wieder vermerkt: Beim nächsten Kartenwechsel wird gekürzt – auch wenn die Welt, auf die gewechselt wird, schon im Speicher liegt.
     // Dann gehen so viele alte Welten, bis die übrigen in den Rahmen passen (330 MB; mit der neuen Welt zusammen höchstens rund 440 MB).
     __T.ausfall(1/24);const n=__T.neuNach(frisch[1])||[];o.eng=__T.welten().length;o.engMB=__T.weltenMB();o.neu=n.filter(k=>!/^1:detail/.test(k)&&!/^0:pd#/.test(k)).length;return o},karten);
   check(!!r&&r.geladen===3&&r.gross===r.vorher+3,'Ohne Ausfall verdrängt eine neue Welt keine andere: drei Welten dazu, alle bleiben',r&&(r.vorher+' → '+r.gross+' Welten, '+r.grossMB+' MB'));
   check(!!r&&r.eng<r.gross&&r.engMB<=440&&r.neu===0,'Nach einem Ausfall kürzt der nächste Kartenwechsel: Die übrigen Welten passen wieder in den engen Rahmen, die neue wird nicht neu gemalt',r&&(r.gross+' → '+r.eng+' Welten, '+r.engMB+' MB'))}

  console.log('\n4 · Shop: Vorschaubilder räumen hinter sich auf');
  await t.p.evaluate(()=>__T.zuMenue());await zz(1800);
  for(let k=0;k<4;k++){const o=await t.ov();if(/daily|offPop|lvlUp|endScr/.test(o)){await t.p.keyboard.press('Escape');await zz(500)}else break}
  await zz(1500);const m3=await mess();
  await t.p.evaluate(()=>__T.openGarage('shop'));await zz(1500);await leer();
  const tabs=await t.p.evaluate(()=>[...document.querySelectorAll('#gTabs button')].map(b=>b.dataset.v));
  for(const v of tabs){await t.p.evaluate(v=>document.querySelector(`#gTabs button[data-v="${v}"]`).click(),v);await zz(500);await leer()}
  const m4=await mess();
  check(tabs.length>=4,'Gegenprobe: alle Reiter des Shops durchgesehen',tabs.length);
  check(m4.grafik-m3.grafik<=80,'Alle Reiter angesehen: höchstens 80 MB mehr im Grafikspeicher (0.29: 110 bis 146 MB)',(m4.grafik-m3.grafik)+' MB');

  console.log('\n5 · Titankiste öffnen und schließen');
  const ok=await t.p.evaluate(()=>{const b=document.querySelector('.gso[data-gb="t"][data-gk]:not([disabled])')||document.querySelector('.gso[data-gb="t"]:not([disabled])');if(!b)return false;b.click();return true});
  check(ok,'Titankiste gekauft');
  if(ok){for(let i=0;i<60;i++){if(await t.p.evaluate(()=>__T.BX().ph)==='idle')break;await zz(200)}
    for(let i=0;i<3;i++){await t.p.evaluate(()=>__T.bxTap());await zz(300)}
    for(let i=0;i<80;i++){if(await t.p.evaluate(()=>__T.BX().ph)==='rev')break;await zz(200)}
    for(let i=0;i<60;i++){if(await t.p.evaluate(()=>__T.BX().ph)==='sum')break;await zz(800);await t.p.evaluate(()=>__T.bxTap())}
    await zz(1500);await leer();const m5=await mess();
    check(await t.p.evaluate(()=>__T.BX().ph)==='sum','Die Kiste läuft bis zur Übersicht „Deine Beute“ durch');
    await t.p.evaluate(()=>document.querySelector('#bxDone').click());await zz(1500);const m6=await mess();
    check(m6.grafik<=m4.grafik+10,'Nach dem Schließen ist der Speicher der Kiste wieder frei (höchstens 10 MB mehr als davor)',{davor:m4.grafik,offen:m5.grafik,danach:m6.grafik});
    check(m5.verloren===0&&m6.verloren===0,'Gegenprobe: Die Grafik ist dabei nicht ausgefallen')}
  const z=await t.p.evaluate(()=>__T.zahl());
  check(!!z&&z.frei>100,'Zeichenflächen wurden nach dem Hochladen freigegeben',z&&z.frei);
  check(!!z&&z.neu===0&&z.fehlt===0,'Kein Bild musste neu gemalt werden, keins fehlte',z);

  console.log('\n6 · Fällt die Grafik doch einmal aus');
  // Bis 0.29 stand das Bild, bis der Browser die Grafik zurückgab – danach fehlten die Spiegelungen, und kam sie nicht zurück, blieb es beim stehenden Bild.
  // Seit 0.30 läuft das Spiel nach einem kurzen Ausfall von selbst weiter (alle Bilder werden neu geladen). Bleibt die Grafik weg, sagt das Spiel es.
  await t.p.evaluate(()=>{const b=document.querySelector('#gDone');if(b)b.click()});await zz(800);
  check(await L.start(t,'dm'),'Deathmatch startet');await zz(2500);
  // Bild der Spielfläche auslesen: hell = mittlere Helligkeit (0 bis 255), bunt = Anteil der Bildpunkte, die nicht schwarz sind (in %)
  const bild=()=>t.p.evaluate(()=>new Promise(res=>requestAnimationFrame(()=>{try{const c=document.createElement('canvas');c.width=64;c.height=36;const k=c.getContext('2d');k.drawImage(__T.gl().canvas,0,0,64,36);
    const d=k.getImageData(0,0,64,36).data;let su=0,n=0;for(let i=0;i<d.length;i+=4){const v=d[i]+d[i+1]+d[i+2];su+=v;if(v>24)n++}res({hell:Math.round(su/(d.length/4*3)),bunt:Math.round(n*100/(d.length/4))})}catch(e){res({fehler:String(e)})}})));
  const an=()=>t.p.evaluate(()=>{const e=document.querySelector('#gfxLost');return!!e&&e.classList.contains('on')});
  // Das Gerät merkt sich einen Ausfall nur, wenn mehr Kartenwelten im Speicher lagen, als der enge Rahmen erlaubt – sonst hätte der enge Rahmen nichts
  // geändert. Der Test stellt das her: kein Ausfall vermerkt (großer Rahmen), zwei weitere Welten geladen.
  const vor=await t.p.evaluate(karten=>{__T.ausfall(0);const M=__T.MAPS,W=__T.welten()||[];for(const i of karten.filter(i=>!W.includes(M[i].th)).slice(0,2))__T.loadMap(i);
    return{welten:__T.welten()?__T.weltenMB():null,eng:__T.rahmen(0,1,1),engUltra:__T.rahmen(0,1,2)}},karten);await zz(1500);
  const b0=await bild(),z0=await t.p.evaluate(()=>__T.zahl()),u0=await t.p.evaluate(()=>__T.umgebung());
  check(b0.bunt>50,'Gegenprobe: Die Messung sieht das Spielbild',b0);
  // Erster Ausfall. Für diesen Moment gilt der enge Rahmen von „Ultra“ (600 MB): Die Welten im Speicher liegen darunter.
  const kann=await t.p.evaluate(()=>{const x=__T.gl().getExtension('WEBGL_lose_context');if(!x)return false;window.__lc=x;__T.qFest(2);x.loseContext();return true});await zz(400);
  await t.p.evaluate(()=>__T.qFest(0));await zz(400);
  const a1=await an(),g1=await t.p.evaluate(()=>__T.optGl());
  check(kann&&!a1,'Kurzer Ausfall: Das Spiel wartet ab, es erscheint noch keine Meldung',kann?{meldung:a1}:'Testbrowser kann den Ausfall nicht nachstellen');
  check(g1===0&&(vor.welten==null||vor.welten<vor.engUltra),'Gegenprobe: Lagen weniger Welten im Speicher, als der enge Rahmen erlaubt, merkt sich das Gerät den Ausfall nicht',{welten_MB:vor.welten,enger_Rahmen_MB:vor.engUltra});
  await t.p.evaluate(()=>window.__lc.restoreContext());await zz(2500);
  const b1=await bild(),z1=await t.p.evaluate(()=>__T.zahl()),u1=await t.p.evaluate(()=>__T.umgebung()),a2=await an();
  check(!a2&&b1.bunt>=b0.bunt*.7&&b1.hell>=b0.hell*.6,'Die Grafik ist zurück: Das Spiel läuft ohne Meldung weiter, das Bild ist wieder da',{vorher:b0,nachher:b1});
  check(!!z0&&!!z1&&z1.fehlt===z0.fehlt&&z1.neu>z0.neu,'Alle Bilder der Karte wurden neu geladen, keins fehlt',z1&&{neu_gemalt:z1.neu-(z0?z0.neu:0),fehlt:z1.fehlt});
  check(!!u0&&!!u1&&u1.da&&u1.id!==u0.id,'Auch die Spiegelungen sind wieder da (sie liegen nur im Grafikspeicher und werden neu erzeugt)',u1);
  // Zweiter Ausfall, diesmal mit dem Rahmen der normalen Qualität (330 MB, die Welten liegen darüber), und die Grafik kommt nicht zurück:
  // Das Gerät merkt sich den Ausfall, nach 2,5 Sekunden erscheint die Meldung.
  await t.p.evaluate(()=>window.__lc.loseContext());await zz(3400);
  const g2=await t.p.evaluate(()=>__T.optGl());
  check(g2>0&&vor.welten>vor.eng,'Lagen mehr Welten im Speicher, als der enge Rahmen erlaubt, merkt sich das Gerät den Ausfall',{welten_MB:vor.welten,enger_Rahmen_MB:vor.eng,gemerkt:g2>0});
  const aus=await t.p.evaluate(()=>{const e=document.querySelector('#gfxLost');return{an:!!e&&e.classList.contains('on'),text:e?e.innerText.replace(/\s+/g,' ').slice(0,160):null,knopf:!!document.querySelector('#gfxLostR')}});
  check(aus.an&&/Grafik ist ausgefallen/.test(aus.text||''),'Bleibt die Grafik weg, erscheint die Meldung „Die Grafik ist ausgefallen“',aus.text);
  check(!!aus.knopf,'Mit Knopf zum Neuladen');
  const en=await t.p.evaluate(()=>{__T.lang('en');const e=document.querySelector('#gfxLost');return e&&e.classList.contains('on')?e.innerText.replace(/\s+/g,' ').slice(0,260):null});
  check(/The graphics have stopped/.test(en||'')&&/Reload/.test(en||'')&&!/[äöüß]|Grafik|Spielstand|laden/i.test(en||''),'Auf Englisch ebenso, ohne deutsche Reste',en);
  await t.p.evaluate(()=>{__T.lang('de');window.__lc.restoreContext()});await zz(2500);
  const b2=await bild(),a3=await an();
  check(!a3&&b2.bunt>=b0.bunt*.7,'Kommt die Grafik später doch zurück, verschwindet die Meldung und das Spiel läuft weiter',{meldung:a3,bild:b2});
  check(t.errs.filter(e=>!/context lost|CONTEXT_LOST/i.test(e)).length===0,'Keine Fehlermeldungen',t.errs.slice(0,3));
  await t.close();done()})();
