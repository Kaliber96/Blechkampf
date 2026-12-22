-- Roboter-Prüfungen (siehe roboter.sh): Bauplan der Figuren (Bau.luau) und ihre Bewegung beim Spieler (Regung.luau).
-- Die Nachbildung hat keine Physik: Die Lage der Teile rechnet `lagen` aus den Gelenken nach (Part1 = Part0 · C0 · Transform · C1⁻¹, wie Roblox).
local Bau, D, MD = holen("shared/Bau"), holen("shared/Daten"), holen("shared/ModellDaten")
local V, C = M.Vector3.new, M.Color3.fromRGB
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local function teile(f: any): { any }
	local l = {}
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then table.insert(l, t) end
	end
	return l
end
local function lagen(f: any): ({ [any]: any }, number)
	local kinder: { [any]: { any } } = {}
	local ruhe = {}
	for _, j in f:GetDescendants() do
		if j.ClassName == "Motor6D" or j.ClassName == "Weld" or j.ClassName == "WeldConstraint" then
			kinder[j.Part0] = kinder[j.Part0] or {}
			table.insert(kinder[j.Part0], j)
			ruhe[j] = if j.ClassName == "WeldConstraint" then j.Part0.CFrame:Inverse() * j.Part1.CFrame else nil
		end
	end
	local lage, doppelt = {}, 0
	local function rein(p: any, c: any)
		if lage[p] then doppelt += 1 return end
		lage[p] = c
		for _, j in kinder[p] or {} do
			local q = c * (ruhe[j] or j.C0 or M.CFrame.new()) -- die Züge der Skins (SkinZug) haben keinen Versatz
			if j.Transform then q = q * j.Transform end
			if j.C1 then q = q * j.C1:Inverse() end
			rein(j.Part1, q)
		end
	end
	rein(f.PrimaryPart, f.PrimaryPart.CFrame)
	return lage, doppelt
end
local function anders(a: any, b: any): number
	return (a.p - b.p).Magnitude + (a.u - b.u).Magnitude + (a.b - b.b).Magnitude
end
local ARTEN = { 1, 2, 3, 4, "boss" } :: { any }

-- 1) Trefferzonen: Größe und Lage wie in Fassung R-1.1
do
	local ZONEN = {
		{ "Rumpf", V(2.6, 2.6, 2.6), V(0, 0, 0) }, { "Head", V(1.5, 1.0, 1.4), V(0, 1.5, 0) }, { "Visier", V(0.9, 0.32, 0.2), V(0, 1.45, -0.62) },
		{ "Guertel", V(0.3, 2.7, 2.7), V(0, -0.35, 0) }, { "Sockel", V(0.5, 2, 2), V(0, -1.7, 0) }, { "Schweber", V(0.14, 1.6, 1.6), V(0, -2, 0) },
		{ "HandL", V(0.7, 0.7, 0.7), V(-1.45, -0.1, -0.6) }, { "HandR", V(0.7, 0.7, 0.7), V(1.45, -0.1, -0.6) },
		{ "SchulterL", V(0.95, 0.95, 0.95), V(-1.35, 0.55, 0) }, { "SchulterR", V(0.95, 0.95, 0.95), V(1.35, 0.55, 0) },
		{ "Antenne", V(0.7, 0.08, 0.08), V(0.35, 2.3, 0) }, { "Antennenkugel", V(0.24, 0.24, 0.24), V(0.35, 2.7, 0) },
	}
	local ZOMBIE: { [string]: any } = { Visier = { V(1.15, 0.32, 0.2), V(0, 1.55, -0.66) }, HandL = { V(0.7, 0.7, 0.7), V(-1.45, -0.1, -1.2) }, HandR = { V(0.7, 0.7, 0.7), V(1.45, -0.1, -1.2) },
		SchulterL = { V(0.5, 0.9, 1), V(-1.35, 0.55, 0) }, SchulterR = { V(0.5, 0.9, 1), V(1.35, 0.55, 0) } }
	local falsch, zuviel = "", ""
	for _, zf in { { false, 1 }, { false, 1.4 }, { true, 1 }, { true, 1.5 } } do
		for _, art in if zf[1] then ARTEN else { 1 } do
			local s = zf[2] :: number
			local f = Bau.roboter({ name = "x", farbe = C(200, 60, 60), hut = 7, waffe = 6, zombie = zf[1], art = art, mass = s })
			local treffer = {}
			for _, z in ZONEN do
				local n = z[1]
				local e = if zf[1] and ZOMBIE[n] then ZOMBIE[n] else { z[2], z[3] }
				local t = f:FindFirstChild(n)
				if zf[1] and string.find(n, "Antenne") then
					if t then falsch ..= n .. " zu viel " end
				elseif not t or (t.Size - e[1] * s).Magnitude > 1e-6 or (t.Position - f.PrimaryPart.Position - e[2] * s).Magnitude > 1e-6 or t.CanQuery == false then
					falsch ..= n .. (if zf[1] then " (Zombie " .. tostring(art) .. ") " else " ")
				end
				if t then treffer[t] = true end
			end
			for _, t in teile(f) do
				if t.CanQuery ~= false and not treffer[t] then zuviel ..= t.Name .. " " end
			end
		end
	end
	pruefe("Trefferzonen: Kopf, Rumpf und die übrigen Trefferflächen haben Größe und Lage wie vorher, nichts Neues ist treffbar", falsch == "" and zuviel == "", falsch .. zuviel)
end

-- 2) Teilezahl, Zierde stört nicht, alles hängt zusammen, Grundstellung stimmt
do
	local groesst, wer, stoert, lose, schief = 0, "", "", "", ""
	local zombies = {}
	local function einer(f: any, wo: string)
		local l = teile(f)
		local lage, doppelt = lagen(f)
		if doppelt > 0 then lose ..= wo .. ": doppelt " end
		for _, t in l do
			if t.CanQuery == false and t ~= f.PrimaryPart and (t.CanCollide ~= false or (t.CastShadow ~= false and t.Name ~= "Bauch" and t.Name ~= "Kuppel" and t.Name ~= "Schaedel")) then stoert ..= wo .. ":" .. t.Name .. " " end
			if not lage[t] then lose ..= wo .. ":" .. t.Name .. " " elseif anders(lage[t], t.CFrame) > 1e-4 then schief ..= wo .. ":" .. t.Name .. " " end
		end
		return #l
	end
	for hut = 0, 27 do
		for w = 1, #D.WAFFEN do
			local n = einer(Bau.roboter({ name = "x", farbe = C(200, 60, 60), hut = hut, waffe = w, mass = if w == 3 then 1.3 else 1 }), "Hut " .. hut)
			if n > groesst then groesst, wer = n, "Hut " .. hut .. ", Waffe " .. w end
		end
	end
	local zmax = 0
	for _, a in ARTEN do
		local n = einer(Bau.roboter({ name = "x", farbe = C(110, 114, 80), zombie = true, art = a }), "Zombie " .. tostring(a))
		zmax = math.max(zmax, n)
		table.insert(zombies, tostring(a) .. ":" .. n)
	end
	pruefe("Teilezahl: Roboter mit Hut und Waffe höchstens 130, Zombie höchstens 32", groesst <= 130 and zmax <= 32, "Roboter höchstens " .. groesst .. " (" .. wer .. "), Zombies " .. table.concat(zombies, " "))
	pruefe("Zierteile: kein Anstoßen, kein Schatten (außer Rumpf und Kopf)", stoert == "", string.sub(stoert, 1, 200))
	pruefe("Jedes Teil hängt genau einmal an der Figur", lose == "", string.sub(lose, 1, 200))
	pruefe("Grundstellung: Gelenke und Schweißungen ergeben genau die gebaute Lage (so sieht sie der Server)", schief == "", string.sub(schief, 1, 200))
end

-- 3) Waffe: Tausch in der Hand, sitzt auch bei anderer Größe am Griff
do
	local ok = true
	for _, s in { 1, 1.5 } do
		local f = Bau.roboter({ name = "x", farbe = C(200, 60, 60), waffe = 2, mass = s })
		f:PivotTo(M.CFrame.new(V(40, 9, -3)) * M.CFrame.Angles(0, 1.1, 0))
		Bau.waffeTauschen(f, 6)
		local n = 0
		for _, k in f:GetChildren() do if k.Name == "Waffe" then n += 1 end end
		local lage = lagen(f)
		local g = f.Waffe.PrimaryPart
		local soll = f.PrimaryPart.CFrame * M.CFrame.new(V(1.04, -0.35, -0.75) * s)
		if n ~= 1 or anders(lage[g], soll) > 1e-4 or anders(g.CFrame, soll) > 1e-4 then ok = false end
	end
	pruefe("Waffe tauschen: genau eine, sie liegt an derselben Stelle der Hand wie vorher", ok)
end

