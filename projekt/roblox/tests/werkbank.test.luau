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
-- 6) Schummel-Schutz: Feuerrate (Eimer), Fliegen. Ein Spieler auf einer leeren Karte mit einem Turm (30 Studs hoch); seine Nachrichten
--    kommen mit schwankender Verspätung an (0 bis 200 ms, in der richtigen Reihenfolge – so liefert Roblox sie aus).
local V3 = M.Vector3
M.workspace.Gravity = 93.75 -- setzt sonst Main.server
local function leereKarte(teile: any)
	Karten.bauen(1, { w = 200, h = 120, th = "hall", n = "Werkbank", parts = teile })
	Kampf.modus = "dm"
	Kampf.laeuft = true
end
local function spielerDa(name: string, id: number, ort: any): (any, any)
	local sp = M.spieler(name, id)
	local k = Kampf.neu({ name = name, spieler = sp })
	k.ups = {}
	Kampf.aufstellen(k, ort)
	return k, sp
end
do
	leereKarte({ { 90, 50, 10, 10, 0, 30 } })
	local Schuss = holen("shared/Netz").holen("Schuss")
	local k, sp = spielerDa("Ehrlich", 5001, V3.new(-60, 3.2, 0))
	M.lauf(0.5)
	-- a) ehrlicher Spieler: 40 s Dauerfeuer mit jeder Waffe, Nachladen dazwischen, Verspätung schwankt um 200 ms
	local verloren, gesendet, wer = 0, 0, ""
	for wi, W in D.WAFFEN do
		Kampf.waffeSetzen(k, wi)
		M.lauf(1)
		local w = k.werte
		local vor, hier = k.schussNr or 0, 0
		local t, letzteAnkunft, mag = 0, 0, w.mag
		local basis = M.jetzt()
		local function schicken(f: () -> ())
			letzteAnkunft = math.max(letzteAnkunft, t + 0.05 + (if math.random() < 0.5 then math.random() * 0.2 elseif math.random() < 0.5 then 0 else 0.2))
			M.task.delay(basis + letzteAnkunft - M.jetzt(), f)
		end
		while t < 40 do
			if mag == 0 then
				t += 0.25
				schicken(function() Kampf.nachladen(k) end)
				t += w.reload + math.random() * 0.016
				mag = w.mag
			end
			schicken(function() Schuss.OnServerEvent:Fire(sp, { { pos = k.wurzel.Position + V3.new(0, 1.45, -20) } }) end)
			hier += 1
			mag -= 1
			t += 1 / w.rate + math.random() * 0.016 -- die nächste Kugel geht erst mit dem nächsten Bild los
		end
		M.lauf(47)
		local weg = hier - ((k.schussNr or 0) - vor)
		gesendet += hier
		verloren += weg
		if weg > 0 then wer ..= " " .. W.n .. " " .. weg end
	end
	pruefe("Feuerrate: Ein ehrlicher Spieler verliert bei 200 ms Schwankung keinen einzigen Schuss (alle 11 Waffen, mit Nachladen)", gesendet > 500 and verloren == 0, gesendet .. " Schüsse, verloren: " .. verloren .. wer)
	-- b) Schummler: 1,6-mal so schnell wie die Waffe, 20 s lang, ohne Nachladen
	local schlimm, bei = 0, ""
	for wi, W in D.WAFFEN do
		Kampf.waffeSetzen(k, wi)
		M.lauf(1)
		k.ammo = 1e6
		local vor, basis = k.schussNr or 0, M.jetzt()
		local n = math.floor(20 * k.werte.rate * 1.6)
		for i = 0, n - 1 do M.task.delay(i / (k.werte.rate * 1.6), function() Schuss.OnServerEvent:Fire(sp, { { pos = k.wurzel.Position + V3.new(0, 1.45, -20) } }) end) end
		M.lauf(20.1)
		local faktor = ((k.schussNr or 0) - vor - 1) / ((M.jetzt() - basis) * k.werte.rate)
		if faktor > schlimm then schlimm, bei = faktor, W.n end
	end
	pruefe("Feuerrate: Wer 1,6-mal so schnell feuert, bekommt über 20 s höchstens 3 % mehr Schüsse als erlaubt", schlimm > 0.8 and schlimm <= 1.03, string.format("höchstens das %.2f-Fache (%s)", schlimm, bei))

	-- b2) Eine Pause spart keine Schüsse an: nach 1 s Ruhe zwei Schüsse mit der Desert Eagle (1,9 je Sekunde) im selben Augenblick.
	--     Bis R-1.5 durfte der erste 0,3 s in die Vergangenheit rücken, dann zählten beide: doppelter Schaden auf einen Schlag.
	do
		local adler = 0
		for i, W in D.WAFFEN do
			if W.id == "deagle" then adler = i end
		end
		local function feuern() Schuss.OnServerEvent:Fire(sp, { { pos = k.wurzel.Position + V3.new(0, 1.45, -20) } }) end
		Kampf.waffeSetzen(k, adler)
		local doppelt, einzeln = 0, 0
		for _ = 1, 5 do
			M.lauf(1)
			local vor = k.schussNr or 0
			feuern()
			feuern()
			local n = (k.schussNr or 0) - vor
			if n > 1 then doppelt += 1 elseif n == 1 then einzeln += 1 end
			k.ammo = k.werte.mag
		end
		pruefe("Feuerrate: Nach 1 s Pause zählt von zwei Schüssen im selben Augenblick nur einer (Desert Eagle)", doppelt == 0 and einzeln == 5, "5 Versuche: " .. einzeln .. "-mal einer, " .. doppelt .. "-mal beide")
		-- ehrlich: immer wieder 1 s Pause, dann vier Schüsse im Takt der Waffe; jeder kommt 50 bis 250 ms später an, in der richtigen Reihenfolge
		local vor, hier = k.schussNr or 0, 0
		for _ = 1, 25 do
			M.lauf(1)
			k.ammo = k.werte.mag
			local t, an = 0, 0
			for i = 1, 4 do
				an = math.max(an, t + (if i == 1 then 0.25 else 0.05 + math.random() * 0.2)) -- der erste kommt so spät wie möglich: der zweite rückt ihm am nächsten
				M.task.delay(an, feuern)
				hier += 1
				t += 1 / k.werte.rate + math.random() * 0.016
			end
			M.lauf(t + 0.3)
		end
		local da = (k.schussNr or 0) - vor
		pruefe("Feuerrate: Wer nach jeder Pause ehrlich im Takt schießt, verliert auch bei 200 ms Schwankung keinen Schuss (Desert Eagle)", hier == 100 and da == hier, da .. " von " .. hier)
	end

	-- c) Fliegen: Bahnen vorgeben (die Nachbildung hat keine Schwerkraft). Ankunft beim Server verspätet und stockend wie oben.
	local Z = Kampf.SCHUTZ.zaehler
	local g = 93.75
	local v0 = math.sqrt(2 * g * 3.85)
	local function bahn(sek: number, f: (number) -> any, stocken: number?): number
		Kampf.waffeSetzen(k, 1)
		k.wurzel.CFrame = M.CFrame.new(f(0))
		k.flugFigur, k.pruefFigur = nil, nil
		M.lauf(0.3)
		local vor, t0 = Z.flug or 0, M.jetzt()
		local gesehen, naechst = 0, 0
		M.lauf(sek, function()
			local t = M.jetzt() - t0
			if t < naechst then return end
			-- Stand von vor 0 bis 200 ms; „stocken“: einmal steht die Leitung so lange still
			if stocken and t > 0.35 and gesehen < 0.35 then
				gesehen = 0.36
				naechst = t + stocken
				return
			end
			gesehen = math.max(gesehen, t - math.random() * 0.2)
			k.wurzel.CFrame = M.CFrame.new(f(gesehen))
			naechst = t + math.random() * 0.15
		end)
		return (Z.flug or 0) - vor
	end
	local function huepfen(boden: number, x: number, z: number, n: number?): (number) -> any
		-- n Sprünge hintereinander in der Luft (Sprungfedern), dann Landung, immer wieder
		local anzahl = n or 1
		local hoch = v0 / g -- Zeit bis zum Scheitel: dort der nächste Sprung (so kommt man am höchsten)
		local dauer, spitze = 0, 0
		for _ = 1, anzahl do
			dauer += hoch
			spitze += 3.85
		end
		local ab = math.sqrt(2 * spitze / g)
		return function(t: number): any
			local u = t % (dauer + ab + 0.1)
			local y = 0
			if u < dauer then
				local s = u % hoch
				y = math.floor(u / hoch) * 3.85 + v0 * s - g / 2 * s * s
			else
				y = math.max(0, spitze - g / 2 * (u - dauer) ^ 2)
			end
			return V3.new(x, boden + 2.3 + y, z)
		end
	end
	local ehrlich = {}
	ehrlich.springen = bahn(240, huepfen(0, -60, 0))
	ehrlich.turm = bahn(8, function(t) return V3.new(-5 + math.min(t, 3) * 4 + 6 + (if t > 1.5 then 6 else 0), math.max(2.3, 32.3 - (if t > 1.5 then g / 2 * (t - 1.5) ^ 2 else 0)), 0) end)
	ehrlich.kante = bahn(6, function() return V3.new(1.2 - 12.4, 32.3, 0) end)
	ehrlich.stocken = bahn(6, huepfen(0, -60, 0), 2.2)
	k.werte.spruenge = 3
	do
		local alt = Kampf.waffeSetzen
		Kampf.waffeSetzen = function() k.werte.spruenge = 3 end
		ehrlich.dreifach = bahn(240, huepfen(0, -60, 0, 3))
		Kampf.waffeSetzen = alt
	end
	local freund = Kampf.neu({ name = "Sockel", bot = false })
	freund.ups = {}
	Kampf.aufstellen(freund, V3.new(-60, 3.2, 20))
	ehrlich.aufRoboter = bahn(6, function() return V3.new(-60, freund.wurzel.Position.Y + 3.6, 20) end)
	local summe, text = 0, ""
	for name, v in ehrlich do
		summe += v
		text ..= " " .. name .. " " .. v
	end
	pruefe("Fliegen: kein Fehlalarm beim Springen, Dreifachsprung, Sturz vom Turm, an der Kante, auf einem anderen Roboter, bei stockender Leitung", summe == 0, text)
	local function erwischt(f: (number) -> any): boolean
		local n = bahn(6, f)
		return n >= 1
	end
	local schwebt = erwischt(function(t) return V3.new(-60 + t * 5, 2.3 + math.min(10, t * 30) + (t * 7 % 1) * 0.1, 0) end)
	local steigt = erwischt(function(t) return V3.new(-60, 2.3 + t * 5, 0) end)
	local gleitet = erwischt(function(t) return V3.new(6 + 5 * t, math.max(2.3, 32.3 - t * 4), 0) end)
	local still = bahn(7, function(t) return V3.new(-60, if t > 0.2 then 14 else 2.3, 0) end) >= 1
	-- R-3.1: senkrecht auf ein 15 Studs hohes Haus (der Turm der Probekarte ist höher als jeder Sprung) – dort oben steht er fest, geflogen ist er also nicht
	local aufsDach = erwischt(function(t) return V3.new(if t > 0.2 then 0 else 8, if t > 0.2 then 32.3 else 2.3, 0) end)
	pruefe("Fliegen: Ein Sprung senkrecht auf einen Turm wird zurückgestellt, auch wenn man dort oben fest steht", aufsDach, tostring(aufsDach))
	pruefe("Fliegen: Schweben, Aufsteigen, langsames Gleiten und regloses Stehen in der Luft werden erkannt", schwebt and steigt and gleitet and still,
		"schweben " .. tostring(schwebt) .. ", steigen " .. tostring(steigt) .. ", gleiten " .. tostring(gleitet) .. ", reglos " .. tostring(still))
	aufraeumen()
end

