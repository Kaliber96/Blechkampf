-- Roboter-Prüfungen (siehe roboter.sh): Bauplan der Figuren (Bau.luau), ihre Bewegung beim Spieler (Regung.luau), Skins und Hüte.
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
	-- Zombies haben seit R-1.9 Knie, Ellbogen und Kiefer. Sind mehr als 8 Figuren da, baut der Server sie schlicht: 24 davon zusammen haben dann etwa so viele Teile wie 8 Roboter.
	local zmax, zschlicht, zboss = 0, 0, 0
	for _, a in ARTEN do
		local n = einer(Bau.roboter({ name = "x", farbe = C(110, 114, 80), zombie = true, art = a }), "Zombie " .. tostring(a))
		local n2 = einer(Bau.roboter({ name = "x", farbe = C(110, 114, 80), zombie = true, art = a, schlicht = true }), "Zombie schlicht " .. tostring(a))
		if a == "boss" then zboss = math.max(n, n2) else zmax, zschlicht = math.max(zmax, n), math.max(zschlicht, n2) end
		table.insert(zombies, tostring(a) .. ":" .. n .. "/" .. n2)
	end
	pruefe("Teilezahl: Roboter mit Hut und Waffe höchstens 130, Zombie höchstens 52, im Gedränge 42, Boss 68", groesst <= 130 and zmax <= 52 and zschlicht <= 42 and zboss <= 68, "Roboter höchstens " .. groesst .. " (" .. wer .. "), Zombies " .. table.concat(zombies, " "))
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
Regung.aufstehen = false -- und die Zombies stehen gleich (das Aufstehen hat seine eigene Prüfung)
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
-- ---------- Zombies ----------
local TEMPO = { [1] = 12, [2] = 15, [3] = 9, [4] = 12, boss = 7.5 } :: { [any]: number } -- so schnell schiebt sie der Server ungefähr
local MASS = { [1] = 1, [2] = 0.68, [3] = 1.5, [4] = 1, boss = 2.4 } :: { [any]: number }
local function zombie(a: any, pos: any?): (any, any, any)
	local s = MASS[a]
	local f, h, w = stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = a, mass = s }, (pos or V(0, 0, 0)) + V(0, 2.3 * s, 0))
	h.WalkSpeed = TEMPO[a]
	return f, h, w
end
-- tiefster Punkt eines Blocks
local function unten(lage: any, t: any): number
	local c, g = lage[t], t.Size
	return c.p.Y - (math.abs(c.r.Y) * g.X + math.abs(c.u.Y) * g.Y + math.abs(c.b.Y) * g.Z) / 2
end
-- größte Drehung eines Gelenks von einem Bild zum nächsten
local function dreher(f: any): () -> (number, string)
	local vor: { [any]: any } = {}
	return function()
		local groesst, wer = 0, ""
		for _, j in f:GetDescendants() do
			if j.ClassName == "Motor6D" then
				local a, b = j.Transform, vor[j]
				if b then
					local w = math.acos(math.clamp((a.r:Dot(b.r) + a.u:Dot(b.u) + a.b:Dot(b.b) - 1) / 2, -1, 1))
					if w > groesst then groesst, wer = w, j.Name end
				end
				vor[j] = a
			end
		end
		return groesst, wer
	end
end
-- Jede Art geht anders: Füße rutschen nicht und versinken nicht, der sichtbare Kopf bleibt in seiner Trefferzone, nichts springt
do
	local text, ok, takte, gleich = "", true, {}, false
	local schlurft, hebt = 0, 0
	for _, a in ARTEN do
		local f, h, w = zombie(a)
		local s = MASS[a]
		h:Move(V(0, 0, -1))
		M.lauf(1.5, function() kamera(w, V(-9, 3, -9) * s) end)
		local r = Regung.von(f)
		local lang, aR, aL = Regung.zombieGang(a, TEMPO[a] / s)
		local rutscht, steht, tief, zone, kopf, sprung, wo = 0, 0, 9, 0, 0, 0, ""
		local hochR, hochL = 0, 0
		local alt: any = nil
		local messe = dreher(f)
		local phase0, zeit0 = r.phase, M.jetzt()
		M.lauf(4, function()
			kamera(w, V(-9, 3, -9) * s)
			local lage = lagen(f)
			local b = w.CFrame:Inverse()
			local u = r.phase / (2 * math.pi) % 1
			local jetzt: any = { zeit = M.jetzt(), R = lage[f.FussR].p, L = lage[f.FussL].p, uR = u, uL = u }
			-- Der Fuß steht (Aufsetzen und Abstoßen, wo er abrollt, zählen nicht mit): Er darf sich in der Welt kaum bewegen
			local vers = if a == 1 then 0.44 elseif a == 4 then 0.48 else 0.5
			jetzt.uL = (u + vers) % 1
			for _, n in { "R", "L" } do
				local anteil = if n == "R" then aR else aL
				local x = jetzt["u" .. n]
				if alt and x < anteil * 0.72 and alt["u" .. n] > anteil * 0.12 and alt["u" .. n] < x then
					local d = jetzt[n] - alt[n]
					rutscht += V(d.X, 0, d.Z).Magnitude / (jetzt.zeit - alt.zeit)
					steht += 1
				end
				tief = math.min(tief, unten(lage, f["Fuss" .. n]) / s)
			end
			hochR, hochL = math.max(hochR, unten(lage, f.FussR) / s), math.max(hochL, unten(lage, f.FussL) / s)
			alt = jetzt
			zone = math.max(zone, ((b * lage[f.Head]).p - V(0, 1.5, 0) * s).Magnitude, (b * lage[f.Rumpf]).p.Magnitude)
			local k = lage[f.Head]:PointToObjectSpace(lage[f.Schaedel].p)
			kopf = math.max(kopf, math.abs(k.X) / (0.75 * s), math.abs(k.Y) / (0.5 * s), math.abs(k.Z) / (0.7 * s))
			local d, n = messe()
			if d > sprung then sprung, wo = d, n end
		end)
		local takt = (r.phase - phase0) / (2 * math.pi) / (M.jetzt() - zeit0)
		for _, t in takte do if math.abs(t - takt) < 0.02 then gleich = true end end
		table.insert(takte, takt)
		if a == 1 then schlurft, hebt = hochR, hochL end
		local m = if steht > 0 then rutscht / steht else 99
		if m > TEMPO[a] * 0.12 or steht < 5 or tief < -0.13 or zone > 1e-6 or kopf > 0.85 or sprung > 1.2 then ok = false end
		text ..= string.format("%s: rutscht %.1f/%d tief %.2f Kopf %.2f Takt %.1f Dreh %.2f %s · ", tostring(a), m, steht, tief, kopf, takt, sprung, wo)
		f:Destroy()
	end
	pruefe("Zombies gehen: Der stehende Fuß rutscht nicht und versinkt nicht, der Kopf bleibt in seiner Trefferzone, kein Gelenk springt, jede Art hat ihren eigenen Takt", ok and not gleich, text)
	pruefe("Schlurfer: Das kaputte rechte Bein schleift am Boden nach, das linke hebt er", schlurft < 0.12 and hebt > schlurft + 0.1, string.format("Sohle rechts höchstens %.2f, links %.2f Studs hoch", schlurft, hebt))