-- 4) Zombie-Arten und Boss
do
	local bilder, gleich = {}, false
	for _, a in ARTEN do
		local f = Bau.roboter({ name = "x", farbe = C(110, 114, 80), zombie = true, art = a, mass = 1 })
		local namen = {}
		for _, t in teile(f) do table.insert(namen, t.Name .. tostring(t.Shape) .. string.format("%.2f", t.Size.Magnitude)) end
		table.sort(namen)
		local s = table.concat(namen, ",")
		if table.find(bilder, s) then gleich = true end
		table.insert(bilder, s)
		if not f:FindFirstChild("AugeL") or f.AugeL.Material ~= M.Enum.Material.Neon then gleich = true end
	end
	pruefe("Zombies: Schlurfer, Krabbler, Koloss, Zünder und Boss sehen alle verschieden aus, alle mit leuchtenden Augen", not gleich)
	local boss = Bau.roboter({ name = "Boss", farbe = C(110, 114, 80), zombie = true, art = "boss" })
	local klein = Bau.roboter({ name = "Boss", farbe = C(110, 114, 80), zombie = true, art = "boss", mass = 1.7 })
	pruefe("Boss: ohne Angabe 2,2-fach groß, sonst wie bestellt", math.abs(boss.Rumpf.Size.X - 2.6 * 2.2) < 1e-6 and math.abs(boss:FindFirstChildOfClass("Humanoid").HipHeight - 2.2) < 1e-6 and math.abs(klein.Rumpf.Size.X - 2.6 * 1.7) < 1e-6)
	local fremd = Bau.roboter({ name = "x", farbe = C(1, 1, 1), zombie = true, art = 77 })
	pruefe("Unbekannte Zombie-Art: normaler Schlurfer statt Fehler", fremd:GetAttribute("Art") == 1)
end