-- 6a) Ganz am Rand stehen (R-3.2): Am Ende einer schmalen Sperre und am Rand eines Fasses hängt die Mitte der Figur in der Luft, ihr Kern liegt aber auf.
--     Bis R-3.1 suchte der Schutz den Boden mit fünf Strahlen, die dort alle danebengingen: nach 6,5 s „Fliegen“, zurückgestellt, 1 s Schießsperre.
--     24 Spieler, jeder an seiner eigenen Sperre oder seinem Fass (Maße wie auf den Karten), zufällig gedreht, die Hälfte als Koloss.
do
	local teile = {}
	for i = 0, 23 do
		local x, z = 14 + (i % 8) * 24, 20 + (i // 8) * 40
		teile[i + 1] = if i % 3 == 0 then { x - 1.15, z - 1.15, 2.3, 2.3, 0, 3.4 } elseif i % 3 == 1 then { x - 4, z - 0.85, 8, 1.7, 0, 3 } else { x - 0.85, z - 4, 1.7, 8, 0, 3 }
	end
	leereKarte(teile)
	Kampf.modus = "kl" -- nur in Klassik zählen Fähigkeiten: „Koloss“ macht die Figur größer
	local leute = {}
	for i, p in teile do
		local sp = M.spieler("Rand" .. i, 5200 + i)
		local k = Kampf.neu({ name = "Rand" .. i, spieler = sp })
		k.ups = if i % 2 == 0 then { giant = 1 } else {}
		Kampf.aufstellen(k, V3.new(p[1] + p[3] / 2 - 100, 3.2, p[2] + p[4] / 2 - 60))
		leute[i] = { k = k, p = p, halb = k.wurzel.Size.X / 2 }
	end
	Kampf.modus = "dm"
	-- Wie weit überdecken sich Kern (Quadrat, gedreht um w) und Oberseite (Rechteck)? Kleinster Überstand auf allen vier Trennachsen, negativ = Lücke
	local function deckung(l: any, x: number, z: number, w: number): number
		local hx, hz = l.p[3] / 2, l.p[4] / 2
		local dx, dz = x - (l.p[1] + hx - 100), z - (l.p[2] + hz - 60)
		local c, s = math.abs(math.cos(w)), math.abs(math.sin(w))
		return math.min(hx + l.halb * (c + s) - math.abs(dx), hz + l.halb * (c + s) - math.abs(dz),
			l.halb + hx * c + hz * s - math.abs(dx * math.cos(w) - dz * math.sin(w)), l.halb + hx * s + hz * c - math.abs(dx * math.sin(w) + dz * math.cos(w)))
	end
	-- Jeder sucht sich eine Stelle: „drauf“ = Mitte über der Kante, Kern liegt 0,1 bis 1 Studs auf; „daneben“ = 0,6 bis 1,2 Studs Lücke, also in der Luft
	local Z = Kampf.SCHUTZ.zaehler
	local function runde(drauf: boolean): (number, number)
		for _, l in leute do
			local mx, mz = l.p[1] + l.p[3] / 2 - 100, l.p[2] + l.p[4] / 2 - 60
			for _ = 1, 100000 do
				local x, z, w = mx + (math.random() - 0.5) * 16, mz + (math.random() - 0.5) * 16, math.random() * math.pi * 2
				local d = deckung(l, x, z, w)
				local mitteAuf = math.abs(x - mx) < l.p[3] / 2 and math.abs(z - mz) < l.p[4] / 2
				if not mitteAuf and (if drauf then d > 0.1 and d < 1 else d < -0.6 and d > -1.2) then
					l.o = M.CFrame.new(V3.new(x, l.p[6] + l.k.wurzel.Size.Y / 2 + l.k.hum.HipHeight, z)) * M.CFrame.Angles(0, w, 0)
					break
				end
			end
			-- erst mitten auf der Oberseite stehen, dann an den Rand
			l.k.wurzel.CFrame = M.CFrame.new(V3.new(mx, l.o.Position.Y, mz))
			l.k.pruefFigur, l.k.flugFigur, l.k.startOrt = nil, nil, nil
			l.k.hp, l.k.gemeldet = 1e6, false
		end
		M.lauf(0.3)
		local vor, wer = Z.flug, 0
		M.lauf(9, function()
			for _, l in leute do
				if (l.k.schussSperre or 0) > M.jetzt() and not l.k.gemeldet then
					l.k.gemeldet = true
					wer += 1
				end
				l.k.wurzel.CFrame = l.o + V3.new(math.sin(M.jetzt() * 7) * 0.03, 0, 0) -- er wippt ein wenig, also stockt nicht nur die Leitung
			end
		end)
		for _, l in leute do l.k.schussSperre = 0 end
		return wer, Z.flug - vor
	end
	local falsch, richtig = 0, 0
	for _ = 1, 3 do
		falsch += runde(true)
		richtig += runde(false)
	end
	pruefe("Fliegen: Wer am Ende einer Sperre oder am Rand eines Fasses steht, fliegt nicht – wer daneben in der Luft steht, schon", falsch == 0 and richtig == 72,
		string.format("am Rand %d von 72 beschuldigt, daneben %d von 72 erwischt", falsch, richtig))
	aufraeumen()
end

-- 6a) Die Karte wechselt im selben Augenblick, in dem jemand aufgestellt wird: Sein Startpunkt gehört noch zur alten Karte. Steht dort jetzt eine Wand, kann er nichts
--     dafür – kein Verstoß, keine Schießsperre. (Bis R-3.1 hielt der Schutz den Startpunkt für einen der neuen Karte.)
do
	leereKarte({})
	local k = spielerDa("Wechsel", 5060, V3.new(20, 3.2, 10))
	local Z = Kampf.SCHUTZ.zaehler
	local vor = Z.mauer
	leereKarte({ { 110, 60, 20, 20, 0, 12 } }) -- jetzt steht hier ein Haus
	k.wurzel.CFrame = M.CFrame.new(V3.new(20, 3.2, 10))
	M.lauf(1)
	local still = Z.mauer - vor
	M.lauf(4) -- nach 3 s muss er trotzdem heraus sein
	pruefe("Schummel-Schutz: Wechselt die Karte im selben Augenblick, in dem man aufgestellt wird, gilt man nicht als „in der Wand“ und kommt nach 3 s frei",
		still == 0 and not Karten.imMauerwerk(k.wurzel.Position), string.format("%d Verstöße, danach frei: %s", still, tostring(not Karten.imMauerwerk(k.wurzel.Position))))
	aufraeumen()
end

-- 6a) Treffer hinter Deckung (seit R-2.5): Der gemeldete Punkt muss wirklich an der Figur liegen – da, wo sie ist oder in den letzten 0,7 s war
do
	-- so weit ragen die Trefferflächen aller Gestalten vom Rumpf weg (mal Größe)
	local weitest, wo, kopfWeit = 0, "", 0
	for _, g in { { "Roboter", 1, {} }, { "Koloss", 1.5, { mass = 1.5 } }, { "Winzling", 0.7, { mass = 0.7 } }, { "Zombie", 1, { zombie = true, art = 1 } }, { "Läufer", 1, { zombie = true, art = 2 } }, { "Brecher", 1, { zombie = true, art = 3 } }, { "Boss", 1, { zombie = true, art = "boss" } } } do
		local o: any = { name = g[1], farbe = M.Color3.fromRGB(200, 90, 60), arm = M.Color3.fromRGB(90, 90, 90), akzent = M.Color3.fromRGB(90, 200, 255), hut = 7, waffe = 5 }
		for n, v in g[3] do o[n] = v end
		if o.zombie then o.mass = Kampf.zombieArt(o.art).sc end
		local f = holen("shared/Bau").roboter(o)
		local sc, mitte = o.mass or 1, f.PrimaryPart.CFrame
		for _, t in f:GetDescendants() do
			if t:IsA("BasePart") and t.CanQuery ~= false and t ~= f.PrimaryPart then
				for e = 0, 7 do
					local ecke = (t.CFrame * M.CFrame.new((e % 2 - 0.5) * t.Size.X, (math.floor(e / 2) % 2 - 0.5) * t.Size.Y, (math.floor(e / 4) - 0.5) * t.Size.Z)).Position
					local d = (ecke - mitte.Position).Magnitude / sc
					if d > weitest then weitest, wo = d, g[1] .. " " .. t.Name end
					if t.Name == "Head" or t.Name == "Visier" then kopfWeit = math.max(kopfWeit, (ecke - mitte.Position - V3.new(0, 1.5 * sc, 0)).Magnitude / sc) end
				end
			end
		end
		f:Destroy()
	end
	local S = Kampf.SCHUTZ
	pruefe("Treffer: Die Grenze liegt außerhalb aller Trefferflächen (Roboter, Koloss, Winzling, Zombies, Boss)", weitest > 1.5 and weitest <= (S.ort or 99) and kopfWeit <= (S.kopf or 99), string.format("am weitesten %.2f (%s), Kopf %.2f", weitest, wo, kopfWeit))

	-- Mauer (5 hoch) zwischen Schütze und Ziel
	leereKarte({ { 99, 40, 2, 40, 0, 5.5 } })
	local Schuss = holen("shared/Netz").holen("Schuss")
	local k, sp = spielerDa("Schütze", 5061, V3.new(-10, 3.2, 0))
	local z = spielerDa("Ziel", 5062, V3.new(10, 3.2, 0))
	local function schuss(pos: any, teil: string): number
		z.hp, z.maxHp, z.schutzBis = 1e6, 1e6, 0
		k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.ladenEnde, k.blickGut = 5, 0, 0, 0, 0, 0, 0
		Kampf.laeuft = true
		Schuss.OnServerEvent:Fire(sp, { { pos = pos, teil = z.figur:FindFirstChild(teil) } })
		return 1e6 - z.hp
	end
	Kampf.waffeSetzen(k, 5)
	M.lauf(1)
	local p = z.wurzel.Position
	local drueber = math.max(schuss(p + V3.new(0, 5, 0), "Head"), schuss(p + V3.new(-3, 5.6, 0), "Rumpf"), schuss(p + V3.new(0, 4.2, 3), "Rumpf"))
	-- dünne Deckung (0,8 Studs) dicht vor dem Ziel, der Kopf schaut heraus. Der Schütze sprang auf seinem Bildschirm gerade (Auge höher), für den Server
	-- streift die Bahn die Oberkante: Der Kopftreffer zählt trotzdem. Hinter einer hohen dünnen Wand zählt nichts – an ihr, in ihr und an der Figur dahinter.
	leereKarte({ { 108, 40, 0.8, 40, 0, 4.5 } })
	Kampf.aufstellen(k, V3.new(-10, 3.2, 0))
	Kampf.aufstellen(z, V3.new(10, 3.2, 0))
	Kampf.waffeSetzen(k, 5)
	M.lauf(1)
	local ortVor = Kampf.SCHUTZ.zaehler.ort
	local gestreift = schuss(V3.new(9.3, z.wurzel.Position.Y + 1.27, 0), "Head")
	local daneben = Kampf.SCHUTZ.zaehler.ort - ortVor
	leereKarte({ { 108, 40, 0.8, 40, 0, 12 } })
	Kampf.aufstellen(k, V3.new(-10, 3.2, 0))
	Kampf.aufstellen(z, V3.new(10, 3.2, 0))
	Kampf.waffeSetzen(k, 5)
	M.lauf(1)
	local durch = 0
	for _, x in { 8.02, 8.1, 8.4, 8.75, 8.9, 9.2 } do
		for _, y in { 0, 0.8, 1.5 } do durch += schuss(V3.new(x, z.wurzel.Position.Y + y, 0), if y > 1 then "Head" else "Rumpf") end
	end
	-- freie Sicht: ehrliche Treffer an Kopf und Rumpf, stehend und in Bewegung mit Verzögerung
	leereKarte({})
	Kampf.aufstellen(k, V3.new(-10, 3.2, 0))
	Kampf.aufstellen(z, V3.new(10, 3.2, 0))
	Kampf.waffeSetzen(k, 5)
	M.lauf(1)
	p = z.wurzel.Position
	local rumpf, kopf = schuss(p + V3.new(-1.3, 0.2, 0), "Rumpf"), schuss(p + V3.new(-0.7, 1.7, 0.3), "Head")
	local kopfSchwindel = schuss(p + V3.new(-0.9, 0.95, 2.2), "Head") -- „Kopf“ gemeldet, der Punkt liegt weit neben dem Kopf
	local fehl, n = 0, 0
	local spur = {}
	local start = M.jetzt()
	M.lauf(4, function()
		-- 31 Studs je Sekunde quer (schnellster Sprint), Richtung wechselt; der Schütze sieht das Ziel 250 ms verspätet
		local t = M.jetzt() - start
		z.wurzel.CFrame = M.CFrame.new(10, 3.2, math.abs((t * 31) % 60 - 30) - 15)
		z.pruefFigur, z.flugFigur = nil, nil
		table.insert(spur, { t, z.wurzel.Position })
		while spur[2] and spur[2][1] <= t - 0.25 do table.remove(spur, 1) end
		if t > 0.6 and #spur > 3 then
			n += 1
			if schuss(spur[1][2] + V3.new(-1.2, 0.3, 0.4), "Rumpf") <= 0 then fehl += 1 end
		end
	end)
	pruefe("Treffer: Ein Punkt über der Mauer trifft niemanden dahinter", drueber == 0, drueber .. " Schaden")
	pruefe("Treffer: Ehrliche Schüsse zählen alle – stehend, auf den Kopf und auf ein sprintendes Ziel mit 250 ms Verzögerung", rumpf > 0 and kopf > rumpf * 1.2 and n > 50 and fehl == 0,
		string.format("Rumpf %.1f, Kopf %.1f, im Sprint %d von %d", rumpf, kopf, n - fehl, n))
	pruefe("Treffer: Schaut der Kopf über eine dünne Deckung, zählt der Kopftreffer auch, wenn die Bahn für den Server die Kante streift", gestreift > rumpf * 1.2 and daneben == 0, string.format("%.1f, %d-mal „daneben“", gestreift, daneben))
	pruefe("Treffer: Hinter einer hohen dünnen Wand zählt kein gemeldeter Punkt – davor, darin oder dahinter", durch == 0, durch .. " Schaden aus 18 Schüssen")
	pruefe("Treffer: „Kopf“ gilt nur, wenn der Punkt am Kopf liegt", kopfSchwindel > 0 and kopfSchwindel < kopf * 0.9, string.format("%.1f statt %.1f", kopfSchwindel, kopf))
	aufraeumen()
end