end
-- Wer nah ist, wird angestarrt und gegriffen
do
	local f, _, w = zombie(1)
	local function hand(): (number, number, number) -- Mittel über 2 s: Die Arme wippen dabei auf und ab
		local y, z, g, n = 0, 0, 0, 0
		M.lauf(1.5, function() kamera(w, V(-9, 3, -9)) end)
		M.lauf(2, function()
			kamera(w, V(-9, 3, -9))
			local lage = lagen(f)
			local b = w.CFrame:Inverse()
			local p = (b * lage[f.HandL]).p
			y, z, g, n = y + p.Y, z + p.Z, g - (b * lage[f.Schaedel]).b.X, n + 1
		end)
		return y / n, z / n, g / n
	end
	local y0, z0, g0 = hand()
	local gegner = stelle(WAHL, V(-5, 2.3, -5))
	local y1, z1, g1 = hand()
	gegner:Destroy()
	local y2 = hand()
	pruefe("Zombie: Wer nah ist, wird angestarrt und bekommt die Arme entgegengestreckt; ist er weg, hängen sie wieder", y1 > y0 + 0.2 and z1 < -0.8 and math.abs(g1) > math.abs(g0) + 0.25 and y2 < y1 - 0.2,
		string.format("Hand %.2f → %.2f → %.2f, vorn %.2f → %.2f, Blick zur Seite %.2f → %.2f", y0, y1, y2, z0, z1, g0, g1))
	f:Destroy()
end
-- Zombie schlägt: Arme hoch, dann vor dem Körper herunter, danach wieder wie vorher; der Boss hält sie oben, solange der Warnkreis läuft
do
	local f, h, w = stelle({ name = "Z", farbe = C(110, 114, 80), zombie = true, art = 1 }, V(0, 2.3, 0))
	h:Move(V(0, 0, 0))
	local vorn, maul = 0, 0
	local function lauf(sek: number): (number, number, number)
		local hoch, tief, zone = -9, 9, 0
		M.lauf(sek, function()
			kamera(w, V(-9, 3, -9))
			local lage = lagen(f)
			local b = w.CFrame:Inverse()
			local p = (b * lage[f.HandL]).p
			if p.Y < tief then vorn = p.Z end
			hoch, tief = math.max(hoch, p.Y), math.min(tief, p.Y)
			local k = f.Kiefer.G_Kiefer.Transform
			if k then maul = math.max(maul, -k.u.Z) end
			zone = math.max(zone, ((b * lage[f.Head]).p - V(0, 1.5, 0)).Magnitude)
		end)
		return hoch, tief, zone
	end
	lauf(0.5)
	maul = 0
	local h0, t0 = lauf(2)
	local maul0 = maul
	f:SetAttribute("Schlag", 1)
	local h1, t1, z1 = lauf(0.6)
	local vorn1, maul1 = vorn, maul
	lauf(0.3)
	local h2, t2 = lauf(1)
	f:SetAttribute("Holt", true)
	lauf(0.8)
	local _, t3 = lauf(0.4)
	f:SetAttribute("Holt", nil)
	pruefe("Zombie-Schlag: Arme fliegen hoch und hauen vor dem Körper herunter, das Maul geht auf, danach wieder normal; Ausholen hält sie oben; Trefferzonen fest",
		h1 > h0 + 1 and t1 < t0 - 0.5 and vorn1 < -0.35 and maul1 > maul0 + 0.1 and h2 < h0 + 0.25 and t2 > t0 - 0.25 and t3 > h0 + 0.5 and z1 < 1e-6,
		string.format("Ruhe %.2f bis %.2f, Schlag %.2f bis %.2f (vorn %.2f, Maul %.2f → %.2f), danach %.2f bis %.2f, Ausholen ab %.2f", t0, h0, t1, h1, vorn1, maul0, maul1, t2, h2, t3))
	f:Destroy()
end
-- Neue Zombies graben sich aus dem Boden; wer schon da war (oder beim Beitreten da ist), steht einfach
do
	Regung.aufstehen = true
	local text, ok = "", true
	for _, a in ARTEN do
		local f, _, w = zombie(a)
		local s = MASS[a]
		local anfang, groesst, zone = nil :: number?, 0, 0
		local vor: number? = nil
		local fuesse = 0
		M.lauf(2.2, function()
			kamera(w, V(-9, 3, -9) * s)
			if not Regung.von(f) then return end
			local lage = lagen(f)
			local y = lage[f.Schaedel].p.Y / s
			anfang = anfang or y
			if vor then groesst = math.max(groesst, math.abs(y - vor)) end
			vor = y
			fuesse = unten(lage, f.FussL) / s
			zone = math.max(zone, ((w.CFrame:Inverse() * lage[f.Head]).p - V(0, 1.5, 0) * s).Magnitude)
		end)
		if not (anfang and anfang < 0.6 and vor and vor > 3 and groesst < 0.45 and math.abs(fuesse) < 0.13 and zone < 1e-6) then ok = false end
		text ..= string.format("%s %.1f → %.1f (Schritt %.2f, Fuß %.2f) · ", tostring(a), anfang or 0, vor or 0, groesst, fuesse)
		f:Destroy()
	end
	Regung.aufstehen = false
	local f, _, w = zombie(1)
	M.lauf(0.1, function() kamera(w, V(-9, 3, -9)) end)
	local steht = lagen(f)[f.Schaedel].p.Y
	f:Destroy()
	pruefe("Zombies graben sich aus dem Boden: erst unter der Erde, nach spätestens 2 s stehen sie, ohne Sprung; die Trefferzone steht die ganze Zeit oben", ok and steht > 3, text .. string.format("ohne: %.1f", steht))
end
-- Treffer: Der Körper federt von der Kugel weg, weich und in die richtige Richtung
do
	local text, ok = "", true
	for _, fall in { { "Zombie", 1, V(0, 3, -30), "z", 1 }, { "Zombie", 1, V(-30, 3, 0), "x", 1 }, { "Zombie", 1, V(30, 3, 0), "x", -1 }, { "Boss", "boss", V(0, 3, -30), "z", 1 }, { "Roboter", 0, V(-30, 3, 0), "x", 1 }, { "Roboter", 0, V(0, 3, 30), "z", -1 } } :: { any } do
		local f, h, w
		if fall[2] == 0 then f, h, w = stelle(WAHL, V(0, 2.3, 0)) else f, h, w = zombie(fall[2]) end
		local s = f:GetAttribute("Mass") or 1
		M.lauf(0.6, function() kamera(w, V(-9, 3, -9) * s) end)
		local r = Regung.von(f)
		Regung.schuss(fall[3], { w.Position + V(0, 0.8, 0) })
		h.Health -= 30
		local aus, sprung, vor = 0, 0, 0
		M.lauf(0.3, function()
			kamera(w, V(-9, 3, -9) * s)
			local x = (if fall[4] == "z" then r.zuckX else -r.zuckZ) * fall[5]
			aus = math.max(aus, x)
			sprung = math.max(sprung, math.abs(x - vor))
			vor = x
		end)
		M.lauf(1.2, function() kamera(w, V(-9, 3, -9) * s) end)
		local rest = math.abs(r.zuckX) + math.abs(r.zuckZ) + math.abs(r.zuckY)
		if not (aus > (if fall[2] == "boss" then 0.02 else 0.08) and aus < 0.42 and sprung < 0.25 and rest < 0.02) then ok = false end
		text ..= string.format("%s %s%d %.2f (je Bild %.2f, Rest %.3f) · ", fall[1], fall[4], fall[5], aus, sprung, rest)
		f:Destroy()
	end
	pruefe("Treffer: Zombie und Roboter federn von der Kugel weg (von vorn nach hinten, von links nach rechts), ohne Sprung, der Boss kaum; danach stehen sie wieder", ok, text)