-- 5) Bewegung: leere Fläche, der Test steuert die Figur
local karte = M.inst("Folder", "Karte")
karte.Parent = workspace
local boden = M.inst("Part", "Boden")
boden.Size, boden.CFrame, boden.CanCollide = V(4000, 2, 4000), M.CFrame.new(V(0, -1, 0)), true
boden.Parent = karte
M.karte = function() return karte end
local ich = M.spieler("Ich", 1, true)
-- Fähigkeiten am Roboter (Aufsatz.luau): sichtbar, aber nie im Weg einer Kugel; auf „Mittel“ höchstens drei, auf „Niedrig“ keine
do
	local AU, PD, Lei = holen("client/Aufsatz"), holen("shared/PerkDaten"), holen("client/Leistung")
	local function neuer(): any return Bau.roboter({ name = "x", farbe = C(200, 60, 60), hut = 0 }) end
	local stufe0, falsch, meiste = Lei.stufe, "", 0
	Lei.stufe = 3
	for _, e in AU.LISTE do
		local f = neuer()
		f:SetAttribute("Schild", true)
		local n = AU.anbauen(f, e.id .. "1")
		local ordner = f:FindFirstChild("Aufsatz")
		local l = if ordner then ordner:GetChildren() else {}
		meiste = math.max(meiste, #l)
		local ok = n == 1 and #l >= 1 and PD.VON[e.id] ~= nil
		for _, t in l do
			local w = t:FindFirstChildOfClass("Weld")
			if t.CanQuery ~= false or t.CanCollide ~= false or not w or not w.Part0 or t.Transparency >= 1 then ok = false end
		end
		if not ok then falsch ..= e.id .. " " end
	end
	pruefe("Fähigkeiten am Roboter: " .. #AU.LISTE .. " sind zu sehen, jede hängt fest, keine fängt Kugeln ab", falsch == "" and #AU.LISTE >= 20 and meiste <= 14, "höchstens " .. meiste .. " Teile" .. (if falsch ~= "" then ", falsch: " .. falsch else ""))
	local f = neuer()
	local ALLES = "boots2,chain1,dbomb1,hp4,phoenix1,shield1,slow1,thorns2,tank1,crit1,spd2,gren1"
	local hoch = AU.anbauen(f, ALLES)
	f:SetAttribute("Schild", true)
	local da = f:FindFirstChild("Aufsatz"):FindFirstChild("Aufsatz_shield").Transparency
	f:SetAttribute("Schild", false)
	local weg = f:FindFirstChild("Aufsatz"):FindFirstChild("Aufsatz_shield").Transparency
	Lei.stufe = 2
	local mittel = AU.anbauen(f, ALLES)
	Lei.stufe = 1
	local niedrig = AU.anbauen(f, ALLES)
	Lei.stufe = stufe0
	pruefe("Fähigkeiten am Roboter: Hoch höchstens 6, Mittel 3, Niedrig keine; das Energieschild ist nur geladen zu sehen", hoch == 6 and mittel == 3 and niedrig == 0 and f:FindFirstChild("Aufsatz") == nil and da < 1 and weg == 1, hoch .. "/" .. mittel .. "/" .. niedrig .. ", Schild " .. da .. "/" .. weg)
end
local Regung = holen("client/Regung")
local Leistung = holen("client/Leistung")
Regung.standgesten = false -- hier braucht jede Messung eine ruhige Figur
Regung.start()
local cam = workspace.CurrentCamera
local function stelle(o: any, pos: any): (any, any, any)
	local f = Bau.roboter(o)
	f:PivotTo(M.CFrame.new(pos))
	f.Parent = workspace
	return f, f:FindFirstChildOfClass("Humanoid"), f.PrimaryPart
end
local WAHL = { name = "A", farbe = C(214, 60, 52), akzent = C(61, 252, 255), waffe = 6 }
local function kamera(w: any, weg: any?) cam.CFrame = M.CFrame.lookAt(w.Position + (weg or V(-9, 3, -9)), w.Position) end
local function sohle(lage: any, f: any, seite: string): any
	local st = f["Stiefel" .. seite]
	return lage[st] * V(0, -0.24, 0)
end
do
	local f, h, w = stelle(WAHL, V(0, 2.3, 0))
	h.WalkSpeed = 16.9
	h:Move(V(0, 0, -1))
	local tiefst, hoechst, gegen, bilder = 9, -9, 0, 0
	local zoneWeg, armWeg, rumpfWeg, waffeWeg = 0, 0, 0, 0
	local rumpfRuhe = f.Bauch
	M.lauf(3, function()
		kamera(w)
		if M.jetzt() < 0.6 then return end
		local lage = lagen(f)
		local basis = w.CFrame:Inverse()
		local l, r = sohle(lage, f, "L"), sohle(lage, f, "R")
		tiefst, hoechst = math.min(tiefst, l.Y, r.Y), math.max(hoechst, l.Y, r.Y)
		bilder += 1
		if (l.Z - w.Position.Z + 0.1) * (r.Z - w.Position.Z + 0.1) < 0.02 then gegen += 1 end
		for n, y in { Rumpf = V(0, 0, 0), Head = V(0, 1.5, 0), Visier = V(0, 1.45, -0.62), Sockel = V(0, -1.7, 0), Schweber = V(0, -2, 0) } do
			zoneWeg = math.max(zoneWeg, ((basis * lage[f[n]]).p - y).Magnitude)
		end
		armWeg = math.max(armWeg, ((basis * lage[f.HandL]).p - V(-1.45, -0.1, -0.6)).Magnitude)
		rumpfWeg = math.max(rumpfWeg, (basis * lage[rumpfRuhe]).p.Magnitude)
		waffeWeg = math.max(waffeWeg, ((basis * lage[f.Waffe.PrimaryPart]).p - V(1.04, -0.35, -0.75)).Magnitude)
	end)
	pruefe("Gehen: Füße heben ab und bleiben über dem Boden, die Beine laufen gegengleich", tiefst > -0.12 and hoechst > 0.2 and gegen > bilder * 0.8, string.format("Sohle %.2f bis %.2f Studs, gegengleich %d von %d Bildern", tiefst, hoechst, gegen, bilder))
	pruefe("Gehen: Arm, Rumpf und Waffe schwingen mit, die Trefferzonen stehen fest", zoneWeg < 1e-6 and armWeg > 0.3 and rumpfWeg > 0.04 and waffeWeg > 0.03 and waffeWeg < 0.6, string.format("Zonen %.4f, Arm %.2f, Rumpf %.2f, Waffe %.2f Studs", zoneWeg, armWeg, rumpfWeg, waffeWeg))
	-- Natürlich gehen: Der Fuß, der am Boden steht, rutscht nicht; das Knie knickt nie nach hinten; nichts springt von Bild zu Bild
	local text, natuerlich, ruckt = "", true, 0
	for _, fall in { { 5, V(0, 0, -1) }, { 9, V(0, 0, -1) }, { 16.9, V(0, 0, -1) }, { 22, V(0, 0, -1) }, { 16.9, V(1, 0, 0) }, { 16.9, V(0, 0, 1) }, { 12, V(0.7, 0, -0.7) } } do
		h.WalkSpeed = fall[1]
		h:Move(fall[2])
		M.lauf(1.2, function() kamera(w) end)
		local vorher: any, zeit = nil, M.jetzt()
		local rutscht, steht, bilder2, tief2, winkelVor = 0, 0, 0, 9, nil :: any
		M.lauf(2, function()
			kamera(w)
			local lage = lagen(f)
			local dt = M.jetzt() - zeit
			zeit = M.jetzt()
			local jetzt: any = {}
			for _, s in { "L", "R" } do
				local st = lage[f["Stiefel" .. s]]
				-- tiefster Punkt der Sohle: Ferse, Mitte oder Spitze
				local bestY, best = 9, nil :: any
				for i, z in { 0.42, -0.13, -0.38 } do
					local p = st * V(0, -0.245, z)
					if p.Y < bestY then bestY, best = p.Y, { i, p } end
				end
				tief2 = math.min(tief2, bestY)
				jetzt[s] = { best[1], best[2], bestY, st * V(0, -0.245, 0.42), st * V(0, -0.245, -0.13), st * V(0, -0.245, -0.38) }
				if vorher and dt > 0 and bestY < 0.09 and vorher[s][3] < 0.09 then
					local a, b = vorher[s][3 + best[1]], best[2]
					rutscht += V(b.X - a.X, 0, b.Z - a.Z).Magnitude / dt
					steht += 1
				end
			end
			if vorher then
				bilder2 += 1
				local kopf = lage[f.Kuppel].p - w.Position
				if winkelVor then ruckt = math.max(ruckt, (kopf - winkelVor).Magnitude / math.max(dt, 1e-3)) end
				winkelVor = kopf
			end
			vorher = jetzt
		end)
		local mittel = if steht > 0 then rutscht / steht else 99
		text ..= string.format("%.0f: %.1f/%d tief %.2f · ", fall[1], mittel, steht, tief2)
		if mittel > fall[1] * 0.32 or steht < 12 or tief2 < -0.12 then natuerlich = false end
	end
	h.WalkSpeed = 16.9
	pruefe("Gehen: Der Fuß am Boden rutscht kaum (vorwärts, seitwärts, rückwärts, langsam und schnell), der Kopf bleibt ruhig", natuerlich and ruckt < 4, text .. string.format("Kopf höchstens %.1f Studs/s", ruckt))
	-- Natürlich gehen: Der Fuß, der am Boden steht, rutscht nicht; das Knie knickt nie nach hinten; nichts springt von Bild zu Bild
	local text, natuerlich, ruckt = "", true, 0
	for _, fall in { { 5, V(0, 0, -1) }, { 9, V(0, 0, -1) }, { 16.9, V(0, 0, -1) }, { 22, V(0, 0, -1) }, { 16.9, V(1, 0, 0) }, { 16.9, V(0, 0, 1) }, { 12, V(0.7, 0, -0.7) } } do
		h.WalkSpeed = fall[1]
		h:Move(fall[2])
		M.lauf(1.2, function() kamera(w) end)
		local vorher: any, zeit = nil, M.jetzt()
		local rutscht, steht, bilder2, tief2, winkelVor = 0, 0, 0, 9, nil :: any
		M.lauf(2, function()
			kamera(w)
			local lage = lagen(f)
			local dt = M.jetzt() - zeit
			zeit = M.jetzt()
			local jetzt: any = {}
			for _, s in { "L", "R" } do
				local st = lage[f["Stiefel" .. s]]
				-- tiefster Punkt der Sohle: Ferse, Mitte oder Spitze
				local bestY, best = 9, nil :: any
				for i, z in { 0.42, -0.13, -0.38 } do
					local p = st * V(0, -0.245, z)
					if p.Y < bestY then bestY, best = p.Y, { i, p } end
				end
				tief2 = math.min(tief2, bestY)
				jetzt[s] = { best[1], best[2], bestY, st * V(0, -0.245, 0.42), st * V(0, -0.245, -0.13), st * V(0, -0.245, -0.38) }
				if vorher and dt > 0 and bestY < 0.09 and vorher[s][3] < 0.09 then
					local a, b = vorher[s][3 + best[1]], best[2]
					rutscht += V(b.X - a.X, 0, b.Z - a.Z).Magnitude / dt
					steht += 1
				end
			end
			if vorher then
				bilder2 += 1
				local kopf = lage[f.Kuppel].p - w.Position
				if winkelVor then ruckt = math.max(ruckt, (kopf - winkelVor).Magnitude / math.max(dt, 1e-3)) end
				winkelVor = kopf
			end
			vorher = jetzt
		end)
		local mittel = if steht > 0 then rutscht / steht else 99
		text ..= string.format("%.0f: %.1f/%d tief %.2f · ", fall[1], mittel, steht, tief2)
		if mittel > fall[1] * 0.32 or steht < 12 or tief2 < -0.12 then natuerlich = false end
	end
	h.WalkSpeed = 16.9
	pruefe("Gehen: Der Fuß am Boden rutscht kaum (vorwärts, seitwärts, rückwärts, langsam und schnell), der Kopf bleibt ruhig", natuerlich and ruckt < 4, text .. string.format("Kopf höchstens %.1f Studs/s", ruckt))
	-- Neigung in Laufrichtung
	local function neigung(richtung: any): any
		h:Move(richtung)
		M.lauf(0.8, function() kamera(w) end)
		return lagen(f)[f.Bauch].u
	end
	local vor, rechts, zurueck = neigung(V(0, 0, -1)), neigung(V(1, 0, 0)), neigung(V(0, 0, 1))
	h:Move(V(0, 0, 0))
	M.lauf(0.8, function() kamera(w) end)
	pruefe("Neigung: Der Rumpf lehnt sich dorthin, wohin er läuft", vor.Z < -0.08 and rechts.X > 0.08 and zurueck.Z > 0.08, string.format("vor %.2f, rechts %.2f, zurück %.2f", vor.Z, rechts.X, zurueck.Z))
	-- Ducken: Die Wurzel sinkt einen halben Stud, die Füße bleiben auf dem Boden
	local p = w.Position
	w.Position = V(p.X, 1.8, p.Z)
	M.lauf(0.8, function() kamera(w) end)
	local lage = lagen(f)
	local gl, gr = sohle(lage, f, "L").Y, sohle(lage, f, "R").Y
	pruefe("Ducken: Knie beugen sich, beide Füße bleiben auf dem Boden", math.abs(gl) < 0.12 and math.abs(gr) < 0.12, string.format("Sohlen %.2f / %.2f", gl, gr))
	-- Sprung und Landung
	w.Position = V(p.X, 4.6, p.Z)
	M.lauf(0.5, function() kamera(w) end)
	lage = lagen(f)
	local kurz = 4.6 - sohle(lage, f, "L").Y
	local eingefedert, y = 9, 4.6
	M.lauf(0.6, function()
		kamera(w)
		if y > 2.3 then
			y = math.max(2.3, y - 1) -- fällt mit 33 Studs je Sekunde
			w.Position = V(p.X, y, p.Z)
		else
			eingefedert = math.min(eingefedert, lagen(f)[f.Bauch].p.Y - 2.72)
		end
	end)
	M.lauf(1, function() kamera(w) end)
	local danach = lagen(f)[f.Bauch].p.Y - 2.72
	pruefe("Sprung: Beine angezogen, bei der Landung federt der Rumpf ein und steht danach wieder", kurz < 2.15 and eingefedert < -0.06 and math.abs(danach) < 0.05, string.format("Beinlänge in der Luft %.2f, eingefedert %.2f, danach %.2f", kurz, eingefedert, danach))
	-- Schuss: Arm zuckt und zielt nach oben
	local ruhe = -lagen(f)[f.Waffe.PrimaryPart].b.Y
	Regung.schuss(w.Position + V(0, 0.6, 0), { w.Position + V(0, 0.6, -30) })
	M.lauf(0.04, function() kamera(w) end)
	local ruck = lagen(f)[f.SchulterR].p.Z - w.Position.Z
	Regung.schuss(w.Position + V(0, 0.6, 0), { w.Position + V(0, 20, -20) })
	M.lauf(0.5, function() kamera(w) end)
	local ziel = -lagen(f)[f.Waffe.PrimaryPart].b.Y
	M.lauf(2.5, function() kamera(w) end)
	local zurueck2 = -lagen(f)[f.Waffe.PrimaryPart].b.Y
	pruefe("Schuss: Die Waffe ruckt zurück, zeigt zum Ziel (45° nach oben) und sinkt danach wieder", math.abs(ruhe) < 0.1 and ruck > 0.05 and ziel > 0.5 and math.abs(zurueck2) < 0.1, string.format("Ruck %.2f Studs, Blick %.2f → %.2f → %.2f", ruck, ruhe, ziel, zurueck2))
	-- Treffer: zuckt; Blinzeln
	local vorher = lagen(f)[f.Bauch]
	h.Health = 60
	M.lauf(0.05, function() kamera(w) end)
	local zuck = anders(lagen(f)[f.Bauch], vorher)
	local zu, auf = 0, 0
	M.lauf(14, function()
		kamera(w)
		if f.AugeL.Transparency == 1 and f.AugeR.Transparency == 1 then zu += 1 else auf += 1 end
	end)
	pruefe("Treffer: Der Roboter zuckt", zuck > 0.08, string.format("%.2f", zuck))
	pruefe("Blinzeln: Die Augen gehen ab und zu kurz aus", zu >= 2 and zu < auf * 0.12, zu .. " von " .. (zu + auf) .. " Bildern")

	-- Rechenzeit sparen: weit weg, hinter der Kamera, eigene Ich-Sicht, mittlere Entfernung
	h:Move(V(0, 0, 0))
	local function zaehlen(einst: () -> ()): number
		local n = 0
		M.lauf(0.6, function() einst() n += Regung.gerechnet end)
		return n
	end
	local nah = zaehlen(function() kamera(w) end)
	local mittel = zaehlen(function() kamera(w, V(0, 20, 100)) end)
	local fern = zaehlen(function() kamera(w, V(0, 20, 160)) end)
	local hinten = zaehlen(function() cam.CFrame = M.CFrame.lookAt(w.Position + V(0, 0, 20), w.Position + V(0, 0, 60)) end)
	ich.Character = f
	local innen = zaehlen(function() cam.CFrame = M.CFrame.lookAt(w.Position + V(0, 1.4, 0), w.Position + V(0, 1.4, -9)) end)
	local aussen = zaehlen(function() kamera(w) end)
	ich.Character = nil
	pruefe("Sparsam: nah jedes Bild, mittel jedes dritte, ab 150 Studs, hinter der Kamera und in der Ich-Sicht gar nicht", nah >= 19 and mittel >= 5 and mittel <= 8 and fern <= 1 and hinten <= 1 and innen <= 1 and aussen >= 19,
		string.format("je 20 Bilder: nah %d, mittel %d, fern %d, hinten %d, Ich-Sicht %d, eigener von außen %d", nah, mittel, fern, hinten, innen, aussen))
	f:Destroy()
end
-- Zombies humpeln und strecken die Arme aus
do
	local text, ok = "", true
	for _, a in ARTEN do
		local f, h, w = stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = a }, V(0, 2.3 * (if a == "boss" then 2.2 else 1), 0))
		local s = f:GetAttribute("Mass")
		h.WalkSpeed = 9
		h:Move(V(0, 0, -1))
		local wl, wr, tief, zone, armVorn = 0, 0, 9, 0, 9
		M.lauf(4, function()
			kamera(w, V(-9, 3, -9) * s)
			local lage = lagen(f)
			local b = w.CFrame:Inverse()
			local function vor(n: string): number return (b * lage[f[n]]).p.Z / s end
			wl, wr = math.max(wl, math.abs(vor("FussL") + 0.15)), math.max(wr, math.abs(vor("FussR") + 0.15))
			tief = math.min(tief, (lage[f.FussL].p.Y - f.FussL.Size.Y / 2) / s, (lage[f.FussR].p.Y - f.FussR.Size.Y / 2) / s)
			zone = math.max(zone, ((b * lage[f.Head]).p - V(0, 1.5, 0) * s).Magnitude, (b * lage[f.Rumpf]).p.Magnitude)
			armVorn = math.min(armVorn, -vor("HandL"), -vor("HandR"))
		end)
		if not (wl > 0.3 and wr < wl * 0.97 and tief > -0.15 and zone < 1e-6 and armVorn > 0.55) then ok = false end
		text ..= string.format("%s %.2f/%.2f tief %.2f Arme %.1f · ", tostring(a), wl, wr, tief, armVorn)
		f:Destroy()
	end
	pruefe("Zombies: humpeln (rechtes Bein kürzerer Schritt), Arme nach vorn, Trefferzonen fest", ok, text)