-- 6a) Durch Wände (R-3.2): In Roblox trifft ein Strahl das Teil nicht, in dem oder auf dessen Fläche er beginnt. Darum schoss man bis R-3.1 mit dem Auge
--     ein Stück in einer Wand durch sie hindurch (445 von 1.080 erfundenen Punkten zählten), und jede zweite Bot-Rakete schadete auch hinter der Wand.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	leereKarte({})
	local k, sp = spielerDa("Schütze", 5063, V3.new(-10, 2.3, 0))
	local a = spielerDa("Vorn", 5064, V3.new(10, 2.3, 0))
	local b = spielerDa("Hinten", 5065, V3.new(20, 2.3, 0))
	-- neue Karte, alle an ihren Platz, Waffe wi; die Spur (wo jeder eben noch war) beginnt neu
	local function lage(teile: any, wi: number, orte: any)
		leereKarte(teile)
		for i, x in { k, a, b } do
			Kampf.aufstellen(x, orte[i])
			x.wurzel.CFrame = M.CFrame.new(orte[i])
			x.spur, x.spurFigur = { { t = M.jetzt() - 0.6, p = orte[i] }, { t = M.jetzt(), p = orte[i] } }, x.figur
		end
		Kampf.waffeSetzen(k, wi)
	end
	local function schuss(ziel: any, pos: any, teil: string): (number, number)
		for _, x in { k, a, b } do x.hp, x.maxHp, x.schutzBis = 1e6, 1e6, 0 end
		k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.ladenEnde, k.blickGut = 5, -100, 0, 0, 0, 0, 0
		Kampf.laeuft = true
		Schuss.OnServerEvent:Fire(sp, { { pos = pos, teil = if teil == "" then nil else ziel.figur:FindFirstChild(teil) } })
		return 1e6 - a.hp, 1e6 - b.hp
	end
	-- 1) Mitte der Figur 0,2 oder 0,45 Studs in der Wand (so tief lässt es Karten.imMauerwerk zu), Ziel dahinter
	local ausWand, n1 = 0, 0
	for _, dick in { 1, 4, 20 } do
		for _, tief in { 0.2, 0.45 } do
			lage({ { 100, 20, dick, 80, 0, 14 } }, 5, { V3.new(tief, 2.3, 0), V3.new(dick + 12, 2.3, 3), V3.new(-60, 2.3, 40) })
			for _, d in { V3.new(-0.7, 0.2, 0), V3.new(-0.7, 1.6, 0), V3.new(-1.2, 0.2, -0.5) } do
				n1 += 1
				ausWand += schuss(a, a.wurzel.Position + d, if d.Y > 1 then "Head" else "Rumpf")
			end
		end
	end
	-- 2) Der Punkt liegt im Boden hinter der Wand (die Bahn verlässt die Wand durch ihren Fuß)
	local ausBoden, n2 = 0, 0
	for _, dick in { 0.5, 1, 1.5 } do
		lage({ { 100, 30, dick, 60, 0, 12 } }, 5, { V3.new(-20, 2.3, 0), V3.new(dick + 1.35, 2.3, 0), V3.new(-60, 2.3, 40) })
		local von = k.wurzel.Position + V3.new(0, 1.8, 0)
		for h = 0.01, 0.31, 0.05 do
			for l = 0.6, 1.45, 0.17 do
				local ein = V3.new(0, h, 0)
				n2 += 1
				ausBoden += schuss(a, ein + (ein - von).Unit * l, "Rumpf")
			end
		end
	end
	-- 3) Zwei Mauern bilden einen Winkel, das Ziel steht in der inneren Ecke: Die Bahn schneidet die erste nur kurz an und endet in der zweiten
	local ausWinkel, n3 = 0, 0
	lage({ { 100, 60, 10, 1.5, 0, 5.5 }, { 100, 61.5, 1.5, 8.5, 0, 5.5 } }, 5, { V3.new(-20, 2.3, -14), V3.new(2.85, 2.3, 2.85), V3.new(-60, 2.3, 40) })
	for h = 1.5, 1.2, -0.03 do
		for l = 1, 1.45, 0.09 do
			local ein = V3.new(0, 2.6, h)
			n3 += 1
			ausWinkel += schuss(a, ein + (ein - k.wurzel.Position - V3.new(0, 1.8, 0)).Unit * l, "Rumpf")
		end
	end
	pruefe("Durch Wände: Mit dem Auge in der Wand, über den Boden dahinter und über eine Mauerecke trifft man niemanden", ausWand == 0 and ausBoden == 0 and ausWinkel == 0,
		string.format("Schaden %.0f aus der Wand (%d Schüsse), %.0f über den Boden (%d), %.0f über die Ecke (%d)", ausWand, n1, ausBoden, n2, ausWinkel, n3))

	-- 4) Raketen: A steht vor der Wand, B dahinter. Der Spieler meldet A, der Punkt liegt in oder hinter der Wand; oder einen Punkt in der Luft hinter der Ecke
	local rakB, rakA, luft, n4 = 0, 0, 0, 0
	for _, dick in { 1, 3 } do
		lage({ { 100, 20, dick, 80, 0, 14 } }, 10, { V3.new(-20, 2.3, 0), V3.new(-1.4, 2.3, 0), V3.new(dick + 1.4, 2.3, 0) })
		local von = k.wurzel.Position + V3.new(0, 1.8, 0)
		for _, y in { 1, 2.4, 3.5 } do
			for l = 0.1, 1.45, 0.27 do
				local ein = V3.new(0, y, 0.5)
				n4 += 1
				local sa, sb = schuss(a, ein + (ein - von).Unit * l, "Rumpf")
				rakA, rakB = math.max(rakA, sa), rakB + sb
			end
		end
	end
	lage({ { 100, 0, 3, 60, 0, 14 } }, 10, { V3.new(-20, 2.3, -5), V3.new(80, 2.3, 50), V3.new(8, 2.3, -6) })
	for _, p in { V3.new(7, 2.5, 2), V3.new(8, 2.5, 1), V3.new(6, 2.5, 1) } do
		local _, sb = schuss(a, p, "")
		luft += sb
	end
	-- 5) Bot-Raketen auf A dicht vor der Wand; B dahinter bekommt nichts ab, A schon
	local botA, botB = 0, 0
	lage({ { 100, 20, 1, 80, 0, 14 } }, 10, { V3.new(-60, 2.3, 40), V3.new(-1.6, 2.3, 0), V3.new(2.4, 2.3, 0) })
	local bot = Kampf.neu({ name = "Blechbot", bot = true, stufe = "leicht", botWaffe = 10 }) -- zielt ungenau: Viele Raketen gehen neben A in die Wand
	bot.ups = {}
	Kampf.aufstellen(bot, V3.new(-56, 2.3, 0))
	Kampf.waffeSetzen(bot, 10)
	k.lebt = false
	b.schutzBis, a.schutzBis = 0, 0
	for _ = 1, 30 do
		a.hp, a.maxHp, b.hp, b.maxHp, bot.hp, bot.maxHp, bot.ammo, bot.letzterSchuss, bot.ladenBis, bot.stunBis = 1e6, 1e6, 1e6, 1e6, 1e6, 1e6, 5, -100, 0, 0
		a.wurzel.CFrame, b.wurzel.CFrame, bot.wurzel.CFrame = M.CFrame.new(-1.6, 2.3, 0), M.CFrame.new(2.4, 2.3, 0), M.CFrame.new(-56, 2.3, 0)
		Kampf.laeuft = true
		M.lauf(0.2)
		botA, botB = botA + 1e6 - a.hp, botB + 1e6 - b.hp
	end
	k.lebt = true
	pruefe("Durch Wände: Raketen schaden hinter einer Wand niemandem – die eines Spielers (auch mitten in der Luft gezündet) und die der Bots; davor schon", rakB == 0 and luft == 0 and botB == 0 and rakA > 20 and botA > 100,
		string.format("Spieler: davor bis %.0f, dahinter %.0f (%d Raketen), in der Luft %.0f | Bot: davor %.0f, dahinter %.0f", rakA, rakB, n4, luft, botA, botB))

	-- 6) Ehrlich und weiter gültig: Sprung in einer Tür (das Auge steckt im Türsturz), Rakete an den Kopf über einer dünnen Deckung, unter einem Dach
	lage({ { 99, 40, 2, 40, 5.8, 9 } }, 5, { V3.new(0, 4.5, 0), V3.new(18, 2.3, 0), V3.new(-60, 2.3, 40) })
	local tuer = schuss(a, V3.new(17.3, 3.9, 0), "Head")
	lage({ { 108, 40, 0.8, 40, 0, 4.5 } }, 10, { V3.new(-10, 2.3, 0), V3.new(10, 3.2, 0), V3.new(-60, 2.3, 40) })
	local kopfRak = schuss(a, V3.new(9.3, a.wurzel.Position.Y + 1.5, 0), "Head")
	lage({ { 95, 50, 20, 20, 8, 9 } }, 10, { V3.new(-20, 2.3, 0), V3.new(5, 2.3, 0), V3.new(5, 11.3, 0) })
	local unterDach, aufDach = schuss(a, V3.new(5, 7.99, 0), "")
	pruefe("Durch Wände: Ehrliche Schüsse zählen weiter – im Sprung unter dem Türsturz und mit der Rakete an den Kopf über der Deckung; ein Dach schützt den, der darauf steht",
		tuer > 0 and kopfRak > 20 and unterDach > 0 and aufDach == 0, string.format("Tür %.0f, Rakete an den Kopf %.0f, unter dem Dach %.0f, darauf %.0f", tuer, kopfRak, unterDach, aufDach))
	aufraeumen()
end

-- 6a) Bots bewegt der Server: In Roblox geht die Festlegung beim Aufstellen verloren (danach werden Waffe und Hut angebaut). Dann rechnet der Rechner des
--     nächsten Spielers den Bot, sieht ihn 3 Studs weiter vorn als der Server, und ehrliche Treffer gelten als „daneben“.
do
	leereKarte({})
	local b = Kampf.neu({ name = "Blechbot", bot = true })
	b.ups = {}
	Kampf.aufstellen(b, V3.new(20, 3.2, 0))
	rawset(b.wurzel, "_besitz", nil)
	M.lauf(0.5)
	local gleich = not b.wurzel:GetNetworkOwnershipAuto()
	M.lauf(1)
	rawset(b.wurzel, "_besitz", nil) -- später noch einmal verloren (Waffenwechsel im Gun Game)
	M.lauf(2)
	local spaeter = not b.wurzel:GetNetworkOwnershipAuto()
	-- Waffenwechsel: Es darf keine Sekunde dauern, bis der Server ihn wieder hat (bis R-3.1 im Schnitt 0,5 s, längstens 1,1 s)
	local laengste = 0
	for i = 1, 12 do
		M.lauf(0.3 + (i % 4) * 0.25)
		Kampf.waffeSetzen(b, i % 7 + 1)
		rawset(b.wurzel, "_besitz", nil)
		local seit = M.jetzt()
		while b.wurzel:GetNetworkOwnershipAuto() and M.jetzt() - seit < 3 do M.lauf(0.03) end
		laengste = math.max(laengste, M.jetzt() - seit)
	end
	-- Zombie und Boss auch, der Mensch nie
	Kampf.entfernen(b) -- er erschösse den Zombie
	local kAlt = Kampf.modus
	Kampf.modus = "zm"
	local z = Kampf.neu({ name = "Zombie", zombie = true, art = 1 })
	local g = Kampf.neu({ name = "Boss", zombie = true, art = "koenig" })
	Kampf.aufstellen(z, V3.new(40, 3.2, 20))
	Kampf.aufstellen(g, V3.new(40, 3.2, -20))
	local k, sp = spielerDa("Mensch", 5071, V3.new(-20, 3.2, 0))
	for _, x in { z, g } do rawset(x.wurzel, "_besitz", nil) end
	M.lauf(2)
	local mensch = rawget(k.wurzel, "_besitz")
	rawset(k.wurzel, "_besitz", nil)
	M.lauf(2)
	local bleibt = k.wurzel:GetNetworkOwnershipAuto() -- die eigene Figur nimmt der Server nie
	local untote = not z.wurzel:GetNetworkOwnershipAuto() and not g.wurzel:GetNetworkOwnershipAuto()
	Kampf.modus = kAlt
	pruefe("Bots, Zombies und Boss: Der Server bewegt sie – auch wenn Roblox die Festlegung beim Aufstellen, später oder beim Waffenwechsel verwirft; Spieler steuern sich selbst",
		gleich and spaeter and laengste < 0.2 and untote and bleibt and mensch ~= nil and mensch[1] == sp,
		string.format("gleich %s, später %s, nach Waffenwechsel längstens %.2f s, Zombie und Boss %s, Mensch bleibt frei %s", tostring(gleich), tostring(spaeter), laengste, tostring(untote), tostring(bleibt)))
	aufraeumen()
end

-- 6b) Untätig: Die Zeit läuft, solange die Figur lebt und nichts tut; Umsehen, Laufen und Schüsse stellen sie auf 0
do
	leereKarte({})
	local k, sp = spielerDa("Still", 5006, V3.new(-60, 3.2, 0))
	M.lauf(121)
	local lang = k.stillSek
	Kampf.aufstellen(k, V3.new(-40, 3.2, 10)) -- zerstört und neu aufgestellt: keine Regung des Spielers
	M.lauf(3)
	local nachLeben = k.stillSek
	k.wurzel.CFrame = M.CFrame.lookAt(k.wurzel.Position, k.wurzel.Position - k.wurzel.CFrame.LookVector) -- genau umdrehen: Die Figur steht zufällig gedreht, eine feste Richtung traf sie manchmal schon vorher
	M.lauf(0.3)
	local umsehen = k.stillSek
	M.lauf(5)
	holen("shared/Netz").holen("Schuss").OnServerEvent:Fire(sp, { { pos = k.wurzel.Position + V3.new(0, 1.45, -20) } })
	local schuss = k.stillSek
	M.lauf(5)
	k.wurzel.Position += V3.new(4, 0, 0)
	M.lauf(0.3)
	pruefe("Untätig: nach 121 s Stillstand erkannt, ein neues Leben zählt nicht als Regung, Umsehen, Schuss und Schritt schon", lang > 118 and lang < 123 and nachLeben > lang + 2 and umsehen < 0.5 and schuss == 0 and k.stillSek < 0.5,
		string.format("%.1f s, nach neuem Leben %.1f s, Umsehen %.1f, Schuss %.1f, Schritt %.1f", lang, nachLeben, umsehen, schuss, k.stillSek))
	aufraeumen()
end

