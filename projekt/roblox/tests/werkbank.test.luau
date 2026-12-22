-- Werkbank-Prüfungen (siehe werkbank.sh): ein Bot allein auf einer Karte.
local D, Karten, Kampf = holen("shared/Daten"), holen("server/Karten"), holen("server/Kampf")
M.karte = function() return Karten.ordner end
Kampf.start()
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local function karteBauen(name: string)
	local nr = 0
	for i, k in D.KARTEN do
		if k.n == name then nr = i end
	end
	Karten.bauen(nr)
	Kampf.modus = "dm"
	Kampf.laeuft = true
end
local function aufraeumen()
	Kampf.botPlan = function() return nil end
	Kampf.alleWeg()
	for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
end

-- 1) Vorhaben mit einem Ziel, das in einem Hindernis steckt (z. B. ein Wachpunkt in einem Bauwerk): Der Bot läuft bis davor und bleibt ruhig stehen.
--    Vor dem 20.12. lief er dort über die Mitte des letzten freien Felds hinaus und zurück, immer wieder (15 von 18 Fällen).
do
	local faelle, zappelt, fern, erster = 0, 0, 0, ""
	for _, name in { "Großstadt", "Neon-Distrikt", "Lavagrube" } do
		karteBauen(name)
		local n = Karten.netz
		local ziele = {}
		for x = -n.w / 2 + 6, n.w / 2 - 6, 7 do
			for z = -n.h / 2 + 6, n.h / 2 - 6, 7 do
				if #ziele < 6 and not Karten.frei(x, z, 0) and (Karten.frei(x + 4, z, 1.5) or Karten.frei(x - 4, z, 1.5) or Karten.frei(x, z + 4, 1.5) or Karten.frei(x, z - 4, 1.5)) then
					table.insert(ziele, M.Vector3.new(x, 3.2, z))
				end
			end
		end
		for _, ziel in ziele do
			local start = nil
			for _ = 1, 200 do
				local s = Karten.startpunkt()
				local d = (s - ziel).Magnitude
				if d > 18 and d < 60 then
					start = s
					break
				end
			end
			if start then
				faelle += 1
				local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
				k.ups = {}
				Kampf.aufstellen(k, start)
				Kampf.botPlan = function() return { wp = ziel } end
				M.lauf(14) -- Zeit zum Hinlaufen
				local weg, vor = 0, k.wurzel.Position
				local von, weit = vor, 0
				for _ = 1, 50 do -- 6 s beobachten
					M.lauf(0.12)
					local p = k.wurzel.Position
					weg += M.Vector3.new(p.X - vor.X, 0, p.Z - vor.Z).Magnitude
					weit = math.max(weit, (p - von).Magnitude)
					vor = p
				end
				local rest = M.Vector3.new(vor.X - ziel.X, 0, vor.Z - ziel.Z).Magnitude
				local fall = string.format("%s, Ziel %.0f/%.0f: in 6 s %.1f Studs gelaufen, %.1f vom Fleck, zum Ziel noch %.1f", name, ziel.X, ziel.Z, weg, weit, rest)
				if weg > 4 and weit < 6 then
					zappelt += 1
					if erster == "" then erster = fall end
				elseif rest > 9 then
					fern += 1
					if erster == "" then erster = fall end
				end
				aufraeumen()
			end
		end
	end
	pruefe("Bot mit Vorhaben, Ziel steckt in einem Hindernis: läuft bis davor (höchstens 9 Studs) und bleibt ruhig stehen", faelle >= 12 and zappelt == 0 and fern == 0,
		faelle .. " Fälle auf 3 Karten, zappelt: " .. zappelt .. ", bleibt fern: " .. fern .. (if erster ~= "" then " – " .. erster else ""))
end