end
-- Schwerer Tritt: Beim Boss bebt es im Takt seiner Schritte, beim Schlurfer nie
do
	local Effekte = holen("client/Effekte")
	local text, werte = "", {}
	local echt = Effekte.landung
	for _, a in { "boss", 3, 1 } :: { any } do
		local f, h, w = zombie(a)
		h:Move(V(0, 0, -1))
		M.lauf(1, function() kamera(w, V(-9, 3, -9) * MASS[a]) end)
		local staub, stark = 0, 0
		Effekte.landung = function(pos: any, st: number)
			staub += 1
			if pos.Y > 0.3 then staub += 100 end -- Staub gehört an den Fuß
			echt(pos, st)
		end
		Effekte.beben = 0
		M.lauf(3, function()
			kamera(w, V(-9, 3, -9) * MASS[a])
			stark = math.max(stark, Effekte.beben)
			Effekte.beben = 0
		end)
		Effekte.landung = echt
		table.insert(werte, { staub, stark })
		text ..= string.format("%s: %d Tritte in 3 s, Beben %.2f · ", tostring(a), staub, stark)
		f:Destroy()
	end
	pruefe("Aufstampfen: Beim Boss spritzt Staub und das Bild bebt bei jedem Tritt, beim Koloss weniger, beim Schlurfer nie", werte[1][1] >= 4 and werte[1][1] <= 9 and werte[1][2] > 0.1 and werte[1][2] <= 0.25 and werte[2][1] >= 5 and werte[2][1] <= 16 and werte[2][2] > 0.01 and werte[2][2] < werte[1][2] and werte[3][1] == 0 and werte[3][2] == 0, text)
end
-- Boss springt: Das Bild fliegt den Bogen, die Trefferzonen bleiben, wo der Server ihn hat; nach dem Versetzen steht er genau dort
do
	local Boss, Netz = holen("client/Boss"), holen("shared/Netz")
	if not Boss.laeuft then
		Boss.start()
		Boss.laeuft = true
	end
	local f, h, w = zombie("boss")
	h:Move(V(0, 0, 0))
	local von = w.Position
	local ziel = V(0, 0, -40)
	local function seh() kamera(w, V(-40, 12, 10)) end
	M.lauf(1, seh)
	f:SetAttribute("Holt", true)
	Netz.holen("Effekt").OnClientEvent:Fire("warnkreis", { pos = ziel, r = 15, sek = 1.4 })
	M.lauf(0.7, seh)
	local hoch, zone, weit, sprung = 0, 0, 0, 0
	local vor: any = nil
	local bauch = 0.3 * 2.4 + von.Y -- so hoch hängt der Bauch im Stand etwa
	local function schau()
		seh()
		local lage = lagen(f)
		local p = lage[f.Bauch].p
		if vor then sprung = math.max(sprung, (p - vor).Magnitude) end
		vor = p
		hoch, weit = math.max(hoch, p.Y - bauch), math.max(weit, von.Z - p.Z)
		zone = math.max(zone, ((w.CFrame:Inverse() * lage[f.Head]).p - V(0, 1.5, 0) * 2.4).Magnitude)
	end
	M.lauf(0.7, schau)
	-- jetzt versetzt ihn der Server (mit etwas Verzögerung)
	M.lauf(0.1, schau)
	f:PivotTo(M.CFrame.new(ziel + V(0, 2.3 * 2.4 + 0.2, 0)))
	Regung.vorBild() -- läuft im Spiel vor jedem Zeichnen
	f:SetAttribute("Holt", nil)
	f:SetAttribute("Schlag", 5)
	M.lauf(0.12, schau)
	local da = (lagen(f)[f.Bauch].p - w.Position).Magnitude / 2.4
	M.lauf(1, seh)
	local frei = Regung.von(f).sprungNach == nil
	-- Kreis unter den eigenen Füßen: Er bleibt stehen
	Netz.holen("Effekt").OnClientEvent:Fire("warnkreis", { pos = w.Position - V(0, 5.5, 0), r = 15, sek = 1.4 })
	local bleibt = Regung.von(f).sprungNach == nil
	pruefe("Boss springt: im Bogen zum Warnkreis, ohne Sprung im Bild, die Trefferzonen bleiben bis zum Versetzen; beim Stampfen bleibt er stehen", hoch > 5 and weit > 34 and sprung < 5 and zone < 1e-6 and da < 1.2 and frei and bleibt,
		string.format("%.1f Studs hoch, %.0f weit, größter Schritt je Bild %.1f, danach %.2f neben der Wurzel", hoch, weit, sprung, da))
	f:Destroy()
	M.lauf(0.5)
