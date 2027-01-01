-- ===== Blech-Pass im Lauf der Monate (wird von tests/passmonat.sh über tests/spielstand.sh gestartet) =====
local F, R, D = geladen["shared/Fortschritt"], geladen["shared/Regeln"], geladen["shared/Daten"]
local P, Zier, MD = geladen["shared/Passmonat"], geladen["shared/Zier"], geladen["shared/ModellDaten"]
local Bau, SB, HB = geladen["shared/Bau"], geladen["shared/SkinBild"], geladen["shared/HutBau"]
local Gui, Verkauf = geladen["client/Gui"], geladen["shared/Verkauf"]
local Sp = game:GetService("Players")
local FD = F.D
local VOLL = FD.PASS.stufen * FD.PASS.punkte
local echtZeit = M.zeitPlus
local function kommt(name: string, id: number, warte: number?): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(warte or 0.06)
	return s
end
local function geht(s: any)
	Sp.PlayerRemoving:Fire(s)
	s.Parent = nil
	M.lauf(0.06)
end
local function tu(s: any, ...) Spielstand.aktion(s, ...) end
-- Uhr auf den 10. eines Monats stellen
local function monat(saison: string)
	local j, m = string.match(saison, "^(%d+)%-(%d+)$")
	M.zeitPlus = (M.zeitPlus or 0) + os.time({ year = tonumber(j) :: number, month = tonumber(m) :: number, day = 10, hour = 12 }) - M.os.time()
end
local function alles(): { [string]: boolean }
	local t = {}
	for n = 1, FD.PASS.stufen do t[tostring(n)] = true end
	return t
end
local function lager(id: number, bp: any, mehr: any?)
	local st: any = { v = 1, coins = 100, gems = 0, xp = 1000, wf = { blaster = true }, skins = { ["0"] = true }, st = { matches = 5, kills = 3 }, bp = bp, sf = 1, ev = 1, ew = {} }
	for k, v in mehr or {} do st[k] = v end
	for _, x in F.SCHRITTE do st.ew[x.id] = true end
	M.lager["u" .. id] = st
end
local function kisten(p: any): number
	local n = 0
	for _, art in F.KISTEN_ARTEN do n += p.boxes[art] or 0 end
	return n
end
-- Filme und Meldungen mithören
local filme: { any }, gesagt: { string } = {}, {}
do
	local echt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(e: any, an: any, a: any, ...)
		local name = e._p.Name
		if name == "Kiste" then table.insert(filme, a) elseif name == "Meldung" then table.insert(gesagt, a) end
		return echt(e, an, a, ...)
	end
end

-- ---------- 1) Monatsplan ----------
local PLAN = { { "2026-12", 54 }, { "2027-01", 54 }, { "2027-02", 55 }, { "2027-03", 56 }, { "2027-04", 57 }, { "2027-05", 54 }, { "2027-06", 55 }, { "2027-07", 56 }, { "2027-08", 57 }, { "2027-09", 54 }, { "2027-12", 57 }, { "2028-01", 54 } }
local function planFehler(skin: (any) -> number): string
	local f = ""
	for _, x in PLAN do if skin(x[1]) ~= x[2] then f ..= x[1] .. " " .. skin(x[1]) .. "; " end end
	return f
end
if Verkauf.an() then
	pruefe("Mit Kauf für Robux: derselbe Monatsplan", planFehler(F.passSkin) == "")