-- 6c) Gun Game: Der Abschuss gehört dem, der zuletzt getroffen hat – auch wenn der Getroffene sich zurücksetzt oder abstürzt.
--     Bis R-1.5 stieg dann niemand auf; war der Schütze ein Bot, bekam er nicht einmal den Abschuss.
do
	leereKarte({})
	Kampf.modus, Kampf.ggFolge = "gg", { 2, 3, 1 }
	local sieg0, siege = Kampf.beiGGSieg, 0
	Kampf.beiGGSieg = function() siege += 1 end
	Kampf.botPlan = function() return nil end
	local a = spielerDa("Schuetze", 5011, V3.new(-60, 3.2, 0))
	local b = spielerDa("Fluechtling", 5012, V3.new(60, 3.2, 40))
	local bot = Kampf.neu({ name = "Blechbot", bot = true, stufe = "normal" })
	bot.ups = {}
	local WEGE: { any } = {
		{ "setzt sich zurück", function(k) k.hum.Health = 0 end },
		{ "stürzt ab", function(k)
			k.wurzel.CFrame = M.CFrame.new(60, -40, 40)
			M.lauf(0.3)
		end },
	}
	local function versuch(taeter: any?, weg: (any) -> ()): (number, number, boolean)
		Kampf.aufstellen(b, V3.new(60, 3.2, 40))
		b.schutzBis = 0
		for _, k in { a, b, bot } do k.ggStufe, k.k = 1, 0 end
		if taeter then
			Kampf.aufstellen(taeter, V3.new(-60, 3.2, 0))
			Kampf.schaden(b, 10, taeter)
		end
		weg(b)
		local t = taeter or b
		return t.ggStufe, t.k, not b.lebt and b.ggStufe == 1
	end
	for _, w in WEGE do
		local name, weg = w[1], w[2]
		local s1, k1, tot1 = versuch(a, weg)
		pruefe("Gun Game: Der getroffene Gegner " .. name .. " – der Schütze steigt genau eine Stufe auf und hat die nächste Waffe", tot1 and s1 == 2 and k1 == 1 and a.wi == 3, "Stufe " .. s1 .. ", Abschüsse " .. k1 .. ", Waffe " .. a.wi)
		Kampf.figurWeg(a)
		a.lebt = false
		local s2, k2, tot2 = versuch(bot, weg)
		pruefe("Gun Game: Der getroffene Gegner " .. name .. ", der Schütze ist ein Bot – auch er steigt auf", tot2 and s2 == 2 and k2 == 1, "Stufe " .. s2 .. ", Abschüsse " .. k2)
		Kampf.figurWeg(bot)
		bot.lebt = false
		local s3, k3, tot3 = versuch(nil, weg)
		pruefe("Gun Game: Jemand " .. name .. ", ohne dass ihn jemand traf – niemand steigt auf", tot3 and s3 == 1 and k3 == 0 and a.ggStufe == 1 and bot.ggStufe == 1, "Stufe " .. s3)
	end
	-- selbst zerstört: kein Aufstieg; ein gewöhnlicher Abschuss zählt einmal, nicht doppelt; die letzte Stufe gewinnt einmal
	Kampf.aufstellen(b, V3.new(60, 3.2, 40))
	b.schutzBis, b.ggStufe = 0, 1
	Kampf.tot(b, b)
	local selbst = not b.lebt and b.ggStufe == 1
	Kampf.aufstellen(a, V3.new(-60, 3.2, 0))
	Kampf.aufstellen(b, V3.new(60, 3.2, 40))
	b.schutzBis, a.ggStufe = 0, 1
	Kampf.schaden(b, 1000, a)
	local einmal = a.ggStufe
	Kampf.aufstellen(b, V3.new(60, 3.2, 40))
	b.schutzBis, a.ggStufe = 0, 3
	Kampf.schaden(b, 10, a)
	local davor = siege
	b.hum.Health = 0
	pruefe("Gun Game: selbst zerstört gibt keinen Aufstieg, ein gewöhnlicher Abschuss genau eine Stufe, der letzte Abschuss gewinnt auch durch Zurücksetzen genau einmal",
		selbst and einmal == 2 and davor == 0 and siege == 1, tostring(selbst) .. ", Stufe " .. einmal .. ", Siege " .. siege)
	-- Ein Schuss zerstört zwei: Der erste gibt die letzte Stufe (die Waffe wechselt erst nach dem Schuss), der zweite den Sieg. Auf dem Treppchen
	-- steht dann die Waffe des Sieges, und dabei bleibt es (Startwert 1080)
	aufraeumen()
	leereKarte({})
	local rpg = 0
	for nr, w in holen("shared/Daten").WAFFEN do if w.id == "rpg" then rpg = nr end end
	Kampf.modus, Kampf.ggFolge = "gg", { 2, rpg, 1 }
	Kampf.botPlan = function() return nil end
	local s, sp = spielerDa("Doppelt", 5013, V3.new(-30, 3.2, 0))
	local o1, o2 = spielerDa("Opfer1", 5014, V3.new(10, 3.2, 0)), spielerDa("Opfer2", 5015, V3.new(11, 3.2, 3))
	s.ggStufe = 2
	Kampf.ausruestung(s)
	M.lauf(3.5)
	for _, o in { o1, o2 } do o.hp, o.schutzBis = 1, 0 end
	local beimSieg, mal = 0, 0
	Kampf.beiGGSieg = function(k) beimSieg, mal, Kampf.laeuft = k.wi, mal + 1, false end
	s.wurzel.CFrame = M.CFrame.lookAt(s.wurzel.Position, o1.wurzel.Position)
	holen("shared/Netz").holen("Schuss").OnServerEvent:Fire(sp, { { pos = o1.wurzel.Position + V3.new(-0.7, 0, 0), teil = o1.figur:FindFirstChild("Rumpf") } }, rpg)
	M.lauf(0.5)
	pruefe("Gun Game: Bringt ein Schuss mit zwei Abschüssen den Sieg, behält der Sieger die Waffe des Sieges", mal == 1 and beimSieg == rpg and s.wi == rpg, mal .. " Sieg, Waffe " .. beimSieg .. " → " .. s.wi)
	Kampf.laeuft = true
	Kampf.beiGGSieg = sieg0
	aufraeumen()
	Kampf.modus, Kampf.ggFolge = "dm", {}
end

-- 6d) Sprung zum Gegner und zurück: Die Figur gehört dem Rechner des Spielers. Bis R-3.2 zählte ein Schuss, bevor der Server nach dem Ort sah (das tat er nur
--     alle 0,12 s): Wer sich für ein, zwei Bilder neben den Gegner setzte, schoss und zurücksprang, traf quer über die Karte. Ehrliche verlieren dadurch nichts.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	leereKarte({ { 99, 20, 2, 80, 0, 14 } })
	local k, sp = spielerDa("Springer", 5081, V3.new(-80, 3.2, 0))
	local z = spielerDa("Ziel", 5082, V3.new(80, 3.2, 0))
	Kampf.waffeSetzen(k, 8)
	M.lauf(2)
	local heim, fern = k.wurzel.Position, z.wurzel.Position
	local gezaehlt, los = 0, 0
	for i = 1, 24 do
		k.wurzel.CFrame = M.CFrame.lookAt(heim, V3.new(fern.X, heim.Y, fern.Z))
		k.ammo, k.ladenBis = 4, 0
		M.lauf(1.6)
		k.schussSperre, z.hp, z.maxHp, z.schutzBis = 0, 1e6, 1e6, 0
		k.wurzel.CFrame = M.CFrame.lookAt(fern + V3.new(-5, 0, 0), fern)
		if i % 3 > 0 then M.lauf(0.03 * (i % 3)) end -- manchmal steht er dort schon ein oder zwei Bilder lang
		los += 1
		Schuss.OnServerEvent:Fire(sp, { { pos = fern + V3.new(-0.7, 1.6, 0), teil = z.figur:FindFirstChild("Head") } })
		if z.hp < 1e6 then gezaehlt += 1 end
	end
	-- Ehrlich: sprinten, rutschen und dabei Dauerfeuer, die Leitung stockt immer wieder bis zu 0,4 s
	leereKarte({})
	Kampf.aufstellen(k, V3.new(0, 3.2, 40))
	Kampf.waffeSetzen(k, 3)
	M.lauf(2)
	local Z = Kampf.SCHUTZ.zaehler
	local tempoVor, zurueckVor, nrVor = Z.tempo, Z.zurueck, k.schussNr or 0
	local start, weg, letzt, naechst, stockBis, schuesse, verworfen = M.jetzt(), 0, M.jetzt(), M.jetzt() + 0.3, 0, 0, 0
	local hoehe = k.wurzel.Position.Y
	local post: { any } = {}
	M.lauf(45, function()
		local t = M.jetzt()
		k.hp = 1e6
		local v = 16.9 * k.werte.spd * (if (t - start) % 1.15 < 0.6 then 1.6 else 1.3)
		weg += v * (t - letzt)
		letzt = t
		local w = weg / 40
		local ort, vor = V3.new(math.sin(w) * 40, hoehe, math.cos(w) * 40), V3.new(math.cos(w), 0, -math.sin(w))
		if t > stockBis and math.random() < 0.02 then stockBis = t + math.random() * 0.4 end
		local an = math.max(t + 0.05, stockBis + 0.05)
		table.insert(post, { an, M.CFrame.lookAt(ort, ort + vor) })
		if t >= naechst then
			naechst += 1 / k.werte.rate
			table.insert(post, { an, nil, ort + vor * 20 })
		end
		while post[1] and post[1][1] <= t do
			local m = table.remove(post, 1)
			if m[2] then
				k.wurzel.CFrame = m[2]
			else
				k.ammo, k.ladenBis = 25, 0
				schuesse += 1
				if (k.schussSperre or 0) > t then verworfen += 1 end
				Schuss.OnServerEvent:Fire(sp, { { pos = m[3] } })
				if (k.schussSperre or 0) > t then verworfen += 1 end
			end
		end
	end)
	pruefe("Schummel-Schutz: Wer nur für den Schuss neben den Gegner springt und wieder zurück, trifft nicht (gleich, nach einem und nach zwei Bildern)", gezaehlt == 0, gezaehlt .. " von " .. los .. " gezählt")
	pruefe("Schummel-Schutz: Wer sprintet, rutscht und dabei feuert, verliert keinen Schuss an diese Prüfung, auch wenn die Leitung stockt", schuesse > 200 and verworfen == 0 and Z.tempo == tempoVor and Z.zurueck == zurueckVor,
		schuesse .. " Schüsse, " .. verworfen .. " gesperrt, " .. (k.schussNr or 0) - nrVor .. " gerechnet, Alarme " .. Z.tempo - tempoVor + Z.zurueck - zurueckVor)
	aufraeumen()
end

-- 6d2) Derselbe Sprung aus der Nähe: Der Weg-Vorrat reicht für 2,5 s stockende Leitung (rund 100 Studs). Bis R-3.3 traf man darum aus 20 bis 80 Studs durch die Mauer
--      jedes Mal, und das Zurückstellen setzte einen danach neben den Gegner. Ehrliche, die mit stockender Leitung um eine Mauer laufen, verlieren nichts.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	local gleich, spaeter, neben, los, text = 0, 0, 0, 0, ""
	for i, weit in { 20, 45, 60, 80 } do
		leereKarte({ { 99, 20, 2, 80, 0, 14 } })
		local k, sp = spielerDa("Nah" .. i, 5300 + i, V3.new(8 - weit, 3.2, 0))
		local z = spielerDa("Nahziel" .. i, 5310 + i, V3.new(13, 3.2, 0))
		Kampf.waffeSetzen(k, 8)
		M.lauf(2)
		local heim, fern = k.wurzel.Position, z.wurzel.Position
		local da = 0
		for n = 1, 6 do
			k.wurzel.CFrame = M.CFrame.lookAt(heim, V3.new(fern.X, heim.Y, fern.Z))
			k.ammo, k.ladenBis = 4, 0
			M.lauf(3.5)
			k.wurzel.CFrame = M.CFrame.lookAt(fern + V3.new(-5, 0, 0), fern)
			if n > 3 then M.lauf(0.6) end -- erst eine Weile neben ihm stehen, dann schießen
			k.wurzel.CFrame = M.CFrame.lookAt(k.wurzel.Position, V3.new(fern.X, k.wurzel.Position.Y, fern.Z))
			z.hp, z.maxHp, z.schutzBis = 1e6, 1e6, 0
			los += 1
			Schuss.OnServerEvent:Fire(sp, { { pos = fern + V3.new(-0.7, 1.6, 0), teil = z.figur:FindFirstChild("Head") } })
			if z.hp < 1e6 then
				da += 1
				if n > 3 then spaeter += 1 else gleich += 1 end
			end
			M.lauf(0.09)
			-- wieder zurück und auch dort ein Schuss: Die Stelle, an die der Server ihn zurückstellt, darf nicht beim Gegner liegen
			k.wurzel.CFrame = M.CFrame.lookAt(heim, V3.new(fern.X, heim.Y, fern.Z))
			k.letzterSchuss = 0
			Schuss.OnServerEvent:Fire(sp, { { pos = V3.new(-1, 3.2, 0) } })
			M.lauf(0.09)
			if (k.gutPos - fern).Magnitude < 10 then neben += 1 end
		end
		text ..= weit .. " Studs: " .. da .. " von 6, "
		aufraeumen()
	end
	pruefe("Schummel-Schutz: Wer nur 20 bis 80 Studs weit durch eine Mauer zum Gegner springt, trifft weder sofort noch 0,6 s später und wird nicht neben den Gegner zurückgestellt",
		gleich + spaeter == 0 and neben == 0 and los == 24, text .. gleich .. " sofort, " .. spaeter .. " später; letzte gute Stelle " .. neben .. "-mal beim Gegner")
	-- Ehrlich: immer rund um eine 40 Studs lange, 14 hohe Mauer sprinten und rutschen, dabei Dauerfeuer; die Leitung stockt immer wieder bis zu 0,5 s
	leereKarte({ { 80, 59, 40, 2, 0, 14 } })
	local k, sp = spielerDa("Umrunder", 5320, V3.new(0, 3.2, 6))
	Kampf.waffeSetzen(k, 3)
	M.lauf(2)
	local hoehe = k.wurzel.Position.Y
	local rand = { V3.new(-23, 0, 3), V3.new(23, 0, 3), V3.new(23, 0, -3), V3.new(-23, 0, -3) } -- eng um beide Enden herum
	local ort, naechst, ecke = V3.new(0, hoehe, 3), M.jetzt() + 0.3, 2
	local stockBis, schuesse, gesperrt, runden = 0, 0, 0, 0
	local post: { any } = {}
	local start = M.jetzt()
	M.lauf(60, function()
		local t = M.jetzt()
		k.hp = 1e6
		local rest = 16.9 * k.werte.spd * (if (t - start) % 1.15 < 0.6 then 1.6 else 1.3) * 0.03
		local blick = V3.new(1, 0, 0)
		while rest > 0 do
			local zu = V3.new(rand[ecke].X - ort.X, 0, rand[ecke].Z - ort.Z)
			local w = math.min(rest, zu.Magnitude)
			if zu.Magnitude > 0.001 then
				ort += zu.Unit * w
				blick = zu.Unit
			end
			rest -= w
			if zu.Magnitude - w < 0.001 then
				ecke = ecke % 4 + 1
				if ecke == 1 then runden += 1 end
			end
		end
		if t > stockBis and math.random() < 0.02 then stockBis = t + math.random() * 0.5 end
		local an = math.max(t + 0.05, stockBis + 0.05)
		table.insert(post, { an, M.CFrame.lookAt(ort, ort + blick) })
		if t >= naechst then
			naechst += 1 / k.werte.rate
			table.insert(post, { an, nil, ort + blick * 3 })
		end
		while post[1] and post[1][1] <= t do
			local m = table.remove(post, 1)
			if m[2] then
				k.wurzel.CFrame = m[2]
			else
				k.ammo, k.ladenBis = 25, 0
				schuesse += 1
				Schuss.OnServerEvent:Fire(sp, { { pos = m[3] } })
				if (k.schussSperre or 0) > t then gesperrt += 1 end
			end
		end
	end)
	pruefe("Schummel-Schutz: Wer ehrlich im Sprint eng um eine Mauer läuft und dabei feuert, wird nicht gesperrt, auch wenn die Leitung bis 0,5 s stockt", schuesse > 400 and runden > 8 and gesperrt == 0,
		string.format("%d Runden um die Mauer, %d Schüsse, %d gesperrt", runden, schuesse, gesperrt))
	aufraeumen()
end

