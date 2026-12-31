-- ===== Zombies: Kaufen auf der Karte – am echten Server (siehe tests/zmkauf.sh) =====
pruefe("Match läuft: Zombies, drei Spieler, Karte Sperrwerk steht", ZZ.phase == "spiel" and ZZ.modus == "zm" and kampf(A) and kampf(B) and kampf(C) and Karten.ordner:FindFirstChild("ZmMoebel") ~= nil, ZZ.phase .. "/" .. tostring(ZZ.modus))
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(0.6)
local S = Zk.zustand
local function reich(n: number?) for _, sp in { A, B, C } do kampf(sp).punkte = n or 100000 end end
local function kaufen(sp: any, id: string) tun(sp, "zmOrt", id) end
local function pid(p: any): string return "platz:" .. p.nr end
local function warte() M.lauf(0.5) ruhe() end
local function vor(p: any): any -- eine freie Stelle, von der aus man kaufen kann
	if p.art == "bahn" then return p.pos end
	if p.art == "falle" then return p.kauf + V3.new(-2.5, 0, -2.5) end
	if p.art == "geschuetz" then return p.pos + W.vorn(p.blick) * 3.4 end
	return p.kauf + W.vorn(p.blick) * 0.5
end

-- ---------- 1) Daten ----------
do
	local s = 0
	for _, c in W.CHANCEN do s += c[2] end
	local z = { }
	for i = 0, 9999 do local w = W.ziehen(i / 10000) z[w] = (z[w] or 0) + 1 end
	local passt = true
	for _, c in W.CHANCEN do if math.abs((z[W.nummer(c[1])] or 0) / 100 - c[2]) > 0.02 then passt = false end end
	pruefe("Zufallskiste: Chancen zusammen 100, gezogen wird genau so oft, wie dasteht", s == 100 and passt)
	pruefe("Mindestens 8 Perks, 6 Granaten, 3 Fallen, 5 Extras; jede Waffe aus Regeln.ZM_PREIS hängt an einer Wand", #W.PERKS >= 8 and #W.GRANATEN == 6 and #W.FALLEN >= 3 and #W.EXTRAS == 5 and (function()
		for id in R.ZM_PREIS do if not platz("waffe", id) then return false end end
		return true
	end)())
	local alle, doppelt = true, {}
	for art, l in W.REIHE do for _, w in l do if not platz(art, w) then alle = false table.insert(doppelt, art .. "/" .. w) end end end
	pruefe("Jede Ware hat mindestens einen Platz auf der Karte", alle, table.concat(doppelt, " "))
	-- Möbel nie größer als der Platz, den die Wegsuche frei hält (unten, wo man läuft); Köpfe dürfen oben höchstens 0,6 überstehen; nichts steckt in der Wand
	local fehler = {}
	for _, p in S.plaetze do
		local ms = ZK.MASS[p.art]
		local basis = M.CFrame.new(p.pos) * M.CFrame.Angles(0, math.rad(p.blick), 0)
		local m = Mo.platz(p, true)
		if p.art == "kiste" then Mo.kiste(Mo.zeug(m, basis, true)) end
		for _, t in m:GetDescendants() do
			if not t:IsA("BasePart") then continue end
			local h = t.Size / 2
			for i = 0, 7 do
				local q = basis:PointToObjectSpace((t.CFrame * M.CFrame.new(if i % 2 == 0 then h.X else -h.X, if i // 2 % 2 == 0 then h.Y else -h.Y, if i // 4 == 0 then h.Z else -h.Z)).Position)
				local luft = if t.CanCollide then 0.2 else 0.75
				local vornMax, hinten = if p.wand then ms.t else ms.t / 2, if p.wand then 0 else ms.t / 2
				if math.abs(q.X) > ms.b / 2 + luft or q.Y > ms.h + 0.1 or -q.Z > vornMax + luft or q.Z > hinten + (if p.wand then 0.53 else luft) then fehler[p.art .. "/" .. p.ware] = string.format("%s %.1f %.1f %.1f", t.ClassName, q.X, q.Y, q.Z) end
			end
		end
	end
	local l = {}
	for k, v in fehler do table.insert(l, k .. ": " .. v) end
	pruefe("Kein Automat und keine Station ist größer als ihr Platz (ZmKarte.MASS)", #l == 0, table.concat(l, " | "))
end

-- ---------- 2) Tür: Nähe, Etage, Wand, Preis, Doppelklick, zwei Käufer ----------
local t1 = ZK.TUER.kantine -- halle → kantine, quer
do
	local k = kampf(A)
	k.punkte, k.ausgegeben = 5000, 0
	steh(A, t1.pos + V3.new(-30, 0, 0)) kaufen(A, "tuer:kantine") warte()
	pruefe("Tür aus 30 Studs: nichts gekauft, nichts abgebucht", not S.offen.kantine and k.punkte == 5000)
	-- weit weg, aber mit freier Sicht: allein der Abstand entscheidet
	local fern = nil
	for d = 12, 34 do
		for q = -5, 5 do
			local o = t1.pos + V3.new(-d, 0, q)
			local auge = o + V3.new(0, 3.8, 0)
			if not fern and not workspace:Raycast(auge, W.tuerSehen(t1, o) - auge, Karten.strahlKarte()) then fern = o end
		end
	end
	if fern then steh(A, fern) kaufen(A, "tuer:kantine") warte() end
	pruefe("Tür aus der Ferne mit freier Sicht: nichts", fern ~= nil and not S.offen.kantine and k.punkte == 5000, fern and t1.pos.X - fern.X)
	steh(A, t1.pos + V3.new(-4, 7, 0)) kaufen(A, "tuer:kantine") warte()
	pruefe("Sieben Studs darüber in derselben Halle: nichts", not S.offen.kantine and k.punkte == 5000)
	steh(A, t1.pos + V3.new(-4, 18, 0)) kaufen(A, "tuer:kantine") warte()
	pruefe("Tür vom Stockwerk darüber: nichts", not S.offen.kantine and k.punkte == 5000)
	k.punkte = 740
	steh(A, t1.pos + V3.new(-4, 0, 0)) kaufen(A, "tuer:kantine") warte()
	pruefe("Zu wenig Punkte: abgelehnt mit Hinweis", not S.offen.kantine and k.punkte == 740 and string.find(letzte(A), "Zu wenig Punkte") ~= nil, letzte(A))
	reich(5000)
	steh(B, t1.pos + V3.new(-4, 0, 3))
	local a0 = kampf(B).ausgegeben or 0
	kaufen(A, "tuer:kantine") kaufen(B, "tuer:kantine") kaufen(A, "tuer:kantine")
	pruefe("Zwei Käufer und ein Doppelklick im selben Augenblick: Die Tür ist offen, genau einer zahlt genau einmal",
		S.offen.kantine and k.punkte == 5000 - t1.preis and kampf(B).punkte == 5000 and k.ausgegeben == t1.preis and (kampf(B).ausgegeben or 0) == a0, k.punkte .. " / " .. kampf(B).punkte)
	pruefe("Dahinter ist der Raum für die Zombies offen, das Türmodell ist weg", ZW.offen("kantine") and ZB.tueren.kantine == nil)
	warte()
	kaufen(A, "tuer:kantine") warte()
	pruefe("Später noch einmal: kostet nichts", k.punkte == 5000 - t1.preis)
	kaufen(A, "tuer:gibtsnicht") kaufen(A, "tuer:") kaufen(A, "quatsch") kaufen(A, string.rep("x", 500)) tun(A, "zmOrt", nil) tun(A, "zmOrt", 7) tun(A, "zmOrt", {}) tun(A, "zmOrt", 0 / 0)
	kaufen(A, "platz:0") warte() kaufen(A, "platz:99999") warte() kaufen(A, "platz:-3") warte() kaufen(A, "platz:1e9") warte()
	pruefe("Unsinnige Bitten: kein Fehler, nichts abgebucht", k.punkte == 5000 - t1.preis)
	-- durch die Wand: Tür „giess“ (halle → giess), Käufer steht in der Umkleide hinter der Wand, nah genug
	local w = platz("waffe", "glock")
	local hinten = w.pos - W.vorn(w.blick) * 4
	steh(A, hinten) kaufen(A, pid(w)) warte()
	pruefe("Waffe von hinten durch die Wand: nichts", k.punkte == 5000 - t1.preis and k.wi ~= W.nummer("glock"))
end

-- ---------- 3) Waffe ----------
do
	local k, w = kampf(A), platz("waffe", "glock")
	reich(5000)
	steh(A, vor(w)) kaufen(A, pid(w)) warte()
	pruefe("Waffe an der Wand gekauft: Preis wie Regeln.ZM_PREIS, sofort in der Hand", k.wi == W.nummer("glock") and k.punkte == 5000 - R.ZM_PREIS.glock, k.punkte)
	kaufen(A, pid(w)) warte()
	pruefe("Dieselbe noch einmal: kostet nichts (Munition ist unbegrenzt)", k.punkte == 5000 - R.ZM_PREIS.glock and string.find(letzte(A), "schon") ~= nil)
	local d = D.WAFFEN[k.wi].d
	pruefe("Schaden und Feuerrate der Waffe sind unverändert", math.abs(k.werte.dmg - R.waffe(k.wi).dmg) < 1e-9 and math.abs(k.werte.rate - R.waffe(k.wi).rate) < 1e-9, d.dmg)
end

-- ---------- 4) Strom, Perks ----------
do
	local k = kampf(A)
	reich(100000)
	local a = platz("automat", "haut")
	steh(A, vor(a)) kaufen(A, pid(a)) warte()
	pruefe("Ohne Strom verkauft der Automat nichts und sagt, wo der Schalter ist", k.punkte == 100000 and string.find(letzte(A), "Kraftwerk") ~= nil, letzte(A))
	local s = platz("strom")
	steh(B, vor(s)) kaufen(B, pid(s)) warte()
	pruefe("Hauptschalter umgelegt: Strom für alle, kostenlos, Lampen leuchten", S.strom and kampf(B).punkte == 100000 and Karten.ordner.ZmMoebel:GetAttribute("Strom") == true)
	local hp = k.maxHp
	kaufen(A, pid(a)) warte()
	pruefe("Stahlhaut: 60 Leben mehr, sofort gefüllt", k.maxHp == hp + 60 and k.zm.perks.haut and k.punkte == 100000 - W.PERK.haut.preis, k.maxHp)
	kaufen(A, pid(a)) warte()
	pruefe("Derselbe Perk zweimal: geht nicht, kostet nichts", k.maxHp == hp + 60 and k.punkte == 100000 - W.PERK.haut.preis)
	local rl, spd = k.werte.reload, k.werte.spd
	for _, id in { "lader", "lauf", "geld" } do local p = platz("automat", id) steh(A, vor(p)) kaufen(A, pid(p)) warte() end
	pruefe("Schnelllader und Turbobeine wirken auf die Waffe in der Hand", math.abs(k.werte.reload - rl * 0.67) < 1e-6 and math.abs(k.werte.spd - spd * 1.12) < 1e-6, string.format("%.2f → %.2f", rl, k.werte.reload))
	local w = platz("waffe", "mp5")
	steh(A, vor(w)) kaufen(A, pid(w)) warte()
	pruefe("… und auf die nächste genauso (nicht doppelt)", math.abs(k.werte.reload - R.waffe(W.nummer("mp5")).reload * 0.67) < 1e-6)
	-- fünfter Perk: erst ein Platz
	local f = platz("automat", "frost")
	steh(A, vor(f))
	local g = k.punkte
	kaufen(A, pid(f)) warte()
	pruefe("Vier Perks sind voll: Der Automat verkauft erst einen Platz dazu", not k.zm.perks.frost and k.zm.plaetze == 5 and g - k.punkte == W.PLATZ_PREIS[5], g - k.punkte)
	kaufen(A, pid(f)) warte()
	pruefe("Danach passt der fünfte Perk", k.zm.perks.frost == true)
	local dr = platz("automat", "druck") steh(A, vor(dr)) kaufen(A, pid(dr)) warte() kaufen(A, pid(dr)) warte()
	local wk = platz("automat", "werk") steh(A, vor(wk)) local g2 = k.punkte kaufen(A, pid(wk)) warte()
	pruefe("Mehr als sechs Plätze gibt es nicht", k.zm.plaetze == 6 and k.zm.perks.druck and not k.zm.perks.werk and k.punkte == g2)
	-- Panzerung nimmt die Stahlhaut nicht weg
	local mh = k.maxHp
	local pz = platz("ruestung", "panzer") steh(A, vor(pz)) kaufen(A, pid(pz)) warte()
	pruefe("Panzerung vom Rüstungsplatz: +20, die Stahlhaut bleibt", k.maxHp == mh + 20, k.maxHp - mh)
end

-- ---------- 5) Wirkung der Perks ----------
do
	local k, b = kampf(A), kampf(B)
	local da = vor(S.plaetze[S.kiste.nr]) steh(A, da + V3.new(-4, 0, 0)) steh(B, da) -- freie Stelle in der Start-Halle
	k.schutzBis, b.schutzBis = 0, 0
	local pa, pb = k.punkte, b.punkte
	for _ = 1, 4 do Kampf.zmPunkte(k, 10) Kampf.zmPunkte(b, 10) end
	pruefe("Schrottmagnet: 25 % mehr Punkte, immer ganze Zahlen", k.punkte - pa == 50 and b.punkte - pb == 40 and k.punkte == math.floor(k.punkte), k.punkte - pa)
	k.hp, b.hp = 100, 100
	Kampf.schaden(k, 40, nil, false, nil, { quelle = V3.new(3, 0, 0) }) Kampf.schaden(b, 40, nil, false, nil, { quelle = V3.new(3, 0, 0) })
	pruefe("Tauchpanzer: Explosion nur ein Viertel (ohne ihn voll)", math.abs(k.hp - 90) < 0.01 and math.abs(b.hp - 60) < 0.01, k.hp .. " / " .. b.hp)
	local z = zombie(V3.new(3, 0, 0))
	Kampf.schaden(k, 5, z, false, nil, { nah = true })
	pruefe("Frosthülle: Wer zuschlägt, friert ein", (z.eisBis or 0) > M.jetzt() and z.figur:GetAttribute("Eis") == true)
	local z2 = zombie(V3.new(10, 0, 0))
	Kampf.schaden(b, 5, z2, false, nil, { nah = true })
	pruefe("… ohne sie nicht", z2.eisBis == nil)
	weg()
	b.zm.perks.chance = true
	b.hp = 20
	Kampf.schaden(b, 500, nil, false, nil, {})
	pruefe("Zweiter Kern: statt zu fallen steht er mit halbem Leben da, danach ist er verbraucht", b.lebt and b.hp == b.maxHp / 2 and not b.zm.perks.chance, b.hp)
	M.lauf(2.3) ruhe() b.schutzBis, b.schutzFest = 0, 0
	Kampf.schaden(b, 9999, nil, false, nil, {})
	pruefe("… beim nächsten Mal fällt er", not b.lebt)
