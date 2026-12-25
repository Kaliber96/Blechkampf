-- ===== Wer steht wo: Teams, Bots für Neulinge, Startpunkte (nur Server) =====
M.studio = true
workspace:SetAttribute("TestModus", "tdm")
workspace:SetAttribute("TestKarte", 1)
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("StillSek", 1e9) -- hier tut keiner etwas: niemand wird als untätig in die Lobby gestellt
local Sp = game:GetService("Players")
skript("server/Main", sv)
local Kampf, Spielstand, Karten, Netz, R = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Karten"], geladen["shared/Netz"], geladen["shared/Regeln"]
M.karte = function() return Karten.ordner end
local phase = "pause"
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(s: any, sp: any, a: any, ...)
		if s._p.Name == "Stand" then phase = a.phase end
		return alt(s, sp, a, ...)
	end
end
local menschen: { any } = {}
local function level(sp: any, l: number)
	local xp = 0
	for i = 1, l - 1 do xp += R.xpBedarf(i) end
	Spielstand.von(sp).xp = xp
end
for i = 1, 8 do
	local sp = M.spieler("Mensch" .. i, 3000 + i)
	Sp.PlayerAdded:Fire(sp)
	M.lauf(0.1)
	level(sp, 20)
	menschen[i] = sp
end
local function warte(ph: string)
	local ab = M.jetzt()
	while phase ~= ph and M.jetzt() - ab < 90 do M.lauf(0.25) end
end
-- Die Bots halten still: Es geht nur darum, wer wo steht
local function still()
	for _, k in Kampf.liste do
		if k.bot then k.stunBis = 1e9 end
	end
end
local function zuEnde(danach: string?)
	workspace:SetAttribute("TestModus", danach or "tdm")
	for _, k in Kampf.liste do k.k, k.punkte = 1000, 1000 end
	warte("ende")
	warte("pause")
end
local function beginn()
	for _, sp in menschen do
		if sp.Parent then
			Netz.holen("Aktion").OnServerEvent:Fire(sp, "stimme", 1)
			break
		end
	end
	warte("spiel")
	still()
end

-- 1) Team-Deathmatch: Die Besten kommen als 1., 3., 5. und 7. auf den Server. Bis R-3.3 standen sie damit in jedem Match zusammen (30 : 18, elfmal hintereinander).
do
	local kn = { 2.4, 0.9, 1.9, 0.65, 1.65, 0.4, 1.4, 0.15 }
	local groesste, dabei, besteZusammen, ungleich = 0, 0, 0, 0
	for _ = 1, 3 do
		for i, sp in menschen do Spielstand.von(sp).kn = kn[i] end
		beginn()
		local summe, zahl = { 0, 0 }, { 0, 0 }
		for i, sp in menschen do
			local k = Kampf.von(sp)
			summe[k.team + 1] += kn[i]
			zahl[k.team + 1] += 1
		end
		dabei += 1
		groesste = math.max(groesste, math.abs(summe[1] - summe[2]))
		if Kampf.von(menschen[1]).team == Kampf.von(menschen[3]).team then besteZusammen += 1 end
		if zahl[1] ~= zahl[2] then ungleich += 1 end
		zuEnde()
	end
	pruefe("Team-Deathmatch: Die Teams werden nach Können gemischt – die zwei Besten spielen gegeneinander, beide Teams sind zusammen fast gleich stark", dabei == 3 and besteZusammen == 0 and ungleich == 0 and groesste <= 1.2,
		string.format("%d Matches, Abstand der Summen höchstens %.2f (nach der Reihe des Kommens 5,25), die zwei Besten %d-mal zusammen", dabei, groesste, besteZusammen))
	-- Alle gleich gut: nicht jedes Mal dieselben Teams
	local bilder, zahl = {}, 0
	for _ = 1, 3 do
		for _, sp in menschen do Spielstand.von(sp).kn = 1 end
		beginn()
		local bild = ""
		local t1 = Kampf.von(menschen[1]).team
		for _, sp in menschen do bild ..= if Kampf.von(sp).team == t1 then "a" else "b" end
		if not bilder[bild] then
			bilder[bild] = true
			zahl += 1
		end
		zuEnde()
	end
	pruefe("Team-Deathmatch: Sind alle gleich gut, stehen nicht in jedem Match dieselben zusammen", zahl >= 2, zahl .. " verschiedene Aufteilungen in 3 Matches")
	fehlerZeigen("Teams")
end

-- 2) Bots für Neulinge: Für jeden Menschen unter Level 5 bleibt einer im Match, höchstens drei; in Team-Deathmatch bleiben die Teams gleich groß
do
	for i = 7, 8 do
		Sp.PlayerRemoving:Fire(menschen[i])
		menschen[i].Parent = nil
		M.lauf(0.1)
	end
	local falsch, zeilen = 0, {}
	for _, fall in { { "dm", 0, 0 }, { "dm", 1, 1 }, { "dm", 3, 3 }, { "dm", 5, 3 }, { "gg", 2, 2 }, { "tdm", 1, 2 }, { "tdm", 3, 2 }, { "bz", 3, 2 } } do
		local modus, neue, soll = fall[1], fall[2], fall[3]
		zuEnde(modus)
		workspace:SetAttribute("TestKarte", if modus == "bz" then 3 else 1)
		for i = 1, 6 do level(menschen[i], if i <= neue then 4 else 20) end
		beginn()
		M.lauf(0.5)
		local bots, je = 0, { 0, 0 }
		for _, k in Kampf.liste do
			if k.bot then bots += 1 end
			if k.team then je[k.team + 1] += 1 end
		end
		if bots ~= soll or je[1] ~= je[2] then falsch += 1 end
		table.insert(zeilen, string.format("%s %d: %d", modus, neue, bots))
	end
	pruefe("Sechs Menschen: Für jeden unter Level 5 bleibt ein Bot, höchstens drei; ohne Neulinge keiner, Teams bleiben gleich groß; Blitz füllt immer auf acht auf", falsch == 0, "Neulinge und Bots: " .. table.concat(zeilen, ", "))
	fehlerZeigen("Bots für Neulinge")
