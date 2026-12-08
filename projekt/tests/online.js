// Online-Ablauf mit zwei Spielfenstern: Freundesanfrage, Party-Einladung, Lobby per Code, Match.
// Der Vermittlungsserver (PeerJS-Server) läuft dabei im Testprozess selbst – der öffentliche Server wird NICHT benutzt.
// Geprüft wird also die Spiellogik, nicht die Erreichbarkeit im echten Internet (Router, Mobilfunk, öffentliche Server).
// Der Testserver ist bewusst so streng wie der öffentliche Dienst: Wer ihm eine Nachricht mit unbekanntem Aufbau schickt, fliegt raus.
// (Genau daran scheiterten bis 0.12.1 Freundesanfragen und Lobby-Beitritt – der gutmütige Testserver hatte es durchgehen lassen.)
// Die Prüfung gegen den echten Dienst macht tests/dienst.js.
// Seit 0.35 dazu (Abschnitt 12b): Hinweis im Admin-Menü, wenn der Freund nicht auf die Admin-Anfrage antwortet. Mit 0.34 schlägt genau diese 1 Prüfung fehl.
const {PeerServer}=require('peer');const L=require('./lib'),{check,done}=L;
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(200)}};
(async()=>{
  const PORT=9200+Math.floor(Math.random()*400),srv=PeerServer({port:PORT,host:'127.0.0.1',path:'/'});
  let kaputt=0;const okMsg=m=>{if(!['OFFER','ANSWER','CANDIDATE'].includes(m.type))return true;const q=m.payload;
    return!!q&&typeof q==='object'&&typeof q.connectionId==='string'&&(q.type==='data'||q.type==='media')&&(m.type==='CANDIDATE'?!!q.candidate&&typeof q.candidate==='object':!!q.sdp&&typeof q.sdp==='object')};
  srv.on('message',(client,m)=>{if(okMsg(m))return;kaputt++;m.type='UNGUELTIG';try{client.getSocket().close()}catch(e){}});
  const peer={debug:0,host:'127.0.0.1',port:PORT,path:'/',secure:false,config:{iceServers:[]}};
  // https: Der Admin-Schutz braucht die eingebaute Verschlüsselung des Browsers – die gibt es nur auf gesicherten Seiten (wie auf der echten Website)
  const mk=(nick,pid)=>L.open({peer,https:true,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  const A=await mk('Anna','aaaaaa1111'),B=await mk('Ben','bbbbbb2222');await L.toMenu(A);await L.toMenu(B);

  console.log('\n10 · Freunde');
  const fa=await A.p.evaluate(()=>__T.frCode()),fb=await B.p.evaluate(()=>__T.frCode());
  check(fa==='AAAAAA'&&fb==='BBBBBB','Freundescodes',[fa,fb]);
  // Niemand hat das Freunde-Fenster geöffnet: der Dienst muss trotzdem von selbst laufen
  const auto=await wait(A.p,()=>__T.FR.ok,9000)&&await wait(B.p,()=>__T.FR.ok,9000);
  check(!!auto,'Freunde-Dienst verbindet sich von selbst (ohne das Fenster zu öffnen)');
  // Ben tippt Annas Code ein und drückt auf der Tastatur Enter/OK
  await B.p.evaluate(()=>document.querySelector('#toFr').click());await B.p.fill('#frIn',fa);const t1=Date.now();await B.p.press('#frIn','Enter');
  const req=await wait(A.p,()=>__T.FR.req.length&&__T.FR.req[0].c,10000);const dt1=Date.now()-t1;
  check(req===fb,'Freundescode + Enter: Anfrage kommt beim anderen an (er hat das Fenster nie geöffnet)',req);
  check(dt1<2500,'… und zwar sofort über den Vermittlungsserver',dt1+' ms');
  const sent=await wait(B.p,()=>/gesendet/.test(document.querySelector('#toast').textContent)&&document.querySelector('#toast').textContent,6000);
  check(!!sent&&/Anna/.test(sent),'Absender bekommt die Bestätigung „gesendet“ mit dem Namen des Freundes',sent);
  await A.p.evaluate(c=>__T.frAccept(c),fb);
  const fr=await wait(B.p,()=>__T.FR.list.some(f=>f.c==='AAAAAA'&&!f.p),10000);
  check(!!fr,'Annahme kommt zurück: beide sind Freunde');
  // Unbekannter Code: Anfrage wird gespeichert, klare Meldung statt Schweigen
  await B.p.fill('#frIn','ZZZZZZ');await B.p.press('#frIn','Enter');
  const off=await wait(B.p,()=>/nicht online/.test(document.querySelector('#toast').textContent)&&document.querySelector('#toast').textContent,12000);
  check(!!off,'Freund nicht online: Meldung „gespeichert, geht von selbst raus“',off&&off.slice(0,50));
  await B.p.evaluate(()=>{__T.FR.list=__T.FR.list.filter(f=>f.c!=='ZZZZZZ');document.querySelector('#frDone').click()});

  console.log('\n11 · Online: Lobby');
  await A.p.evaluate(()=>document.querySelector('#mpOnline').click());await A.p.waitForTimeout(300);
  check((await A.ov()).includes('net'),'Online-Menü öffnet sich');
  // Verbindungstest (hier ohne STUN/TURN-Server – nur der Online-Dienst ist erreichbar)
  await A.p.click('#netTest');const dg=await wait(A.p,()=>__T.netLast(),14000);
  check(dg&&dg.srv===true&&dg.stun===false&&dg.turn===false,'Verbindungstest liefert ein Ergebnis',dg);
  await A.p.click('#mkLobby');
  const code=await wait(A.p,()=>__T.NET&&__T.NET.code);
  check(!!code&&/^[A-Z0-9]{4}$/.test(code),'Host: Lobby erstellt, Code vorhanden',code||await A.p.evaluate(()=>document.querySelector('#netErr').textContent));
  // Seit 0.34 schließt Esc im Hauptmenü das oberste Fenster. Die Lobby ist ausgenommen: Ein versehentliches Esc darf sie nicht schließen.
  {const vor=await wait(A.p,()=>document.querySelector('#lobby').classList.contains('on'),6000);await A.p.keyboard.press('Escape');await A.p.waitForTimeout(600);
   const nach=await A.p.evaluate(()=>({fenster:document.querySelector('#lobby').classList.contains('on'),code:__T.NET&&__T.NET.code,pause:document.querySelector('#pause').classList.contains('on')}));
   check(!!vor&&nach.fenster&&nach.code===code&&!nach.pause,'Host: Esc bei offenem Lobby-Fenster ändert nichts (Lobby bleibt bestehen)',{vorherOffen:!!vor,...nach})}
  await B.p.evaluate(()=>document.querySelector('#mpOnline').click());await B.p.waitForTimeout(300);
  // Falscher Code: nach ein paar Sekunden eine klare Meldung
  const wrong=code==='ZZZZ'?'YYYY':'ZZZZ';await B.p.fill('#code',wrong);await B.p.press('#code','Enter');
  const fb0=await B.p.evaluate(()=>({st:document.querySelector('#netSt').textContent,on:document.querySelector('#netSt').classList.contains('on'),dis:document.querySelector('#joinBtn').disabled}));
  check(fb0.on&&fb0.dis&&/verbind|such/i.test(fb0.st),'Gast: sofort sichtbare Rückmeldung nach dem Abschicken',fb0);
  const e1=await wait(B.p,()=>document.querySelector('#netErr').textContent,12000);
  check(/Keine Lobby/.test(e1||''),'Falscher Code: Meldung „Keine Lobby mit diesem Code“',e1&&e1.slice(0,60));
  check(await B.p.evaluate(()=>!document.querySelector('#joinBtn').disabled&&!document.querySelector('#netSt').classList.contains('on')),'… danach ist der Knopf wieder frei');
  // Party-Einladung: Anna lädt Ben aus der Freundesliste ein, Ben nimmt an
  await A.p.evaluate(()=>{document.querySelector('#lobby').classList.remove('on');document.querySelector('#toFr').click()});
  const inv=await wait(A.p,()=>{const b=document.querySelector('#frList [data-a=inv]');if(b&&!b.disabled){b.click();return 1}return 0},20000);
  check(!!inv,'Host: Freund ist online, „Einladen“ wird angeboten');
  const pop=await wait(B.p,()=>document.querySelector('#invPop').classList.contains('on')&&document.querySelector('#invPop').textContent,10000);
  check(!!pop&&pop.includes(code)&&/Anna/.test(pop),'Einladung kommt beim Freund an',pop&&pop.slice(0,60));
  const t0=Date.now();await B.p.evaluate(()=>document.querySelector('#invYes').click());
  const joined=await wait(B.p,()=>__T.NET&&__T.NET.role==='client'&&__T.NET.code,25000);
  check(joined===code,'Gast: Beitritt klappt',joined?((Date.now()-t0)/1000).toFixed(1)+' s':await B.p.evaluate(()=>document.querySelector('#netErr').textContent));
  await A.p.evaluate(()=>document.querySelector('#frDone').click());
  const seenH=await wait(A.p,()=>__T.G().players.filter(p=>p.remote).length,8000);
  check(seenH===1,'Host sieht den Gast in der Lobby-Halle',seenH);
  const lst=await wait(B.p,()=>{const n=__T.G().players.map(p=>p.name).join();return /Anna/.test(n)&&/Ben/.test(n)?n:''},10000);
  check(!!lst,'Gast sieht Host und sich selbst',lst);
  // Trainings-Zielscheiben in der Lobby-Halle: Der Gast zählt sie nicht als Spieler (bis 0.25 stand beim Gast „6 Spieler“ statt 2,
  // dazu der gekürzte deutsche Name „Wanderscheib“, der auf Englisch nicht übersetzt wurde)
  const zs=await wait(B.p,()=>{const G=__T.G(),d=G.players.filter(p=>p.dummy);return d.length&&{pill:document.querySelector('#hud').innerText.replace(/\s+/g,' '),namen:d.map(p=>p.name)}},8000);
  check(!!zs&&/\b2 Spieler\b/.test(zs.pill)&&zs.namen.includes('Wanderscheibe')&&zs.namen.every(n=>/^(Ziel|Wander)scheibe$/.test(n)),'Gast: Zielscheiben in der Lobby-Halle zählen nicht als Spieler („2 Spieler“), Namen vollständig',zs);

  console.log('\n12 · Online: Match');
  await A.p.evaluate(()=>{__T.opt.gm='dm';__T.opt.dmb=1;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
  const hp=await wait(A.p,()=>__T.G().gm==='dm'&&__T.G().state==='play'&&__T.G().players.length,20000);
  check(hp>=2,'Host: Match läuft',hp);
  const cp=await wait(B.p,()=>__T.G().gm==='dm'&&__T.G().players.length>=2&&__T.G().state==='play'&&__T.G().players.length,20000);
  check(cp===hp,'Gast: bekommt denselben Spielstand (Spielerzahl)',[hp,cp]);
  // Der Gast läuft – auf dem Host muss sich sein Roboter bewegen
  const p0=await A.p.evaluate(()=>{const p=__T.G().players.find(p=>p.remote);return[p.x,p.y]});
  await B.p.keyboard.down('KeyW');await B.p.waitForTimeout(2500);await B.p.keyboard.up('KeyW');
  const p1=await A.p.evaluate(()=>{const p=__T.G().players.find(p=>p.remote);return[p.x,p.y]});
  check(Math.hypot(p1[0]-p0[0],p1[1]-p0[1])>20,'Eingaben des Gastes kommen beim Host an',[p0.map(Math.round),p1.map(Math.round)]);
  // Wurfgranate des Gastes (seit 0.21): Der Gast drückt G, der Gastgeber wirft für ihn. Beide sehen die Granate, der Gast hat eine weniger.
  // Bot dafür anhalten und warten, bis der Gast lebt – sonst wirft er womöglich erst nach dem Wiedereinstieg
  await A.p.evaluate(()=>{__T.G().admFreeze=true});
  await wait(A.p,()=>{const rm=__T.G().players.find(p=>p.remote);return rm&&rm.alive&&rm.gn>0},15000);
  await wait(B.p,()=>{const me=__T.G().players.find(p=>p.tag==='DU');return me&&me.alive},15000);
  const gnInfo=async()=>({gast:await B.p.evaluate(()=>{const G=__T.G(),me=G.players.find(p=>p.tag==='DU');return{lebt:!!(me&&me.alive),gn:me&&me.gn,gnc:__T.NET.gnc||0,fokus:document.activeElement&&document.activeElement.tagName,st:G.state}}),
    host:await A.p.evaluate(()=>{const G=__T.G(),rm=G.players.find(p=>p.remote);let i=null;try{const q=__T.NET.pmap.get(rm.peer);i=q&&q.presence&&q.presence.i}catch(e){}return{lebt:rm.alive,gn:rm.gn,lastG:rm.lastG,i16:i&&i[16],st:G.state}})});
  // Wächter auf beiden Seiten (seit 0.23): Er merkt sich jede geworfene Granate, auch wenn sie zwischen zwei Abfragen des Tests schon explodiert ist.
  // Grund: Auf einem voll ausgelasteten Rechner stockt das Gast-Fenster gemessen bis zu 2,5 Sekunden am Stück – die Granate fliegt nur 1,7 Sekunden.
  // Der Wächter sitzt dort, wo das Spiel die Liste der Granaten neu setzt (beim Gastgeber in jedem Bild, beim Gast bei jedem Spielstand vom Gastgeber).
  const waechter=(p,host)=>p.evaluate(host=>{const G=__T.G();let a=G.grens;window.__gnW=null;
    const sieh=x=>{if(window.__gnW)return;const me=G.players.find(p=>host?p.remote:p.tag==='DU');if(me&&x.some(g=>g.th&&(!host||g.o===me)))window.__gnW={gn:me.gn,t:Date.now()}};
    Object.defineProperty(G,'grens',{configurable:true,enumerable:true,get:()=>a,set:v=>{sieh(a);a=v}})},host);
  await waechter(A.p,true);await waechter(B.p,false);
  const gnG0=await A.p.evaluate(()=>__T.G().players.find(p=>p.remote).gn);
  const gnT0=Date.now();await B.p.keyboard.press('KeyG');
  const gnH=await wait(A.p,()=>window.__gnW,30000);
  check(!!gnH&&gnH.gn===gnG0-1,'Granate des Gastes: Der Gastgeber wirft sie für ihn',gnH?{vorher:gnG0,nachher:gnH.gn,nach:((gnH.t-gnT0)/1000).toFixed(1)+' s'}:{vorher:gnG0,...await gnInfo()});
  const gnC=await wait(B.p,()=>window.__gnW,30000);
  check(!!gnC&&gnC.gn===gnG0-1,'… der Gast sieht sie fliegen und hat eine weniger',gnC?{gn:gnC.gn,nach:((gnC.t-gnT0)/1000).toFixed(1)+' s'}:{vorher:gnG0,...await gnInfo()});
  // Drückt der Gast G, während er tot ist, verfällt der Druck: Nach dem Wiedereinstieg fliegt nichts von selbst.
  // 12 Sekunden bis zum Wiedereinstieg (sonst 4): Ein stockendes Gast-Fenster war sonst beim Druck schon wieder im Spiel – dann ist der Wurf richtig.
  await wait(A.p,()=>!__T.G().grens.some(g=>g.th),8000);
  await A.p.evaluate(()=>{const rm=__T.G().players.find(p=>p.remote);rm.alive=false;rm.hp=0;rm.respT=12});
  const gnTot0=await wait(B.p,()=>{const me=__T.G().players.find(p=>p.tag==='DU');return me&&!me.alive},10000);
  await A.p.evaluate(()=>{window.__gnW=null});
  await B.p.keyboard.press('KeyG');
  const gnImTod=await B.p.evaluate(()=>{const me=__T.G().players.find(p=>p.tag==='DU');return!!me&&!me.alive});
  const gnLeb=await wait(B.p,()=>{const me=__T.G().players.find(p=>p.tag==='DU');return me&&me.alive},30000);await B.p.waitForTimeout(3000);
  const gnTot=await A.p.evaluate(()=>{const G=__T.G(),rm=G.players.find(p=>p.remote);return{flug:!!window.__gnW||G.grens.some(g=>g.th&&g.o===rm),gn:rm.gn}});
  check(!!gnTot0&&gnImTod&&!!gnLeb&&!gnTot.flug&&gnTot.gn===2,'Gast drückt G im Tod: nach dem Wiedereinstieg fliegt keine Granate von selbst',{tot:!!gnTot0,imTod:gnImTod,wieder:!!gnLeb,...gnTot});
  // Wächter wieder abbauen
  for(const p of[A.p,B.p])await p.evaluate(()=>{const G=__T.G(),a=G.grens;Object.defineProperty(G,'grens',{value:a,writable:true,configurable:true,enumerable:true});window.__gnW=null});
  await A.p.evaluate(()=>{__T.G().admFreeze=false});
  // Klettern: Steht ein Roboter beim Host auf einer Kiste, muss der Gast ihn in derselben Höhe sehen – auch seinen eigenen.
  // Großzügige Wartezeit (30 s): In der Cloud-Testumgebung läuft das zweite Spielfenster (der Gast) zeitweise nur mit 0,3–10 Bildern pro Sekunde,
  // während der Gastgeber 25–30 schafft – gemessen auch mit 0.13.1-beta, unabhängig von der Startreihenfolge. Die Zeit geht in der Bilddarstellung des
  // Browsers ohne Grafikkarte verloren, nicht im Spielcode. Auf echten Geräten nicht nachgeprüft.
  const kist=await A.p.evaluate(()=>{const G=__T.G(),ks=G.map.w.filter(w=>w[4]==='k');if(ks.length<2)return 0;const me=__T.me(),rm=G.players.find(p=>p.remote),auf=(p,w)=>Object.assign(p,{x:w[0]+w[2]/2,y:w[1]+w[3]/2,z:0,vz:0,fz:75,vx:0,vy:0,kx:0,ky:0});auf(me,ks[0]);auf(rm,ks[1]);me.hp=rm.hp=9999;return ks.length});
  if(!kist)console.log('  – nicht geprüft: Höhen-Abgleich (auf dieser Karte stehen keine zwei Kisten)');
  else{const hoch=await wait(B.p,()=>{const G=__T.G(),me=G.players.find(p=>p.tag==='DU'),host=G.players.find(p=>p.tag!=='DU'&&!p.bot&&p.name!==me.name)||G.players[0],h=p=>Math.round((p.z||0)+(p.fz||0));return h(me)===75&&h(host)===75?[h(me),h(host)]:null},30000);
    check(!!hoch,'Höhe wird abgeglichen: Der Gast sieht den Gastgeber und sich selbst oben auf der Kiste',hoch||await B.p.evaluate(()=>__T.G().players.map(p=>[p.tag,Math.round((p.z||0)+(p.fz||0))])))}

  console.log('\n12b · Admin: Konten anderer Spieler (Freund in derselben Lobby)');
  // Anna hat den Admin-Code eingegeben; Ben ist ihr Freund und sitzt in ihrer Lobby
  const realB=await B.p.evaluate(()=>[__T.PROG.coins,__T.gems(),__T.admAcc().lv]);
  const frei=await L.code(A,L.ADM);check(/freigeschaltet/.test(frei),'Anna schaltet Admin mit dem Code frei (Test-Code der Test-Kopie)',frei);
  await A.p.evaluate(()=>__T.openAdm('acc'));
  const rowSel=()=>{const r=document.querySelector('#admAccL .admrow[data-k=BBBBBB]');if(!r)return null;const I=[...r.querySelectorAll('input')];return I.length===3&&!I[0].disabled?I.map(i=>+i.value):null};
  const rowB=await wait(A.p,rowSel,12000);
  // Schlägt das fehl, verrät die Diagnose den Grund: Was steht in der Zeile, antwortet Ben auf eine frisch unterschriebene Anfrage, kennt Ben Anna als Freundin?
  const diagB=rowB?null:{zeile:await A.p.evaluate(()=>{const r=document.querySelector('#admAccL .admrow[data-k=BBBBBB]');return r&&r.textContent.replace(/\s+/g,' ').slice(0,80)}),
    direkt:await A.p.evaluate(async()=>{const sg=await __T.admSign(__T.admMsgK(__T.frCode(),'BBBBBB','get'));const d=await __T.frAsk('BBBBBB',{...__T.frMe(),t:'adm',op:'get',sg},15000);return{sg:sg.length,antwort:d&&d.t}}),
    annaBeiBen:await B.p.evaluate(()=>__T.FR.list.filter(f=>f.c==='AAAAAA').map(f=>({p:f.p||0})))};
  check(!!rowB&&rowB.join()===realB.join(),'Admin sieht Coins, Juwelen und Level des Mitspielers',[rowB,realB,diagB]);
  const nRows=await A.p.evaluate(()=>document.querySelectorAll('#admAccL .admrow[data-k=BBBBBB]').length);
  check(nRows===1,'Mitspieler, der zugleich Freund ist, steht nur einmal in der Liste',nRows);
  await A.p.evaluate(()=>{const r=document.querySelector('#admAccL .admrow[data-k=BBBBBB]'),I=r.querySelectorAll('input');I[0].value='7777';I[1].value='55';I[2].value='12';r.querySelector('button').click()});
  const newB=await wait(B.p,()=>__T.PROG.coins===7777&&[__T.PROG.coins,__T.gems(),__T.admAcc().lv,JSON.parse(localStorage.getItem('blechduell-prog')).coins],8000);
  check(!!newB&&newB.join()==='7777,55,12,7777','Admin ändert das Konto des Mitspielers – dort gespeichert',newB);
  const note=await wait(B.p,()=>/Admin/.test(document.querySelector('#toast').textContent)&&document.querySelector('#toast').textContent,3000);
  check(!!note,'Der Mitspieler bekommt einen Hinweis, dass sein Konto geändert wurde',note&&note.slice(0,70));
  const rowB2=await wait(A.p,rowSel,8000);
  check(!!rowB2&&rowB2.join()==='7777,55,12','… und der Admin sieht danach die neuen Werte',rowB2);
  // Ohne gültige Unterschrift wird nichts verändert
  const kontoB=()=>B.p.evaluate(()=>[__T.PROG.coins,__T.gems(),__T.admAcc().lv].join());
  const bad=await A.p.evaluate(async()=>{const ms=[],q=async sg=>{const t0=performance.now(),d=await __T.frAsk('BBBBBB',{...__T.frMe(),t:'adm',op:'set',sg,v:{co:1,ge:1,lv:1}},15000);ms.push(Math.round(performance.now()-t0));return d&&d.t};return{antwort:[await q('falsch'),await q('A'.repeat(86)),await q(undefined)],ms,dienst:__T.FR.ok&&!__T.FR.peer.disconnected}});
  check(bad.antwort.join()==='no,no,no'&&await kontoB()==='7777,55,12','Ohne gültige Unterschrift wird die Änderung abgelehnt',[bad,await kontoB()]);
  // Eine echte Unterschrift gilt nur für genau die unterschriebene Anfrage. Wer sie abfängt, kann damit nichts anderes anstellen:
  // nicht andere Werte setzen, nicht ein anderes Konto ändern, nicht aus „ansehen“ ein „ändern“ machen.
  const fremd=await A.p.evaluate(async()=>{const q=async(sg,v)=>{const d=await __T.frAsk('BBBBBB',{...__T.frMe(),t:'adm',op:'set',sg,v},15000);return d&&d.t},S=m=>__T.admSign(m),K=__T.admMsgK;
    const s1=await S(K('AAAAAA','BBBBBB','set',{co:7777,ge:55,lv:12})),s2=await S(K('AAAAAA','CCCCCC','set',{co:1,ge:1,lv:1})),s3=await S(K('AAAAAA','BBBBBB','get'));
    return{laenge:s1.length,andereWerte:await q(s1,{co:1,ge:1,lv:1}),anderesKonto:await q(s2,{co:1,ge:1,lv:1}),ansehenStattAendern:await q(s3,{co:1,ge:1,lv:1}),fuerBen:s1}});
  check(fremd.laenge===86&&fremd.andereWerte==='no'&&fremd.anderesKonto==='no'&&fremd.ansehenStattAendern==='no'&&await kontoB()==='7777,55,12','Eine Unterschrift gilt nur für genau ihre Anfrage (andere Werte, anderes Konto, andere Art: abgelehnt)',{...fremd,fuerBen:undefined,konto:await kontoB()});
  // Ein gewöhnlicher Spieler (Ben, ohne Admin) kann Annas Konto nicht anfassen – weder mit dem früheren Code noch mit einer abgefangenen Unterschrift von Anna
  const realA=await A.p.evaluate(()=>[__T.PROG.coins,__T.gems(),__T.admAcc().lv]);
  const bad2=await B.p.evaluate(async sgA=>{const q=async x=>{const d=await __T.frAsk('AAAAAA',{...__T.frMe(),t:'adm',op:'set',v:{co:5,ge:5,lv:5},...x},15000);return d&&d.t};return[await q({ak:'420z',sg:'420z'}),await q({sg:sgA}),await q({sg:await __T.admSign('x')})]},fremd.fuerBen);
  const stillA=await A.p.evaluate(()=>[__T.PROG.coins,__T.gems(),__T.admAcc().lv]);
  check(bad2.join()==='no,no,no'&&stillA.join()===realA.join(),'Ohne Admin-Schlüssel: früherer Code und abgefangene Unterschrift werden abgelehnt',[bad2,stillA]);
  // Seit 0.35: Antwortet der Freund zwar (Online-Punkt), aber nicht auf die Admin-Anfrage – so verhält sich eine ältere Spielversion –, sagt die Zeile das
  // samt Rat, statt nur „nicht erreichbar“. Bens Spiel überhört dafür hier die Admin-Anfrage (Kurznachricht im Verbindungswunsch und Direktverbindung). Mit 0.34 schlägt genau diese Prüfung fehl.
  await A.p.evaluate(()=>document.querySelector('#admDone').click());
  await B.p.evaluate(()=>{const P=__T.FR.peer,e=P.emit;window.__frAlt=e;P.emit=function(ev,c){if(ev==='connection'&&c){const b=c.metadata&&c.metadata.bd,m=b&&b.m;if(m&&m.t==='adm')return true;const ce=c.emit;c.emit=function(n,d){if(n==='data'&&d&&d.t==='adm')return true;return ce.apply(this,arguments)}}return e.apply(this,arguments)}});
  await A.p.evaluate(()=>__T.openAdm('acc'));
  const altZ=await wait(A.p,()=>{const r=document.querySelector('#admAccL .admrow[data-k=BBBBBB]'),t=r&&r.textContent.replace(/\s+/g,' ');return t&&/antwortet nicht aufs Admin-Menü/.test(t)&&/aktualisieren/.test(t)&&t},45000);
  check(!!altZ,'Freund mit älterer Version: Zeile sagt „antwortet nicht aufs Admin-Menü“ und rät zum Aktualisieren',altZ||await A.p.evaluate(()=>{const r=document.querySelector('#admAccL .admrow[data-k=BBBBBB]');return r&&r.textContent.replace(/\s+/g,' ').slice(0,160)}));
  await B.p.evaluate(()=>{__T.FR.peer.emit=window.__frAlt;window.__frAlt=null});
  await A.p.evaluate(()=>document.querySelector('#admDone').click());

  console.log('\n12c · Admin-Kräfte als Gast in einer fremden Lobby');
  // Ben ist Gast. Der Gastgeber (Anna) rechnet das Spiel – er darf Bens Admin-Kräfte nur mit gültiger Unterschrift für genau diese Lobby annehmen.
  const gastAdm=()=>A.p.evaluate(()=>{const p=__T.G().players.find(p=>p.remote);return p&&p.adm?Object.keys(p.adm).join():''});
  const annaLebt=()=>A.p.evaluate(()=>{const m=__T.me();m.hp=9999;return!!m.alive});
  await wait(A.p,()=>__T.G().state==='play'&&__T.me().alive,12000);
  await B.p.evaluate(()=>{__T.NET.r.presence({adm:1,ka:7})});await B.p.waitForTimeout(1500);
  check(await gastAdm()===''&&await annaLebt(),'Gast ohne Admin: behauptete Kräfte und „Alle Gegner erledigen“ werden ignoriert',[await gastAdm(),await annaLebt()]);
  await B.p.evaluate(()=>{__T.NET.r.presence({adm:1,ka:8,adk:'B'.repeat(86)})});await B.p.waitForTimeout(1500);
  check(await gastAdm()===''&&await annaLebt(),'… auch mit erfundener Unterschrift',[await gastAdm(),await annaLebt()]);
  await B.p.evaluate(()=>{__T.NET.r.presence({adm:0})});
  // Jetzt gibt Ben den Admin-Code ein und schaltet den Gott-Modus an
  const freiB=await L.code(B,L.ADM);await B.p.evaluate(()=>{__T.opt.admA={god:true};__T.applyAdm()});
  const g1=await wait(A.p,()=>{const p=__T.G().players.find(p=>p.remote);return p&&p.adm&&p.adm.god},20000);
  check(/freigeschaltet/.test(freiB)&&!!g1,'Gast mit Admin-Code: Kräfte gelten beim Gastgeber',[freiB.slice(0,22),await gastAdm()]);
  // Abgefangene Unterschrift: für eine andere Lobby oder einen anderen Spieler ausgestellt → gilt hier nicht
  const echt=await B.p.evaluate(()=>__T.NET.r.peers().find(q=>q.sameTab).presence.adk);
  await B.p.evaluate(async()=>{__T.NET.r.presence({adk:await __T.admSign(__T.admMsgL('ZZZZ',__T.myPeer()))})});
  const g2=await wait(A.p,()=>{const p=__T.G().players.find(p=>p.remote);return p&&!p.adm},20000);
  await B.p.evaluate(async()=>{__T.NET.r.presence({adk:await __T.admSign(__T.admMsgL(__T.NET.code,'jemand-anders'))})});await B.p.waitForTimeout(1200);
  check(!!g2&&await gastAdm()==='','Unterschrift für eine andere Lobby oder einen anderen Spieler gilt nicht',[!!g2,await gastAdm()]);
  await B.p.evaluate(sg=>{__T.NET.r.presence({adk:sg})},echt);
  const g3=await wait(A.p,()=>{const p=__T.G().players.find(p=>p.remote);return p&&p.adm&&p.adm.god},20000);
  check(typeof echt==='string'&&echt.length===86&&!!g3,'Mit der richtigen Unterschrift gelten die Kräfte wieder',[echt&&echt.length,await gastAdm()]);
  // „Alle Gegner erledigen“ vom Admin-Gast kommt beim Gastgeber an
  await wait(A.p,()=>__T.G().state==='play'&&__T.me().alive,12000);
  await B.p.evaluate(()=>document.querySelector('#admKill').click());
  const tot=await wait(A.p,()=>__T.G().state==='play'&&!__T.me().alive,20000);
  check(!!tot,'„Alle Gegner erledigen“ des Admin-Gastes wirkt beim Gastgeber');
  // Admin aus: Die Kräfte enden auch beim Gastgeber
  await L.code(B,'AUS');const g4=await wait(A.p,()=>{const p=__T.G().players.find(p=>p.remote);return p&&!p.adm},20000);
  check(!!g4&&!await B.p.evaluate(()=>__T.admOn()),'Admin aus: Kräfte enden beim Gastgeber',await gastAdm());
  await L.code(A,'AUS');

  console.log('\n13 · Reserve: Antwort über den Vermittlungsdienst geht verloren');
  // Bens Antwort über den Dienst wird unterdrückt – Annas Frage muss dann über die Direktverbindung beantwortet werden
  await B.p.evaluate(()=>{const pr=__T.FR.peer,o=pr.connect.bind(pr);pr.connect=(id,op)=>op&&op.metadata&&op.metadata.bd&&op.metadata.bd.a?{on(){},close(){}}:o(id,op)});
  const t2=Date.now();const pg=await A.p.evaluate(async()=>{const f=__T.FR.list.find(x=>x.c==='BBBBBB');__T.FR.stat.BBBBBB='';await __T.frPing(f);return __T.FR.stat.BBBBBB});
  check(pg==='on','Status kommt über die Direktverbindung an',pg+' nach '+(Date.now()-t2)+' ms');

  console.log('\n14 · Unterschiedliche Spielversionen');
  // Drei abgewandelte Fassungen: andere Versionsnummer · „alt“ als Gast (schickt keine Version, prüft nichts) · „alt“ als Gastgeber (schickt keine Version)
  const V=require('../package.json').version,andere=s=>s.replace(/const VERSION='[^']+';/,"const VERSION='0.0.1-anders';");
  const altGast=s=>s.replace("{r:'c',v:VERSION,","{r:'c',").replace("if(!netVerBad())openLobby()","openLobby()").replace("if(netVerBad())return;","");
  const altHost=s=>s.replace("{r:'h',v:VERSION,","{r:'h',");
  const mk2=(nick,pid,patch)=>L.open({peer,patch,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell'})}});
  const lobby=async t=>{await t.p.evaluate(()=>document.querySelector('#mpOnline').click());await t.p.waitForTimeout(300);await t.p.click('#mkLobby');return wait(t.p,()=>__T.NET&&__T.NET.code)};
  const tritt=async(t,c)=>{await t.p.evaluate(()=>document.querySelector('#mpOnline').click());await t.p.waitForTimeout(300);await t.p.fill('#code',c);await t.p.press('#code','Enter')};
  const meldung=(t,re,ms=20000)=>wait(t.p,r=>{const x=document.querySelector('#toast').textContent;return new RegExp(r).test(x)&&x},ms,re);
  await A.close();await B.close();
  const H=await mk('Hanna','hhhhhh3333'),C=await mk2('Carl','cccccc4444',andere);await L.toMenu(H);await L.toMenu(C);
  const c2=await lobby(H);check(!!c2,'Lobby steht',c2);await tritt(C,c2);
  const m1=await meldung(C,'Andere Spielversion beim Gastgeber');
  check(!!m1&&m1.includes(V)&&m1.includes('0.0.1-anders'),'Gast mit anderer Version: klare Meldung mit beiden Versionsnummern',m1);
  check(await C.p.evaluate(()=>!__T.NET&&document.querySelector('#menu').classList.contains('on')),'… und er ist zurück im Menü statt in einer kaputten Lobby');
  // Ab 0.14.1-beta: Wer die ältere Version hat, bekommt zusätzlich den Knopf „Jetzt aktualisieren“ – der mit der neueren nicht
  const up1=await C.p.evaluate(()=>{const e=document.querySelector('#invPop');return{an:e.classList.contains('on'),knopf:!!e.querySelector('#updYes'),text:e.textContent}});
  check(up1.an&&up1.knopf&&up1.text.includes(V)&&up1.text.includes('0.0.1-anders'),'Gast mit älterer Version: Knopf „Jetzt aktualisieren“ mit beiden Versionsnummern',up1.text);
  check(await H.p.evaluate(()=>!document.querySelector('#invPop #updYes')),'Gastgeber mit der neueren Version: kein Update-Knopf');
  const D=await mk2('Dora','dddddd5555',altGast);await L.toMenu(D);await tritt(D,c2);
  const m2=await meldung(H,'Dora kann nicht mitspielen');
  check(!!m2&&/andere Spielversion/.test(m2)&&/älter als/.test(m2),'Gastgeber: Meldung, wenn ein Gast mit älterer Fassung beitritt',m2);
  await H.p.waitForTimeout(1500);
  check(await H.p.evaluate(()=>__T.G().players.filter(p=>p.remote).length)===0,'… und dieser Gast spielt nicht mit');
  const errs2=[...H.errs,...C.errs,...D.errs];await H.close();await C.close();await D.close();
  const G2=await mk2('Gerd','gggggg6666',altHost),E=await mk('Emil','eeeeee7777');await L.toMenu(G2);await L.toMenu(E);const c3=await lobby(G2);await tritt(E,c3);
  const m3=await meldung(E,'Andere Spielversion beim Gastgeber');
  check(!!m3&&/älter als 0\.12\.1/.test(m3)&&await E.p.evaluate(()=>!__T.NET),'Gastgeber mit älterer Fassung: Gast bekommt eine klare Meldung und verlässt die Lobby',m3);
  errs2.push(...G2.errs,...E.errs);await G2.close();await E.close();A.errs.push(...errs2);

  console.log('\n14b · Update-Hinweis: Das Spiel merkt selbst, dass es eine neuere Version gibt');
  { // Die Versionsliste der Website wird im Test durch eine eingebaute Antwort ersetzt (kein Netz nötig)
   const liste=v=>"'data:application/json,'+encodeURIComponent(JSON.stringify({spiele:[{id:'blechduell',version:'"+v+"'}]}))";
   const mitListe=v=>s=>s.replace("?'../../spiele.json':''","?'':"+liste(v)).replace('window.__T={','window.__T={VERUP,verCmp,VER:VERSION,');
   const pop=t=>t.p.evaluate(()=>{const e=document.querySelector('#invPop');return{an:e.classList.contains('on'),knopf:!!e.querySelector('#updYes'),text:e.textContent}});
   const U=await mk2('Uwe','uuuuuu8888',mitListe('99.0.0'));await L.toMenu(U);await U.p.waitForTimeout(1500);
   const vc=await U.p.evaluate(()=>[__T.verCmp('0.14.0-beta','0.14.1-beta'),__T.verCmp('0.9.9','0.10.0'),__T.verCmp('1.0.0','0.99.99'),__T.verCmp('0.14.1-beta','0.14.1-beta'),__T.verCmp(undefined,'0.1.0'),__T.verCmp('0.1.0','quatsch')]);
   check(vc.join()==='-1,-1,1,0,-1,1','Versionsvergleich rechnet richtig (auch 0.9.9 < 0.10.0 und „keine Version“ = älter)',vc);
   let u=await pop(U);check(u.an&&u.knopf&&u.text.includes('99.0.0')&&u.text.includes(V),'Neuere Version auf der Website: Hinweis mit Knopf erscheint im Menü von selbst',u.text);
   // Ohne „Später“ gibt es keine Lobby mit der alten Version
   await U.p.evaluate(()=>{document.querySelector('#invPop').classList.remove('on');document.querySelector('#mpOnline').click()});await U.p.waitForTimeout(300);await U.p.click('#mkLobby');await U.p.waitForTimeout(1500);
   u=await pop(U);check(u.an&&u.knopf&&await U.p.evaluate(()=>!__T.NET),'„Lobby erstellen“ mit alter Version: erst kommt der Update-Hinweis, es entsteht keine Lobby',u.text);
   // „Später“: Hinweis weg, Lobby lässt sich erstellen
   await U.p.click('#updNo');await U.p.click('#mkLobby');const cu=await wait(U.p,()=>__T.NET&&__T.NET.code);
   check(!!cu&&!(await pop(U)).an,'„Später“: Der Hinweis verschwindet und die Lobby wird erstellt',cu);
   await U.p.evaluate(()=>document.querySelector('#lLeave')&&document.querySelector('#lLeave').click());
   // „Jetzt aktualisieren“: Die neue Spieldatei liegt bereit (hier: dieselbe Datei mit Versionsnummer 99.0.0) – das Spiel lädt sie und startet neu
   const W=await mk2('Wim','wwwwww9999',mitListe('99.0.0'));await L.toMenu(W);await W.p.waitForTimeout(1500);
   const vor=await W.p.evaluate(()=>__T.VER);require('fs').writeFileSync(W.file,require('fs').readFileSync(W.file,'utf8').replace(/const VERSION='[^']+';/,"const VERSION='99.0.0';"));
   await W.p.click('#updYes');const nach=await wait(W.p,()=>window.__T&&__T.VER==='99.0.0'&&__T.VER,20000);
   check(vor===V&&nach==='99.0.0','„Jetzt aktualisieren“ lädt die neue Fassung und startet das Spiel damit neu',{vorher:vor,nachher:nach});
   await W.p.waitForTimeout(3500);check(!(await pop(W)).knopf,'Nach dem Update erscheint kein Hinweis mehr');
   // Gleiche Version auf der Website: kein Hinweis. Update nicht ladbar: klare Meldung statt Endlosschleife.
   const X=await mk2('Xaver','xxxxxx1010',mitListe(V));await L.toMenu(X);await X.p.waitForTimeout(1500);check(!(await pop(X)).an,'Website hat dieselbe Version: kein Hinweis');
   await X.p.evaluate(()=>{__T.VERUP.tries=1;__T.VERUP.neu='99.0.0';__T.VERUP.nein='';document.querySelector('#mpOnline').click()});await X.p.waitForTimeout(300);await X.p.click('#mkLobby');await X.p.waitForTimeout(300);await X.p.click('#updYes');
   const fm=await wait(X.p,()=>{const t=document.querySelector('#invPop').textContent;return /konnte nicht geladen werden/.test(t)&&t},15000);
   check(!!fm&&await X.p.evaluate(()=>__T.VER)===V,'Update nicht ladbar (Datei unverändert): klare Meldung, das Spiel läuft weiter',fm);
   A.errs.push(...U.errs,...W.errs,...X.errs);await U.close();await W.close();await X.close()}

  console.log('\n15 · Klassik online: alle mit dem Blaster');
  // Beide haben im Arsenal die AK-47 mit Aufsätzen ausgerüstet. In Klassik zählt das nicht – beim Gastgeber nicht und beim Gast nicht.
  {const mk3=(nick,pid)=>L.open({peer,ohneFangen:true,vp:{width:900,height:420},ls:{'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x',pid,wo:{ak47:1}}),'blechduell-opt':JSON.stringify({mode:'solo',nick,gfx:'schnell',wpn:'ak47',wat:{ak47:[1,1,1,1]}})}});
   const K=await mk3('Kim','kkkkkk8888'),M=await mk3('Mia','mmmmmm9999');await L.toMenu(K);await L.toMenu(M);
   const c4=await lobby(K);await tritt(M,c4);
   check(!!await wait(K.p,()=>__T.G().players.some(p=>p.remote),30000),'Gast ist in der Lobby');
   await K.p.evaluate(()=>{__T.opt.gm='rounds';__T.opt.bots=1;document.querySelector('#lobby').classList.add('on');document.querySelector('#lstart').click()});
   const waffen=()=>{const G=__T.G();return G.gm==='rounds'&&G.players.length>=3&&(G.state==='play'||G.state==='count')&&G.players.map(p=>p.name+':'+p.st.wi+':'+p.wp.slice(0,5).join(''))};
   const wk=await wait(K.p,waffen,30000),wm=await wait(M.p,waffen,30000);
   check(!!wk&&wk.every(x=>/:0:00000$/.test(x)),'Gastgeber: alle (er selbst, der Gast und der Bot) mit dem Blaster ohne Aufsätze',wk);
   check(!!wm&&wm.every(x=>/:0:00000$/.test(x)),'Gast: sieht bei allen den Blaster, auch bei sich selbst',wm);
   A.errs.push(...K.errs,...M.errs);await K.close();await M.close()}
  console.log('\n'+[...A.errs,...B.errs].slice(0,8).join('\n'));
  check(A.errs.length+B.errs.length===0,'keine Fehlermeldungen im Verlauf',[...A.errs,...B.errs].slice(0,3));
  check(kaputt===0,'Das Spiel schickt dem Vermittlungsdienst nur Nachrichten im üblichen Aufbau (der echte Dienst trennt sonst die Verbindung)',kaputt);
  try{srv.close&&srv.close()}catch(e){}
  setTimeout(()=>done(),300)
})().catch(e=>{console.error(e);process.exit(1)});