-- 2) Vorhaben mit einem freien Ziel weit weg, hinter Hindernissen: Der Bot kommt an (höchstens 3 Studs daneben) und bleibt nicht mitten auf dem Weg stehen.
--    Am 20.12. blieb er an jedem Abzweig stehen, der näher als 1,2 Studs lag (55 Fälle in 8 Läufen des Ablauf-Tests).
do
	local faelle, nichtDa, erster = 0, 0, ""
	for _, name in { "Großstadt", "Neon-Distrikt", "Lavagrube" } do
		karteBauen(name)
		for _ = 1, 6 do
			local start, ziel = Karten.startpunkt(), nil
			for _ = 1, 200 do
				local z = Karten.startpunkt()
				local d = (z - start).Magnitude
				if d > 40 and d < 90 and not Karten.geradeFrei(start, z) then
					ziel = z
					break
				end
			end
			if ziel then
				faelle += 1
				local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
				k.ups = {}
				Kampf.aufstellen(k, start)
				local zielFest: Vector3 = ziel
				Kampf.botPlan = function() return { wp = zielFest } end
				M.lauf(30)
				local p = k.wurzel.Position
				local rest = M.Vector3.new(p.X - ziel.X, 0, p.Z - ziel.Z).Magnitude
				if rest > 3 then
					nichtDa += 1
					if erster == "" then erster = string.format("%s von %.0f/%.0f nach %.0f/%.0f: nach 30 s noch %.1f Studs entfernt", name, start.X, start.Z, ziel.X, ziel.Z, rest) end
				end
				aufraeumen()
			end
		end
	end
	pruefe("Bot mit Vorhaben, freies Ziel 40 bis 90 Studs entfernt hinter Hindernissen: kommt in 30 s an", faelle >= 12 and nichtDa == 0,
		faelle .. " Fälle auf 3 Karten, nicht angekommen: " .. nichtDa .. (if erster ~= "" then " – " .. erster else ""))
end