end

-- 3) Startpunkte: möglichst dort, wo einen kein Gegner sieht. Nie in einer Wand, und die Suche dauert nicht lang
do
	local V3 = M.Vector3
	local starts, gesehen, frueher, wand, laengste, zeilen = 0, 0, 0, 0, 0, {}
	local function siehtEiner(k: any, ort: any): boolean
		for _, v in Kampf.liste do
			if v ~= k and v.lebt and v.wurzel and Kampf.feind(k, v) and Kampf.sicht(ort + V3.new(0, 1.5, 0), v.wurzel.Position + V3.new(0, 1.5, 0)) then return true end
		end
		return false
	end
	local METH = M.meta.METH
	local strahl, strahlen = METH.Raycast, 0
	for _, fall in { { "dm", 1 }, { "dm", 6 }, { "tdm", 4 }, { "bz", 3 } } do
		workspace:SetAttribute("TestKarte", fall[2])
		zuEnde(fall[1])
		workspace:SetAttribute("TestKarte", fall[2])
		beginn()
		local s0, g0 = starts, gesehen
		local alt = Kampf.aufstellen
		Kampf.aufstellen = function(k: any, ort: any)
			laengste = math.max(laengste, strahlen)
			alt(k, ort)
			strahlen = 0
			starts += 1
			if Karten.imMauerwerk(ort) or not Karten.frei(ort.X, ort.Z, 1.5) then wand += 1 end
			if siehtEiner(k, ort) then gesehen += 1 end
			-- zum Vergleich an derselben Stelle im Spiel: die Wahl bis R-3.3 (nur weit weg)
			local orte = {}
			for _, v in Kampf.liste do
				if v ~= k and v.lebt and v.wurzel then table.insert(orte, v.wurzel.Position) end
			end
			if siehtEiner(k, Karten.startpunkt(if fall[1] == "tdm" then k.team else nil, orte)) then frueher += 1 end
		end
		for i = 1, 40 do
			local k = Kampf.liste[i % #Kampf.liste + 1]
			still()
			Kampf.tot(k, nil, false)
			-- wie mitten im Match: Die anderen sind irgendwohin gelaufen
			for _, v in Kampf.liste do
				if v ~= k and v.wurzel then
					local o = Karten.startpunkt()
					v.wurzel.CFrame = M.CFrame.new(o)
					v.pruefFigur, v.flugFigur, v.startOrt = nil, nil, nil
				end
			end
			-- nur die Strahlen des Starts selbst zählen: im Bild, in dem er wieder aufsteht
			local ab = M.jetzt()
			while not k.lebt and M.jetzt() - ab < 10 do
				strahlen = 0
				METH.Raycast = function(...) strahlen += 1 return strahl(...) end
				M.lauf(0.03)
				METH.Raycast = strahl
			end
		end
		Kampf.aufstellen = alt
		table.insert(zeilen, string.format("%s %d von %d", fall[1], gesehen - g0, starts - s0))
	end
	pruefe("Startpunkte: Nicht halb so oft wie früher sieht einen beim Start sofort ein Gegner (acht Roboter, an gewürfelten Stellen verteilt)", starts >= 150 and frueher >= 40 and gesehen < frueher * 0.5, string.format("%d statt %d von %d – ", gesehen, frueher, starts) .. table.concat(zeilen, ", "))
	pruefe("Startpunkte: nie in einer Wand, und die Suche braucht höchstens 120 Sichtlinien", starts >= 150 and wand == 0 and laengste <= 120, "in der Wand " .. wand .. ", höchstens " .. laengste .. " Strahlen im Bild des Starts")
	fehlerZeigen("Startpunkte")
end

-- 4) Gehen Menschen aus einem Team, wechselt ein Bot, der im größeren steht, hinüber (ohne das: 2 gegen 4)
do
	zuEnde("tdm")
	workspace:SetAttribute("TestKarte", 1)
	for i = 1, 6 do level(menschen[i], 1) end
	beginn()
	M.lauf(0.5)
	local function je(): (number, number)
		local a, b = 0, 0
		for _, k in Kampf.liste do
			if k.team == 0 then a += 1 else b += 1 end
		end
		return a, b
	end
	local a0, b0 = je()
	local weg = 0
	for i = 1, 6 do
		local k = Kampf.von(menschen[i])
		if k and k.team == 0 and weg < 2 then
			weg += 1
			Sp.PlayerRemoving:Fire(menschen[i])
			menschen[i].Parent = nil
		end
	end
	M.lauf(1.2)
	local a1, b1 = je()
	pruefe("Team-Deathmatch mit Neulingen: Gehen zwei aus einem Team, stehen danach wieder gleich viele auf beiden Seiten", a0 == 4 and b0 == 4 and weg == 2 and a1 == b1 and a1 >= 3, string.format("%d:%d → %d:%d", a0, b0, a1, b1))
	fehlerZeigen("Teams nach dem Weggang")
end
print(if ok then "aufstellung: alle " .. n .. " Prüfungen bestanden" else "aufstellung: FEHLER")
if not ok then error("aufstellung: nicht alle Prüfungen bestanden", 0) end