-- 6d3) Derselbe Sprung mit einem Umweg unter dem Boden: Dort stehen keine Mauern im Weg. Bis R-3.3 trafen so 24 von 24 Schüssen auf 12 Karten.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	local schwere = workspace.Gravity
	workspace.Gravity = 93.75
	local getroffen, los = 0, 0
	for i, tief in { -0.5, -3.2, -6 } do
		leereKarte({ { 99, 20, 2, 80, 0, 14 } })
		local k, sp = spielerDa("Keller" .. i, 5340 + i, V3.new(-40, 3.2, 0))
		local z = spielerDa("Kellerziel" .. i, 5350 + i, V3.new(20, 3.2, 0))
		Kampf.waffeSetzen(k, 8)
		M.lauf(3.5)
		z.hp, z.maxHp, z.schutzBis = 1e6, 1e6, 0
		local fern = z.wurzel.Position
		k.wurzel.CFrame = M.CFrame.new(15, tief, 0)
		M.lauf(0.9)
		k.wurzel.CFrame = M.CFrame.lookAt(V3.new(15, fern.Y, 0), fern)
		los += 1
		Schuss.OnServerEvent:Fire(sp, { { pos = fern + V3.new(-0.7, 0, 0), teil = z.figur:FindFirstChild("Rumpf") } }, 8)
		if z.hp < 1e6 then getroffen += 1 end
		aufraeumen()
	end
	pruefe("Schummel-Schutz: Auch unter dem Boden hindurch kommt niemand hinter die Mauer zum Schuss", getroffen == 0 and los == 3, getroffen .. " von " .. los .. " trafen")
	workspace.Gravity = schwere
end
-- 6d4) Das Zurückstellen nach dem Fliegen ist der Server, kein zweiter Verstoß
do
	local schwere = workspace.Gravity
	workspace.Gravity = 93.75
	leereKarte({ { 99, 20, 2, 80, 0, 9 } })
	local k = spielerDa("Schweber", 5360, V3.new(-12, 3.2, 0))
	Kampf.waffeSetzen(k, 1)
	M.lauf(2)
	local Z = Kampf.SCHUTZ.zaehler
	local tempo, flug, start = Z.tempo, Z.flug, M.jetzt()
	M.lauf(4, function()
		if Z.flug > flug then return end
		local t = M.jetzt() - start
		k.wurzel.CFrame = M.CFrame.new(-12 + math.min(t * 20, 30), 2.3 + math.min(6.5, t * 25), 0)
	end)
	pruefe("Schummel-Schutz: Das Zurückstellen nach dem Fliegen zählt nur einmal, nicht noch einmal als zu schnell", Z.flug == flug + 1 and Z.tempo == tempo, (Z.flug - flug) .. " Flug, " .. (Z.tempo - tempo) .. " Tempo")
	aufraeumen()
	workspace.Gravity = schwere
end
-- 6d5) In den Boden gesunken durch die Mauer gelaufen: Die Mauer zählt erst ab 0,3 Studs Höhe, darunter ging es langsam mitten hindurch
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	local schwere = workspace.Gravity
	workspace.Gravity = 93.75
	local getroffen, los = 0, 0
	for i, tief in { -0.5, 0.1, 0.25 } do
		leereKarte({ { 97, 20, 6, 80, 0, 14 } })
		local k, sp = spielerDa("Sinker" .. i, 5370 + i, V3.new(-20, 3.2, 0))
		local z = spielerDa("Sinkerziel" .. i, 5380 + i, V3.new(25, 3.2, 0))
		Kampf.waffeSetzen(k, 8)
		M.lauf(3.5)
		z.hp, z.maxHp, z.schutzBis = 1e6, 1e6, 0
		local fern, mauer, x = z.wurzel.Position, Kampf.SCHUTZ.zaehler.mauer, -20
		M.lauf(3, function()
			if Kampf.SCHUTZ.zaehler.mauer > mauer then return end
			x = math.min(19, x + 0.45)
			k.wurzel.CFrame = M.CFrame.lookAt(V3.new(x, tief, 0), V3.new(25, tief, 0))
		end)
		k.wurzel.CFrame = M.CFrame.lookAt(V3.new(k.wurzel.Position.X, fern.Y, 0), fern)
		los += 1
		Schuss.OnServerEvent:Fire(sp, { { pos = fern + V3.new(-0.7, 0, 0), teil = z.figur:FindFirstChild("Rumpf") } }, 8)
		if z.hp < 1e6 then getroffen += 1 end
		aufraeumen()
	end
	pruefe("Schummel-Schutz: Auch in den Boden gesunken läuft niemand durch eine Mauer", getroffen == 0 and los == 3, getroffen .. " von " .. los .. " trafen")
	workspace.Gravity = schwere
end

-- 6e) Raketenwerfer: Fällt das Ziel, während die Meldung unterwegs ist, geht die Rakete dort hoch, wo es eben noch stand – nicht irgendwo dahinter.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	leereKarte({})
	local k, sp = spielerDa("Schütze", 5083, V3.new(-30, 2.3, 0))
	local a = spielerDa("Vorderster", 5084, V3.new(10, 2.3, 0))
	local neben = { (spielerDa("Links", 5085, V3.new(10, 2.3, 4))), (spielerDa("Rechts", 5086, V3.new(10, 2.3, -4))) }
	local function rakete(pos: any, vorherWeg: number?): (number, number)
		Kampf.aufstellen(k, V3.new(-30, 2.3, 0))
		Kampf.aufstellen(a, V3.new(10, 2.3, 0))
		for i, n in neben do Kampf.aufstellen(n, V3.new(10, 2.3, if i == 1 then 4 else -4)) end
		Kampf.waffeSetzen(k, 10)
		M.lauf(1)
		for _, x in { a, neben[1], neben[2] } do x.hp, x.maxHp, x.schutzBis = 1000, 1000, 0 end
		k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.ladenEnde = 1, -100, 0, 0, 0, 0
		local ort = a.wurzel.Position
		if vorherWeg then
			Kampf.tot(a, neben[1])
			Kampf.figurWeg(a)
			M.lauf(vorherWeg)
			for _, x in neben do x.hp = 1000 end
		end
		Schuss.OnServerEvent:Fire(sp, { { pos = ort + pos, teil = if a.figur then a.figur:FindFirstChild("Rumpf") else nil } })
		return 1000 - neben[1].hp, 1000 - neben[2].hp
	end
	local l1, r1 = rakete(V3.new(-1.3, 0, 0))
	local l2, r2 = rakete(V3.new(-1.3, 0, 0), 0.12)
	local l3, r3 = rakete(V3.new(-1.3, 0, 0), 1.5) -- wer schon länger weg ist, zählt nicht mehr: sonst ließe sie sich überall in der Luft zünden
	pruefe("Raketenwerfer: Fällt das Ziel 0,12 s vor der Meldung, trifft die Rakete trotzdem alle daneben – 1,5 s später nicht mehr", l1 > 20 and r1 > 20 and math.abs(l2 - l1) < 1 and math.abs(r2 - r1) < 1 and l3 == 0 and r3 == 0,
		string.format("Ziel lebt: %.0f/%.0f, eben gefallen: %.0f/%.0f, lange weg: %.0f/%.0f", l1, r1, l2, r2, l3, r3))
	aufraeumen()
end

-- 6f) Gun Game: Der ganze Schuss gilt für die Waffe, mit der er abgegeben wurde – auch wenn schon die erste Kugel jemanden zerstört und es die nächste Waffe gibt.
do
	local Netz = holen("shared/Netz")
	local Schuss, Effekt = Netz.holen("Schuss"), Netz.holen("Effekt")
	leereKarte({})
	Kampf.modus = "gg"
	local k, sp = spielerDa("Schütze", 5087, V3.new(-8, 2.3, 0))
	local a = spielerDa("Vorn", 5088, V3.new(4, 2.3, 0))
	local b = spielerDa("Daneben", 5089, V3.new(4, 2.3, 3))
	local bot = Kampf.neu({ name = "Blechbot", bot = true, stufe = "normal" })
	bot.ups = {}
	local echt = M.meta.METH.FireClient
	local spuren: { any } = {}
	M.meta.METH.FireClient = function(s: any, an: any, art: any, e: any, ...)
		if s == Effekt and art == "spur" then table.insert(spuren, e) end
		return echt(s, an, art, e, ...)
	end
	local function schuss(folge: { number }, faellt: boolean): (number, number, number, number)
		Kampf.ggFolge = folge
		k.ggStufe, k.k = 1, 0
		Kampf.aufstellen(k, V3.new(-8, 2.3, 0))
		Kampf.aufstellen(a, V3.new(4, 2.3, 0))
		Kampf.aufstellen(b, V3.new(4, 2.3, 3))
		M.lauf(1)
		k.wurzel.CFrame = M.CFrame.lookAt(k.wurzel.Position, a.wurzel.Position)
		for _, x in { a, b } do x.maxHp, x.schutzBis, x.hp = 1000, 0, 1000 end
		if faellt then a.hp = 1 end
		k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis, k.ladenEnde, k.blickGut = -100, 0, 0, 0, 0, 0
		table.clear(spuren)
		local l = { { pos = a.wurzel.Position + V3.new(-1.2, 0, 0), teil = a.figur:FindFirstChild("Rumpf") } }
		for _ = 1, 7 do table.insert(l, { pos = b.wurzel.Position + V3.new(-1.2, 0, 0), teil = b.figur:FindFirstChild("Rumpf") }) end
		Schuss.OnServerEvent:Fire(sp, l)
		local e = spuren[1] or { wi = 0, nach = {} }
		return 1000 - b.hp, e.wi, #e.nach, k.wi
	end
	local dLebt, _, _, wLebt = schuss({ 4, 3, 1 }, false)
	local dFaellt, wBild, kugeln, wDanach = schuss({ 4, 3, 1 }, true)
	local dSchummel, wBild2, kugeln2, wDanach2 = schuss({ 5, 4, 1 }, true) -- acht Treffer mit der AK-47 gemeldet (die hat eine Kugel), die nächste Waffe ist die Schrotflinte
	M.meta.METH.FireClient = echt
	pruefe("Gun Game: Zerstört die erste Schrotkugel einen Gegner, treffen die anderen sieben noch den daneben; die anderen sehen acht Kugeln der Schrotflinte, danach gibt es die nächste Waffe",
		dLebt > 20 and math.abs(dFaellt - dLebt) < 0.01 and wBild == 4 and kugeln == 8 and wLebt == 4 and wDanach == 3, string.format("Schaden daneben %.0f und %.0f, Bild: Waffe %d mit %d Kugeln, danach Waffe %d", dLebt, dFaellt, wBild, kugeln, wDanach))
	pruefe("Gun Game: Mit einer Waffe, die eine Kugel hat, zählen gemeldete Zusatzkugeln nie – auch nicht, wenn die nächste Waffe acht hat", dSchummel == 0 and wBild2 == 5 and kugeln2 == 1 and wDanach2 == 4,
		string.format("Schaden daneben %.0f, Bild: Waffe %d mit %d Kugeln, danach Waffe %d", dSchummel, wBild2, kugeln2, wDanach2))
	aufraeumen()
	Kampf.modus, Kampf.ggFolge = "dm", {}
end

-- 6f2) Gun Game: Schüsse, die noch mit der vorigen Waffe abgegeben wurden, kommen bei langsamer Leitung erst nach dem Wechsel an. Sie gelten nicht mehr:
--      Sonst zählten sie mit den Werten der neuen Waffe und nähmen ihr eine Kugel, die der Spieler auf seinem Bildschirm noch hat.
do
	local Schuss = holen("shared/Netz").holen("Schuss")
	leereKarte({})
	Kampf.modus, Kampf.ggFolge = "gg", { 5, 6, 3 }
	local k, sp = spielerDa("Schütze", 5340, V3.new(-8, 2.3, 0))
	local a = spielerDa("Vorn", 5341, V3.new(4, 2.3, 0))
	local b = spielerDa("Daneben", 5342, V3.new(4, 2.3, 3))
	k.ggStufe, k.k = 1, 0
	Kampf.ausruestung(k)
	M.lauf(1.2)
	k.wurzel.CFrame = M.CFrame.lookAt(k.wurzel.Position, a.wurzel.Position)
	for _, x in { a, b } do x.maxHp, x.schutzBis, x.hp = 1000, 0, 1000 end
	a.hp = 1
	local function feuern(z: any, wi: number?): (number, number)
		local hp, ammo = z.hp, k.ammo
		Schuss.OnServerEvent:Fire(sp, { { pos = z.wurzel.Position + V3.new(-1.2, 0, 0), teil = z.figur:FindFirstChild("Rumpf") } }, wi)
		return hp - z.hp, ammo - k.ammo
	end
	Schuss.OnServerEvent:Fire(sp, { { pos = a.wurzel.Position + V3.new(-1.2, 0, 0), teil = a.figur:FindFirstChild("Rumpf") } }, 5)
	local neu, voll = k.wi, k.ammo
	M.lauf(0.18)
	local dAlt, kAlt = feuern(b, 5) -- unterwegs gewesen: noch mit der AK-47
	M.lauf(0.18)
	local dNeu, kNeu = feuern(b, 6)
	M.lauf(0.18)
	local dOhne, kOhne = feuern(b, nil) -- ohne Angabe zählt der Schuss wie bisher
	M.lauf(1.2)
	local dSpaet, kSpaet = feuern(b, 5) -- lange nach dem Wechsel hilft eine falsche Nummer niemandem: es zählt immer die Waffe, die der Server kennt
	pruefe("Gun Game: Ein Schuss, der noch mit der vorigen Waffe unterwegs war, zählt nicht mit der neuen und kostet sie keine Kugel; die eigenen Schüsse der neuen Waffe zählen alle",
		neu == 6 and voll == 30 and dAlt == 0 and kAlt == 0 and dNeu > 5 and kNeu == 1 and dOhne == dNeu and kOhne == 1 and dSpaet == dNeu and kSpaet == 1,
		string.format("neue Waffe %d; alter Schuss: %.0f Schaden, %d Kugeln; neue: %.0f, %d; ohne Nummer: %.0f, %d; später: %.0f, %d", neu, dAlt, kAlt, dNeu, kNeu, dOhne, kOhne, dSpaet, kSpaet))
	aufraeumen()
	Kampf.modus, Kampf.ggFolge = "dm", {}
end