else
	pruefe("Monatsplan: Januar Drachenfürst, Februar, März, April je ein neuer, danach Umlauf über alle vier", planFehler(F.passSkin) == "", planFehler(F.passSkin))
	pruefe("Gegenprobe: Ein Plan, der um einen Monat verrutscht, fällt auf", planFehler(function(s: any): number return F.passSkin(F.passDanach(s)) end) ~= "")
	local kaputt = ""
	for _, x in { "", "2027-13", "2027-00", "quatsch", 5, "2020-01", "1970-01" } :: { any } do if F.passSkin(x) ~= 54 then kaputt ..= tostring(x) .. "; " end end
	pruefe("Monatsplan: beschädigte oder uralte Einträge bekommen den ersten Pass, sehr ferne brechen nicht ab", kaputt == "" and F.passSkin("9999-12") >= 54 and F.passDanach("2027-12") == "2028-01", kaputt)
	-- Eine Zeile anhängen: nur der neue Monat und die danach ändern sich
	local laenger = table.clone(P.FOLGE)
	table.insert(laenger, { skin = 99, ab = "2027-09" })
	local neu = P.plan(laenger)
	local anders = ""
	for _, m in { "2027-01", "2027-02", "2027-03", "2027-04", "2027-05", "2027-06", "2027-07", "2027-08" } do if neu(m).skin ~= P.skin(m) then anders ..= m .. "; " end end
	local dabei = {}
	for _, m in { "2027-09", "2027-10", "2027-11", "2027-12", "2028-01" } do dabei[neu(m).skin] = true end
	local zahl = 0
	for _ in dabei do zahl += 1 end
	pruefe("Später eine Zeile anhängen: Vergangene Monate bleiben, der neue Skin reiht sich in den Umlauf ein", anders == "" and neu("2027-09").skin == 99 and zahl == 5, anders .. zahl)
	pruefe("Gegenprobe: Zeilen in falscher Reihenfolge werden abgelehnt", not pcall(P.plan, { P.FOLGE[2], P.FOLGE[1] }) and not pcall(P.plan, { { skin = 54, ab = "bald" } }))
	local nummern = ""
	for i, name in { [54] = "Drachenfürst", [55] = "Gletscherfürst", [56] = "Tiefseetitan", [57] = "Skorpionfürst" } do
		local s = D.SKINS[i + 1]
		if not s or s.n ~= name or not s.ps or F.skinSelten(i) ~= "m" then nummern ..= name .. "; " end
	end
	pruefe("Skins: feste Nummern 54 bis 57, mythisch, nur aus dem Pass+; die 54 davor an ihrem Platz", nummern == "" and D.SKINS[54].n == "Ewige Legende" and #D.SKINS == 54 + #P.SKINS, nummern)

	-- ---------- 2) Januar genau wie im ersten Pass ----------
	-- Abschrift aller Belohnungen aus dem Stand vor dem Monatswechsel (freie Reihe, Pass+, Pass+ zum alten Preis): Art:Menge:Kiste:Anzahl:statt:Teil:Nummer>Ersatz
	local ALT = {
		"c:120:::::|c:200:::::|c:120:::::|c:200:::::|box::b::::|c:200:::::|gem:5:::::|c:200:::::|c:120:::::|box::g::::|c:120:::::|c:200:::::|c:120:::::|gem:5:::::|box::b::::|c:200:::::|c:120:::::|c:200:::::|c:120:::::|box::g::::|gem:5:::::|c:200:::::|c:120:::::|c:200:::::|c:2000:::Glutspur::|c:200:::::|c:120:::::|gem:5:::::|c:120:::::|box::g::::|c:120:::::|c:200:::::|c:120:::::|c:200:::::|box::b::::|c:200:::::|c:120:::::|c:200:::::|c:120:::::|box::g::::|c:120:::::|gem:5:::::|c:120:::::|c:200:::::|box::b::::|c:200:::::|c:120:::::|c:200:::::|gem:5:::::|box::m::::",
		"c:700:::Pass-Chrom::|c:600:::::|c:630:::::|c:670:::::|box::g::::|gem:15:::::|c:740:::::|c:770:::::|c:810:::::|c:700:::Nordlicht::|c:880:::::|box::g::::|c:940:::::|c:980:::::|box::m::::|c:1010:::::|c:1050:::::|gem:15:::::|c:1120:::::|c:700:::Smaragd::|c:1190:::::|c:1230:::::|c:1260:::::|gem:15:::::|c:700:::Propeller::|c:1330:::::|c:1370:::::|box::g::::|c:1440:::::|c:700:::Obsidian::|c:1510:::::|c:1540:::::|box::g::::|c:1610:::::|box::m::::|gem:15:::::|c:1680:::::|c:1720:::::|c:1750:::::|c:700:::Supernova::|c:1820:::::|box::g::::|c:1890:::::|c:1920:::::|box::m::::|c:1960:::::|c:1990:::::|box::g::::|c:2070:::::|i:::::s:54>gem:100:::::",
		"c:2000:::Pass-Chrom::|c:1700:::::|c:1800:::::|c:1900:::::|box::g::::|gem:15:::::|c:2100:::::|c:2200:::::|c:2300:::::|c:2000:::Nordlicht::|c:2500:::::|box::g::::|c:2700:::::|c:2800:::::|box::m::::|c:2900:::::|c:3000:::::|gem:15:::::|c:3200:::::|c:2000:::Smaragd::|c:3400:::::|c:3500:::::|c:3600:::::|gem:15:::::|c:2000:::Propeller::|c:3800:::::|c:3900:::::|box::g::::|c:4100:::::|c:2000:::Obsidian::|c:4300:::::|c:4400:::::|box::g::::|c:4600:::::|box::m::::|gem:15:::::|c:4800:::::|c:4900:::::|c:5000:::::|c:2000:::Supernova::|c:5200:::::|box::g::::|c:5400:::::|c:5500:::::|box::m::::|c:5600:::::|c:5700:::::|box::g::::|c:5900:::::|i:::::s:54>gem:100:::::",
	}
	local function zeile(r: any): string
		if not r then return "-" end
		return r.k .. ":" .. tostring(r.v or "") .. ":" .. tostring(r.b or "") .. ":" .. tostring(r.n or "") .. ":" .. tostring(r.statt or "") .. ":" .. tostring(r.t or "") .. ":" .. tostring(r.i or "") .. (if r.ersatz then ">" .. zeile(r.ersatz) else "") .. (if r.dazu then "+" .. zeile(r.dazu) else "")
	end
	local function unterschied(saison: string): { string }
		local f = {}
		for nr, x in { { "f", false }, { "p", false }, { "p", true } } :: { any } do
			local soll = string.split(ALT[nr], "|")
			for n = 1, 50 do if zeile(F.passLohn(x[1], n, x[2], saison)) ~= soll[n] then table.insert(f, x[1] .. n) end end
		end
		return f
	end
	local jan = unterschied("2027-01")
	pruefe("Januar 2027 und alles davor: Belohnung für Belohnung wie bisher (150 verglichen)", #jan == 0 and #unterschied("2026-12") == 0 and #unterschied("2026-06") == 0, table.concat(jan, " "))
	pruefe("Gegenprobe: Im Februar sind genau Stufe 25 der freien Reihe und Stufe 50 im Pass+ anders", table.concat(unterschied("2027-02"), " ") == "f25 p50 p50", table.concat(unterschied("2027-02"), " "))
	-- Gesamtwert
	local function wert(saison: string, doppelt: boolean): string
		local w = { c = 0, gem = 0, tok = 0, box = 0 }
		local function dazu(r: any)
			if r.k == "i" then if r.dazu then dazu(r.dazu) end else w[r.k] += r.v or 1 end
		end
		for _, spur in { "f", "p" } do
			for n = 1, 50 do dazu(F.passGewinn(F.passLohn(spur, n, nil, saison), function() return doppelt end)) end
		end
		return w.c .. "/" .. w.gem .. "/" .. w.tok .. "/" .. w.box
	end
	local gleich = ""
	for _, x in PLAN do if wert(x[1], false) ~= wert("2027-01", false) or wert(x[1], true) ~= wert("2027-01", true) then gleich ..= x[1] .. " " .. wert(x[1], false) .. "; " end end
	pruefe("Jeder Monat ist gleich viel wert (Coins/Juwelen/Punkte/Kisten), auch wenn man Skin und Teil schon hat", gleich == "", gleich .. wert("2027-01", false))

	-- ---------- 3) Teile des Monats ----------
	local arten, ohneArt = {}, ""
	for _, m in { "2027-02", "2027-03", "2027-04", "2027-05" } do
		local r = F.passLohn("f", 25, nil, m)
		if r.k ~= "i" or arten[r.t .. r.i] or #F.teilName(r) < 4 or F.teilSelten(r) ~= "l" then ohneArt ..= m .. "; " end
		arten[r.t .. r.i] = true
	end
	pruefe("Stufe 25 der freien Reihe: jeden Monat ein anderes Teil (Aura, Hut, Schuss)", ohneArt == "" and arten.a501 and arten.h501 and arten.f501 and arten.f502, ohneArt)
	pruefe("Der Hut hat eine Bauanleitung, Auren und Schüsse stehen zum Nachschlagen bereit", HB.plan(501) ~= nil and Zier.stueck("a", 501).pass and Zier.stueck("s", 501).pass and Zier.stueck("s", 502).pass)
	-- Kein anderer Weg: Kisten, Glücksleiste, Geschenk, Tagesshop, Durchgehen
	local function verirrt(hatSkin: (number) -> boolean): string
		local f = ""
		local function pruef(wo: string, x: any)
			if type(x) == "table" and x.k == "i" and (x.t == "s" and x.i >= 54 and x.i < 1000 or x.t ~= "s" and x.i >= 501 and x.i < 1000) then f ..= wo .. " " .. x.t .. x.i .. "; " end
		end
		local function ja(): boolean return true end
		for _ = 1, 600 do
			for _, art in F.KISTEN_ARTEN do
				for _, x in F.kiste(art, hatSkin, nil, ja) do pruef("Kiste " .. art, x) end
				pruef("sicher", F.sicherTeil(art, hatSkin, ja))
			end
			pruef("Glücksleiste", F.glueckGewinn(hatSkin, ja))
		end
		for tag = 20000, 21500 do for _, x in F.tagesShop(tag) do pruef("Tagesshop", { k = "i", t = x.t, i = x.i }) end end
		for i in Zier.AUREN do if i >= 501 then f ..= "Aurenliste; " end end
		for i in Zier.SCHUESSE do if i >= 501 then f ..= "Schussliste; " end end
		for i in MD.HUETE do if i >= 501 then f ..= "Hutliste; " end end
		return f
	end
	local irr = verirrt(function(i: number): boolean return i < 54 end) .. verirrt(function(): boolean return false end)
	pruefe("Pass-Skins und Pass-Teile stecken in keiner Kiste, keinem Angebot und keiner Liste, aus der Bots wählen", irr == "", string.sub(irr, 1, 200))
	do -- Gegenprobe: ohne die Kennzeichen käme er vor
		local alt = { D.SKINS[56].ps, FD.SKIN_SELTEN[56], FD.SKIN_PREIS[56] }
		D.SKINS[56].ps, FD.SKIN_SELTEN[56], FD.SKIN_PREIS[56] = nil, "l", 9000
		local g = verirrt(function(i: number): boolean return i ~= 55 end)
		D.SKINS[56].ps, FD.SKIN_SELTEN[56], FD.SKIN_PREIS[56] = alt[1], alt[2], alt[3]
		pruefe("Gegenprobe: Als gewöhnlicher Skin käme er aus Kisten", g ~= "")
	end

	-- ---------- 4) Teilezahl und Trefferzonen ----------
	local GRENZE = { 10, 34, 80 }
	local viele, zonen = "", ""
	local function masse(f: any): string
		local t = {}
		for _, d in f:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "Head" or d.Name == "UpperTorso" or d.Name == "HumanoidRootPart" or d.Name == "Torso") then table.insert(t, d.Name .. tostring(d.Size.X) .. "/" .. tostring(d.Size.Y) .. "/" .. tostring(d.Size.Z)) end
		end
		table.sort(t)
		return table.concat(t, " ")
	end
	for nr = 54, 57 do
		local s = D.SKINS[nr + 1]
		local zahlen = {}
		for stufe = 1, 3 do
			local f = Bau.roboter({ name = "x", farbe = Bau.farbe(s.c1), arm = Bau.farbe(s.arm), akzent = Bau.farbe(s.c2), skin = nr, hut = 0 })
			local vor = masse(f)
			local k = SB.anziehen(f, nr, stufe)
			table.insert(zahlen, k.anzahl)
			if k.anzahl > GRENZE[stufe] or k.anzahl < 5 then viele ..= s.n .. " " .. k.anzahl .. "; " end
			if masse(f) ~= vor or vor == "" then zonen ..= s.n .. " " .. stufe .. "; " end
			for _, t in k.ordner:GetDescendants() do if t:IsA("BasePart") and (t.CanCollide or t.CanQuery or t.CanTouch) then zonen ..= s.n .. " fängt Kugeln; " break end end
		end
		print("    " .. s.n .. ": " .. table.concat(zahlen, "/") .. " Teile")
		if zahlen[1] >= zahlen[2] or zahlen[2] >= zahlen[3] then viele ..= s.n .. " nicht gestuft; " end
	end
	pruefe("Alle vier Pass-Skins: höchstens 10/34/80 Teile je Grafikstufe", viele == "", viele)
	pruefe("Kein Kampfvorteil: Kopf und Rumpf behalten ihre Größe, kein Zierteil fängt Kugeln", zonen == "", zonen)
