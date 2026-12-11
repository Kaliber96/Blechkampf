// Shop (seit 0.44, Meldung von Kaliber96: „wird zum Teil verschoben angezeigt, manche Icons werden gar nicht angezeigt, man sieht die Juwelen nicht auf dem Untergrund“).
// 1. Aufbau in sieben Fenstergrößen (PC bis kleinstes Handy, quer und hoch), Deutsch und Englisch: keine Kachel ragt aus ihrem Kasten, kein Text aus seiner Kachel,
//    kein Preisschild bricht um, Überschriften und ihre Schilder brechen nicht mitten durch und überdecken sich nicht, kein Name wird mitten im Wort umgebrochen,
//    kein Name schrumpft unter 10,5 px.
// 2. Juwelen-Preise stehen auf einem dunklen Schild (bis 0.43 grünes Juwel auf grünem Schild), Münz-Preise bleiben grün.
// 3. Scheitert ein Vorschaubild einmal (kurzer Grafik-Aussetzer), versucht das Spiel es später noch einmal – bis 0.43 blieb dann für immer der kleine Platzhalter.
// 4. Scheitert es immer, bleibt ein großer, gut sichtbarer Platzhalter, und es gibt keine Fehlermeldung.
// Mit 0.43 schlagen 9 der 22 Prüfungen fehl (abgeschnittene Namen, umgebrochene Preisschilder und Überschriften – Deutsch und Englisch –, Juwelen-Schild, zweiter Versuch,
// großer Platzhalter), mit 0.44 keine.
// Grenze: Echte Handys, andere Schriften und echte Grafik-Aussetzer prüft dieser Test nicht (er stellt sie nach); wie es aussieht, zeigen nur Fotos.
// Aufruf: node tests/shop.js
const L=require('./lib.js');const{check}=L;
const save={'blechduell-prog':JSON.stringify({tut:2,xp:30000,coins:5000,gems:45}),'blechduell-opt':JSON.stringify({nick:'Test'})};
const VPS={pc:{width:1280,height:720},tablet:{width:1024,height:768},quer:{width:844,height:390},mittel:{width:740,height:360},klein:{width:568,height:320},hoch:{width:390,height:844},se:{width:375,height:667}};
const TABS=['skin','hat','wsk','trl','kfx','dnc'];
const wait=async(p,fn,ms=15000,arg)=>{const t0=Date.now();for(;;){const v=await p.evaluate(fn,arg).catch(()=>null);if(v)return v;if(Date.now()-t0>ms)return null;await p.waitForTimeout(150)}};
const tab=async(p,v)=>{await p.evaluate(v=>document.querySelector(`#gTabs button[data-v="${v}"]`).click(),v);await wait(p,v=>{const b=document.querySelector(`#gTabs button[data-v="${v}"]`);return b&&b.classList.contains('on')&&document.querySelector('#gopts .opt')},5000,v);await p.waitForTimeout(250)};
// Misst den sichtbaren Shop: Liste der Fundstellen je Art
const MESS=()=>{const out={raus:[],schnitt:[],pille:[],kopf:[],wort:[],winzig:[]};const R=e=>e.getBoundingClientRect();
  const nm=e=>{const b=e.closest('button');return(b||e).innerText.replace(/\s+/g,' ').trim().slice(0,30)};
  for(const box of document.querySelectorAll('#gDaily .daily,#gDaily .gemshop,#gDaily .offers,#gopts')){const r=R(box);if(!r.width)continue;
    for(const c of box.querySelectorAll('.dopt,.gso,.ofr,.opt')){const q=R(c);if(q.right>r.right+1||q.left<r.left-1)out.raus.push(nm(c))}}
  const karten=document.querySelectorAll('#gDaily .dopt,#gDaily .gso,#gDaily .ofr,#gopts .opt');
  for(const c of karten){const q=R(c);const w=document.createTreeWalker(c,NodeFilter.SHOW_TEXT);let n;
    while(n=w.nextNode()){if(!n.textContent.trim())continue;const rg=document.createRange();rg.selectNodeContents(n);const t=rg.getBoundingClientRect();
      if(t.width&&(t.left<q.left-1||t.right>q.right+1)){out.schnitt.push(n.textContent.trim().slice(0,24));break}
      const re=/[^\s\-–]+/g;let m;while(m=re.exec(n.textContent)){const wr=document.createRange();wr.setStart(n,m.index);wr.setEnd(n,m.index+m[0].length);
        const rs=[...wr.getClientRects()].filter(r=>r.width>0);if(rs.length>1&&Math.abs(rs[0].top-rs[rs.length-1].top)>3){out.wort.push(m[0]);break}}}}
  for(const p of document.querySelectorAll('#gDaily .prc,#gDaily .gsp,#gDaily .ofp,#gopts .prc')){const lh=parseFloat(getComputedStyle(p).fontSize)*1.5;if(R(p).height>lh+10)out.pille.push(nm(p))}
  for(const h of document.querySelectorAll('#gDaily .dh')){const b=h.querySelector('b'),s=h.querySelector('span');if(!b)continue;const fb=parseFloat(getComputedStyle(b).fontSize);
    if(R(b).height>fb*1.7)out.kopf.push('Umbruch: '+b.innerText.slice(0,14));if(s&&R(s).height>parseFloat(getComputedStyle(s).fontSize)*2.2)out.kopf.push('Schild: '+s.innerText.slice(0,14));
    if(s&&R(s).left<R(b).right-1&&R(s).top<R(b).bottom-1&&R(s).bottom>R(b).top+1)out.kopf.push('überdeckt: '+b.innerText.slice(0,14))}
  for(const e of document.querySelectorAll('#gDaily .dopt .dn,#gopts .opt'))if(parseFloat(getComputedStyle(e.querySelector('.gnm')||e).fontSize)<10.5)out.winzig.push(e.textContent.trim().slice(0,14));
  return out};
