// Bedienung am Handy und Tablet (seit 0.32): Tipper kommen beim gemeinten Knopf an, Knöpfe und Waffenplätze überdecken sich nicht, Meldungen
// verdecken im Match weder Leben und Munition noch die Waffenplätze, Basis-Menü und Upgrade-Karten sind auch am kleinen Handy ganz zu lesen
// (die Kartennamen waren auch am PC abgeschnitten), Einstellungen im Match, „Überrannt!“ ohne „AM BODEN!“. Geprüft mit echten Berührungen in der
// Handy-Ansicht des Testbrowsers. Mit 0.31 schlugen 22 der damals 34 Prüfungen fehl; es bestanden dort nur die Zeilen „… startet“, „… sind da“,
// „Drei Waffen“, der Tipper auf einen Waffenplatz, „Hinweis wieder da“, „Einstellungen schließen“ und „keine Fehler“.
// Seit 0.33 dazu: die Rundenanzeige in Zombies über „Abschüsse · Schaden“ (Abschnitt 2) und der Countdown am kleinen Handy (Abschnitt 7).
// Mit 0.32 schlagen genau diese 4 der 38 Prüfungen fehl.
// Seit 0.35 dazu: vergrößerte Knöpfe im Raketenkrieg – „Kaufen“ und der Fähigkeiten-Knopf liegen auf keinem anderen Knopf, ein Tipper nah am Rand von
//   „Kaufen“ kauft (Abschnitt 3). Mit 0.34 schlagen genau diese 2 der 40 Prüfungen fehl.
const L=require('./lib'),{check,done}=L;
// Nur in der Test-Kopie: Lage von Benutzen- und Fähigkeiten-Knopf, zurück ins Menü, welche Finger gerade was steuern, Upgrade-Karten nach Wahl zeigen
const HOOK='useB:()=>{const b=useBtn();return b?{x:b.x,y:b.y,r:b.r}:null},abB:()=>abBtn(),gnMax:()=>gnMax(),zuMenue:()=>toMenu(),rollen:()=>Object.values(touches).map(t=>t.role),zeig:ids=>showCards({tag:"DU",col:"#ffc23a",name:"Test",ups:{}},ids.map(i=>UPI[i]),"Test"),zeigAus:()=>$("#pick").classList.remove("on"),';
const PR={tut:2,xp:900000,day:'x',coins:50000,gems:300,ab:[1,2,3,4,5,6,7]},OP={mode:'solo',nick:'Test',lang:'de',gfx:'schnell',abil:1};
const GR=[[568,320],[640,360],[667,375],[844,390],[932,430],[1024,768],[1180,820]]; // kleine und große Handys quer, zwei Tablets
// Alles, was man antippen kann, dazu die Waffenanzeige unten (läuft im Spiel)
const ziele=()=>{const G=__T.G(),b=__T.btns(),Z=[],k=(n,o)=>{if(o)Z.push({n,x:o.x,y:o.y,r:o.r})};
  if(G.gm==='zm'&&G.zslotR)for(const z of G.zslotR)Z.push({n:'Waffenplatz '+(z.i+1),x:z.x,y:z.y,w:z.w,h:z.h});
  k('Zielen',__T.adsBtn());k('Fähigkeit',__T.abB());k('Benutzen',__T.useB());k('Springen',b.jump);k('Nachladen',b.reload);if(__T.gnMax()>0)k('Granate',b.gren);k('Ducken',b.crouch);k('Schießen',b.fire);
  const bw=Math.min(230,Math.max(120,innerWidth*.3));Z.push({n:'Waffenanzeige',x:innerWidth/2-bw/2-14,y:innerHeight-66,w:bw+28,h:62});return Z};
// Wie viele Bildpunkte überdecken sich zwei gezeichnete Ziele (über 0 = Überdeckung)?
const ueber=(a,b)=>{if(a.r&&b.r)return a.r+b.r-Math.hypot(a.x-b.x,a.y-b.y);
  if(!a.r&&!b.r)return Math.min(Math.min(a.x+a.w,b.x+b.w)-Math.max(a.x,b.x),Math.min(a.y+a.h,b.y+b.h)-Math.max(a.y,b.y));
  const c=a.r?a:b,q=a.r?b:a;return c.r-Math.hypot(Math.max(q.x-c.x,0,c.x-q.x-q.w),Math.max(q.y-c.y,0,c.y-q.y-q.h))};
