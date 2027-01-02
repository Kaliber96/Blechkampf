-- ===== Sprengungs-Prüfungen =====
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local V = M.Vector3.new
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local da = false
for _, p in knoten do if p == "server/Sprengung" then da = true end end
if not da then
	pruefe("Explosionen reißen Löcher in Wände", false, "src/server/Sprengung.luau gibt es nicht")
	print("✗ sprengung: 1 rot")
	error("rot")
end
local Karten, D, SG, Form = holen("server/Karten"), holen("shared/Daten"), holen("server/Sprengung"), holen("shared/Lochform")
local Lei, SB = holen("client/Leistung"), holen("client/Sprengbild")
SB.start()
M.karte = function() return workspace:FindFirstChild("Karte") end

-- 1) Die Rechnung: Loch + Rest = ganzer Kasten, nichts überlappt
do
	local zufall = M.Random.new(5)
	local schief, zahl = {}, 0
	for i = 1, 400 do
		local g = V(zufall:NextNumber(1, 20), zufall:NextNumber(1, 14), zufall:NextNumber(0.6, 6))
		local a = V(zufall:NextNumber(-0.7, 0.3) * g.X, zufall:NextNumber(-0.7, 0.3) * g.Y, zufall:NextNumber(-0.7, 0.3) * g.Z)
		local b = a + V(zufall:NextNumber(0.4, 6), zufall:NextNumber(0.4, 6), zufall:NextNumber(0.4, 6))
		local rest, lo, hi = Form.rest(g, a, b, ({ { 1, 2, 3 }, { 3, 2, 1 }, { 1, 3, 2 } })[i % 3 + 1], V(0.4, 0.5, 0.4))
		if not rest then continue end
		zahl += 1
		local summe = Form.raum(hi - lo)
		for j, k in rest do
			summe += Form.raum(k.g)
			for q = j + 1, #rest do
				local r = rest[q]
				local tief = math.min((k.g.X + r.g.X) / 2 - math.abs(k.m.X - r.m.X), (k.g.Y + r.g.Y) / 2 - math.abs(k.m.Y - r.m.Y), (k.g.Z + r.g.Z) / 2 - math.abs(k.m.Z - r.m.Z))
				if tief > 0.001 then table.insert(schief, i .. " überlappt") end
			end
		end
		if math.abs(summe - Form.raum(g)) > 0.01 * Form.raum(g) or #rest > 6 then table.insert(schief, i .. ": " .. #rest .. " Stücke, " .. summe / Form.raum(g)) end
	end
	pruefe("Schnitt: Loch und Reststücke ergeben genau die alte Wand, höchstens sechs Stücke, keins überlappt", #schief == 0 and zahl > 200, zahl .. " Schnitte " .. table.concat(schief, " · ", 1, math.min(3, #schief)))
end

local nurKarte = M.RaycastParams.new()
nurKarte.FilterType = M.Enum.RaycastFilterType.Include
local function strahl(a: any, b: any): any
	nurKarte.FilterDescendantsInstances = { workspace.Karte }
	return workspace:Raycast(a, b - a, nurKarte)
end
local uhr = 0
local function weiter(sek: number?)
	M.lauf(sek or 1.2)
end
-- Freie Stelle vor einer Wand: von draußen bis zur Fläche nichts im Weg
local function stelle(t: any, hoch: number): (any, any, any)
	local g, c = t.Size, t.Position
	if math.abs(t.CFrame.RightVector.X) < 0.5 then g = V(g.Z, g.Y, g.X) end -- um 90° gedrehte Wand: Maße entlang der Karte
	local duenn = math.min(g.X, g.Z)
	local lang = if g.X >= g.Z then 1 else 2
	for _, s in { 1, -1 } do
		for _, q in { 0, 0.22, -0.22, 0.34, -0.34 } do
			local n = if lang == 1 then V(0, 0, s) else V(s, 0, 0)
			local p = (if lang == 1 then V(c.X + q * g.X, hoch, c.Z) else V(c.X, hoch, c.Z + q * g.Z)) + n * (duenn / 2)
			local a = p + n * 6
			local hin, her = strahl(a, p + n * 0.05), strahl(p + n * 0.05, a)
			if not hin and not her and math.abs(p.X) < workspace.Karte:GetAttribute("Breite") / 2 - 4 and math.abs(p.Z) < workspace.Karte:GetAttribute("Tiefe") / 2 - 4 then return p, n, duenn end
		end
	end
	return nil, nil, nil
end
local SP = holen("server/Spielereien")
local function belegt(p: any): boolean -- dort hängt etwas zum Benutzen: Die Wand bleibt mit Absicht heil
	for _, d in SP.liste("karte") do
		if (d.b.Position - p).Magnitude < 5 then return true end
	end
	return false
end
local function bilder(n: number?)
	for _ = 1, n or 60 do SB.schritt() end
end

local RPG = 150 / D.MASS
local summe = { loecher = 0, durch = 0, fest = 0 }
local schwebt, hohl, dicht, aussen, teuer, nackt, langsam, zuviel = {}, {}, {}, {}, {}, {}, {}, {}
for nr, m in D.KARTEN do
	if nr == D.RAKETENKARTE or (NUR_KARTEN ~= "" and not string.find("," .. NUR_KARTEN .. ",", "," .. m.n .. ",", 1, true)) then continue end
	if NUR_KARTEN == "" and not ({ [1] = true, [2] = true, [6] = true, [10] = true, [15] = true, [20] = true })[nr] then continue end
	Karten.bauen(nr)
	bilder(3)
	local vorher, wie = 0, {}
	for _, t in workspace.Karte:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide then
			vorher += 1
			wie[t] = t.Size
		end
	end
	-- a) Hauswände (1 Stud): ein Treffer bricht durch, man kann hindurchschießen und steht dort nicht „in der Mauer“
	local duenne, durch, frei, versuche, davor = {}, 0, 0, 0, {}
	for _, t in workspace.Karte:GetDescendants() do
		if t.Name == "Innenwand" and math.min(t.Size.X, t.Size.Z) < 1.3 and math.max(t.Size.X, t.Size.Z) > 7 and t.Size.Y > 7 then table.insert(duenne, t) end
	end
	for _, t in duenne do
		if versuche >= 4 then break end
		local p, n = stelle(t, 3)
		if not p or belegt(p) then continue end
		versuche += 1
		local g0, l0 = t.Size, SG.loecher
		SG.knall(p + n * 0.05, RPG, "granate")
		weiter()
		bilder()
		local r = strahl(p + n * 2, p - n * (math.min(t.Size.X, t.Size.Z) + 0.3))
		if not r or r.Instance.Name ~= "Innenwand" then durch += 1 else table.insert(davor, r.Instance.Name .. " " .. string.format("%.2f", (p - r.Position):Dot(n)) .. " " .. tostring(SG.loecher - l0) .. string.format(" %.1f×%.1f×%.1f bei %.1f", g0.X, g0.Y, g0.Z, p.Y)) end -- dahinter kann ein Schrank an der Wand stehen
		if not Karten.imMauerwerk(p - n * 0.5) then frei += 1 end
	end
	if versuche > 0 and (durch < versuche or frei < versuche) then table.insert(hohl, m.n .. " " .. durch .. "/" .. frei .. " von " .. versuche .. " [" .. table.concat(davor, "; ") .. "]") end
	summe.durch += durch
	-- b) dicke Wände: erst ein Krater, dann tiefer; nach vielen Treffern steht trotzdem noch fast die Hälfte
	local dicke = 0
	for _, t in workspace.Karte:GetDescendants() do
		if dicke >= 3 or t.Name ~= "Wand" or t.ClassName ~= "Part" or t.Transparency > 0.5 or math.min(t.Size.X, t.Size.Z) < 2 or math.max(t.Size.X, t.Size.Z) < 9 or t.Size.Y < 6 or not string.find(tostring(t.Shape or "Block"), "Block", 1, true) then continue end
		local p, n, tief = stelle(t, 4)
		if not p or belegt(p) then continue end
		dicke += 1
		local raum = Form.raum(t.Size)
		local cf, g = t.CFrame, t.Size
		local vor = SG.loecher
		SG.knall(p + n * 0.05, RPG, "granate")
		weiter()
		if SG.loecher == vor then table.insert(dicht, m.n .. " kein Loch bei " .. tostring(p)) continue end
		local r = strahl(p + n * 3, p - n * (tief + 1))
		if tief > 3 and not r then table.insert(dicht, m.n .. string.format(" gleich ganz durch: %.1f×%.1f×%.1f → %.1f×%.1f×%.1f, da %s", g.X, g.Y, g.Z, t.Size.X, t.Size.Y, t.Size.Z, tostring(t.Parent ~= nil))) end
		if r and (r.Position - p):Dot(-n) < 0.5 then table.insert(dicht, m.n .. " kaum etwas weg " .. (r.Position - p):Dot(-n)) end
		for i = 1, 12 do
			SG.knall(p + n * 0.05 + (if g.X >= g.Z then V(1, 0, 0) else V(0, 0, 1)) * ((i % 5 - 2) * 2.4) + V(0, (i % 3) * 1.6, 0), RPG, "granate")
			weiter()
		end
		local rest = 0
		for _, x in workspace.Karte:GetDescendants() do
			if x.Name == "Wand" and x:IsA("BasePart") then
				local q = cf:PointToObjectSpace(x.Position)
				if math.abs(q.X) <= g.X / 2 and math.abs(q.Y) <= g.Y / 2 and math.abs(q.Z) <= g.Z / 2 and Form.raum(x.Size) <= raum * 1.001 then rest += Form.raum(x.Size) end
			end
		end
		if rest < raum * (SG.REST - 0.02) then table.insert(zuviel, m.n .. string.format(" %.2f", rest / raum)) end
	end
	-- c) Die Außenmauer bricht nie durch
	local W = workspace.Karte:GetAttribute("Breite")
	for i = 1, 5 do
		SG.knall(V(-W / 2 + 0.1, 3, 20), 19, "rakete")
		weiter()
	end
	local r = strahl(V(-W / 2 + 0.5, 3, 20), V(-W / 2 - 4, 3, 20))
	if not r or r.Position.X < -W / 2 - 2 then table.insert(aussen, m.n) end
	-- d) kein Stück schwebt, kein unsichtbarer Körper ohne etwas Sichtbares
	bilder(200)
	local fest = {}
	local jetzt = 0
	for _, t in workspace.Karte:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide then
			jetzt += 1
			if t.Name ~= "Sperre" and t.Name ~= "Boden" then table.insert(fest, t) end
		end
	end
	summe.loecher += SG.loecher
	summe.fest = math.max(summe.fest, jetzt - vorher)
	if jetzt - vorher > SG.TEILE + 20 or #SG.liste() > SG.LOECHER then table.insert(teuer, m.n .. " +" .. jetzt - vorher) end
	for _, t in fest do
		if (t.Name ~= "Wand" and t.Name ~= "Innenwand") or wie[t] == t.Size then continue end -- nur, was angeschnitten ist
		local g, c = t.Size, t.Position
		if c.Y - g.Y / 2 < 0.6 then continue end
		local haelt = false
		for _, o in fest do
			if o ~= t then
				local d, s = o.Position - c, (o.Size + g) / 2 + V(0.06, 0.06, 0.06)
				if math.abs(d.X) <= s.X and math.abs(d.Y) <= s.Y and math.abs(d.Z) <= s.Z then haelt = true break end
			end
		end
		if not haelt then table.insert(schwebt, m.n .. string.format(" %.1f/%.1f/%.1f (%.1f×%.1f×%.1f)", c.X, c.Y, c.Z, g.X, g.Y, g.Z)) end
	end
	if SB.teile > SB.GRENZE[3] + 60 or SB.teile < 20 then table.insert(nackt, m.n .. " " .. SB.teile) end
	-- e) Neue Runde: alles steht wieder
	Karten.bauen(nr)
	bilder(3)
	local wieder = 0
	for _, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") and t.CanCollide then wieder += 1 end end
	if wieder ~= vorher or SB.teile ~= 0 or SG.loecher ~= 0 then table.insert(langsam, m.n .. " " .. wieder .. " statt " .. vorher .. ", Bild " .. SB.teile) end