(async()=>{
  // 1. Aufbau
  for(const lang of ['de','en']){const bad={},n={k:0};
    for(const [vn,vp] of Object.entries(VPS)){const t=await L.open({vp,ls:save});await L.toMenu(t);const p=t.p;
      if(lang==='en')await p.evaluate(()=>setLang('en'));await p.evaluate(()=>openGarage('shop'));await wait(p,()=>document.querySelector('#gDaily .daily .dopt'));
      for(const v of (lang==='de'?TABS:['skin','hat','wsk'])){await tab(p,v);const m=await p.evaluate(MESS);n.k++;for(const k in m)for(const x of m[k])(bad[k]=bad[k]||new Set()).add(vn+': '+x)}
      if(t.errs.length)(bad.fehler=bad.fehler||new Set()).add(vn+': '+t.errs[0]);await t.close()}
    const L2=k=>bad[k]?[...bad[k]].slice(0,6):undefined,sp=lang==='de'?'Deutsch':'Englisch';
    check(n.k>0&&!bad.raus,sp+': In sieben Fenstergrößen ragt keine Kachel aus ihrem Kasten',L2('raus')||n.k+' Messungen');
    check(n.k>0&&!bad.schnitt,sp+': Kein Text ragt aus seiner Kachel (bis 0.43 am kleinsten Handy z. B. „Plasmakern“, „Hochspannung“, im Hochformat „Weihnachtsmütze“)',L2('schnitt'));
    check(n.k>0&&!bad.wort,sp+': Kein Name wird mitten im Wort umgebrochen',L2('wort'));
    check(n.k>0&&!bad.winzig,sp+': Kein Name ist kleiner als 10,5 px',L2('winzig'));
    check(n.k>0&&!bad.pille,sp+': Kein Preisschild bricht um (bis 0.43 „Nur Titan-Kiste“ über drei Zeilen)',L2('pille'));
    check(n.k>0&&!bad.kopf,sp+': Überschriften und ihre Schilder brechen nicht mitten durch und überdecken sich nicht',L2('kopf'));
    check(!bad.fehler,sp+': keine Fehlermeldungen',L2('fehler'))}
  // 2. Juwelen-Preise
  {const t=await L.open({vp:{width:844,height:390},ls:save});await L.toMenu(t);const p=t.p;await p.evaluate(()=>openGarage('shop'));await wait(p,()=>document.querySelector('#gDaily .gemshop .gsp'));
    const r=await p.evaluate(()=>{const pills=[...document.querySelectorAll('#gDaily .gsp,#gDaily .ofp')];const g=[],c=[];
      // Grün = grüner Anteil deutlich über Rot und Blau (Farben aus dem Verlauf des Schilds)
      const gruen=e=>{const bg=getComputedStyle(e).backgroundImage+' '+getComputedStyle(e).backgroundColor;return(bg.match(/rgba?\([^)]*\)/g)||[]).some(s=>{const[r,gg,b]=s.match(/[\d.]+/g).map(Number);return gg>r+40&&gg>b+20})};
      for(const e of pills){if(/Gekauft|Bought/.test(e.textContent))continue;if(e.querySelector('svg.gem'))g.push({t:e.textContent.trim(),gruen:gruen(e)});else if(e.querySelector('svg.coin'))c.push({t:e.textContent.trim(),gruen:gruen(e)})}return{g,c}});
    check(r.g.length>=3&&r.g.every(x=>!x.gruen),'Jedes Juwelen-Preisschild ist dunkel, nicht grün (bis 0.43 grünes Juwel auf grünem Schild)',r.g);
    check(r.c.length>=1&&r.c.every(x=>x.gruen),'Münz-Preisschilder bleiben grün',r.c.length+' Schilder');
    check(t.errs.length===0,'keine Fehlermeldungen (Juwelen-Preise)',t.errs.slice(0,2));await t.close()}
  // 3. Vorschaubild scheitert beim ersten Versuch
  {const PT=s=>s.replace('function thObj(t,i){','function thObj(t,i){const fk=t+i;window.__fx=window.__fx||{};if(i%3===1&&!window.__fx[fk]){window.__fx[fk]=1;throw new Error("Testfehler")}');
    const t=await L.open({vp:{width:844,height:390},ls:save,patch:PT,txs:2});await L.toMenu(t);const p=t.p;await p.evaluate(()=>openGarage('shop'));const res=[];
    for(const v of ['skin','hat','wsk']){await tab(p,v);
      const z=await wait(p,()=>{const o=document.querySelectorAll('#gopts [data-th]:not(.th),#gDaily [data-th]:not(.th)').length;return o===0&&Object.keys(window.__fx||{}).length?{fehl:Object.keys(window.__fx).length,bilder:document.querySelectorAll('#gopts .sw.th').length}:null},60000);
      res.push(z?v+': '+z.bilder+' Bilder, '+z.fehl+' erste Versuche gescheitert':v+': '+await p.evaluate(()=>document.querySelectorAll('#gopts [data-th]:not(.th),#gDaily [data-th]:not(.th)').length)+' Icons fehlen weiter')}
    check(res.every(x=>/Bilder/.test(x)),'Scheitert ein Vorschaubild einmal, erscheint es später doch (Skins, Hüte, Waffenskins; bis 0.43 fehlte es für immer)',res);
    check(t.errs.filter(e=>!/Testfehler/.test(e)).length===0,'keine Fehlermeldungen (zweiter Versuch)',t.errs.slice(0,2));await t.close()}
  // 4. Vorschaubild scheitert immer
  {const PT=s=>s.replace('function thObj(t,i){','function thObj(t,i){if(i%3===1)throw new Error("Testfehler");');
    const t=await L.open({vp:{width:844,height:390},ls:save,patch:PT});await L.toMenu(t);const p=t.p;await p.evaluate(()=>openGarage('shop'));await tab(p,'hat');
    // Zwei weitere Versuche (nach 1,5 und 3 s), dann bleibt der Platzhalter
    await p.waitForTimeout(9000);
    const r=await p.evaluate(()=>[...document.querySelectorAll('#gopts .opt .sw[data-th]:not(.th)')].map(e=>{const q=e.getBoundingClientRect(),c=e.closest('.opt').getBoundingClientRect();return{w:Math.round(q.width),h:Math.round(q.height),tile:Math.round(c.height)}}));
    // Platz, den Platzhalter (mit Rand) und echtes Bild in der Kachel einnehmen
    const hh=await p.evaluate(()=>{const H=e=>{const cs=getComputedStyle(e);return Math.round(e.getBoundingClientRect().height+parseFloat(cs.marginTop)+parseFloat(cs.marginBottom))};
      return{platz:[...document.querySelectorAll('#gopts .opt .sw[data-th]:not(.th)')].map(H),bild:[...document.querySelectorAll('#gopts .opt .sw.th')].map(H)}});
    check(r.length>0&&r.every(x=>x.w>=48&&x.h>=48),'Bleibt ein Vorschaubild aus, ist der Platzhalter groß und gut zu sehen (bis 0.43 kaum 30 px)',r.slice(0,4));
    check(hh.platz.length&&hh.bild.length&&hh.platz.every(h=>Math.abs(h-hh.bild[0])<=3),'Der Platzhalter nimmt so viel Platz ein wie ein echtes Bild (Kacheln bleiben gleich hoch)',hh);
    check(t.errs.filter(e=>!/Testfehler/.test(e)).length===0,'keine Fehlermeldungen (Platzhalter)',t.errs.slice(0,2));await t.close()}
  L.done();
})().catch(e=>{console.error(e);process.exit(1)});