end

-- ---------- 6) Aufhelfen ----------
do
	local k, b = kampf(A), kampf(B)
	steh(A, b.totPos - V3.new(20, 2.3, 0)) kaufen(A, "hilf:102") warte()
	pruefe("Aufhelfen aus 20 Studs: nichts", next(S.hilfe) == nil)
	steh(A, b.totPos - V3.new(4, 2.3, 0)) kaufen(A, "hilf:102") local angefangen = next(S.hilfe) ~= nil
	M.lauf(1) steh(A, b.totPos - V3.new(25, 2.3, 0)) M.lauf(0.5)
	pruefe("Weggelaufen: abgebrochen, er liegt noch", angefangen and next(S.hilfe) == nil and not b.lebt)
	steh(A, b.totPos - V3.new(4, 2.3, 0)) kaufen(A, "hilf:102") M.lauf(W.HILFE.sek + 0.6) ruhe()
	pruefe("Daneben geblieben: Er steht wieder, mit halbem Leben und seinen Sachen", b.lebt and math.abs(b.hp / b.maxHp - 0.5) < 0.1, b.hp)
end

-- ---------- 7) Granatenkiste, Rüstung, Schmiede ----------
do
	local k = kampf(C)
	reich(50000)
	local g = platz("granaten", "magnet")
	steh(C, vor(g)) kaufen(C, pid(g)) warte()
	pruefe("Granaten: neue Sorte, Vorrat voll", k.zm.art == "magnet" and k.zm.n == W.VORRAT and k.punkte == 50000 - W.GRANATE.magnet.preis)
	kaufen(C, pid(g)) warte()
	pruefe("Vorrat schon voll: kostet nichts", k.punkte == 50000 - W.GRANATE.magnet.preis)
	local s = platz("schmiede", "kraft")
	steh(C, vor(s))
	local p = k.punkte
	kaufen(C, pid(s)) kaufen(C, pid(s)) kaufen(C, pid(s)) warte()
	pruefe("Schmiede, dreimal schnell gedrückt: eine Stufe, einmal bezahlt", k.zmStufen.kraft == 1 and p - k.punkte < 500, k.zmStufen.kraft)
	pruefe("Schmiede: dieselbe Stufe wie im Menü, ein Fünftel billiger", k.zmStufen.kraft == 1 and p - k.punkte == math.floor(L.preis("kraft", 1) * 0.8 / 10 + 0.5) * 10, p - k.punkte)
	local z = zombie(V3.new(0, 0, 0)) z.maxHp, z.hp = 1000, 1000
	Kampf.schaden(z, 100, k, false, nil, {})
	pruefe("Verstärkt wird genau einmal (30 %), nichts schaukelt sich auf", math.abs(1000 - z.hp - 100 * L.kraft(1)) < 0.01, 1000 - z.hp)
	weg()
	local r = platz("ruestung", "repar")
	steh(C, vor(r)) p = k.punkte k.hp = k.maxHp
	kaufen(C, pid(r)) warte()
	local heil = k.punkte == p
	k.hp, k.letzterSchaden = 10, M.jetzt()
	kaufen(C, pid(r))
	pruefe("Reparatur: heil kostet nichts, kaputt macht wieder ganz", heil and k.hp == k.maxHp and p - k.punkte == L.reparatur(ZZ.runde))
	warte()