// Alle Fenstergrößen durchgehen: Paare, die sich überdecken, und Ziele, die über den Bildrand ragen
async function rundgang(p,braucht){const schlecht=[];let fehlt=0;
  for(const[w,h]of GR){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(450);const Z=await p.evaluate(ziele);
    for(const n of braucht)if(!Z.some(z=>z.n===n))fehlt++;
    for(let i=0;i<Z.length;i++){const a=Z[i];if(a.r?(a.x-a.r<0||a.x+a.r>w||a.y-a.r<0||a.y+a.r>h):(a.x<0||a.x+a.w>w||a.y<0||a.y+a.h>h))schlecht.push(`${w}×${h}: ${a.n} ragt über den Rand`);
      for(let j=i+1;j<Z.length;j++){const u=ueber(a,Z[j]);if(u>.5)schlecht.push(`${w}×${h}: ${a.n}/${Z[j].n} ${Math.round(u)} px`)}}}
  await p.setViewportSize({width:844,height:390});await p.waitForTimeout(450);return{schlecht,fehlt}}
(async()=>{
  const t=await L.open({vp:{width:844,height:390},ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1},ladeMs:90000,patch:s=>s.replace('window.__T={','window.__T={'+HOOK),
    ls:{'blechduell-prog':JSON.stringify(PR),'blechduell-opt':JSON.stringify(OP)}});const p=t.p;await L.toMenu(t);
  const cdp=await p.context().newCDPSession(p),finger=(type,pts)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:pts});
  const tipp=async(o,dx,dy)=>{await p.touchscreen.tap(Math.round(o.x+(dx||0)),Math.round(o.y+(dy||0)));await p.waitForTimeout(350)};
  const menue=async()=>{await p.evaluate(()=>__T.zuMenue());await p.waitForTimeout(1500);for(let k=0;k<4;k++){if(/daily|offPop|lvlUp|endScr|qDone/.test(await t.ov())){await p.keyboard.press('Escape');await p.waitForTimeout(500)}else break}};

  console.log('\n1 · Zombies am Handy (844×390): Tipper kommen an');
  check(await L.start(t,'zm'),'Zombies startet');await p.waitForTimeout(1500);
  // an die erste verschlossene Tür stellen
  const tuer=()=>p.evaluate(()=>{const m=__T.me(),d=__T.zm.Def(),Z=__T.G().zm;m.adm={god:true};m.pts=99999;const dr=d.doors.find(q=>!Z.dO[q.i]&&q.w);m.x=dr.x;m.y=dr.y;m.vx=m.vy=0;window.__dr=dr.i;return dr.i});
  await tuer();await p.waitForTimeout(700);
  let ub=await p.evaluate(()=>__T.useB());check(!!ub,'An der Tür erscheint der Knopf „Öffnen“',ub&&{x:Math.round(ub.x),y:Math.round(ub.y),r:Math.round(ub.r)});
  if(ub)await tipp(ub);
  let r=await p.evaluate(()=>({offen:__T.G().zm.dO[window.__dr]===1,punkte:__T.me().pts}));
  check(r.offen&&r.punkte<99999,'Tipper mitten auf „Öffnen“ öffnet die Tür und kostet Punkte',r);
  // Nachladen: Magazin teilweise leer, mitten auf den Knopf tippen
  await p.evaluate(()=>{const m=__T.me();m.ammo=Math.max(1,(m.st.mag|0)-5);m.rl=0});
  await tipp(await p.evaluate(()=>__T.btns().reload));
  r=await p.evaluate(()=>({rl:+__T.me().rl.toFixed(2),ammo:__T.me().ammo,mag:__T.me().st.mag}));
  check(r.rl>0||r.ammo===r.mag,'Tipper mitten auf „Nachladen“ lädt nach',r);
  // drei Waffen: Die Meldung dazu darf Leben und Munition nicht verdecken
  await p.evaluate(()=>{const m=__T.me();__T.zm.Give(m,3);__T.zm.Give(m,5);m.ammo=m.st.mag;m.rl=0});await p.waitForTimeout(800);
  r=await p.evaluate(()=>{const e=document.querySelector('#toast'),q=e.getBoundingClientRect(),G=__T.G();return{an:e.classList.contains('on'),text:e.textContent,unten:Math.round(q.bottom),anzeigeOben:innerHeight-66,plaetzeOben:G.zrow?G.zrow.y:null,waffen:__T.me().zw.length,platz:__T.me().zs|0}});
  check(r.an&&r.unten<=r.anzeigeOben&&r.plaetzeOben!=null&&r.unten<=r.plaetzeOben,'Meldung im Match steht über der Anzeige für Leben und Munition und über den Waffenplätzen',r);
  check(r.waffen===3&&r.platz===2,'Drei Waffen, die dritte in der Hand',r);
  // oben auf den Feuerknopf drücken und halten, dazu links ein zweiter Finger zum Laufen
  const fb=await p.evaluate(()=>__T.btns().fire),fy=Math.round(fb.y-fb.r*.8);
  await finger('touchStart',[{x:Math.round(fb.x),y:fy,id:1}]);await p.waitForTimeout(300);
  const nurFeuer=await p.evaluate(()=>__T.rollen());
  await finger('touchStart',[{x:Math.round(fb.x),y:fy,id:1},{x:120,y:260,id:2}]);await p.waitForTimeout(300);
  const beide=await p.evaluate(()=>__T.rollen());await finger('touchEnd',[]);await p.waitForTimeout(250);
  r=await p.evaluate(()=>({platz:__T.me().zs|0,rollen:__T.rollen()}));
  check(nurFeuer.join()==='fire'&&r.platz===2,'Finger oben auf dem Feuerknopf schießt (und wechselt nicht die Waffe)',{rollen:nurFeuer,platz:r.platz});
  check(beide.includes('fire')&&beide.includes('m1')&&r.rollen.length===0,'Schießen und Laufen mit zwei Fingern gleichzeitig; nach dem Loslassen ist beides aus',{beide,danach:r.rollen});
  // Waffenplatz antippen wechselt die Waffe
  const pl=await p.evaluate(()=>__T.G().zslotR);check(pl&&pl.length===3,'Drei Waffenplätze zum Antippen',pl&&pl.length);
  if(pl&&pl[0]){await tipp({x:pl[0].x+pl[0].w/2,y:pl[0].y+pl[0].h/2});await p.waitForTimeout(300)}
  check(await p.evaluate(()=>(__T.me().zs|0)===0),'Tipper auf den ersten Waffenplatz nimmt die erste Waffe in die Hand');

  console.log('\n2 · Zombies: in keiner Fenstergröße überdecken sich Knöpfe, Waffenplätze und Waffenanzeige');
  await tuer();await p.waitForTimeout(600);
  let g=await rundgang(p,['Waffenplatz 3','Benutzen','Nachladen','Schießen','Zielen']);
  check(g.fehlt===0,'In jeder Fenstergröße sind Waffenplätze, „Öffnen“ und die Knöpfe da',g.fehlt);
  check(g.schlecht.length===0,`Keine Überdeckung in ${GR.length} Fenstergrößen (568×320 bis 1180×820)`,g.schlecht.slice(0,6));
  // Tablet: „Nachladen“ kommt auch mit drei Waffen an
  await p.setViewportSize({width:1024,height:768});await p.waitForTimeout(500);
  await p.evaluate(()=>{const m=__T.me();m.ammo=Math.max(1,(m.st.mag|0)-5);m.rl=0});await tipp(await p.evaluate(()=>__T.btns().reload));
  r=await p.evaluate(()=>({rl:+__T.me().rl.toFixed(2),ammo:__T.me().ammo,mag:__T.me().st.mag,platz:__T.me().zs|0}));
  check((r.rl>0||r.ammo===r.mag)&&r.platz===0,'Tablet (1024×768): Tipper mitten auf „Nachladen“ lädt nach (und wechselt nicht die Waffe)',r);
  // Seit 0.33: Rundenstriche (bis Runde 5) und Rundenzahl (ab Runde 6) stehen unter der Anzeige „Abschüsse · Schaden“.
  // Bis 0.32 lagen sie in flachen Fenstern darüber (gemessen: 844×390 22 Bildpunkte, 932×430 33 Bildpunkte).
  // Gemessen wird, was wirklich gezeichnet wird: die Oberkante der roten Striche bzw. der roten Zahl und die Unterkante der Anzeige.
  const runde=n=>new Promise(res=>{const Z=__T.G().zm,alt=Z.r;Z.r=n;const P=CanvasRenderingContext2D.prototype,oF=P.fillText,oM=P.moveTo,oL=P.lineTo,oS=P.stroke;let pts=[],rot=1e9,anz=0;
    P.moveTo=function(x,y){pts=[[x,y]];return oM.apply(this,arguments)};P.lineTo=function(x,y){pts.push([x,y]);return oL.apply(this,arguments)};
    P.stroke=function(){if(this.strokeStyle==='#c8141a')for(const q of pts)rot=Math.min(rot,q[1]-this.lineWidth/2);return oS.apply(this,arguments)};
    P.fillText=function(t,x,y){t=String(t);if(/^Abschüsse /.test(t))anz=y+7;else if(this.fillStyle==='#c8141a'&&/^\d+$/.test(t))rot=Math.min(rot,y-this.measureText(t).actualBoundingBoxAscent-3);return oF.apply(this,arguments)};
    requestAnimationFrame(()=>requestAnimationFrame(()=>requestAnimationFrame(()=>{P.fillText=oF;P.moveTo=oM;P.lineTo=oL;P.stroke=oS;Z.r=alt+(Z.r-n);res({rot:Math.round(rot),anz:Math.round(anz)})})))});
  const rz=[];for(const[w,h]of GR){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(450);
    for(const n of[3,7]){const m=await p.evaluate(runde,n);if(!(m.rot<1e8)||!(m.anz>0))rz.push(`${w}×${h} Runde ${n}: Anzeige nicht gefunden`);else if(m.rot<m.anz)rz.push(`${w}×${h} Runde ${n}: ${m.anz-m.rot} px`)}}
  check(rz.length===0,`Rundenstriche und Rundenzahl überdecken die Anzeige „Abschüsse · Schaden“ in keiner der ${GR.length} Fenstergrößen`,rz);
  await p.setViewportSize({width:844,height:390});await p.waitForTimeout(400);
  // ab hier mitschreiben, welche Texte das Spiel ins Bild zeichnet
  await p.evaluate(()=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText;window.__txt=new Set();P.fillText=function(t,...a){window.__txt.add(String(t));return o.call(this,t,...a)}});
  const hinweis=async()=>{await p.evaluate(()=>window.__txt.clear());await p.waitForTimeout(300);return p.evaluate(()=>[...window.__txt].some(s=>s.startsWith('Tür öffnen')))};
  // Meldung an einer Tür: Sie steht über den Waffenplätzen an der Stelle des Hinweises „Tür öffnen“; der macht so lange Pause und ist danach wieder da
  await tuer();await p.waitForTimeout(600);const vorher=await hinweis();
  await p.evaluate(()=>__T.zm.Give(__T.me(),4));await p.waitForTimeout(300);const dabei=await hinweis();
  r=await p.evaluate(()=>{const e=document.querySelector('#toast'),G=__T.G();return{an:e.classList.contains('on'),unten:Math.round(e.getBoundingClientRect().bottom),plaetzeOben:G.zrow?G.zrow.y:null}});
  check(vorher&&r.an&&!dabei&&r.plaetzeOben!=null&&r.unten<=r.plaetzeOben,'An einer Tür steht die Meldung über den Waffenplätzen; der Hinweis „Tür öffnen“ macht so lange Pause',Object.assign({hinweisVorher:vorher,hinweisDabei:dabei},r));
  for(let i=0;i<20&&await p.evaluate(()=>document.querySelector('#toast').classList.contains('on'));i++)await p.waitForTimeout(300);
  check(await hinweis(),'Nach der Meldung ist der Hinweis wieder da');
  // Spiel verloren: „Überrannt!“ steht allein da – nicht mehr mit „AM BODEN! Halte durch …“ darüber
  await p.evaluate(()=>{const m=__T.me();m.adm=null;__T.hurt(m,9999,null)});
  await p.waitForTimeout(700);await p.evaluate(()=>window.__txt.clear());await p.waitForTimeout(500);
  r=await p.evaluate(()=>({vorbei:!!__T.G().zm.over,ueberrannt:window.__txt.has('Überrannt!'),amBoden:window.__txt.has('AM BODEN!')||window.__txt.has('Halte durch …')}));
  check(r.vorbei&&r.ueberrannt&&!r.amBoden,'Nach dem letzten Treffer steht „Überrannt!“ allein da (ohne „AM BODEN! Halte durch …“)',r);
  for(let i=0;i<20&&!(await t.ov()).includes('end');i++)await p.waitForTimeout(300);await menue();

  console.log('\n3 · Raketenkrieg mit Fähigkeit: „Kaufen“ und der Fähigkeiten-Knopf kommen sich nicht in die Quere');
  check(await L.start(t,'rak'),'Raketenkrieg startet');await p.waitForTimeout(1500);
  r=await p.evaluate(()=>{const G=__T.G(),me=__T.me();me.adm={god:true};for(const q of G.players)if(q!==me&&q.bot){q.dummy=1;q.bot.rkShop=1e9}const q=G.map.rkWs.find(z=>z.k===1);__T.rk.Menu(false);me.x=q.x-30;me.y=q.y;me.vx=me.vy=0;me.z=0;me.cash=5000;return{waffe:me.wp[0]}});
  await p.waitForTimeout(700);const w0=r.waffe;
  r=await p.evaluate(()=>({ub:__T.useB(),ab:__T.abB()}));check(!!r.ub&&!!r.ab,'Am Waffenständer sind „Kaufen“ und der Fähigkeiten-Knopf da',{kaufen:!!r.ub,faehigkeit:!!r.ab});
  g=await rundgang(p,['Benutzen','Fähigkeit','Zielen','Nachladen']);
  check(g.fehlt===0&&g.schlecht.length===0,`Keine Überdeckung in ${GR.length} Fenstergrößen`,g.fehlt?g.fehlt+' fehlen':g.schlecht.slice(0,6));
  // eigene Anordnung („GUI anpassen“): Liegt ein Knopf dort, wo sonst „Kaufen“ stünde, weicht „Kaufen“ aus
  ub=await p.evaluate(()=>__T.useB());
  r=await p.evaluate(u=>{const h=__T.hud();h.reload.x=u.x/innerWidth;h.reload.y=u.y/innerHeight;const b=__T.btns(),n=__T.useB();let eng=1e9;for(const k of['fire','jump','reload','crouch','ads','gren'])eng=Math.min(eng,Math.hypot(n.x-b[k].x,n.y-b[k].y)-n.r-b[k].r);__T.opt.hud=null;__T.hud();return{eng:Math.round(eng),imBild:n.x-n.r>=0&&n.x+n.r<=innerWidth&&n.y-n.r>=0&&n.y+n.r<=innerHeight}},ub);
  check(r.eng>=0&&r.imBild,'Eigene Anordnung: „Kaufen“ weicht einem dorthin geschobenen Knopf aus',r);
  // eigene Anordnung mit zwei sich überdeckenden Knöpfen: Der Tipper geht an den Knopf, auf dem der Finger liegt
  r=await p.evaluate(()=>{const h=__T.hud(),a=__T.btns().ads;h.crouch.x=h.ads.x;h.crouch.y=(a.y+50)/innerHeight;const c=__T.btns().crouch;return{x:c.x,y:a.y+27,aufDucken:Math.hypot(0,a.y+27-c.y)<c.r,aufZielen:27<a.r}});
  await tipp(r);const nah=await p.evaluate(()=>{const m=__T.me(),o={ducken:!!m.cr,zielen:!!m.ads};__T.opt.hud=null;__T.hud();return o});await tipp(await p.evaluate(()=>__T.btns().crouch));
  check(r.aufDucken&&!r.aufZielen&&nah.ducken&&!nah.zielen,'Überdecken sich zwei verschobene Knöpfe, bekommt den Tipper der Knopf unter dem Finger (hier: Ducken, nicht Zielen)',nah);
  // mitten auf „Kaufen“ tippen: Die Waffe ist gekauft, die Fähigkeit bleibt unbenutzt
  ub=await p.evaluate(()=>__T.useB());if(ub)await tipp(ub);await p.waitForTimeout(300);
  r=await p.evaluate(()=>{const me=__T.me();return{waffe:me.wp[0],schrott:Math.round(me.cash),faehigkeitBenutzt:(me.abCd||0)>0}});
  check(r.waffe!==w0&&r.schrott<5000&&!r.faehigkeitBenutzt,'Tipper mitten auf „Kaufen“ kauft die Waffe und löst die Fähigkeit nicht aus',r);
  // Seit 0.35: Knöpfe unter „GUI anpassen“ dreimal vergrößert. Bis 0.34 lag „Kaufen“ am Handy dann auf „Nachladen“ und dem Fähigkeiten-Knopf,
  // der Fähigkeiten-Knopf auf dem Zielknopf. Beide setzt das Spiel selbst; die übrigen Knöpfe stehen, wo man sie hingestellt hat (deren Überdeckungen zählen hier nicht).
  r=await p.evaluate(()=>{const G=__T.G(),me=__T.me(),q=G.map.rkWs.find(z=>z.k!==1);me.x=q.x-30;me.y=q.y;me.vx=me.vy=0;me.z=0;me.cash=5000;
    const h=__T.hud();for(const k of['fire','jump','reload','crouch','ads','gren','stick'])h[k].s=Math.min(1.9,h[k].s*1.12**3);return{waffe:me.wp[0]}});
  await p.waitForTimeout(700);const w1=r.waffe,selbst=[];
  for(const[w,h]of GR){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(450);const Z=await p.evaluate(ziele);
    for(const n of['Benutzen','Fähigkeit']){const a=Z.find(z=>z.n===n);if(!a){selbst.push(`${w}×${h}: ${n} fehlt`);continue}
      if(a.x-a.r<0||a.x+a.r>w||a.y-a.r<0||a.y+a.r>h)selbst.push(`${w}×${h}: ${n} ragt über den Rand`);
      if(Math.hypot(a.x-w/2,a.y-h/2)<a.r)selbst.push(`${w}×${h}: ${n} liegt auf dem Fadenkreuz`);
      for(const z of Z)if(z!==a&&!(n==='Fähigkeit'&&z.n==='Benutzen')){const u=ueber(a,z);if(u>.5)selbst.push(`${w}×${h}: ${n}/${z.n} ${Math.round(u)} px`)}}}
  await p.setViewportSize({width:844,height:390});await p.waitForTimeout(450);
  check(selbst.length===0,`Knöpfe dreimal vergrößert: „Kaufen“ und der Fähigkeiten-Knopf liegen in ${GR.length} Fenstergrößen auf keinem anderen Knopf, nicht über dem Rand und nicht auf dem Fadenkreuz`,selbst.slice(0,8));
  // Tipper auf „Kaufen“ nah am Rand, zum nächsten Knopf hin (wie ein Daumen, der die Mitte nicht ganz trifft): Die Waffe ist gekauft, kein anderer Knopf hat reagiert
  ub=await p.evaluate(()=>{const u=__T.useB(),b=__T.btns(),Z=[__T.adsBtn(),__T.abB(),b.jump,b.reload,b.crouch,b.gren,b.fire].filter(Boolean);let n=null,nd=1e9;
    for(const z of Z){const d=Math.hypot(u.x-z.x,u.y-z.y)-z.r;if(d<nd){nd=d;n=z}}const l=Math.hypot(n.x-u.x,n.y-u.y);return{x:u.x+(n.x-u.x)/l*u.r*.8,y:u.y+(n.y-u.y)/l*u.r*.8}});
  const vor=await p.evaluate(()=>{const m=__T.me();return{zielen:!!m.ads,ducken:!!m.cr,faehigkeit:(m.abCd||0)>0}});
  await tipp(ub);await p.waitForTimeout(300);
  r=await p.evaluate(()=>{const me=__T.me();return{waffe:me.wp[0],schrott:Math.round(me.cash),zielen:!!me.ads,ducken:!!me.cr,faehigkeit:(me.abCd||0)>0}});
  check(r.waffe!==w1&&r.schrott<5000&&r.zielen===vor.zielen&&r.ducken===vor.ducken&&r.faehigkeit===vor.faehigkeit,'Knöpfe vergrößert: Tipper auf „Kaufen“ nah am Rand (zum nächsten Knopf hin) kauft die Waffe, kein anderer Knopf reagiert',{vorher:vor,nachher:r});
  await p.evaluate(()=>{__T.opt.hud=null;__T.hud()});

  console.log('\n4 · Raketenkrieg: Basis-Menü auf kleinen Handys');
  // Menü in einer Fenstergröße öffnen und messen: abgeschnittene Namen und Preise, und wie weit die unterste Karte unter den sichtbaren Teil ragt
  const basis=async(w,h,spr)=>{await p.evaluate(()=>__T.rk.Menu(false));await p.setViewportSize({width:w,height:h});await p.waitForTimeout(450);if(spr)await p.evaluate(l=>__T.lang(l),spr);
    await p.evaluate(()=>__T.rk.Menu(true));await p.waitForTimeout(800);
    return p.evaluate(g=>{const m=document.querySelector('#rkMenu'),su=m.getBoundingClientRect().bottom-m.clientTop,R=document.createRange(),o={namen:[],preise:[],unten:0};
      for(const b of m.querySelectorAll('.rki')){const n=b.querySelector('b'),e=b.querySelector('em');R.selectNodeContents(n);
        if(n.scrollWidth>n.clientWidth+1||(getComputedStyle(n).whiteSpace==='nowrap'&&R.getBoundingClientRect().width>n.getBoundingClientRect().width+.5))o.namen.push(g+' '+n.textContent);
        if(e.scrollWidth>e.clientWidth)o.preise.push(g+' '+n.textContent+' '+e.textContent.trim());
        o.unten=Math.max(o.unten,Math.round(b.getBoundingClientRect().bottom-su))}
      return o},w+'×'+h+(spr?' '+spr:''))};
  const B={karten:0,namen:[],preise:[],unten:[]};
  for(const[w,h,spr]of[[568,320],[640,300],[640,360],[667,375],[568,320,'en']]){const o=await basis(w,h,spr);B.karten+=await p.evaluate(()=>document.querySelectorAll('#rkMenu .rki').length);
    B.namen.push(...o.namen);B.preise.push(...o.preise);if(o.unten>0)B.unten.push(`${w}×${h}: ${o.unten} px`)}
  await p.evaluate(()=>{__T.rk.Menu(false);__T.lang('de')});
  check(B.karten===70&&B.namen.length===0,'Kein Name ist abgeschnitten (vier kleine Fenstergrößen, dazu einmal auf Englisch)',B.karten===70?B.namen.slice(0,6):B.karten+' Karten statt 70');
  check(B.preise.length===0,'Kein Preis ist abgeschnitten',B.preise.slice(0,6));
  check(B.unten.length===0,'Beide Reihen sind ohne Rollen ganz im Bild',B.unten);
  await p.setViewportSize({width:844,height:390});await p.waitForTimeout(400);await menue();

  console.log('\n5 · Kleines Handy (568×320): Fähigkeiten-Knopf neben dem Zielknopf');
  await p.setViewportSize({width:568,height:320});await p.waitForTimeout(500);
  check(await L.start(t,'dm'),'Deathmatch startet');await p.evaluate(()=>{const G=__T.G(),me=__T.me();me.adm={god:true};for(const q of G.players)if(q!==me&&q.bot)q.dummy=1});await p.waitForTimeout(800);
  r=await p.evaluate(()=>({ab:__T.abB(),ads:__T.adsBtn()}));
  check(!!r.ab&&!!r.ads&&Math.hypot(r.ab.x-r.ads.x,r.ab.y-r.ads.y)>=r.ab.r+r.ads.r,'Die beiden Knöpfe berühren sich nicht',r.ab&&r.ads&&{abstand:Math.round(Math.hypot(r.ab.x-r.ads.x,r.ab.y-r.ads.y)-r.ab.r-r.ads.r)});
  if(r.ab)await tipp({x:r.ab.x-r.ab.r+2,y:r.ab.y});
  r=await p.evaluate(()=>{const me=__T.me();return{faehigkeitBenutzt:(me.abCd||0)>0,zielen:!!me.ads}});
  check(r.faehigkeitBenutzt&&!r.zielen,'Tipper auf den linken Rand des Fähigkeiten-Knopfs löst die Fähigkeit aus (und schaltet nicht das Zielen um)',r);
  // Einstellungen im laufenden Match: Überschrift unter den Knöpfen am oberen Rand, Spielbild dahinter deutlich abgedunkelt
  await tipp(await p.evaluate(()=>{const q=document.querySelector('#setB').getBoundingClientRect();return{x:q.x+q.width/2,y:q.y+q.height/2}}));await p.waitForTimeout(500);
  r=await p.evaluate(()=>{const s=document.querySelector('#settings'),a=getComputedStyle(s).backgroundColor.match(/[\d.]+/g)||[];return{offen:s.classList.contains('on'),titel:Math.round(s.querySelector('h2').getBoundingClientRect().top-Math.max(...[...document.querySelectorAll('.ib.on')].map(e=>e.getBoundingClientRect().bottom))),deckkraft:a.length>3?+a[3]:1}});
  check(r.offen&&r.titel>=0&&r.deckkraft>=.7,'Einstellungen im Match: Überschrift liegt nicht unter den Knöpfen am oberen Rand, Spielbild dahinter ist abgedunkelt',r);
  await p.keyboard.press('Escape');await p.waitForTimeout(500);check(!(await t.ov()).includes('settings'),'Einstellungen lassen sich wieder schließen',await t.ov());

  console.log('\n6 · Upgrade-Auswahl: lange Namen und vier Karten (PC-Größe und drei Handy-Größen)');
  // die vier Upgrades mit den längsten Namen zeigen und messen: Name über den Kartenrand, Zahl der Reihen, Rand unter dem Bild, Überschrift unter den Knöpfen oben
  const KG=[[1280,720],[844,390],[640,360],[568,320]],K=[];
  await p.addStyleTag({content:'.card{animation:none!important;transition:none!important;transform:none!important}'}); // gemessen wird die Endlage, nicht die Einblend-Bewegung
  for(const[w,h]of KG){await p.setViewportSize({width:w,height:h});await p.waitForTimeout(400);await p.evaluate(()=>__T.zeig(['regen','boom','triple','orbit']));await p.waitForTimeout(900);
    K.push(await p.evaluate(g=>{const R=document.createRange(),o={g,n:0,ab:[],reihen:new Set(),unten:0};
      for(const c of document.querySelectorAll('#cards .card')){const nm=c.querySelector('.nm'),q=c.getBoundingClientRect();R.selectNodeContents(nm);let re=0;for(const r of R.getClientRects())re=Math.max(re,r.right);
        o.n++;if(re>q.right-c.clientLeft+.5)o.ab.push(nm.textContent.replace(/\u00ad/g,''));o.reihen.add(Math.round(q.top));o.unten=Math.max(o.unten,Math.round(q.bottom-innerHeight))}
      o.reihen=o.reihen.size;o.titel=Math.round(document.querySelector('#pickT').getBoundingClientRect().top-Math.max(...[...document.querySelectorAll('.ib.on')].map(e=>e.getBoundingClientRect().bottom)));return o},w+'×'+h))}
  await p.evaluate(()=>__T.zeigAus());
  check(K.every(o=>o.n===4&&o.ab.length===0),'Kein Kartenname ist abgeschnitten',K.filter(o=>o.ab.length||o.n!==4).map(o=>o.g+': '+(o.ab.join(', ')||o.n+' Karten')));
  check(K.every(o=>o.reihen===1)&&K.slice(0,3).every(o=>o.unten<=0),'Alle vier Karten stehen in einer Reihe und sind ab 640×360 ganz im Bild',K.map(o=>`${o.g}: ${o.reihen} Reihe(n), ${o.unten} px unter dem Bildrand`));
  check(K.slice(1).every(o=>o.titel>=0),'Am Handy liegt die Überschrift nicht unter den Knöpfen am oberen Rand',K.slice(1).map(o=>`${o.g}: ${o.titel} px`));
  console.log('\n7 · Countdown am kleinen Handy (seit 0.33): Karten-Schild, Punkteanzeigen, Uhr, große Zahl und Tipp überdecken sich nicht');
  // läuft im Spiel, zwei Bilder lang: Wo werden das Karten-Schild (Kasten um den Kartennamen), die große Zahl, die Uhr und der Raketenkrieg-Tipp gezeichnet, wo stehen die Punkteanzeigen?
  const cdMess=()=>new Promise(res=>{const P=CanvasRenderingContext2D.prototype,o=P.fillText,name=__T.G().map.n,m={};
    P.fillText=function(t,x,y){t=String(t);const B=/Bungee/.test(this.font),w=this.measureText(t);
      if(t===name&&B)m.schild={l:x-w.width/2-22,r:x+w.width/2+22,o:y-42,u:y+16};
      else if(/^[123]$/.test(t)&&B)m.zahl={o:y-w.actualBoundingBoxAscent,u:y+w.actualBoundingBoxDescent};
      else if(/^\d+:\d\d$/.test(t)&&B)m.uhr={o:y-18,u:y+6};
      else if(/^Tipp: /.test(t))m.tipp={l:x-w.width/2,r:x+w.width/2,o:y-w.actualBoundingBoxAscent,u:y+w.actualBoundingBoxDescent};
      return o.apply(this,arguments)};
    requestAnimationFrame(()=>requestAnimationFrame(()=>{P.fillText=o;const s=m.schild,z=m.zahl,R=Math.round,e={gefunden:!!(s&&z)};
      if(s&&z){let pu=0;for(const el of document.querySelectorAll('#hud .pill')){const q=el.getBoundingClientRect();if(Math.min(q.right,s.r)>Math.max(q.left,s.l))pu=Math.max(pu,Math.min(q.bottom,s.u)-Math.max(q.top,s.o))}
        Object.assign(e,{schild:[R(s.o),R(s.u)],zahl:[R(z.o),R(z.u)],schildAufPunkten:R(pu),schildAufUhr:m.uhr?R(Math.max(0,Math.min(m.uhr.u,s.u)-Math.max(m.uhr.o,s.o))):0,zahlAufSchild:R(Math.max(0,s.u-z.o)),zahlAufWaffenanzeige:R(Math.max(0,z.u-(innerHeight-66))),tipp:null});
        if(m.tipp)Object.assign(e,{tipp:[R(m.tipp.l),R(m.tipp.r),R(m.tipp.o),R(m.tipp.u)],tippUeberRand:R(Math.max(0,-m.tipp.l,m.tipp.r-innerWidth)),tippAufZahl:R(Math.max(0,Math.min(z.u,m.tipp.u)-Math.max(z.o,m.tipp.o)))})}
      res(e)}))});
  // Match von Hand starten und den Countdown erwischen: gemessen wird kurz nach dem Wechsel auf die „2“, dann ist die Zahl am größten
  const countdown=async(w,h,gm)=>{await p.evaluate(()=>__T.zuMenue());await p.setViewportSize({width:w,height:h});await p.waitForTimeout(1300);
    await p.evaluate(gm=>{document.querySelector('#mpSolo').click();document.querySelector(`[data-k="gm"] [data-v="${gm}"]`).click();document.querySelector('#go').click()},gm);
    for(let i=0;i<200;i++){const st=await p.evaluate(()=>!document.querySelector('#blende.on')&&__T.G().mode!=='demo'&&__T.G().state);
      if(st==='count'){for(let k=0;k<90;k++){const tm=await p.evaluate(()=>__T.G().timer);if(tm<2.05&&tm-Math.floor(tm)>.8)break;await p.waitForTimeout(30)}return p.evaluate(cdMess)}
      if(st==='play')break;await p.waitForTimeout(100)}
    return{gefunden:false}};
  const frei=c=>c.gefunden&&c.schildAufPunkten<=0&&c.schildAufUhr===0&&c.zahlAufSchild===0&&c.zahlAufWaffenanzeige===0;
  r=await countdown(568,320,'dm');
  check(frei(r),'568×320, Deathmatch (zwei Reihen Punkteanzeigen): Das Karten-Schild liegt unter den Punkteanzeigen, die Zahl unter dem Schild und über der Waffenanzeige (bis 0.32 lag das Schild 34 px auf den Punkteanzeigen)',r);
  r=await countdown(568,320,'rak');
  check(frei(r)&&!r.tippAufZahl,'568×320, Raketenkrieg: Schild unter Punkteanzeigen und Uhr, Zahl darunter und über der Waffenanzeige, kein Tipp quer über der Zahl (bis 0.32: Schild 38 px auf den Punkteanzeigen, Tipp 14 px auf der Zahl)',r);
  r=await countdown(640,360,'rak');
  check(frei(r)&&!!r.tipp&&r.tippUeberRand===0&&r.tippAufZahl===0,'640×360, Raketenkrieg: Schild unter Punkteanzeigen und Uhr (bis 0.32: 8 und 24 px darauf); der Tipp zum Waffenständer steht unter der Zahl und passt in die Bildbreite',r);
  check(t.errs.length===0,'Keine JavaScript-Fehler',t.errs.slice(0,3));await t.close();
  done();
})();