-- 3) Lücke von einem Feld (1,5 Studs) zwischen zwei gesperrten Feldern, der Weg biegt dort ab: Der Bot steht im gesperrten Feld daneben
--    (dort darf er stehen – gesperrt ist mit Luft) und muss durch die Lücke weiter. Vor dem 20.12. lief er von dort nur zur Mitte des freien
--    Felds, schoss bei jedem Denkschritt darüber hinaus ins gesperrte Feld gegenüber und pendelte für immer (Raketenfeld bei 176/42, 5 von 240 Läufen).
do
	local faelle, haengt, erster, kandidaten = 0, 0, "", 0
	for _, name in { "Raketenfeld", "Großstadt", "Neon-Distrikt", "Lavagrube" } do
		if name == "Raketenfeld" then
			Karten.bauen(1, D.RAKETENKARTE)
			Kampf.modus = "dm"
			Kampf.laeuft = true
		else
			karteBauen(name)
		end
		local n = Karten.netz
		local function zu(ix: number, iz: number): boolean
			return ix < 0 or iz < 0 or ix >= n.nx or iz >= n.nz or n.zu[iz * n.nx + ix + 1] == true
		end
		local function mitte(ix: number, iz: number): Vector3
			return M.Vector3.new((ix + 0.5) * 1.5 - n.w / 2, 3.2, (iz + 0.5) * 1.5 - n.h / 2)
		end
		-- freie Felder, deren beide Nachbarn in einer Richtung gesperrt sind, die beiden anderen frei (der Weg biegt ab)
		local liste = {}
		for iz = 1, n.nz - 2 do
			for ix = 1, n.nx - 2 do
				if not zu(ix, iz) then
					for _, a in { { 1, 0 }, { 0, 1 } } do
						if zu(ix - a[1], iz - a[2]) and zu(ix + a[1], iz + a[2]) and not zu(ix - a[2], iz - a[1]) and not zu(ix + a[2], iz + a[1]) then
							for _, sg in { -1, 1 } do
								local frei = mitte(ix, iz)
								local st = mitte(ix + sg * a[1], iz + sg * a[2])
								st = st + (frei - st) * 0.25
								local gegen = mitte(ix - sg * a[1], iz - sg * a[2])
								-- nur, wo ein Roboter auf beiden Seiten wirklich stehen kann (gesperrt nur wegen der Luft am Rand)
								if Karten.frei(st.X, st.Z, 1.35) and Karten.frei(gegen.X, gegen.Z, 1.35) then
									table.insert(liste, { st = st, frei = frei, quer = M.Vector3.new(a[2], 0, a[1]) })
								end
							end
						end
					end
				end
			end
		end
		kandidaten += #liste
		-- höchstens 8 je Karte, über die ganze Liste verteilt
		local auswahl = {}
		local schritt = math.max(1, math.floor(#liste / 8))
		for i = 1, #liste, schritt do
			table.insert(auswahl, liste[i])
		end
		if name == "Raketenfeld" then
			-- die Stelle aus dem Ablauf-Test: schräge Engstelle zwischen zwei Mauerenden, Ziel im Norden – von beiden Seiten der Lücke
			table.insert(auswahl, { st = M.Vector3.new(176.45, 3.2, 41.35), ziel = M.Vector3.new(176, 3.2, 101) })
			table.insert(auswahl, { st = M.Vector3.new(176.48, 3.2, 43.38), ziel = M.Vector3.new(176, 3.2, 101) })
		end
		for _, c in auswahl do
			-- Ziel: quer zur Lücke weiter (dort biegt der Weg ab), 25 bis 60 Studs weit, erreichbar
			local ziel = c.ziel
			for _, s in { 1, -1 } do
				for weit = 25, 60, 5 do
					local z = if c.quer then c.frei + c.quer * (s * weit) else c.st
					if not ziel and Karten.frei(z.X, z.Z, 2) then ziel = z end
				end
			end
			if ziel then
				faelle += 1
				local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
				k.ups = {}
				Kampf.aufstellen(k, c.st)
				local zielFest: Vector3 = ziel
				Kampf.botPlan = function() return { wp = zielFest } end
				local von = k.wurzel.Position
				local weit = 0
				for _ = 1, 50 do
					M.lauf(0.12)
					weit = math.max(weit, M.Vector3.new(k.wurzel.Position.X - von.X, 0, k.wurzel.Position.Z - von.Z).Magnitude)
				end
				if weit < 4 then
					haengt += 1
					if erster == "" then erster = string.format("%s bei %.1f/%.1f, Ziel %.0f/%.0f: in 6 s höchstens %.1f Studs vom Start", name, von.X, von.Z, ziel.X, ziel.Z, weit) end
				end
				aufraeumen()
			end
		end
	end
	pruefe("Bot im gesperrten Feld neben einer Lücke von einem Feld: kommt durch die Lücke weiter, statt davor zu pendeln", faelle >= 12 and haengt == 0,
		faelle .. " Fälle auf 4 Karten (" .. kandidaten .. " Lücken gefunden, dazu die Stelle 176/42 im Raketenfeld), hängt: " .. haengt .. (if erster ~= "" then " – " .. erster else ""))
end

-- 4) Läufer ohne Fühler (geht nur dem Wegenetz nach, wie der Spieler im Ablauf-Test), Start in einem gesperrten Feld am Mauerrand (dort darf
--    man stehen): Er kommt an und läuft unterwegs kaum gegen Mauern. Die erste Fassung von Runde 22 schaute aus gesperrten Feldern zu weit voraus:
--    598 von 600 angekommen, rund 1.200 Anstöße (vorher und jetzt: 0 bis 2; die Prüfung nimmt die Hälfte der Wege) – im Ablauf-Test schlug davon der Schummel-Schutz an.
do
	local laeufe, da, anstoesse, schritte, schlecht = 0, 0, 0, 0, {}
	local ecken = 0
	for i = 1, #D.KARTEN do
		Karten.bauen(i)
		local n = Karten.netz
		local starts = {}
		for _ = 1, 4000 do
			local ix, iz = math.random(1, n.nx - 2), math.random(1, n.nz - 2)
			if n.zu[iz * n.nx + ix + 1] then
				local x, z = (ix + 0.5) * 1.5 - n.w / 2 + (math.random() - 0.5) * 1.4, (iz + 0.5) * 1.5 - n.h / 2 + (math.random() - 0.5) * 1.4
				if Karten.frei(x, z, 1.35) then table.insert(starts, M.Vector3.new(x, 3.2, z)) end
			end
			if #starts >= 15 then break end
		end
		for _, a in starts do
			local b = Karten.startpunkt()
			local punkt, laenge = Karten.wegpunkt(Karten.feld(b), a)
			-- Große Figur (Zombie-Koloss, halbe Breite 1,95): Ein Punkt weiter als das Nachbarfeld muss von ihrem Ort aus mit vollem Rand
			-- frei sein (die Ausnahme „nur Körperbreite“ gilt nur für Roboter in normaler Größe – sonst schneidet der Koloss Mauerecken)
			-- (Ausgenommen die Mitte des nächsten freien Felds selbst: Die bekommt jeder Läufer im gesperrten Feld als Ziel, das war schon immer so.)
			local gross = Karten.wegpunkt(Karten.feld(b), a, 1.95)
			local naechstes = Karten.endpunkt(a)
			local eigenesFeld = gross ~= nil and naechstes ~= nil and M.Vector3.new(gross.X - naechstes.X, 0, gross.Z - naechstes.Z).Magnitude < 0.01
			if gross and not eigenesFeld and M.Vector3.new(gross.X - a.X, 0, gross.Z - a.Z).Magnitude > 2.5 and not Karten.geradeFrei(a, gross) then ecken += 1 end
			if punkt then
				laeufe += 1
				local pos = a
				local zeit, grenze = 0, math.max(laenge, (b - a).Magnitude) / 17 * 1.6 + 4
				local an = false
				while zeit < grenze do
					if M.Vector3.new(b.X - pos.X, 0, b.Z - pos.Z).Magnitude < 3 then
						an = true
						break
					end
					local ziel = if Karten.geradeFrei(pos, b) then b else (Karten.wegpunkt(Karten.feld(b), pos))
					if not ziel then break end
					local r = M.Vector3.new(ziel.X - pos.X, 0, ziel.Z - pos.Z)
					if r.Magnitude > 0.01 then
						r = r.Unit * (17 * 0.05)
						local neu = M.schritt(pos, r.X, r.Z, false)
						schritte += 1
						if (M.Vector3.new(neu.X - pos.X, 0, neu.Z - pos.Z)).Magnitude < 0.85 * 0.9 then anstoesse += 1 end
						pos = neu
					end
					zeit += 0.05
				end
				if an then da += 1 elseif #schlecht < 3 then table.insert(schlecht, D.KARTEN[i].n .. string.format(" (von %.1f/%.1f nach %.1f/%.1f, steckt bei %.1f/%.1f)", a.X, a.Z, b.X, b.Z, pos.X, pos.Z)) end
			end
		end
	end
	pruefe("Läufer aus einem gesperrten Feld am Mauerrand: kommt auf allen 20 Karten an und stößt kaum an (höchstens 10 Anstöße); große Figuren schneiden keine Mauerecken",
		laeufe >= 200 and da == laeufe and anstoesse <= 10 and ecken == 0,
		string.format("%d von %d angekommen, %d Anstöße in %d Schritten, große Figuren: %d geschnittene Ecken", da, laeufe, anstoesse, schritte, ecken) .. (if #schlecht > 0 then ": " .. table.concat(schlecht, ", ") else ""))
end

-- 5) Bot dicht an einer Mauer (Körper 0,01 bis 0,05 Studs davor – so nah darf er) in einem gesperrten Feld: kommt weiter. Bis Runde 24 galt
--    schon sein eigener Standort als „Linie blockiert“: Er bekam nur die Mitte des freien Felds daneben als Ziel (1 Stud), lief darüber hinaus
--    und pendelte (Raketenfeld bei 31/-106, Jagd 22405). Prüfung 4 startet erst ab 1,35 Studs Abstand und sah das nie.
do
	-- a) auf allen 20 Karten: Wie oft liegt das nächste Ziel näher als 1,6 Studs (ein Denkschritt sind 2 Studs – er schießt darüber hinaus)?
	local dicht, kurz = 0, 0
	for i = 1, #D.KARTEN do
		Karten.bauen(i)
		local n = Karten.netz
		local f = Karten.feld(Karten.startpunkt())
		for _ = 1, 5000 do
			local ix, iz = math.random(1, n.nx - 2), math.random(1, n.nz - 2)
			if n.zu[iz * n.nx + ix + 1] then
				local x, z = (ix + 0.5) * 1.5 - n.w / 2 + (math.random() - 0.5) * 1.4, (iz + 0.5) * 1.5 - n.h / 2 + (math.random() - 0.5) * 1.4
				if Karten.frei(x, z, 1.31) and not Karten.frei(x, z, 1.35) then
					local wp, laenge = Karten.wegpunkt(f, M.Vector3.new(x, 3.2, z), 1.3)
					if wp and laenge > 6 then
						dicht += 1
						if M.Vector3.new(wp.X - x, 0, wp.Z - z).Magnitude < 1.6 then kurz += 1 end
					end
				end
			end
		end
	end
	-- b) echte Bots auf 4 Karten, 6 s lang
	local faelle, haengt, erster = 0, 0, ""
	for _, name in { "Raketenfeld", "Großstadt", "Neon-Distrikt", "Lavagrube" } do
		if name == "Raketenfeld" then
			Karten.bauen(1, D.RAKETENKARTE)
			Kampf.modus = "dm"
			Kampf.laeuft = true
		else
			karteBauen(name)
		end
		local n = Karten.netz
		local liste = {}
		for _ = 1, 20000 do
			local ix, iz = math.random(1, n.nx - 2), math.random(1, n.nz - 2)
			if n.zu[iz * n.nx + ix + 1] then
				local x, z = (ix + 0.5) * 1.5 - n.w / 2 + (math.random() - 0.5) * 1.4, (iz + 0.5) * 1.5 - n.h / 2 + (math.random() - 0.5) * 1.4
				if Karten.frei(x, z, 1.31) and not Karten.frei(x, z, 1.35) then
					local st = M.Vector3.new(x, 3.2, z)
					local ziel = nil
					for _ = 1, 10 do
						local q = Karten.startpunkt()
						if M.Vector3.new(q.X - x, 0, q.Z - z).Magnitude > 25 then
							ziel = q
							break
						end
					end
					if ziel then table.insert(liste, { st = st, ziel = ziel }) end
				end
			end
			if #liste >= 8 then break end
		end
		if name == "Raketenfeld" then
			-- die Stelle aus dem Ablauf-Test (Startwert 22405): zwischen Mauer und Kiste, Ziel im Nordosten
			table.insert(liste, { st = M.Vector3.new(33.12, 3.2, -103.71), ziel = M.Vector3.new(58, 3.2, -86) })
		end
		for _, c in liste do
			faelle += 1
			local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
			k.ups = {}
			Kampf.aufstellen(k, c.st)
			local zielFest: Vector3 = c.ziel
			Kampf.botPlan = function() return { wp = zielFest } end
			local von = k.wurzel.Position
			local weit = 0
			for _ = 1, 50 do
				M.lauf(0.12)
				weit = math.max(weit, M.Vector3.new(k.wurzel.Position.X - von.X, 0, k.wurzel.Position.Z - von.Z).Magnitude)
			end
			if weit < 4 then
				haengt += 1
				if erster == "" then erster = string.format("%s bei %.2f/%.2f, Ziel %.0f/%.0f: in 6 s höchstens %.1f Studs vom Start", name, von.X, von.Z, c.ziel.X, c.ziel.Z, weit) end
			end
			aufraeumen()
		end
	end
	pruefe("Bot dicht an einer Mauer (0,01 bis 0,05 Studs Luft) in einem gesperrten Feld: kommt weiter, statt auf der Stelle zu pendeln; selten ein Ziel näher als 1,6 Studs (höchstens 10 %)",
		faelle >= 25 and haengt == 0 and dicht >= 100 and kurz <= dicht * 0.1,
		string.format("Ziel näher als 1,6 Studs: %d von %d Startorten auf 20 Karten; Bots: %d Fälle auf 4 Karten (dazu die Stelle 31/-106 im Raketenfeld), hängt: %d", kurz, dicht, faelle, haengt) .. (if erster ~= "" then " – " .. erster else ""))
end

-- KARTEN-PRUEFUNGEN (hier fügt werkbank.sh tests/karten.test.luau ein)
if #M.fehler > 0 then
	schlecht += 1
	print("  ✗ Laufzeitfehler: " .. tostring(M.fehler[1]))
end
for _, w in M.warnungen do
	if string.find(w, "[Blechduell] Bot:", 1, true) then
		schlecht += 1
		print("  ✗ Bot-Fehler: " .. string.sub(w, 1, 160))
		break
	end
end
print(if schlecht == 0 then "Alle " .. gut .. " Werkbank-Prüfungen bestanden" else "FEHLER an der Werkbank")
if schlecht > 0 then error("Werkbank fehlgeschlagen") end