end

-- ---------- 8) Zufallskiste ----------
do
	local k, b = kampf(C), kampf(B)
	reich(20000)
	local folge: { number } = {}
	local alt = Zk.zufall
	Zk.zufall = function(a: any, b2: any) if a then return if folge[1] then table.remove(folge, 1) else alt(a, b2) end return if folge[1] then table.remove(folge, 1) else alt() end
	local p = S.plaetze[S.kiste.nr]
	pruefe("Die Kiste beginnt in einem Startraum", ZK.RAEUME[p.raum].start == true, p.raum)
	S.kiste.rest = 2
	steh(C, vor(p)) steh(B, vor(p) + V3.new(1, 0, 0))
	folge = { 0.999 } -- letzte in der Liste: lmg
	kaufen(C, pid(p)) kaufen(B, pid(p))
	pruefe("Zwei drücken zugleich: Einer dreht, der andere zahlt nichts", S.kiste.wer == k and k.punkte == 20000 - 950 and b.punkte == 20000)
	local e = effekt("zmKiste")
	pruefe("Solange sie dreht, erfährt niemand, was darin ist", e.phase == "dreht" and e.wi == nil and (stand[C].zm.kauf.kiste.wi == nil))
	kaufen(C, pid(p)) M.lauf(1)
	pruefe("Vorher zugreifen geht nicht, kostet auch nichts", S.kiste.phase == "dreht" and k.punkte == 20000 - 950)
	M.lauf(W.KISTE.dreht) ruhe()
	kaufen(B, pid(p))
	pruefe("Ein anderer kann sie nicht wegnehmen", b.wi ~= W.nummer("lmg") and S.kiste.phase == "zeigt")
	kaufen(C, pid(p)) warte()
	pruefe("Er nimmt die Waffe, die gezogen war", k.wi == W.nummer("lmg") and S.kiste.phase == "frei")
	-- Käufer fällt mitten im Drehen
	folge = { 0.999 }
	steh(B, vor(p)) kaufen(B, pid(p)) M.lauf(1)
	local vorTod = b.punkte
	b.schutzBis, b.schutzFest = 0, 0
	Kampf.schaden(b, 9999, nil, false, nil, {}) M.lauf(0.6) ruhe()
	pruefe("Käufer fällt mitten im Kauf: Punkte zurück, die Kiste ist wieder frei", not b.lebt and b.punkte == vorTod + 950 and S.kiste.phase == "frei", b.punkte - vorTod)
	pruefe("Nach den Käufen zieht sie um, aber nur in einen offenen Raum (sonst bleibt sie)", S.kiste.rest >= W.KISTE.von and ZW.offen(S.plaetze[S.kiste.nr].raum))
	-- umziehen: Werkstatt aufmachen
	ZB.oeffnen("werk") S.kiste.rest = 1
	p = S.plaetze[S.kiste.nr]
	folge = { 0.0 } -- glock
	k.wi = W.nummer("glock") k.punkte = 5000
	steh(C, vor(p)) M.lauf(0.5) kaufen(C, pid(p)) M.lauf(W.KISTE.dreht + 0.5) ruhe() kaufen(C, pid(p)) warte()
	pruefe("Gezogen, was er schon hat: Punkte zurück", k.punkte == 5000, k.punkte)
	pruefe("Umgezogen in den neuen offenen Raum, das Modell steht dort", S.kiste.nr ~= p.nr and S.plaetze[S.kiste.nr].raum == "werk" and Karten.ordner.ZmMoebel.Zufallskiste:GetAttribute("Nr") == S.kiste.nr)
	steh(C, vor(p)) local vorher = k.punkte kaufen(C, pid(p)) warte()
	pruefe("Am alten Platz gibt es nichts mehr", k.punkte == vorher)
	-- niemand nimmt sie: nach 10 s zu
	p = S.plaetze[S.kiste.nr] folge = { 0.999 } steh(C, vor(p)) kaufen(C, pid(p)) M.lauf(W.KISTE.dreht + W.KISTE.zeigt + 1) ruhe()
	pruefe("Nicht zugegriffen: Sie geht nach 10 Sekunden zu", S.kiste.phase == "frei" and k.wi ~= W.nummer("lmg"))
	Zk.zufall = alt
