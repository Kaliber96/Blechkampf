// Steam-Fassung (seit 0.53): node tests/steam.js
// Teil 1 prüft das Spiel mit eingeschaltetem Steam-Schalter (STEAM=1, so wie tools/prepare-steam.js ihn setzt): kein Admin – weder mit dem Code noch über
// einen gespeicherten Schlüssel, keine Konten-Änderung durch andere, keine Admin-Kräfte von Gästen. Zum Vergleich läuft dieselbe Prüfung mit STEAM=0 (Web).
// Teil 2 baut die Steam-Fassung (Ordner steam-app/) und prüft sie im Programmfenster (Electron, braucht xvfb).
// Nicht prüfbar ohne Steam: Steam-Erfolge, Steam-Fenster im Spiel, Steam Cloud und die Windows-exe.
const L=require('./lib'),{check,done}=L;const fs=require('fs'),path=require('path');
const HOOK='K:{admMay:c=>admMay(c),admProof:(p,s)=>admProof(p,s),fr:()=>FR,steam:()=>STEAM,ach:()=>ACH.map(a=>a.id)},';
const pat=st=>s=>s.replace('const STEAM=0;','const STEAM='+st+';').replace('window.__T={','window.__T={'+HOOK);
const open=async(st,ls,extra)=>{const t=await L.open({https:true,patch:s=>{s=pat(st)(s);return extra?extra(s):s},ls:Object.assign({'blechduell-prog':JSON.stringify({tut:2,xp:500,day:'x'})},ls||{})});await L.toMenu(t);return t};
const lage=t=>t.p.evaluate(()=>({an:__T.admOn(),opt:!!__T.opt.admin,key:!!__T.opt.admK,knopf:getComputedStyle(document.querySelector('#admOpen')).display!=='none',steam:__T.K.steam()}));
(async()=>{
  const src=fs.readFileSync(L.FILE,'utf8');
  console.log('1 · Schalter im Spiel');
  check((src.match(/const STEAM=0;/g)||[]).length===1&&!/const STEAM=1;/.test(src),'Die Spiel-Datei (Web) hat genau einen Steam-Schalter, und er ist aus');

  console.log('\n2 · Admin-Code');
  for(const st of[0,1]){const t=await open(st);const f=await L.code(t,L.ADM);const s=await lage(t);
    if(st)check(/Falscher Code/.test(f)&&!s.an&&!s.opt&&!s.key&&!s.knopf,'Steam: Der Admin-Code ist ein falscher Code, kein Admin-Menü',{meldung:f,...s});
    else check(s.an&&s.knopf,'Vergleich Web: Derselbe Test-Code schaltet Admin frei',s);
    check(t.errs.length===0,(st?'Steam':'Web')+': keine Fehler',t.errs);await t.close()}

  console.log('\n2b · Belohnungs-Codes und Daily-Code');
  // Die echten Wörter stehen nirgends im Projekt: Die Test-Kopie ersetzt die drei Prüfzahlen durch Prüfzahlen von Test-Wörtern
  const TW=['PRUEFCOINSA','PRUEFJUWEL','PRUEFCOINSB'];
  const codesPatch=s=>{for(const [i,h] of[3547817426,538378497,3715329505].entries()){const a='admHash(v)==='+h;if(s.split(a).length!==2)throw new Error('Prüfzahl fehlt: '+h);s=s.replace(a,"admHash(v)===admHash('"+TW[i]+"')")}return s};
  const dc={};
  for(const st of[0,1]){const t=await open(st,null,codesPatch);const N=st?'Steam':'Web';
    const geld=()=>t.p.evaluate(()=>({c:__T.PROG.coins,g:__T.PROG.gems|0}));
    const vor=await geld();const mm=[];for(const w of TW)mm.push(await L.code(t,w));const nach=await geld();
    if(st)check(nach.c===vor.c&&nach.g===vor.g&&mm.every(m=>!/^\+/.test(m)),'Steam: Belohnungs-Codes bringen nichts',{vor,nach,meldungen:mm});
    else check(nach.c-vor.c===51000&&nach.g-vor.g===500,'Vergleich Web: dieselben (Test-)Codes bringen Coins und Juwelen',{vor,nach});
    await t.p.evaluate(()=>{__T.PROG.xp=__T.dc.Xp(25);__T.PROG.dly='';__T.dc.Show()});
    dc[st]=await t.p.evaluate(()=>{const d=new Date(),c=[];for(let i=0;i<14;i++){const x=new Date(d);x.setDate(d.getDate()+i);c.push(__T.dc.Of(x))}return{heute:c[0],tage:c,betrag:c.map(x=>+x.replace(/\D/g,'')),anzeige:document.querySelector('#dCode').textContent}});
    if(st){const v=await geld();const m=await L.code(t,dc[0].heute);const v2=await geld();
      check(/nicht der Daily-Code von heute/.test(m)&&v2.c===v.c,'Steam: Der Daily-Code der Web-Fassung gilt nicht',{m,web:dc[0].heute});
      const m2=await L.code(t,dc[1].heute);const v3=await geld();
      check(v3.c-v2.c===1500&&/1\.500 Coins/.test(m2),'Steam: Der eigene Daily-Code bringt 1.500 Coins',{code:dc[1].heute,m:m2,plus:v3.c-v2.c});
      const m3=await L.code(t,dc[1].heute);check(/schon eingelöst/.test(m3)&&(await geld()).c===v3.c,'Steam: einmal pro Tag',m3)}
    check(t.errs.length===0,N+': keine Fehler',t.errs);await t.close()}
  check(dc[1].tage.every((c,i)=>c!==dc[0].tage[i])&&dc[1].betrag.every(b=>b===1500)&&dc[1].anzeige.includes(dc[1].heute),'Steam hat an jedem Tag (14 geprüft) ein anderes Wort als das Web, immer 1.500 Coins, und zeigt seinen Code im Hauptmenü',{steam:dc[1].tage.slice(0,4),web:dc[0].tage.slice(0,4)});

  console.log('\n3 · Gespeicherter Admin-Schlüssel (z. B. ein Spielstand aus der Web-Fassung)');
  const k=await L.admK();
  for(const st of[0,1]){const t=await open(st,{'blechduell-opt':JSON.stringify({mode:'solo',nick:'Test',admin:true,admK:k,admA:{god:true}})});await t.p.waitForTimeout(1500);const s=await lage(t);
    const gesp=await t.p.evaluate(()=>{const o=JSON.parse(localStorage.getItem('blechduell-opt')||'{}');return{admin:!!o.admin,admK:!!o.admK}});
    if(st)check(!s.an&&!s.opt&&!s.key&&!s.knopf&&!gesp.admin&&!gesp.admK,'Steam: Admin bleibt aus, der Schlüssel wird gelöscht (auch im Speicher)',{...s,gespeichert:gesp});
    else check(s.an&&s.knopf&&gesp.admK,'Vergleich Web: Mit gespeichertem Schlüssel ist Admin an',{...s,gespeichert:gesp});
    if(st){await t.p.evaluate(()=>{__T.opt.admA={god:true};try{document.querySelector('#admB').click()}catch(e){}});await t.p.waitForTimeout(400);
      check(!await t.p.evaluate(()=>document.querySelector('#adm').classList.contains('on')),'Steam: Das Admin-Fenster geht nicht auf')}
    await t.close()}

  console.log('\n4 · Andere Spieler');
  for(const st of[0,1]){const t=await open(st);const r=await t.p.evaluate(()=>{const F=__T.K.fr();F.list.push({c:'ABC123',n:'Kumpel'});const may=__T.K.admMay('ABC123');F.list.pop();return may});
    if(st){check(r===false,'Steam: Konten-Anfragen eines Admins (auch eines Freundes) werden abgelehnt',r);
      const pr=await t.p.evaluate(()=>__T.K.admProof('peer-x','x'.repeat(86)));check(pr&&pr.ok===false&&pr.pend===false,'Steam als Gastgeber: Admin-Kräfte von Gästen gelten nicht',pr)}
    else check(r===true,'Vergleich Web: Ein Freund darf als Admin anfragen (Unterschrift wird danach geprüft)',r);
    await t.close()}


  console.log('\n4b · Erfolgsliste für Steamworks (steam/erfolge.csv)');
  {const t=await open(1);const ids=await t.p.evaluate(()=>__T.K.ach());await t.close();
   const api=id=>'BD_'+String(id).toUpperCase().replace(/[^A-Z0-9_]/g,'_');
   const csv=fs.readFileSync(path.join(__dirname,'..','steam','erfolge.csv'),'utf8').replace(/^\uFEFF/,'').trim().split(/\r?\n/).slice(1).map(z=>z.split(';')[0].replace(/"/g,''));
   check(csv.length===ids.length&&ids.every((id,i)=>csv[i]===api(id))&&new Set(csv).size===csv.length,'Die Liste enthält jeden Erfolg des Spiels genau einmal, in derselben Reihenfolge ('+ids.length+')',{spiel:ids.length,liste:csv.length,fehlt:ids.map(api).filter(n=>!csv.includes(n))});
   const mainSrc=fs.readFileSync(path.join(__dirname,'..','steam','main.js'),'utf8');
   check(mainSrc.includes("'BD_'+String(id).toUpperCase().replace(/[^A-Z0-9_]/g,'_')"),'Programm und Liste bilden die Steam-Namen nach derselben Regel');
   const bild=path.join(__dirname,'..','steam','erfolge-bilder');
   check(csv.every(n=>fs.existsSync(path.join(bild,n+'.png'))&&fs.existsSync(path.join(bild,n+'_grau.png'))),'Zu jedem Erfolg gibt es ein Bild (geschafft und offen)')}

  // ---------- Teil 2: Programmfenster der Steam-Fassung ----------
  console.log('\n5 · Steam-Ordner bauen');
  const R=path.join(__dirname,'..'),A=path.join(R,'steam-app'),os=require('os'),cp=require('child_process');
  cp.execSync('node tools/prepare-steam.js',{cwd:R,stdio:'pipe'});
  const html=fs.readFileSync(path.join(A,'Blechduell.html'),'utf8');
  check((html.match(/const STEAM=1;/g)||[]).length===1&&!/const STEAM=0;/.test(html)&&/const STEAM=0;/.test(fs.readFileSync(L.FILE,'utf8')),'Im Steam-Ordner ist der Schalter an, in der Spiel-Datei (Web) bleibt er aus');
  check(html.length===src.length,'Sonst ist das Spiel im Steam-Ordner unverändert (gleiche Länge)',{steam:html.length,web:src.length});
  check(['main.js','preload.js','steam.json','icon.png','package.json','node_modules/steamworks.js/index.js'].every(f=>fs.existsSync(path.join(A,f))),'Programmfenster, Brücke, Einstellungen, Icon und steamworks.js liegen bereit');
  check(JSON.parse(fs.readFileSync(path.join(A,'package.json'),'utf8')).version===require('../package.json').version,'Version der Steam-Fassung = Version des Spiels');

  console.log('\n6 · Programmfenster, Spielstand-Datei, Erfolge (Steam-Attrappe)');
  const {_electron}=require('playwright');const home=fs.mkdtempSync(path.join(os.tmpdir(),'bdsteam-')),mock=path.join(home,'erfolge.txt');
  const env={...process.env,XDG_CONFIG_HOME:home,BD_STEAM_MOCK:mock,BD_STEAM_MOCK_FAIL:'BD_W1'};delete env.SteamAppId;
  const start=async()=>{const app=await _electron.launch({args:[A,'--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'],executablePath:require('electron'),env});
    const w=await app.firstWindow();const errs=[];w.on('pageerror',e=>errs.push(e.message));await w.waitForTimeout(4500);return{app,w,errs}};
  const ende=async a=>{const zu=new Promise(r=>a.app.on('close',()=>r(true)));await a.w.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});
    return Promise.race([zu,new Promise(r=>setTimeout(()=>r(false),10000))])};
  const sf=()=>{const d=path.join(home,'Blechduell-Steam','spielstand.json');try{return JSON.parse(fs.readFileSync(d,'utf8'))}catch(e){return null}};
  const sfPfad=path.join(home,'Blechduell-Steam','spielstand.json');const schreib=(t,prog)=>{fs.mkdirSync(path.dirname(sfPfad),{recursive:true});fs.writeFileSync(sfPfad,JSON.stringify({v:1,t,ls:{'blechduell-prog':JSON.stringify(prog),'blechduell-opt':JSON.stringify({mode:'solo',nick:'Steam'})}}))};
  const coins=w=>w.evaluate(()=>{const p=JSON.parse(localStorage.getItem('blechduell-prog')||'{}');return{coins:p.coins,geladen:!!localStorage.getItem('blechduell-prog-bak')}});
  // Wie beim ersten Start auf einem PC, auf den Steam Cloud schon einen Spielstand gelegt hat (mit zwei geschafften Erfolgen)
  schreib(Date.now(),{tut:2,xp:700,coins:4321,day:'x',ach:{k1:Date.now(),w1:Date.now()}});
  let a=await start();
  check(await a.w.title()==='Blechduell'&&await a.w.evaluate(()=>!!window.bdDesktop&&window.bdDesktop.steam===true&&typeof require==='undefined'),'Fenster öffnet mit dem Spiel, Brücke meldet Steam, kein Node-Zugriff aus dem Spiel');
  check(await a.w.evaluate(()=>getComputedStyle(document.querySelector('#quitB')).display!=='none'&&getComputedStyle(document.querySelector('#admOpen')).display==='none'),'„Spiel beenden“ sichtbar, kein Admin-Knopf');
  let c=await coins(a.w);check(c.coins===4321&&c.geladen,'Spielstand aus der Datei (Steam Cloud) wird beim ersten Start geladen',c);
  check(await ende(a),'„Spiel beenden“ schließt das Programm');
  let d=sf();const pd=d&&d.ls&&JSON.parse(d.ls['blechduell-prog']||'{}');
  check(!!(d&&d.t&&pd&&pd.coins===4321&&pd.ach&&pd.ach.k1),'Beim Beenden schreibt das Programm den Spielstand zurück in die Datei',d?{t:d.t,schluessel:Object.keys(d.ls),coins:pd&&pd.coins}:null);
  const roh=fs.existsSync(mock)?fs.readFileSync(mock,'utf8').trim().split('\n'):[],er=roh.filter(n=>n[0]!=='-');
  // Die Attrappe lehnt BD_W1 beim ersten Mal ab (wie Steam, wenn es noch nicht bereit ist): Er darf nicht als erledigt gelten, sondern muss beim nächsten Speichern kommen
  check(roh.indexOf('-BD_W1')>=0&&roh.indexOf('-BD_W1')<roh.indexOf('BD_W1'),'Ein von Steam abgelehnter Erfolg wird beim nächsten Speichern noch einmal geschickt',roh);
  check(er.includes('BD_K1')&&er.includes('BD_W1'),'Geschaffte Erfolge gehen an Steam (Namen BD_K1, BD_W1) – auch wenn Steam einen erst beim zweiten Versuch annimmt',er);
  check(!fs.existsSync(path.join(home,'Blechduell')),'Eigener Ordner (Blechduell-Steam): Der Ordner der PC-Version bleibt unberührt',fs.readdirSync(home));
  check(a.errs.length===0,'Keine JavaScript-Fehler',a.errs);
  // Steam Cloud bringt einen neueren Stand von einem anderen PC: Die Datei gewinnt
  pd.coins=98765;schreib(Date.now()+60000,pd);
  a=await start();c=await coins(a.w);check(c.coins===98765,'Neuerer Spielstand aus der Datei (z. B. von einem anderen PC) wird beim Start übernommen',c);await ende(a);
  // Ältere Datei (der Stand im Programm ist neuer): nichts überschreiben
  pd.coins=1;schreib(1,pd);
  a=await start();c=await coins(a.w);check(c.coins===98765,'Eine ältere Datei überschreibt den neueren Stand nicht',c);
  check(fs.readFileSync(mock,'utf8').trim().split('\n').filter(n=>n==='BD_K1').length===1&&fs.readFileSync(mock,'utf8').trim().split('\n').filter(n=>n==='BD_W1').length===1,'Jeder Erfolg geht nur einmal an Steam (auch nach Neustarts)');await ende(a);
  fs.rmSync(home,{recursive:true,force:true});
  done()})().catch(e=>{console.error(e);process.exit(1)});
