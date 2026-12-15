// Liest die Englisch-Tabelle des Browser-Spiels (I18N_EN, nur gelesen) und schreibt sie als JSON – Eingabe für tools/sprache.py.
//   cd projekt && node roblox/tools/sprache-export.js <ziel.json> && python3 roblox/tools/sprache.py <ziel.json>
const L = require('../../tests/lib.js'), fs = require('fs');
(async () => {
  const t = await L.open({ patch: s => s.replace('window.__T={', 'window.__T={EN:I18N_EN,') });
  await L.toMenu(t);
  const en = await t.p.evaluate(() => __T.EN);
  await t.b.close();
  fs.writeFileSync(process.argv[2], JSON.stringify(en));
  console.log(Object.keys(en).length + ' Einträge → ' + process.argv[2]);
})().catch(e => { console.error(e); process.exit(1); });