end
if NUR_KARTEN ~= "zm" and NUR_KARTEN ~= "feld" then
	pruefe("Hauswand: Ein Raketenwerfer bricht sie auf – man schießt hindurch, und der Schummel-Schutz lässt einen dort stehen", #hohl == 0 and summe.durch > 0, summe.durch .. " Löcher " .. table.concat(hohl, " · "))
	pruefe("Dicke Wand: erst ein Krater von mindestens 0,5 Studs, nicht gleich ganz durch", #dicht == 0, table.concat(dicht, " · ", 1, math.min(4, #dicht)))
	pruefe("Nach 13 Treffern steht von jeder Wand noch fast die Hälfte", #zuviel == 0, table.concat(zuviel, " · "))
	pruefe("Außenmauer bricht auch nach fünf schweren Raketen nicht durch", #aussen == 0, table.concat(aussen, " · "))
	pruefe("Kein Stück Wand schwebt frei in der Luft", #schwebt == 0, #schwebt .. " " .. table.concat(schwebt, " · ", 1, math.min(4, #schwebt)))
	pruefe("Obergrenzen gehalten: feste Teile und Löcher", #teuer == 0, "höchstens +" .. summe.fest .. " feste Teile, " .. summe.loecher .. " Löcher zusammen " .. table.concat(teuer, " · "))
	pruefe("Jeder Rechner zeigt Bruchkanten und Schutt, höchstens so viele wie erlaubt", #nackt == 0, table.concat(nackt, " · "))
	pruefe("Neue Runde: Karte steht wieder ganz da, kein Schutt bleibt liegen", #langsam == 0, table.concat(langsam, " · "))
end

-- 2) Zombie-Karte: nur Krater, kein Weg an den Türen vorbei; die ältesten heilen
if NUR_KARTEN == "" or NUR_KARTEN == "zm" then
	local ZK = holen("shared/ZmKarte")
	Karten.bauen(1, ZK.PLAN)
	local durch, loch, n = 0, 0, 0
	for _, t in workspace.Karte:GetDescendants() do
		if n >= 90 then break end
		if t.Name ~= "Wand" or t.ClassName ~= "Part" or math.max(t.Size.X, t.Size.Z) < 8 or t.Size.Y < 6 then continue end
		local hoch = t.Position.Y - t.Size.Y / 2 + 3
		local g, c = t.Size, t.Position
		local nn = if g.X >= g.Z then V(0, 0, 1) else V(1, 0, 0)
		local p = V(c.X, hoch, c.Z) + nn * (math.min(g.X, g.Z) / 2)
		n += 1
		local vor = SG.loecher
		for _ = 1, 3 do
			SG.knall(p + nn * 0.05, 12, "granate")
			weiter(0.6)
		end
		if SG.loecher > vor then
			loch += 1
			local d = math.min(g.X, g.Z)
			if not strahl(p + nn * 0.3, p - nn * (d + 0.3)) then durch += 1 end
		end
	end
	pruefe("Zombie-Karte: Granaten hinterlassen Krater, aber keine Wand bricht durch", loch > 20 and durch == 0, loch .. " Krater in " .. n .. " Wänden, " .. durch .. " durch")
	pruefe("Zombie-Karte: Es werden nie mehr als erlaubt, die ältesten heilen", #SG.liste() <= SG.LOECHER and SG.dazu <= SG.TEILE, #SG.liste() .. " offen, +" .. SG.dazu .. " Teile")
end

-- 3) Raketenfeld: Raketen reißen Häuser auf, Trichter bleiben, Stege und Gräben halten
if NUR_KARTEN == "" or NUR_KARTEN == "feld" then
	Karten.bauen(1, D.RAKETENKARTE)
	local stege, vor, hohe = {}, {}, {}
	for _, t in workspace.Karte:GetDescendants() do
		if t:IsA("BasePart") and t.Name == "Feld" and t.CanCollide then
			vor[t] = true
			if t.Position.Y + t.Size.Y / 2 < 0.75 then table.insert(stege, t) end
		end
	end
	for _, t in workspace.Karte:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide and t.Name ~= "Boden" and t.Name ~= "Mauer" and t.Size.Y >= 6 and math.abs(t.Position.X) < 150 and math.abs(t.Position.Z) < 90 then table.insert(hohe, t.Position) end
	end
	table.sort(hohe, function(a, b) return if a.X ~= b.X then a.X < b.X elseif a.Z ~= b.Z then a.Z < b.Z else a.Y < b.Y end)
	for i = 1, 60 do -- feste Ziele, der Zufall der Nachbildung hat keinen Startwert: jede dritte Rakete an ein Bauwerk, die anderen gleichmäßig über das Feld verteilt
		local ziel = V((i * 0.6180339887 % 1) * 300 - 150, 1, (i * 0.7548776662 % 1) * 180 - 90)
		if i % 3 == 0 and #hohe > 0 then ziel = hohe[(i * 7) % #hohe + 1] end
		SG.knall(ziel, 300 / D.MASS, "rakete")
		weiter(1)
		bilder(20)
	end
	local weg, fehlt = 0, 0
	for t in vor do if t.Parent == nil then weg += 1 end end
	for _, t in stege do if t.Parent == nil then fehlt += 1 end end
	pruefe("Raketenfeld: 60 Raketen reißen Löcher, zerlegen Sandsäcke und Gerät und graben Trichter", SG.loecher >= 8 and weg >= 10 and SG.krater >= 10 and SG.krater <= SG.KRATER, SG.loecher .. " Löcher, " .. weg .. " Dinge weg, " .. SG.krater .. " Trichter")
	pruefe("Raketenfeld: Stege und Grabenböden bleiben, wo die Bots laufen", fehlt == 0 and #stege > 0, #stege .. " Stege")
end
if schlecht > 0 then
	print("✗ sprengung: " .. schlecht .. " rot von " .. gut + schlecht)
	error("rot")
end
print("✓ sprengung: " .. gut .. " Prüfungen")