end
-- Zombie schlägt: Arme hoch, dann herunter, danach wieder wie vorher; der Boss hält sie oben, solange der Warnkreis läuft
do
	local f, h, w = stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = 1 }, V(0, 2.3, 0))
	h:Move(V(0, 0, 0))
	local function lauf(sek: number): (number, number, number)
		local hoch, tief, zone = -9, 9, 0
		M.lauf(sek, function()
			kamera(w, V(-9, 3, -9))
			local lage = lagen(f)
			local b = w.CFrame:Inverse()
			local y = (b * lage[f.HandR]).p.Y
			hoch, tief = math.max(hoch, y), math.min(tief, y)
			zone = math.max(zone, ((b * lage[f.Head]).p - V(0, 1.5, 0)).Magnitude)
		end)
		return hoch, tief, zone
	end
	lauf(0.5)
	local h0, t0 = lauf(2)
	f:SetAttribute("Schlag", 1)
	local h1, t1, z1 = lauf(0.6)
	lauf(0.3)
	local h2, t2 = lauf(1)
	f:SetAttribute("Holt", true)
	lauf(0.8)
	local _, t3 = lauf(0.4)
	f:SetAttribute("Holt", nil)
	pruefe("Zombie-Schlag: Arme fliegen hoch und hauen herunter, danach wieder normal; Ausholen hält sie oben; Trefferzonen fest",
		h1 > h0 + 0.3 and t1 < t0 - 0.3 and h2 < h0 + 0.15 and t2 > t0 - 0.15 and t3 > h0 + 0.5 and z1 < 1e-6,
		string.format("Ruhe %.2f bis %.2f, Schlag %.2f bis %.2f, danach %.2f bis %.2f, Ausholen ab %.2f", t0, h0, t1, h1, t2, h2, t3))
	f:Destroy()
end
-- Besucher der Lobby (Besucher.luau): laufen auf freien Bahnen, stoßen nirgends an, verschwinden mit der Halle
do
	local Be, Lei, Lob = holen("client/Besucher"), holen("client/Leistung"), holen("server/Lobby")
	Be.start()
	local stufe0 = Lei.stufe
	Lei.stufe = 3
	local vorher = workspace:FindFirstChild("Lobby")
	if not vorher then
		Lob.sofort = true
		Lob.bauen()
	end
	-- Wer weit weg kämpft, baut keine Besucher; sie kommen, sobald die Kamera in der Nähe der Halle ist
	local cam = workspace.CurrentCamera
	local camAlt = cam.CFrame
	cam.CFrame = M.CFrame.new(Lob.MITTE + V(900, 10, 0))
	M.lauf(4)
	local nFern = #Be.liste
	cam.CFrame = M.CFrame.new(Lob.MITTE + V(20, 10, 0))
	M.lauf(4)
	local n3 = #Be.liste
	local frei, weg, huepft, fest = true, 0, 0, false
	local alt: { [any]: any } = {}
	for _, g in Be.liste do
		alt[g] = g.wurzel.Position
		for _, t in teile(g.figur) do
			if t.CanCollide ~= false or t.CanQuery ~= false then fest = true end
		end
	end
	local function schauen()
		for _, g in Be.liste do
			local v = g.wurzel.Position - Lob.MITTE
			local r = math.sqrt(v.X * v.X + v.Z * v.Z)
			-- Podest 13, Statuen 26 ± 4,8, Bänke ab 34,7 – ein Roboter ist rund 1,5 Studs breit nach jeder Seite
			if not ((r > 14.6 and r < 19.7) or (r > 32.3 and r < 33.2)) then frei = false end
			if v.Y > 3 then huepft += 1 end
			if alt[g] then weg = math.max(weg, (g.wurzel.Position - alt[g]).Magnitude) end
		end
	end
	M.lauf(25, schauen)
	for _ = 1, 8 do -- gehüpft wird nur ab und zu: notfalls etwas länger zusehen
		if huepft == 0 then M.lauf(10, schauen) end
	end

	Lei.stufe = 2
	M.lauf(3)
	local n2 = #Be.liste
	Lei.stufe = 1
	M.lauf(1.2)
	local n1 = #Be.liste
	Lei.stufe = 3
	M.lauf(3)
	Lob.abbauen()
	M.lauf(1.2)
	cam.CFrame = camAlt
	local rest = 0
	for _, m in workspace:GetChildren() do
		if m.Name == "Besucher" then rest += 1 end
	end
	pruefe("Besucher in der Lobby: Hoch 5, Mittel 3, Niedrig keine; sie laufen auf freien Bahnen, hüpfen ab und zu, stehen niemandem im Weg und gehen mit der Halle; wer weit weg ist, baut keine",
		nFern == 0 and n3 == 5 and n2 == 3 and n1 == 0 and frei and weg > 8 and huepft > 0 and not fest and rest == 0 and #Be.liste == 0, n3 .. "/" .. n2 .. "/" .. n1 .. string.format(", weitester Weg %.0f Studs, übrig %d, fern %d, gehüpft %d%s%s", weg, rest, nFern, huepft, if frei then "" else ", nicht auf der Bahn", if fest then ", stoßen an" else ""))
	Lei.stufe = stufe0
end
-- Stückweise ankommende Figur, Figur verschwindet
do
	local f = Bau.roboter(WAHL)
	local g = f:FindFirstChild("Kuppel"):FindFirstChildOfClass("Motor6D")
	g.Parent = nil
	f:PivotTo(M.CFrame.new(V(0, 2.3, 0)))
	f.Parent = workspace
	M.lauf(0.5, function() kamera(f.PrimaryPart) end)
	local ohne = Regung.von(f) == nil
	g.Parent = f.Kuppel
	M.lauf(0.5, function() kamera(f.PrimaryPart) end)
	local mit = Regung.von(f) ~= nil
	f:Destroy()
	M.lauf(1.5)
	pruefe("Anmelden: Eine unvollständige Figur wartet, bis alle Gelenke da sind; eine verschwundene wird vergessen", ohne and mit and Regung.von(f) == nil)
end

-- 6) Zerfallen beim Abschuss
do
	local function wracks(): (number, number)
		local da, fliegt = 0, 0
		for _, t in workspace:GetDescendants() do
			if t.Name == "Wrackteil" then
				da += 1
				if t.Position.Y < 1000 then fliegt += 1 end
			end
		end
		return da, fliegt
	end
	local f, _, w = stelle(WAHL, V(5, 2.3, 5))
	M.lauf(0.2, function() kamera(w) end)
	local pos = w.Position
	f:Destroy() -- der Server räumt die Figur sofort weg, die Meldung kommt danach
	M.lauf(0.06)
	local ja = Regung.zerfall({ pos = pos, opfer = "A", kopf = true })
	local da, fliegt = wracks()
	local farbe, nahDran = false, true
	for _, t in workspace:GetDescendants() do
		if t.Name == "Wrackteil" then
			if t.Color:ToHex() == WAHL.farbe:ToHex() then farbe = true end
			if (t.Position - pos).Magnitude > 3.5 or t.Anchored then nahDran = false end
		end
	end
	local nochmal = Regung.zerfall({ pos = pos, opfer = "A" })
	pruefe("Zerfallen: Der Roboter fliegt in 12 eigene Teile auseinander (eigene Lackfarbe, von ihrem Platz aus), jeder nur einmal", ja and da == 12 and fliegt == 12 and farbe and nahDran and not nochmal, da .. " Teile")
	M.lauf(3.5)
	local da2, fliegt2 = wracks()
	pruefe("Zerfallen: Nach gut 3 s liegt nichts mehr herum, die Teile warten auf den nächsten", da2 == 12 and fliegt2 == 0, da2 .. " im Vorrat, " .. fliegt2 .. " sichtbar")
	local teileVor = M.zaehler.Part
	local bauteile = 0
	for i = 1, 14 do
		local vor = M.zaehler.Part
		local z, _, zw = stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = 1 }, V(i, 2.3, 5))
		bauteile += M.zaehler.Part - vor
		M.lauf(0.05, function() kamera(zw) end)
		Regung.zerfall({ pos = zw.Position, opfer = "Z", zombie = true })
		z:Destroy()
	end
	local da3 = wracks()
	pruefe("Zerfallen: 14 Zombies auf einmal bleiben im Vorrat von 36 Teilen", da3 <= 36 and M.zaehler.Part - teileVor - bauteile == da3 - 12, da3 .. " Teile")
	M.lauf(4)
	Leistung.stufe = 1
	local g2, _, w2 = stelle(WAHL, V(5, 2.3, 5))
	M.lauf(0.1, function() kamera(w2) end)
	Regung.zerfall({ pos = w2.Position, opfer = "A" })
	local _, wenig = wracks()
	g2:Destroy()
	M.lauf(4)
	Leistung.stufe = 3
	local g3, _, w3 = stelle(WAHL, V(5, 2.3, 5))
	M.lauf(0.1, function() kamera(w3) end)
	cam.CFrame = M.CFrame.new(V(5, 2, 400))
	local weit = Regung.zerfall({ pos = w3.Position, opfer = "A" })
	pruefe("Zerfallen: auf „Niedrig“ nur 4 Teile, weiter weg als 150 Studs gar nicht", wenig == 4 and weit == false, wenig .. " Teile")
	g3:Destroy()
	for _, unsinn in { false, {}, { pos = 5 }, { pos = V(900, 0, 900) } } :: { any } do
		if Regung.zerfall(unsinn) then weit = true end
	end
	Regung.schuss(nil, nil)
	Regung.schuss(V(0, 0, 0), {})
	pruefe("Unsinnige Meldungen ändern nichts", weit == false)