end

-- ---------- 9) Fallen, Geschütz, Bahn ----------
do
	local k = kampf(A)
	reich(20000)
	local f = platz("falle", "gitter")
	local z, daneben = zombie(f.pos), zombie(f.pos + V3.new(0, 0, 11))
	local pk, pp = k.k, k.punkte
	steh(A, vor(f)) kaufen(A, pid(f)) kaufen(A, pid(f))
	pruefe("Falle an: einmal bezahlt", k.punkte == pp - W.FALLE.gitter.preis and Zk.lageVon(f) == "an")
	k.hp = k.maxHp
	local kpunkte = k.punkte
	M.lauf(2.2) ruhe()
	pruefe("Wer darin steht, zerfällt – daneben nicht, der Käufer auf der Fläche bleibt heil", not z.lebt and daneben.lebt and daneben.hp == daneben.maxHp and k.hp == k.maxHp)
	pruefe("Fallen geben keine Punkte und keinen Abschuss (sonst liefe man nur daneben auf und ab)", k.punkte == kpunkte and k.k == pk)
	M.lauf(W.FALLE.gitter.sek) ruhe() local p2 = k.punkte kaufen(A, pid(f)) warte()
	pruefe("Danach kühlt sie ab: kein zweiter Kauf", k.punkte == p2 and Zk.lageVon(f) == "ruht")
	weg()
	local g = platz("geschuetz")
	local vorn = zombie(g.pos + V3.new(0, 0, 9))
	local hinterWand = zombie(V3.new(g.pos.X, 0, 40))
	steh(A, g.pos + V3.new(3.4, 0, 0)) kaufen(A, pid(g)) M.lauf(3.5) ruhe()
	pruefe("Geschütz: trifft, was es sieht, und nichts hinter Wänden", not vorn.lebt and hinterWand.hp == hinterWand.maxHp, tostring(vorn.hp))
	weg()
	local b = nil for _, p in S.plaetze do if p.art == "bahn" and p.raum == "halle" then b = p end end -- (die erste der Liste liegt auf dem Dach)
	steh(A, b.pos) local v = k.punkte kaufen(A, pid(b)) warte()
	pruefe("Schnellbahn: Solange keine andere Station offen ist, fährt sie nicht", k.punkte == v, letzte(A))
	for _, id in { "treppe", "bahn", "keller" } do ZB.oeffnen(id) end
	kaufen(A, pid(b)) M.lauf(0.3) steh(A, b.pos + V3.new(14, 0, 0)) M.lauf(1.5) ruhe()
	pruefe("Vor der Abfahrt weggelaufen: keine Fahrt, keine Kosten", k.punkte == v and math.abs(k.wurzel.Position.Y - 2.35) < 1.5)
	steh(A, b.pos) kaufen(A, pid(b)) M.lauf(1.5) ruhe()
	local ziel = nil
	for _, p in S.plaetze do if p.art == "bahn" and p.nr ~= b.nr and (k.wurzel.Position - p.pos).Magnitude < 6 then ziel = p end end
	pruefe("Fahrt: Er steht an der nächsten offenen Station und hat einmal bezahlt", ziel ~= nil and ZW.offen(ziel.raum) and v - k.punkte == W.BAHN.preis, ziel and ziel.raum)
	if ziel then steh(A, ziel.pos) kaufen(A, pid(ziel)) M.lauf(1.6) ruhe() end
	pruefe("Gleich zurück geht nicht (Pause)", v - k.punkte == W.BAHN.preis)
	-- Ziel aus dem Fahrplan
	local halte = Zk.stand(A).halte
	local wahl, gesperrt = nil, nil
	for _, p in S.plaetze do
		if p.art == "bahn" and p.nr ~= b.nr and p ~= ziel then
			if table.find(halte, p.nr) then wahl = p else gesperrt = gesperrt or p end
		end
	end
	pruefe("Fahrplan: Der Stand nennt genau die offenen Stationen", #halte >= 2 and table.find(halte, b.nr) ~= nil and gesperrt ~= nil and not ZW.offen(gesperrt.raum), #halte)
	if not wahl then wahl = ziel end
	k.zm.bahnAb = 0
	steh(A, b.pos)
	local vorher = k.punkte
	kaufen(A, "fahrt:" .. b.nr .. "_" .. gesperrt.nr) M.lauf(1.6) ruhe()
	pruefe("Fahrplan: zu einer zugesperrten Station fährt niemand, es kostet nichts", k.punkte == vorher and (k.wurzel.Position - b.pos).Magnitude < 6, letzte(A))
	for _, id in { "fahrt:" .. b.nr .. "_" .. b.nr, "fahrt:" .. b.nr .. "_99999", "fahrt:x_y", "fahrt:" .. wahl.nr .. "_" .. b.nr, "fahrt:1_2" } do kaufen(A, id) M.lauf(0.5) end
	M.lauf(1.2) ruhe()
	pruefe("Fahrplan: Unsinn und Stationen, an denen man nicht steht, bewirken nichts", k.punkte == vorher and (k.wurzel.Position - b.pos).Magnitude < 6)
	kaufen(A, "fahrt:" .. b.nr .. "_" .. wahl.nr) M.lauf(1.6) ruhe()
	pruefe("Fahrplan: Er kommt genau an der gewählten Station an und zahlt einmal, die zweite Fahrt etwas mehr", (k.wurzel.Position - wahl.pos).Magnitude < 6 and vorher - k.punkte == W.teurer(W.BAHN.preis, 1), vorher - k.punkte)
end

-- ---------- 9b) Nach jedem Kauf etwas teurer, bis zu einer Grenze ----------
do
	weg()
	local k = kampf(A)
	k.punkte = 1000000
	k.zm.kaeufe, k.zm.art, k.zm.n = {}, "splitter", 0
	local p = platz("granaten", "splitter")
	local preise = {}
	for _ = 1, 8 do
		steh(A, vor(p)) k.zm.n = 0
		local v = k.punkte
		local da = W.angebot("granaten", "splitter", { strom = true, halb = false, runde = 1, wi = 1, stufen = {}, perks = {}, plaetze = 4, chanceN = 0, art = "", n = 0, heil = true, bahnWarte = 0, kaeufe = Zk.stand(A).kaeufe }).preis
		kaufen(A, pid(p)) warte()
		table.insert(preise, v - k.punkte)
		if da ~= v - k.punkte then table.insert(preise, "Anzeige " .. da) end
	end
	pruefe("Jeder Kauf derselben Ware kostet ein Zehntel mehr, nach fünf Käufen bleibt der Preis stehen; die Anzeige nennt denselben Preis", table.concat(preise, " ") == "500 550 600 650 700 750 750 750", table.concat(preise, " "))
	local q = platz("granaten", "kaelte")
	steh(A, vor(q))
	local v = k.punkte
	kaufen(A, pid(q)) warte()
	pruefe("Andere Waren bleiben davon unberührt", v - k.punkte == W.GRANATE.kaelte.preis, v - k.punkte)
	local v2 = kampf(B).punkte
	steh(B, vor(p)) kampf(B).zm.n = 0
	kaufen(B, pid(p)) warte()
	pruefe("Es zählt je Spieler: Der Mitspieler zahlt noch den ersten Preis", v2 - kampf(B).punkte == 500, v2 - kampf(B).punkte)
	k.zm.kaeufe = {}
	kampf(B).zm.kaeufe = {}
