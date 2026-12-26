-- ===== Zombies: Wellen, Laden, Ersatz-Akkus, neue Arten, Lohn, Beitreten – am echten Server (siehe tests/zombies.sh) =====
if NUR_RECHNEN then
	local W = holen("server/Wellen")
	local rechnen = ZM_RECHNEN(W, holen("shared/Regeln"), holen("shared/Daten"), holen("shared/ZmLaden"), holen("server/Bosse"))
	for _, x in { { "anf", 1 }, { "normal", 1 }, { "gut", 1 }, { "anf", 4 }, { "normal", 4 }, { "mix", 4 }, { "gut", 4 } } do
		local l = {}
		for i = 1, 6 do table.insert(l, (rechnen(x[1], x[2], 105, 1000 + i))) end
		table.sort(l)
		print(string.format("%s zu %d: Welle %s", x[1], x[2], table.concat(l, " ")))
	end
	return
end
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "zm")
workspace:SetAttribute("TestKarte", 2)
local Sp = game:GetService("Players")
local V3 = M.Vector3
local R, D, RD, F = holen("shared/Regeln"), holen("shared/Daten"), holen("shared/RaketenDaten"), holen("shared/Fortschritt")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
-- Was der Server jedem Einzelnen schickt
local stand: { [any]: any } = {}
local blicke: { any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Effekt" and a == "blick" then table.insert(blicke, { sp = sp, e = b }) end
		return alt(self, sp, a, b, ...)
	end
end
local ZZ: any, Bosse = nil, holen("server/Bosse")
do -- der Ablauf in Main (Welle, Pause): Die Prüfung springt damit zu einer späten Welle
	local Zm = holen("server/Zombies")
	local alt = Zm.einrichten
	Zm.einrichten = function(o: any)
		ZZ = o.Z
		return alt(o)
	end
end
skript("server/Main", sv)
local Kampf, Spielstand, RKs, Netz, Karten = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Raketen"], geladen["shared/Netz"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local function weg(sp: any)
	Sp.PlayerRemoving:Fire(sp)
	sp.Parent = nil
end
local function tun(sp: any, ...: any) Aktion.OnServerEvent:Fire(sp, ...) end
local W, L, Zm = holen("server/Wellen"), holen("shared/ZmLaden"), holen("server/Zombies")
-- Was alle sehen (Kreise, Wellen) und was einem allein gemeldet wird
local effekte: { any } = {}
local meldungen: { [any]: { string } } = {}
do
	local alle = M.meta.METH.FireAllClients
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" then table.insert(effekte, { a = a, b = b, t = M.jetzt() }) end
		return alle(self, a, b, ...)
	end
	local einer = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Meldung" then
			meldungen[sp] = meldungen[sp] or {}
			table.insert(meldungen[sp], tostring(a))
		elseif self.Name == "Effekt" then
			table.insert(effekte, { a = a, b = b, t = M.jetzt(), sp = sp })
		end
		return einer(self, sp, a, b, ...)
	end
end
local function effekt(art: string, ab: number?): any
	for i = #effekte, 1, -1 do
		if effekte[i].a == art and effekte[i].t >= (ab or 0) then return effekte[i] end
	end
	return nil
end
local function gemeldet(sp: any, teil: string): boolean
	for _, t in meldungen[sp] or {} do if string.find(t, teil, 1, true) then return true end end
	return false
end

-- ---------- 1) Kurven: nur Rechnung ----------
do
	local falsch = {}
	local function soll(was: string, gut: boolean) if not gut then table.insert(falsch, was) end end
	for r = 1, 140 do
		for np = 1, 8 do
			local a, b = W.werte(r, np), W.werte(r + 1, np)
			soll("Leben wächst " .. r, b.leben > a.leben)
			-- (die ruhige Welle nach einem Boss ist mit Absicht leichter)
			local ha, hb = a.hieb / (if a.besonders == "atem" then W.ATEM.hieb else 1), b.hieb / (if b.besonders == "atem" then W.ATEM.hieb else 1)
			soll("Hieb wächst " .. r, hb >= ha)
			soll("Tempo " .. r, a.tempo >= 8 and a.tempo <= 14)
			soll("Zahl " .. r, a.zahl >= 1 and a.zahl <= W.ZAHL_MAX and a.zahl == math.floor(a.zahl))
			soll("zugleich " .. r, a.zugleich >= 1 and a.zugleich <= math.min(36, 20 + 4 * np)) -- doppelt so viele wie bis zum 26.12., jeder mit halb so viel Leben
			soll("Mehr Spieler, mehr Zombies " .. r, W.werte(r, np + 1).zahl >= a.zahl)
		end
	end
	pruefe("Kurven, Welle 1 bis 140, 1 bis 8 Spieler: Leben und Hieb wachsen, Tempo höchstens 14, nie mehr als 24 Zombies zugleich allein und 36 zu viert", #falsch == 0, falsch[1])
	-- früher: Leben 226 / 477 und 17 / 30 Zombies in Welle 5 / 10
	local w5, w10 = W.werte(5, 1), W.werte(10, 1)
	pruefe("Welle 1 bis 10 ist viel leichter als früher: In Welle 5 und 10 ist höchstens ein Viertel des alten Lebens zu zerlegen",
		W.werte(5, 1).leben * W.werte(4, 1).zahl < 226 * 17 / 4 and w10.leben * W.werte(9, 1).zahl < 477 * 30 / 4, string.format("%.0f, %.0f", w5.leben, w10.leben))
	local bosse = {}
	for r = 1, 120 do if W.bosse(r)[1] then table.insert(bosse, r) end end
	pruefe("Bosse: Welle 10 und 20, ab 30 alle 5 Wellen, in Welle 75 zwei zugleich", table.concat(bosse, " ") == "10 20 30 35 40 45 50 55 60 65 70 75 80 85 90 95 100 105 110 115 120" and #W.bosse(75) == 2 and #W.bosse(50) == 1, table.concat(bosse, " "))
	local lebenVor, waechst = 0, W.bossLeben("koenig", 10, 1) < W.bossLeben("koenig", 20, 1)
	for r = 30, 140 do
		local x = W.bossLeben("saege", r, 1) / (if #W.bosse(r) > 1 then 0.7 else 1) / (W.GROSS[r] or 1)
		if x <= lebenVor then waechst = false end
		lebenVor = x
	end
	pruefe("Bosse haben mit jeder Welle mehr Leben, der in Welle 10 schlägt nicht einmal halb so fest zu wie der in Welle 30", waechst and Bosse.stufe(10) < 0.5 * Bosse.stufe(30))
	local mischung = true
	for _, b in W.BLOCK do
		local s = 0
		for art, a in b.mix do
			s += a
			if W.art(art) == nil or a <= 0 then mischung = false end
		end
		if s >= 0.9 then mischung = false end
	end
	pruefe("Mischung: In jedem Block bleiben mindestens 10 % einfache Schlurfer", mischung and #W.BLOCK == 10)
	math.randomseed(7)
	local gesehen: { [number]: { [number]: boolean } } = {}
	for r = 1, 100 do
		gesehen[r] = {}
		for _ = 1, 400 do gesehen[r][W.wahl(r, math.random(), nil)] = true end
	end
	pruefe("Neue Arten kommen erst nach und nach: Welle 1 nur Schlurfer, bis 30 nur bekannte, ab 31 Schildträger, 41 Flitzer, 51 Kettenzünder, 61 Flicker",
		next(gesehen[1], next(gesehen[1])) == nil and not (gesehen[30][5] or gesehen[30][6] or gesehen[30][7] or gesehen[30][8]) and gesehen[31][5] and not gesehen[31][6] and gesehen[41][6] and gesehen[51][7] and gesehen[61][8])
	-- Neue Arten kommen als Treppe: erst wenige, nach fünf Wellen alle
	local function anteil(r: number, art: number): number
		local n = 0
		for i = 1, 2000 do if W.wahl(r, (i - 0.5) / 2000, nil) == art then n += 1 end end
		return n / 2000
	end
	local treppe = {}
	for block, art in W.NEUE_ART do
		local ab, voll = (block - 1) * 10 + 1, W.BLOCK[block].mix[art]
		if not (W.NEU[ab] and anteil(ab, art) > 0 and anteil(ab, art) <= 0.4 * voll and math.abs(anteil(ab + 5, art) - voll) < 0.01 and anteil(ab + 3, art) > anteil(ab, art)) then table.insert(treppe, art .. ": " .. anteil(ab, art)) end
	end
	pruefe("Neue Arten kommen als Treppe, nicht als Wand: in Welle 31 höchstens 9 % Schildträger, in Welle 36 alle 22 % (Flitzer, Kettenzünder, Flicker genauso)", #treppe == 0 and anteil(31, 5) <= 0.09 and math.abs(anteil(36, 5) - 0.22) < 0.01, table.concat(treppe, " "))
	pruefe("Bis Welle 25 entspannt: höchstens 18 Zombies zugleich (halbes Leben), ein Hieb kostet allein weniger als ein Zehntel des Lebens; ab 31 geht es deutlich bergauf",
		W.werte(25, 1).zugleich <= 18 and W.werte(25, 1).hieb <= 9 and W.werte(35, 1).hieb >= 1.6 * W.werte(25, 1).hieb and W.werte(35, 1).zugleich == 24, string.format("%d zugleich, Hieb %.1f", W.werte(25, 1).zugleich, W.werte(25, 1).hieb))
	local ruhig = {}
	for r = 11, 101 do
		if W.besonders(r) ~= "atem" then continue end
		for _, np in { 1, 4, 8 } do
			local a, v, n = W.werte(r, np), W.werte(r - 1, np), W.werte(r + 1, np)
			if a.zugleich > 0.7 * n.zugleich or a.hieb > 0.85 * n.hieb or a.hieb >= v.hieb or a.zahl > 0.8 * W.werte(r + 2, np).zahl then table.insert(ruhig, r .. "/" .. np) end
		end
	end
	pruefe("Die ruhige Welle nach einem Boss ist wirklich ruhig: weniger Zombies, höchstens 70 % zugleich, schwächere Hiebe (1, 4 und 8 Spieler)", #ruhig == 0, table.concat(ruhig, " "))
	pruefe("Bonus-Welle: 7, 17, 27 … bringen nur Krabbler mit doppelten Punkten, nach einem Boss kommt eine ruhige Welle",
		W.werte(17, 1).punkteMal == 2 and W.wahl(17, 0.99, "regen") == 2 and W.besonders(31) == "atem" and W.werte(31, 1).zahl < W.werte(33, 1).zahl)
	pruefe("Pausen: anfangs kurz, vor einem Boss am längsten", W.pause(2) <= 6 and W.pause(10) >= 12 and W.pause(30) >= 12 and W.pause(12) < W.pause(10))
	local vor, startgeld = 0, true
	for r = 1, 100 do
		local g = W.startgeld(r)
		if g < vor then startgeld = false end
		vor = g
	end
	pruefe("Startgeld für Späte wächst mit der Welle (Welle 1: 500)", startgeld and W.startgeld(1) == 500 and W.startgeld(30) > 15000, W.startgeld(30))
end

-- ---------- 2) Laden: Preise ----------
do
	local gut = true
	for _, w in L.WAREN do
		local v = 0
		for s = 1, w.max do
			local p = L.preis(w.id, s)
			if not p or p <= v or p % 50 ~= 0 then gut = false end
			v = p or v
		end
		if L.preis(w.id, w.max + 1) ~= nil or L.preis(w.id, 0) ~= nil then gut = false end
	end
	pruefe("Laden: Jede Stufe kostet mehr als die vorige, über die letzte hinaus gibt es keinen Preis", gut and L.preis("quatsch", 1) == nil)
	-- Geld bleibt bis Welle 100 sinnvoll: Was man allein bis dahin verdient, reicht nicht für alles
	local alles = 0
	for _, w in L.WAREN do for s = 1, w.max do alles += L.preis(w.id, s) :: number end end
	pruefe("Laden: Alles zusammen kostet mehr, als man allein bis Welle 100 verdient", alles > W.startgeld(100) / 0.75, alles .. " gegen " .. math.floor(W.startgeld(100) / 0.75))
end

-- ---------- 2b) Ziele in Kurzform: schnelle Rechnung (tools/zombies-rechnen.luau), feste Saaten ----------
do
	local rechnen = ZM_RECHNEN(W, R, D, L, holen("server/Bosse"))
	local function laeufe(art: string, zahl: number, np: number): ({ number }, any)
		local l, infos = {}, {}
		for i = 1, zahl do
			local r, _, info = rechnen(art, np, 105, 1000 + i)
			table.insert(l, r)
			table.insert(infos, info)
		end
		return l, infos
	end
	local function ueber(l: { number }, w: number): number
		local x = 0
		for _, r in l do if r > w then x += 1 end end
		return x
	end
	local anf = laeufe("anf", 10, 1)
	pruefe("Ziel: Ein Anfänger allein übersteht Welle 10 in mindestens 9 von 10 Matches", ueber(anf, 10) >= 9, table.concat(anf, " "))
	local normal, infos = laeufe("normal", 5, 1)
	pruefe("Ziel: Ein normaler Spieler allein übersteht Welle 25 in mindestens 4 von 5 und Welle 30 in mindestens 3 von 5 Matches, aber keine 60", ueber(normal, 25) >= 4 and ueber(normal, 30) >= 3 and ueber(normal, 59) == 0, table.concat(normal, " "))
	local zeit, lang = 0, 0
	for _, info in infos do
		zeit = math.max(zeit, if info[30] then info[30].zeit / 60 else 0)
		for r = 1, 24 do lang = math.max(lang, if info[r] then info[r].sek else 0) end
	end
	pruefe("Ziel: Welle 30 ist nach 12 bis 22 Minuten geschafft, bis Welle 24 dauert keine länger als eine Minute", zeit >= 12 and zeit <= 22 and lang <= 60, string.format("%.0f min, längste %.0f s", zeit, lang))
	local gut = laeufe("gut", 3, 1)
	pruefe("Ziel: Ein guter Spieler allein kommt auf 40 bis 65, Welle 100 schafft er nicht", ueber(gut, 39) == 3 and ueber(gut, 65) == 0, table.concat(gut, " "))
	local vier = laeufe("mix", 2, 4)
	pruefe("Ziel: Eine gemischte Vierergruppe übersteht Welle 25, aber nicht 100", ueber(vier, 25) == 2 and ueber(vier, 100) == 0, table.concat(vier, " "))
end

local ich = dazu("Eins", 4001, true)
skript("client/Main", cl)
M.lauf(0.5)
local Gui, Zb = geladen["client/Gui"], geladen["client/Zmbild"]
local function ruhe()
	for _, k in Kampf.liste do if k.spieler then k.stillSek = 0 end end
end
local function lauf(sek: number, jeBild: (() -> ())?)
	M.lauf(sek, function()
		ruhe()
		if jeBild then jeBild() end
	end)
end
local function bis(b: () -> any, hoechstens: number, jeBild: (() -> ())?): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.03, jeBild)
	end
	return true
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
end
local function zombies(): { any }
	local l = {}
	for _, k in Kampf.liste do if k.zombie and k.lebt then table.insert(l, k) end end
	return l
end
local function stark() for _, k in Kampf.liste do if k.spieler and k.lebt then k.hp = math.max(k.hp, k.maxHp) end end end
local function k1(): any return Kampf.von(ich) end
local function raeumen()
	stark()
	for _, z in zombies() do Kampf.tot(z, k1(), false, false) end
end
local function weg_mit_zombies() for _, z in zombies() do Kampf.entfernen(z) end end
-- Bis zur Pause nach dieser Welle bzw. in Welle r hinein, ohne dass jemand fällt
local function bisWelle(r: number): boolean
	return bis(function() return stand[ich].runde >= r and Zm.zustand.laeuft end, 60 * r, function()
		raeumen()
		if not Zm.zustand.laeuft then for _, sp in Sp:GetPlayers() do tun(sp, "zmKauf", "bereit") end end
	end)
end
local function pause(): boolean return bis(function() return stand[ich].zm and stand[ich].zm.pause ~= nil end, 120, raeumen) end

-- ---------- 3) Allein: Wellen, Laden, Akkus ----------
abschnitt("Allein", function()
	pruefe("Zombies beginnen, Welle 1 nach wenigen Sekunden", bis(function() return stand[ich].phase == "spiel" and stand[ich].runde == 1 end, 90), stand[ich].phase)
	k1().k += 0
	pruefe("Drei Ersatz-Akkus zum Start, 500 Punkte, keine Verstärkung", stand[ich].zm.akkus == 3 and k1().punkte == 500 and next(stand[ich].zm.stufen) == nil)
	-- Kaufen geht nicht ohne Geld, nicht mit Unsinn
	k1().punkte = 100
	holen("shared/ZmWaren").MENUE_NUR_PAUSE = false -- [B] Hier geht es um Preise und Stufen; dass der Laden im Menü während der Welle zu ist, prüft tests/zmkauf.sh
	for _, x in { "kraft", "quatsch", "repar", {}, 0 / 0, -5, 1e9, "" } :: { any } do tun(ich, "zmKauf", x) end
	pruefe("Laden: ohne Geld und mit Unsinn passiert nichts", k1().punkte == 100 and next(k1().zmStufen) == nil)
	k1().punkte = 20000
	local vor = k1().punkte
	tun(ich, "zmKauf", "kraft")
	tun(ich, "zmKauf", "kraft")
	tun(ich, "zmKauf", "panzer")
	local mag = k1().werte.mag
	tun(ich, "zmKauf", "magazin")
	local kostet = L.preis("kraft", 1) + L.preis("kraft", 2) + L.preis("panzer", 1) + L.preis("magazin", 1)
	pruefe("Laden: Stufen und Preise stimmen, „ausgegeben“ zählt mit", vor - k1().punkte == kostet and k1().ausgegeben == kostet and k1().zmStufen.kraft == 2 and k1().maxHp == 120 and k1().hp == 120 and k1().hum.MaxHealth == 120, vor - k1().punkte)
	pruefe("Laden: größeres Magazin, Schaden und Feuerrate der Waffe bleiben", k1().werte.mag > mag and k1().werte.dmg == R.waffe(k1().wi).dmg and k1().werte.rate == R.waffe(k1().wi).rate, mag .. " → " .. k1().werte.mag)
	bis(function() return #zombies() > 0 end, 15, stark)
	local z = zombies()[1]
	z.schutzBis = 0
	z.hp, z.maxHp = 1000, 1000
	Kampf.schaden(z, 10, k1(), false, z.wurzel.Position, {})
	pruefe("Verstärkung: Mit zwei Stufen trifft jeder Schuss 60 % härter", math.abs(1000 - z.hp - 10 * L.kraft(2)) < 1e-6 and math.abs(L.kraft(2) - 1.6) < 1e-9, 1000 - z.hp)
	k1().hp = 30
	local p = k1().punkte
	tun(ich, "zmKauf", "repar")
	pruefe("Reparatur: volles Leben für " .. L.reparatur(1) .. " Punkte, wer heil ist, zahlt nichts", k1().hp == 120 and p - k1().punkte == L.reparatur(1) and (function()
		tun(ich, "zmKauf", "repar")
		return p - k1().punkte == L.reparatur(1)
	end)())
	-- Menü: Der Laden zeigt die Stufen und bleibt nach dem Kauf offen
	Gui.menu(true, "zmshop")
	lauf(1.2, stark)
	local function texte(): string
		local l = {}
		for _, o in ich.PlayerGui:FindFirstChild("Blechduell"):FindFirstChild("Menue"):GetDescendants() do
			if o.ClassName == "TextLabel" or o.ClassName == "TextButton" then table.insert(l, o.Text) end
		end
		return table.concat(l, "|")
	end
	local t = texte()
	pruefe("Laden im Menü: Verstärken mit Stufe, Panzerung, Munition, Reparatur und die Waffen", string.find(t, "Waffe verstärken (Stufe 2)", 1, true) and string.find(t, "Panzerung (Stufe 1)", 1, true) and string.find(t, "Mehr Munition (Stufe 1)", 1, true) and string.find(t, "Reparatur", 1, true) and string.find(t, "AK%-47") ~= nil, t)
	tun(ich, "zmKauf", "kraft")
	lauf(1.2, stark)
	pruefe("Laden im Menü: Nach dem Kauf steht Stufe 3 da, das Menü bleibt offen", Gui.menuOffen and string.find(texte(), "Waffe verstärken (Stufe 3)", 1, true) ~= nil)
	Gui.menu(false)
	-- Offener Laden: Eine Kaufmeldung läge nur auf den Reitern, die Zeile leuchtet auf. Eine Absage sieht man trotzdem
	local hier = 0
	local meldungAlt = Gui.meldung
	Gui.meldung = function(...) hier += 1 return meldungAlt(...) end
	k1().punkte = 5000
	Gui.menu(true, "zmshop")
	lauf(1.2, stark)
	hier = 0
	tun(ich, "zmKauf", "panzer")
	lauf(0.3, stark)
	local menue = ich.PlayerGui:FindFirstChild("Blechduell"):FindFirstChild("Menue")
	local leuchtet = menue:FindFirstChild("Gekauft", true) ~= nil
	local beiKauf = hier
	k1().punkte = 0
	tun(ich, "zmKauf", "panzer")
	lauf(0.1, stark)
	pruefe("Laden: Nach einem Kauf bei offenem Laden leuchtet die Zeile auf, statt dass eine Meldung die Reiter verdeckt; „Zu wenig Punkte“ kommt weiterhin", beiKauf == 0 and leuchtet and hier == 1, beiKauf .. " / " .. tostring(leuchtet) .. " / " .. hier)
	-- wenig Leben: Reparatur steht oben
	local function platzVon(name: string): number
		for _, o in menue:GetDescendants() do
			if o.ClassName == "TextLabel" and o.Name == "Titel" and string.sub(o.Text, 1, #name) == name then return o.Parent.LayoutOrder end
		end
		return -1
	end
	lauf(1.2, stark)
	local unten = platzVon("Reparatur") > platzVon("Mehr Munition")
	k1().hum.Health = k1().maxHp * 0.3
	k1().hp = k1().maxHp * 0.3
	lauf(1.1, function() k1().hp = k1().maxHp * 0.3 k1().hum.Health = k1().hp end)
	pruefe("Laden: Mit weniger als der halben Kraft steht die Reparatur ganz oben, sonst unter den Verstärkungen", unten and platzVon("Reparatur") >= 0 and platzVon("Reparatur") < platzVon("Waffe verstärken"), platzVon("Reparatur") .. " / " .. platzVon("Waffe verstärken"))
	k1().hp = k1().maxHp
	k1().hum.Health = k1().maxHp
	Gui.menu(false)
	Gui.meldung = meldungAlt
	k1().zmStufen.panzer, k1().maxHp, k1().hp = 1, 120, 120
	-- Pause: Knopf BEREIT
	k1().letzterSchuss = M.jetzt()
	pause()
	k1().hp = k1().maxHp
	lauf(1.1, stark)
	local karte = ich.PlayerGui:FindFirstChild("Zmkarte"):FindFirstChild("Karte")
	pruefe("Zwischen den Wellen: Karte mit Uhr und Knopf BEREIT", karte.Visible and Zb.kannBereit() and string.find(karte:FindFirstChild("Zeit").Text, "Nächste Welle in", 1, true) ~= nil and string.find(karte:FindFirstChild("Bereit").Text, "Bereit", 1, true) ~= nil, karte:FindFirstChild("Zeit").Text)
	-- SHOP daneben; wer noch nichts gekauft hat und es sich leisten kann, wird darauf hingewiesen
	local shop, info = karte:FindFirstChild("Laden"), karte:FindFirstChild("Info")
	local ruhigInfo = info.Text
	local stufenAlt = k1().zmStufen
	k1().zmStufen, k1().punkte = {}, 600
	lauf(1.1, stark)
	local wirbt = info.Text
	k1().zmStufen = stufenAlt
	shop.Activated:Fire()
	lauf(0.1, stark)
	local offen, verdeckt = Gui.menuOffen and Gui.reiter == "zmshop", karte.Visible
	Gui.menu(false)
	pruefe("Zwischen den Wellen: Knopf SHOP öffnet den Laden (die Karte macht Platz), wer noch nichts gekauft hat, liest „Du kannst deine Waffe verstärken!“", offen and not verdeckt and wirbt == "Du kannst deine Waffe verstärken!" and ruhigInfo ~= wirbt, tostring(offen) .. " " .. tostring(verdeckt) .. " " .. wirbt)
	local ab = M.jetzt()
	Zb.bereitDruck()
	bis(function() return Zm.zustand.laeuft end, 20, stark)
	pruefe("BEREIT: Die nächste Welle kommt nach höchstens 2 Sekunden", M.jetzt() - ab <= 2.1, string.format("%.1f s", M.jetzt() - ab))
	lauf(1.1, stark)
	pruefe("In der Welle ist die Karte weg", not karte.Visible and not Zb.kannBereit())
	-- Akku: fällt er, steht er an derselben Stelle wieder auf
	bis(function() return #zombies() > 1 end, 15, stark)
	local ort = k1().wurzel.Position
	zombies()[1].wurzel.CFrame = M.CFrame.new(ort + V3.new(4, 0, 0))
	Kampf.tot(k1(), zombies()[1], false, true)
	ab = M.jetzt()
	local ausgeharrt = bis(function() return k1().lebt end, 6)
	pruefe("Ersatz-Akku: Wer allein fällt, steht nach gut einer Sekunde an derselben Stelle wieder auf", ausgeharrt and M.jetzt() - ab < 2 and (k1().wurzel.Position - ort).Magnitude < 4 and stand[ich].phase == "spiel", string.format("%.1f s", M.jetzt() - ab))
	k1().schutzBis = math.max(k1().schutzBis, 0)
	local hp = k1().hp
	Kampf.schaden(k1(), 50, zombies()[1], false)
	pruefe("Ersatz-Akku: danach drei Sekunden Schutz, die Zombies werden weggeschoben", k1().hp == hp and effekt("zmAkku", ab) ~= nil)
	lauf(1.2, stark)
	pruefe("Ersatz-Akku: Die Anzeige zählt mit", stand[ich].zm.akkus == 2, stand[ich].zm.akkus)
	pruefe("Ersatz-Akku: Verstärkungen und Punkte bleiben", k1().zmStufen.kraft == 3 and k1().maxHp == 120)
	-- Heil nach der Welle
	k1().letzterSchuss = M.jetzt()
	k1().hp = 40
	for _, x in zombies() do Kampf.tot(x, k1(), false, false) end
	bis(function() return not Zm.zustand.laeuft end, 60, function() for _, x in zombies() do Kampf.tot(x, k1(), false, false) end end)
	pruefe("Nach der Welle ist man wieder ganz heil und bekommt den Bonus", k1().hp == k1().maxHp)
	-- nicht geschossen: Die Welle zählt nicht
	local w = k1().wellen
	bis(function() return Zm.zustand.laeuft end, 20)
	bis(function() return not Zm.zustand.laeuft end, 60, function() stark() weg_mit_zombies() end)
	pruefe("Wer eine Welle lang nicht schießt, bekommt sie nicht gutgeschrieben", k1().wellen == w and w >= 1, k1().wellen .. " statt " .. w)
end)

-- ---------- 3b) Wo und wie Zombies entstehen ----------
abschnitt("Entstehen", function()
	-- (Karte „Sperrwerk“: Zombies kommen nur aus den Einstiegen offener Räume, gemessen wird zu Fuß)
	local Weg = holen("server/ZmWege")
	local zuNah, nahSumme, freiSumme = 0, 0, 0
	local offene = Weg.offene()
	for i = 1, 300 do
		local p = Weg.irgendwo(offene[i % #offene + 1])
		local q, frei = Weg.einstieg({ p }, Zm.ABSTAND, Zm.NAEHE), Weg.einstieg({ p }, Zm.ABSTAND, 1e6)
		if (q - p).Magnitude < 15 or Weg.entfernung(p, q) < 15 then zuNah += 1 end
		nahSumme += Weg.entfernung(p, q)
		freiSumme += Weg.entfernung(p, frei)
	end
	pruefe("Entstehen: Zombies steigen nie näher als 15 Studs vom nächsten Spieler ein, in den ersten neun Wellen im Mittel höchstens 50 Studs weit weg (zu Fuß)", zuNah == 0 and nahSumme / 300 <= 50 and nahSumme <= freiSumme, string.format("%d zu nah, im Mittel %.0f statt %.0f Studs", zuNah, nahSumme / 300, freiSumme / 300))
	bis(function() return Zm.zustand.laeuft end, 20, stark)
	weg_mit_zombies()
	-- im laufenden Spiel: 200 Zombies, während jemand am Rand steht
	local heim, rand = k1().wurzel.CFrame, Karten.randpunkt()
	local gesehen, da, naechster = {}, 0, math.huge
	k1().wurzel.CFrame = M.CFrame.new(rand)
	weg_mit_zombies()
	bis(function()
		stark()
		k1().stillSek = 0
		k1().wurzel.CFrame = M.CFrame.new(rand)
		if da < 200 then ZZ.zmOffen = math.max(ZZ.zmOffen, 5) end
		for _, z in zombies() do
			if not gesehen[z] then
				gesehen[z] = true
				da += 1
				naechster = math.min(naechster, V3.new(z.wurzel.Position.X - rand.X, 0, z.wurzel.Position.Z - rand.Z).Magnitude)
			end
		end
		weg_mit_zombies()
		return da >= 200
	end, 120)
	k1().wurzel.CFrame = heim
	pruefe("Entstehen im Spiel: Unter 200 Zombies taucht keiner näher als 14 Studs bei jemandem auf, der am Rand steht", da >= 200 and naechster >= 14, string.format("%d Zombies, der nächste %.0f Studs entfernt", da, naechster))
	k1().schutzBis, k1().schutzFest, k1().hp = 0, 0, k1().maxHp
	local ab = M.jetzt()
	local z = Zm.dazu(1, k1().wurzel.Position + V3.new(3, 0, 0))
	local hieb: number? = nil
	bis(function()
		if not hieb and k1().hp < k1().maxHp then hieb = M.jetzt() - ab end
		return hieb ~= nil
	end, 4)
	pruefe("Entstehen: Wer sich noch aus dem Boden gräbt, schlägt nicht zu – der erste Hieb kommt frühestens nach 1,5 Sekunden", hieb ~= nil and (hieb :: number) >= 1.45 and (hieb :: number) < 3, tostring(hieb))
	Kampf.entfernen(z)
	-- Eingekreist von acht: höchstens ein Hieb je GNADE-Zeit
	local function einkreisen(gnade: number): number
		weg_mit_zombies()
		local zugleich = Zm.zustand.werte.zugleich
		Zm.zustand.werte.zugleich, ZZ.zmOffen = 0, 5 -- keine weiteren
		Kampf.zmGnade = gnade
		k1().maxHp, k1().hp, k1().hiebAb = 1e6, 1e6, 0
		for i = 1, 8 do
			local n = Zm.dazu(1, k1().wurzel.Position + V3.new(math.cos(i * 0.785) * 3, 0, math.sin(i * 0.785) * 3))
			n.hieb = 1
		end
		local ab2 = M.jetzt()
		M.lauf(1.6, function() k1().stillSek = 0 end)
		local vor = k1().hp
		M.lauf(4, function() k1().stillSek = 0 end)
		weg_mit_zombies()
		Zm.zustand.werte.zugleich = zugleich
		return (vor - k1().hp) / (M.jetzt() - ab2 - 1.6)
	end
	local mit, ohne = einkreisen(W.werte(20, 1).gnade), einkreisen(0)
	k1().maxHp, k1().hp = 120, 120
	pruefe("Eingekreist: Bis Welle 25 treffen einen höchstens 2,5 Hiebe je Sekunde, egal wie viele Zombies um einen stehen; ab Welle 60 gilt das nicht mehr", mit > 1 and mit <= 2.6 and ohne > 2 * mit and W.werte(60, 1).gnade == 0 and W.werte(45, 1).gnade > 0, string.format("%.1f mit, %.1f ohne", mit, ohne))
	stark()
end)

-- ---------- 4) Neue Arten ----------
abschnitt("Arten", function()
	bis(function() return Zm.zustand.laeuft end, 20, stark)
	stark()
	local ort = k1().wurzel.Position
	local function stelle(art: any, weg: any): any
		local z = Zm.dazu(art, ort + weg)
		z.schutzBis = 0
		z.maxHp, z.hp = 1000, 1000
		return z
	end
	weg_mit_zombies()
	k1().zmStufen.kraft = 0
	-- Schild: von vorn ein Viertel, Kopf und Rücken voll
	local z = stelle(5, V3.new(0, 0, -12))
	z.figur:PivotTo(z.figur:GetPivot())
	local schild = z.figur:FindFirstChild("Schild")
	local davor = if schild then (schild.CFrame.Position - z.wurzel.Position):Dot(z.wurzel.CFrame.LookVector) else -1
	local function treffer(kopf: boolean, blick: any): number
		z.hp = 1000
		z.wurzel.CFrame = M.CFrame.lookAt(z.wurzel.Position, z.wurzel.Position + blick)
		Kampf.schaden(z, 100, k1(), kopf, z.wurzel.Position, { fx = true })
		return 1000 - z.hp
	end
	local vorn, hinten, kopf = treffer(false, V3.new(0, 0, 1)), treffer(false, V3.new(0, 0, -1)), treffer(true, V3.new(0, 0, 1))
	pruefe("Schildträger: von vorn hält der Schild zwei Drittel ab, Kopf und Rücken treffen voll", math.abs(vorn - 35) < 1e-6 and hinten == 100 and kopf == 100, vorn .. " " .. hinten .. " " .. kopf)
	pruefe("Schildträger: sichtbarer Schild vor dem Leib, den Schüsse treffen", schild ~= nil and schild.CanQuery == true and davor > 0.5, davor)
	weg_mit_zombies()
	-- Zünder: Warnkreis, dann Knall; wer drin steht, wird getroffen, wer weg ist, nicht
	local function zuenden(weglaufen: boolean): (number, number, number)
		weg_mit_zombies()
		k1().hp, k1().schutzBis, k1().schutzFest = k1().maxHp, 0, 0
		k1().wurzel.CFrame = M.CFrame.new(ort)
		local b = stelle(4, V3.new(0, 0, -3.5))
		local ab = M.jetzt()
		local warn: any = nil
		bis(function() warn = effekt("zmZuend", ab) return warn ~= nil end, 3)
		local tw = M.jetzt()
		bis(function() return not b.lebt end, 3, function() -- er läuft los, so schnell wie jeder (16,9 Studs je Sekunde)
			k1().hum.WalkSpeed = 16.9
			k1().hum:Move(if weglaufen then V3.new(0, 0, 1) else V3.new())
		end)
		k1().hum:Move(V3.new())
		return k1().maxHp - k1().hp, M.jetzt() - tw, warn and warn.b.r or 0
	end
	local drin, dauer, r = zuenden(false)
	local draussen = zuenden(true)
	pruefe("Zünder: erst ein Kreis am Boden, nach rund 0,75 s der Knall; wer darin bleibt, wird getroffen, wer wegläuft, nicht", drin > 0 and draussen == 0 and dauer >= 0.6 and dauer <= 1 and r == Zm.ZUENDER.r, string.format("%.0f / %.0f Schaden nach %.2f s", drin, draussen, dauer))
	k1().wurzel.CFrame = M.CFrame.new(ort)
	pruefe("Zünder: Der Schaden wächst mit der Welle, aber in Welle 10 überlebt man drei", W.werte(10, 1).hieb * Zm.ZUENDER.mal * 3 < 100)
	-- Kettenzünder: einer zündet den nächsten
	weg_mit_zombies()
	local a, b = stelle(7, V3.new(20, 0, 0)), stelle(7, V3.new(24, 0, 0))
	a.hp, a.maxHp, b.hp, b.maxHp = 10, 100, 50, 100
	-- in einer Richtung, in der keine Wand dazwischen steht
	local r1 = V3.new(1, 0, 0)
	for _, d in { V3.new(1, 0, 0), V3.new(-1, 0, 0), V3.new(0, 0, 1), V3.new(0, 0, -1), V3.new(0.7, 0, 0.7), V3.new(-0.7, 0, 0.7) } do
		if not workspace:Raycast(ort, d * 20, Karten.strahlKarte()) then r1 = d break end
	end
	a.wurzel.CFrame, b.wurzel.CFrame = M.CFrame.new(ort + r1 * 13), M.CFrame.new(ort + r1 * 17)
	local k0 = k1().k
	Kampf.schaden(a, 20, k1(), false, a.wurzel.Position, {})
	bis(function() return not b.lebt end, 3, stark)
	pruefe("Kettenzünder: Fällt einer, reißt sein Knall den nächsten mit, beide zählen für den Schützen", not a.lebt and not b.lebt and k1().k == k0 + 2, k1().k - k0)
	-- Flicker repariert
	lauf(1.5, stark) -- der letzte Knall ist vorbei
	weg_mit_zombies()
	local f, v = stelle(8, V3.new(40, 0, 0)), stelle(1, V3.new(44, 0, 0))
	v.hp = 500
	lauf(1, stark)
	pruefe("Flicker: repariert die Zombies um sich, sichtbar als grüne Welle", v.hp == 620 and effekt("zmPuls") ~= nil, v.hp)
	Kampf.tot(f, k1(), false, false)
	lauf(4, stark)
	pruefe("Flicker: Ist er weg, repariert niemand mehr", v.hp <= 620, v.hp)
	weg_mit_zombies()
	-- Umriss: höchstens so viele Teile wie der größte alte Zombie
	local zuviel = {}
	for art = 5, 8 do
		local x = stelle(art, V3.new(30, 0, 8 * art - 40))
		local n = 0
		for _, o in x.figur:GetDescendants() do if o:IsA("BasePart") then n += 1 end end
		if n > 60 then table.insert(zuviel, art .. ": " .. n) end
	end
	pruefe("Neue Arten: höchstens 60 Teile je Figur", #zuviel == 0, table.concat(zuviel, ", "))
	weg_mit_zombies()
end)

-- ---------- 5) Boss, Meilenstein, spät dazu, gehen ----------
abschnitt("Boss und Mitspieler", function()
	k1().zmStufen.kraft = 0
	local coins, erf = Spielstand.von(ich).coins, Spielstand.von(ich).ach.zmBest_10
	bis(function() return Zm.zustand.runde >= 10 and Zm.zustand.laeuft end, 400, function()
		if Zm.zustand.runde < 10 then
			k1().letzterSchuss = M.jetzt()
			raeumen()
		else
			stark()
		end
		if not Zm.zustand.laeuft then tun(ich, "zmKauf", "bereit") end
	end)
	bis(function() return workspace:GetAttribute("BossName") ~= nil end, 10, stark)
	local name, max = workspace:GetAttribute("BossName"), workspace:GetAttribute("BossMax")
	pruefe("Welle 10: Der Boss kommt mit Balken (Name, Leben)", type(name) == "string" and type(max) == "number" and max >= 100, tostring(name) .. " " .. tostring(max))
	k1().wellen = 9
	local punkte, akkus = k1().punkte, Zm.zustand.akkus
	k1().letzterSchuss = M.jetzt()
	bis(function() return not Zm.zustand.laeuft end, 90, raeumen)
	pruefe("Boss besiegt: 1.000 Punkte für alle, +1 Ersatz-Akku, der Balken ist weg", k1().punkte >= punkte + 1000 and Zm.zustand.akkus == math.min(3, akkus + 1) and workspace:GetAttribute("BossName") == nil, k1().punkte - punkte)
	local m = effekt("zmMeile")
	pruefe("Meilenstein Welle 10: kleine Feier mit der Belohnung", m ~= nil and m.b.r == 10 and (erf or m.b.lohn ~= nil) and coins == Spielstand.von(ich).coins, m and tostring(m.b.lohn))
	-- Zweiter kommt dazu, mitten in Welle 11
	bis(function() return Zm.zustand.laeuft end, 20, stark)
	local zwei = dazu("Zwei", 4002)
	lauf(0.5, stark)
	local k2 = Kampf.von(zwei)
	pruefe("Wer in Welle 11 dazukommt, hat Startgeld für den Laden und wartet höchstens 30 s", k2 ~= nil and k2.punkte == W.startgeld(11) and k2.ausgegeben == 500 - W.startgeld(11) and not k2.lebt, k2 and k2.punkte)
	pruefe("Er steht nach höchstens 31 s", bis(function() return k2.lebt end, 31, stark))
	pruefe("Zu zweit: mehr Zombies in der nächsten Welle, höchstens 28 zugleich", W.werte(12, 2).zahl > W.werte(12, 1).zahl and W.werte(40, 2).zugleich <= 28)
	-- Einer fällt, der andere steht: kein Akku
	local vor = Zm.zustand.akkus
	Kampf.tot(k2, nil, false, false)
	lauf(3, stark)
	pruefe("Zu zweit: Solange noch einer steht, bleibt der Akku im Vorrat", Zm.zustand.akkus == vor and not k2.lebt)
	Kampf.tot(k1(), nil, false, false)
	bis(function() return k1().lebt end, 4)
	pruefe("Fallen alle, steht der Letzte mit einem Akku auf", Zm.zustand.akkus == vor - 1 and k1().lebt and stand[ich].phase == "spiel")
	bis(function() return k2.lebt end, 40, stark)
	-- Team-Hilfe: Der Schwache wird aufgefüllt, der Reiche nicht; als Leistung zählt das Geschenkte nicht
	bis(function() return not Zm.zustand.laeuft end, 90, raeumen) -- in Welle 11 kam er mittendrin dazu
	bis(function() return Zm.zustand.laeuft end, 30, stark)
	k2.punkte, k2.ausgegeben, k2.zmGeschenkt = 300, 0, 0
	k1().punkte, k1().ausgegeben, k1().zmGeschenkt = 90000, 0, 0
	k2.letzterSchuss, k1().letzterSchuss = M.jetzt(), M.jetzt()
	table.clear(meldungen)
	local welle = Zm.zustand.runde
	bis(function() return not Zm.zustand.laeuft end, 90, function() stark() weg_mit_zombies() end)
	local soll = W.startgeld(welle + 1)
	pruefe("Team-Hilfe: Wer zu zweit mitkämpft und zurückliegt, hat nach der Welle so viel wie ein Neuer; der Reiche bekommt nichts, und als Leistung zählt es nicht", k2.punkte <= soll and k2.punkte > soll - 60 and k2.punkte + k2.ausgegeben == 300 + W.bonus(welle) and gemeldet(zwei, "Team-Hilfe: +")
		and k1().punkte == 90000 + W.bonus(welle) and not gemeldet(ich, "Team-Hilfe"), k2.punkte .. " gegen " .. soll)
	bis(function() return Zm.zustand.laeuft end, 30, stark)
	-- In der Lobby gewartet und zurück: Der Bestwert von vorher ist noch bekannt
	Spielstand.von(zwei).st.zmBest = 60
	k2.zmBestVor, k2.wellen = 60, 4
	bis(function() return Kampf.von(zwei) == nil end, 10, function() stark() if Kampf.von(zwei) then Kampf.von(zwei).stillSek = 1e12 end end)
	lauf(3, stark)
	local f = zwei.Character
	if f then f:PivotTo(f.PrimaryPart.CFrame * M.CFrame.new(0, 0, 9)) end
	bis(function() return Kampf.von(zwei) ~= nil end, 12, stark)
	k2 = Kampf.von(zwei)
	lauf(1.2, stark)
	pruefe("Zurück aus der Warte-Lobby: kein falscher „neuer Bestwert“, und das geschenkte Geld bleibt vermerkt", k2 ~= nil and k2.wellen == 4 and k2.zmBestVor == 60 and stand[zwei].zm.neu == false and (k2.zmGeschenkt or 0) > 0, k2 and tostring(k2.zmBestVor))
	bis(function() return k2.lebt end, 40, stark)
	-- Nur einer ist bereit: Es geht erst weiter, wenn beide es sind
	bis(function() return not Zm.zustand.laeuft end, 90, raeumen)
	tun(ich, "zmKauf", "bereit")
	lauf(2.5, stark)
	local wartet = not Zm.zustand.laeuft
	tun(zwei, "zmKauf", "bereit")
	pruefe("BEREIT zu zweit: Es geht erst los, wenn beide bereit sind", wartet and bis(function() return Zm.zustand.laeuft end, 2.2, stark))
	-- Zwei geht: Punkte und Akkus sind egal, das Match läuft weiter und das Lager ist sauber
	weg(zwei)
	lauf(2.2, stark)
	pruefe("Geht einer, läuft es weiter, und sein BEREIT zählt nicht mehr mit", stand[ich].phase == "spiel" and stand[ich].zm.menschen == 1, tostring(stand[ich].phase) .. " " .. tostring(stand[ich].zm and stand[ich].zm.menschen))
	-- Gehen und Wiederkommen im selben Match: Er macht mit seinen Sachen weiter. Neues Startgeld gäbe es sonst beliebig oft (für Türen ausgeben, gehen, wiederkommen)
	local drei = dazu("Drei", 4003)
	lauf(0.5, stark)
	local a = Kampf.von(drei)
	local start = a.punkte
	a.punkte -= 700
	a.ausgegeben += 700
	a.zmStufen.kraft, a.zmStufen.panzer = 2, 1
	weg(drei)
	lauf(1, stark)
	drei = dazu("Drei", 4003)
	lauf(0.5, stark)
	local b = Kampf.von(drei)
	pruefe("Gehen und Wiederkommen bringt kein neues Startgeld, die gekauften Stufen sind noch da", b ~= nil and b ~= a and b.punkte == start - 700 and b.zmStufen.kraft == 2 and b.maxHp == L.leben(1) and start > 700, b and b.punkte .. " statt " .. start - 700)
	weg(drei)
	lauf(1, stark)
end)

-- ---------- 6) Lange Matches ----------
abschnitt("Lang", function()
	local ab = stand[ich].runde
	local function mass(): (number, number)
		collectgarbage("collect")
		return gcinfo(), #workspace:GetDescendants()
	end
	local meiste, falsch = 0, 0
	local function treiben()
		k1().letzterSchuss = M.jetzt()
		local l = zombies()
		meiste = math.max(meiste, #l)
		if #l > Zm.zustand.werte.zugleich + 5 then falsch += 1 end
		raeumen()
		if not Zm.zustand.laeuft then tun(ich, "zmKauf", "bereit") end
	end
	bis(function() return stand[ich].runde >= ab + 5 end, 900, treiben)
	local kb1, n1 = mass()
	bis(function() return stand[ich].runde >= ab + LANG_WELLEN end, 9000, treiben)
	local kb2, n2 = mass()
	pruefe("Langes Match: nach " .. LANG_WELLEN .. " weiteren Wellen kaum mehr Speicher und kaum mehr Teile in der Welt", stand[ich].runde >= ab + LANG_WELLEN and kb2 < kb1 * 1.15 and n2 < n1 + 150, string.format("Welle %d: %d → %d KB, %d → %d Dinge", stand[ich].runde, kb1, kb2, n1, n2))
	pruefe("Langes Match: nie mehr Zombies zugleich als erlaubt (dazu höchstens der Boss und seine Rufe)", falsch == 0 and meiste <= 29, meiste)
end)

-- ---------- 6b) Bosse im Match: zwei zugleich, Arme und Verstärkung ----------
abschnitt("Zwei Bosse und der Titan", function()
	local function bisBoss(r: number, zahl: number)
		bis(function() return not Zm.zustand.laeuft end, 200, raeumen)
		ZZ.runde = r - 1
		ZZ.zmPause = M.jetzt() + 1
		bis(function() return Zm.zustand.laeuft and #Zm.zustand.bosse == zahl end, 30, stark)
		lauf(1.2, stark)
	end
	table.clear(meldungen)
	bisBoss(75, 2)
	local s = stand[ich].boss
	local l = Zm.zustand.bosse
	pruefe("Welle 75: zwei verschiedene Bosse zugleich, beide mit eigenem Lebensbalken, die Ansage nennt beide", #l == 2 and l[1].art ~= l[2].art and s ~= nil and s.zahl == 2 and workspace:GetAttribute("BossName") == l[1].name and workspace:GetAttribute("Boss2Name") == l[2].name
		and gemeldet(ich, l[1].name .. " und " .. l[2].name), s and s.zahl)
	local gui = ich.PlayerGui:FindFirstChild("Boss")
	pruefe("Welle 75: Beide Balken sind auf dem Bildschirm zu sehen", gui ~= nil and gui.Enabled and gui:FindFirstChild("Karte").Visible and gui:FindFirstChild("Karte2").Visible)
	local erster, zweiter, punkte = l[1], l[2], k1().punkte
	Zm.zustand.akkus = 1
	Kampf.tot(erster, nil, false)
	lauf(0.1, stark)
	pruefe("Fällt einer, bleibt der Balken des anderen stehen; Belohnung und Akku gibt es für jeden einzeln", workspace:GetAttribute("BossName") == zweiter.name and workspace:GetAttribute("Boss2Name") == nil and k1().punkte - punkte == Bosse.ARTEN[erster.art].belohnung and Zm.zustand.akkus == 2, k1().punkte - punkte)
	Kampf.tot(zweiter, nil, false)
	bisBoss(100, 1)
	local t = Zm.zustand.bosse[1]
	pruefe("Welle 100: der Haldentitan", t ~= nil and t.art == "titan" and t.name == "Haldentitan")
	lauf(5, stark)
	-- Verstärkung zählt auch am Boss und an seinen Armen
	k1().zmStufen.kraft = 10
	t.schutzBis = 0
	local arm, leben = "faustL", t.b.arme.faustL
	t.trefferTeil = "Arm_" .. arm
	local vor = t.hp
	Kampf.schaden(t, 100, k1(), false, t.wurzel.Position, { fx = true })
	t.trefferTeil = nil
	pruefe("Verstärkte Waffe: Boss und Arm verlieren dasselbe, mit zehn Stufen das Vierfache", math.abs(vor - t.hp - 100 * L.kraft(10)) < 1e-6 and math.abs(leben - (t.b.arme[arm] or 0) - 100 * L.kraft(10)) < 1e-6, string.format("%.0f am Boss, %.0f am Arm", vor - t.hp, leben - (t.b.arme[arm] or 0)))
	k1().zmStufen.kraft = 0
	Kampf.tot(t, nil, false)
	bis(function() return not Zm.zustand.laeuft end, 200, raeumen)
	pruefe("Nach dem Titan geht es weiter (Welle 101)", bis(function() return Zm.zustand.laeuft and stand[ich].runde == 101 end, 30, stark), stand[ich].runde)
end)

-- ---------- 7) Ende und Lohn ----------
abschnitt("Ende", function()
	local runde = stand[ich].runde
	Zm.zustand.akkus = 0
	Kampf.tot(k1(), nil, false, false)
	pruefe("Ohne Akku ist das Match aus, wenn der Letzte fällt", bis(function() return stand[ich].phase == "ende" end, 3) and stand[ich].runde == runde)
	lauf(0.5)
	local A = geladen["client/Ansage"]
	local e = A.endeBild(stand[ich], 4001)
	pruefe("Ergebnis: Welle groß, darunter der Bestwert", e.titel == "WELLE " .. runde .. " ERREICHT" and string.find(e.unter, "estwert", 1, true) ~= nil, e.unter)
	-- Lohn je Minute: normales Zombie-Match gegen normales Deathmatch (Leistung aus tools/zombies-rechnen.luau)
	local dm = F.belohnung({ modus = "dm", k = 9, hs = 2, d = 1150, bs = 3, t = 300, sieg = false, online = false, ende = true })
	local schlimmste, wo = 0, ""
	for _, z in { { 5, 40, 2.2 }, { 10, 85, 4.6 }, { 20, 230, 10.5 }, { 30, 430, 18 }, { 60, 1400, 44 }, { 100, 2900, 90 } } do
		local b = F.belohnung({ modus = "zm", k = z[2], hs = z[2] * 0.2, d = z[2] * 1e4, bs = 0, t = z[3] * 60, r = z[1], sieg = false, online = false, ende = true, menschen = 1 })
		local x = b.xp / z[3]
		if x > schlimmste then schlimmste, wo = x, "Welle " .. z[1] end
	end
	pruefe("Lohn: Zombies bringen je Minute nicht mehr XP als ein gewonnenes Deathmatch", schlimmste <= (dm.xp + 150) / 5 * 1.02, string.format("%.0f XP je Minute (%s), Deathmatch %.0f bis %.0f", schlimmste, wo, dm.xp / 5, (dm.xp + 150) / 5))
	local z10 = F.belohnung({ modus = "zm", k = 85, hs = 10, d = 5000, bs = 0, t = 276, r = 10, sieg = false, online = false, ende = true, menschen = 1 })
	pruefe("Lohn: aber auch nicht viel weniger als ein verlorenes", z10.xp / 4.6 >= dm.xp / 5 * 0.75, string.format("%.0f XP je Minute", z10.xp / 4.6))
	-- Gemeinsame Zähler (Erfolge, Aufgaben, Wochenrangliste): je Minute höchstens so viel wie früher, der Zombie-Zähler nimmt alles
	local p = Spielstand.von(ich)
	local k0, z0, d0, w0 = p.st.kills or 0, p.st.zmK or 0, p.st.dmg or 0, p.wk.k
	Spielstand.abrechnen(ich, { modus = "zm", k = 400, hs = 60, d = 60000, bs = 0, t = 600, tode = 1, r = 20, sieg = false, online = false, ende = true, menschen = 1, jeWaffe = {} })
	pruefe("Zähler: 400 Zombies in 10 Minuten bringen höchstens 80 Abschüsse und 10.000 Schaden für Erfolge und Rangliste, aber 400 Zombies für die Zombie-Aufgaben",
		p.st.kills - k0 == 80 and p.wk.k - w0 == 80 and p.st.dmg - d0 == 10000 and p.st.zmK - z0 == 400, (p.st.kills - k0) .. " / " .. (p.st.zmK - z0))
	pruefe("Medaille nach Wellen: Bronze unter 10, Silber ab 10, Gold ab 20, Platin ab 30", F.medaille("zm", 0, 9) == 1 and F.medaille("zm", 0, 10) == 2 and F.medaille("zm", 999, 20) == 3 and F.medaille("zm", 0, 31) == 4)
	local v = {}
	for _, a in F.ERFOLG_STUFEN.zmBest do table.insert(v, a.v) end
	pruefe("Einmalige Belohnung bei jedem Meilenstein (10, 20, 30, 50, 75, 100)", table.concat(v, " ") == "3 5 7 10 20 30 50 75 100" and (function()
		for _, r in W.MEILEN do if not Zm.meilenLohn(r) then return false end end
		return true
	end)(), table.concat(v, " "))
end)
fehlerZeigen("Zombies")

print(if ok then "zombies: alle " .. n .. " Prüfungen bestanden" else "zombies: FEHLER")
if not ok then error("zombies: nicht alle Prüfungen bestanden", 0) end
