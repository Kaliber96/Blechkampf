// Klettern, Türme und Hütten:  node tests/klettern.js
// Geprüft wird die Spiel-Logik im Einzelspieler auf einer großen Karte (Großstadt): auf Kisten springen, Turmtreppe hochlaufen,
// herunterfallen, Sichtlinie der Bots zu erhöht stehenden Spielern, Hütten mit Tür, und dass Bots unten bleiben.
// Nicht geprüft: wie es aussieht und wie es sich mit echter Maus/echtem Handy anfühlt.
const L=require('./lib'),{check,done}=L;
(async()=>{
  // Jeder Wechsel des Bodens wird im Spiel selbst mitgeschrieben (Spieler, neue Bodenhöhe, Höhe darüber). Von außen abzufragen reicht nicht:
  // Der unsichtbare Test-Browser zeichnet zeitweise nur wenige Bilder pro Sekunde, kurze Zustände gingen zwischen zwei Abfragen verloren.
  const t=await L.open({patch:s=>{const a='if(f!==(p.fz||0)){p.fz=f;p.z=Math.max(0,az-f);';if(!s.includes(a))throw new Error('floorStep nicht gefunden');const b='if(cl)floorStep(p,az);else if(p.fz){';if(!s.includes(b))throw new Error('collide-Ende nicht gefunden');
    // __halt: Sobald der Spieler auf dieser Bodenhöhe aufsetzt, lässt das Spiel selbst im selben Rechenschritt die Vorwärts-Taste los und hält ihn an.
    // Grund: Auf der Kiste landet er kurz vor deren Ende; mit gedrückter Taste läuft er in Bruchteilen einer Sekunde wieder hinunter.
    // Bei langsamem Test-Browser kam die Abfrage von außen dafür zu spät (im Gesamtlauf vorgekommen).
    return s.replace(a,a+'if(window.__fl)window.__fl.push([p.i,f,Math.round(p.z)]);').replace(b,'if(cl){floorStep(p,az);if(window.__halt&&p.human&&p.fz===window.__halt&&(p.z||0)<=0){window.__halt=0;window.__halted=1;p.vx=p.vy=0;dispatchEvent(new KeyboardEvent(\'keyup\',{code:\'KeyW\',key:\'w\'}))}}else if(p.fz){').replace('window.__T={','window.__T={MAPS,los,losRaw,wallAt,flowTo,cellOf,PZ,climbs,tgtPitch,shoot,collide,')},
    ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'}),'blechduell-opt':JSON.stringify({mode:'solo',gm:'dm',nick:'Tester',gfx:'schnell',map:14,dmb:1})}});const p=t.p;
  await L.toMenu(t);check(await L.start(t,'dm'),'Match startet');
  // Der erste Tastendruck fängt im Test-Browser die Maus; die erste „Mausbewegung“ danach verdreht einmalig die Blickrichtung. Das vorab abwarten.
  await p.keyboard.press('KeyW');await p.waitForTimeout(900);
  const karte=await p.evaluate(()=>{const G=__T.G(),m=G.map;return{n:m.n,T:m.w.filter(w=>w[4]==='T').length,t:m.w.filter(w=>w[4]==='t').length,huts:(m.huts||[]).length,floors:m.floors.length}});
  check(karte.n==='Großstadt'&&karte.T===2&&karte.t===8&&karte.huts>=2,'Großstadt hat zwei Türme (je vier Stufen) und Hütten',karte);
  // Hilfen: Spieler unverwundbar halten, an einen Ort setzen, Zustand lesen
  const setze=(x,y,aim)=>p.evaluate(([x,y,aim])=>{const m=__T.me();Object.assign(m,{x,y,z:0,vz:0,fz:0,vx:0,vy:0,kx:0,ky:0,aim,pt:0});m.hp=m.st.maxHp=1e6},[x,y,aim]);
  const lage=()=>p.evaluate(()=>{const m=__T.me();m.hp=1e6;return{x:Math.round(m.x),y:Math.round(m.y),z:Math.round(m.z||0),fz:m.fz||0}});
  await p.evaluate(()=>{window.__fl=[];window.__rec={t0:__T.G().time,w0:performance.now()}});
  const neu=()=>p.evaluate(()=>{window.__fl=[]}),weg=()=>p.evaluate(()=>{const i=__T.me().i;return __fl.filter(q=>q[0]===i).map(q=>[q[1],q[2]])});
  const bis=async(fn,ms=4000)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(60)}};

  console.log('\n1 · Auf eine Kiste springen');
  const k=await p.evaluate(()=>{const G=__T.G();for(const w of G.map.w){if(w[4]!=='k')continue;const y=w[1]+w[3]/2;let frei=true;for(let x=w[0]-150;x<w[0]-25;x+=20)if(__T.wallAt(x,y,24,30))frei=false;if(frei)return[w[0],w[1],w[2],w[3]]}return null});
  check(!!k,'Kiste mit freiem Anlauf gefunden',k);
  if(k){await setze(k[0]-70,k[1]+k[3]/2,0);await p.waitForTimeout(200);await p.evaluate(()=>{__T.me().aim=0});
    await p.keyboard.down('KeyW');await p.waitForTimeout(500);let s=await lage();
    check(s.fz===0&&s.x<k[0]&&Math.abs(s.y-(k[1]+k[3]/2))<12,'Ohne Sprung hält die Kiste den Spieler auf',s);
    let oben=null;await p.evaluate(()=>{window.__halt=75;window.__halted=0});for(let v=0;v<5&&!oben;v++){await p.keyboard.press('Space');oben=await bis(()=>{const m=__T.me();return window.__halted&&m.fz===75&&m.z<=0},2500)}
    await p.keyboard.up('KeyW');await p.evaluate(()=>{window.__halt=0});s=await lage();check(!!oben&&s.fz===75,'Mit Sprung landet der Spieler oben auf der Kiste (Höhe 75)',s);
    const h=await p.evaluate(()=>{const m=__T.me();return{pz:__T.PZ(m)}});check(h.pz>=75,'Die Höhe über dem Boden stimmt (fürs Zielen und Getroffenwerden)',h);
    // herunterlaufen
    await p.evaluate(()=>{__T.me().aim=Math.PI});await neu();await p.keyboard.down('KeyW');const unten=await bis(()=>{const m=__T.me();return(m.fz||0)===0&&(m.z||0)<=0},9000);await p.keyboard.up('KeyW');const w1=await weg();
    check(!!unten&&w1.length===1&&w1[0][0]===0&&w1[0][1]===75,'Von der Kiste herunterlaufen: der Spieler fällt aus 75 Höhe auf den Boden zurück',{weg:w1,...(await lage())})}

  console.log('\n2 · Turm: Treppe hoch, oben stehen, herunterfallen');
  const tw=await p.evaluate(()=>{const G=__T.G(),T=G.map.w.find(w=>w[4]==='T'),st=G.map.w.filter(w=>w[4]==='t'&&Math.abs(w[0]+w[2]/2-(T[0]+T[2]/2))<T[2]*1.6&&w[1]>=T[1]-2&&w[1]+w[3]<=T[1]+T[3]+2).sort((a,b)=>a[5]-b[5]);
    return{T:[T[0],T[1],T[2],T[3]],st:st.map(w=>[w[0]+w[2]/2,w[1]+w[3]/2,w[5]])}});
  check(tw.st.length===4&&tw.st.map(q=>q[2]).join()==='22,44,66,88','Vier Stufen (22 bis 88) führen auf den Turm (Plattform 110)',tw.st.map(q=>q[2]));
  if(tw.st.length===4){const[a,b]=[tw.st[0],tw.st[3]],dir=Math.atan2(b[1]-a[1],b[0]-a[0]),ex=a[0]-Math.cos(dir)*90,ey=a[1]-Math.sin(dir)*90;
    await setze(ex,ey,dir);await p.waitForTimeout(150);let s=await lage();check(s.fz===0,'Start vor der untersten Stufe auf dem Boden',s);
    await neu();await p.keyboard.down('KeyW');
    const ob=await bis(()=>{const m=__T.me(),G=__T.G(),T=G.map.w.find(w=>w[4]==='T');return m.fz===110&&m.z<=0&&m.x>T[0]+25&&m.x<T[0]+T[2]-25},12000);await p.keyboard.up('KeyW');const stufen=(await weg()).map(q=>q[0]);
    check(!!ob&&stufen.join()==='22,44,66,88,110','Geradeaus die Treppe hoch, ohne zu springen: jede Stufe hebt den Spieler an, oben steht er auf der Plattform',ob?stufen:{stufen,...(await p.evaluate(()=>{const m=__T.me(),G=__T.G();return{x:Math.round(m.x),y:Math.round(m.y),z:Math.round(m.z),fz:m.fz,aim:+m.aim.toFixed(2),vx:Math.round(m.vx),vy:Math.round(m.vy),alive:m.alive,st:G.state,T:G.map.w.find(w=>w[4]==='T').slice(0,4)}}))});
    // oben stehen: Mitte der Plattform
    await p.evaluate(([cx,cy])=>{const m=__T.me();Object.assign(m,{x:cx,y:cy,z:0,vz:0,fz:110,vx:0,vy:0})},[tw.T[0]+tw.T[2]/2,tw.T[1]+tw.T[3]/2]);await p.waitForTimeout(400);s=await lage();
    check(s.fz===110&&s.z===0,'Oben auf dem Turm bleibt der Spieler stehen',s);
    // Sichtlinie der Bots
    const sicht=await p.evaluate(()=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);if(!bot)return null;const alt={x:bot.x,y:bot.y};let fern=0,n=0,ohne=0,ort=null;
      for(let i=0;i<24;i++){const a=i*Math.PI/12,x=m.x+Math.cos(a)*520,y=m.y+Math.sin(a)*520;if(x<60||y<60||x>G.map.w.W||__T.wallAt(x,y,30,30))continue;
        // nur Richtungen zählen, in denen am Boden nichts dazwischensteht (bis kurz vor den Turm)
        const rand={x:m.x+Math.cos(a)*170,y:m.y+Math.sin(a)*170};bot.x=x;bot.y=y;bot.z=0;bot.fz=0;if(!__T.losRaw(bot,rand))continue;n++;if(__T.los(bot,m)){fern++;if(!ort)ort=[x,y]}const f=m.fz;m.fz=0;if(__T.losRaw(bot,m))ohne++;m.fz=f}
      // direkt unter der Plattformkante: der Turm selbst verdeckt den Spieler
      bot.x=m.x+150;bot.y=m.y;const nah=__T.los(bot,m);bot.x=alt.x;bot.y=alt.y;return{n,fern,ohne,nah,ort}});
    check(sicht&&sicht.n>0&&sicht.fern===sicht.n,'Bots sehen einen Spieler auf dem Turm aus der Entfernung (freie Richtungen: alle)',sicht);
    check(sicht&&sicht.ohne===0,'Gegenprobe: ohne Höhen-Rechnung wäre der Spieler für Bots unsichtbar (er steht „in“ einem Hindernis)',sicht);
    // Schüsse: vom Turm hinunter und vom Boden hinauf
    if(sicht&&sicht.ort){let tr=false;for(let v=0;v<14&&!tr;v++){tr=await p.evaluate(([x,y])=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);if(window.__bh==null){window.__bh=1;bot.st.maxHp=bot.hp=5000}
        if(bot.hp<5000||!bot.alive)return true;Object.assign(bot,{x,y,vx:0,vy:0,z:0});m.aim=Math.atan2(bot.y-m.y,bot.x-m.x);m.pt=__T.tgtPitch(m,bot);m.ammo=m.st.mag;__T.shoot(m);return false},sicht.ort);await p.waitForTimeout(160)}
      check(tr,'Ein Schuss vom Turm hinunter trifft einen Bot am Boden');
      // Der Spieler stellt sich an die Kante zum Bot hin (in der Mitte der Plattform deckt ihn die Kante teilweise – das ist gewollt)
      await p.evaluate(([x,y])=>{const G=__T.G(),m=__T.me(),T=G.map.w.find(w=>w[4]==='T'),cx=T[0]+T[2]/2,cy=T[1]+T[3]/2,a=Math.atan2(y-cy,x-cx);Object.assign(m,{x:clamp2(cx+Math.cos(a)*400,T[0]+34,T[0]+T[2]-34),y:clamp2(cy+Math.sin(a)*400,T[1]+34,T[1]+T[3]-34),z:0,vz:0,fz:110,vx:0,vy:0});m.hp=m.st.maxHp=1e6;function clamp2(v,a,b){return Math.max(a,Math.min(b,v))}},sicht.ort);
      let hit=false;for(let v=0;v<10&&!hit;v++){await p.evaluate(([x,y])=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);bot.hp=bot.st.maxHp=5000;bot.alive=true;if(!__T.los(bot,m)||Math.hypot(bot.x-m.x,bot.y-m.y)>640)Object.assign(bot,{x,y,vx:0,vy:0,z:0})},sicht.ort);hit=!!(await bis(()=>__T.me().hp<1e6-1,2500))}
      check(hit,'Ein Bot am Boden trifft den Spieler oben am Turmrand (er zielt hinauf und hält Abstand)',await p.evaluate(()=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);return Math.round(1e6-m.hp)+' Schaden, Abstand '+Math.round(Math.hypot(bot.x-m.x,bot.y-m.y))}))}
    await p.evaluate(([cx,cy])=>{const m=__T.me();Object.assign(m,{x:cx,y:cy,z:0,vz:0,fz:110,vx:0,vy:0})},[tw.T[0]+tw.T[2]/2,tw.T[1]+tw.T[3]/2]);await p.waitForTimeout(200);
    // herunterlaufen: fällt
    await p.evaluate(()=>{__T.me().aim=Math.PI/2});await neu();await p.keyboard.down('KeyW');const boden=await bis(()=>{const m=__T.me();return(m.fz||0)===0&&m.z<=0},9000);await p.keyboard.up('KeyW');const w2=await weg();
    check(!!boden&&w2.length===1&&w2[0][0]===0&&w2[0][1]===110,'Über die Kante laufen: der Spieler fällt aus 110 Höhe vom Turm und landet am Boden',{weg:w2,...(await lage())})}

  console.log('\n3 · Bots bleiben unten');
  const botk=await p.evaluate(([k,st])=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);if(!bot||!k)return null;const r={kl:__T.climbs(bot),ich:__T.climbs(m)};
    Object.assign(bot,{x:k[0]+k[2]/2,y:k[1]+k[3]/2,z:60,vz:0,fz:0});return r},[k,tw.st]);await p.waitForTimeout(500);
  const botn=await p.evaluate(k=>{const G=__T.G(),m=__T.me(),bot=G.players.find(q=>q!==m);return{fz:bot.fz||0,drin:bot.x>k[0]&&bot.x<k[0]+k[2]&&bot.y>k[1]&&bot.y<k[1]+k[3]}},k);
  check(botk&&botk.ich&&!botk.kl&&botn.fz===0&&!botn.drin,'Ein Bot, der über einer Kiste in der Luft ist, wird hinausgeschoben und steht nicht oben',{...botk,...botn});

  console.log('\n4 · Hütte: Tür, Innenraum, Dach');
  const hut=await p.evaluate(()=>{const G=__T.G(),h=G.map.huts[0],cx=h[0]+h[2]/2,cy=h[1]+h[3]/2,g=__T.grid(),d=__T.flowTo({i:977,x:cx,y:cy});
    // irgendein freies Feld weit weg von der Hütte: gibt es einen Weg hinein?
    let weg=-1;for(let j=0;j<g.GH&&weg<0;j++)for(let i=0;i<g.GW;i++){const x=i*g.CS+25,y=j*g.CS+25;if(!g.block[j*g.GW+i]&&Math.hypot(x-cx,y-cy)>700){weg=d[j*g.GW+i];break}}
    return{h:[h[0],h[1],h[2],h[3]],cx,cy,innenFrei:!g.block[__T.cellOf(cx,cy)],weg,dach:!!__T.wallAt(cx,cy,5,150),raum:!__T.wallAt(cx,cy,5,40)}});
  check(hut.innenFrei&&hut.weg>0,'Die Hütte hat eine Tür: Bots finden einen Weg von draußen in den Innenraum',hut);
  check(hut.dach&&hut.raum,'Innen ist frei, darüber liegt das Dach (hält Schüsse von oben ab)',{dach:hut.dach,raum:hut.raum});
  await setze(hut.cx,hut.cy,0);await p.waitForTimeout(400);let s2=await lage();check(Math.abs(s2.x-hut.cx)<6&&Math.abs(s2.y-hut.cy)<6,'Der Spieler kann in der Hütte stehen (wird nicht hinausgeschoben)',s2);

  // Mauern bleiben Mauern: Nur wer wirklich höher ist als die Mauer (130), kommt darüber – ein Doppelsprung vom Boden (höchstens rund 112) reicht nicht.
  // Hüttenwände zählen bis unters Dach (190), damit niemand durchs Dach in die Hütte fällt.
  const mau=await p.evaluate(()=>{const G=__T.G(),m=__T.me(),r=m.st.radius,h=G.map.huts[0],inH=w=>w[0]>=h[0]-3&&w[1]>=h[1]-3&&w[0]+w[2]<=h[0]+h[2]+3&&w[1]+w[3]<=h[1]+h[3]+3;
    const allein=w=>{const cx=w[0]+w[2]/2,cy=w[1]+w[3]/2;return!G.map.w.some(q=>q!==w&&cx>q[0]-40&&cx<q[0]+q[2]+40&&cy>q[1]-40&&cy<q[1]+q[3]+40)};
    const probe=(w,az)=>{const cx=w[0]+w[2]/2,cy=w[1]+w[3]/2;Object.assign(m,{x:cx,y:cy,z:az,fz:0,vz:0});__T.collide(m);return Math.abs(m.x-cx)<1&&Math.abs(m.y-cy)<1};
    const wand=G.map.w.find(w=>(w[4]||'w')==='w'&&!w.top&&allein(w)),hw=G.map.w.find(w=>(w[4]||'w')==='w'&&inH(w)&&allein(w));
    const o={wand:wand?[110,128,131].map(z=>probe(wand,z)):null,huette:hw?[131,188,191].map(z=>probe(hw,z)):null,dachhoch:G.map.w.filter(w=>w.top===190).length,huts:G.map.huts.length};
    Object.assign(m,{x:h[0]+h[2]/2,y:h[1]+h[3]/2,z:0,fz:0,vz:0});return o});
  check(mau.wand&&mau.wand.join()==='false,false,true','Mauern bleiben Mauern: in Höhe 110 und 128 hält die Mauer (130) auf, erst darüber ist der Weg frei',mau.wand);
  check(mau.huette&&mau.huette.join()==='false,false,true'&&mau.dachhoch===mau.huts*5,'Hüttenwände halten bis unters Dach (190) auf – niemand fällt durchs Dach hinein',mau);

  console.log('\n5 · Zombie-Karte und kleine Karten');
  const and=await p.evaluate(()=>({z:__T.MAPS.filter(m=>m.zmap).map(m=>[m.n,m.floors.length,(m.huts||[]).length,m.w.filter(w=>w[4]==='T'||w[4]==='t').length]),lobby:__T.MAPS.filter(m=>m.lobby).map(m=>[(m.huts||[]).length,m.w.filter(w=>w[4]==='T').length])}));
  check(and.z.length>0&&and.z.every(q=>q[1]===0&&q[2]===0&&q[3]===0),'Zombie-Karte: keine Türme, keine Hütten, keine Kletterflächen',and.z);
  check(and.lobby.every(q=>q[0]===0&&q[1]===0),'Trainingshalle bleibt, wie sie war',and.lobby);
  const sym=await p.evaluate(()=>__T.MAPS.filter(m=>(m.huts||[]).length||m.w.some(w=>w[4]==='T')).map(m=>{const T=m.w.filter(w=>w[4]==='T'),bw=m.sz?Math.round(m.sz[0]*1.25):m.big?4350:2000,bh=m.sz?Math.round(m.sz[1]*1.25):m.big?2447:1125; // Kartengröße wie im Spiel (setArena, Maßstab 1,25)
    const mitte=q=>[q[0]+q[2]/2,q[1]+q[3]/2],paar=L=>L.length%2===0&&L.every(a=>L.some(b=>b!==a&&Math.abs(mitte(a)[0]+mitte(b)[0]-bw)<8&&Math.abs(mitte(a)[1]+mitte(b)[1]-bh)<8));return[m.n,paar(T),paar(m.huts||[])]}));
  check(sym.length>=5&&sym.every(q=>q[1]&&q[2]),'Türme und Hütten stehen auf jeder Karte paarweise gespiegelt (keine Seite im Vorteil)',sym.every(q=>q[1]&&q[2])?sym.map(q=>q[0]).join(', '):'nicht gespiegelt: '+sym.filter(q=>!q[1]||!q[2]).map(q=>q[0]+(q[1]?'':' (Türme)')+(q[2]?'':' (Hütten)')).join(', '));
  const tempo=await p.evaluate(()=>({spiel:+(__T.G().time-__rec.t0).toFixed(1),echt:+((performance.now()-__rec.w0)/1000).toFixed(1)}));console.log('\n  (Spielzeit '+tempo.spiel+' s in '+tempo.echt+' s echter Zeit)');
  if(t.errs.length)console.log('\n'+t.errs.slice(0,6).join('\n'));check(t.errs.length===0,'keine Fehlermeldungen im Verlauf',t.errs.slice(0,3));
  await t.close();done();
})().catch(e=>{console.error(e);process.exit(1)});