end

-- 7) Rechenlast: 8 Roboter und 20 Zombies nah vor der Kamera (Zeit in der Nachbildung, nicht in Roblox)
do
	local l = {}
	for i = 1, 8 do table.insert(l, (stelle(WAHL, V(i * 3 - 14, 2.3, -10)))) end
	for i = 1, 20 do table.insert(l, (stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = i % 4 + 1 }, V(i * 2 - 20, 2.3, -18)))) end
	for _, f in l do f:FindFirstChildOfClass("Humanoid"):Move(V(1, 0, 0)) end
	cam.CFrame = M.CFrame.lookAt(V(0, 8, 22), V(0, 2, -12))
	M.lauf(0.2)
	local t0 = os.clock()
	for _ = 1, 200 do Regung.bild(0.03) end
	local ms = (os.clock() - t0) / 200 * 1000
	pruefe("Rechenlast: 28 Figuren je Bild bleiben klein", Regung.gerechnet == 28, string.format("%d Figuren, %.2f ms je Bild in der Nachbildung (CFrame dort aus Tabellen, in Roblox eingebaut)", Regung.gerechnet, ms))
	for _, f in l do f:Destroy() end
end

-- 8) Skins: jeder hat ein eigenes Aussehen (SkinBild.luau), alles nur Zierde, Kosten je Grafikstufe begrenzt
do
	local SB, SL = holen("shared/SkinBild"), holen("client/SkinLeben")
	local falsch, meiste, anDenGrenzen, bilder = "", { 0, 0, 0 }, 0, {} :: { [string]: string }
	local bewegt, starr = 0, ""
	for i0 = 1, #D.SKINS - 1 do
		local n = D.SKINS[i0 + 1].n
		if not SB.GRUND[n] or not SB.BAU[n] then falsch ..= n .. " fehlt " end
		for stufe = 1, 3 do
			for _, hut in { 0, 7 } do
				local a, b = SB.farben(i0)
				local f = Bau.roboter({ name = "x", farbe = a, arm = b, skin = i0, hut = hut })
				local kleid = SB.anziehen(f, i0, stufe)
				if not kleid or f:GetAttribute("Skin") ~= i0 then falsch ..= n .. " leer " continue end
				meiste[stufe] = math.max(meiste[stufe], kleid.anzahl)
				if stufe == 3 and hut == 0 then
					if kleid.anzahl < 5 then falsch ..= n .. " kaum Teile " end
					local abdruck = ""
					for _, t in kleid.ordner:GetChildren() do
						if t:IsA("BasePart") and t.Color then abdruck ..= string.format("%.2f%.2f%s ", t.Size.X, t.Size.Y, t.Color:ToHex()) end
					end
					if bilder[abdruck] then falsch ..= n .. " sieht aus wie " .. bilder[abdruck] .. " " end
					bilder[abdruck] = n
					-- bewegt sich etwas (Lage, Farbe oder Durchsicht)?
					local function stand(): string
						local s = ""
						for _, t in f:GetDescendants() do
							if t:IsA("BasePart") then
								local mo = t:FindFirstChild("SkinZug")
								local tr = if mo and mo.Transform then mo.Transform else M.CFrame.new()
								local p = tr.Position + tr.LookVector * 3 + tr.UpVector * 5 -- Lage und Drehung
								s ..= string.format("%.2f,%.2f,%.2f,%s,%.1f;", p.X, p.Y, p.Z, if t.Color then t.Color:ToHex() else "", t.Transparency or 0)
							end
						end
						return s
					end
					local s0 = stand()
					local anders2 = false
					for k = 1, 24 do
						kleid.bild(100 + k * 0.23, 8)
						if k > 1 and stand() ~= s0 then anders2 = true end
						if k == 1 then s0 = stand() end
					end
					if anders2 then bewegt += 1 else starr ..= n .. " " end
				end
				for _, t in kleid.ordner:GetDescendants() do
					if t:IsA("BasePart") then
						if t.CanQuery ~= false or t.CanCollide ~= false or t.CanTouch ~= false or t.CastShadow ~= false then falsch ..= n .. " im Weg " end
						local g = t:FindFirstChildOfClass("Weld") or t:FindFirstChildOfClass("Motor6D")
						if not g or not g.Part0 or g.Part0.Parent ~= f then falsch ..= n .. " lose " end
					end
				end
				if stufe < 3 and #kleid.licht > 0 then falsch ..= n .. " Licht auf Stufe " .. stufe .. " " end
			end
		end
	end
	pruefe("Skins: Alle " .. (#D.SKINS - 1) .. " haben eigene Muster und Anbauten, keine zwei gleich, nichts davon ist treffbar oder lose", falsch == "", string.sub(falsch, 1, 300))
	pruefe("Skins: höchstens 6 Teile auf Niedrig, 14 auf Mittel, 30 auf Hoch", meiste[1] <= 6 and meiste[2] <= 14 and meiste[3] <= 30, table.concat(meiste, "/"))
	pruefe("Skins: Jeder bewegt sich oder leuchtet im Wechsel", bewegt == #D.SKINS - 1, bewegt .. " von " .. (#D.SKINS - 1) .. (if starr ~= "" then ", starr: " .. starr else ""))
	-- Mannschaft: Der Lack behält die Teamfarbe, auch bei Skins, die sonst die Farbe wechseln
	local team = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = 7, team = true })
	local kleid = SB.anziehen(team, 7, 3)
	kleid.bild(3, 0)
	kleid.bild(9, 0)
	local ohneTeam = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = 7 })
	SB.anziehen(ohneTeam, 7, 3).bild(9, 0)
	pruefe("Skins: Im Team-Modus bleiben Lack und Leuchten in der Teamfarbe", team.PanzerL.Color:ToHex() == C(230, 40, 40):ToHex() and team.Brustlicht.Color:ToHex() == C(230, 40, 40):ToHex() and ohneTeam.PanzerL.Color:ToHex() ~= C(230, 40, 40):ToHex())

	local teamFalsch = ""
	for i = 1, #D.SKINS - 1 do
		local f = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = i, team = true })
		SB.anziehen(f, i, 3).bild(4, 6)
		for _, t in { f.BrustL, f.PanzerL, f.SchieneR } do
			local mat = t.Material
			if t.Color:ToHex() ~= C(230, 40, 40):ToHex() or t.Reflectance > 0.16 or mat ~= M.Enum.Material.SmoothPlastic and mat ~= M.Enum.Material.Metal and mat ~= M.Enum.Material.Foil then teamFalsch ..= D.SKINS[i + 1].n .. " " break end
		end
	end
	-- Blaues Team: keine großen roten Flächen (Deckflügel, Umhang, Brustplatten; Flammen und Lichtschleier dürfen leuchten), rotes Team: keine großen blauen
	local gegner = ""
	for i = 1, #D.SKINS - 1 do
		for _, fall in { { C(70, 140, 255), 0 }, { C(230, 40, 40), 0.61 } } do
			local f = Bau.roboter({ name = "x", farbe = fall[1], akzent = fall[1], skin = i, team = true })
			for _, t in SB.anziehen(f, i, 3).ordner:GetChildren() do
				if t:IsA("BasePart") and t.Color and t.Transparency < 0.9 and t.Material ~= M.Enum.Material.Neon and t.Size.X * t.Size.Y + t.Size.Y * t.Size.Z + t.Size.X * t.Size.Z > 0.3 then
					local h, s, v = t.Color:ToHSV()
					local weg = math.abs(h - fall[2])
					if math.min(weg, 1 - weg) < 0.05 and s > 0.45 and v > 0.3 then gegner ..= D.SKINS[i + 1].n .. " " break end
				end
			end
		end
	end
	pruefe("Skins: Im Team trägt niemand große Flächen in der Farbe des Gegners", gegner == "", gegner)
	pruefe("Skins: Kein Skin verschluckt im Team die Teamfarbe (glatter Lack, wenig Spiegelglanz)", teamFalsch == "", teamFalsch)

	-- SkinLeben: nur nah, begrenzte Anzahl, folgt der Grafikstufe, nie vor der eigenen Ich-Sicht
	local stufe0 = Leistung.stufe
	Leistung.stufe = 3
	SL.start()
	local l = {}
	for i = 1, 16 do table.insert(l, (stelle({ name = "S" .. i, farbe = C(90, 90, 200), skin = i }, V(i * 3 - 24, 2.3, -10)))) end
	local fern = stelle({ name = "Fern", farbe = C(90, 90, 200), skin = 9 }, V(0, 2.3, -200))
	cam.CFrame = M.CFrame.lookAt(V(0, 5, 14), V(0, 2, -12))
	M.lauf(5)
	local function zahl(): (number, number)
		local n, licht = 0, 0
		for _, f in l do
			local k = f:FindFirstChild("SkinBild")
			if k then
				n += 1
				for _, t in k:GetDescendants() do if t.ClassName == "PointLight" and t.Enabled then licht += 1 end end
			end
		end
		return n, licht
	end
	local h, hl = zahl()
	local fernLeer = fern:FindFirstChild("SkinBild") == nil
	local g = SL.bewegt
	Leistung.stufe = 2
	M.lauf(4)
	local m, ml = zahl()
	Leistung.stufe = 1
	M.lauf(3)
	local n, nl = zahl()
	pruefe("Skins im Match: Hoch 12 Roboter und 3 Lichter, Mittel 6, Niedrig 3 ohne Licht; weit weg wird nichts gebaut", h == 12 and hl <= 3 and hl >= 1 and m == 6 and ml == 0 and n == 3 and nl == 0 and fernLeer and g > 0,
		string.format("%d/%d/%d, Lichter %d/%d/%d", h, m, n, hl, ml, nl))
	Leistung.stufe = 3
	ich.Character = l[8]
	cam.CFrame = M.CFrame.lookAt(l[8].PrimaryPart.Position + V(0, 1.4, 0), V(0, 2, -60))
	M.lauf(4)
	local innen = l[8]:FindFirstChild("SkinBild") == nil
	ich.Character = nil
	pruefe("Skins im Match: In der Ich-Sicht hängt nichts vor der eigenen Kamera", innen)
	-- Zwei Roboter überholen sich an der Grenze (Mittel: Platz 6 und 7): Die Kleider bleiben, wo sie sind
	Leistung.stufe = 2
	cam.CFrame = M.CFrame.lookAt(V(0, 5, 14), V(0, 2, -12))
	M.lauf(4)
	local wechsel, traegtVor = 0, {} :: any
	for _, f in l do traegtVor[f] = f:FindFirstChild("SkinBild") end
	for k = 1, 12 do
		cam.CFrame = M.CFrame.lookAt(V(if k % 2 == 0 then 1.6 else -1.6, 5, 14), V(0, 2, -12))
		M.lauf(0.4)
		for _, f in l do
			local j = f:FindFirstChild("SkinBild")
			if j ~= traegtVor[f] then wechsel += 1 end
			traegtVor[f] = j
		end
	end
	pruefe("Skins im Match: Wer schon Muster trägt, behält sie, wenn ein anderer nur knapp näher kommt", wechsel == 0, wechsel .. " Wechsel")
	for _, f in l do f:Destroy() end
	fern:Destroy()
	M.lauf(0.5)
	pruefe("Skins im Match: Verschwundene Figuren werden vergessen", #SL.liste == 0, #SL.liste .. " übrig")
	Leistung.stufe = stufe0
end

-- 9) Gesten: Jubel nach einem Abschuss, Tanz und Winken in der Lobby, Laufen bricht ab, Trefferzonen bleiben stehen
do
	local f, hum, w = stelle(WAHL, V(5, 2.3, 5))
	M.lauf(0.4, function() kamera(w) end)
	local kopf0 = lagen(f)[f.Head].p
	local function hoechsteHand(sek: number): (number, number)
		local hoch, zone = -9, 0
		M.lauf(sek, function()
			kamera(w)
			local lage = lagen(f)
			hoch = math.max(hoch, lage[f.FaustL].p.Y - w.Position.Y)
			zone = math.max(zone, (lage[f.Head].p - kopf0).Magnitude)
		end)
		return hoch, zone
	end
	local ruhe = hoechsteHand(0.5)
	Regung.zerfall({ pos = V(0, -500, 0), opfer = "Niemand", taeter = "A" })
	local jubel, z1 = hoechsteHand(1.4)
	local danach = hoechsteHand(0.4)
	pruefe("Geste: Nach einem Abschuss reißt der Schütze die Faust hoch und nimmt sie wieder herunter, die Trefferzone steht", jubel > ruhe + 0.8 and danach < ruhe + 0.2 and z1 < 1e-6, string.format("Hand %.2f → %.2f → %.2f", ruhe, jubel, danach))
	local ok = true
	local text = ""
	for name in Regung.GESTEN do
		local da = Regung.geste(f, name)
		local h, z = hoechsteHand(1)
		M.lauf(2.6, function() kamera(w) end)
		if not da or z > 1e-6 then ok = false end
		text ..= string.format("%s %.1f ", name, h)
	end
	Regung.geste(f, "tanz")
	M.lauf(0.6, function() kamera(w) end)
	hum:Move(V(1, 0, 0))
	M.lauf(0.6, function() kamera(w) end)
	local ab = Regung.von(f).geste == nil
	hum:Move(V(0, 0, 0))
	pruefe("Gesten: winken, kratzen, strecken, Waffe prüfen, jubeln, tanzen laufen durch; Loslaufen bricht ab; Unbekanntes tut nichts", ok and ab and Regung.geste(f, "quatsch") == false, text)
	f:Destroy()