end
-- Kampfroboter: Übergänge ohne Sprünge. Die Nachbildung dreht bei Lerp nicht mit (tests/mock.luau), hier schon – sonst wäre jede Geste ein Sprung.
do
	local CF = getmetatable(M.CFrame.new(V(0, 0, 0)))
	local lerp0 = CF.Lerp
	CF.Lerp = function(a: any, b: any, t: number): any
		local d = a:Inverse() * b
		local w = math.acos(math.clamp((d.r.X + d.u.Y + d.b.Z - 1) / 2, -1, 1))
		local achse = V(d.u.Z - d.b.Y, d.b.X - d.r.Z, d.r.Y - d.u.X)
		if w < 1e-5 or achse.Magnitude < 1e-6 then return if t < 0.5 then a else b end
		local n = achse.Unit
		local c, s, k = math.cos(w * t), math.sin(w * t), 1 - math.cos(w * t)
		local function spalte(v: any): any return v * c + n:Cross(v) * s + n * (n:Dot(v) * k) end
		local o = a.p:Lerp(b.p, t)
		local r, u, z = spalte(V(1, 0, 0)), spalte(V(0, 1, 0)), spalte(V(0, 0, 1))
		return a.Rotation * M.CFrame.new(0, 0, 0, r.X, u.X, z.X, r.Y, u.Y, z.Y, r.Z, u.Z, z.Z) + o
	end
	local f, h, w = stelle(WAHL, V(0, 2.3, 0))
	h.WalkSpeed = 16.9
	M.lauf(1, function() kamera(w) end)
	local messe = dreher(f)
	local text, ok = "", true
	local function teil(name: string, sek: number, grenze: number, je: (() -> ())?)
		local groesst, wer = 0, ""
		M.lauf(sek, function()
			if je then je() end
			kamera(w)
			local d, n = messe()
			if d > groesst then groesst, wer = d, n end
		end)
		if groesst > grenze then ok = false end
		text ..= string.format("%s %.2f %s · ", name, groesst, wer)
	end
	teil("steht", 0.5, 0.05)
	h:Move(V(0, 0, -1))
	teil("läuft an", 0.5, 0.9)
	h:Move(V(0, 0, 0))
	teil("hält an", 0.7, 0.8)
	h:Move(V(1, 0, 0))
	teil("nach rechts", 0.5, 1.0)
	h:Move(V(0, 0, 0))
	teil("hält an", 0.7, 0.8)
	local vy, y = 50, 2.3
	local function flug()
		vy -= 196 * 0.03
		y = math.max(2.3, y + vy * 0.03)
		w.Position = V(w.Position.X, y, w.Position.Z)
	end
	teil("springt", 0.4, 0.55, flug)
	teil("landet", 0.7, 0.4, flug)
	Regung.geste(f, "winken")
	teil("winkt", 0.8, 0.3)
	Regung.geste(f, "jubel")
	teil("jubelt mittendrin", 1.6, 0.6)
	Regung.geste(f, "tanz")
	teil("tanzt", 0.9, 0.3)
	h:Move(V(0, 0, -1))
	teil("läuft aus dem Tanz los", 0.5, 0.9)
	h:Move(V(0, 0, 0))
	M.lauf(0.8, function() kamera(w) end)
	CF.Lerp = lerp0
	pruefe("Übergänge des Kampfroboters: Anlaufen, Anhalten, Springen, Landen und Gesten gehen fließend ineinander über (größte Drehung eines Gelenks je Bild)", ok, text)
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