-- 6g) Zombies: Eine Wand dazwischen schützt vor Hieb und Zünder; die Kante der Kiste, auf der man steht, nicht.
do
	local function schaden(teile: any, art: number, ich: any, er: any, sek: number): number
		leereKarte(teile)
		Kampf.modus = "zm"
		local k = spielerDa("Mensch", 5090, ich)
		local z = Kampf.neu({ name = "Zombie", zombie = true, art = art })
		Kampf.aufstellen(z, V3.new(60, 2.3, 40)) -- erst weit weg: Ein Zünder ginge sonst schon beim Aufstellen hoch
		M.lauf(0.3)
		k.hp, k.maxHp, k.schutzBis = 1e6, 1e6, 0
		local hp = 1e6
		local n = 0
		M.lauf(sek, function()
			if z.lebt and z.wurzel then z.wurzel.CFrame = M.CFrame.new(er) end
			k.wurzel.CFrame = M.CFrame.new(ich)
			k.pruefFigur, k.flugFigur = nil, nil
			if k.hp < hp then n += hp - k.hp end
			hp = k.hp
		end)
		aufraeumen()
		return n
	end
	local WAND = { { 100, 20, 1, 80, 0, 14 } }
	local hiebWand, hiebFrei = schaden(WAND, 1, V3.new(-1.4, 2.3, 0), V3.new(2.4, 2.3, 0), 6), schaden({}, 1, V3.new(-1.4, 2.3, 0), V3.new(2.4, 2.3, 0), 6)
	local zuendWand, zuendFrei = schaden(WAND, 4, V3.new(-1.4, 2.3, 0), V3.new(2.4, 2.3, 0), 3), schaden({}, 4, V3.new(-1.4, 2.3, 0), V3.new(2.4, 2.3, 0), 3)
	local kiste = schaden({ { 96, 56, 4, 8, 0, 3 } }, 1, V3.new(-1.2, 5.3, 0), V3.new(1.6, 2.3, 0), 6)
	pruefe("Zombies: Hieb und Zünder treffen niemanden hinter einer Wand, im Freien und auf einer Kiste schon", hiebWand == 0 and zuendWand == 0 and hiebFrei > 20 and zuendFrei > 20 and kiste > 20,
		string.format("Hieb: Wand %.0f, frei %.0f, auf der Kiste %.0f; Zünder: Wand %.0f, frei %.0f", hiebWand, hiebFrei, kiste, zuendWand, zuendFrei))
	Kampf.modus = "dm"
end

-- 6h) Zombies: Mitten auf einem 8 Studs hohen, 10 Studs breiten Dach reicht vom Boden aus kein Hieb hin, auch nicht aus dem Sprung. Bis R-3.3 sprang erst ab 9 Studs Höhe einer hinauf:
--     An 18 Orten auf 7 Karten stand man in Zombies völlig sicher. Auf einer Kiste, an die sie heranreichen, springt weiter keiner hinauf.
do
	local function belagert(hoch: number, breit: number, sek: number): (number, number)
		leereKarte({ { 100 - breit / 2, 60 - breit / 2, breit, breit, 0, hoch } })
		Kampf.modus = "zm"
		local k = spielerDa("Mensch", 5330, V3.new(0, hoch + 2.3, 0))
		k.wurzel.CFrame = M.CFrame.new(0, hoch + 2.3, 0)
		local rudel = {}
		for i = 1, 3 do
			local z = Kampf.neu({ name = "Zombie", zombie = true, art = 1 })
			Kampf.aufstellen(z, V3.new(20 + i * 3, 2.3, 10 * i - 20))
			table.insert(rudel, z)
		end
		k.hp, k.maxHp, k.schutzBis = 1e6, 1e6, 0
		local hiebe, hp, oben = 0, 1e6, 0
		M.lauf(sek, function()
			k.wurzel.CFrame = M.CFrame.new(0, hoch + 2.3, 0)
			k.pruefFigur, k.flugFigur = nil, nil
			if k.hp < hp then hiebe += 1 end
			hp = k.hp
			local n = 0
			for _, z in rudel do if z.wurzel and z.wurzel.Position.Y > hoch + 1.5 then n += 1 end end
			oben = math.max(oben, n)
		end)
		aufraeumen()
		return hiebe, oben
	end
	local dachHiebe, dachOben = belagert(8.1, 10, 20)
	local kisteHiebe, kisteOben = belagert(3, 4, 20)
	pruefe("Zombies: Auch mitten auf einem 8 Studs hohen Dach ist niemand sicher – nach einigen Sekunden springt einer hinauf; auf eine Kiste, an die sie heranreichen, springt keiner",
		dachHiebe > 0 and dachOben >= 1 and kisteHiebe > 5 and kisteOben == 0, string.format("Dach: %d Hiebe, %d oben; Kiste: %d Hiebe, %d oben", dachHiebe, dachOben, kisteHiebe, kisteOben))
	Kampf.modus = "dm"
end

-- 6i) Zombie-Laden: Wer die Waffe schon in der Hand hat, zahlt nicht noch einmal und behält seine Aufsätze. (Bis R-3.3 kostete die eigene AK-47 mit Aufsätzen dort
--     1.750 Punkte, und man hatte danach eine ohne: 25 statt 43 Schuss.)
do
	local Meldung = holen("shared/Netz").holen("Meldung")
	leereKarte({})
	Kampf.modus = "zm"
	local k, sp = spielerDa("Kunde", 5345, V3.new(0, 2.3, 0))
	local echt = M.meta.METH.FireClient
	local gesagt: { string } = {}
	M.meta.METH.FireClient = function(s: any, an: any, text: any, ...)
		if s == Meldung and an == sp then table.insert(gesagt, tostring(text)) end
		return echt(s, an, text, ...)
	end
	k.punkte, k.ausgegeben = 8000, 0
	Kampf.waffeSetzen(k, 5, { 3, 3, 3, 3 })
	local magEigen = k.werte.mag
	k.ammo = 7
	Kampf.zmKauf(sp, 5)
	local nach1, mag1, ammo1 = k.punkte, k.werte.mag, k.ammo
	Kampf.zmKauf(sp, 6)
	local nach2, wi2 = k.punkte, k.wi
	Kampf.zmKauf(sp, 6)
	local nach3 = k.punkte
	M.meta.METH.FireClient = echt
	pruefe("Zombie-Laden: Die Waffe, die man schon in der Hand hat, kostet nichts und behält ihre Aufsätze, mit einer Meldung, warum; eine andere kauft man wie immer",
		nach1 == 8000 and mag1 == magEigen and ammo1 == 7 and gesagt[1] == "Diese Waffe hast du schon" and nach2 == 6000 and wi2 == 6 and nach3 == 6000 and k.ausgegeben == 2000,
		string.format("8000 → %d (Magazin %d statt %d) → %d → %d Punkte, Meldung „%s“", nach1, mag1, magEigen, nach2, nach3, tostring(gesagt[1])))
	aufraeumen()
	Kampf.modus = "dm"
end

-- 7) Stärke der Bots: richtet sich nach dem Spieler, bleibt in Grenzen, Anfänger bekommen leichte
do
	leereKarte({})
	local Spielstand = holen("server/Spielstand")
	local echt = Spielstand.level
	local level = 1
	Spielstand.level = function() return level end
	local k, sp = spielerDa("Lehrling", 5002, V3.new(-60, 3.2, 0))
	local bot = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
	bot.ups, bot.neigung = {}, 0
	Kampf.aufstellen(bot, V3.new(60, 3.2, 0))
	local function runde(siege: number, tode: number)
		for _ = 1, siege do
			bot.lebt = true
			Kampf.tot(bot, k)
			Kampf.aufstellen(bot, V3.new(60, 3.2, 0))
		end
		for _ = 1, tode do
			Kampf.tot(k, bot)
			Kampf.aufstellen(k, V3.new(-60, 3.2, 0))
		end
	end
	local a0 = Kampf.botWerte(bot, k)
	runde(60, 0)
	local a1 = Kampf.botWerte(bot, k)
	local leicht, normal = D.BOTSTUFE.leicht, D.BOTSTUFE.normal
	pruefe("Bot-Stärke: Level 1 bis 3 bekommt leichte Bots – auch nach 60 Abschüssen noch deutlich unter „normal“", a0.react > 0.6 and a0.dm < 0.62 and a1.react >= normal.react + (leicht.react - normal.react) * 0.55 and a1.err > normal.err,
		string.format("Reaktion %.2f s, danach %.2f s (leicht %.2f, normal %.2f)", a0.react, a1.react, leicht.react, normal.react))
	level = 20
	Kampf.koennenSetzen(sp, 1)
	runde(6, 4)
	local gleich = Kampf.koennen(sp)
	runde(100, 0)
	local oben = Kampf.botWerte(bot, k)
	runde(0, 100)
	local unten = Kampf.botWerte(bot, k)
	pruefe("Bot-Stärke: wer 1,5-mal so oft trifft wie er fällt, behält seine Bots; Siege machen sie stärker, Tode leichter, nie über „meister“ oder unter „leicht“",
		math.abs(gleich - 1) < 0.01 and Kampf.MEISTER ~= nil and math.abs(oben.react - Kampf.MEISTER.react) < 1e-6 and math.abs(oben.err - D.BOTSTUFE.schwer.err / 2) < 1e-6 and oben.dm == D.BOTSTUFE.schwer.dm and math.abs(unten.react - leicht.react) < 1e-6,
		string.format("Können nach 6:4 %.2f, Reaktion oben %.2f s, unten %.2f s", gleich, oben.react, unten.react))
	Spielstand.level = echt
	aufraeumen()
end

-- 7a) Abschuss heilt: +30 Leben in Deathmatch, Team-Deathmatch und Gun Game, nie über das volle Leben und nie nach dem eigenen Tod; in den anderen Spielarten nicht
do
	leereKarte({})
	local k = spielerDa("Sieger", 5010, V3.new(-60, 3.2, 0))
	local bot = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
	local opfer = Kampf.neu({ name = "Opfer", bot = true, stufe = "normal", botWaffe = 2 })
	k.team, bot.team, opfer.team = 0, 0, 1
	bot.ups, opfer.ups = {}, {}
	Kampf.aufstellen(bot, V3.new(-60, 3.2, 20))
	local folge = Kampf.ggFolge
	Kampf.ggFolge = { 2, 2, 2, 2, 2, 2, 2, 2, 2 }
	local falsch, zeilen = 0, {}
	for _, fall in { { "dm", 40, 70 }, { "tdm", 40, 70 }, { "gg", 40, 70 }, { "dm", 85, 100 }, { "bz", 40, 40 }, { "kl", 40, 40 }, { "rk", 40, 40 } } do
		Kampf.modus = fall[1]
		for _, t in { k, bot } do
			if fall[1] == "kl" then t.ups = {} t.werte.p = nil end
			Kampf.aufstellen(opfer, V3.new(60, 3.2, 0))
			t.ggStufe, t.hp = 1, fall[2]
			t.hum.Health = t.hp
			Kampf.tot(opfer, t)
			if t.hp ~= fall[3] or t.hum.Health ~= fall[3] then
				falsch += 1
				table.insert(zeilen, string.format("%s %s: %d → %d", fall[1], t.name, fall[2], t.hp))
			end
		end
	end
	-- Seine Rakete trifft noch, als er selbst schon gefallen ist
	Kampf.modus = "dm"
	Kampf.aufstellen(opfer, V3.new(60, 3.2, 0))
	Kampf.tot(k, nil)
	local hp = k.hp
	Kampf.tot(opfer, k)
	pruefe("Abschuss bringt 30 Leben in dm, tdm und gg, Spielern wie Bots; höchstens bis zum vollen Leben, nicht in Blitz, Klassik und Raketenkrieg, nicht nach dem eigenen Tod", falsch == 0 and k.hp == hp and not k.lebt,
		if falsch == 0 then "40 → 70, 85 → 100" else table.concat(zeilen, ", "))
	Kampf.ggFolge = folge
	aufraeumen()
end

-- 7b) Was ein Bot merkt: Er sieht 80° nach jeder Seite. Von hinten merkt er nur, wer näher als 12 Studs ist oder eben geschossen hat (90 Studs, mit Schalldämpfer 25)
do
	leereKarte({})
	local function merkt(ort: any, wie: string?): boolean
		local b = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
		local z = Kampf.neu({ name = "Ziel", bot = false })
		b.ups, z.ups = {}, {}
		Kampf.aufstellen(z, ort)
		Kampf.aufstellen(b, V3.new(0, 3.2, 0))
		b.ausricht.CFrame = M.CFrame.lookAt(V3.zero, V3.new(0, 0, -1)) -- schaut nach −Z
		b.wurzel.CFrame = M.CFrame.lookAt(b.wurzel.Position, b.wurzel.Position + V3.new(0, 0, -1))
		if wie then
			z.werte.sil = wie == "leise"
			z.knallOrt, z.knallZeit = ort, M.jetzt()
		end
		M.lauf(0.13) -- genau ein Denkschritt
		local da = b.ki.ziel == z
		aufraeumen()
		return da
	end
	local vorn, seite, hinten, nah = merkt(V3.new(5, 3.2, -40)), merkt(V3.new(30, 3.2, -10)), merkt(V3.new(5, 3.2, 40)), merkt(V3.new(0, 3.2, 9))
	local laut, leise, leiseNah = merkt(V3.new(5, 3.2, 40), "laut"), merkt(V3.new(5, 3.2, 40), "leise"), merkt(V3.new(5, 3.2, 20), "leise")
	pruefe("Bot sieht nach vorn und zur Seite, nicht hinter sich; von hinten merkt er, wer ganz nah ist oder schießt (Schalldämpfer: nur aus der Nähe)", vorn and seite and not hinten and nah and laut and not leise and leiseNah,
		string.format("vorn %s, seitlich %s, hinten %s, hinten nah %s, Schuss hinten %s, leiser Schuss 40 Studs %s, 20 Studs %s", tostring(vorn), tostring(seite), tostring(hinten), tostring(nah), tostring(laut), tostring(leise), tostring(leiseNah)))
end

