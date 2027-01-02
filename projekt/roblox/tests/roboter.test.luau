-- Roboter-Prüfungen (siehe roboter.sh): Bauplan der Figuren (Bau.luau), ihre Bewegung beim Spieler (Regung.luau), Skins und Hüte.
-- Die Nachbildung hat keine Physik: Die Lage der Teile rechnet `lagen` aus den Gelenken nach (Part1 = Part0 · C0 · Transform · C1⁻¹, wie Roblox).
local Bau, D, MD = holen("shared/Bau"), holen("shared/Daten"), holen("shared/ModellDaten")
holen("shared/Neuheiten").einraeumen(4e9) -- auch die Hüte, die erst später kommen (Neuheiten.luau), werden hier geprüft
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
			local q = c * (ruhe[j] or j.C0 or M.CFrame.new()) -- die Züge der alten Skins (SkinZug) haben keinen Versatz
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
		local kombo: any = nil -- „k_…“ gehört keiner Fähigkeit: Es erscheint, wenn beide Hälften der Kombo da sind
		for _, c in holen("shared/KlPerks").KOMBOS or {} do if "k_" .. c.id == e.id then kombo = c end end
		local n = AU.anbauen(f, if kombo then kombo.a .. "1," .. kombo.b .. "1" else e.id .. "1")
		local ordner = f:FindFirstChild("Aufsatz")
		local l = {}
		for _, t in if ordner then ordner:GetChildren() else {} do
			if not kombo or t.Name == "Aufsatz_" .. e.id then table.insert(l, t) end
		end
		meiste = math.max(meiste, #l)
		local ok = (n == 1 or kombo ~= nil) and #l >= 1 and (PD.VON[e.id] or kombo) ~= nil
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
	local bahn, mitte = {}, 0 -- Füße vor und hinter der Mitte ihrer Bahn
	local rumpfRuhe = f.Bauch
	M.lauf(3, function()
		kamera(w)
		if M.jetzt() < 0.6 then return end
		local lage = lagen(f)
		local basis = w.CFrame:Inverse()
		local l, r = sohle(lage, f, "L"), sohle(lage, f, "R")
		tiefst, hoechst = math.min(tiefst, l.Y, r.Y), math.max(hoechst, l.Y, r.Y)
		bilder += 1
		table.insert(bahn, { l.Z - w.Position.Z, r.Z - w.Position.Z })
		mitte += (l.Z + r.Z) / 2 - w.Position.Z
		for n, y in { Rumpf = V(0, 0, 0), Head = V(0, 1.5, 0), Visier = V(0, 1.45, -0.62), Sockel = V(0, -1.7, 0), Schweber = V(0, -2, 0) } do
			zoneWeg = math.max(zoneWeg, ((basis * lage[f[n]]).p - y).Magnitude)
		end
		armWeg = math.max(armWeg, ((basis * lage[f.HandL]).p - V(-1.45, -0.1, -0.6)).Magnitude)
		rumpfWeg = math.max(rumpfWeg, (basis * lage[rumpfRuhe]).p.Magnitude)
		waffeWeg = math.max(waffeWeg, ((basis * lage[f.Waffe.PrimaryPart]).p - V(1.04, -0.35, -0.75)).Magnitude)
	end)
	for _, z in bahn do if (z[1] - mitte / bilder) * (z[2] - mitte / bilder) < 0.02 then gegen += 1 end end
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
	-- Läuft er mitten im Blinzeln aus dem Nahbereich, gehen die Augen trotzdem wieder auf
	local grenze0, wechsel, laengste = Leistung.stufe, 0, 0
	Leistung.stufe = 1 -- auf „Niedrig“ endet der Nahbereich schon bei 30 Studs
	for _ = 1, 3 do
		local geschlossen = false
		for _ = 1, 700 do
			M.lauf(0.03, function() kamera(w) end)
			if f.AugeL.Transparency == 1 then geschlossen = true break end
		end
		if not geschlossen then break end
		wechsel += 1
		local zuSek = 0
		M.lauf(3, function()
			kamera(w, V(0, 3, -60))
			if f.AugeL.Transparency == 1 or f.AugeR.Transparency == 1 then zuSek += 0.03 end
		end)
		laengste = math.max(laengste, zuSek)
	end
	Leistung.stufe = grenze0
	pruefe("Blinzeln: Wer dabei in die Ferne läuft, behält keine dunklen Augen", wechsel == 3 and laengste < 0.5, string.format("%d-mal probiert, längstens %.2f s zu", wechsel, laengste))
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
	-- je Bild von 0,03 s; lange Schritte mit hohem Knie drehen die Beine schneller, die Landung ist ein gewollter Stoß in die Knie
	teil("läuft an", 0.5, 1.1)
	h:Move(V(0, 0, 0))
	teil("hält an", 0.7, 1)
	h:Move(V(1, 0, 0))
	teil("nach rechts", 0.5, 1.1)
	h:Move(V(0, 0, 0))
	teil("hält an", 0.7, 1.05) -- aus dem Seitwärtslauf mit den längeren Schritten (seit R-4.14)
	local vy, y = 50, 2.3
	local function flug()
		vy -= 196 * 0.03
		y = math.max(2.3, y + vy * 0.03)
		w.Position = V(w.Position.X, y, w.Position.Z)
	end
	teil("springt", 0.4, 0.65, flug)
	teil("landet", 0.7, 1.2, flug)
	Regung.geste(f, "winken")
	teil("winkt", 0.8, 0.3)
	Regung.geste(f, "jubel")
	teil("jubelt mittendrin", 1.6, 0.6)
	Regung.geste(f, "tanz")
	teil("tanzt", 0.9, 1) -- die Faust stößt im Takt nach oben; die Gesten selbst vermisst tests/gesten.sh genau
	h:Move(V(0, 0, -1))
	teil("läuft aus dem Tanz los", 0.5, 1.1)
	h:Move(V(0, 0, 0))
	M.lauf(0.8, function() kamera(w) end)
	CF.Lerp = lerp0
	pruefe("Übergänge des Kampfroboters: Anlaufen, Anhalten, Springen, Landen und Gesten gehen fließend ineinander über (größte Drehung eines Gelenks je Bild)", ok, text)
	f:Destroy()
end
-- Paket „laufen“: Lauf und Sprung des Kampfroboters. Eigener Takt statt M.lauf, damit dieselbe Bewegung bei 30, 60 und 120 Bildern je Sekunde geprüft wird
do
	local Ton, Waffe = holen("client/Ton"), holen("client/Waffe")
	local tritte: { any } = {}
	local fuss0 = Ton.fuss
	if fuss0 then Ton.fuss = function(figur: any, tempo: number, ort: any) table.insert(tritte, { figur, tempo, ort }) end end
	local function laeufer(waffe: any): any
		local f, _, w = stelle({ name = "A", farbe = C(214, 60, 52), akzent = C(61, 252, 255), waffe = waffe }, V(0, 2.3, 0))
		local x = { f = f, w = w, v = V(0, 0, 0), soll = V(0, 0, 0), y = 0, vy = 0, gier = 0, r = nil :: any }
		kamera(w)
		Regung.bild(1 / 60)
		x.r = Regung.von(f)
		return x
	end
	-- ein Bild: Das Tempo zieht mit 200 Studs/s² nach, Sprung und Fall wie im Spiel (Schwerkraft 93,75)
	local function bild(x: any, dt: number)
		local d = x.soll - x.v
		if d.Magnitude > 200 * dt then d = d.Unit * (200 * dt) end
		x.v = x.v + d
		if x.vy ~= 0 or x.y > 0 then
			x.y += x.vy * dt - 93.75 * dt * dt / 2
			x.vy -= 93.75 * dt
			if x.y <= 0 then x.y, x.vy = 0, 0 end
		end
		local p = x.w.Position
		x.w.CFrame = M.CFrame.new(V(p.X + x.v.X * dt, 2.3 + x.y + (x.hoch or 0), p.Z + x.v.Z * dt)) * M.CFrame.Angles(0, x.gier, 0)
		x.w.AssemblyLinearVelocity = V(x.v.X, x.vy, x.v.Z)
		kamera(x.w)
		if x.uhr then M.lauf(0.02) else Regung.bild(dt) end -- mit Uhr: genau ein Bild von 0,03 s
	end
	-- Sohle: tiefster Punkt (Ferse, Mitte, Spitze) und alle drei Punkte
	local function sohlen(lage: any, f: any, s: string): (number, number, { any })
		local st, l, tief, wer = lage[f["Stiefel" .. s]], {}, 9, 0
		for i, z in { 0.42, -0.13, -0.38 } do
			l[i] = st * V(0, -0.245, z)
			if l[i].Y < tief then tief, wer = l[i].Y, i end
		end
		return tief, wer, l
	end
	-- läuft `sek` Sekunden und misst: Rutschen je Schritt, tiefste Sohle, Schrittlänge, Flug, Hub der Hüfte, Knie, Wege der Hände
	local function messen(x: any, sek: number, hz: number, vorher: number?): any
		for _ = 1, math.floor((vorher or 0) * hz) do bild(x, 1 / hz) end
		local e = { rutsch = 0, tief = 9, sohle = -9, schritte = 0, flug = 0, knie = 9, hoch = -9, unten = 9, handL = 0, handR = 0, rumpf = 0, bilder = 0, weg = 0, ruck = 0, dreh = 0 }
		local alt: any, summe: any, hand: any, kopf: any, bauch: any = {}, { L = 0, R = 0 }, {}, nil, nil
		local von = x.w.Position
		for _ = 1, math.floor(sek * hz) do
			bild(x, 1 / hz)
			local lage = lagen(x.f)
			local basis = x.w.CFrame:Inverse()
			local frei = true
			for _, s in { "L", "R" } do
				local tief, wer, l = sohlen(lage, x.f, s)
				e.tief, e.sohle = math.min(e.tief, tief), math.max(e.sohle, tief)
				local steht = tief < 0.025
				if steht then
					frei = false
					if alt[s] then
						summe[s] += V(l[wer].X - alt[s][wer].X, 0, l[wer].Z - alt[s][wer].Z).Magnitude
						e.rutsch = math.max(e.rutsch, summe[s])
					else
						summe[s] = 0
						e.schritte += 1
					end
				end
				alt[s] = if steht then l else nil
				local kt = x.f:FindFirstChild("G_Knie" .. s, true).Transform
				e.knie = math.min(e.knie, -math.atan2(kt.u.Z, kt.u.Y))
				local hz2 = (basis * lage[x.f["Hand" .. s]]).p.Z
				hand[s] = hand[s] or { hz2, hz2 }
				hand[s][1], hand[s][2] = math.min(hand[s][1], hz2), math.max(hand[s][2], hz2)
			end
			if frei then e.flug += 1 end
			local b = (basis * lage[x.f.Becken]).p.Y
			e.hoch, e.unten = math.max(e.hoch, b), math.min(e.unten, b)
			local r = basis * lage[x.f.Bauch]
			e.rumpf += math.deg(math.asin(math.clamp(-r.u.Z, -1, 1)))
			local k = (basis * lage[x.f.Kuppel]).p
			if kopf then
				e.ruck = math.max(e.ruck, (k - kopf).Magnitude)
				e.dreh = math.max(e.dreh, math.deg(math.acos(math.clamp((r.r:Dot(bauch.r) + r.u:Dot(bauch.u) + r.b:Dot(bauch.b) - 1) / 2, -1, 1))))
			end
			kopf, bauch = k, r
			e.bilder += 1
		end
		e.weg = (x.w.Position - von).Magnitude
		e.lang, e.flug, e.rumpf, e.hub = e.weg / math.max(1, e.schritte), e.flug / e.bilder, e.rumpf / e.bilder, e.hoch - e.unten
		e.handL, e.handR = hand.L[2] - hand.L[1], hand.R[2] - hand.R[1]
		return e
	end

	local x = laeufer(6)
	local text, ok, knieOk = "", true, 9
	for _, hz in { 30, 60, 120 } do
		local groesst, wo, tief = 0, "", 9
		for _, fall in { { "5", V(0, 0, -5) }, { "9,3", V(0, 0, -9.3) }, { "16,9", V(0, 0, -16.9) }, { "22", V(0, 0, -22) }, { "rechts", V(16.9, 0, 0) }, { "links", V(-16.9, 0, 0) }, { "zurück", V(0, 0, 16.9) }, { "schräg", V(12, 0, -12) } } do
			x.soll = fall[2]
			local e = messen(x, 0.9, hz, 0.8)
			if e.rutsch > groesst then groesst, wo = e.rutsch, fall[1] end
			tief, knieOk = math.min(tief, e.tief), math.min(knieOk, e.knie)
			if e.schritte < 3 then ok = false end
		end
		if groesst > 0.08 or tief < -0.02 then ok = false end
		text ..= string.format("%d Bilder/s: %.3f (%s), Sohle %.2f · ", hz, groesst, wo, tief)
	end
	pruefe("Laufen: Der stehende Fuß rutscht je Schritt höchstens 0,08 Studs, keine Sohle im Boden, kein Knie nach hinten – vorwärts, seitwärts, rückwärts, bei 30, 60 und 120 Bildern", ok and knieOk > -0.001, text .. string.format("Knie mindestens %.2f", knieOk))

	x.f:Destroy()
	x = laeufer(nil)
	x.soll = V(0, 0, -5)
	local geht = messen(x, 1.5, 60, 0.8)
	x.soll = V(0, 0, -16.9)
	local laeuft = messen(x, 1.5, 60, 0.8)
	x.soll = V(0, 0, -22)
	local rennt = messen(x, 1.5, 60, 0.8)
	pruefe("Laufen: Gehen ohne Flug, Laufen und Sprint mit Flugphase, der Sprint mit längerem Schritt und tieferer Neigung; die Hüfte arbeitet", geht.flug < 0.02 and laeuft.flug > 0.3 and rennt.flug > 0.4 and rennt.lang > laeuft.lang + 0.6 and rennt.lang > 4.4 and rennt.rumpf > laeuft.rumpf + 2 and rennt.rumpf > 13 and rennt.hub > 0.25,
		string.format("Flug %.0f / %.0f / %.0f %%, Schritt %.2f / %.2f / %.2f, Neigung %.1f / %.1f / %.1f°, Hub der Hüfte %.2f", geht.flug * 100, laeuft.flug * 100, rennt.flug * 100, geht.lang, laeuft.lang, rennt.lang, geht.rumpf, laeuft.rumpf, rennt.rumpf, rennt.hub))
	pruefe("Laufen: Ohne Waffe schwingen beide Arme kräftig, nichts springt von Bild zu Bild (Kopf 0,12 Studs, Rumpf 6°)", rennt.handL > 1 and rennt.handR > 1 and rennt.ruck < 0.12 and rennt.dreh < 6,
		string.format("Hände %.2f / %.2f Studs vor und zurück, Kopf %.3f Studs, Rumpf %.1f° je Bild", rennt.handL, rennt.handR, rennt.ruck, rennt.dreh))
	-- Seit R-4.14: weite Sätze statt Trippeln, und die Arme sind keine Stöcke – beide Ellbogen öffnen und schließen sich im Lauf
	do
		local winkel: { [string]: { number } } = {}
		for _ = 1, 90 do
			bild(x, 1 / 60)
			for _, s in { "L", "R" } do
				local g = x.f:FindFirstChild("G_Ellbogen" .. s, true)
				local w = if g then math.atan2(g.Transform.u.Z, g.Transform.u.Y) else 0
				winkel[s] = winkel[s] or { w, w }
				winkel[s][1], winkel[s][2] = math.min(winkel[s][1], w), math.max(winkel[s][2], w)
			end
		end
		local l, r = math.deg(winkel.L[2] - winkel.L[1]), math.deg(winkel.R[2] - winkel.R[1])
		local sprint = messen(x, 5, 60).schritte / 5
		x.soll = V(0, 0, -16.9)
		local trab = messen(x, 5, 60, 0.8).schritte / 5
		x.soll = V(0, 0, -22)
		pruefe("Laufen: höchstens 3,9 Tritte je Sekunde, auch im Sprint; beide Ellbogen arbeiten mit (mindestens 20°)", trab <= 3.9 and sprint <= 3.9 and l > 20 and r > 20,
			string.format("%.1f und %.1f Tritte je Sekunde, Ellbogen links %.0f°, rechts %.0f°", trab, sprint, l, r))
	end

	-- Schritt und Bild gehören zusammen: Jeder Tritt wird gemeldet, wenn der Fuß unten ist
	table.clear(tritte)
	local hoch, zahl = 0, 0
	local von = x.w.Position
	for _ = 1, 120 do
		local vor = #tritte
		bild(x, 1 / 60)
		if #tritte > vor then
			zahl += 1
			local lage = lagen(x.f)
			hoch = math.max(hoch, math.min((sohlen(lage, x.f, "L")), (sohlen(lage, x.f, "R"))))
		end
	end
	local jeTritt = (x.w.Position - von).Magnitude / math.max(1, zahl)
	local anteil, spanne = Regung.gangart(22)
	local soll = spanne / anteil / 2 -- so lang ist ein Schritt im Sprint wirklich (gezählt käme er nur auf ganze Tritte genau heraus)
	pruefe("Laufen: Jeder Tritt klingt in dem Bild, in dem der Fuß aufsetzt", zahl >= 7 and hoch < 0.03 and math.abs(jeTritt - soll) < 0.7, string.format("%d Tritte in 2 s, Sohle dabei höchstens %.3f Studs hoch, alle %.1f Studs", zahl, hoch, jeTritt))

	-- Bremsen: lehnt sich gegen das Tempo zurück und steht danach still
	x.soll = V(0, 0, 0)
	local brems = -90
	for _ = 1, 24 do
		bild(x, 1 / 60)
		local r = x.w.CFrame:Inverse() * lagen(x.f)[x.f.Bauch]
		brems = math.max(brems, math.deg(math.asin(math.clamp(r.u.Z, -1, 1))))
	end
	for _ = 1, 40 do bild(x, 1 / 60) end
	local still = messen(x, 1, 60)
	pruefe("Bremsen: Der Rumpf stemmt sich aus dem Sprint weit zurück, danach stehen beide Füße", brems > 10 and still.rutsch < 0.02 and still.sohle < 0.05, string.format("%.1f° zurück, danach %.3f Studs gerutscht, höchste Sohle %.3f", brems, still.rutsch, still.sohle)) -- im Stand hebt das Atmen die Sohle um bis zu 0,03

	-- Sprung: sofort in der Luft, gestreckt hoch, am höchsten Punkt angezogen; Landung nach Fallhöhe
	local function springen(hoehe: number): any
		local b = 1 / 0.03
		x.uhr = true
		local e = { spaet = 0, lang = 0, kurz = 9, tief = 9, sinkt = 9, luft = 0, rechts = 0, laenge = {} :: { number }, kopf = 0 }
		x.y, x.vy = 1e-6, math.sqrt(2 * 93.75 * hoehe)
		local fort, gelandet = 0, 0
		while fort < 400 do
			fort += 1
			bild(x, 1 / b)
			local oben = x.y > 0
			if oben and not x.r.inLuft and e.luft == 0 then e.spaet += 1 end
			local lage = lagen(x.f)
			local basis = x.w.CFrame:Inverse()
			local hl, hr = sohlen(lage, x.f, "L"), sohlen(lage, x.f, "R")
			e.tief = math.min(e.tief, hl, hr)
			if oben and x.r.inLuft then
				e.luft += 1
				local l = 2.3 + x.y - math.min(hl, hr)
				if x.vy > 8 then e.lang = math.max(e.lang, l) end
				if math.abs(x.vy) < 6 then
					e.kurz = math.min(e.kurz, l)
					e.rechts = (basis * lage[x.f.StiefelL]).p.Z - (basis * lage[x.f.StiefelR]).p.Z
				end
			end
			if not oben then
				gelandet += 1
				e.sinkt = math.min(e.sinkt, (basis * lage[x.f.Becken]).p.Y)
				if gelandet == 1 then e.vorn = math.min(hl, hr) end
				if gelandet > 20 then break end
			end
		end
		x.uhr = false
		return e
	end
	for _ = 1, 30 do bild(x, 1 / 60) end
	local ruhe = (x.w.CFrame:Inverse() * lagen(x.f)[x.f.Becken]).p.Y
	local normal = springen(3.85)
	local tiefFall = springen(30)
	pruefe("Sprung im Stand: in der Luft ab dem ersten Bild, erst gestreckt, am höchsten Punkt angezogen", normal.spaet <= 1 and normal.lang > 2.35 and normal.kurz < 2, string.format("%d Bilder zu spät, Beinlänge %.2f → %.2f", normal.spaet, normal.lang, normal.kurz))
	pruefe("Landung: nach einem hohen Fall tief in die Knie, nach einem Hüpfer nur ein Federn, keine Sohle im Boden", ruhe - normal.sinkt > 0.1 and ruhe - tiefFall.sinkt > (ruhe - normal.sinkt) + 0.15 and normal.tief > -0.03 and tiefFall.tief > -0.03,
		string.format("sinkt %.2f nach 3,9 Studs, %.2f nach 30 Studs, Sohle %.2f / %.2f", ruhe - normal.sinkt, ruhe - tiefFall.sinkt, normal.tief, tiefFall.tief))
	x.soll = V(0, 0, -22)
	for _ = 1, 60 do bild(x, 1 / 60) end
	local a, b = springen(3.85), springen(3.85)
	x.gier, x.soll = 0, V(16.9, 0, 0)
	for _ = 1, 60 do bild(x, 1 / 60) end
	local s1, s2 = springen(3.85), springen(3.85)
	pruefe("Sprung im Lauf: großer Schritt in der Luft, das Führungsbein wechselt von Sprung zu Sprung; nach der Landung geht es ohne Halt weiter", math.abs(a.rechts) > 0.8 and math.abs(b.rechts) > 0.8 and a.rechts * b.rechts < 0 and a.vorn < 0.06 and x.r.geht and s1.spaet <= 1,
		string.format("Fuß gegen Fuß %.2f, dann %.2f Studs; beim Aufsetzen %.2f Studs über dem Boden", a.rechts, b.rechts, a.vorn))
	pruefe("Sprung seitwärts: beide Male führt das Bein, in dessen Richtung es geht", s1.spaet <= 1 and s2.spaet <= 1 and x.r.fuehrt == 1, tostring(x.r.fuehrt))
	x.f:Destroy()

	-- Geduckt (Hüfthöhe 0,5 tiefer) und beim Übergang dorthin: Füße auf dem Boden, nicht darin, und sie rutschen nicht
	-- (ab hier mit laufender Uhr, der Boden wird nach der Uhr getastet: Bilder zu 0,03 s)
	local TAKT = 1 / 0.03
	x = laeufer(6)
	x.uhr = true
	local dRutsch, dTief, dWo = 0, 9, ""
	x.soll = V(0, 0, -9.3)
	for _ = 1, 30 do bild(x, 0.03) end
	for i = 1, 20 do
		x.hoch = -0.5 * (1 - math.exp(-i * 0.36))
		dTief = math.min(dTief, messen(x, 0.0301, TAKT).tief)
	end
	for _, fall in { { "vor", V(0, 0, -9.3) }, { "rechts", V(9.3, 0, 0) }, { "zurück", V(0, 0, 9.3) } } do
		x.soll = fall[2]
		local e = messen(x, 1, TAKT, 0.6)
		dTief = math.min(dTief, e.tief)
		if e.rutsch > dRutsch then dRutsch, dWo = e.rutsch, fall[1] end
	end
	pruefe("Geduckt gehen: Der stehende Fuß rutscht höchstens 0,08 Studs, keine Sohle im Boden, auch nicht beim Hinunterducken", dRutsch <= 0.08 and dTief > -0.05, string.format("%.3f Studs (%s), Sohle %.2f", dRutsch, dWo, dTief))
	x.hoch = 0

	-- Stufen und Kisten von 0,5 bis 1 Stud: Die Figur steigt hinauf, das ist kein Sprung und keine Landung (kein Staub, kein Stoß der Kamera)
	local wechsel, stufen = 0, {}
	local mitte = x.w.Position
	x.soll = V(0, 0, -16.9)
	for _ = 1, 40 do bild(x, 0.03) end
	local vorn, oben = x.w.Position.Z - 4, 0
	for i = 1, 9 do
		oben += if i % 3 == 0 then 1 elseif i % 3 == 1 then 0.5 else 0.8
		local p = M.inst("Part", "Stufe")
		p.Size, p.CFrame, p.CanCollide = V(20, 10, 1.6), M.CFrame.new(V(mitte.X, oben - 5, vorn - i * 1.6 + 0.8)), true
		p.Parent = M.karte()
		stufen[i] = { p, vorn - (i - 1) * 1.6, oben }
	end
	local war = x.r.inLuft
	while x.w.Position.Z > vorn - 13 do
		local soll = 0
		for _, s in stufen do if x.w.Position.Z - 0.8 < s[2] then soll = s[3] end end
		x.hoch += (soll - x.hoch) * (1 - math.exp(-22 * 0.03))
		bild(x, 0.03)
		if x.r.inLuft ~= war then wechsel += 1 war = x.r.inLuft end
	end
	pruefe("Stufen hinauf im Lauf: kein falscher Sprung, keine falsche Landung", wechsel == 0 and x.hoch > 6, string.format("%d Wechsel auf neun Stufen, %.1f Studs hinauf", wechsel, x.hoch))
	for _, s in stufen do s[1]:Destroy() end
	x.f:Destroy()

	-- Hoher Sprung (Doppelsprung): Am Scheitel ist kein Boden mehr zu tasten und das Tempo kurz null – trotzdem nur eine Landung, unten
	x = laeufer(nil)
	x.uhr = true
	x.y, x.vy = 1e-6, math.sqrt(2 * 93.75 * 9)
	local lande, hoechst = 0, 0
	war = false
	for _ = 1, 80 do
		bild(x, 0.03)
		if war and not x.r.inLuft then lande += 1 hoechst = math.max(hoechst, x.y) end
		war = x.r.inLuft
	end
	pruefe("Hoher Sprung: keine Landung mitten in der Luft", lande == 1 and hoechst < 0.6, string.format("%d Landung(en), die höchste %.1f Studs über dem Boden", lande, hoechst))
	x.f:Destroy()

	-- Landung in der Lobby: Das Bild sackt mit und kommt genau zurück
	local weit, ende = 0, nil :: any
	if Waffe.landeStoss then
		Waffe.landeStoss(1)
		for _ = 1, 90 do
			ende = Waffe.kameraZusatz(1 / 60)
			weit = math.max(weit, -ende.p.Y)
		end
	end
	pruefe("Landung in der Lobby: Das Bild sackt kurz mit in die Knie und steht danach wieder genau", weit > 0.1 and weit < 0.6 and ende.p.Magnitude < 1e-6, string.format("%.2f Studs", weit))
	if fuss0 then Ton.fuss = fuss0 end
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
			local v = g.wurzel.Position - Lob.MITTE + V(0, 0, 4)
			local r = math.sqrt(v.X * v.X + v.Z * v.Z)
			-- um den Platz bei 0/−4: Startfeld bis 25, Koloss ab 34,5, Denkmäler ab 39 – ein Roboter ist rund 1,5 Studs breit nach jeder Seite
			if not ((r > 27.4 and r < 28.6) or (r > 32.4 and r < 33.6)) then frei = false end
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
	-- Jedes Teil bekommt etwas Zufall mit: Das Mittel aus vier Malen zählt, ein einzelner Wurf sagt wenig
	local function oft(e: any, schuetze: any?, art: any?): (any, number, number, number)
		local m, o, u, k = V(0, 0, 0), 0, 0, 0
		for _ = 1, 4 do
			local a, b, c, d = fall(table.clone(e), schuetze, art)
			m, o, u, k = m + a / 4, o + b / 4, u + c / 4, k + d / 4
		end
		return m, o, u, k
	end
	local m1, o1, u1, k1 = oft({ taeter = "Schuetze", zombie = true }, V(-20, 2.3, 0), 1)
	local m2 = oft({ taeter = "Schuetze", kopf = true }, V(20, 2.3, 0), nil)
	local m3 = oft({ kugel = V(-20, 3, 0) }, nil, 1) -- Schütze nicht zu sehen: Die letzte Kugel zählt
	local m4 = oft({}, nil, 1)
	local _, _, _, k5 = oft({ taeter = "Schuetze", zombie = true, kopf = true }, V(-20, 2.3, 0), 1)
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

-- Alle Skins und Hüte zum Durchgehen: die erspielten und die aus dem Laden (Kaufteile.luau), sobald sie eine Bauanleitung haben
local SKINNR: { number } = {}
for i = 1, #D.SKINS - 1 do table.insert(SKINNR, i) end
for _, x in holen("shared/Kaufteile").TEILE do if x.art == "skin" and holen("shared/SkinBild").BAU[x.n] then table.insert(SKINNR, x.nr) end end
table.sort(SKINNR)
-- 8) Skins: jeder hat ein eigenes Aussehen (SkinBild.luau), alles nur Zierde, Kosten je Grafikstufe begrenzt
do
	local SB, SL = holen("shared/SkinBild"), holen("client/SkinLeben")
	local falsch, meiste, anDenGrenzen, bilder = "", { 0, 0, 0 }, 0, {} :: { [string]: string }
	local bewegt, starr = 0, ""
	for _, i0 in SKINNR do
		local n = D.SKINS[i0 + 1].n
		if not SB.GRUND[n] or not SB.BAU[n] then falsch ..= n .. " fehlt " end
		for stufe = 1, 3 do
			for _, hut in { 0, 7 } do
				local a, b = SB.farben(i0)
				local f = Bau.roboter({ name = "x", farbe = a, arm = b, skin = i0, hut = hut })
				local kleid = SB.anziehen(f, i0, stufe)
				if not kleid or f:GetAttribute("Skin") ~= i0 then falsch ..= n .. " leer " continue end
				if not SB.NEU[n] then meiste[stufe] = math.max(meiste[stufe], kleid.anzahl) end -- neue Skins: Abschnitt 8b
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
	pruefe("Skins: Alle " .. #SKINNR .. " haben eigene Muster und Anbauten, keine zwei gleich, nichts davon ist treffbar oder lose", falsch == "", string.sub(falsch, 1, 300))
	pruefe("Skins in alter Bauart: höchstens 6 Teile auf Niedrig, 14 auf Mittel, 30 auf Hoch", meiste[1] <= 6 and meiste[2] <= 14 and meiste[3] <= 30, table.concat(meiste, "/"))
	do -- Flügel, Klingen, Sicheln: auf jeder Grafikstufe und mit Hut hinten links so viele große Teile neben dem Körper wie rechts (über den Knien, darunter schwingt mancher Schwanz)
		-- (nicht dabei sind die absichtlich ungleichen: Zwielicht, Silberwache, Magmariss, Kätzchen, Rubinfürst, Tarnfleck, Pixel …)
		local PAARIG = { "Marienkäfer", "Regenbogen", "Chrom", "Holo-Glitzer", "Graffiti", "Galaxie", "Saphirkern", "Ewige Legende", "Drachenfürst" }
		local function zaehlt(i: number): (string, number)
			local n, mit = "", 0
			for stufe = 1, 3 do
				for _, hut in { 0, 7 } do
					local f = Bau.roboter({ name = "Flügel", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), skin = i, hut = hut })
					local a = SB.anziehen(f, i, stufe, true)
					local l, r = 0, 0
					if a then
						a.bild(5, 0)
						local mitte = f.PrimaryPart.CFrame:Inverse()
						for _, t in a.ordner:GetChildren() do
							if not t:IsA("BasePart") or t.Name ~= "SkinTeil" then continue end
							local o, g = (mitte * t.CFrame).Position, t.Size
							if o.Z > 0.35 and o.Y > -0.9 and math.abs(o.X) > 0.8 and math.max(g.X, g.Y, g.Z) > 0.45 then if o.X < 0 then l += 1 else r += 1 end end
						end
					end
					if l + r > 0 then mit += 1 end
					if l ~= r then n ..= string.format("%s Stufe %d%s: %d/%d; ", D.SKINS[i + 1].n, stufe, if hut > 0 then " mit Hut" else "", l, r) end
				end
			end
			return n, mit
		end
		local einseitig, mit, letzter = "", 0, 1
		for _, n in PAARIG do
			for _, i in SKINNR do
				if D.SKINS[i + 1].n ~= n then continue end
				local text, zahl = zaehlt(i)
				einseitig, mit, letzter = einseitig .. text, mit + zahl, i
			end
		end
		pruefe("Skins: Flügel haben auf jeder Grafikstufe links so viele Federn wie rechts", einseitig == "" and mit >= 6 * #PAARIG - 6, einseitig .. mit .. " Fälle")
		local n0 = D.SKINS[letzter + 1].n
		local rezept = SB.BAU[n0]
		SB.BAU[n0] = function(w: any)
			rezept(w)
			local weg = false
			w.immer(function() -- erst jetzt liegen die Federn an ihrem Platz
				local mitte = w.figur.PrimaryPart.CFrame:Inverse()
				for _, z in w.zuege do
					local o = (mitte * z.teil.CFrame).Position
					if not weg and z.teil.Size.Magnitude > 1 and o.X > 0.9 and o.Y > 0 and o.Z > 0.35 then z.teil.Size, weg = V(0.1, 0.1, 0.1), true end
				end
			end)
		end
		local gegen = zaehlt(letzter)
		SB.BAU[n0] = rezept
		pruefe("Gegenprobe: Ein Flügel, dem rechts eine Feder fehlt, fällt auf", gegen ~= "" and einseitig == "", gegen)
	end
	pruefe("Skins: Jeder bewegt sich oder leuchtet im Wechsel", bewegt == #SKINNR, bewegt .. " von " .. #SKINNR .. (if starr ~= "" then ", starr: " .. starr else ""))
	-- Mannschaft: Der Lack behält die Teamfarbe, auch bei Skins, die sonst die Farbe wechseln
	local team = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = 7, team = true })
	local kleid = SB.anziehen(team, 7, 3)
	kleid.bild(3, 0)
	kleid.bild(9, 0)
	local ohneTeam = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = 7 })
	SB.anziehen(ohneTeam, 7, 3).bild(9, 0)
	pruefe("Skins: Im Team-Modus bleiben Lack und Leuchten in der Teamfarbe", team.PanzerL.Color:ToHex() == C(230, 40, 40):ToHex() and team.Brustlicht.Color:ToHex() == C(230, 40, 40):ToHex() and ohneTeam.PanzerL.Color:ToHex() ~= C(230, 40, 40):ToHex())

	local teamFalsch = ""
	for _, i in SKINNR do
		local f = Bau.roboter({ name = "x", farbe = C(230, 40, 40), akzent = C(230, 40, 40), skin = i, team = true })
		SB.anziehen(f, i, 3).bild(4, 6)
		for _, t in { f.BrustL, f.PanzerL, f.SchieneR } do
			local mat = t.Material
			if t.Color:ToHex() ~= C(230, 40, 40):ToHex() or t.Reflectance > 0.16 or mat ~= M.Enum.Material.SmoothPlastic and mat ~= M.Enum.Material.Metal and mat ~= M.Enum.Material.Foil then teamFalsch ..= D.SKINS[i + 1].n .. " " break end
		end
	end
	-- Blaues Team: keine großen roten Flächen (Deckflügel, Umhang, Brustplatten; Flammen und Lichtschleier dürfen leuchten), rotes Team: keine großen blauen
	local gegner = ""
	for _, i in SKINNR do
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

	-- Drachenfürst (mythisch, Pass+): das aufwendigste Aussehen im Spiel, auf jeder Grafikstufe bis an die Grenze, links wie rechts
	do
		local FP = holen("shared/Fortschritt")
		local nr = FP.PASS_SKIN or -1
		local gut, sagt = nr > 0, ""
		local function zieh(stufe: number, team: Color3?, hut: number?): (any, any)
			local f = Bau.roboter({ name = "x", farbe = team or (SB.farben(nr)), akzent = team or C(61, 252, 255), skin = nr, hut = hut or 0, team = team ~= nil })
			return f, SB.anziehen(f, nr, stufe)
		end
		if gut then
			local zahlen = {}
			for stufe, soll in { 10, 34, 80 } do
				local _, k = zieh(stufe)
				table.insert(zahlen, k.anzahl)
				local neon = 0
				for _, t in k.ordner:GetChildren() do if t:IsA("BasePart") and t.Material == M.Enum.Material.Neon then neon += 1 end end
				if k.anzahl ~= soll or neon < 2 or neon % 2 ~= 0 then gut = false end -- auch auf „Niedrig“ glüht etwas, immer paarweise
			end
			sagt = table.concat(zahlen, "/")
			-- kein anderer Skin trägt auf „Hoch“ mehr
			for _, i in SKINNR do
				local s = D.SKINS[i + 1]
				local k = SB.anziehen(Bau.roboter({ name = "x", farbe = Bau.farbe(s.c1), arm = Bau.farbe(s.arm), skin = i, hut = 0 }), i, 3)
				if not s.ps and k.anzahl > zahlen[3] then gut = false sagt ..= " " .. s.n end
			end
			-- Ausbruch: Die Glut ist dann viel heller als in der Ruhe, danach wieder wie vorher; das Brustlicht macht mit
			local f, k = zieh(3)
			local function hell(): number
				local s, n = 0, 0
				for _, t in k.ordner:GetChildren() do if t:IsA("BasePart") and t.Material == M.Enum.Material.Neon then s += t.Color.G n += 1 end end
				return s / n
			end
			k.bild(3.5, 0)
			local ruhig, brust = hell(), f.Brustlicht.Color.G
			k.bild(7.35, 0)
			local laut = hell()
			gut = gut and laut > ruhig + 0.25 and f.Brustlicht.Color.G > brust
			k.bild(10.5, 0)
			gut = gut and hell() < laut - 0.25
			sagt ..= string.format(", Glut %.2f ruhig, %.2f im Ausbruch", ruhig, laut)
			-- Mit Hut keine Hörner im Hut; im Team glüht nichts in der Farbe des Gegners (auch nicht im Ausbruch)
			local _, mitHut = zieh(3, nil, 7)
			for _, t in mitHut.ordner:GetChildren() do
				local w = t:FindFirstChildOfClass("Weld")
				if w and w.Part0.Name == "Kuppel" and t.Size.Z > 1 then gut = false sagt ..= " Horn im Hut" end
			end
			local ft, kt = zieh(3, C(70, 140, 255))
			for _, t in { 3.5, 7.35, 9 } do
				kt.bild(t, 0)
				for _, x in kt.ordner:GetChildren() do
					if x:IsA("BasePart") then
						local h, s, v = x.Color:ToHSV()
						if (h < 0.1 or h > 0.92) and s > 0.45 and v > 0.3 then gut = false sagt ..= " rot im blauen Team" break end
					end
				end
			end
			gut = gut and ft.PanzerL.Color:ToHex() == C(70, 140, 255):ToHex()
		end
		pruefe("Drachenfürst: 10/34/80 Teile (eigene Grenze, nur für ihn), keiner trägt mehr; die Glut bricht regelmäßig aus; ohne Hörner unterm Hut; im Team ganz in der Teamfarbe", gut, sagt)
	end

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
	-- Nur ausgehängt (Parent = nil, wie Roblox es mit Figuren außer Reichweite macht) statt zerstört: Auch dann bleibt nichts im Speicher
	do
		local function merkt(): number
			local z = 0
			for _ in SB.getragen do z += 1 end
			return z
		end
		Leistung.stufe = 3
		local vorher, an = merkt(), 0
		for runde = 1, 3 do
			local weg = {}
			for i = 1, 4 do table.insert(weg, (stelle({ name = "W" .. i, farbe = C(90, 90, 200), skin = 40 + i }, V(i * 3 - 8, 2.3, -10)))) end
			M.lauf(2)
			an = math.max(an, merkt() - vorher)
			for _, f in weg do f.Parent = nil end
			M.lauf(0.5)
		end
		local rest = merkt() - vorher
		pruefe("Skins im Match: Wer nur ausgehängt wird, bleibt nicht im Speicher", an == 4 and rest == 0, an .. " trugen einen Skin, " .. rest .. " blieben")
		-- Gegenprobe: ohne das Ausziehen bliebe der Eintrag stehen
		local f = Bau.roboter({ name = "x", farbe = C(90, 90, 200), skin = 41 })
		local k = SB.anziehen(f, 41, 3)
		f.Parent = nil
		local bleibt = merkt() - vorher
		k.aus()
		pruefe("Gegenprobe: Ohne das Ausziehen bliebe er im Speicher", bleibt == 1 and merkt() == vorher, bleibt .. " Eintrag")
	end
	Leistung.stufe = stufe0