-- Die Teile fliegen vom Schützen weg, oben schneller als unten; beim ersten harten Aufprall schlagen sie Funken – jedes nur einmal, auf „Niedrig“ gar nicht
do
	local function neue(vorher: { [any]: any }): { any }
		local l = {}
		for _, w in Regung.vorrat do
			if not w.frei and w.start ~= vorher[w] then table.insert(l, w.teil) end
		end
		return l
	end
	local function fall(e: any, schuetze: any?, art: any?): (any, number, number, number)
		local vor: { [any]: any } = {}
		for _, w in Regung.vorrat do vor[w] = w.start end
		local g = if schuetze then (stelle({ name = "Schuetze", farbe = C(60, 90, 220) }, schuetze)) else nil
		local f, _, w = stelle({ name = "Opfer", farbe = C(110, 114, 80), zombie = art ~= nil, art = art }, V(0, 2.3, 0))
		M.lauf(0.3, function() kamera(w) end)
		e.pos, e.opfer = w.Position, "Opfer"
		if e.kugel then Regung.schuss(e.kugel, { w.Position }) end
		Regung.zerfall(e)
		local mittel, n, oben, unten2, no, nu, kopf = V(0, 0, 0), 0, 0, 0, 0, 0, 0
		for _, t in neue(vor) do
			local v = t.AssemblyLinearVelocity
			mittel += v
			n += 1
			if t.Position.Y > 2.6 then oben, no = oben + v.X, no + 1 elseif t.Position.Y < 1.6 then unten2, nu = unten2 + v.X, nu + 1 end
			kopf = math.max(kopf, v.Y)
		end
		f:Destroy()
		if g then g:Destroy() end
		M.lauf(3.5)
		return mittel / math.max(1, n), oben / math.max(1, no), unten2 / math.max(1, nu), kopf
	end
	local m1, o1, u1, k1 = fall({ taeter = "Schuetze", zombie = true }, V(-20, 2.3, 0), 1)
	local m2 = fall({ taeter = "Schuetze", kopf = true }, V(20, 2.3, 0), nil)
	local m3 = fall({ kugel = V(-20, 3, 0) }, nil, 1) -- Schütze nicht zu sehen: Die letzte Kugel zählt
	local m4 = fall({}, nil, 1)
	local _, _, _, k5 = fall({ taeter = "Schuetze", zombie = true, kopf = true }, V(-20, 2.3, 0), 1)
	pruefe("Zerfallen: Die Teile fliegen vom Schützen weg, oben schneller als unten; nach einem Kopftreffer fliegt der Kopf höher; ohne Schützen rundum", m1.X > 5 and m2.X < -5 and m3.X > 5 and math.abs(m4.X) < 5 and o1 > u1 + 3 and k5 > k1 + 4,
		string.format("%.1f / %.1f / %.1f / ohne %.1f Studs/s, oben %.1f, unten %.1f, Kopf %.0f → %.0f", m1.X, m2.X, m3.X, m4.X, o1, u1, k1, k5))
	local Effekte = holen("client/Effekte")
	local echt, funken = Effekte.treffer, 0
	Effekte.treffer = function(...) funken += 1 return echt(...) end
	local function aufprall(): number
		local f, _, w = stelle(WAHL, V(0, 2.3, 0))
		M.lauf(0.2, function() kamera(w) end)
		Regung.zerfall({ pos = w.Position, opfer = "A" })
		f:Destroy()
		M.lauf(0.2)
		funken = 0
		-- die Nachbildung hat keine Physik: Fallen und Aufprallen von Hand, zweimal, die Teile nacheinander
		for _ = 1, 2 do
			for _, q in Regung.vorrat do
				if not q.frei then
					q.teil.AssemblyLinearVelocity = V(3, -20, 0)
					M.lauf(0.03)
					q.teil.AssemblyLinearVelocity = V(3, 4, 0)
					M.lauf(0.06)
				end
			end
		end
		local n = funken
		M.lauf(3.5)
		return n
	end
	local hoch = aufprall()
	Leistung.stufe = 1
	local niedrig = aufprall()
	Leistung.stufe = 3
	Effekte.treffer = echt
	pruefe("Zerfallen: Beim ersten harten Aufprall sprühen Funken, jedes Teil nur einmal, auf „Niedrig“ keine", hoch >= 6 and hoch <= 12 and niedrig == 0, hoch .. " / " .. niedrig)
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
	-- Salto: Der ganze Körper hebt ab und steht einmal kopf, die Wurzel (und mit ihr die Trefferzonen) bleibt stehen; danach stehen beide Füße wieder am Boden
	M.lauf(1.5, function() kamera(w) end)
	local w0 = w.CFrame
	kopf0 = lagen(f)[f.Head].p
	local fuss0 = lagen(f)[f.StiefelL].p.Y
	Regung.geste(f, "salto")
	local fussHoch, kopfUnten, zone, letzt, sprung = -9, false, 0, nil :: any, 0
	M.lauf(1.45, function()
		kamera(w)
		local lage = lagen(f)
		local fuss, kopf = lage[f.StiefelL].p, lage[f.Kuppel].p
		fussHoch = math.max(fussHoch, fuss.Y - fuss0)
		if kopf.Y < fuss.Y - 0.8 then kopfUnten = true end
		zone = math.max(zone, (lage[f.Head].p - kopf0).Magnitude)
		if letzt then sprung = math.max(sprung, (kopf - letzt).Magnitude) end
		letzt = kopf
	end)
	M.lauf(1, function() kamera(w) end)
	local fussDanach = lagen(f)[f.StiefelL].p.Y - fuss0
	pruefe("Geste Salto: Der Roboter hebt ab, steht einmal kopf und landet wieder auf den Füßen; Wurzel und Trefferzonen bleiben stehen, kein Ruck", fussHoch > 3 and kopfUnten and math.abs(fussDanach) < 0.08 and zone < 1e-6 and (w.CFrame.Position - w0.Position).Magnitude < 1e-6 and sprung < 1.3,
		string.format("Fuß %.2f hoch, kopfüber %s, danach %.3f, größter Schritt des Kopfs je Bild %.2f", fussHoch, tostring(kopfUnten), fussDanach, sprung))
	-- Mitten im Wirbel loslaufen: Er schaut danach wieder nach vorn
	Regung.geste(f, "wirbel")
	M.lauf(0.9, function() kamera(w) end)
	hum:Move(V(1, 0, 0))
	M.lauf(0.7, function() kamera(w) end)
	hum:Move(V(0, 0, 0))
	M.lauf(1, function() kamera(w) end)
	local r9 = Regung.von(f)
	pruefe("Geste Wirbelwind: Loslaufen beendet das Drehen, nichts bleibt verdreht", r9.geste == nil and r9.ganz == nil and r9.anzug == 0, tostring(r9.geste))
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
	-- eigene Gesten auf dem Treppchen (R-3.1): Der Sieger macht den Salto zweimal, landet immer wieder auf seiner Stufe, die anderen zeigen ihre
	local function eigeneGesten()
		local s = endstand("dm", 6, 3, 1)
		s.podest[1].g, s.podest[2].g, s.podest[3].g = "salto", "verbeugen", "quatsch"
		los(s)
		M.lauf(1.0)
		local l = helden()
		table.sort(l, function(x, y) return x.PrimaryPart.Position.Y > y.PrimaryPart.Position.Y end)
		local war: { { [string]: boolean } } = { {}, {}, {} }
		local kopfueber, unten, saltos, inSalto = false, 0, 0, false
		local stufe = l[1] and l[1].PrimaryPart.Position.Y or 0
		local tief0 = l[1] and math.min(sohle(lagen(l[1]), l[1], "L").Y, sohle(lagen(l[1]), l[1], "R").Y) or 0
		while S.laeuft() and not A.rang do
			M.lauf(0.03)
			for i, f in helden() do
				local r = Regung.von(f)
				local platz = table.find(l, f)
				if r and r.geste and platz then war[platz][r.geste] = true end
				if platz == 1 and r then
					local lage = lagen(f)
					if r.geste == "salto" and not inSalto then saltos += 1 end
					inSalto = r.geste == "salto"
					if lage[f.Head].p.Y < math.max(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y) then kopfueber = true end
					unten = math.max(unten, tief0 - math.min(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y))
				end
			end
		end
		pruefe("Siegerehrung: Jeder zeigt seine eigene Geste (Salto zweimal, kopfüber, wieder auf der Stufe), Unbekanntes wird zum Tanz",
			#l == 3 and saltos == 2 and kopfueber and unten < 0.35 and war[2].verbeugen and war[3].tanz and not war[1].tanz, string.format("%d Saltos, kopfüber %s, höchstens %.2f in der Stufe (Wurzel %.1f)", saltos, tostring(kopfueber), unten, stufe))
		A.stand({ phase = "ende", modus = "dm" }, { phase = "pause", modus = "dm", tafel = {} })
		S.zu()
		M.lauf(0.6)
	end
	-- Punkt im Bild? (−1 bis 1 = sichtbar)
	local function imBild(p: any): (number, number)
		local r = cam.CFrame:PointToObjectSpace(p)
		local h = math.tan(math.rad(cam.FieldOfView) / 2)
		if r.Z >= -0.5 then return 9, 9 end
		return r.X / -r.Z / h / (cam.ViewportSize.X / cam.ViewportSize.Y), r.Y / -r.Z / h
	end
	local hoerer0 = #UIS.InputBegan.h

	eigeneGesten()
	fertig = 0
	-- a) ganze Ehrung in Jeder gegen jeden
	Leistung.stufe = 3
	local konfetti0 = M.teilchen.Konfetti or 0
	local ab = M.jetzt()
	los(endstand("dm", 8, 3, 2))
	M.lauf(0.2)
	pruefe("Siegerehrung: Am Matchende verschwinden Menü und Anzeige sofort, die Kamera bleibt noch auf dem Feld, bis die Blende zu ist", not menue.Enabled and S.laeuft() and not gehoert and A.rang == nil and M.coreGui.Chat == false)
	M.lauf(0.54) -- kurz vor S.AUF (0,8 s); M.lauf rundet auf ganze Bilder auf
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