end

-- 10) Siegerehrung am Matchende (Sieger.luau, angestoßen von Ansage.luau): Treppchen, Skins, Gesten, Kamera, Überspringen, Aufräumen
do
	local A, S, SL = holen("client/Ansage"), holen("client/Sieger"), holen("client/SkinLeben")
	local UIS, Dienst = game:GetService("UserInputService"), game:GetService("RunService")
	local pg = ich:WaitForChild("PlayerGui")
	local menue = M.inst("ScreenGui", "Blechduell")
	menue.Enabled = true
	menue.Parent = pg
	local stufe0 = Leistung.stufe
	cam.ViewportSize = M.Vector2.new(1280, 720)
	A.ehrung, A.ehrungZu = S.start, S.zu
	-- wie in Main.client: erst der gewöhnliche Ablauf (hier: kreisende Kamera), dann die Ehrung
	local gehoert = false
	Dienst:BindToRenderStep("Ehrung", 1, function(dt: number)
		cam.CameraType, cam.FieldOfView = M.Enum.CameraType.Custom, 80
		cam.CFrame = M.CFrame.lookAt(V(40, 50, 40), V(0, 4, 0))
		gehoert = S.bild(cam, dt)
	end)
	local fertig = 0 -- so oft kam die Belohnung an die Reihe
	A.nachRangliste(function() fertig += 1 end)
	local AUSSEHEN = { { 12, 7, 5 }, { 9, 12, 7 }, { 26, 16, 3 }, { 3, 0, 1 }, { 20, 21, 9 }, { 30, 27, 6 }, { 14, 3, 2 }, { 7, 5, 8 } } -- Skin, Hut, Waffe
	local function endstand(modus: string, anzahl: number, podest: number, eigener: number, mehr: { [string]: any }?): any
		local s: any = { phase = "ende", modus = modus, modusName = modus, tafel = {}, podest = {}, sieger = "Bot1", runde = 7, stufen = 11, teams = { 3, 2 }, rest = 12 }
		for i = 1, anzahl do
			s.tafel[i] = { id = 100 + i, name = "Bot" .. i, k = 20 - i, t = 3, punkte = 100 - i, stufe = 4, farbe = C(255, 90, 80), uid = if i == eigener then 1 else nil }
		end
		for i = 1, podest do
			local a = AUSSEHEN[i]
			s.podest[i] = { id = 100 + i, farbe = C(60 + i * 20, 90, 200), arm = C(90, 90, 100), skin = a[1], hut = a[2], wi = a[3] }
		end
		for k, v in mehr or {} do s[k] = v end
		return s
	end
	local function los(s: any) A.stand({ phase = "spiel", modus = s.modus, tafel = s.tafel, rest = 0 }, s) end
	local function helden(): { any }
		local l = {}
		for _, m in workspace:GetChildren() do
			if m.ClassName == "Model" and m.Name == "Sieger" then table.insert(l, m) end
		end
		return l
	end
	local function buehne(): any return workspace:FindFirstChild("Siegerbuehne") end
	local function bild(): any
		local g = pg:FindFirstChild("BlechduellSieger")
		return if g then g:FindFirstChild("Ehrung") else nil
	end
	local function sauber(): string
		local t = ""
		if buehne() then t ..= "Bühne " end
		if #helden() > 0 then t ..= #helden() .. " Roboter " end
		if bild() then t ..= "Bild " end
		if not menue.Enabled then t ..= "Menü weg " end
		if S.laeuft() or gehoert then t ..= "Kamera " end
		if M.coreGui.Chat == false and not A.rang then t ..= "Chat " end
		return t
	end
	-- Punkt im Bild? (−1 bis 1 = sichtbar)
	local function imBild(p: any): (number, number)
		local r = cam.CFrame:PointToObjectSpace(p)
		local h = math.tan(math.rad(cam.FieldOfView) / 2)
		if r.Z >= -0.5 then return 9, 9 end
		return r.X / -r.Z / h / (cam.ViewportSize.X / cam.ViewportSize.Y), r.Y / -r.Z / h
	end
	local hoerer0 = #UIS.InputBegan.h

	-- a) ganze Ehrung in Jeder gegen jeden
	Leistung.stufe = 3
	local konfetti0 = M.teilchen.Konfetti or 0
	local ab = M.jetzt()
	los(endstand("dm", 8, 3, 2))
	M.lauf(0.2)
	pruefe("Siegerehrung: Am Matchende verschwinden Menü und Anzeige sofort, die Kamera bleibt noch auf dem Feld, bis die Blende zu ist", not menue.Enabled and S.laeuft() and not gehoert and A.rang == nil and M.coreGui.Chat == false)
	M.lauf(0.57)
	local b = buehne()
	local stufen, falsch = {} :: { number }, ""
	local l = helden()
	table.sort(l, function(x: any, y: any) return x.PrimaryPart.Position.Y > y.PrimaryPart.Position.Y end)
	for i, f in l do
		local a = AUSSEHEN[i]
		local w = f.PrimaryPart
		local tritt = b:FindFirstChild("Tritt" .. i)
		local oben = tritt.Position.Y + tritt.Size.Y / 2
		local lage = lagen(f)
		stufen[i] = oben
		if f:GetAttribute("Skin") ~= a[1] or not f:FindFirstChild("SkinBild") then falsch ..= i .. " ohne Skin " end
		if not f:FindFirstChild("Hut") then falsch ..= i .. " ohne Hut " end
		if not f:FindFirstChild("Waffe") or f.Waffe:GetAttribute("Nr") ~= nil and f.Waffe:GetAttribute("Nr") ~= a[3] then falsch ..= i .. " ohne Waffe " end
		if f:FindFirstChildOfClass("Humanoid") or not w.Anchored then falsch ..= i .. " mit Physik " end
		for _, t in f:GetDescendants() do
			if t:IsA("BasePart") and (t.CanCollide or t.CanTouch) then falsch ..= t.Name .. " stößt an " break end
		end
		if math.abs(w.Position.X - tritt.Position.X) > 0.01 or math.abs(math.min(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y) - oben) > 0.12 then falsch ..= i .. string.format(" steht falsch (%.2f statt %.2f) ", math.min(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y), oben) end
		if w.CFrame.LookVector.Z > -0.9 then falsch ..= i .. " schaut weg " end
	end
	pruefe("Siegerehrung: drei Roboter mit eigenem Skin, Hut und Waffe stehen auf Gold, Silber und Bronze – fertig angezogen, bevor das Bild aufgeht", #l == 3 and falsch == "" and stufen[1] > stufen[2] + 0.5 and stufen[2] > stufen[3] + 0.3
		and l[2].PrimaryPart.Position.X > l[1].PrimaryPart.Position.X and l[3].PrimaryPart.Position.X < l[1].PrimaryPart.Position.X and not bild().Visible, falsch)
	local Lob = holen("server/Lobby")
	pruefe("Siegerehrung: Die Halle steht weit weg von Karte und Lobby", S.ORT.Magnitude > 2000 and (S.ORT - Lob.MITTE).Magnitude > 2000)
	-- Fahrt mitschreiben: ruhig, alle im Bild, jeder tut etwas, der Sieger springt
	local ruck, draussen, vorher, schrittVor = 0, "", nil :: any, nil :: any
	local gesten: { { [string]: boolean } } = { {}, {}, {} }
	local hoch, durch, schilder, offen, wurzelWeg = 0, 0, 0, 0, 0
	local stand = {}
	for i, f in l do stand[i] = f.PrimaryPart.Position end
	local rangAb = nil :: number?
	while M.jetzt() - ab < 7.5 and not rangAb do
		M.lauf(0.03)
		if A.rang then rangAb = M.jetzt() - ab break end
		if not gehoert then draussen ..= "Kamera weg " break end
		local p = cam.CFrame.Position
		if vorher then
			local schritt = p - vorher
			if schrittVor then ruck = math.max(ruck, (schritt - schrittVor).Magnitude) end
			schrittVor = schritt
		end
		vorher = p
		local bi = bild()
		if bi and bi.Visible then
			offen += 1
			local alle = 0
			for i, f in l do
				local w = f.PrimaryPart
				for _, dy in { -2.2, 3 } do
					local x, y = imBild(stand[i] + V(0, dy, 0))
					if math.abs(x) > 0.97 or y > 0.68 or y < -1 then draussen ..= string.format("%d bei %.1f s (%.2f %.2f) ", i, M.jetzt() - ab, x, y) end
				end
				local r = Regung.von(f)
				if r and r.geste then gesten[i][r.geste] = true end
				if i == 1 then hoch = math.max(hoch, w.Position.Y - stand[1].Y) end
				wurzelWeg = math.max(wurzelWeg, math.abs(w.Position.X - stand[i].X))
				local lage = lagen(f)
				durch = math.max(durch, stufen[i] - math.min(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y))
			end
			for _, t in b:GetChildren() do
				local sch = if t.Name == "Namensort" then t:FindFirstChild("Schild") else nil
				if sch and sch.Enabled then alle += 1 end
			end
			schilder = math.max(schilder, alle)
		end
	end
	pruefe("Siegerehrung: Die Kamera fährt ruhig und hat die ganze Zeit alle drei vom Fuß bis zum Hut im Bild", offen > 150 and draussen == "" and ruck < 0.02, string.format("%d Bilder, größter Tempowechsel %.4f Studs je Bild %s", offen, ruck, string.sub(draussen, 1, 200)))
	pruefe("Siegerehrung: Der Sieger springt vor Freude und tanzt, die anderen jubeln, winken und tanzen; niemand sinkt in die Stufe ein", hoch > 1.3 and hoch < 2 and gesten[1].jubel and gesten[1].tanz and gesten[2].winken and gesten[2].tanz and gesten[3].jubel and gesten[3].winken and durch < 0.12 and wurzelWeg < 0.01,
		string.format("Sprung %.2f Studs, Sohle höchstens %.2f in der Stufe", hoch, durch))
	pruefe("Siegerehrung: Namen und Punkte aller drei erscheinen, das Konfetti fliegt", schilder == 3 and (M.teilchen.Konfetti or 0) - konfetti0 >= 100, schilder .. " Schilder, " .. ((M.teilchen.Konfetti or 0) - konfetti0) .. " Blättchen")
	pruefe("Siegerehrung: Danach kommt von selbst die Rangliste, dahinter wird abgeräumt", rangAb ~= nil and rangAb > 5.7 and rangAb < 6.1, string.format("Rangliste nach %.2f s", rangAb or -1))
	M.lauf(0.7)
	local rest = sauber()
	pruefe("Siegerehrung: Nichts bleibt übrig – Bühne, Roboter, Bild und Tastenabfrage sind weg, Menü und Kamera zurück", rest == "" and A.rang ~= nil and #UIS.InputBegan.h == hoerer0, rest)
	while A.rang and M.jetzt() - ab < 12 do M.lauf(0.03) end
	local zuNach = M.jetzt() - ab
	pruefe("Siegerehrung: Die Rangliste endet so, dass die Belohnung vor ihrer Notbremse (9 s) und vor der Lobby (12 s) drankommt – genau einmal", fertig == 1 and zuNach > 8 and zuNach < 9, string.format("nach %.2f s", zuNach))

	-- b) Überspringen: ein Klick aus dem Gefecht zählt nicht, danach reicht Taste, Controller oder Tippen; die Rangliste bleibt dann so lange wie sonst
	local wege, zeit = "", 0
	for _, weg in { "taste", "knopf", "pad" } do
		los(endstand("dm", 6, 3, 1))
		M.lauf(1)
		local function druecken()
			if weg == "knopf" then
				local bi = bild()
				if bi then bi.Weiter.Activated:Fire() end
			else
				UIS.InputBegan:Fire({ KeyCode = if weg == "taste" then M.Enum.KeyCode.Space else M.Enum.KeyCode.ButtonA, UserInputType = M.Enum.UserInputType.Keyboard }, weg == "pad")
			end
		end
		druecken()
		M.lauf(0.1)
		if A.rang then wege ..= weg .. " zu früh " end
		M.lauf(0.8)
		UIS.InputBegan:Fire({ KeyCode = M.Enum.KeyCode.W, UserInputType = M.Enum.UserInputType.Keyboard }, false)
		M.lauf(0.03)
		if A.rang then wege ..= "W überspringt " end
		druecken()
		M.lauf(0.03)
		if not A.rang then wege ..= weg .. " tut nichts " end
		local t0 = M.jetzt()
		M.lauf(0.7)
		wege ..= sauber()
		while A.rang and M.jetzt() - t0 < 9 do M.lauf(0.03) end
		zeit = M.jetzt() - t0
		if math.abs(zeit - A.RANG_SEK) > 0.2 then wege ..= string.format("Rangliste %.1f s ", zeit) end
	end
	pruefe("Siegerehrung: Überspringen mit Leertaste, Tippen und Controller; Laufen (W) und ein Klick aus dem Gefecht zählen nicht; die Rangliste bleibt dann volle 5,5 s", wege == "" and fertig == 4, wege)

	-- c) Abbruch zu jedem Zeitpunkt: Lobby oder nächstes Match räumen sofort alles weg, nichts kommt nach
	local reste = ""
	for _, nach in { 0, 0.05, 0.12, 0.45, 0.79, 1.5, 4, 5.97 } do
		for _, phase in { "spiel", "pause" } do
			local s = endstand("dm", 4, 3, 1)
			los(s)
			if nach > 0 then M.lauf(nach) end
			local neu = { phase = phase, modus = "dm", modusName = "x", karte = "Arena", tafel = s.tafel, ziel = 20, rest = 60, wartet = true, teams = { 0, 0 } }
			A.stand(s, neu)
			M.lauf(0.03)
			local r = sauber()
			M.lauf(1)
			r ..= sauber()
			if A.blende.BackgroundTransparency < 1 then r ..= "Bildschirm bleibt dunkel " end
			if r ~= "" or A.rang then reste ..= string.format("%s nach %.2f s: %s%s", phase, nach, r, if A.rang then "Rangliste " else "") end
		end
	end
	pruefe("Siegerehrung: Beginnt mittendrin das nächste Match oder die Lobby, ist sofort alles weg und kommt nicht wieder", reste == "" and #UIS.InputBegan.h == hoerer0, reste)

	-- d) Zombies: die ganze Gruppe; Grafikstufen begrenzen sie, man selbst ist immer dabei
	local gruppe, wieviele = "", ""
	for stufe = 1, 3 do
		Leistung.stufe = stufe
		los(endstand("zm", 8, 8, 7))
		M.lauf(2.6)
		local r = helden()
		local ichDabei, sichtbar = false, 0
		for _, f in r do
			local x, y = imBild(f.PrimaryPart.Position)
			if math.abs(x) < 0.9 and math.abs(y) < 0.75 then sichtbar += 1 end
		end
		local licht, kegel, regen, teileZahl = 0, 0, 0, 0
		for _, t in buehne():GetDescendants() do
			if t.ClassName == "SpotLight" and t.Enabled and t.Shadows then licht += 1 end
			if t.ClassName == "Beam" then kegel += 1 end
			if t.ClassName == "ParticleEmitter" and t.Enabled then regen += 1 end
			if t:IsA("BasePart") then
				teileZahl += 1
				if t.CanCollide or t.CanQuery or t.CanTouch or not t.Anchored then gruppe ..= t.Name .. " ist nicht nur Zierde " end
			end
			if t.Name == "Wer" and string.find(t.Text, "Bot7 (du)", 1, true) then ichDabei = true end
		end
		local soll = ({ 4, 6, 8 })[stufe]
		if #r ~= soll or sichtbar ~= soll or not ichDabei then gruppe ..= string.format("Stufe %d: %d Roboter, %d sichtbar, ich %s ", stufe, #r, sichtbar, tostring(ichDabei)) end
		if (licht > 0) ~= (stufe == 3) or kegel ~= ({ 0, 4, 6 })[stufe] or (regen > 0) ~= (stufe > 1) or teileZahl > 75 then gruppe ..= string.format("Stufe %d: Schatten %d, Kegel %d, Regen %d, Teile %d ", stufe, licht, kegel, regen, teileZahl) end
		wieviele ..= #r .. "/" .. teileZahl .. " "
		A.stand({ phase = "ende", tafel = {}, rest = 5 }, { phase = "pause", wartet = true, rest = 0, tafel = {} })
		M.lauf(0.03)
	end
	pruefe("Siegerehrung bei Zombies: die Gruppe steht zusammen (Niedrig 4, Mittel 6, Hoch 8), man selbst ist immer dabei; Schatten, Lichtkegel und Konfettiregen nach Grafikstufe", gruppe == "" and sauber() == "", if gruppe == "" then "Roboter/Bühnenteile " .. wieviele else gruppe)

	-- e) Handy quer, Tablet, hochkant: alle bleiben im Bild
	local eng = ""
	Leistung.stufe = 2
	for _, vp in { { 812, 375 }, { 1024, 768 }, { 390, 844 } } do
		cam.ViewportSize = M.Vector2.new(vp[1], vp[2])
		los(endstand("dm", 4, 3, 1))
		M.lauf(5.6)
		for _, f in helden() do
			local x, y = imBild(f.PrimaryPart.Position)
			if math.abs(x) > 0.95 or math.abs(y) > 0.8 then eng ..= string.format("%dx%d (%.2f %.2f) ", vp[1], vp[2], x, y) end
		end
		if #helden() ~= 3 then eng ..= "keine Roboter " end
		S.zu()
	end
	cam.ViewportSize = M.Vector2.new(1280, 720)
	pruefe("Siegerehrung: Auf Handy quer, Tablet und hochkant passen alle drei ins Bild", eng == "", eng)

	-- f) Team, wenige Spieler, keine Angaben, Fehler beim Bauen
	Leistung.stufe = 3
	los(endstand("tdm", 6, 3, 5, { siegerTeam = 0, sieger = "Team Rot" }))
	M.lauf(1)
	local team = #helden() == 3
	for _, f in helden() do
		if f:GetAttribute("SkinTeam") ~= true then team = false end
	end
	S.zu()
	los(endstand("dm", 2, 2, 1))
	M.lauf(1)
	local zwei = #helden() == 2 and buehne():FindFirstChild("Stufe2") ~= nil and buehne():FindFirstChild("Stufe3") == nil
	S.zu()
	pruefe("Siegerehrung: Im Team tragen alle Teamfarben; bei zwei Spielern gibt es keine leere dritte Stufe", team and zwei)
	M.lauf(1)
	los(endstand("dm", 4, 0, 1, { podest = false }))
	local ohne = A.rang ~= nil and not S.laeuft()
	A.rangZu(true)
	los(endstand("dm", 4, 0, 1))
	ohne = ohne and A.rang ~= nil and not S.laeuft()
	A.rangZu(true)
	local echt, warnVor = Bau.roboter, #M.warnungen
	Bau.roboter = function(): any error("Probe") end
	los(endstand("dm", 4, 3, 1))
	M.lauf(0.8)
	Bau.roboter = echt
	local rest2 = sauber()
	pruefe("Siegerehrung: Ohne Angaben vom Server oder bei einem Fehler kommt gleich die Rangliste, nichts bleibt hängen", ohne and A.rang ~= nil and rest2 == "" and #M.warnungen == warnVor + 1 and A.blende.BackgroundTransparency == 1, rest2)
	A.rangZu(true)
	-- g) Weil die Belohnung jetzt später kommt, läuft sie über den Wechsel in die Lobby hinweg: Füllt sie den Bildschirm, schiebt sich keine Blende davor
	local blenden = {}
	for _, voll in { true, false } do
		A.verdeckt = function(): boolean return voll end
		A.auf(0)
		A.stand({ phase = "ende", tafel = {}, rest = 2 }, { phase = "ende", tafel = {}, rest = 1 })
		table.insert(blenden, A.blende.BackgroundTransparency)
		A.auf(0)
		local zu0, mal = A.zu, 0
		A.zu = function(sek: number)
			mal += 1
			zu0(sek)
		end
		A.stand({ phase = "ende", tafel = {}, rest = 1 }, { phase = "pause", wartet = true, rest = 0, tafel = {} })
		A.zu = zu0
		table.insert(blenden, mal)
	end
	A.verdeckt = nil
	pruefe("Belohnung über den Wechsel in die Lobby: keine Blende davor, solange sie den Bildschirm füllt; sonst blendet es wie gewohnt", blenden[1] == 1 and blenden[2] == 0 and blenden[3] == 0 and blenden[4] == 1, table.concat(blenden, " / "))
	Dienst:BindToRenderStep("Ehrung", 1, function() end)
	menue:Destroy()
	Leistung.stufe = stufe0
	M.lauf(1.5)
	pruefe("Siegerehrung: Auch Bewegung und Skins haben die Sieger vergessen", #SL.liste == 0 and Regung.gerechnet == 0, #SL.liste .. " Skins, " .. Regung.gerechnet .. " Figuren")
end

if #M.fehler > 0 then
	schlecht += 1
	print("  ✗ Laufzeitfehler: " .. tostring(M.fehler[1]))
end
print(if schlecht == 0 then "Alle " .. gut .. " Roboter-Prüfungen bestanden" else "FEHLER bei den Robotern (" .. schlecht .. ")")
if schlecht > 0 then error("Roboter-Prüfung fehlgeschlagen") end