end

-- ---------- 5) Monatswechsel: offene Belohnungen der ALTEN Saison mit deren Skin und Teil ----------
local nr = 7100
local function fall(saison: string, jetzt: string, bp: any, mehr: any?): (any, any)
	nr += 1
	monat(jetzt)
	bp.s = saison
	lager(nr, bp, mehr)
	local s = kommt("Monat" .. nr, nr, 0.5)
	Spielstand.senden(s)
	return s, Spielstand.von(s)
end
if not Verkauf.an() then
	-- Alles abgeholt bis auf die beiden besonderen Stufen
	local function bisAuf(): any
		local cf, cp = alles(), alles()
		cf["25"], cp["50"] = nil, nil
		return { own = true, v = 2, tok = VOLL, cf = cf, cp = cp }
	end
	local s, p = fall("2027-02", "2027-03", bisAuf())
	pruefe("Februar → März: offene Stufen bringen den Gletscherfürst und „Eisbruch“, nicht die Sachen vom März", p.skins["55"] == true and p.skins["56"] == nil and p.auren["501"] == true and p.huete["501"] == nil and p.coins == 2100 and p.gems == 0 and p.bp.s == "2027-03" and p.bp.tok == 0 and p.bp.own == false, p.coins .. " " .. p.gems)
	local c, g = p.coins, p.gems
	Spielstand.senden(s) Spielstand.senden(s)
	geht(s)
	local s2 = kommt("Wieder", nr, 0.5)
	local q = Spielstand.von(s2)
	pruefe("… genau einmal, auch nach dem Neuladen", q.coins == c and q.gems == g and q.skins["55"] == true and q.skins["56"] == nil and q.auren["501"] == true)
	geht(s2)
	local a, pa = fall("2027-02", "2027-09", bisAuf())
	pruefe("Nach sieben Monaten Pause: immer noch der Februar-Skin, der man damals erspielt hat", pa.skins["55"] == true and pa.skins["54"] == nil and pa.auren["501"] == true and pa.coins == 2100 and pa.bp.s == "2027-09")
	geht(a)
	local b, pb = fall("2027-02", "2027-03", bisAuf(), { skins = { ["0"] = true, ["55"] = true }, auren = { ["501"] = true } })
	pruefe("Doppelbesitz beim Wechsel: 100 Juwelen und 2.000 Coins statt Skin und Aura", pb.gems == 100 and pb.coins == 2100, pb.gems .. " " .. pb.coins)
	geht(b)
	local d, pd = fall("2027-01", "2027-02", bisAuf())
	pruefe("Januar → Februar: Drachenfürst und die 2.000 Coins wie bisher, nichts aus dem Februar", pd.skins["54"] == true and pd.skins["55"] == nil and pd.auren["501"] == nil and pd.coins == 2100)
	geht(d)
	local o, po = fall("2027-02", "2027-03", { own = false, tok = VOLL, cf = alles(), cp = {} })
	pruefe("Ohne Pass+ kein mythischer Skin beim Wechsel", po.skins["55"] == nil and po.gems == 0 and po.coins == 100)
	geht(o)
	-- mitten im Spiel: Der Monat wechselt, während er auf dem Server ist
	local m, pm = fall("2027-03", "2027-03", bisAuf())
	pruefe("Im laufenden Monat bleibt Offenes offen", pm.skins["56"] == nil and pm.bp.cp["50"] == nil and pm.huete["501"] == nil)
	table.clear(filme)
	monat("2027-04")
	tu(m, "pass", "p", 50) -- der Druck auf den Knopf kam nach Mitternacht an
	pruefe("Wechsel mitten im Spiel: Der verspätete Druck gibt den Tiefseetitan vom März einmal, nicht den Skorpionfürst", pm.skins["56"] == true and pm.skins["57"] == nil and pm.huete["501"] == true and pm.coins == 2100 and pm.bp.s == "2027-04" and next(pm.bp.cp) == nil, pm.coins)
	-- im neuen Monat ganz normal: Stufe 25 und 50 abholen, ein Film, einmal
	pm.bp.own, pm.bp.v, pm.bp.tok = true, 2, VOLL
	local cf, cp = alles(), alles()
	cf["25"], cp["50"] = nil, nil
	pm.bp.cf, pm.bp.cp = cf, cp
	table.clear(filme)
	tu(m, "pass", "f", 0)
	local film = filme[1]
	pruefe("„Alles abholen“: Skin und Teil des Monats in EINEM Film, dazu 2.000 Coins", pm.skins["57"] == true and pm.schuesse["501"] == true and pm.coins == 4100 and #filme == 1 and #film.inhalt == 3 and film.inhalt[2].art == "c", #filme .. " " .. pm.coins)
	tu(m, "pass", "f", 0) tu(m, "pass", "p", 50) tu(m, "pass", "f", 25)
	pruefe("… zweites Mal Drücken gibt nichts", pm.coins == 4100 and pm.gems == 0 and #filme == 1)
	-- anlegen und kaufen
	tu(m, "skin", 57) tu(m, "hut", 501) tu(m, "zier", "s", 501)
	pruefe("Was man hat, lässt sich anlegen", pm.skin == 57 and pm.hut == 501 and pm.schuss == 501)
	pm.coins = 1e7
	table.clear(gesagt)
	tu(m, "skin", 55) tu(m, "zier", "a", 501) tu(m, "zier", "s", 502)
	pruefe("Was man nicht hat, ist weder zu kaufen noch anzulegen", pm.coins == 1e7 and pm.skin == 57 and pm.aura ~= 501 and pm.schuss == 501 and pm.skins["55"] == nil and #gesagt == 3, #gesagt)
	geht(m)
	local m2 = kommt("Trage", nr, 0.5)
	local qm = Spielstand.von(m2)
	pruefe("Neu geladen: Skin, Hut und Schuss sind noch da und angelegt", qm.skin == 57 and qm.hut == 501 and qm.schuss == 501 and qm.skins["57"] == true)
	geht(m2)
	-- alter Server holt im neuen Monat ab: nachreichen, ohne zweimal zu zahlen
	local n1, pn = fall("2027-02", "2027-02", { own = true, v = 2, tok = VOLL, cf = alles(), cp = alles() })
	local nc, ng = pn.coins, pn.gems
	Spielstand.senden(n1)
	pruefe("Auf einem alten Server abgeholt: Gletscherfürst und Aura kommen nach, Coins und Juwelen nicht noch einmal", pn.skins["55"] == true and pn.auren["501"] == true and nc == 100 and ng == 0 and pn.coins == nc and pn.gems == ng, nc .. " " .. ng)
	geht(n1)
	-- uralter Stand ohne die neuen Felder
	local u, pu = fall("2026-11", "2027-04", { own = true, tok = 3000, cf = {}, cp = {} })
	local soll = 100
	local sg, sk = 0, 0
	for _, spur in { "f", "p" } do for i = 1, 3 do local r = F.passLohn(spur, i, true, "2026-11") if r.k == "c" then soll += r.v elseif r.k == "gem" then sg += r.v else sk += 1 end end end
	pruefe("Alter Stand von 2026: seine drei Stufen zum alten Pass, kein Skin", pu.coins == soll and pu.gems == sg and kisten(pu) == sk and pu.skins["54"] == nil and pu.skins["57"] == nil, pu.coins .. " von " .. soll)
	geht(u)
	-- Gegenprobe: Zählte der Monat von heute, bekäme er den falschen Skin
	local echtLohn = F.passLohn
	F.passLohn = function(spur: string, n: number, alt: any, _: any) return echtLohn(spur, n, alt, nil) end
	local x, px = fall("2027-02", "2027-03", bisAuf())
	F.passLohn = echtLohn
	pruefe("Gegenprobe: Ohne den Monat von damals käme der falsche Skin", px.skins["56"] == true and px.skins["55"] == nil)
	geht(x)
else
	-- Pass+ für Robux: Mehrere alte Monate liegen, bis Roblox antwortet, und jeder bringt seinen Skin
	nr += 1
	monat("2027-04")
	M.kauf.konto[nr] = "ja"
	local cp = alles()
	cp["50"] = nil
	lager(nr, { s = "2027-04", own = false, tok = 0, cf = {}, cp = {} }, { bpo = { ["2027-02"] = { tok = VOLL, cp = table.clone(cp) }, ["2027-03"] = { tok = VOLL, cp = table.clone(cp) } } })
	local s = kommt("Liegen", nr, 2)
	local p = Spielstand.von(s)
	pruefe("Robux-Pass: Liegengebliebenes aus Februar und März bringt beide Skins, nicht den vom April", p.skins["55"] == true and p.skins["56"] == true and p.skins["57"] == nil and p.bpo == nil and p.coins == 100 and p.gems == 0, p.coins)
	Spielstand.senden(s)
	M.lauf(1)
	pruefe("… genau einmal", p.coins == 100 and p.gems == 0)
	p.bp.tok = VOLL
	p.bp.cp = table.clone(cp)
	monat("2027-05")
	Spielstand.senden(s)
	M.lauf(40)
	pruefe("Robux-Pass, Wechsel im Spiel: der Skorpionfürst vom April kommt an", p.skins["57"] == true and p.skins["54"] == nil and p.bp.s == "2027-05", p.bp.s)
	geht(s)
	local i1, i2 = Verkauf.inhalt(false, "2027-02"), Verkauf.inhalt(false, "2027-04")
	pruefe("Kaufkarte nennt den Skin der laufenden Saison", i1.skin == 55 and i2.skin == 57 and i1.ersatz == 100)
end

-- ---------- 6) Beim Spieler ----------
do
	local p = Spielstand.von(ich)
	local pg: any = ich:FindFirstChild("PlayerGui") or Gui.gui
	local function such(n: string): any
		for _, d in pg:GetDescendants() do if d.Name == n and not rawget(d, "_weg") then return d end end
		return nil
	end
	local function steht(w: any, t: string): boolean
		if not w then return false end
		for _, d in w:GetDescendants() do if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and string.find(d:GetAttribute("TextDe") or d.Text, t, 1, true) then return true end end
		return false
	end
	local function kachel(name: string): any
		for _, d in pg:GetDescendants() do if d.Name == "Kachel" and not rawget(d, "_weg") and steht(d, name) then return d end end
		return nil
	end
	local function zeig(saison: string, seite: string)
		monat(saison)
		p.bp = { s = saison, own = false, tok = FD.PASS.punkte, cf = { ["1"] = true }, cp = {} }
		p.skins, p.skin, p.auren, p.schuesse, p.huete = { ["0"] = true }, 0, {}, {}, {}
		p.aura, p.schuss, p.hut = 0, 0, 0
		Spielstand.senden(ich)
		Gui.menu(true, seite)
		M.lauf(0.3)
	end
	local function passFehler(saison: string, name: string, teil: string?, danach: string): string
		zeig(saison, "pass")
		local f = ""
		if not steht(such("PassZiel"), name) then f ..= "Ziel; " end
		if not steht(such("Lohn_p50"), name) then f ..= "Schiene; " end
		local a = such("PassAusblick")
		local t = if a then a:GetAttribute("TextDe") or a.Text else ""
		if not string.find(t, danach, 1, true) or not string.find(t, "kommt später wieder", 1, true) then f ..= "Ausblick „" .. t .. "“; " end
		-- Stufe 25 steht in der Schiene, sobald er dort ist
		p.bp.tok = 24 * FD.PASS.punkte
		p.bp.cf = alles()
		p.bp.cf["25"] = nil
		Spielstand.senden(ich)
		M.lauf(0.3)
		if teil and not (steht(such("Lohn_f25"), teil) and steht(such("Lohn_f25"), "+2")) then f ..= "Stufe 25; " end
		if not teil and steht(such("Lohn_f25"), "+2") then f ..= "Stufe 25 im Januar; " end
		return f
	end
	local jan, feb, maerz, april, mai = passFehler("2027-01", "Drachenfürst", nil, "Gletscherfürst"), passFehler("2027-02", "Gletscherfürst", "Eisbruch", "Tiefseetitan"), passFehler("2027-03", "Tiefseetitan", "Anglerlaterne", "Skorpionfürst"), passFehler("2027-04", "Skorpionfürst", "Giftstachel", "Drachenfürst"), passFehler("2027-05", "Drachenfürst", "Drachenatem", "Gletscherfürst")
	pruefe("Pass-Seite zeigt Skin, Teil und Ausblick des laufenden Monats (Januar bis Mai)", jan == "" and feb == "" and maerz == "" and april == "" and mai == "", "Jan " .. jan .. " Feb " .. feb .. " März " .. maerz .. " April " .. april .. " Mai " .. mai)
	pruefe("Gegenprobe: Der falsche Monat fällt auf", passFehler("2027-03", "Gletscherfürst", "Eisbruch", "Skorpionfürst") ~= "")
	zeig("2027-01", "skins")
	pruefe("Skins-Seite im Januar: Drachenfürst wie bisher, von den neuen noch nichts zu sehen", steht(kachel("Drachenfürst"), "Pass+ Stufe 50") and not kachel("Gletscherfürst") and not kachel("Skorpionfürst") and not kachel("Anglerlaterne"))
	zeig("2027-03", "skins")
	pruefe("Skins-Seite im März: Tiefseetitan auf Stufe 50, die vorigen „Kommt wieder“, der nächste noch nicht, dazu der Hut des Monats", steht(kachel("Tiefseetitan"), "Pass+ Stufe 50") and steht(kachel("Gletscherfürst"), "Kommt wieder") and steht(kachel("Drachenfürst"), "Kommt wieder") and not kachel("Skorpionfürst") and steht(kachel("Anglerlaterne"), "Pass Stufe 25"))
	zeig("2027-02", "auren")
	local au = steht(kachel("Eisbruch"), "Pass Stufe 25")
	zeig("2027-04", "schuesse")
	local su = steht(kachel("Giftstachel"), "Pass Stufe 25") and not kachel("Drachenatem")
	zeig("2027-04", "auren")
	pruefe("Auren und Schüsse: nur das Teil des Monats, was vorbei ist und ihm nicht gehört, steht nicht da", au and su and not kachel("Eisbruch"))
	p.auren["501"] = true
	Spielstand.senden(ich)
	M.lauf(0.3)
	pruefe("… was ihm gehört, bleibt für immer da", steht(kachel("Eisbruch"), "gehört dir"))
	-- alle vier tragen: Lobby-Figur, Aura, Hut, Schuss laufen ohne Fehler
	for i = 54, 57 do p.skins[tostring(i)] = true end
	p.huete["501"], p.schuesse["501"], p.schuesse["502"] = true, true, true
	tu(ich, "zier", "a", 501) tu(ich, "zier", "s", 501) tu(ich, "hut", 501)
	for i = 54, 57 do tu(ich, "skin", i) M.lauf(1.2) end
	pruefe("Alle vier Skins mit Hut, Aura und Schuss getragen", p.skin == 57 and p.hut == 501 and p.aura == 501)
	Gui.menu(false)
	M.lauf(0.2)
end
M.zeitPlus = echtZeit
fehlerZeigen("Passmonat")
print(if ok then "Alle " .. n .. " Pass-Monat-Prüfungen bestanden" else "FEHLER in den Pass-Monat-Prüfungen")
if not ok then error("Pass-Monat-Prüfungen fehlgeschlagen") end
