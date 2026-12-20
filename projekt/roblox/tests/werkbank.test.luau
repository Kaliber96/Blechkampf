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
