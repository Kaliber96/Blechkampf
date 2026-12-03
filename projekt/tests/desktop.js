// Test der Desktop-Version (Electron) unter Linux:  xvfb-run -a node tests/desktop.js
// Prüft Programmfenster, Brücke zum Spiel, Vollbild und Beenden. Die Windows-exe selbst kann hier nicht gestartet werden.
const {_electron}=require('playwright');const path=require('path');const {check,done}=require('./lib.js');
(async()=>{const app=await _electron.launch({args:[path.join(__dirname,'..'),'--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'],executablePath:require('electron')});
  const w=await app.firstWindow();const errs=[];w.on('pageerror',e=>errs.push(e.message));await w.waitForTimeout(4000);
  check(await w.title()==='Blechduell','Fenster öffnet mit dem Spiel',await w.title());
  check(await w.evaluate(()=>!!window.bdDesktop&&typeof require==='undefined'),'Brücke vorhanden, kein Node-Zugriff aus dem Spiel');
  check(await w.evaluate(()=>getComputedStyle(document.querySelector('#quitB')).display!=='none'),'„Spiel beenden“ ist in der Desktop-Version sichtbar');
  check(await w.evaluate(()=>document.fonts.check('20px Bungee')&&document.fonts.check('16px Rubik')),'Eingebettete Schriften geladen (offline)');
  const fs0=await app.evaluate(({BrowserWindow})=>BrowserWindow.getAllWindows()[0].isFullScreen());
  await w.evaluate(()=>document.querySelector('#fsB').click());await w.waitForTimeout(1500);
  const fs1=await app.evaluate(({BrowserWindow})=>BrowserWindow.getAllWindows()[0].isFullScreen());check(fs0!==fs1,'Vollbild-Knopf schaltet um',{vorher:fs0,nachher:fs1});
  await w.evaluate(()=>document.querySelector('#fsB').click());await w.waitForTimeout(1000);
  check(errs.length===0,'Keine JavaScript-Fehler',errs);
  // Spielstand-Probe: Wert schreiben und SOFORT beenden – nach dem Neustart muss er noch da sein
  const stamp='probe-'+Date.now();await w.evaluate(v=>localStorage.setItem('bd-test-persist',v),stamp);
  const closed=new Promise(r=>app.on('close',()=>r(true)));await w.evaluate(()=>document.querySelector('#quitB').click()).catch(()=>{});
  check(await Promise.race([closed,new Promise(r=>setTimeout(()=>r(false),8000))]),'„Spiel beenden“ schließt das Programm');
  const app2=await _electron.launch({args:[path.join(__dirname,'..'),'--no-sandbox','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader'],executablePath:require('electron')});
  const w2=await app2.firstWindow();await w2.waitForTimeout(3000);const got=await w2.evaluate(()=>{const v=localStorage.getItem('bd-test-persist');localStorage.removeItem('bd-test-persist');return v});
  check(got===stamp,'Gespeicherte Daten überstehen sofortiges Beenden und Neustart',{geschrieben:stamp,gelesen:got});
  await w2.waitForTimeout(500);await app2.close().catch(()=>{});done()})().catch(e=>{console.error(e);process.exit(1)});