-- 11) Hüte (HutBau.luau): Bauplan, Sitz am Helm, freie Augen, Bewegung im Match und im Menü, Kosten, Davonfliegen
do
	local HB, SL, Buehne = holen("shared/HutBau"), holen("client/SkinLeben"), holen("client/Buehne")
	local MIT = { name = "H", farbe = C(214, 60, 52), akzent = C(61, 252, 255) }
	local function mitHut(i: number, mass: number?): any
		return Bau.roboter({ name = "H", farbe = MIT.farbe, akzent = MIT.akzent, hut = i, mass = mass })
	end
	-- Punkte auf der Haut und im Inneren eines Teils (Kugel, Ei und Walze als Ei; Quader und Keile an den Ecken)
	local RICHTUNG = {}
	for a = 0, 11 do
		for b = -3, 3 do
			local w, h = a * math.pi / 6, b * math.pi / 7
			table.insert(RICHTUNG, V(math.cos(h) * math.cos(w), math.sin(h), math.cos(h) * math.sin(w)))
		end
	end
	local function punkte(t: any, lage: any, tun: (any) -> ())
		local g = t.Size * 0.5
		for _, r in RICHTUNG do
			for _, k in { 1, 0.6 } do tun(lage * V(r.X * g.X * k, r.Y * g.Y * k, r.Z * g.Z * k)) end
		end
	end
	local plan, eckig, lose, augen = "", "", "", ""
	for i in MD.HUETE do
		local p = HB.plan(i)
		if not p or #p.formen < 1 or #p.formen > HB.HOECHSTENS then plan ..= i .. ":" .. (if p then #p.formen else 0) .. " " continue end
		local stoffe, nStoff, kanten = {}, 0, 0
		for _, e in p.formen do
			if not stoffe[e.m] then stoffe[e.m] = true; nStoff += 1 end
			if e.a == "q" or e.a == "w" then kanten += 1 end
		end
		local f = mitHut(i)
		local hut, kuppel = f.Hut, f.Kuppel
		-- gezählt wird auch am fertigen Hut: Ein Ei ohne Kugel-Netz wäre ein Klotz
		local gebaut = 0
		for _, t in teile(hut) do
			local netz = t:FindFirstChildOfClass("SpecialMesh")
			local kugel = netz ~= nil and netz.MeshType == M.Enum.MeshType.Sphere
			if not kugel and t.Shape ~= M.Enum.PartType.Ball and t.Shape ~= M.Enum.PartType.Cylinder then gebaut += 1 end
		end
		-- der Heiligenschein ist reines Licht, alle anderen mischen Stoffe
		if (nStoff < 2 and i ~= 9) or kanten > 4 or gebaut ~= kanten then eckig ..= i .. ":" .. nStoff .. "/" .. kanten .. "/" .. gebaut .. " " end
		local sitzt = false
		local le = HB.leben(hut)
		for zeit = 0, 3 do
			local lage = lagen(f)
			local kopf = lage[kuppel]:Inverse()
			for _, t in teile(hut) do
				punkte(t, kopf * lage[t], function(q)
					-- Kuppel ist ein Ei mit den Halbachsen 0,602 / 0,672 / 0,644
					if (q.X / 0.61) ^ 2 + (q.Y / 0.68) ^ 2 + (q.Z / 0.65) ^ 2 < 1 then sitzt = true end
					if t.Transparency < 0.5 and q.Z < -0.6 and math.abs(q.X) > 0.1 and math.abs(q.X) < 0.38 and q.Y > -0.08 and q.Y < 0.19 and not string.find(augen, i .. ":" .. t.Name .. " ", 1, true) then augen ..= i .. ":" .. t.Name .. " " end
				end)
			end
			-- dann im Lauf, im Fall und beim Drehen
			for k = 1, 30 do le.bild(zeit * 3 + k / 60, 1 / 60, ({ V(0, 0, -17), V(5, -24, 0), V(-12, 20, 9) })[zeit + 1] or V(0, 0, 0), if zeit == 2 then 9 else -3) end
		end
		local _, unten = HB.masse(i)
		if not sitzt and i ~= 9 and i ~= 25 or unten > 0.6 then lose ..= i .. " " end
		f:Destroy()
	end
	pruefe("Hüte: alle 27 haben einen eigenen Bauplan mit höchstens 14 Teilen", plan == "" and #MD.HUETE == 27, plan)
	pruefe("Hüte: rund (höchstens 4 kantige Teile) und aus mindestens zwei Stoffen", eckig == "", eckig)
	pruefe("Hüte: jeder sitzt auf dem Helm (nur Heiligenschein und Leuchtring schweben)", lose == "", lose)
	pruefe("Hüte: keiner ragt vor die Augen – im Stehen, Laufen, Fallen und Drehen", augen == "", string.sub(augen, 1, 200))

	-- Jeder Hut lebt, auf dem Server steht er still; doppelte Größe = doppelter Weg; im Menü dieselbe Bewegung ohne Gelenke
	local starr, servers, gross, menue, licht = "", "", "", "", 0
	local function stand(hut: any): string
		local s = ""
		for _, t in teile(hut) do
			local g = t:FindFirstChild("HutZug")
			local tr = if g then g.Transform or M.CFrame.new() else M.CFrame.new()
			local p = tr.Position + tr.LookVector * 3 + tr.UpVector * 5
			s ..= string.format("%.2f,%.2f,%.2f,%s;", p.X, p.Y, p.Z, t.Color:ToHex())
		end
		return s
	end
	for i in MD.HUETE do
		local a, b, c = mitHut(i), mitHut(i, 2), mitHut(i)
		for _, g in a.Hut:GetDescendants() do
			if g.ClassName == "Motor6D" and g.Transform and anders(g.Transform, M.CFrame.new()) > 0 then servers ..= i .. " " end
		end
		local la, lb, lc = HB.leben(a.Hut), HB.leben(b.Hut), HB.leben(c.Hut, true)
		local farbe0 = {}
		for _, t in teile(a.Hut) do farbe0[t] = t.Color:ToHex() end
		la.bild(5, 1 / 60, V(0, 0, 0))
		lb.bild(5, 1 / 60, V(0, 0, 0))
		lc.bild(5, 1 / 60, V(0, 0, 0))
		local vor, wechselt, hell = stand(a.Hut), 0, false
		for k = 1, 90 do
			local v, d = V(3, if k > 50 then -20 else 0, -14), if k > 30 then 4 else 0
			la.bild(5 + k / 60, 1 / 60, v, d)
			lb.bild(5 + k / 60, 1 / 60, v, d)
			lc.bild(5 + k / 60, 1 / 60, v, d)
			local j = stand(a.Hut)
			if j ~= vor then wechselt += 1 end
			vor = j
			for t, f0 in farbe0 do if t.Color:ToHex() ~= f0 then hell = true end end
		end
		if hell then licht += 1 end
		if wechselt < 15 then starr ..= i .. ":" .. wechselt .. " " end
		local L1, L2 = lagen(a), lagen(b)
		for n, t in teile(a.Hut) do
			local t2, t3 = b.Hut:FindFirstChild(t.Name), c.Hut:FindFirstChild(t.Name)
			local r1 = L1[a.Kuppel]:Inverse() * L1[t]
			local r2 = L2[b.Kuppel]:Inverse() * L2[t2]
			local r3 = c.Kuppel.CFrame:Inverse() * t3.CFrame
			if (r2.Position - r1.Position * 2).Magnitude > 1e-3 or (r2.LookVector - r1.LookVector).Magnitude > 1e-3 then gross ..= i .. " " break end
			if (r3.Position - r1.Position).Magnitude > 1e-3 or (r3.UpVector - r1.UpVector).Magnitude > 1e-3 or not t3.Anchored or t3:FindFirstChildOfClass("Weld") or t3:FindFirstChildOfClass("Motor6D") then menue ..= i .. " " break end
		end
	end
	pruefe("Hüte: alle 27 bewegen sich oder leuchten im Wechsel, der Server verstellt nichts", starr == "" and servers == "" and licht >= 10, starr .. servers .. licht .. " mit wechselndem Licht")
	pruefe("Hüte: an doppelt so großen Robotern sitzen und schwingen sie doppelt so groß", gross == "", gross)
	pruefe("Hüte im Menü: ohne Gelenke dieselbe Bewegung wie im Match", menue == "", menue)

	-- Schwung: Der Propeller dreht beim Laufen schneller, der Zylinder hüpft beim Landen, das Kaninchen schaut heraus, Bänder wehen
	local function winkel(tempo: number): number
		local f = mitHut(10)
		local l = HB.leben(f.Hut)
		local g, summe, alt = nil, 0, nil
		for _, t in f.Hut:GetDescendants() do if t.ClassName == "Motor6D" then g = t end end
		for k = 1, 240 do
			l.bild(k / 60, 1 / 60, V(0, 0, -tempo))
			local lv = g.Transform.LookVector
			if alt and k > 120 then summe += math.acos(math.clamp(alt.X * lv.X + alt.Z * lv.Z, -1, 1)) end
			alt = lv
		end
		return summe / 2
	end
	local langsam, schnell = winkel(0), winkel(16)
	local z = mitHut(11)
	local zl = HB.leben(z.Hut)
	local ruhig, hoechst, hase0, hase1 = 0, 0, 9, -9
	for k = 1, 480 do
		zl.bild(k / 60, 1 / 60, if k > 300 and k < 330 then V(0, -30, 0) else V(0, 0, 0))
		local lage = lagen(z)
		local r = lage[z.Kuppel]:Inverse() * lage[z.Hut.Teil1]
		if k == 299 then ruhig = r.Position.Y end
		if k > 300 then hoechst = math.max(hoechst, r.Position.Y) end
		local ohr = (lage[z.Hut.Teil1]:Inverse() * lage[z.Hut.Teil5]).Position.Y
		hase0, hase1 = math.min(hase0, ohr), math.max(hase1, ohr)
	end
	local s = mitHut(21)
	local sl = HB.leben(s.Hut)
	local function band(v: any): number
		for k = 1, 90 do sl.bild(k / 60, 1 / 60, v) end
		local lage = lagen(s)
		local tief = 9
		for _, t in teile(s.Hut) do tief = math.min(tief, (lage[s.Kuppel]:Inverse() * lage[t]).Position.Y) end
		return tief
	end
	local haengt, weht = band(V(0, 0, 0)), band(V(0, 0, -17))
	pruefe("Hüte: Propeller dreht im Lauf schneller, Zylinder hüpft im Fall, das Kaninchen kommt heraus, das Stirnband weht", schnell > langsam * 2 and langsam > 1 and hoechst > ruhig + 0.08 and hase1 - hase0 > 0.6 and weht > haengt + 0.5,
		string.format("%.1f → %.1f rad/s, hüpft %.2f, Hase %.2f, Band %.2f → %.2f", langsam, schnell, hoechst - ruhig, hase1 - hase0, haengt, weht))

	-- Im Match: nur nah, begrenzt viele, folgt der Grafikstufe, nie vor der eigenen Ich-Sicht; auch ohne Skin; Regung zählt die Gelenke der Hüte nicht mit
	local stufe0 = Leistung.stufe
	Leistung.stufe = 3
	local l = {}
	for i = 1, 14 do table.insert(l, (stelle({ name = "H" .. i, farbe = MIT.farbe, hut = i }, V(i * 2 - 15, 2.3, -4)))) end
	local fern = stelle({ name = "Fern", farbe = MIT.farbe, hut = 10 }, V(0, 2.3, -90))
	local ohneHut = stelle({ name = "Ohne", farbe = MIT.farbe }, V(0, 2.3, 2))
	cam.CFrame = M.CFrame.lookAt(V(0, 5, 12), V(0, 2, -12))
	local function lebend(): number
		local n = 0
		for _, r in SL.liste do if r.hutAn then n += 1 end end
		return n
	end
	M.lauf(2)
	local hoch, imBild, fernStill = lebend(), SL.huete, true
	for _, r in SL.liste do
		if r.figur == fern and (r.hutAn or r.hut) or r.figur == ohneHut then fernStill = false end
	end
	Leistung.stufe = 2
	M.lauf(1)
	local mittel = lebend()
	Leistung.stufe = 1
	M.lauf(1)
	local niedrig = lebend()
	local dreht = l[8].Hut:FindFirstChild("Teil1")
	pruefe("Hüte im Match: Hoch 10, Mittel 5, Niedrig 2 in Bewegung; weit weg stehen sie still, ohne Hut nichts", hoch == 10 and imBild == 10 and mittel == 5 and niedrig == 2 and fernStill and dreht ~= nil, hoch .. "/" .. mittel .. "/" .. niedrig .. ", im Bild " .. imBild)
	Leistung.stufe = 3
	ich.Character = l[8]
	cam.CFrame = M.CFrame.lookAt(l[8].PrimaryPart.Position + V(0, 1.4, 0), V(0, 2, -60))
	M.lauf(1)
	local innen = true
	for _, r in SL.liste do if r.figur == l[8] and r.hutAn then innen = false end end
	ich.Character = nil
	cam.CFrame = M.CFrame.lookAt(V(0, 5, 12), V(0, 2, -12))
	M.lauf(0.6)
	Bau.hut(l[8], 10)
	M.lauf(1.5)
	local neuDa = false
	for _, r in SL.liste do if r.figur == l[8] and r.hutAn and r.hut.modell == l[8].Hut then neuDa = true end end
	pruefe("Hüte im Match: in der Ich-Sicht steht der eigene still, ein gewechselter Hut lebt sofort weiter", innen and neuDa, tostring(innen) .. " / " .. tostring(neuDa))
	local rec = Regung.von(l[7])
	local gelenke = 0
	if rec then for _ in rec.g do gelenke += 1 end end
	pruefe("Regung: Gelenke der Hüte zählen nicht als Gelenke der Figur", rec ~= nil and rec.g.HutZug == nil and gelenke == l[7]:GetAttribute("Gelenke"), gelenke .. " von " .. tostring(l[7]:GetAttribute("Gelenke")))

	-- „Niedrig“: Die Form bleibt, nur späte kleine Verzierungen fallen weg
	Leistung.setze(3)
	M.lauf(0.5)
	local fehlt, weg = "", 0
	for i, f in l do
		for _, t in teile(f.Hut) do
			if (t.LocalTransparencyModifier or 0) > 0.5 then
				weg += 1
				if (tonumber(string.match(t.Name, "%d+")) or 0) <= 10 then fehlt ..= i .. ":" .. t.Name .. " " end
			end
		end
	end
	Leistung.setze(1)
	M.lauf(0.5)
	pruefe("Hüte auf „Niedrig“: die ersten zehn Teile bleiben sichtbar, ein paar Kleinteile weniger", fehlt == "" and weg > 0, fehlt .. weg .. " ausgeblendet")

	-- Zerfallen: Der Hut fliegt davon, die Rakete steigt auf
	local function flug(i: number, stufe: number, abstand: number?): (number, number, number)
		Leistung.stufe = stufe
		local f, _, w = stelle({ name = "F", farbe = MIT.farbe, hut = i }, V(40, 2.3, 40))
		M.lauf(0.2, function() kamera(w, if abstand then V(0, 3, abstand) else nil) end)
		local pos = w.Position
		f:Destroy()
		Regung.zerfall({ pos = pos, opfer = "F" })
		local da = SL.fluege[#SL.fluege]
		if not da then return 0, 0, 0 end
		local n = #da.teile
		local v0 = da.kern.AssemblyLinearVelocity.Y
		M.lauf(1.5)
		local v1 = da.kern.AssemblyLinearVelocity.Y
		M.lauf(1.6)
		return n, if da.modell.Parent then -1 else v0, v1
	end
	for _, f in l do f:Destroy() end
	ohneHut:Destroy()
	M.lauf(0.5)
	local allein = lebend()
	cam.CFrame = M.CFrame.lookAt(V(0, 5, -30), V(0, 2, -90))
	M.lauf(0.5)
	pruefe("Hüte im Match: ein einzelner Roboter in 100 Studs Entfernung bewegt seinen Hut nicht, in 60 schon", allein == 0 and lebend() == 1, allein .. " / " .. lebend())
	fern:Destroy()
	M.lauf(0.5)
	local n7, v7 = flug(7, 3)
	local n27, _, steigt = flug(27, 2)
	local n1 = flug(7, 1)
	local nw = flug(7, 3, 90)
	for k = 1, 6 do
		Leistung.stufe = 3
		SL.hutFliegt(7, M.CFrame.new(cam.CFrame.Position + V(5, 0, 0)), MIT.akzent, 1, V(0, 30, 0))
	end
	local viele = #SL.fluege
	M.lauf(3)
	pruefe("Zerfallen: Der Hut fliegt als Ganzes davon und verschwindet, die Rakete steigt auf; Hoch höchstens 4, Niedrig und weit weg keiner", n7 == 14 and v7 > 20 and n27 == #HB.plan(27).formen and steigt > 10 and steigt < 25 and n1 == 0 and nw == 0 and viele == 4 and #SL.fluege == 0 and #SL.liste == 0,
		string.format("%d Teile, %.0f; Rakete %.0f; %d/%d; %d", n7, v7, steigt, n1, nw, viele))

	-- Menü: Jeder Hut ist ganz im Bild und füllt es; angetippt fährt die Kamera zum Kopf
	Leistung.stufe = 3
	local raus, winzig = "", ""
	for i in MD.HUETE do
		local eltern = M.inst("Frame", "Kasten")
		local b = Buehne.buehne(eltern, 1)
		b.setze("h", i)
		local kam = b.rahmen.CurrentCamera
		local oben, unten = -9, 9
		for _, c in b.rahmen:GetChildren() do
			if c:IsA("Model") then
				for _, t in teile(c.Hut) do
					punkte(t, kam.CFrame:Inverse() * t.CFrame, function(q)
						local x, y = q.X / -q.Z / math.tan(math.rad(13)), q.Y / -q.Z / math.tan(math.rad(13))
						oben, unten = math.max(oben, y), math.min(unten, y)
						if (math.abs(y) > 1.02 or math.abs(x) > 1.6) and not string.find(raus, i .. " ", 1, true) then raus ..= i .. " " end
					end)
				end
			end
		end
		if oben - unten < 0.35 and i ~= 9 and i ~= 25 or oben < 0.45 then winzig ..= string.format("%d:%.2f/%.2f ", i, unten, oben) end
		eltern:Destroy()
	end
	pruefe("Menü: jeder Hut ist ganz im Bild und groß zu sehen", raus == "" and winzig == "", raus .. winzig)
	local eltern = M.inst("Frame", "Kasten")
	eltern.Parent = workspace
	local b = Buehne.buehne(eltern, 1, 0.45) -- mit festem Tempo, damit er beim Antippen schräg steht
	b.setze("r", 0, { skin = 0, hut = 10, waffe = 1 })
	M.lauf(3)
	local kam = b.rahmen.CurrentCamera
	local function weit(): number return (kam.CFrame.Position - V(0, 4.2, 0)).Magnitude end
	local w0, d0 = weit(), b.winkel()
	b.setze("r", 0, { skin = 0, hut = 10, waffe = 1, nah = true })
	local w1 = weit()
	M.lauf(0.2)
	local w2 = weit()
	M.lauf(0.5)
	local w3 = weit()
	local vornDran = math.abs((b.winkel() + math.pi) % (2 * math.pi) - math.pi)
	local fluegel = b.rahmen:FindFirstChildOfClass("Model").Hut.Teil5
	local c1 = fluegel.CFrame
	M.lauf(0.1)
	local lebt = anders(c1, fluegel.CFrame) > 0.05
	b.setze("r", 0, { skin = 0, hut = 10, waffe = 1 })
	M.lauf(0.7)
	local w4 = weit()
	eltern:Destroy()
	M.lauf(0.2)
	pruefe("Menü: Hut angetippt – die Kamera gleitet zum Kopf und dreht ihn nach vorn, der Propeller dreht sich, danach geht es zurück", math.abs(w0 - w1) < 0.3 and w2 < w0 - 1 and w2 > w3 + 0.5 and w3 < w0 * 0.65 and vornDran < 0.4 and d0 > 0.8 and lebt and w4 > w3 + 4,
		string.format("%.1f → %.1f → %.1f → %.1f → %.1f, Winkel %.2f → %.2f", w0, w1, w2, w3, w4, d0, vornDran))
	-- Ohne festes Tempo (Menü „Skins“) schwenkt er: immer von vorn zu sehen, auch nachdem jemand ihn umgedreht hat
	eltern = M.inst("Frame", "Kasten")
	eltern.Parent = workspace
	b = Buehne.buehne(eltern, 1)
	b.setze("r", 0, { skin = 0, hut = 0, waffe = 1 })
	kam = b.rahmen.CurrentCamera
	local function schraeg(): number -- 0 = genau von vorn, π = von hinten
		local p = kam.CFrame.Position
		return math.atan2(p.X, -p.Z)
	end
	M.lauf(1.5)
	local links, rechts = 9, -9
	for _ = 1, 400 do
		M.lauf(0.03)
		links, rechts = math.min(links, schraeg()), math.max(rechts, schraeg())
	end
	local UIS = game:GetService("UserInputService")
	local maus = { UserInputType = M.Enum.UserInputType.MouseButton1, Position = V(0, 0, 0) }
	b.rahmen.InputBegan:Fire(maus)
	UIS.InputChanged:Fire({ UserInputType = M.Enum.UserInputType.MouseMovement, Position = V(260, 0, 0) })
	UIS.InputEnded:Fire(maus)
	M.lauf(1.5)
	local gedreht = math.abs(schraeg())
	M.lauf(5)
	local zurueck = math.abs(schraeg())
	eltern:Destroy()
	M.lauf(0.2)
	pruefe("Menü: Der Roboter schwenkt vor einem hin und her und zeigt nie den Rücken; selbst gedreht bleibt er kurz so stehen und kommt dann zurück", links < -0.7 and links > -1.1 and rechts > 0.7 and rechts < 1.1 and gedreht > 1.8 and zurueck < 1.1,
		string.format("%.2f bis %.2f, gedreht %.2f, danach %.2f", links, rechts, gedreht, zurueck))
	Leistung.stufe = stufe0
end

if #M.fehler > 0 then
	schlecht += 1
	print("  ✗ Laufzeitfehler: " .. tostring(M.fehler[1]))
end
print(if schlecht == 0 then "Alle " .. gut .. " Roboter-Prüfungen bestanden" else "FEHLER bei den Robotern (" .. schlecht .. ")")
if schlecht > 0 then error("Roboter-Prüfung fehlgeschlagen") end