end

-- 8b) Neue Skins (T.NEU in SkinTeil1 bis 3, gebaut mit SkinForm.luau): am Umriss zu erkennen, begrenzte Teile, Teamfarbe, Hut, Überstand, sauberes Aufräumen.
-- Jede Prüfung hat eine Gegenprobe: ein absichtlich falscher Skin, der auffallen muss.
do
	local NOCH_ALT = 0 -- so viele Skins dürfen noch das alte Aussehen haben: Alle 54 sind umgebaut
	local UMRISS_MIN = 0.12 -- Anteil der Schattenfläche, den zwei Skins nicht gemeinsam haben (vorn und schräg im Mittel; früher lagen 1102 von 1485 Paaren darunter)
	local SB, Werk = holen("shared/SkinBild"), holen("shared/SkinWerk")
	holen("shared/Fortschritt") -- hängt den Drachenfürst an die Liste
	local ROT, BLAU = Bau.farbe(D.TEAMFARBEN[1][1]), Bau.farbe(D.TEAMFARBEN[2][1])
	local BREIT, HOCH = 48, 60
	local neue, alt = {}, 0
	for i = 1, #D.SKINS - 1 do if SB.NEU[D.SKINS[i + 1].n] then table.insert(neue, i) else alt += 1 end end
	for _, x in holen("shared/Kaufteile").TEILE do if x.art == "skin" then if SB.NEU[x.n] then table.insert(neue, x.nr) else alt += 1 end end end -- auch die Skins aus dem Laden
	local function figur(nr: number, team: Color3?, hut: number?): any
		local a, b = SB.farben(nr)
		return Bau.roboter({ name = "x", farbe = if team and a then team:Lerp(a, 0.25) else team or a or C(200, 90, 80), arm = b, akzent = team or C(61, 252, 255), skin = nr, hut = hut or 0, team = team ~= nil }) -- im Team wie Kampf.luau: drei Viertel Teamfarbe, ein Viertel Skin, Arme des Skins
	end
	local function bilder(f: any): { any }
		local l, v = Umriss.lesen(f), {}
		for _, w in { 0, 0.7 } do table.insert(v, { Umriss.malen(l, w, 0, BREIT, HOCH, 3.0, 2.75, true) }) end
		return v
	end
	-- Ein falscher Skin für die Gegenproben: tauscht für einen Aufruf das Baurezept
	local function mitRezept(nr: number, rezept: (any) -> (), f: () -> ()): ()
		local n = D.SKINS[nr + 1].n
		local vorher = SB.BAU[n]
		SB.BAU[n] = rezept
		local gut, sagt = pcall(f)
		SB.BAU[n] = vorher
		if not gut then error(sagt) end
	end
	local NR = neue[1]
	pruefe("Neue Skins: höchstens " .. NOCH_ALT .. " tragen noch das alte Aussehen", alt <= NOCH_ALT, alt .. " alt, " .. #neue .. " neu")

	-- Die Lagen, mit denen das Werkzeug rechnet, stimmen mit dem Roboter überein
	do
		local f, schief = figur(0), ""
		local w0 = f.PrimaryPart.CFrame
		for n, cf in Werk.RUHE do
			local p = f:FindFirstChild(n)
			local d = if p then w0:Inverse() * p.CFrame else nil
			if not d or (d.Position - cf.Position).Magnitude > 0.01 or (d.LookVector - cf.LookVector).Magnitude > 0.01 or (d.UpVector - cf.UpVector).Magnitude > 0.01 then schief ..= n .. " " end
		end
		pruefe("Neue Skins: Das Werkzeug kennt die Grundstellung des Roboters", schief == "", schief)
	end

	-- Umriss: keine zwei neuen Skins und keiner und der Standard-Roboter werfen denselben Schatten
	do
		local v = { [0] = bilder(figur(0)) }
		local gesicht = ""
		local MARKE = C(255, 0, 255)
		local function sichtbar(f: any): number -- wie viele der drei Lichter (Augen, Brust) man von vorn sieht
			local n = 0
			for _, name in { "AugeL", "AugeR", "Brustlicht" } do
				local p = f[name]
				local c = p.Color
				p.Color = MARKE
				local _, bild = Umriss.malen(Umriss.lesen(f), 0, 0, 60, 60, 1.4, 3.3, true)
				p.Color = c
				local punkte = 0
				for i = 0, 60 * 60 - 1 do if buffer.readf32(bild, i * 12) > 0.99 and buffer.readf32(bild, i * 12 + 4) < 0.13 and buffer.readf32(bild, i * 12 + 8) > 0.99 then punkte += 1 end end
				if punkte >= 8 then n += 1 end
			end
			return n
		end
		for _, i in neue do
			local f = figur(i)
			SB.anziehen(f, i, 3, true).bild(3.3, 0)
			v[i] = bilder(f)
			if sichtbar(f) < 3 then gesicht ..= D.SKINS[i + 1].n .. " " end
		end
		local gleich, kleinster, wer = "", 9, ""
		local function paar(a: number, b: number): number
			return (Umriss.abstand(v[a][1], v[b][1], BREIT * HOCH) + Umriss.abstand(v[a][2], v[b][2], BREIT * HOCH)) / 2
		end
		for k, a in neue do
			for j = 0, k - 1 do
				local b = if j == 0 then 0 else neue[j]
				local d = paar(a, b)
				if d < kleinster then kleinster, wer = d, D.SKINS[a + 1].n .. " / " .. D.SKINS[b + 1].n end
				if d < UMRISS_MIN then gleich ..= string.format("%s / %s %.3f; ", D.SKINS[a + 1].n, D.SKINS[b + 1].n, d) end
			end
		end
		pruefe("Neue Skins: Jeder ist am schwarzen Umriss zu erkennen", gleich == "" and #neue > 1, gleich .. string.format("kleinster Abstand %.3f (%s)", kleinster, wer))
		pruefe("Neue Skins: Augen und Brustlicht sind von vorn zu sehen", gesicht == "", gesicht)
		-- Gegenprobe: nur Farbe und ein paar Flecken (so waren die alten Skins) fällt durch; ein Brett vor dem Gesicht auch
		mitRezept(NR, function(w: any) Werk.flecken(w, 14, "k", V(0.2, 0.2, 0.1), C(20, 20, 20)) end, function()
			local f = figur(NR)
			SB.anziehen(f, NR, 3, true)
			v[-1] = bilder(f)
		end)
		local brett
		mitRezept(NR, function(w: any) w.n("kopf", "q", V(1.2, 0.5, 0.1), M.CFrame.new(0, 1.44, -1), C(20, 20, 20)) end, function()
			brett = figur(NR)
			SB.anziehen(brett, NR, 3, true)
		end)
		pruefe("Gegenprobe: Ein nur bemalter Roboter und ein verdecktes Gesicht fallen auf", paar(-1, 0) < UMRISS_MIN and sichtbar(brett) == 1, string.format("%.3f, %d Lichter", paar(-1, 0), sichtbar(brett)))
	end

	-- Teile: nie an die Grenze gestoßen (sonst fehlt einseitig etwas), auf „Hoch“ mehr als auf „Mittel“, auf „Niedrig“ schon das Wichtigste
	do
		local function zaehlt(i: number): (string, { number })
			local n, zahl = "", { 0, 0, 0 }
			for stufe = 1, 3 do
				for _, hut in { 0, 7 } do
					for _, team in { false, ROT } do
						local k = SB.anziehen(figur(i, team or nil, hut), i, stufe)
						if k.zuviel > 0 or k.anzahl > (Werk.GRENZEN_EIGEN[D.SKINS[i + 1].n] or Werk.GRENZEN)[stufe] then n ..= string.format("%s Stufe %d: %d+%d; ", D.SKINS[i + 1].n, stufe, k.anzahl, k.zuviel) end
						if hut == 0 then zahl[stufe] = math.max(zahl[stufe], k.anzahl) end
					end
				end
			end
			if zahl[1] < 4 or zahl[2] <= zahl[1] or zahl[3] <= zahl[2] then n ..= D.SKINS[i + 1].n .. " " .. table.concat(zahl, "/") .. "; " end
			return n, zahl
		end
		local falsch, meiste = "", { 0, 0, 0 }
		for _, i in neue do
			local n, zahl = zaehlt(i)
			falsch ..= n
			if not Werk.GRENZEN_EIGEN[D.SKINS[i + 1].n] then for s = 1, 3 do meiste[s] = math.max(meiste[s], zahl[s]) end end
		end
		-- eine eigene Grenze haben nur die mythischen Skins aus dem Pass+, und keiner von ihnen mehr als der Drachenfürst
		for n, g in Werk.GRENZEN_EIGEN do
			local ps = false
			for _, s in D.SKINS do if s.n == n and s.ps then ps = true end end
			if not ps or g[1] > 10 or g[2] > 34 or g[3] > 80 then falsch ..= n .. " mit eigener Grenze; " end
		end
		pruefe("Neue Skins: höchstens " .. table.concat(Werk.GRENZEN, "/") .. " Teile je Grafikstufe, und keines wird abgewiesen", falsch == "" and #neue > 0, falsch .. "höchstens " .. table.concat(meiste, "/"))
		local gegen = ""
		mitRezept(NR, function(w: any) for _ = 1, 30 do w.l("brust", "q", V(0.1, 0.1, 0.1), M.CFrame.new()) end end, function() gegen = zaehlt(NR) end)
		pruefe("Gegenprobe: Ein Skin mit zu vielen Teilen fällt auf", gegen ~= "")
	end

	-- Teamfarbe: Von vorn und von hinten trägt ein großer Teil der sichtbaren Fläche die Farbe des Teams
	do
		local function anteil(i: number, team: Color3, stufe: number): number
			local f = figur(i, team)
			SB.anziehen(f, i, stufe, true).bild(4, 0)
			local ziel, klein = (team:ToHSV()), 1
			local l = Umriss.lesen(f)
			for _, w in { 0.4, math.pi + 0.4 } do
				local tief, bild = Umriss.malen(l, w, 0.1, 36, 45, 3.0, 2.75, true)
				local da, drin = 0, 0
				for p = 0, 36 * 45 - 1 do
					if buffer.readf32(tief, p * 4) < 1e8 then
						da += 1
						local r, g, b = buffer.readf32(bild, p * 12), buffer.readf32(bild, p * 12 + 4), buffer.readf32(bild, p * 12 + 8)
						local h, s, hell = M.Color3.new(math.min(1, r), math.min(1, g), math.min(1, b)):ToHSV()
						local weg = math.abs(h - ziel)
						if math.min(weg, 1 - weg) < 0.06 and s > 0.35 and hell > 0.2 then drin += 1 end
					end
				end
				klein = math.min(klein, drin / math.max(1, da))
			end
			return klein
		end
		local falsch, wenig, wer = "", 1, ""
		for _, i in neue do
			for _, team in { ROT, BLAU } do
				for _, stufe in { 1, 3 } do
					local a = anteil(i, team, stufe)
					if a < wenig then wenig, wer = a, D.SKINS[i + 1].n end
					if a < 0.3 then falsch ..= string.format("%s %d %%; ", D.SKINS[i + 1].n, a * 100) end
				end
			end
		end
		pruefe("Neue Skins: Im Team tragen von vorn und von hinten mindestens 30 % der Fläche die Teamfarbe", falsch == "", falsch .. string.format("am wenigsten %d %% (%s)", wenig * 100, wer))
		local gegen = 1
		mitRezept(NR, function(w: any) w.n("brust", "e", V(3, 4.6, 2.6), M.CFrame.new(0, 0, 0), C(200, 200, 200)) end, function() gegen = anteil(NR, ROT, 3) end)
		pruefe("Gegenprobe: Ein grauer Überzug über der Teamfarbe fällt auf", gegen < 0.3, string.format("%d %%", gegen * 100))
	end

	-- Hut, Überstand und Lagen: gemessen an den Gelenken, wie im Match
	local function kasten(cf: any, g: any): (any, any) -- halbe Maße in Richtung der Achsen
		local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
		return cf.Position, V(math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(b.X) * g.Z, math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(b.Y) * g.Z, math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(b.Z) * g.Z) / 2
	end
	local function fehler(i: number): string
		local n = ""
		for _, hut in { 0, 7 } do
			local f = figur(i, nil, hut)
			local mitte = f.PrimaryPart.Position
			local kuppel = f.Kuppel.Size
			local k = SB.anziehen(f, i, 3)
			if hut > 0 and (f.Kuppel.Size - kuppel).Magnitude > 1e-3 then n ..= "Kopf unterm Hut verformt " end
			for _, t in { 0.4, 1.7, 3.3, 5.2, 7.35, 8.8 } do
				k.bild(t, if t > 5 then 14 else 0)
				local lage = lagen(f)
				for _, p in k.ordner:GetChildren() do
					if not p:IsA("BasePart") or p.Transparency >= 0.97 then continue end
					local o, h = kasten(lage[p], p.Size)
					o -= mitte
					-- Körper: x bis 1,45, y −2,35 bis 2,1, z −0,95 bis 1. Vorn und seitlich höchstens ein Stud darüber hinaus; Flügel, Schweife und Umhänge hinten dürfen weiter
					local hinten = o.Z > 0.35
					local x, y, z = math.abs(o.X) + h.X, o.Y + h.Y, o.Z
					if x > (if hinten then 3.4 else 2.45) or y > (if hinten then 4.4 else 3.2) or o.Y - h.Y < -2.45 or z - h.Z < -1.75 or z + h.Z > 2.7 then n ..= string.format("steht über (%.1f %.1f %.1f) ", x, y, z) return n end
					if hut > 0 and y > 1.95 and math.max(math.abs(o.X) - h.X, math.abs(o.Z) - h.Z) < 0.45 then n ..= string.format("im Hut (%.1f %.1f %.1f) ", o.X, y, z) return n end
				end
			end
		end
		return n
	end
	do
		local falsch = ""
		for _, i in neue do
			local n = fehler(i)
			if n ~= "" then falsch ..= D.SKINS[i + 1].n .. ": " .. n end
		end
		pruefe("Neue Skins: Nichts steht zu weit über, unter jedem Hut ist der Kopf frei", falsch == "", falsch)
		local a, b = "", ""
		mitRezept(NR, function(w: any) w.n("brust", "q", V(0.2, 0.2, 2), M.CFrame.new(0, 0, -1.5), C(1, 1, 1)) end, function() a = fehler(NR) end)
		mitRezept(NR, function(w: any) w.n("kopf", "c", V(0.3, 0.8, 0.3), M.CFrame.new(0, 2.2, 0), C(1, 1, 1)) end, function() b = fehler(NR) end)
		pruefe("Gegenprobe: Ein Spieß nach vorn und ein Horn im Hut fallen auf", string.find(a, "steht", 1, true) ~= nil and string.find(b, "Hut", 1, true) ~= nil, a .. b)
	end

	-- Siegerkrone: Sie schwebt über allem, was der Skin mitten auf dem Kopf trägt (T.KOPFSCHMUCK)
	do
		local function scheitel(i: number): number -- höchster Punkt nahe der Achse, an einem Gitter in jedem Teil gemessen
			local f = figur(i)
			local k, oben = SB.anziehen(f, i, 3, true), 0
			k.bild(3.3, 0)
			local mitte = f.PrimaryPart.Position
			for _, p in f:GetDescendants() do
				if not p:IsA("BasePart") or p.Transparency >= 0.97 or p.Position.Y < mitte.Y + 0.8 or p.Name == "Antenne" or p.Name == "Antennenkugel" then continue end
				local rund = p:FindFirstChildOfClass("SpecialMesh") ~= nil or p.Shape == M.Enum.PartType.Ball
				for x = -2, 2 do for y = -2, 2 do for z = -2, 2 do
					if rund and x * x + y * y + z * z > 4 then continue end
					local o = p.CFrame * V(p.Size.X * x / 4, p.Size.Y * y / 4, p.Size.Z * z / 4) - mitte
					if o.X * o.X + o.Z * o.Z < 0.2 then oben = math.max(oben, o.Y) end
				end end end
			end
			return oben
		end
		local function steckt(i: number): string
			local hoch, oben = SB.kroneHoch(0, i), scheitel(i)
			return if hoch and oben > 2.15 and hoch < oben + 0.15 then string.format("%s: Kopf bis %.2f, Krone bei %.2f; ", D.SKINS[i + 1].n, oben, hoch) else ""
		end
		local falsch, gegen = "", ""
		for _, i in neue do falsch ..= steckt(i) end
		pruefe("Neue Skins: Die Siegerkrone steckt in keinem Kopfschmuck", falsch == "", falsch)
		mitRezept(NR, function(w: any) w.n("kopf", "q", V(0.4, 2, 0.4), M.CFrame.new(0, 2.4, 0), C(1, 1, 1)) end, function() gegen = steckt(NR) end)
		pruefe("Gegenprobe: Ein Turm auf dem Kopf ohne Angabe in KOPFSCHMUCK fällt auf", gegen ~= "", gegen)
	end

	-- Menü (Teile werden gesetzt) und Match (Gelenke) zeigen dasselbe
	do
		local falsch = ""
		for _, i in neue do
			local f, g = figur(i), figur(i)
			local a, b = SB.anziehen(f, i, 3, true), SB.anziehen(g, i, 3, true, true)
			a.bild(2.1, 0)
			b.bild(2.1, 0)
			local x, y, lage = {}, {}, lagen(g)
			for _, e in { { f, x, false }, { g, y, true } } do
				for _, p in e[1]:GetDescendants() do if p:IsA("BasePart") then table.insert(e[2], if e[3] then lage[p] else p.CFrame) end end
			end
			local weit = if #x == #y then 0 else 99
			for k, cf in x do if y[k] then weit = math.max(weit, (cf.Position - y[k].Position).Magnitude, (cf.LookVector - y[k].LookVector).Magnitude) end end
			if weit > 0.02 then falsch ..= string.format("%s %.2f; ", D.SKINS[i + 1].n, weit) end
		end
		pruefe("Neue Skins: Im Menü und im Match liegt jedes Teil gleich", falsch == "", falsch)
	end

	-- Aufräumen: Nach dem Ausziehen ist der Roboter Teil für Teil der alte
	do
		local function abdruck(f: any): string
			local s = {}
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					local we, netz = p:FindFirstChildOfClass("Weld"), p:FindFirstChildOfClass("SpecialMesh")
					local cf, c0 = p.CFrame, if we then we.C0 else M.CFrame.new()
					table.insert(s, string.format("%s %.3f %.3f %.3f %s %s %s %.2f %.2f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %s", p.Name, p.Size.X, p.Size.Y, p.Size.Z, tostring(p.Shape), tostring(p.Material), p.Color:ToHex(), p.Transparency, p.Reflectance,
						cf.X, cf.Y, cf.Z, c0.X, c0.Y, c0.Z, c0.LookVector.X + c0.UpVector.Y * 2, if netz then tostring(netz.MeshType) .. tostring(netz.Scale) else "-"))
				end
			end
			return table.concat(s, "\n")
		end
		local falsch, ohneAus = "", 0
		for _, i in neue do
			for _, still in { true, false } do
				for _, hut in { 0, 7 } do
					local f = figur(i, nil, hut)
					local vorher = abdruck(f)
					local k = SB.anziehen(f, i, 3, still)
					k.bild(4, 0)
					local n = 0
					SB.anziehen(f, i, 1, still).bild(7.35, 9) -- gleich noch einmal, wie beim Wechsel der Grafikstufe
					local letztes = f:FindFirstChild("SkinBild")
					local aus = SB.getragen[letztes]
					letztes.Parent = nil
					if abdruck(f) ~= vorher then ohneAus += 1 end
					letztes.Parent = f
					aus()
					aus() -- zweimal schadet nicht
					letztes:Destroy()
					for _ in SB.getragen do n += 1 end
					if abdruck(f) ~= vorher then falsch ..= D.SKINS[i + 1].n .. " " end
				end
			end
		end
		pruefe("Neue Skins: Ausziehen stellt jedes Teil des Roboters zurück", falsch == "", falsch)
		pruefe("Gegenprobe: Ohne das Zurückstellen wäre der Roboter verändert", ohneAus == #neue * 4, ohneAus .. " von " .. #neue * 4)
		local f = figur(NR)
		SB.anziehen(f, NR, 3)
		local ordner = f:FindFirstChild("SkinBild")
		local da = SB.getragen[ordner] ~= nil
		f:Destroy()
		pruefe("Neue Skins: Verschwindet die Figur, bleibt nichts im Speicher", da and SB.getragen[ordner] == nil)
		-- Räumt der Server eine Figur weg, zerstört er auch die Netze, die der Skin gerade ausgehängt hat (in Studio gesehen, 25.12.): das Ausziehen darf daran nicht scheitern
		local rot, ausgehaengt, gut = 0, 0, 0
		for _, i in neue do
			local g = figur(i)
			local netze = {}
			for _, x in g:GetDescendants() do if x:IsA("SpecialMesh") then table.insert(netze, x) end end
			local kleid = SB.anziehen(g, i, 3)
			local weg = {}
			for _, x in netze do if x.Parent == nil then table.insert(weg, x) end end
			ausgehaengt += #weg
			for _, x in weg do x:Destroy() end
			if #weg > 0 and not pcall(function() weg[1].Parent = g end) then gut += 1 end
			if not pcall(kleid.aus) then rot += 1 end
			g:Destroy()
		end
		pruefe("Neue Skins: Hat der Server die Figur schon weggeräumt, geht das Ausziehen trotzdem ohne Fehler", rot == 0 and ausgehaengt > 20, rot .. " Fehler, " .. ausgehaengt .. " Netze ausgehängt")
		pruefe("Gegenprobe: Ein zerstörtes Netz lässt sich nicht mehr einhängen", gut > 0, tostring(gut))
	end

	-- Denkmäler der Lobby: Alle Teile sind verankert, bevor der Skin kommt. Kein Gelenk zieht dann ein Grundteil nach, es muss selbst an seinen Platz
	do
		local function schief(i: number, fest: boolean): number -- so viele Grundteile stehen nicht dort, wo ihr Gelenk sie hält
			local f, n = figur(i), 0
			if fest then for _, p in f:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end end
			SB.anziehen(f, i, 3)
			local lage = lagen(f)
			for _, p in f:GetChildren() do
				if p:IsA("BasePart") and lage[p] and (lage[p].Position - p.CFrame.Position).Magnitude > 0.02 then n += 1 end
			end
			return n
		end
		local falsch, ohne = "", 0
		for _, i in neue do
			local n = schief(i, true)
			if n > 0 then falsch ..= D.SKINS[i + 1].n .. " " .. n .. "; " end
			ohne += schief(i, false)
		end
		pruefe("Neue Skins: An einem verankerten Denkmal sitzt jedes umgeformte Teil an seinem Platz", falsch == "", falsch)
		pruefe("Gegenprobe: Ohne die eigene Lage stünden Teile am alten Platz", ohne > 200, ohne .. " Teile an 54 Figuren")
	end

	-- Augen: von vorn groß genug, auch unter Hüten (der Helm bleibt dort rund und darf sie nicht verschlucken)
	do
		local MARKE = C(255, 0, 255)
		local function augen(i: number, hut: number): number
			local f = figur(i, nil, hut)
			if i > 0 then SB.anziehen(f, i, 3, true).bild(3.3, 0) end
			f.AugeL.Color, f.AugeR.Color = MARKE, MARKE
			f.AugeL.Transparency, f.AugeR.Transparency = 0, 0
			local _, bild = Umriss.malen(Umriss.lesen(f), 0, 0, 64, 64, 0.9, 3.75, true)
			local n = 0
			for p = 0, 64 * 64 - 1 do if buffer.readf32(bild, p * 12) > 0.99 and buffer.readf32(bild, p * 12 + 4) < 0.13 and buffer.readf32(bild, p * 12 + 8) > 0.99 then n += 1 end end
			return n
		end
		local ganz = augen(0, 0)
		local falsch, wenig, wer = "", 9, ""
		for _, i in neue do
			for _, hut in { 0, 7, 16, 23 } do
				local a = augen(i, hut) / ganz
				if a < wenig then wenig, wer = a, D.SKINS[i + 1].n .. " Hut " .. hut end
				if a < 0.38 then falsch ..= string.format("%s Hut %d %d %%; ", D.SKINS[i + 1].n, hut, a * 100) end
			end
		end
		pruefe("Neue Skins: Mit und ohne Hut sieht man von den Augen mindestens 38 % so viel wie beim Standard-Roboter", falsch == "", falsch .. string.format("am wenigsten %d %% (%s)", wenig * 100, wer))
		local gegen = 9
		mitRezept(NR, function(w: any) for _, s in { "L", "R" } do w.setze("Auge" .. s, { cf = M.CFrame.new(if s == "L" then -0.24 else 0.24, 1.44, -0.54) }) end end, function() gegen = augen(NR, 7) / ganz end)
		pruefe("Gegenprobe: Augen, die im runden Helm stecken, fallen auf", gegen < 0.38, string.format("%d %%", gegen * 100))
	end

	-- Umriss neben der Trefferzone: Wer auf den Schatten zielt, soll meistens auch treffen
	do
		local ZONE = { Rumpf = true, Head = true, Visier = true, Guertel = true, Sockel = true, Schweber = true, SchulterL = true, SchulterR = true, HandL = true, HandR = true }
		local z = figur(0)
		for _, p in z:GetDescendants() do if p:IsA("BasePart") then p.Transparency = if ZONE[p.Name] then 0 else 1 end end
		local BLICKE = { 0, 0.8, math.pi }
		local zonen = {}
		for k, w in BLICKE do zonen[k] = Umriss.malen(Umriss.lesen(z), w, 0.05, BREIT, HOCH, 3.6, 2.9, false) end
		local function daneben(i: number): number
			local f = figur(i)
			SB.anziehen(f, i, 3, true).bild(3.3, 0)
			local l, meist = Umriss.lesen(f), 0
			for k, w in BLICKE do
				local t, n, da = Umriss.malen(l, w, 0.05, BREIT, HOCH, 3.6, 2.9, false), 0, 0
				for p = 0, BREIT * HOCH - 1 do
					if buffer.readf32(t, p * 4) < 1e8 then
						da += 1
						if buffer.readf32(zonen[k], p * 4) > 1e8 then n += 1 end
					end
				end
				meist = math.max(meist, n / da)
			end
			return meist
		end
		local falsch, viel, wer = "", 0, ""
		for _, i in neue do
			local d = daneben(i)
			if d > viel then viel, wer = d, D.SKINS[i + 1].n end
			if d > 0.38 then falsch ..= string.format("%s %d %%; ", D.SKINS[i + 1].n, d * 100) end
		end
		pruefe("Neue Skins: Höchstens 38 % des Umrisses liegen neben der Trefferzone", falsch == "", falsch .. string.format("am meisten %d %% (%s)", viel * 100, wer))
		local gegen = 0
		mitRezept(NR, function(w: any) w.n("brust", "q", V(4.6, 1.8, 0.2), M.CFrame.new(0, 2, 0.9), C(200, 200, 200)) end, function() gegen = daneben(NR) end)
		pruefe("Gegenprobe: Eine große Tafel über dem Kopf fällt auf", gegen > 0.38, string.format("%d %%", gegen * 100))
	end

	-- Breite Hüte: Kopfhörer (18) und Stirnband (21) reichen bis auf die Schultern, die Krempe (16, 23) über den Rücken
	do
		local function punkte(p: any): { any }
			local l = {}
			for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do table.insert(l, p.CFrame * V(p.Size.X * x * 0.42, p.Size.Y * y * 0.42, p.Size.Z * z * 0.42)) end end end
			return l
		end
		local function drin(i: number, hut: number): number
			local f = figur(i, nil, hut)
			local k = SB.anziehen(f, i, 3, true)
			k.bild(3.3, 0)
			local n, alle = 0, 0
			for _, h in f.Hut:GetDescendants() do
				if not h:IsA("BasePart") or h.Transparency >= 0.9 then continue end
				for _, q in punkte(h) do
					alle += 1
					for _, p in k.ordner:GetChildren() do
						if not p:IsA("BasePart") or p.Transparency >= 0.9 or (q - p.Position).Magnitude > p.Size.Magnitude / 2 then continue end
						local o = p.CFrame:Inverse() * q
						local x, y, z = o.X / p.Size.X * 2, o.Y / p.Size.Y * 2, o.Z / p.Size.Z * 2
						if (if p:FindFirstChildOfClass("SpecialMesh") then x * x + y * y + z * z < 1 else math.abs(x) < 1 and math.abs(y) < 1 and math.abs(z) < 1) then n += 1 break end
					end
				end
			end
			return n / alle
		end
		local falsch, viel, wer = "", 0, ""
		for _, i in neue do
			for _, hut in { 16, 18, 21, 23 } do
				local a = drin(i, hut)
				if a > viel then viel, wer = a, D.SKINS[i + 1].n .. " Hut " .. hut end
				if a > 0.3 then falsch ..= string.format("%s Hut %d %d %%; ", D.SKINS[i + 1].n, hut, a * 100) end
			end
		end
		pruefe("Neue Skins: Auch breite Hüte stecken höchstens zu 30 % in Anbauten", falsch == "", falsch .. string.format("am meisten %d %% (%s)", viel * 100, wer))
		local gegen = 0
		mitRezept(NR, function(w: any) w.paar(function(s: number, q: string) w.n("arm" .. q, "q", V(0.9, 1.4, 1.2), M.CFrame.new(1.1 * s, 1.2, 0), C(1, 1, 1)) end) end, function() gegen = drin(NR, 18) end)
		pruefe("Gegenprobe: Schultern bis an die Ohren fallen auf", gegen > 0.3, string.format("%d %%", gegen * 100))
	end

	-- Menü: Die Kamera der Kacheln und der großen Ansicht geht so weit zurück, dass kein Skin oben abgeschnitten ist
	do
		local BU = holen("client/Buehne")
		local function rand(f: any, b: any): number -- 1 = oberer Bildrand
			local kam = M.CFrame.lookAt(b.mitte + V(math.sin(b.winkel) * b.weit, b.hoch, -math.cos(b.winkel) * b.weit), b.mitte):Inverse()
			local oben = -9
			for _, p in f:GetDescendants() do
				if not p:IsA("BasePart") or p.Transparency >= 0.95 then continue end
				local k = if p:FindFirstChildOfClass("SpecialMesh") then 0.36 else 0.5
				for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
					local q = kam * (p.CFrame * V(p.Size.X * k * x, p.Size.Y * k * y, p.Size.Z * k * z))
					oben = math.max(oben, q.Y / (-q.Z * math.tan(math.rad(13))))
				end end end
			end
			return oben
		end
		local falsch, ohne, viel = "", 0, 0
		for _, i in neue do
			for _, e in { { 3.05, 8.6, 1.1, 2 }, { 2.6, 11.6, 1.6, 3 }, { 2.35, 11, 1.2, 1 } } do
				local f = figur(i)
				SB.anziehen(f, i, e[4], true).bild(3.3, 0)
				local b = { mitte = V(0, e[1], 0), weit = e[2], winkel = 0.45, hoch = e[3] }
				if rand(f, b) > 1 then ohne += 1 end
				local r = rand(f, BU.passend(b, f))
				viel = math.max(viel, b.weit / e[2])
				if r > 1 then falsch ..= string.format("%s %.2f; ", D.SKINS[i + 1].n, r) end
			end
		end
		pruefe("Menü: Auch hohe Skins sind oben ganz im Bild", falsch == "", falsch .. string.format("die Kamera geht höchstens %.2f-mal so weit weg", viel))
		pruefe("Gegenprobe: Ohne das Zurückgehen wären hohe Skins abgeschnitten", ohne > 10, ohne .. " Bilder")
	end

	-- Klassik: Die Aufsätze (Risse auf der Brust, Kiste am Rücken, Scheibe am Ohr, Düsen) bleiben an jedem Skin zu sehen
	do
		local AU, Lei = holen("client/Aufsatz"), holen("client/Leistung")
		local stufe0 = Lei.stufe
		Lei.stufe = 3
		local MARKEN = { glass = C(255, 0, 255), medkit = C(0, 255, 255), dodge = C(255, 255, 0), boots = C(0, 255, 0) }
		local function sicht(f: any): { [string]: number }
			local z = { glass = 0, medkit = 0, dodge = 0, boots = 0 }
			for _, p in f:GetDescendants() do
				if not p:IsA("BasePart") then continue end
				local id = string.match(p.Name, "^Aufsatz_(%a+)")
				p.Material, p.Color = M.Enum.Material.Neon, if id then MARKEN[id] else C(20, 20, 20)
			end
			for _, w in { 0.3, math.pi - 0.3 } do
				local _, bild = Umriss.malen(Umriss.lesen(f), w, 0.05, 80, 90, 3.2, 2.8, true)
				for i = 0, 80 * 90 - 1 do
					local a, b, c = buffer.readf32(bild, i * 12) > 0.6, buffer.readf32(bild, i * 12 + 4) > 0.6, buffer.readf32(bild, i * 12 + 8) > 0.6
					local id = if a and c and not b then "glass" elseif b and c and not a then "medkit" elseif a and b and not c then "dodge" elseif b and not a and not c then "boots" else nil
					if id then z[id] += 1 end
				end
			end
			return z
		end
		local UPS = "glass1,medkit1,dodge1,boots1"
		local f0 = figur(0)
		AU.anbauen(f0, UPS)
		local soll = sicht(f0)
		local falsch, wenig, wer, ohne = "", 9, "", 0
		for _, i in neue do
			for _, erst in { true, false } do -- erst der Skin, dann die Aufsätze; andersherum bleiben sie stecken
				local f = figur(i)
				if not erst then AU.anbauen(f, UPS) end
				SB.anziehen(f, i, 3, true).bild(3.3, 0)
				if erst then AU.anbauen(f, UPS) end
				for id, n in sicht(f) do
					local a = n / soll[id]
					if not erst then
						if a < 0.25 then ohne += 1 end
						continue
					end
					if a < wenig then wenig, wer = a, D.SKINS[i + 1].n .. " " .. id end
					if a < 0.25 then falsch ..= string.format("%s %s %d %%; ", D.SKINS[i + 1].n, id, a * 100) end
				end
			end
		end
		pruefe("Klassik: Aufsätze verschwinden in keinem Skin", falsch == "", falsch .. string.format("am wenigsten %d %% (%s)", wenig * 100, wer))
		pruefe("Gegenprobe: Ohne das Hinausrücken steckten manche im Körper", ohne >= 5, ohne .. " verdeckt")
		-- Zieht SkinLeben den Skin erst später an, kommen die Aufsätze von selbst neu
		local f = figur(2)
		f.Name = "Spät"
		f:SetAttribute("Ups", "glass1")
		AU.start()
		f.Parent = workspace
		M.lauf(1)
		local alt0 = f:FindFirstChild("Aufsatz")
		SB.anziehen(f, 2, 3)
		M.lauf(0.5)
		pruefe("Klassik: Kommt der Skin nach den Aufsätzen, werden sie neu angepasst", alt0 ~= nil and f:FindFirstChild("Aufsatz") ~= nil and f:FindFirstChild("Aufsatz") ~= alt0)
		f:Destroy()
		Lei.stufe = stufe0
	end

	-- Seltene Skins sind reicher gebaut als häufige, auf „Mittel“ und auf „Hoch“
	do
		local F = holen("shared/Fortschritt")
		local function reich(stufe: number): { [string]: number }
			local s, z = {}, {}
			for _, i in neue do
				local r = F.skinSelten(i)
				s[r] = (s[r] or 0) + SB.anziehen(figur(i), i, stufe).anzahl
				z[r] = (z[r] or 0) + 1
			end
			for r, n in s do s[r] = n / z[r] end
			return s
		end
		local function stimmt(s: any): boolean return s.m >= s.l and s.l > s.r and s.l > s.u and s.l > s.c and s.e > s.c and s.e > s.u end
		local mittel, hoch = reich(2), reich(3)
		pruefe("Neue Skins: Legendäre und epische tragen auf Mittel und Hoch im Schnitt mehr Teile als häufige", stimmt(mittel) and stimmt(hoch),
			string.format("Mittel c %.1f u %.1f r %.1f e %.1f l %.1f m %.1f", mittel.c, mittel.u, mittel.r, mittel.e, mittel.l, mittel.m))
		local gegen = true
		mitRezept(F.PASS_SKIN, function(w: any) w.l("brust", "q", V(1, 1, 1), M.CFrame.new()) end, function() gegen = stimmt(reich(2)) end)
		pruefe("Gegenprobe: Ein karger Drachenfürst fällt auf", not gegen)
	end

	-- Blitze: drei Stücke, die genau aneinanderstoßen (zu lange kreuzten sich zu einem X)
	do
		local function ueberhang(lang: number?): number -- wie weit die Enden aufeinanderfolgender Stücke auseinanderliegen
			local meist = 0
			mitRezept(NR, function(w: any) Werk.blitze(w, { { "Bauch", V(-0.6, 0, -0.8), V(0.6, 0.3, -0.8) } }, C(255, 255, 255), nil) end, function()
				local f = figur(NR)
				local k = SB.anziehen(f, NR, 3, true)
				for t = 1, 6 do
					k.bild(20 + t * 1.7, 0)
					local l = {}
					for _, p in k.ordner:GetChildren() do if p:IsA("BasePart") then table.insert(l, p) end end
					for i = 1, 2 do
						local a, b = l[i], l[i + 1]
						meist = math.max(meist, (a.CFrame * V(0, 0, -(lang or a.Size.Z) / 2) - b.CFrame * V(0, 0, (lang or b.Size.Z) / 2)).Magnitude)
					end
				end
			end)
			return meist
		end
		pruefe("Blitze: Die drei Stücke stoßen aneinander", ueberhang(nil) < 0.05, string.format("%.3f", ueberhang(nil)))
		pruefe("Gegenprobe: Mit fester Länge überkreuzten sie sich", ueberhang(1) > 0.2, string.format("%.3f", ueberhang(1)))
	end

	-- Rechenlast: gezählt statt gestoppt, damit ein volles Gerät nichts verfälscht
	do
		local MT = getmetatable(M.CFrame.new())
		local mal0, mals = MT.__mul, 0
		local function last(i: number): number
			local k = SB.anziehen(figur(i), i, 3)
			mals = 0
			MT.__mul = function(a: any, b: any) mals += 1 return mal0(a, b) end
			for x = 1, 10 do k.bild(5 + x * 0.1, 8) end
			MT.__mul = mal0
			return mals / 10
		end
		local summe, viel, wer = 0, 0, ""
		for _, i in neue do
			local n = last(i)
			summe += n
			if n > viel then viel, wer = n, D.SKINS[i + 1].n end
		end
		local schnitt = summe / math.max(1, #neue)
		pruefe("Neue Skins: Bewegung kostet je Figur und Bild höchstens 90 Lage-Rechnungen, im Schnitt höchstens 45", viel <= 90 and schnitt <= 45, string.format("Schnitt %.0f, höchstens %.0f (%s)", schnitt, viel, wer))
	end
end

-- 8c) Die beiden Drachen (Drachenfürst, Drachenglut): kantig statt rund, mit Hörnern, Zähnen, Krallen, Schuppen, Kamm und gegliedertem Schwanz; dazu die Rechenzeit.
do
	local SB = holen("shared/SkinBild")
	local FP = holen("shared/Fortschritt")
	local function nummer(n: string): number
		for i, s in D.SKINS do if s.n == n then return i - 1 end end
		return FP.PASS_SKIN
	end
	local function drache(nr: number, stufe: number, starr: boolean): (any, any)
		local a, b = SB.farben(nr)
		local f = Bau.roboter({ name = "x", farbe = a, arm = b, skin = nr, hut = 0 })
		local k = SB.anziehen(f, nr, stufe, starr)
		k.bild(3.3, 0)
		return f, k
	end
	-- Anteil der sichtbaren Fläche, die zu Kugeln, Eiern, Walzen oder Kegeln gehört: von vorn, schräg, seitlich und hinten
	local function rund(f: any): number
		local l, r, a = Umriss.lesen(f), 0, 0
		for _, e in l do
			e.neon, e.cr, e.cg, e.cb = true, if e.art == "q" or e.art == "w" then 0 else 1, 0, 0
		end
		for _, w in { 0, 0.8, math.pi / 2, math.pi } do
			local t, b = Umriss.malen(l, w, 0.05, 60, 75, 3.0, 2.75, true)
			for p = 0, 60 * 75 - 1 do
				if buffer.readf32(t, p * 4) < 1e8 then
					a += 1
					if buffer.readf32(b, p * 12) > 0.5 then r += 1 end
				end
			end
		end
		return r / a
	end
	-- Merkmale, gezählt an der Form: Ein Keil läuft nach vorn unten spitz aus, seine Spitze ist die Mitte dieser Kante
	local function merkmale(nr: number): { [string]: number }
		local f, k = drache(nr, 3, true)
		local z = { hoerner = 0, zaehne = 0, krallen = 0, schuppen = 0, kamm = 0, schwanz = 0 }
		local mitte = f.PrimaryPart.CFrame:Inverse()
		for _, p in f:GetDescendants() do
			if not p:IsA("BasePart") or p.Transparency >= 0.97 then continue end
			local g, cf = p.Size, mitte * p.CFrame
			local keil = p.ClassName == "WedgePart" or p.Shape == M.Enum.PartType.Wedge
			local o = cf.Position
			if keil then
				local sp = cf * V(0, -g.Y / 2, -g.Z / 2)
				local x = math.abs(sp.X)
				if x > 0.4 and x < 1.3 and sp.Y > 2.2 and o.Y > 1.6 and sp.Z < 1 then z.hoerner += 1 end
				if sp.Z < -0.7 and sp.Y > 0.7 and sp.Y < 1.3 and g.X < 0.2 and g.Z < 0.5 then z.zaehne += 1 end
				if sp.Z < -0.9 and sp.Y < 0.1 and g.X < 0.2 then z.krallen += 1 end
				if x < 0.1 and sp.Z > 0.8 and sp.Y > -0.4 and g.X < 0.2 then z.kamm += 1 end
			elseif p.Shape == M.Enum.PartType.Block and p:FindFirstChildOfClass("SpecialMesh") == nil then
				if math.abs(g.X - g.Y) < 0.01 and g.X > 0.25 and g.Z < g.X * 0.45 and math.abs(math.abs(cf.UpVector:Dot(cf.LookVector:Cross(V(0, 1, 0)).Unit)) - 0.707) < 0.12 then z.schuppen += 1 end
			end
			if p.Name == "SkinTeil" and math.abs(o.X) < 1.2 and o.Z > 0.35 and o.Y < -0.5 then z.schwanz += 1 end
		end
		return z
	end
	local SOLL = { ["Drachenfürst"] = { hoerner = 2, zaehne = 8, krallen = 12, schuppen = 14, kamm = 4, schwanz = 8 }, ["Drachenglut"] = { hoerner = 2, zaehne = 4, krallen = 6, schuppen = 8, kamm = 5, schwanz = 6 } }
	local kantig, sagt, zahlen, fehlt = true, "", "", ""
	for n, soll in SOLL do
		local nr = nummer(n)
		for stufe = 1, 3, 2 do
			local a = rund((drache(nr, stufe, true)))
			if a > 0.05 then kantig = false end
			sagt ..= string.format("%s Stufe %d: %.1f %%; ", n, stufe, a * 100)
		end
		local hat = merkmale(nr)
		for was, mindestens in soll do
			zahlen ..= string.format("%s %s %d; ", n, was, hat[was])
			if hat[was] < mindestens then fehlt ..= string.format("%s %s nur %d statt %d; ", n, was, hat[was], mindestens) end
		end
	end
	pruefe("Drachen: Höchstens 5 % der sichtbaren Fläche gehören zu runden Formen", kantig, sagt)
	pruefe("Drachen: Hörner, Zähne, Krallen, Schuppen, Rückenkamm und gegliederter Schwanz sind da", fehlt == "", if fehlt ~= "" then fehlt else zahlen)
	-- Gegenprobe: derselbe Drache mit Eiern statt Keilen (so war er vorher) fällt bei beidem auf
	do
		local rezept = SB.BAU["Drachenfürst"]
		SB.BAU["Drachenfürst"] = function(w: any)
			rezept(w)
			for _, n in { "Kuppel", "Helmkamm", "Kinn", "Bauch", "Tornister", "PanzerL", "PanzerR", "SchenkelL", "SchenkelR", "SchieneL", "SchieneR", "Stiefelkappe", "BrustL", "BrustR" } do w.setze(n, { form = "e" }) end
		end
		local nr = nummer("Drachenfürst")
		local a = rund((drache(nr, 3, true)))
		SB.BAU["Drachenfürst"] = function(w: any) w.setze("Kuppel", { form = "e" }) end
		local ohne = merkmale(nr)
		SB.BAU["Drachenfürst"] = rezept
		pruefe("Gegenprobe: Ein Drache aus Eiern und ohne Krallen fällt auf", a > 0.05 and ohne.krallen == 0 and ohne.zaehne == 0 and ohne.schuppen < 14, string.format("%.0f %% rund, %d Krallen, %d Schuppen", a * 100, ohne.krallen, ohne.schuppen))
	end
	-- Rechenzeit: Die mythischen Skins aus dem Pass+ tragen mehr als die anderen, ein Bild darf trotzdem höchstens dreimal so lange dauern wie beim teuersten übrigen Skin (gemessen in der Nachbildung)
	do
		local function dauer(nr: number): number
			local _, k = drache(nr, 3, false)
			local best = 9e9
			for _ = 1, 5 do
				local t0 = os.clock()
				for i = 1, 40 do k.bild(20 + i / 60, 8) end
				best = math.min(best, (os.clock() - t0) / 40)
			end
			return best * 1e3
		end
		local meist, wer = 0, ""
		for i = 1, #D.SKINS - 1 do
			if not D.SKINS[i + 1].ps and SB.BAU[D.SKINS[i + 1].n] then
				local d = dauer(i)
				if d > meist then meist, wer = d, D.SKINS[i + 1].n end
			end
		end
		for i = 1, #D.SKINS - 1 do
			if not D.SKINS[i + 1].ps then continue end
			local d = dauer(i)
			pruefe(D.SKINS[i + 1].n .. ": Ein Bild kostet höchstens dreimal so viel wie beim teuersten übrigen Skin", d <= meist * 3, string.format("%.3f ms gegen %.3f ms (%s)", d, meist, wer))
		end
	end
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
	local r9, schief = Regung.von(f), 0
	for _, n in { "Head", "Kuppel", "Rumpf" } do
		local cf = f:FindFirstChild(n) and lagen(f)[f[n]]
		if cf then schief = math.max(schief, math.acos(math.clamp(cf.LookVector:Dot(w.CFrame.LookVector), -1, 1))) end
	end
	pruefe("Geste Wirbelwind: Loslaufen beendet das Drehen, nichts bleibt verdreht", r9.geste == nil and schief < 0.35, string.format("Geste %s, Rumpf und Kopf höchstens %.2f verdreht", tostring(r9.geste), schief))
	f:Destroy()
end

-- 10) Siegerehrung am Matchende (Sieger.luau, angestoßen von Ansage.luau): Hebebühnen, Sieger zuletzt, Krone, Kamera, Überspringen, Aufräumen; danach die Karten der Rangliste
do (function()
	local A, S, SL, HB, AB = holen("client/Ansage"), holen("client/Sieger"), holen("client/SkinLeben"), holen("shared/HutBau"), holen("client/Buehne")
	local UIS, Dienst, GS = game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("GuiService")
	local pg = ich:WaitForChild("PlayerGui")
	local menue = M.inst("ScreenGui", "Blechduell")
	menue.Enabled = true
	menue.Parent = pg
	local stufe0, puppe0 = Leistung.stufe, AB.puppe
	AB.puppe = Regung.puppe -- wie in Main.client: Die Roboter auf den Karten bewegen sich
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
			s.podest[i] = { id = 100 + i, farbe = C(60 + i * 20, 90, 200), arm = C(90, 90, 100), skin = a[1], hut = a[2], wi = a[3], hs = i, d = 1000 * i + 0.4 }
		end
		for k, v in mehr or {} do s[k] = v end
		return s
	end
	local function los(s: any) A.stand({ phase = "spiel", modus = s.modus, tafel = s.tafel, rest = 0 }, s) end
	-- Platz nach der Lage im Raum: der Sieger in der Mitte, der Zweite im Bild links (+x), der Dritte rechts
	local function platz(f: any): number
		local x = f.PrimaryPart.Position.X - S.ORT.X
		return if math.abs(x) < 1 then 1 elseif x > 0 then 2 else 3
	end
	local function helden(): { any }
		local l = {}
		for _, m in workspace:GetChildren() do
			if m.ClassName == "Model" and m.Name == "Sieger" then table.insert(l, m) end
		end
		table.sort(l, function(x: any, y: any) return platz(x) < platz(y) end)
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
	-- So tief steckt die tiefere Sohle in ihrer Stufe (die Stufe fährt mit)
	local function inStufe(f: any, i: number, lage: any): number
		local tritt = buehne():FindFirstChild("Tritt" .. i)
		return tritt.Position.Y + tritt.Size.Y / 2 - math.min(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y)
	end
	-- eigene Gesten auf dem Treppchen (R-3.1): Der Sieger macht den Salto zweimal, landet immer wieder auf seiner Stufe, die anderen zeigen ihre
	local function eigeneGesten()
		local s = endstand("dm", 6, 3, 1)
		s.podest[1].g, s.podest[2].g, s.podest[3].g = "salto", "verbeugen", "quatsch"
		los(s)
		M.lauf(1.0)
		local l = helden()
		local war: { { [string]: boolean } } = { {}, {}, {} }
		local kopfueber, unten, saltos, inSalto = false, 0, 0, false
		while S.laeuft() and not A.rang and #l == 3 do
			M.lauf(0.03)
			for i, f in if buehne() then l else {} do
				local r = Regung.von(f)
				if r and r.geste then war[i][r.geste] = true end
				if i == 1 and r then
					local lage = lagen(f)
					if r.geste == "salto" and not inSalto then saltos += 1 end
					inSalto = r.geste == "salto"
					if lage[f.Head].p.Y < math.max(sohle(lage, f, "L").Y, sohle(lage, f, "R").Y) then kopfueber = true end
					unten = math.max(unten, inStufe(f, 1, lage))
				end
			end
		end
		pruefe("Siegerehrung: Jeder zeigt seine eigene Geste (Salto zweimal, kopfüber, wieder auf der Stufe), Unbekanntes wird zum Tanz",
			#l == 3 and saltos == 2 and kopfueber and unten < 0.35 and war[2].verbeugen and war[3].tanz and not war[1].tanz, string.format("%d Saltos, kopfüber %s, höchstens %.2f in der Stufe", saltos, tostring(kopfueber), unten))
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
	-- ganz im Bild, von den Füßen bis über den Hut, frei von Überschrift (oben) und Bildrand
	local function ganz(fuss: any): (boolean, string)
		for _, dy in { 0.1, 5.3 } do
			local x, y = imBild(fuss + V(0, dy, 0))
			if math.abs(x) > 0.97 or y > 0.7 or y < -1 then return false, string.format("(%.2f %.2f)", x, y) end
		end
		return true, ""
	end
	local hoerer0 = #UIS.InputBegan.h
	local HOEHE, SEITE = { 3.7, 2.75, 2.15 }, { 0, 5.8, -5.8 } -- Stufen: Höhe und Lage
	local function fuss(i: number): any return S.ORT + V(SEITE[i], HOEHE[i], 0) end

	eigeneGesten()
	fertig = 0
	-- a) ganze Ehrung in Jeder gegen jeden. Der Zweite trägt keinen Hut, der Sieger einen hohen: Seine Krone schwebt darüber
	Leistung.stufe = 3
	local vorTeilchen = table.clone(M.teilchen)
	local function flogen(name: string): number return (M.teilchen[name] or 0) - (vorTeilchen[name] or 0) end
	local ab = M.jetzt()
	local HUT = { 12, 0, 16 }
	do
		local s = endstand("dm", 8, 3, 2)
		for i, h in HUT do s.podest[i].hut = h end
		los(s)
	end
	M.lauf(0.2)
	pruefe("Siegerehrung: Am Matchende verschwinden Menü und Anzeige sofort, die Kamera bleibt noch auf dem Feld, bis die Blende zu ist", not menue.Enabled and S.laeuft() and not gehoert and A.rang == nil and M.coreGui.Chat == false)
	M.lauf(0.54) -- kurz vor S.AUF (0,8 s); M.lauf rundet auf ganze Bilder auf
	local b = buehne()
	local falsch = ""
	local l = helden()
	for i, f in l do
		local a = AUSSEHEN[i]
		local w = f.PrimaryPart
		if f:GetAttribute("Skin") ~= a[1] or not f:FindFirstChild("SkinBild") then falsch ..= i .. " ohne Skin " end
		if (f:FindFirstChild("Hut") ~= nil) ~= (HUT[i] > 0) then falsch ..= i .. " falscher Hut " end
		if not f:FindFirstChild("Waffe") or f.Waffe:GetAttribute("Nr") ~= nil and f.Waffe:GetAttribute("Nr") ~= a[3] then falsch ..= i .. " ohne Waffe " end
		if f:FindFirstChildOfClass("Humanoid") or not w.Anchored then falsch ..= i .. " mit Physik " end
		for _, t in f:GetDescendants() do
			if t:IsA("BasePart") and (t.CanCollide or t.CanTouch) then falsch ..= t.Name .. " stößt an " break end
		end
		local steckt = inStufe(f, i, lagen(f))
		if math.abs(w.Position.X - b:FindFirstChild("Tritt" .. i).Position.X) > 0.01 or math.abs(steckt) > 0.12 then falsch ..= i .. string.format(" steht nicht auf seiner Hebebühne (%.2f) ", steckt) end
		if w.Position.Y + 3.2 > S.ORT.Y then falsch ..= i .. " ist schon zu sehen " end
		if w.CFrame.LookVector.Z > -0.9 then falsch ..= i .. " schaut weg " end
	end
	local krone = b:FindFirstChild("Siegerkrone")
	local kuppel0 = lagen(l[1])[l[1].Kuppel].p.Y - l[1].PrimaryPart.Position.Y -- so hoch sitzt der Kopf, wenn er gerade steht
	pruefe("Siegerehrung: Drei Roboter mit eigenem Skin, Hut und Waffe warten fertig angezogen auf Hebebühnen unter dem Boden, bevor das Bild aufgeht", #l == 3 and falsch == "" and not bild().Visible and krone ~= nil and krone.Position.Y < S.ORT.Y - 20, falsch)
	local Lob = holen("server/Lobby")
	pruefe("Siegerehrung: Die Halle steht weit weg von Karte und Lobby", S.ORT.Magnitude > 2000 and (S.ORT - Lob.MITTE).Magnitude > 2000)
	-- alles mitschreiben: Wann kommt wer, was zeigt die Kamera, wer tut was
	local ruck, draussen, vorher, schrittVor = 0, "", nil :: any, nil :: any
	local gesten: { { [string]: boolean } } = { {}, {}, {} }
	local hoch, durch, offen, seitlich = 0, 0, 0, 0
	local da: { number? } = {}
	local nah, naechste, weit = 0, 99, 0
	local binde: { number } = {}
	local blitz, lichter = 0, 0
	local rangAb = nil :: number?
	while M.jetzt() - ab < 8 and not rangAb do
		M.lauf(0.03)
		local t = M.jetzt() - ab
		if A.rang then rangAb = t break end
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
			for i, f in l do
				local w = f.PrimaryPart
				local tafel = b:FindFirstChild("Stufe" .. i):FindFirstChild("Tafel")
				if tafel.Enabled and not da[i] then
					da[i] = t
					-- im Augenblick des Auftritts ist er zu sehen, nicht irgendwo neben dem Bild
					local x, y = imBild(w.Position + V(0, 1, 0))
					if math.abs(x) > 0.97 or math.abs(y) > 0.97 then draussen ..= string.format("Auftritt von %d neben dem Bild (%.2f %.2f) ", i, x, y) end
				end
				local r = Regung.von(f)
				if r and r.geste then gesten[i][r.geste] = true end
				local lage = lagen(f)
				local steckt = inStufe(f, i, lage)
				durch = math.max(durch, steckt)
				if i == 1 then hoch = math.max(hoch, w.Position.Y - 2.3 - (b.Tritt1.Position.Y + b.Tritt1.Size.Y / 2)) end
				seitlich = math.max(seitlich, math.abs(w.Position.X - S.ORT.X - SEITE[i]))
			end
			local d1 = da[1]
			if d1 then
				blitz = math.max(blitz, #b:GetDescendants() > 0 and 1 or 0)
				if t > d1 + 0.6 and t < 0.8 + S.AB[1] + S.WEITER then
					-- ganz nah: Kopf und Brust des Siegers groß in der Mitte
					nah += 1
					naechste = math.min(naechste, (p - fuss(1)).Magnitude)
					local kx, ky = imBild(fuss(1) + V(0, 4.2, 0))
					local bx, by = imBild(fuss(1) + V(0, 1.6, 0))
					if math.abs(kx) > 0.6 or math.abs(bx) > 0.6 or ky > 0.72 or by < -0.95 or ky - by < 0.5 then draussen ..= string.format("Nahaufnahme bei %.1f s: Kopf (%.2f %.2f), Brust (%.2f %.2f) ", t, kx, ky, bx, by) end
				elseif t > 0.8 + S.AB[1] + S.WEITER + 0.85 then
					weit += 1
					for i = 1, 3 do
						local ok2, wo = ganz(fuss(i))
						if not ok2 then draussen ..= string.format("%d bei %.1f s %s ", i, t, wo) end
					end
				end
			end
			local karte = bi:FindFirstChild("Bauchbinde")
			if karte.Visible and karte.Position.X.Scale > 0 then table.insert(binde, t) end
		end
	end
	local d1, d2, d3 = da[1] or 0, da[2] or 0, da[3] or 0
	pruefe("Siegerehrung: Erst kommt der Dritte, dann der Zweite, zuletzt der Sieger – jeder ist dabei im Bild", d3 > 0.8 and d2 > d3 + 0.35 and d1 > d2 + 0.35 and d1 < 3, string.format("nach %.2f / %.2f / %.2f s", d3, d2, d1))
	pruefe("Siegerehrung: Die Kamera gleitet ohne Sprung, ist ganz nah am Sieger und zeigt danach alle drei vom Fuß bis zum Hut", offen > 150 and draussen == "" and ruck < 0.2 and nah > 25 and naechste < 9.5 and weit > 40,
		string.format("%d Bilder (%d nah, %d alle drei), größter Tempowechsel %.3f Studs je Bild, am nächsten %.1f Studs %s", offen, nah, weit, ruck, naechste, string.sub(draussen, 1, 300)))
	pruefe("Siegerehrung: Der Sieger springt vor Freude und tanzt, die anderen jubeln, winken und tanzen; niemand sinkt in die Stufe ein", hoch > 1.3 and hoch < 2 and gesten[1].jubel and gesten[1].tanz and gesten[2].winken and gesten[2].tanz and gesten[3].jubel and gesten[3].tanz and durch < 0.12 and seitlich < 0.01,
		string.format("Sprung %.2f Studs, Sohle höchstens %.2f in der Stufe", hoch, durch))
	local tafeln = ""
	for i = 1, 3 do
		local t = b:FindFirstChild("Stufe" .. i).Tafel.Feld
		tafeln ..= t.Nr.Text .. " " .. t.Wer.Text .. " " .. t.Punkte.Text .. " | "
	end
	pruefe("Siegerehrung: Leuchttafeln zeigen Platz, Name und Leistung; Konfetti, Feuerwerk, Fontänen und Druckwelle fliegen", string.find(tafeln, "1 Bot1 19", 1, true) ~= nil and string.find(tafeln, "2 Bot2 (du) 18", 1, true) ~= nil and string.find(tafeln, "3 Bot3 17", 1, true) ~= nil
		and flogen("Konfetti") >= 150 and flogen("Rakete") >= 6 * 42 and flogen("Druckwelle") == 1 and flogen("Kronenglanz") > 0, tafeln .. flogen("Konfetti") .. " Blättchen, " .. flogen("Rakete") .. " Funken")
	-- gemessen am Kopf, wie er gerade steht: Der Sieger ist mitten in seiner Geste
	local schief = (krone.Position - lagen(l[1])[l[1].Kuppel] * V(0, HB.kroneHoch(HUT[1]) - kuppel0, 0)).Magnitude
	pruefe("Siegerehrung: Die Krone landet genau über dem Kopf des Siegers und bleibt dort", schief < 0.35, string.format("%.2f Studs daneben", schief))
	pruefe("Siegerehrung: Name und Leistung des Siegers stehen nur während der Nahaufnahme unten links", #binde > 40 and binde[1] > d1 and binde[#binde] < 0.8 + S.AB[1] + S.WEITER + 0.4, string.format("%.2f bis %.2f s", binde[1] or -1, binde[#binde] or -1))
	pruefe("Siegerehrung: Danach kommt von selbst die Rangliste, dahinter wird abgeräumt", rangAb ~= nil and math.abs(rangAb - S.SEK) < 0.15, string.format("Rangliste nach %.2f s", rangAb or -1))
	M.lauf(0.7)
	local rest = sauber()
	pruefe("Siegerehrung: Nichts bleibt übrig – Bühne, Roboter, Bild und Tastenabfrage sind weg, Menü und Kamera zurück", rest == "" and A.rang ~= nil and #UIS.InputBegan.h == hoerer0, rest)
	while A.rang and M.jetzt() - ab < 14 do M.lauf(0.03) end
	local zuNach = M.jetzt() - ab
	local NOT = holen("client/Lohn").NOTBREMSE or 11.5
	pruefe("Siegerehrung: Die Rangliste endet so, dass die Belohnung vor ihrer Notbremse und vor der Lobby (12 s) drankommt – genau einmal", fertig == 1 and math.abs(zuNach - A.RANG_BIS) < 0.15 and zuNach < NOT - 0.5 and NOT < 12, string.format("nach %.2f s, Notbremse %.1f s", zuNach, NOT))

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
	for _, nach in { 0, 0.05, 0.12, 0.45, 0.79, 1.1, 1.5, 2.2, 2.75, 4, 6.55 } do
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
		M.lauf(3.4)
		local r = helden()
		local ichDabei, sichtbar, an = false, 0, 0
		for _, f in r do
			local x, y = imBild(f.PrimaryPart.Position)
			if math.abs(x) < 0.9 and math.abs(y) < 0.75 then sichtbar += 1 end
		end
		local licht, kegel, regen, teileZahl = 0, 0, 0, 0
		for _, t in buehne():GetDescendants() do
			if t.ClassName == "SpotLight" and t.Enabled and t.Shadows then licht += 1 end
			if t.Name == "Lichtkegel" then kegel += 1 end
			if t.Name == "Konfetti" and t.Enabled then regen += 1 end
			if t.Name == "Schild" and t.Enabled then an += 1 end
			if t.Name == "Siegerkrone" then gruppe ..= "Krone in der Gruppe " end
			if t:IsA("BasePart") then
				teileZahl += 1
				if t.CanCollide or t.CanQuery or t.CanTouch or not t.Anchored and not (t.Massless and t:FindFirstChildOfClass("Weld")) then gruppe ..= t.Name .. " ist nicht nur Zierde " end
			end
			if t.Name == "Wer" and string.find(t.Text, "Bot7 (du)", 1, true) then ichDabei = true end
		end
		local soll = ({ 4, 6, 8 })[stufe]
		if #r ~= soll or sichtbar ~= soll or an ~= soll or not ichDabei then gruppe ..= string.format("Stufe %d: %d Roboter, %d sichtbar, %d Schilder, ich %s ", stufe, #r, sichtbar, an, tostring(ichDabei)) end
		if (licht > 0) ~= (stufe == 3) or kegel ~= ({ 0, 4, 10 })[stufe] or (regen > 0) ~= (stufe > 1) or teileZahl > ({ 75, 190, 260 })[stufe] then gruppe ..= string.format("Stufe %d: Schatten %d, Kegel %d, Regen %d, Teile %d ", stufe, licht, kegel, regen, teileZahl) end
		wieviele ..= #r .. "/" .. teileZahl .. " "
		A.stand({ phase = "ende", tafel = {}, rest = 5 }, { phase = "pause", wartet = true, rest = 0, tafel = {} })
		M.lauf(0.03)
	end
	pruefe("Siegerehrung bei Zombies: die Gruppe steht zusammen (Niedrig 4, Mittel 6, Hoch 8), man selbst ist immer dabei; Schatten, Lichtkegel und Konfettiregen nach Grafikstufe", gruppe == "" and sauber() == "", if gruppe == "" then "Roboter/Bühnenteile " .. wieviele else gruppe)

	-- e) Handy quer, Tablet, hochkant: der Sieger nah, danach alle drei im Bild, auch mit hohem Hut und Krone
	local eng = ""
	Leistung.stufe = 2
	for _, vp in { { 812, 375 }, { 1024, 768 }, { 390, 844 } } do
		cam.ViewportSize = M.Vector2.new(vp[1], vp[2])
		local s = endstand("dm", 4, 3, 1)
		s.podest[1].hut = 12
		los(s)
		M.lauf(3.4)
		local x, y = imBild(fuss(1) + V(0, 4.2, 0))
		if math.abs(x) > 0.6 or y > 0.72 then eng ..= string.format("%dx%d nah (%.2f %.2f) ", vp[1], vp[2], x, y) end
		M.lauf(2.4)
		for i = 1, 3 do
			local gut, wo = ganz(fuss(i))
			if not gut then eng ..= string.format("%dx%d Platz %d %s ", vp[1], vp[2], i, wo) end
		end
		local kr = buehne():FindFirstChild("Siegerkrone")
		local _, ky = imBild(kr.Position + V(0, 0.6, 0))
		if ky > 0.8 then eng ..= string.format("%dx%d Krone hinter der Überschrift (%.2f) ", vp[1], vp[2], ky) end
		if #helden() ~= 3 then eng ..= "keine Roboter " end
		S.zu()
	end
	cam.ViewportSize = M.Vector2.new(1280, 720)
	pruefe("Siegerehrung: Auf Handy quer, Tablet und hochkant ist der Sieger nah zu sehen, danach passen alle drei samt Krone ins Bild", eng == "", eng)

	-- f) Team, wenige Spieler, keine Angaben, Fehler beim Bauen, eigene Krone als Hut, „weniger Bewegung“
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
	local ruhe = ""
	for _, ruhig in { false, true } do
		GS.ReducedMotionEnabled = ruhig
		los(endstand("dm", 4, 3, 1)) -- der Sieger trägt hier die Krone als Hut (Nr. 7)
		M.lauf(1)
		if buehne():FindFirstChild("Siegerkrone") then ruhe ..= "zwei Kronen " end
		local wackelt, hell, blick0 = 0, 1, nil :: any
		M.lauf(2, function()
			local bi = bild()
			if bi and bi:FindFirstChild("Blitz") then hell = math.min(hell, bi.Blitz.BackgroundTransparency) end
			local bl = cam.CFrame.LookVector
			if blick0 then wackelt = math.max(wackelt, (bl - blick0).Magnitude) end
			blick0 = bl
		end)
		ruhe ..= string.format("%s: Blick höchstens %.3f je Bild; ", if ruhig then "ruhig" else "normal", wackelt)
		if ruhig and wackelt > 0.075 then ruhe ..= "wackelt trotzdem " end
		S.zu()
	end
	GS.ReducedMotionEnabled = nil
	pruefe("Siegerehrung: Wer schon eine Krone als Hut trägt, bekommt keine zweite; mit „weniger Bewegung“ wackelt das Bild beim Knall nicht", not string.find(ruhe, "zwei Kronen", 1, true) and not string.find(ruhe, "trotzdem", 1, true), ruhe)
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
	-- eine Warnung von der Ehrung, dazu je eine von den drei Bildern auf den Karten
	pruefe("Siegerehrung: Ohne Angaben vom Server oder bei einem Fehler kommt gleich die Rangliste, nichts bleibt hängen", ohne and A.rang ~= nil and rest2 == "" and #M.warnungen >= warnVor + 1 and #M.warnungen <= warnVor + 4 and A.blende.BackgroundTransparency == 1, rest2 .. (#M.warnungen - warnVor) .. " Warnungen")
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

	-- h) Die Karten für Platz 1, 2 und 3: Roboter, Medaille, Zahlen, Krone; auf jedem Bildschirm liegt nichts übereinander
	local function feld(f: any, eb: number, eh: number): { number }
		local p, g, a = f.Position, f.Size, f.AnchorPoint or { X = 0, Y = 0 }
		local fb, fh = g.X.Scale * eb + g.X.Offset, g.Y.Scale * eh + g.Y.Offset
		local x, y = p.X.Scale * eb + p.X.Offset - a.X * fb, p.Y.Scale * eh + p.Y.Offset - a.Y * fh
		return { x, y, x + fb, y + fh }
	end
	local function stoert(a: { number }, c: { number }, rand: number): boolean
		return a[1] < c[3] - rand and c[1] < a[3] - rand and a[2] < c[4] - rand and c[2] < a[4] - rand
	end
	local karten = ""
	for _, vp in { { 1280, 720 }, { 812, 375 }, { 667, 375 }, { 1024, 768 }, { 390, 844 }, { 1920, 1080 }, { 2560, 1080 } } do
		cam.ViewportSize = M.Vector2.new(vp[1], vp[2])
		for _, anzahl in { 1, 2, 3, 6, 8, 12 } do
			local wo = string.format("%dx%d mit %d: ", vp[1], vp[2], anzahl)
			A.rangliste(endstand("dm", anzahl, math.min(3, anzahl), anzahl), 1)
			M.lauf(1)
			local blatt = A.rang.Blatt
			local bb, bh, gr = blatt.Size.X.Offset, blatt.Size.Y.Offset, blatt.Mass.Scale
			if bb * gr > vp[1] + 0.5 or bh * gr > vp[2] + 0.5 then karten ..= wo .. "größer als der Bildschirm " end
			local teile: { { any } } = { { "Titel", feld(blatt.Titel, bb, bh) }, { "Weiter", feld(blatt.Weiter, bb, bh) }, { "Zeile", feld(blatt.Zeile, bb, bh) } }
			for i = 1, math.min(3, anzahl) do
				local k = blatt:FindFirstChild("Podest" .. i)
				if not k or not k.Visible then karten ..= wo .. "Karte " .. i .. " fehlt " continue end
				table.insert(teile, { "Karte " .. i, feld(k, bb, bh) })
				local welt = k.Bild:FindFirstChild("Welt", true)
				if not welt or not welt:FindFirstChildOfClass("Model") then karten ..= wo .. "kein Roboter auf Karte " .. i .. " " end
				if not k:FindFirstChild("Medaille") or k.Medaille.Nr.Text ~= tostring(i) then karten ..= wo .. "Medaille " .. i .. " " end
			end
			local eigene = anzahl <= 3
			for i = 4, anzahl do
				local z = blatt:FindFirstChild("Rang" .. i)
				if z then
					table.insert(teile, { "Zeile " .. i, feld(z, bb, bh) })
					if z:FindFirstChildOfClass("UIStroke").Thickness == 2 then eigene = true end
				end
			end
			if not eigene then karten ..= wo .. "der eigene Platz fehlt " end
			for n, x in teile do
				local q = x[2]
				if q[1] < -1 or q[3] > bb + 1 or q[2] < -1 or q[4] > bh + 1 then karten ..= wo .. x[1] .. " ragt hinaus " end
				for m = n + 1, #teile do
					if stoert(q, teile[m][2], 1.5) then karten ..= wo .. x[1] .. " liegt auf " .. teile[m][1] .. " " end
				end
			end
			A.rangZu(true)
		end
	end
	cam.ViewportSize = M.Vector2.new(1280, 720)
	pruefe("Rangkarten: Auf sieben Bildschirmgrößen und mit 1 bis 12 Spielern passt alles aufs Blatt, nichts liegt übereinander, der eigene Platz ist immer dabei", karten == "", string.sub(karten, 1, 400))
	-- Reihenfolge, Zahlen, Krone, eigene Karte
	local folge, zahlen = {}, ""
	A.rangliste(endstand("dm", 6, 3, 2), 1)
	M.lauf(2.2, function()
		for i = 1, 3 do
			local k = A.rang and A.rang.Blatt:FindFirstChild("Podest" .. i)
			if k and k.Visible and not table.find(folge, i) then table.insert(folge, i) end
		end
	end)
	for i = 1, 3 do
		local k = A.rang.Blatt:FindFirstChild("Podest" .. i)
		local pl = k.Platte
		zahlen ..= string.format("%s %s %s %s %s %s%s | ", pl:FindFirstChild("Name").Text, pl.Leistung.Wert.Text, pl.Leistung.Einheit.Text, pl.Wieviel1.Text, pl.Wieviel2.Text, if k.Bild:FindFirstChild("Siegerkrone", true) then "Krone" else "", if k:FindFirstChild("Du") then "Du" else "")
	end
	A.rangZu(true)
	M.lauf(0.1)
	pruefe("Rangkarten: Die Karten fliegen in der Folge 3 – 2 – 1 herein, zählen auf die richtigen Zahlen hoch, nur die eigene trägt „DU“", table.concat(folge) == "321" and string.find(zahlen, "19 Abschüsse 1 1.000", 1, true) ~= nil and string.find(zahlen, "18 Abschüsse 2 2.000 Du", 1, true) ~= nil and string.find(zahlen, "17 Abschüsse 3 3.000", 1, true) ~= nil and select(2, string.gsub(zahlen, "Du", "")) == 1, table.concat(folge, "-") .. "  " .. zahlen)
	Dienst:BindToRenderStep("Ehrung", 1, function() end)
	menue:Destroy()
	Leistung.stufe = stufe0
	AB.puppe = puppe0
	M.lauf(1.5)
	pruefe("Siegerehrung: Auch Bewegung und Skins haben die Sieger vergessen", #SL.liste == 0 and Regung.gerechnet == 0, #SL.liste .. " Skins, " .. Regung.gerechnet .. " Figuren")
end)() end

-- 11) Hüte (HutBau.luau): Bauplan, Sitz am Helm, freie Augen, Bewegung im Match und im Menü, Kosten, Davonfliegen
do
	local HUTNR: { number } = {}
	for i in holen("shared/ModellDaten").HUETE do table.insert(HUTNR, i) end
	for _, x in holen("shared/Kaufteile").TEILE do if x.art == "hut" and holen("shared/HutBau").plan(x.nr) then table.insert(HUTNR, x.nr) end end
	for _, x in holen("shared/Passmonat").TEILE do if x.art == "hut" then table.insert(HUTNR, x.nr) end end -- und die aus dem Blech-Pass
	table.sort(HUTNR)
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
	for _, i in HUTNR do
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
	pruefe("Hüte: alle " .. #MD.HUETE .. " haben einen eigenen Bauplan mit höchstens 14 Teilen", plan == "" and #MD.HUETE >= 27, plan)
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
	for _, i in HUTNR do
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
	for _, i in HUTNR do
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

-- 12) Auren am Rand anderer Module: Ihre Gelenke gehören nicht zur Figur (Regung), ihre Teile bleiben auf „Niedrig“ zu sehen (Leistung);
--     ein Riese trägt in der Ich-Sicht nichts vor der Kamera (SkinLeben)
do
	local SL = holen("client/SkinLeben")
	-- Eine Aura mit drei Gelenken, wie AuraBau.luau sie anhängt
	local function mitAura(f: any): any
		local o = M.inst("Folder", "AuraBild")
		for i = 1, 3 do
			local t, g = M.inst("Part", "AuraTeil"), M.inst("Motor6D", "AuraZug")
			t.Size, t.Material = V(0.3, 0.3, 0.3), M.Enum.Material.Glass
			t.CanCollide, t.CanQuery, t.CanTouch, t.Anchored = false, false, false, false
			g.Part0, g.Part1, g.Parent = f.PrimaryPart, t, t
			t.Parent = o
		end
		o.Parent = f
		return o
	end
	-- Eine Figur kommt stückweise an: Die Aura hängt schon, das linke Bein bekommt seine Gelenke erst eine halbe Sekunde später
	local BEIN = { "G_BeinL", "G_KnieL", "G_FussL" }
	local f = Bau.roboter({ name = "A", farbe = WAHL.farbe, akzent = WAHL.akzent, waffe = 6 })
	local spaet = {}
	for _, name in BEIN do
		local g = f:FindFirstChild(name, true)
		table.insert(spaet, { g, g.Parent })
		g.Parent = nil
	end
	mitAura(f)
	f:PivotTo(M.CFrame.new(V(0, 2.3, 0)))
	f.Parent = workspace
	M.lauf(0.5)
	local zuFrueh = Regung.von(f) ~= nil
	for _, s in spaet do s[1].Parent = s[2] end
	M.lauf(2)
	local r = Regung.von(f)
	local fehlt = ""
	for _, name in BEIN do
		if not r or not r.g[name] then fehlt ..= name .. " " end
	end
	pruefe("Regung: Gelenke der Aura zählen nicht als Gelenke der Figur – ein Bein, das nach ihr ankommt, bewegt sich trotzdem mit", not zuFrueh and r ~= nil and r.g.AuraZug == nil and fehlt == "",
		(if zuFrueh then "zu früh angemeldet, " else "") .. (if fehlt == "" then "alle Gelenke da" else "es fehlen: " .. fehlt))
	f:Destroy()

	-- „Niedrig“: Eine Seifenblase (Glas, kein Neon) fängt winzig an und wächst; eine Niete gleicher Größe fällt weg
	local stufe0 = Leistung.stufe
	Leistung.setze(1)
	local g = Bau.roboter({ name = "B", farbe = WAHL.farbe, akzent = WAHL.akzent, waffe = 6 })
	local blasen = mitAura(g)
	local niete = M.inst("Part", "Niete")
	niete.Size, niete.Material = V(0.3, 0.3, 0.3), M.Enum.Material.Metal
	niete.CanCollide, niete.CanQuery, niete.CanTouch, niete.Anchored = false, false, false, false
	niete.Parent = g
	g.Parent = workspace
	M.lauf(0.3)
	Leistung.setze(3)
	M.lauf(0.3)
	local zuSehen = 0
	for _, t in blasen:GetChildren() do
		if t.LocalTransparencyModifier ~= 1 then zuSehen += 1 end
	end
	pruefe("Grafik „Niedrig“: Kleine Teile einer Aura bleiben zu sehen, eine gleich kleine Niete nicht", zuSehen == 3 and niete.LocalTransparencyModifier == 1, zuSehen .. " von 3 Blasen, Niete " .. (if niete.LocalTransparencyModifier == 1 then "weg" else "da"))
	g:Destroy()
	Leistung.setze(1)
	Leistung.stufe = 3

	-- Klassik-Koloss (Radius 36 statt 22): Die Kamera sitzt im Kopf und ist weiter als 3 Studs von der Körpermitte weg
	local s = 36 / 22
	local riese = stelle({ name = "Riese", farbe = WAHL.farbe, akzent = WAHL.akzent, skin = 1, hut = 10, mass = s }, V(0, 2.3 * s, 0))
	ich.Character = riese
	local w = riese.PrimaryPart
	local function sicht(weg: any): (boolean, number) -- trägt er Muster oder bewegten Hut?
		cam.CFrame = M.CFrame.lookAt(w.Position + weg, w.Position + weg + V(0, -0.8, -0.6))
		M.lauf(1.5)
		local an = riese:FindFirstChild("SkinBild") ~= nil
		for _, x in SL.liste do
			if x.figur == riese and x.hutAn then an = true end
		end
		return an, weg.Magnitude
	end
	-- Roblox: Augen 1,5 + (Höhe der Wurzel − 2) / 2 über der Mitte, die Kamera einen halben Stud dahinter – hier schaut man schräg nach unten
	local hoch = 1.5 + (w.Size.Y - 2) / 2
	local innen, nah = sicht(V(0, hoch + 0.4, 0.3))
	local aussen, fern = sicht(V(0, hoch, 9))
	pruefe("Skins und Hüte: Auch ein Riese hat in der Ich-Sicht nichts vor der Kamera, von außen schon", not innen and aussen and nah > 3, string.format("Kamera %.2f Studs weg: %s, %.1f weg: %s", nah, if innen then "im Bild" else "frei", fern, if aussen then "zu sehen" else "fehlt"))
	ich.Character = nil
	riese:Destroy()
	M.lauf(0.5)
	Leistung.stufe = stufe0
end

if #M.fehler > 0 then
	schlecht += 1
	print("  ✗ Laufzeitfehler: " .. tostring(M.fehler[1]))
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(if schlecht == 0 then "Alle " .. gut .. " Roboter-Prüfungen bestanden" else "FEHLER bei den Robotern (" .. schlecht .. ")")
if schlecht > 0 then error("Roboter-Prüfung fehlgeschlagen") end
