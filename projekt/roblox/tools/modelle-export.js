// Holt die fertig zusammengesetzten Hüte aus dem Browser-Spiel (Blechduell.html wird dabei nur gelesen, nicht verändert).
// Das Spiel baut jeden Hut selbst (mkHat) – so stimmen Lage, Neigung und Farben. Ergebnis: eine JSON-Datei für tools/modelle.py.
//   cd projekt && node roblox/tools/modelle-export.js <ziel.json>
const L = require('../../tests/lib.js');
const fs = require('fs');
const ziel = process.argv[2];
if (!ziel) { console.error('Aufruf: node roblox/tools/modelle-export.js <ziel.json>'); process.exit(1); }
const MARKE = '#ff00fe'; // Farbe des Spielers: Teile in dieser Farbe färbt Roblox später in der Akzentfarbe des Roboters
const PT = s => s.replace('window.__T={', 'window.__T={MX:{THREE,mk:(id,col)=>mkHat(id,col),mkR:(c,sk,ht)=>mkRobot(c,sk,ht,0,[0,0,0,0,0,0,0]),n:()=>HATS.length},');
(async () => {
  const t = await L.open({ patch: PT });
  await L.toMenu(t);
  const p = t.p;
  await p.waitForTimeout(400);
  const aus = await p.evaluate(({ MARKE }) => {
    const R = __T.MX, T = R.THREE, out = { huete: {}, roboter: {} };
    const sammeln = g => {
      g.updateMatrixWorld(true);
      const teile = {};
      g.traverse(o => {
        if (!o.isMesh || !o.geometry || !o.geometry.attributes.position || o.visible === false) return;
        const m = Array.isArray(o.material) ? o.material[0] : o.material;
        const farbe = '#' + (m.color ? m.color.getHexString() : 'ffffff');
        const leucht = m.emissive && m.emissiveIntensity > 0.25 ? '#' + m.emissive.getHexString() : null;
        const durch = m.transparent ? +(m.opacity).toFixed(2) : 1;
        const bild = !!m.map;
        const key = [farbe, leucht, durch, bild ? 1 : 0].join('|');
        const e = teile[key] || (teile[key] = { farbe, leucht, durch, bild, pos: [], nor: [], idx: [], roh: [] });
        const P = o.geometry.attributes.position, NO = o.geometry.attributes.normal, I = o.geometry.index, v = new T.Vector3(), basis = e.pos.length / 3;
        const nm = new T.Matrix3().getNormalMatrix(o.matrixWorld);
        for (let i = 0; i < P.count; i++) {
          v.fromBufferAttribute(P, i).applyMatrix4(o.matrixWorld); e.pos.push(+v.x.toFixed(5), +v.y.toFixed(5), +v.z.toFixed(5));
          if (NO) { v.fromBufferAttribute(NO, i).applyMatrix3(nm).normalize(); e.nor.push(+v.x.toFixed(3), +v.y.toFixed(3), +v.z.toFixed(3)); } else e.nor.push(0, 1, 0);
        }
        // für die Ersatz-Hüte aus Grundformen: Punkte im eigenen Maß des Teils (höchstens 400) und seine Lage
        const schritt = Math.max(1, Math.floor(P.count / 400)), lok = [];
        for (let i = 0; i < P.count; i += schritt) lok.push(+P.getX(i).toFixed(5), +P.getY(i).toFixed(5), +P.getZ(i).toFixed(5));
        e.roh.push({ m: o.matrixWorld.elements.map(x => +x.toFixed(6)), p: lok });
        // gespiegelte Teile (negative Skalierung) drehen die Dreiecke um
        const dreh = o.matrixWorld.determinant() < 0;
        const n = I ? I.count : P.count;
        for (let i = 0; i < n; i += 3) {
          const a = basis + (I ? I.getX(i) : i), b = basis + (I ? I.getX(i + 1) : i + 1), c = basis + (I ? I.getX(i + 2) : i + 2);
          if (dreh) e.idx.push(a, c, b); else e.idx.push(a, b, c);
        }
      });
      return Object.values(teile);
    };
    for (let id = 1; id < R.n(); id++) {
      const g = R.mk(id, MARKE);
      out.huete[id] = sammeln(g);
    }
    // Maße des Roboters: Wo sitzt der Hut, wie groß ist der Körper?
    const o3 = r => { if (r && r.isObject3D) return r; for (const k in r) if (r[k] && r[k].isObject3D && !r[k].parent) return r[k]; for (const k in r) if (r[k] && r[k].isObject3D) { let x = r[k]; while (x.parent) x = x.parent; return x; } return null; };
    const r0 = o3(R.mkR('#3a8dff', 0, 0)), r7 = o3(R.mkR('#3a8dff', 0, 7));
    const kasten = g => { g.updateMatrixWorld(true); const b = new T.Box3().setFromObject(g); return [b.min.toArray(), b.max.toArray()]; };
    out.roboter.kasten = kasten(r0);
    out.roboter.mitHut = kasten(r7);
    const hut = R.mk(7, MARKE); out.roboter.hut7 = kasten(hut);
    // Körperkugel: größte Kugel im Roboter (Halbmesser und Höhe der Mitte) – daran hängt der Maßstab in Roblox
    let kugel = null;
    r0.traverse(o => { if (o.isMesh && o.geometry && o.geometry.type === 'SphereGeometry') { const w = new T.Vector3(); o.getWorldPosition(w); const r = o.geometry.parameters.radius * o.scale.x; if (!kugel || r > kugel.r) kugel = { r: +r.toFixed(4), y: +w.y.toFixed(4) }; } });
    out.roboter.kugel = kugel;
    // die Hut-Gruppe im Roboter suchen: das Kind, das r0 nicht hat
    r7.updateMatrixWorld(true);
    const namen = []; r7.traverse(o => { if (o.isGroup && o !== r7 && o.children.length && o.parent) namen.push([o.parent === r7 ? 0 : 1, o.position.toArray().map(x => +x.toFixed(4)), o.scale.x, o.children.length]); });
    out.roboter.gruppen = namen.slice(0, 40);
    return out;
  }, { MARKE });
  aus.marke = MARKE;
  fs.writeFileSync(ziel, JSON.stringify(aus));
  let n = 0, d = 0;
  for (const k in aus.huete) { n++; for (const e of aus.huete[k]) d += e.idx.length / 3; }
  console.log(n + ' Hüte, ' + d + ' Dreiecke → ' + ziel);
  console.log('Roboter', JSON.stringify(aus.roboter.kasten), 'mit Hut 7', JSON.stringify(aus.roboter.mitHut), 'Hut 7 allein', JSON.stringify(aus.roboter.hut7));
  console.log('Kugel', JSON.stringify(aus.roboter.kugel));
  console.log('Gruppen', JSON.stringify(aus.roboter.gruppen).slice(0, 900));
  await t.b.close();
})().catch(e => { console.error(e); process.exit(1); });