-- 7c) Deckung: Beim Nachladen und mit wenig Leben geht er hinter die Mauer in der Nähe, hockt dort und kommt danach wieder hoch
do
	local lage: { [string]: any } = {}
	for _, fall in { "laden", "knapp" } do
		-- eine kurze Mauer 8 Studs neben ihm
		leereKarte({ { 96, 66, 4, 16, 0, 10 } })
		local z = Kampf.neu({ name = "Ziel", bot = false })
		z.ups = {}
		Kampf.aufstellen(z, V3.new(-45, 3.2, 6))
		local b = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 6 })
		b.ups = {}
		Kampf.aufstellen(b, V3.new(4, 3.2, -2))
		b.ausricht.CFrame = M.CFrame.lookAt(b.wurzel.Position, z.wurzel.Position).Rotation
		b.wurzel.CFrame = M.CFrame.lookAt(b.wurzel.Position, z.wurzel.Position)
		z.schutzBis, b.schutzBis = 1e9, 1e9
		M.lauf(0.3)
		if fall == "laden" then
			b.ammo = 0
			Kampf.nachladen(b)
		else
			b.hp = 25
		end
		local verdeckt, tief, zahl = 0, 0, 0
		M.lauf(0.7)
		for _ = 1, 10 do
			M.lauf(0.1)
			if fall == "laden" and b.ladenBis <= M.jetzt() then break end -- fertig geladen: Jetzt darf er wieder heraus
			zahl += 1
			if not Kampf.sicht(z.wurzel.Position + V3.new(0, 1.45, 0), b.wurzel.Position + V3.new(0, 1.45, 0)) then verdeckt += 1 end
			if b.hum.HipHeight < 0.6 then tief += 1 end
		end
		b.hp = 100
		M.lauf(6)
		lage[fall] = { verdeckt = verdeckt, tief = tief, zahl = zahl, voll = b.ammo > 0, wieder = b.ki.duckt ~= true or b.ki.ziel == z }
		aufraeumen()
	end
	local a, c = lage.laden, lage.knapp
	pruefe("Bot lädt in Deckung nach und zieht sich mit wenig Leben dorthin zurück, geduckt; danach kämpft er weiter", a.zahl >= 4 and a.verdeckt >= a.zahl - 2 and c.verdeckt >= 7 and a.tief >= a.zahl - 3 and a.tief >= 2 and c.tief >= 4 and a.voll and a.wieder and c.wieder,
		string.format("verdeckt %d von %d (beim Laden) und %d von 10, geduckt %d und %d", a.verdeckt, a.zahl, c.verdeckt, a.tief, c.tief))
end

-- 7d) Bots untereinander: in Deathmatch so stark wie die Menschen im Mittel, in Teams immer „normal“. Ohne Gegner in Sicht läuft er nie genau zu einem hin
do
	leereKarte({ { 95, 0, 10, 100, 0, 12 } }) -- hinten ist ein Durchgang frei
	local Spielstand = holen("server/Spielstand")
	local echt = Spielstand.level
	Spielstand.level = function() return 20 end
	local _, sp = spielerDa("Lehrling", 5011, V3.new(60, 3.2, 0))
	Kampf.koennenSetzen(sp, 0)
	M.lauf(1.1)
	local a, b = Kampf.neu({ name = "A", bot = true, stufe = "normal", botWaffe = 2 }), Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
	a.neigung, b.neigung = 0, 0
	local dm = Kampf.botWerte(a, b).react
	Kampf.modus = "tdm"
	local tdm = Kampf.botWerte(a, b).react
	pruefe("Bots untereinander: in Deathmatch passend zu den Menschen, in Teams „normal“", math.abs(dm - D.BOTSTUFE.leicht.react) < 1e-6 and math.abs(tdm - D.BOTSTUFE.normal.react) < 1e-6, string.format("Reaktion %.2f s und %.2f s", dm, tdm))
	Spielstand.level = echt
	aufraeumen()
	Kampf.modus = "dm"
	local genau, zahl = 0, 0
	local z = Kampf.neu({ name = "Ziel", bot = false })
	z.ups = {}
	Kampf.aufstellen(z, V3.new(60, 3.2, 10))
	for _ = 1, 40 do
		local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
		k.ups = {}
		Kampf.aufstellen(k, V3.new(-60, 3.2, 0))
		M.lauf(0.13)
		if k.ki.wp then
			zahl += 1
			if (k.ki.wp - z.wurzel.Position).Magnitude < 0.5 then genau += 1 end
		end
		Kampf.entfernen(k)
	end
	pruefe("Bot ohne Gegner in Sicht läuft nie genau zu einem hin, den er nicht kennen kann", zahl >= 35 and genau == 0, genau .. " von " .. zahl)
	aufraeumen()
end

-- 7e) Zielen: Am Anfang eines Kampfes ungenauer als nach einer Sekunde; auf einen Rennenden hält er nicht vor (die Kugel ist sofort da)
do
	leereKarte({})
	local z = Kampf.neu({ name = "Ziel", bot = false })
	z.ups = {}
	Kampf.aufstellen(z, V3.new(0, 3.2, -30))
	local METH = M.meta.METH
	local strahl = METH.Raycast
	local summe, zahl, vorn = { 0, 0 }, { 0, 0 }, 0
	for i = 1, 60 do
		local b = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
		b.ups = {}
		Kampf.aufstellen(b, V3.new(0, 3.2, 0))
		b.stunBis = M.jetzt() + 1e9
		b.ki.ziel, b.ki.gesehen, b.ki.schreck, b.ki.seiteBis = z, M.jetzt() - (if i % 2 == 0 then 0.35 else 3), 0, 1e9
		z.schutzBis = 1e9
		local j = i % 2 + 1
		METH.Raycast = function(s: any, von: any, r: any, p: any)
			if p and p.FilterType == M.Enum.RaycastFilterType.Exclude then
				local soll = z.wurzel.Position + V3.new(0, 0.3, 0) - von
				summe[j] += math.abs(math.atan2(r.X, -r.Z) - math.atan2(soll.X, -soll.Z))
				zahl[j] += 1
			end
			return strahl(s, von, r, p)
		end
		b.stunBis = 0
		M.lauf(0.13)
		METH.Raycast = strahl
		Kampf.entfernen(b)
	end
	local frueh, spaet = summe[1] / math.max(1, zahl[1]), summe[2] / math.max(1, zahl[2])
	pruefe("Bot zielt am Anfang eines Kampfes deutlich ungenauer als später", zahl[1] >= 20 and zahl[2] >= 20 and frueh > spaet * 1.3, string.format("Abweichung im Mittel %.1f° und %.1f° (%d und %d Schüsse)", math.deg(frueh), math.deg(spaet), zahl[1], zahl[2]))
	aufraeumen()
end

-- 8) Bot in einem engen Gang, Gegner im Blick: kein Zappeln (Laufrichtung kippt höchstens 1-mal je Sekunde).
--    Zwischen hohen Mauern (8 Studs) und zwischen niedrigen Kisten (3 Studs – darüber sieht man hinweg).
do
	local schlimm, welche = 0, ""
	for _, fall in { { 3.2, 8 }, { 4.2, 8 }, { 5.2, 8 }, { 6.5, 8 }, { 3.2, 3 }, { 4.2, 3 }, { 5.2, 3 }, { 6.5, 3 } } do
		local breite, hoehe = fall[1], fall[2]
		leereKarte({ { 20, 40, 160, 20 - breite / 2, 0, hoehe }, { 20, 60 + breite / 2, 160, 20 - breite / 2, 0, hoehe } })
		local z = Kampf.neu({ name = "Ziel", bot = false })
		z.ups = {}
		Kampf.aufstellen(z, V3.new(20, 3.2, 0))
		local b = Kampf.neu({ name = "B", bot = true, stufe = "schwer", botWaffe = 2 })
		b.ups = {}
		Kampf.aufstellen(b, V3.new(-2, 3.2, 0))
		b.ki.ziel = z -- er hat ihn schon im Blick (sonst sähe er ihn erst, wenn er sich zu ihm umdreht)
		local kipp, vor = 0, nil
		for _ = 1, 100 do
			M.lauf(0.12)
			z.hp, z.schutzBis = 100, M.jetzt() + 9
			local l = b.hum._p._lauf
			if vor and vor.Magnitude > 0.1 and l.Magnitude > 0.1 and vor.Unit:Dot(l.Unit) < -0.5 then kipp += 1 end
			vor = l
		end
		if kipp > schlimm then schlimm, welche = kipp, breite .. " Studs breit, " .. hoehe .. " hoch" end
		aufraeumen()
	end
	pruefe("Bot im engen Gang mit Gegner im Blick zappelt nicht zwischen den Wänden (höchstens 12 Richtungswechsel in 12 s)", schlimm <= 12, "höchstens " .. schlimm .. " " .. welche)
end

-- 8b) Gegner nur durch eine schmale Lücke zu sehen: Der Bot darf dort nicht bis ans Ende des Kampfes stehen oder auf der Stelle zappeln.
--     Bis zu dieser Änderung blieb er an der Sichtkante, bis einer von beiden fiel (im Match bis 13,2 s lang).
do
	local V3 = M.Vector3
	local schlimm, welche = 0, ""
	for _, luecke in { 1, 1.6, 2.4 } do
		leereKarte({ { 95, 0, 10, 60 - luecke / 2, 0, 10 }, { 95, 60 + luecke / 2, 10, 60 - luecke / 2 - 14, 0, 10 } })
		local z = Kampf.neu({ name = "Ziel", bot = false })
		z.ups = {}
		Kampf.aufstellen(z, V3.new(30, 3.2, 0))
		local b = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 6 })
		b.ups = {}
		Kampf.aufstellen(b, V3.new(-12, 3.2, 0))
		local fleck, ab, lang = b.wurzel.Position, M.jetzt(), 0
		for _ = 1, 100 do
			M.lauf(0.12)
			z.hp, z.schutzBis = 100, M.jetzt() + 9
			local p = b.wurzel.Position
			if (p - fleck).Magnitude > 3 then fleck, ab = p, M.jetzt() end
			lang = math.max(lang, M.jetzt() - ab)
		end
		if lang > schlimm then schlimm, welche = lang, string.format("Lücke %.1f Studs", luecke) end
		aufraeumen()
	end
	pruefe("Bot mit Gegner hinter einer schmalen Lücke steht oder zappelt dort nicht länger als 4 s auf der Stelle", schlimm <= 4, string.format("längstens %.1f s, %s", schlimm, welche))
end

-- 9) Schrottkönig: Warnfläche, Stampfer mit Flächenschaden, Wand schützt, Sprung zu weit entfernten Spielern, ruft Hilfe (alles Weitere: tests/bosse.sh)
do
	leereKarte({ { 88, 56, 2, 8, 0, 12 } })
	Kampf.modus = "zm"
	local Netz = holen("shared/Netz")
	local kreise = {}
	M.spieler("Ich", 5099, true)
	Netz.holen("Effekt").OnClientEvent:Connect(function(art, e) if art == "bossflaeche" and e.form == "kreis" then table.insert(kreise, { pos = e.pos, r = e.r, sek = e.sek, zeit = M.jetzt() }) end end)
	local boss = Kampf.neu({ name = "Boss", zombie = true, art = "koenig" })
	boss.maxHp, boss.tempo, boss.hieb, boss.welle = 3000, 0.01, 20, 30
	Kampf.aufstellen(boss, V3.new(0, 3.4, 0))
	local nah, _ = spielerDa("Nah", 5003, V3.new(10, 3.2, 0))
	local hinter, _ = spielerDa("Hinter", 5004, V3.new(-11, 3.2, 0)) -- hinter der Wand
	local weit, _ = spielerDa("Weit", 5005, V3.new(40, 3.2, 40))
	for _, f in { nah, hinter, weit } do f.schutzBis = 0 end
	local gerufen = 0
	Kampf.beiRuf = function(_, n) gerufen += n end
	M.lauf(0.1)
	for n in boss.b.ab do boss.b.ab[n] = if n == "stampf" then 0 else math.huge end -- erst nur stampfen
	local vorher, trefferZeit = nah.hp, nil
	M.lauf(5.2, function()
		if nah.hp < vorher and not trefferZeit then trefferZeit = M.jetzt() end
	end)
	local e = kreise[1]
	pruefe("Schrottkönig: stampft mit Warnfläche 1,5 s vorher; wer drinsteht, bekommt 38 Schaden, hinter der Wand und weit weg nicht",
		e ~= nil and trefferZeit ~= nil and math.abs(trefferZeit - e.zeit - 1.5) < 0.25 and math.abs(nah.hp - 62) < 0.5 and hinter.hp == 100 and weit.hp == 100,
		string.format("Warnung %s s vorher, Leben nah %d, hinter Wand %d, weit %d", if e and trefferZeit then string.format("%.2f", trefferZeit - e.zeit) else "–", nah.hp, hinter.hp, weit.hp))
	Kampf.entfernen(nah)
	Kampf.entfernen(hinter)
	boss.b.lauf = 3 -- zu Fuß wären es in 18 s nur 54 Studs
	for n in boss.b.ab do boss.b.ab[n] = 0 end
	local abstandVor = (boss.wurzel.Position - weit.wurzel.Position).Magnitude
	weit.hp = 1e5
	M.lauf(18)
	-- Welche Fähigkeit drankommt, ist Zufall: Hat er bis hierher nur gesprungen und geschlagen, bekommt er noch einmal so lange (Startwert 1: erst danach gerufen)
	if gerufen == 0 then M.lauf(18) end
	local d = (boss.wurzel.Position - weit.wurzel.Position).Magnitude
	local dort = false
	for _, q in kreise do
		if (q.pos - V3.new(40, 0, 40)).Magnitude < 15 then dort = true end
	end
	pruefe("Schrottkönig: springt zu weit entfernten Spielern (Warnfläche dort, wo er landet) und ruft kleine Zombies", dort and d < 20 and gerufen >= 3,
		string.format("Abstand %.0f → %.0f, gerufen %d", abstandVor, d, gerufen))
	aufraeumen()
	Kampf.modus = "dm"
end

