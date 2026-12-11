// Handy drehen (seit 0.44, Foto von Kaliber96: Arsenal „Aufsätze für LMG“ quer gehalten – die Waffe stand oben hinter dem Kasten).
// Ursache: Manche Android-Browser melden die neue Fenstergröße nach dem Drehen nicht (oder zu früh), das Spiel rechnete weiter mit der Hochkant-Größe.
// Dieser Test stellt das nach: Die Meldung „Größe geändert“ geht genau einmal verloren. Geprüft wird, dass das Spiel die Drehung trotzdem bemerkt:
// 1. Arsenal (LMG mit Aufsatz), hochkant → quer: Bildfläche quer, Knopf zum Einklappen rechts neben dem Kasten und im Bild (Waffe steht daneben).
// 2. Dasselbe zurück, quer → hochkant: Bildfläche hochkant, Knopf im Bild.
// 3. Shop (Garage), hochkant → quer: ebenso.
// 4. Ohne Drehen meldet das Spiel keine Größenänderungen von selbst (kein Neuaufbau in jedem Bild).
// 5. Normale Drehung (Meldung kommt an) funktioniert weiter. Keine Fehlermeldungen.
// Mit 0.43 schlagen 4 der 10 Prüfungen fehl (1 und 3: Bildfläche bleibt hochkant, Knopf oben aus dem Bild), mit 0.44 keine.
// Grenze: Ein echtes Android-Handy prüft dieser Test nicht – er stellt nur die verlorene Meldung nach.
// Aufruf: node tests/drehen.js
const L=require('./lib.js');const{check}=L;
const HOCH={width:350,height:654},QUER={width:654,height:350};
// Nur in der Test-Kopie: die nächste Meldung „Größe geändert“ für das Spiel verschlucken, sobald window.__keinResize gesetzt ist; Meldungen mitzählen
const PT=s=>s.replace("addEventListener('resize',resize);","addEventListener('resize',()=>{window.__rsz=(window.__rsz|0)+1;if(window.__keinResize){window.__keinResize=0;return}resize()});");
const save={'blechduell-prog':JSON.stringify({tut:2,xp:900000,coins:500000,gems:45}),'blechduell-opt':JSON.stringify({nick:'Test'})};
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
// Lage messen: Fenster, Bildfläche, Knopf zum Einklappen, rechter Rand des Kastens
const LAGE=sel=>{const pn=document.querySelector(sel+' .gpanel').getBoundingClientRect(),b=document.querySelector('#gTog').getBoundingClientRect(),c=document.querySelector('canvas');
  return{w:innerWidth,h:innerHeight,cw:c.width,ch:c.height,pr:Math.round(pn.right),kx:Math.round(b.left),ky:Math.round(b.top),kb:Math.round(b.bottom),kr:Math.round(b.right)}};
const imBild=l=>l.kx>=0&&l.ky>=0&&l.kr<=l.w&&l.kb<=l.h;
// Drehen mit verlorener Meldung, dann warten, bis das Spiel die neue Lage übernommen hat (höchstens 6 s)
const dreh=async(p,vp,sel,verlieren=true)=>{if(verlieren)await p.evaluate(()=>{window.__keinResize=1});await p.setViewportSize(vp);
  const quer=vp.width>vp.height;const l=await wait(p,([sel,quer])=>{const c=document.querySelector('canvas');return quer?c.width>c.height:c.height>c.width},6000,[sel,quer]);
  await p.waitForTimeout(600);return{l:await p.evaluate(LAGE,sel),ok:!!l}};
(async()=>{
  const t=await L.open({vp:HOCH,ctx:{hasTouch:true,isMobile:true,deviceScaleFactor:1},patch:PT,ls:save});const p=t.p;await L.toMenu(t);
  // Arsenal: LMG kaufen, ausrüsten, einen Aufsatz kaufen und anlegen, Reiter „Aufsätze“
  await p.evaluate(()=>openArsenal());await p.waitForTimeout(800);
  await p.evaluate(()=>{const w=[...document.querySelectorAll('#aList [data-w]')].find(b=>/LMG/.test(b.textContent));w.click();arsenalAct('buyw');arsenalAct('eqw')});await p.waitForTimeout(500);
  await p.evaluate(()=>document.querySelector('#arsenal [data-v="a"]').click());await p.waitForTimeout(500);
  const auf=await p.evaluate(()=>{const z=[...document.querySelectorAll('#aList .aopt[data-k]')].find(x=>x.dataset.k!=='sight'&&+x.dataset.i>0);if(!z)return null;z.click();arsenalAct('buya');arsenalAct('eqa');
    return /LMG/.test(document.querySelector('#aList .hint').textContent)});
  check(auf,'Arsenal zeigt „Aufsätze für LMG“',auf);
  // 1. hochkant → quer
  let r=await dreh(p,QUER,'#arsenal');
  check(r.ok&&r.l.cw>r.l.ch,'Arsenal hochkant → quer (Meldung verloren): Bildfläche wird quer',JSON.stringify(r.l));
  check(r.l.kx>=r.l.pr&&imBild(r.l),'Arsenal quer: Knopf rechts neben dem Kasten und im Bild (Waffe steht daneben)',JSON.stringify(r.l));
  // 2. quer → hochkant
  r=await dreh(p,HOCH,'#arsenal');
  check(r.ok&&r.l.ch>r.l.cw,'Arsenal quer → hochkant (Meldung verloren): Bildfläche wird hochkant',JSON.stringify(r.l));
  check(imBild(r.l),'Arsenal hochkant: Knopf im Bild',JSON.stringify(r.l));
  await p.evaluate(()=>document.querySelector('#aDone').click());await p.waitForTimeout(500);
  // 3. Shop
  await p.evaluate(()=>openGarage('shop'));await p.waitForTimeout(1200);
  r=await dreh(p,QUER,'#garage');
  check(r.ok&&r.l.cw>r.l.ch,'Shop hochkant → quer (Meldung verloren): Bildfläche wird quer',JSON.stringify(r.l));
  check(r.l.kx>=r.l.pr&&imBild(r.l),'Shop quer: Knopf rechts neben dem Kasten und im Bild',JSON.stringify(r.l));
  // 4. Ruhe: ohne Drehen keine selbst ausgelösten Meldungen
  const n0=await p.evaluate(()=>window.__rsz|0);await p.waitForTimeout(3000);const n1=await p.evaluate(()=>window.__rsz|0);
  check(n1===n0,'Ohne Drehen löst das Spiel keine Größenmeldung aus',`${n0} → ${n1}`);
  // 5. normale Drehung
  r=await dreh(p,HOCH,'#garage',false);
  check(r.ok&&r.l.ch>r.l.cw&&imBild(r.l),'Normale Drehung (Meldung kommt an) funktioniert',JSON.stringify(r.l));
  check(!t.errs.length,'Keine Fehlermeldungen',t.errs.slice(0,3).join(' | '));
  await t.close();L.done()})().catch(e=>{console.error(e);process.exit(1)});
