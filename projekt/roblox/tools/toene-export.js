// Holt die Geräusche des Browser-Spiels als Tondateien heraus (Blechduell.html wird dabei nur gelesen, nicht verändert).
// Das Spiel erzeugt jeden Ton selbst (SND) – hier in einen Tonspeicher statt in den Lautsprecher. Ergebnis: roblox/toene/Blechduell-Toene.zip
//   cd projekt && node roblox/tools/toene-export.js        (braucht ffmpeg und zip)
const L = require('../../tests/lib.js');
const fs = require('fs'), path = require('path'), os = require('os'), cp = require('child_process');
// Name der Datei in Roblox → Ton im Spiel (s), Angaben dazu (o). Reihenfolge = Wichtigkeit (Roblox begrenzt kostenlose Ton-Uploads).
const LISTE = [
  ['schuss_blaster', 'shot', { own: 1, size: 6, w: 'blaster' }], ['schuss_pistol', 'shot', { own: 1, w: 'pistol' }], ['schuss_smg', 'shot', { own: 1, w: 'smg' }],
  ['schuss_shotgun', 'shot', { own: 1, w: 'shotgun' }], ['schuss_rifle', 'shot', { own: 1, w: 'rifle' }], ['schuss_m4', 'shot', { own: 1, w: 'm4' }],
  ['schuss_deagle', 'shot', { own: 1, w: 'deagle' }], ['schuss_sniper', 'shot', { own: 1, w: 'sniper' }], ['schuss_lmg', 'shot', { own: 1, w: 'lmg' }],
  ['schuss_rpg', 'rklaunch', {}], ['treffer', 'hit', {}], ['kopftreffer', 'hm', {}], ['abschuss', 'kill', {}], ['zerstoert', 'die', {}], ['schaden', 'hurt', {}],
  ['knall', 'boom', { size: 100 }], ['laden', 'reload', {}], ['geladen', 'rldone', {}], ['leer', 'empty', {}], ['knopf', 'ui', {}],
  ['sieg', 'win', {}], ['niederlage', 'lose', {}], ['zaehler', 'count', {}], ['los', 'go', {}], ['coin', 'coin', {}], ['level', 'lvl', {}],
  ['kiste', 'bxopen', {}], ['einschlag', 'impact', {}], ['sprung', 'jump', {}], ['landung', 'land', {}], ['schild', 'shield', {}],
  ['rk_einschlag', 'boom', { size: 190 }], ['rk_alarm', 'rkalarm', {}], ['rk_bau', 'rkbuild', {}], ['zombie_tot', 'zdie', {}],
];
const PT = s => s.replace('window.__T={', 'window.__T={TX:{AU,SND,SVOL,SREV,voice,impulse,now:v=>{NOW=v}},');
(async () => {
  const t = await L.open({ patch: PT });
  await L.toMenu(t);
  const p = t.p;
  await p.waitForTimeout(300);
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'toene-'));
  const info = [];
  for (const [name, s, o] of LISTE) {
    const r = await p.evaluate(async ({ s, o }) => {
      const R = __T.TX, AU = R.AU, sr = 44100, len = 4;
      if (!R.SND[s]) return { fehler: 'Ton fehlt im Spiel: ' + s };
      // fester Zufall: gleiche Dateien bei jedem Lauf
      let z = 12345; const alt = Math.random; Math.random = () => { z = (z * 1664525 + 1013904223) >>> 0; return z / 4294967296; };
      const off = new OfflineAudioContext(2, sr * len, sr), merk = Object.assign({}, AU);
      try {
        const comp = off.createDynamicsCompressor(); comp.threshold.value = -16; comp.knee.value = 12; comp.ratio.value = 4; comp.attack.value = .004; comp.release.value = .2; comp.connect(off.destination);
        AU.ctx = off; AU.master = off.createGain(); AU.master.gain.value = .95; AU.master.connect(comp);
        AU.sfx = off.createGain(); AU.sfx.gain.value = .9; AU.sfx.connect(AU.master);
        AU.rev = off.createConvolver(); AU.rev.buffer = R.impulse(off, 1.9); const rg = off.createGain(); rg.gain.value = .55; AU.rev.connect(rg); rg.connect(AU.master);
        const n = sr * 2, nb = off.createBuffer(1, n, sr), d = nb.getChannelData(0); for (let i = 0; i < n; i++)d[i] = Math.random() * 2 - 1; AU.noise = nb;
        AU.canPan = false; R.now(.01);
        R.SND[s](R.voice(null, null, (R.SVOL[s] || .6) * (o.own ? 1.15 : 1), R.SREV[s] || .08), o);
      } catch (e) { Object.keys(AU).forEach(k => delete AU[k]); Object.assign(AU, merk); Math.random = alt; return { fehler: String(e) }; }
      const buf = await off.startRendering();
      Object.keys(AU).forEach(k => delete AU[k]); Object.assign(AU, merk); Math.random = alt;
      const a = buf.getChannelData(0), b = buf.getChannelData(1);
      let ende = 0, spitze = 0;
      for (let i = 0; i < a.length; i++) { const m = Math.max(Math.abs(a[i]), Math.abs(b[i])); if (m > spitze) spitze = m; if (m > .0015) ende = i; }
      ende = Math.min(a.length, ende + Math.floor(sr * .03));
      const pcm = new Int16Array(ende * 2), fade = Math.floor(sr * .02);
      for (let i = 0; i < ende; i++) { const f = i > ende - fade ? (ende - i) / fade : 1; pcm[i * 2] = Math.max(-1, Math.min(1, a[i] * f)) * 32767; pcm[i * 2 + 1] = Math.max(-1, Math.min(1, b[i] * f)) * 32767; }
      let bin = ''; const u = new Uint8Array(pcm.buffer); for (let i = 0; i < u.length; i += 8192)bin += String.fromCharCode.apply(null, u.subarray(i, i + 8192));
      return { b64: btoa(bin), sek: ende / sr, spitze };
    }, { s, o });
    if (r.fehler || !r.sek || r.spitze < .01) { console.error('✗ ' + name + ': ' + (r.fehler || 'stumm (Spitze ' + r.spitze + ')')); process.exitCode = 1; continue; }
    const roh = path.join(tmp, name + '.raw'), ogg = path.join(tmp, name + '.ogg');
    fs.writeFileSync(roh, Buffer.from(r.b64, 'base64'));
    cp.execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-f', 's16le', '-ar', '44100', '-ac', '2', '-i', roh, '-c:a', 'libvorbis', '-q:a', '5', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', ogg]);
    fs.unlinkSync(roh);
    info.push({ name, sek: +r.sek.toFixed(2), spitze: +r.spitze.toFixed(2), kb: +(fs.statSync(ogg).size / 1024).toFixed(1) });
  }
  await t.b.close();
  const ziel = path.join(__dirname, '..', 'toene', 'Blechduell-Toene.zip');
  if (fs.existsSync(ziel)) fs.unlinkSync(ziel);
  for (const f of fs.readdirSync(tmp)) fs.utimesSync(path.join(tmp, f), new Date('2026-12-14T00:00:00Z'), new Date('2026-12-14T00:00:00Z'));
  cp.execFileSync('zip', ['-q', '-X', '-j', ziel].concat(info.map(i => path.join(tmp, i.name + '.ogg'))));
  fs.rmSync(tmp, { recursive: true });
  for (const i of info) console.log(`${i.name.padEnd(16)} ${String(i.sek).padStart(5)} s  Spitze ${i.spitze}  ${i.kb} KB`);
  console.log(`${info.length} von ${LISTE.length} Tönen → roblox/toene/Blechduell-Toene.zip (${(fs.statSync(ziel).size / 1024).toFixed(0)} KB)`);
})().catch(e => { console.error(e); process.exit(1); });