-- 10) Die Hänger-Zählung des Ablauf-Tests (festBild) zählt nur, wer wirklich auf der Stelle bleibt. Bis 23.12. sah sie nur alle 2 s nach: Fiel ein
--     Bot zwischen zwei Blicken und stand an fast derselben Stelle wieder auf, oder kämpfte er dazwischen, galt er als hängend (vermutlich auch
--     Raketenfeld -185/-92, Startwert 1011: Von dort kommt er mit jeder Bebauung in 0,24 s weg).
--     Hier führt die Prüfung die Figur selbst (Kampf.laeuft = false, niemand denkt), damit jeder Fall genau so eintritt.
do
	local standLetzt = { modus = "dm", karte = "Werkbank" }
	-- HAENGER-ZAEHLUNG (hier fügt werkbank.sh den Abschnitt „Festhängen“ aus tests/spiel.test.luau ein)
	FEST_ZEIGEN = false
	leereKarte({ { 106, 40, 2, 40, 0, 12 } }) -- eine Wand bei x = 6 bis 8
	Kampf.laeuft = false
	local vorn, start = V3.new(1, 0, 0), V3.new(-4, 3.2, 0)
	-- läuft sek Sekunden; je Bild führt „fuehren(k, t)“ die Figur. Alle 2 s (0,1 s nach dem Start zum ersten Mal) sieht auch festPruefen hin.
	local function szene(sek: number, fuehren: (any, number) -> ()): number
		local k = Kampf.neu({ name = "L", bot = true, stufe = "normal", botWaffe = 2 })
		k.ups = {}
		Kampf.aufstellen(k, start)
		festFaelle, laufSekunden = 0, 0
		local t0, naechste = M.jetzt(), M.jetzt() + 0.1
		M.lauf(sek, function()
			fuehren(k, M.jetzt() - t0)
			festBild()
			if M.jetzt() >= naechste then
				naechste += 2
				festPruefen()
			end
		end)
		aufraeumen()
		return festFaelle
	end
	-- a) hängt wirklich: läuft gegen die Wand, oder pendelt auf der Stelle (alle 0,1 s umgekehrt, höchstens 2 Studs)
	local wand = szene(10, function(k) k.hum:Move(vorn) end)
	local gelaufen = laufSekunden
	local pendelt = szene(10, function(k, t) k.hum:Move(if t % 0.2 < 0.1 then vorn else -vorn) end)
	-- b) hängt nicht: fällt nach 0,3 s und steht 5 s später am selben Startpunkt wieder auf (zweimal hintereinander)
	local gefallen = szene(13, function(k, t)
		local takt = t % 6
		if k.lebt and takt > 0.3 and takt < 5.9 then
			Kampf.tot(k, nil, false)
		elseif not k.lebt and takt >= 5.9 then
			Kampf.aufstellen(k, start)
		end
		if k.lebt then k.hum:Move(vorn) end
	end)
	-- c) hängt nicht: kämpft zwischen den Blicken, oder läuft 1 s weit weg und wieder zurück
	local gegner = Kampf.neu({ name = "G", bot = false })
	local kampf = szene(9, function(k, t)
		k.ki.ziel = if (t + 0.1) % 2 < 0.3 then nil else gegner
		k.hum:Move(if t % 0.2 < 0.1 then vorn else -vorn)
	end)
	local weg = szene(9, function(k, t) k.hum:Move(if t % 2 < 1 then -vorn else vorn) end)
	pruefe("Hänger-Zählung: Wer gegen eine Wand läuft oder auf der Stelle pendelt, zählt genau einmal; wer fällt und am selben Ort wieder aufsteht, kämpft oder weg- und zurückläuft, nicht",
		wand == 1 and pendelt == 1 and gefallen == 0 and kampf == 0 and weg == 0 and math.abs(gelaufen - 10) < 0.5,
		string.format("Wand %d, pendelt %d | gefallen %d, Gefecht %d, weg und zurück %d | %.1f von 10 Lauf-Sekunden", wand, pendelt, gefallen, kampf, weg, gelaufen))
	aufraeumen()
end

-- 11) Raketenkrieg an der eigenen Basis (Raketenfeld um -185/-92, zwischen Kern und Bauplätzen): 8 Verteidiger starten rund um die Stelle, die der Ablauf-Test
--     dreimal gemeldet hatte. Bauwerke stehen jedes Mal anders, dazu Brandfelder und echte Wachpunkte. Keiner bleibt länger als 4 s auf 2,5 Studs, obwohl er laufen will.
--     Ohne die Brandfeld-Regeln der Runden 23 und 24 in Raketen.luau (botPlan) hängen hier 6 bis 7 von 120.
do
	local RK = holen("server/Raketen")
	RK.start()
	Karten.bauen(1, D.RAKETENKARTE)
	Kampf.modus, Kampf.laeuft = "rk", true
	RK.aufbauen(3, M.jetzt() + 60000, 60000)
	local s, bots = RK.seiten[1], {}
	for i = 1, 8 do
		bots[i] = Kampf.neu({ name = "V" .. i, bot = true, stufe = "normal", botWaffe = 2, team = 0 })
		bots[i].ups = {}
		RK.dazu(bots[i])
	end
	local starts, haengt, erster, stand = 0, 0, "", 0
	for _ = 1, 15 do
		for _, q in s.slots do
			if q.b then RK.bauSchaden(q.b, 1e6, nil, false) end
		end
		for _ = 1, math.random(0, 6) do
			bots[1].schrott = 5000
			RK.kaufen(bots[1], math.random(0, 3))
		end
		table.clear(RK.feuer)
		s.hp = s.mhp
		local merk = {}
		for _, k in bots do
			for _ = 1, 400 do
				local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * 12
				local x, z = -183 + math.cos(a) * r, -91 + math.sin(a) * r
				if not M.blockiert(x, z) and Karten.erreichbar(x, z) then
					Kampf.aufstellen(k, V3.new(x, 3.2, z))
					k.ki.wp, k.ki.planWp, k.ki.planBis = nil, nil, nil
					k.rk.rolle, k.rk.rolleBis, k.rk.wp, k.rk.wacheBis, k.rk.haufen, k.rk.flucht = "def", M.jetzt() + 1e6, nil, nil, nil, nil
					k.schrott = 0
					merk[k] = { pos = k.wurzel.Position, seit = M.jetzt(), von = k.wurzel.Position }
					starts += 1
					break
				end
			end
		end
		local feuerAb = M.jetzt() + math.random() * 6
		for _ = 1, 84 do
			M.lauf(0.12)
			local jetzt = M.jetzt()
			if jetzt > feuerAb then
				-- ein Inferno des Gegners (10 s Brand), bis 45 Studs neben dem Kern
				feuerAb = jetzt + 5 + math.random() * 10
				local a, r = math.random() * math.pi * 2, math.random() * 45
				table.insert(RK.feuer, { pos = s.pos + V3.new(math.cos(a) * r, 0, math.sin(a) * r), r = 21.25, t = 0, T = 10, takt = 0.5, von = 1, eigner = nil })
			end
			for k, m in merk do
				k.hp, s.hp = 100, s.mhp
				local p, l = k.wurzel.Position, k.hum._p._lauf
				if l.Magnitude <= 0.1 then stand += 0.12 end
				if l.Magnitude <= 0.1 or V3.new(p.X - m.pos.X, 0, p.Z - m.pos.Z).Magnitude > 2.5 then
					m.pos, m.seit = p, jetzt
				elseif jetzt - m.seit > 4 then
					haengt += 1
					if erster == "" then erster = string.format(" – Start %.1f/%.1f, hängt bei %.1f/%.1f", m.von.X, m.von.Z, p.X, p.Z) end
					merk[k] = nil
				end
			end
		end
	end
	pruefe("Raketenkrieg: Verteidiger bleiben zwischen Kern und Bauwerken nicht hängen", starts >= 100 and haengt == 0,
		string.format("%d Starte zu je 10 s, hängt: %d, davon ruhig auf Wache %.0f s%s", starts, haengt, stand, erster))
	aufraeumen()
	RK.abbauen()
	Kampf.modus = "dm"
end

-- 12) Grafik-Stufen an der echten Lobby (Leistung.luau). Steht am Ende: „Niedrig“ nimmt der Halle Teile weg.
do
	local Lei, Lob = holen("client/Leistung"), holen("server/Lobby")
	Lob.sofort = true
	if not workspace:FindFirstChild("Lobby") then Lob.bauen() end
	local halle = workspace:FindFirstChild("Lobby")
	Lei.start()
	Lei.setze(1)
	local function lauf(sek: number) M.lauf(sek, function() game:GetService("RunService").Heartbeat:Fire(1 / 60) end) end -- die Nachbildung meldet Heartbeat nicht von selbst; „Niedrig“ räumt dort auf
	lauf(1)
	local function schrift(t: any): boolean
		for _, k in t:GetChildren() do
			if k:IsA("BillboardGui") or k:IsA("SurfaceGui") then return true end
		end
		return false
	end
	local function inStatue(t: any): boolean
		local m = t:FindFirstAncestorOfClass("Model")
		while m do
			if m.Name == "Statue" or m.Name == "Hologramm" then return true end
			m = m:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local hoefe, schilder, glieder, kleinkram = {}, {}, {}, 0
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") then
			local g = math.max(t.Size.X, t.Size.Y, t.Size.Z)
			-- die neue Halle hat fast keine Lichthöfe mehr, dafür „Feinheit“ (Gitterstäbe, Fugen, Schläuche): auch die gibt es nur auf „Hoch“
			if t.Name == "Feinheit" and t.Transparency < 1 and t:GetAttribute("Huelle") == nil and not schrift(t) then table.insert(hoefe, t) end
			if t.Name == "Lichthof" or t.Name == "PortalStrahl" then
				table.insert(hoefe, t)
			elseif schrift(t) then
				table.insert(schilder, t)
			elseif inStatue(t) then
				if g >= 0.5 then table.insert(glieder, t) end
			elseif t.CanCollide == false and t.CanQuery == false and g < 3.2 and t.Material ~= M.Enum.Material.Neon then
				kleinkram += 1
			end
		end
	end
	local function zaehlen(l: any, f: (any) -> boolean): number
		local n = 0
		for _, t in l do
			if f(t) then n += 1 end
		end
		return n
	end
	local function steht(t: any): boolean return not rawget(t, "_weg") and t:IsDescendantOf(halle) end
	local function zuSehen(t: any): boolean return steht(t) and (t.LocalTransparencyModifier or 0) == 0 end
	-- a) Mittel → Hoch
	Lei.setze(2)
	lauf(3)
	local mittel, da = zaehlen(hoefe, zuSehen), zaehlen(hoefe, steht)
	Lei.setze(1)
	lauf(3)
	local hoch = zaehlen(hoefe, zuSehen)
	pruefe("Grafik: „Mittel“ blendet Lichthöfe und Feinheiten der Lobby nur aus, „Hoch“ zeigt sie alle wieder", #hoefe > 10 and mittel == 0 and da == #hoefe and hoch == #hoefe,
		#hoefe .. " Teile: auf Mittel zu sehen " .. mittel .. ", noch da " .. da .. ", danach auf Hoch " .. hoch)
	-- b) Niedrig: kleine Zierde fällt weg, Schilder und Statuen bleiben (winzige Teile der Statuen dürfen fehlen)
	Lei.setze(3)
	lauf(5)
	local s1, g1 = zaehlen(schilder, zuSehen), zaehlen(glieder, zuSehen)
	-- (Ein Teil mit dem Kennzeichen „Huelle“ bleibt: In ihm steckt ein fester Körper, sonst stieße man an Unsichtbares – huellen.test.luau)
	local rest, restNamen = 0, {}
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and not t:GetAttribute("Huelle") and not schrift(t) and not inStatue(t) and t.CanCollide == false and t.CanQuery == false and t.Material ~= M.Enum.Material.Neon and math.max(t.Size.X, t.Size.Y, t.Size.Z) < 3.2 then
			rest += 1
			if #restNamen < 4 then table.insert(restNamen, (t.Parent and t.Parent.Name or "?") .. "/" .. t.Name) end
		end
	end
	pruefe("Grafik: Auf „Niedrig“ bleiben alle Teile mit Schrift stehen, kleine Zierde ohne Schrift fällt weg", #schilder > 5 and s1 == #schilder and kleinkram > 10 and rest == 0,
		"Schilder " .. s1 .. " von " .. #schilder .. ", Zierde " .. kleinkram .. " → " .. rest .. " " .. table.concat(restNamen, ", "))
	pruefe("Grafik: Auf „Niedrig“ behalten die Statuen Kopf, Arme und Beine", #glieder > 20 and g1 == #glieder, g1 .. " von " .. #glieder .. " Teilen ab 0,5 Studs")
	Lei.setze(1)
	Lob.abbauen()
end

-- Gehört zu 6d2, steht aber am Schluss (die Prüfung 7b hängt daran, zu welchem Augenblick sie beginnt).
-- Die Leitung steht genau an der Hausecke 1,2 s still: Für den Server sieht das aus wie ein Sprung durch die Mauer. Schießen geht danach kurz nicht (sonst hülfe es
--       Schummlern), aber zurückgestellt wird davon keiner, der es dreimal in 10 s erlebt. Wer immer wieder durch die Mauer springt, fliegt weiterhin zurück.
do
	leereKarte({ { 80, 59, 40, 2, 0, 14 } })
	local k = spielerDa("Aussetzer", 5330, V3.new(0, 3.2, 6))
	M.lauf(2)
	local Z = Kampf.SCHUTZ.zaehler
	local hoehe = k.wurzel.Position.Y
	local hier, dort = V3.new(18, hoehe, 4), V3.new(18, hoehe, -4) -- um das Ende bei x = 20 herum: gut 13 Studs Weg, 8 Studs Luftlinie
	k.wurzel.CFrame = M.CFrame.new(hier)
	M.lauf(3)
	local function sprung(weit: number)
		-- hin und her zwischen zwei Stellen, die Mauer dazwischen; die Leitung stand vorher still
		local jetzt = k.wurzel.Position
		k.wurzel.CFrame = M.CFrame.new(V3.new(18 - weit, hoehe, if jetzt.Z > 0 then dort.Z else hier.Z))
	end
	local tempo0, zurueck0 = Z.tempo, Z.zurueck
	for i = 1, 3 do
		k.hp = 1e6
		M.lauf(3)
		sprung(if i % 2 == 1 then 24 else 0)
		M.lauf(0.2)
	end
	local gesehen, zurueck1 = Z.tempo - tempo0, Z.zurueck - zurueck0
	for i = 4, 9 do
		k.hp = 1e6
		M.lauf(1.2)
		sprung(if i % 2 == 1 then 24 else 0)
		M.lauf(0.2)
	end
	pruefe("Schummel-Schutz: Drei Aussetzer an der Hausecke in 10 s stellen niemanden zurück; wer weiter durch die Mauer springt, kommt zurück", gesehen == 3 and zurueck1 == 0 and Z.zurueck - zurueck0 >= 1,
		gesehen .. " bemerkt, davon zurückgestellt " .. zurueck1 .. "; danach insgesamt " .. Z.zurueck - zurueck0)
	aufraeumen()
end

for _, w in M.warnungen do
	if string.find(w, "[Blechduell] Bot:", 1, true) or string.find(w, "[Blechduell] Zombie:", 1, true) or string.find(w, "[Blechduell] Figur:", 1, true) then
		schlecht += 1
		print("  ✗ Bot-Fehler: " .. string.sub(w, 1, 160))
		break
	end
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(if schlecht == 0 then "Alle " .. gut .. " Werkbank-Prüfungen bestanden" else "FEHLER an der Werkbank")
if schlecht > 0 then error("Werkbank fehlgeschlagen") end