end

-- ---------- 10) Extras ----------
do
	local k = kampf(A)
	steh(A, V3.new(0, 0, 0)) steh(C, V3.new(10, 0, 10))
	k.zm.perks.geld = nil
	local p = kampf(C).punkte
	Zk.extraHin("doppelt", V3.new(0, 2.4, 1)) M.lauf(0.4)
	Kampf.zmPunkte(kampf(C), 10)
	pruefe("Doppelte Punkte gelten für alle", kampf(C).punkte - p == 20)
	Kampf.zmPunkteMal = 2 p = kampf(C).punkte Kampf.zmPunkte(kampf(C), 10)
	pruefe("… und verdoppeln eine Bonuswelle nicht noch einmal", kampf(C).punkte - p == 20) Kampf.zmPunkteMal = 1
	Zk.extraHin("halb", V3.new(0, 2.4, 1)) M.lauf(0.4) ruhe()
	local g = platz("waffe", "deagle") k.punkte = 5000 steh(A, vor(g)) kaufen(A, pid(g)) warte()
	pruefe("Halbe Preise", 5000 - k.punkte == R.ZM_PREIS.deagle / 2, 5000 - k.punkte)
	steh(A, V3.new(0, 0, 0))
	local z, boss = zombie(V3.new(20, 0, 0)), zombie(V3.new(-20, 0, 0)) boss.istBoss = true
	p = kampf(C).punkte
	Zk.extraHin("kaputt", V3.new(0, 2.4, 1)) M.lauf(0.4)
	pruefe("Alle kaputt: Zombies weg, Bosse nicht, 400 Punkte für jeden", not z.lebt and boss.lebt and kampf(C).punkte - p == 400) weg()
	k.ammo, k.zm.n = 0, 0
	Zk.extraHin("voll", V3.new(0, 2.4, 1)) M.lauf(0.4)
	pruefe("Alles voll: Magazin und Granaten", k.ammo == k.werte.mag and k.zm.n == W.VORRAT)
	Zk.extraHin("schutz", V3.new(0, 2.4, 1)) M.lauf(0.4)
	k.hp = 50 Kampf.schaden(k, 30, nil, false, nil, {})
	pruefe("Unverwundbar", k.hp >= 50) M.lauf(10) ruhe() k.hp = 50 Kampf.schaden(k, 30, nil, false, nil, {})
	pruefe("… nach 10 Sekunden nicht mehr", k.hp <= 21, k.hp)
	Zk.extraHin("voll", V3.new(0, 20.4, 1)) M.lauf(0.4)
	pruefe("Ein Extra ein Stockwerk höher hebt man nicht auf", #S.extras == 1)
	S.extras = {}
	-- Häufigkeit: selten, höchstens drei je Welle
	math.randomseed(5)
	S.extraAb, S.extraWelle, S.runde = 0, 0, ZZ.runde
	local n = 0
	local start: any = nil -- ein freier Fleck in einem offenen Raum
	for x = -140, 140, 4 do for z = -86, 86, 4 do
		local o = V3.new(x, 2.4, z)
		if not start and ZW.raumVon(o) and ZW.offen(ZW.raumVon(o)) and not Karten.imMauerwerk(o) then start = o end
	end end
	local zuRaum = 0
	for id, r in ZK.RAEUME do -- hinter einer verschlossenen Tür käme niemand an das Extra
		if ZW.offen(id) or r.y0 ~= 0 then continue end
		for i = 1, 200 do
			S.extraAb = 0
			Zk.zombieTod({ totPos = V3.new((r.x0 + r.x1) / 2, 2.4, (r.z0 + r.z1) / 2), art = 1 }, kampf(C))
		end
		zuRaum = #S.extras
		break
	end
	pruefe("In verschlossenen Räumen fällt kein Extra", zuRaum == 0, zuRaum)
	S.extras, S.extraWelle = {}, 0
	for i = 1, 400 do
		S.extraAb = 0
		local vor2 = #S.extras
		Zk.zombieTod({ totPos = start, art = 1 }, kampf(C))
		n += #S.extras - vor2
	end
	pruefe("Extras sind selten: höchstens drei je Welle", n == W.EXTRA_JE_WELLE, n) S.extras = {}
end

-- ---------- 11) Menü, Welle, Stand, Lobby, Ende ----------
do
	local k = kampf(C)
	k.punkte, S.halbBis = 9000, 0
	Zm.zustand.laeuft, ZZ.zmOffen = true, 5
	k.zmStufen = {}
	for _, x in { "kraft", "magazin", "panzer", "repar", W.nummer("ak47") } :: { any } do tun(C, "zmKauf", x) end
	pruefe("Ein Menü zum Kaufen gibt es nicht mehr: Der alte Weg bewirkt nichts", k.punkte == 9000 and next(k.zmStufen) == nil)
	local w = platz("waffe", "ak47") steh(C, vor(w)) kaufen(C, pid(w))
	pruefe("… an der Wand geht es auch mitten in der Welle", k.wi == W.nummer("ak47") and k.punkte == 9000 - R.ZM_PREIS.ak47)
	ruhe() weg()
	-- Alles aus dem alten Menü steht auf der Karte: Verstärken, Munition, Panzerung, Reparatur und jede Waffe. Die ersten beiden schon dort, wo keine Tür zu ist, und ohne Strom
	do
		local L, fehlt = holen("shared/ZmLaden"), {}
		for _, w in L.WAREN do if not platz("werkbank", w.id) and not platz("ruestung", w.id) then table.insert(fehlt, w.id) end end
		if not platz("ruestung", "repar") then table.insert(fehlt, "repar") end
		for id in R.ZM_PREIS do if not platz("waffe", id) then table.insert(fehlt, id) end end
		local offen: { [string]: boolean } = {}
		for id, r in ZK.RAEUME do if r.start then offen[id] = true end end
		local frei: { [string]: boolean } = {}
		for _, p in S.plaetze do if p.art == "werkbank" and offen[p.raum] then frei[p.ware] = true end end
		pruefe("Jede Ware des alten Menüs steht auf der Karte, beide Werkbänke schon in den Räumen vom Start", #fehlt == 0 and frei.kraft and frei.magazin, table.concat(fehlt, " ") .. " / " .. tostring(frei.kraft) .. " " .. tostring(frei.magazin))
		local strom = S.strom
		S.strom = false
		warte()
		k.punkte = 9000
		local b1, b2 = platz("werkbank", "kraft"), platz("werkbank", "magazin")
		steh(C, vor(b1)) kaufen(C, pid(b1)) warte() kaufen(C, pid(b1)) warte()
		local mag = k.werte.mag
		steh(C, vor(b2)) kaufen(C, pid(b2)) warte()
		S.strom = strom
		pruefe("Werkbank ohne Strom: zwei Stufen Kraft und eine Munition zum vollen Preis, das Magazin wächst", k.zmStufen.kraft == 2 and k.zmStufen.magazin == 1 and k.werte.mag > mag and 9000 - k.punkte == L.preis("kraft", 1) + L.preis("kraft", 2) + L.preis("magazin", 1), 9000 - k.punkte)
		-- Die Waffe in der Hand kostet nicht noch einmal Punkte und behält ihre Aufsätze
		local g, auf = k.punkte, k.werte.inacc
		steh(C, vor(w)) kaufen(C, pid(w)) warte()
		pruefe("Die Waffe, die man schon trägt, kostet nicht noch einmal Punkte und bleibt, wie sie ist", k.punkte == g and k.werte.inacc == auf and k.wi == W.nummer("ak47"), g - k.punkte)
	end
	M.lauf(1.2) ruhe()
	local s = stand[A].zm.kauf
	pruefe("Der Stand nennt Strom, Türen, Perks, Granaten, Kiste und Lagen", s and s.strom and #s.offen >= 1 and s.perks.haut and s.art and s.n and s.kiste and s.lagen ~= nil)
	-- Ein Rechner flutet: Der große Stand (Karte, Käufe, Tafel) kommt trotzdem höchstens alle 0,4 s, und gekauft wird nichts doppelt
	do
		local n, alt = 0, M.meta.METH.FireClient
		M.meta.METH.FireClient = function(self: any, sp: any, ...)
			if self.Name == "Stand" and sp == C then n += 1 end
			return alt(self, sp, ...)
		end
		local g = k.punkte
		for _ = 1, 40 do -- zwei Sekunden lang mehr, als der Server je Sekunde annimmt
			for _, id in { "tuer:gibtsnicht", "platz:0", "hilf:1" } do tun(C, "zmOrt", id) end
			tun(C, "zmKauf", "quatsch")
			M.lauf(0.05)
		end
		M.meta.METH.FireClient = alt
		ruhe()
		pruefe("160 unsinnige Kaufwünsche in 2 Sekunden: höchstens 10 große Antworten, kein Punkt weg", n <= 10 and n >= 1 and k.punkte == g, n .. " Antworten")
	end
	-- Käufer geht mitten im Drehen
	local p = S.plaetze[S.kiste.nr]
	steh(C, vor(p)) k.punkte = 5000 M.lauf(0.5) kaufen(C, pid(p)) local drehte = S.kiste.phase == "dreht"
	Sp.PlayerRemoving:Fire(C) C.Parent = nil M.lauf(1) ruhe()
	pruefe("Käufer verlässt das Spiel mitten im Kauf: kein Fehler, die Kiste ist wieder frei", drehte and S.kiste.phase == "frei")
	local kb = kampf(B)
	local pb = kb.punkte
	kb.lebt = false kaufen(B, pid(platz("waffe", "glock"))) kb.lebt = true
	pruefe("Wer am Boden liegt, kauft nichts", kb.punkte == pb)
	ZZ.phase = "ende"
	local ka = kampf(A) ka.punkte = 9000 local gl = platz("waffe", "glock") steh(A, vor(gl)) kaufen(A, pid(gl))
	Zk.wunsch(A, pid(gl))
	pruefe("Nach dem Ende des Matchs: nichts mehr zu kaufen", ka.punkte == 9000)
	ZZ.phase = "spiel" Zk.aus()
	Zk.wunsch(A, pid(gl))
	pruefe("Nach aus() ebenso, und nichts Laufendes bleibt übrig", ka.punkte == 9000 and next(S.lage) == nil and next(S.fahrt) == nil and #S.extras == 0)
end
-- ---------- 12) Erreichbar ----------
do -- Steht irgendwo etwas im Weg? Jeder Platz muss von vorn zu sehen und zu erreichen sein, jede Tür von beiden Seiten
	for _, t in ZK.TUEREN do ZB.oeffnen(t.id) end
	M.lauf(0.3)
	local zu = {}
	local nurKarte = Karten.strahlKarte()
	local function sieht(boden: any, ziel: any): any
		local auge = boden + V3.new(0, 3.8, 0)
		local t = workspace:Raycast(auge, ziel - auge, nurKarte)
		return if t then t.Instance.Name else nil
	end
	for _, p in S.plaetze do
		local o = vor(p)
		local wer = sieht(o, W.sehen(p, o))
		if wer or ZW.imFesten(o + V3.new(0, 2.35, 0)) then table.insert(zu, p.art .. "/" .. p.ware .. " in " .. p.raum .. " (" .. tostring(wer) .. ")") end
	end
	for _, t in ZK.TUEREN do
		for _, s in { -4, 4 } do
			local o = t.pos + (if t.quer then V3.new(s, 0, 0) else V3.new(0, 0, s))
			local wer = sieht(o, W.tuerSehen(t, o))
			if wer or ZW.imFesten(o + V3.new(0, 2.35, 0)) then table.insert(zu, "Tür " .. t.id .. " " .. s .. " (" .. tostring(wer) .. ")") end
		end
	end
	pruefe("Vor jedem Platz und auf beiden Seiten jeder Tür kann man stehen und kaufen", #zu == 0, table.concat(zu, " | "))
end

-- ---------- 13) Was kann ein normaler Spieler bezahlen? ----------
do
	-- Verdient: Das Startgeld für Späte ist drei Viertel dessen, was ein normaler Spieler bis dahin verdient hat (Wellen.startgeld)
	local function verdient(r: number): number return Wel.startgeld(r) / 0.75 end
	-- billigste Türen zuerst, immer nur von offenen Räumen aus; bis alle Räume offen sind
	local offen: { [string]: boolean }, folge = {}, {}
	local function frei()
		local neu = true
		while neu do
			neu = false
			for _, d in ZK.DURCHGAENGE do
				if offen[d.von] ~= offen[d.nach] then offen[d.von], offen[d.nach], neu = true, true, true end
			end
		end
	end
	for id, x in ZK.RAEUME do if x.start then offen[id] = true end end
	frei()
	while true do
		local best = nil
		for _, t in ZK.TUEREN do if (offen[t.von] == true) ~= (offen[t.nach] == true) and (not best or t.preis < best.preis) then best = t end end
		if not best then break end
		offen[best.von], offen[best.nach] = true, true
		frei()
		table.insert(folge, best.preis)
	end
	local alle, jede = 0, 0
	for _, x in folge do alle += x end
	for _, t in ZK.TUEREN do jede += t.preis end
	local function tueren(geld: number): number
		local n = 0
		for _, x in folge do
			geld -= x
			if geld < 0 then break end
			n += 1
		end
		return n
	end
	local waffe, perks = R.ZM_PREIS.ak47, 0
	for i, x in { "geld", "lauf", "haut", "lader" } do perks += W.PERK[x].preis end
	local n10, anteil25 = 0, 0
	print(string.format("    Alle Räume öffnen: %d Türen, %d Punkte (jede einzelne Tür: %d, %d Punkte)", #folge, alle, #ZK.TUEREN, jede))
	for _, r in { 5, 10, 15, 20, 25 } do
		local g = verdient(r)
		local n, m = tueren(math.max(0, g - waffe)), tueren(math.max(0, g - waffe - perks))
		if r == 10 then n10 = n end
		if r == 25 then anteil25 = tueren(g) / #folge end
		print(string.format("    Welle %2d: rund %6d Punkte allein verdient. Eine Waffe (%d) und %d Türen – oder Waffe, vier Perks (%d) und %d Türen; zu viert zusammen %d Türen", r, g, waffe, n, perks, m, tueren(4 * math.max(0, verdient(r) - waffe - perks))))
	end
	pruefe("Bis Welle 10 reicht es für eine Waffe und vier bis acht Türen (acht, wenn man sonst nichts kauft)", n10 >= 4 and n10 <= 8, n10)
	pruefe("Bis Welle 25 kann man allein fast alle Räume öffnen", anteil25 >= 0.8, math.floor(anteil25 * 100) .. " %")
	-- Sparsam gerechnet: eine Waffe, vier Perks und dazu 7 Stufen „Waffe verstärken“ und 3 „Panzerung“ aus dem Laden – was dann noch übrig ist, reicht für die Türen
	local stufen = 0
	for i = 1, 7 do stufen += L.preis("kraft", i) :: number end
	for i = 1, 3 do stufen += L.preis("panzer", i) :: number end
	local n25 = tueren(verdient(25) - waffe - perks - stufen)
	pruefe("Bis Welle 25 reicht es allein für Waffe, vier Perks, zehn Verstärkungen und mindestens 14 Türen", n25 >= 14, n25 .. " Türen, " .. stufen .. " Punkte für die Stufen")
end
-- ---------- 14) Match zu Ende, danach eine normale Karte ----------
do
	workspace:SetAttribute("TestModus", "dm")
	Zm.zustand.akkus, ZZ.zmPause = 0, 0
	local function bis(f: () -> any, sek: number): boolean
		local t = M.jetzt()
		while not f() and M.jetzt() < t + sek do M.lauf(0.25) end
		return f() and true or false
	end
	local zu = bis(function()
		if ZZ.phase ~= "spiel" then return true end
		Zm.zustand.akkus = 0
		for _, sp in { A, B, C } do local k = kampf(sp) if k and k.lebt then k.schutzBis, k.schutzFest = 0, 0 Kampf.tot(k, nil, false, false) end end
		return false
	end, 60)
	kaufen(A, "tuer:kantine")
	tun(A, "zmWurf", V3.new(0, 0, 1))
	local neu = bis(function() return ZZ.phase == "spiel" and ZZ.modus == "dm" and kampf(A) ~= nil and kampf(A).wurzel ~= nil end, 90)
	pruefe("Fallen alle ohne Akku, endet das Match, und danach beginnt eine normale Runde", zu and neu, tostring(ZZ.phase) .. " " .. tostring(ZZ.modus))
	M.lauf(3)
	local k = kampf(A)
	local da = 0
	for _, x in Kampf.liste do if x.zombie then da += 1 end end
	pruefe("Auf der normalen Karte ist von den Zombies nichts übrig: keine Figuren, kein Wegenetz, keine Kaufplätze, keine Boss-Balken", da == 0 and not ZW.an and next(ZB.tueren) == nil and Karten.ordner:FindFirstChild("ZmMoebel") == nil and workspace:GetAttribute("BossName") == nil and stand[A].zm == nil,
		da .. " Zombies, Wegenetz " .. tostring(ZW.an) .. ", Zombie-Angaben " .. tostring(stand[A].zm))
	k.punkte = 5000
	local n = #effekte
	for _, id in { "tuer:kantine", "platz:1", "hilf:102" } do kaufen(A, id) M.lauf(0.4) end
	tun(A, "zmWurf", V3.new(0, 0, 1))
	M.lauf(1)
	local fremd = 0
	for i = n + 1, #effekte do if string.sub(tostring(effekte[i].a), 1, 2) == "zm" then fremd += 1 end end
	pruefe("Kaufen und Werfen geht dort nicht mehr, und niemand hat noch Zombie-Verstärkungen", k.punkte >= 5000 and fremd == 0 and k.zm == nil and k.zmStufen == nil and k.zmWaffe == nil, k.punkte .. " Punkte, " .. fremd .. " Effekte")
	local vor = {}
	for _, x in Kampf.liste do if x.bot and x.wurzel then vor[x] = x.wurzel.Position end end
	M.lauf(8)
	local still, bots = 0, 0
	for x, p in vor do bots += 1 if x.lebt and x.wurzel and (x.wurzel.Position - p).Magnitude < 1 then still += 1 end end
	pruefe("Die Bots laufen wie immer", bots >= 3 and still <= 1, still .. " von " .. bots .. " stehen")
end
print(string.format("zmkauf: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmkauf: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
