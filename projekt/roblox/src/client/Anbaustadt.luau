--!strict
-- Anbaustadt: eigene Anbauten der Karten Großstadt und Werkhalle (Kantenschutz und Pfosten an Kisten, Planen, Sperrholz, Schutt, Laub, Pfützen). Anbau.luau ruft die
-- Funktion mit dem Namen der Karte auf, wenn ihr Bild einen Eintrag „anbau“ hat (Vorrat an Teilen je Stufe). Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug).
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))
local Weichfleck = require(script.Parent.Weichfleck)

local A = {} :: Bildart.Eigenbau

local c, V = Color3.fromRGB, Vector3.new
local M = Enum.Material
local PI = math.pi

type Art = {
	kante: Color3, latte: Color3, plane: { Color3 }, laub: { Color3 }, brocken: { Color3 }, -- Kantenschutz, Holzlatten, Planen, was am Boden liegt
	holz: string?, blech: string?, stein: string?, -- Stoffe
}

-- Kisten: Eckwinkel und Latten statt nackter Kästen, auf manchen liegt eine Plane
local function kisten(h: Bildart.Anbauzeug, a: Art, bis: number)
	local pressen: { Vector3 } = {} -- Pressen und Förderbänder haben schon eigene Rahmen
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and (t.Name == "Pressenrahmen" or t.Name == "Bandkante") then table.insert(pressen, t.Position) end
	end
	for nr, t in h.bloecke do
		if t.Name ~= "Kiste" or not t:IsA("Part") or t.Shape ~= Enum.PartType.Block or t.Size.Y < 1.2 or t.CFrame.UpVector.Y < 0.99 then continue end
		local presse = false
		for _, p in pressen do
			local o = t.CFrame:PointToObjectSpace(p)
			if math.abs(o.X) < t.Size.X / 2 + 1 and math.abs(o.Z) < t.Size.Z / 2 + 1 then presse = true end
		end
		if presse then continue end
		if h.platz() < bis or not h.weiter() then return end
		h.saat(300 + nr * 17)
		local holz = t.Material == M.WoodPlanks
		local f = if holz then a.latte else a.kante
		local mat = if holz then M.WoodPlanks else M.Metal
		local breit = if holz then 0.34 else 0.26
		local voll = h.stufe >= 3
		local dick = 0.108 + nr % 3 * 0.007 -- Nachbarkisten bekommen ungleich dicke Winkel, sonst lägen sie in einer Ebene
		local flach = 0.038 + nr % 3 * 0.007
		for i, s in h.seiten(t) do
			local y = s.h / 2
			for _, q in { -1, 1 } do h.teil(V(breit, s.h - 0.06, dick), s.cf * CFrame.new(q * (s.b / 2 - breit / 2 + 0.046), 0, dick / 2), f, mat) end
			if not voll then continue end
			h.teil(V(s.b - 2 * breit, breit, flach), s.cf * CFrame.new(0, y - breit / 2 - 0.05, flach / 2), f:Lerp(Color3.new(), 0.12), mat)
			h.teil(V(s.b - 2 * breit, breit, flach), s.cf * CFrame.new(0, -y + breit / 2 + 0.12, flach / 2), f:Lerp(Color3.new(), 0.2), mat)
			if holz and i % 2 == 1 then
				local l = math.sqrt((s.b - 0.6) ^ 2 + (s.h - 0.8) ^ 2)
				if s.h > 2 then h.teil(V(l, 0.3, 0.03), s.cf * CFrame.new(0, 0, 0.015) * CFrame.Angles(0, 0, math.atan2(s.h - 0.8, s.b - 0.6)), f:Lerp(Color3.new(1, 1, 1), 0.05), mat) end
			end
		end
		-- Plane über einer Kante, unten ungleich lang
		if voll and h.z() < 0.3 and t.Size.Y > 2.4 then
			local s = h.seiten(t)[1 + math.floor(h.z() * 4) % 4]
			local p: Color3 = a.plane[1 + math.floor(h.z() * #a.plane) % #a.plane]
			local n = 3
			for i = 1, n do
				local l = s.h * (0.42 + h.z() * 0.26)
				local bb = (s.b * 0.72) / n
				h.teil(V(bb + 0.02, l, 0.06), s.cf * CFrame.new((i - 2) * bb, s.h / 2 - l / 2 + 0.04, 0.13 + (i % 2) * 0.03) * CFrame.Angles((i % 2) * 0.02, 0, 0), p:Lerp(Color3.new(), (i % 2) * 0.12), M.Leather)
			end
		end
	end
end

-- Am Fuß der Mauern: Schutt in kleinen Haufen, Laub, vergessene Bretter
local function fuss(h: Bildart.Anbauzeug, a: Art, bis: number)
	local platten: { BasePart } = {} -- was sonst noch flach am Boden liegt (Pressen, Gleise …): Darunter wäre nichts zu sehen
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and not t.CanCollide and t.Transparency < 1 and t.Position.Y < 0.5 and t.Position.Y > -1 and t.Name ~= "Boden" and math.max(t.Size.X, t.Size.Y, t.Size.Z) > 1.5 then table.insert(platten, t) end
	end
	local function drunter(x: number, z: number): boolean
		for _, t in platten do
			local o = t.CFrame:PointToObjectSpace(V(x, t.Position.Y, z))
			if math.abs(o.X) < t.Size.X / 2 + 0.3 and math.abs(o.Y) < t.Size.Y / 2 + 0.3 and math.abs(o.Z) < t.Size.Z / 2 + 0.3 then return true end
		end
		return false
	end
	for nr, t in h.bloecke do
		if (t.Name ~= "Wand" and t.Name ~= "Mauer") or t.Size.Y < 5 or t.CFrame.UpVector.Y < 0.99 then continue end
		for si, s in h.seiten(t) do
			if s.b < 4 then continue end
			local haufen = math.clamp(math.floor(s.b / 16 + 0.5), 1, 5)
			for i = 1, haufen do
				if h.platz() < bis or not h.weiter() then return end
				h.saat(9000 + nr * 97 + si * 13 + i * 7)
				local v = ((i - 0.2 - h.z() * 0.6) / haufen - 0.5) * (s.b - 2)
				local fuss = s.cf * CFrame.new(v, 0, 0)
				local wahl = h.z()
				local function liegt(q: number, tief: number): (Vector3?, number)
					local p = (fuss * CFrame.new(q, 0, tief)).Position
					if math.abs(p.X) > h.breite / 2 - 0.4 or math.abs(p.Z) > h.tiefe / 2 - 0.4 or not h.frei(p.X, p.Z, 0.3) or drunter(p.X, p.Z) then return nil, 0 end
					local y = h.boden(p.X, p.Z)
					if y > 0.12 then return nil, 0 end
					return V(p.X, 0, p.Z), y
				end
				if wahl < 0.5 then
					for _ = 1, 3 + math.floor(h.z() * 4) do -- Brocken
						local p, y = liegt((h.z() - 0.5) * 2.6, 0.45 + h.z() * h.z() * 1.8)
						local g = 0.18 + h.z() * h.z() * 0.24
						if p then
							h.teil(V(g * 1.5, math.min(0.5, g), g * 1.1), CFrame.new(p.X, y + math.min(0.5, g) * 0.32, p.Z) * CFrame.Angles(h.z() * 0.5, h.z() * 6, h.z() * 0.5), a.brocken[1 + math.floor(h.z() * #a.brocken) % #a.brocken], M.Concrete)
						end
					end
				elseif wahl < 0.82 then
					for j = 1, 5 + math.floor(h.z() * 4) do -- Laub und Papier: flach am Boden
						local p, y = liegt((h.z() - 0.5) * 4, 0.35 + h.z() * 1.8)
						local g = 0.2 + h.z() * 0.26
						if p then h.teil(V(g, 0.03, g * 0.7), CFrame.new(p.X, y + 0.03 + j * 0.007, p.Z) * CFrame.Angles(0, h.z() * 6, 0), a.laub[1 + math.floor(h.z() * #a.laub) % #a.laub], M.Leather) end
					end
				else
					for j = 1, 2 do -- Bretter
						local p, y = liegt((h.z() - 0.5) * 1.6, 0.7 + j * 0.42)
						if p then h.teil(V(2.2 + h.z() * 1.4, 0.12, 0.42), CFrame.new(p.X, y + 0.07 + j * 0.03, p.Z) * s.cf.Rotation * CFrame.Angles(0, (h.z() - 0.5) * 0.5, 0), a.latte:Lerp(Color3.new(), h.z() * 0.25), M.WoodPlanks, nil, a.holz) end
					end
				end
			end
		end
	end
end

-- Der Belag auf freien Flächen: Pfützen, geflickte Stellen, Risse, Gullys, nasse Streifen am Fuß der Außenmauer, abgefahrene Parkstriche. Was verschieden gefärbt übereinander
-- liegt, hat mindestens 0,03 Studs Abstand, sonst flimmert es aus der Ferne; darum liegt auch nie zweierlei an derselben Stelle
type Belag = { flick: { Color3 }, fuge: Color3, riss: Color3, nass: Color3, fleck: Color3, strich: Color3, mat: Enum.Material, stoff: string, pfuetzen: number, flicken: number, risse: number, plaetze: number }
local OBEN = 0.04 -- so hoch liegt die unterste Lage über dem Boden
local function belag(h: Bildart.Anbauzeug, b: Belag, bis: number)
	local da: { Vector3 } = {} -- X, Z = Ort, Y = Umkreis
	-- alles Flache der Karte: Wege, Fugen, Striche, Kanaldeckel. a, b = die beiden waagerechten Achsen des Teils, ha, hb = seine halbe Länge dort
	local flach: { { cf: CFrame, a: Vector3, b: Vector3, ha: number, hb: number, oben: number } } = {}
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Transparency >= 1 or t.Name == "Boden" or t.Position.Y > 0.7 or t.Position.Y < -1 then continue end
		local g, u = t.Size, t.CFrame:VectorToObjectSpace(V(0, 1, 0))
		local hoch = (math.abs(u.X) * g.X + math.abs(u.Y) * g.Y + math.abs(u.Z) * g.Z) / 2
		local oben = t.Position.Y + hoch
		if oben < 0.005 then continue end
		local quer, laengs, ha, hb = V(1, 0, 0), V(0, 0, 1), g.X / 2, g.Z / 2
		if math.abs(u.X) > 0.7 then quer, laengs, ha, hb = V(0, 1, 0), V(0, 0, 1), g.Y / 2, g.Z / 2 elseif math.abs(u.Z) > 0.7 then quer, laengs, ha, hb = V(1, 0, 0), V(0, 1, 0), g.X / 2, g.Y / 2 end
		table.insert(flach, { cf = t.CFrame, a = quer, b = laengs, ha = ha, hb = hb, oben = oben })
	end
	-- nil: kein Platz; sonst die höchste Stelle darunter (ein Weg liegt etwas höher als der Boden)
	local function platz(x: number, z: number, r: number, wand: boolean?): number?
		if not wand and (math.abs(x) > h.breite / 2 - r - 3 or math.abs(z) > h.tiefe / 2 - r - 3 or not h.frei(x, z, r)) then return nil end
		for _, o in da do
			if (o.X - x) ^ 2 + (o.Z - z) ^ 2 < (o.Y + r) ^ 2 then return nil end
		end
		local hoch = 0
		for _, k in flach do -- auch schmale Fugen und Striche zählen: Was darunter läge, sähe man nicht
			local o = k.cf:PointToObjectSpace(V(x, k.cf.Position.Y, z))
			local dx, dz = math.max(0, math.abs(o:Dot(k.a)) - k.ha), math.max(0, math.abs(o:Dot(k.b)) - k.hb)
			if dx * dx + dz * dz < r * r then hoch = math.max(hoch, k.oben) end
		end
		if hoch > 0.15 then return nil end
		if not wand then table.insert(da, V(x, r, z)) end
		return hoch + OBEN
	end
	local function platte(l: number, t: number, oben: number, x: number, z: number, w: number, f: Color3, mat: Enum.Material, stoff: string?): Part
		return h.teil(V(l, 0.05, t), CFrame.new(x, oben - 0.025, z) * CFrame.Angles(0, w, 0), f, mat, nil, stoff)
	end
	h.saat(40000)
	for i = 1, b.pfuetzen do -- weiche, unregelmäßige Lachen (Weichfleck.luau)
		if h.platz() < bis or not h.weiter() then return end
		local x, z, r = (h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe, 1.8 + h.z() * 2.2
		local w = h.z() * 6
		local oben = platz(x, z, r * 1.5)
		if not oben then continue end
		if Weichfleck.geht() then
			Weichfleck.fleck(h, x, z, r * 1.15, b.nass, "nass")
			continue
		end
		for j = 1, 4 do
			local d, s = r * (1.7 - j * 0.24), (if j % 2 == 0 then 1 else -1) * r * (0.18 + j * 0.17)
			local p = h.teil(V(0.05, d, d), CFrame.new(x + math.cos(w) * s, oben - 0.025 + j * 0.006, z + math.sin(w) * s + (h.z() - 0.5) * r * 0.5) * CFrame.Angles(0, 0, PI / 2), b.nass, M.SmoothPlastic, Enum.PartType.Cylinder)
			p.Reflectance = 0.16
		end
	end
	h.saat(41000)
	for i = 1, b.plaetze do -- Stellplätze: Striche, halb weggefahren
		if h.platz() < bis or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe
		local w = math.floor(h.z() * 4) * PI / 2
		local oben = platz(x, z, 6.5)
		if not oben then continue end
		for j = -1, 1 do
			local l = 5.4 + h.z() * 2
			local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, j * 3.7)
			platte(l * 0.6, 0.26, oben, (cf * CFrame.new(-l * 0.2, 0, 0)).Position.X, (cf * CFrame.new(-l * 0.2, 0, 0)).Position.Z, w, b.strich, M.SmoothPlastic)
			platte(l * 0.24, 0.24, oben, (cf * CFrame.new(l * 0.32, 0, 0)).Position.X, (cf * CFrame.new(l * 0.32, 0, 0)).Position.Z, w, b.strich:Lerp(b.flick[1], 0.45), M.SmoothPlastic)
		end
	end
	h.saat(42000)
	for i = 1, b.flicken do -- aufgegraben und wieder zugegossen: Rand aus Bitumen, darin der neue Belag
		if h.platz() < bis or not h.weiter() then return end
		local x, z, l, t = (h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe, 4 + h.z() * 7, 2.2 + h.z() * 3
		local w = math.floor(h.z() * 4) * PI / 2 + (h.z() - 0.5) * 0.12
		local oben = platz(x, z, l * 0.56)
		if not oben then continue end
		platte(l + 0.34, t + 0.34, oben, x, z, w, b.fuge, M.SmoothPlastic)
		platte(l, t, oben + 0.035, x, z, w, b.flick[1 + i % #b.flick], b.mat, b.stoff)
	end
	h.saat(43000)
	for i = 1, b.risse do -- ein gezackter Riss mit kurzen Ästen, daneben manchmal ein alter Ölfleck
		if h.platz() < bis or not h.weiter() then return end
		local x, z = (h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe
		local w = h.z() * PI * 2
		local oben = platz(x, z, 5)
		if not oben then continue end
		x, z = x - math.cos(w) * 4, z - math.sin(w) * 4
		for j = 1, 5 do
			local l = 1.2 + h.z() * 0.8
			local nx, nz = x + math.cos(w) * l, z + math.sin(w) * l
			platte(l + 0.08, 0.1 - j * 0.012, oben, (x + nx) / 2, (z + nz) / 2, -w, b.riss, M.SmoothPlastic)
			if j == 2 then -- nur ein Ast: Zwei am Ende sähen aus wie ein Pfeil
				local q, k = w + (if h.z() < 0.5 then 0.9 else -0.9), 0.7 + h.z() * 0.8
				platte(k, 0.05, oben, nx + math.cos(q) * k / 2, nz + math.sin(q) * k / 2, -q, b.riss, M.SmoothPlastic)
			end
			x, z = nx, nz
			w += (h.z() - 0.5) * 1.1
		end
	end
	h.saat(44000)
	for i = 1, b.risse do -- Flecken: ausgelaufenes Öl, im Belag eingezogen
		if h.platz() < bis or not h.weiter() then return end
		local x, z, d = (h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe, 1.4 + h.z() * 2.6
		local oben = platz(x, z, d * 0.6)
		if oben and Weichfleck.geht() then
			Weichfleck.fleck(h, x, z, d * (0.66 + h.z() * 0.08), b.fleck, "matt", 1.2)
		elseif oben then
			local p = h.teil(V(0.05, d, d * 0.86), CFrame.new(x, oben - 0.025, z) * CFrame.Angles(0, h.z() * 6, PI / 2), b.fleck, b.mat, Enum.PartType.Cylinder)
			p.Transparency = 0.45
		end
	end
	-- Am Fuß der Außenmauer steht das Wasser: ungleich breite nasse Streifen
	h.saat(45000)
	for _, s in { -1, 1 } do
		for i = 1, math.floor(h.breite / 13) do
			if h.platz() < bis or not h.weiter() then return end
			local l, t = 4 + h.z() * 7, 0.7 + h.z() * 1.1
			local x, z = -h.breite / 2 + (i - 0.5) * 13 + (h.z() - 0.5) * 2, s * (h.tiefe / 2 - 0.5 - t / 2)
			local gut = h.frei(x, z - s * 0.8, 0.8) and h.frei(x - l / 3, z - s * 0.8, 0.8) and h.frei(x + l / 3, z - s * 0.8, 0.8)
			local hoch = 0
			for _, q in { -0.4, -0.2, 0, 0.2, 0.4 } do
				local y = platz(x + q * l, z, t / 2, true)
				if y then hoch = math.max(hoch, y) else gut = false end
			end
			if gut then platte(l, t, hoch, x, z, 0, b.fleck, b.mat, b.stoff) end
		end
	end
end

A["Großstadt"] = function(h: Bildart.Anbauzeug)
	local a: Art = {
		kante = c(86, 90, 90), latte = c(124, 100, 76), plane = { c(86, 98, 90), c(98, 104, 112), c(120, 104, 82) }, laub = { c(124, 92, 52), c(110, 78, 46), c(136, 112, 66), c(142, 140, 130) },
		brocken = { c(126, 122, 112), c(128, 88, 70), c(108, 106, 100) }, holz = "BD_Kistenholz",
	}
	-- Deckenlampen der vier offenen Hallen: Blechwanne mit einer Röhre (das Licht dazu steht in BildStadt.luau: strahler)
	for _, o in { V(100.3, 0, -63.3), V(-100.3, 0, 63.3), V(-41.4, 0, -19.2), V(41.4, 0, 19.2) } do
		h.teil(V(4.2, 0.2, 0.7), CFrame.new(o.X, 8.15, o.Z), c(92, 90, 86), M.Metal)
		h.teil(V(3.8, 0.12, 0.3), CFrame.new(o.X, 8.01, o.Z), c(255, 206, 146), M.Neon)
	end
	if h.stufe >= 3 then
		belag(h, { flick = { c(92, 91, 88), c(122, 119, 112), c(82, 82, 81) }, fuge = c(58, 58, 57), riss = c(70, 69, 67), nass = c(66, 69, 73), fleck = c(80, 79, 77), strich = c(146, 141, 126), mat = M.Asphalt, stoff = "BD_Asphalt",
			pfuetzen = 70, flicken = 60, risse = 50, plaetze = 26 }, 560)
	end
	-- Kleines Regenblech über den Torlampen, hinter denen ein Lüftungsgitter gleich hoch endet
	local gitter: { BasePart } = {}
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and t.Name == "Lueftung" then table.insert(gitter, t) end
	end
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Name ~= "Fassade" or t.Material ~= M.Neon or t.Size.Y > 0.3 or t.CFrame.UpVector.Y < 0.99 then continue end
		for _, g in gitter do
			if (g.Position - t.Position).Magnitude < 2.5 and math.abs(g.Position.Y + g.Size.Y / 2 - t.Position.Y - t.Size.Y / 2) < 0.01 and h.platz() > 340 then
				h.teil(V(t.Size.X + 0.2, 0.05, t.Size.Z - 0.02), t.CFrame * CFrame.new(0, t.Size.Y / 2 + 0.025, -0.01), a.kante, M.Metal)
				break
			end
		end
	end
	kisten(h, a, if h.stufe >= 3 then 330 else 10)
	if h.stufe >= 3 then fuss(h, a, 8) end
end

A.Werkhalle = function(h: Bildart.Anbauzeug)
	local a: Art = {
		kante = c(104, 94, 80), latte = c(130, 104, 76), plane = { c(120, 108, 86), c(82, 96, 88), c(128, 84, 62) }, laub = { c(132, 124, 106), c(112, 104, 90), c(96, 84, 70) },
		brocken = { c(126, 82, 62), c(116, 76, 60), c(124, 118, 106) }, holz = "BD_Kistenholz",
	}
	if h.stufe >= 3 then
		belag(h, { flick = { c(112, 106, 96), c(136, 128, 116), c(104, 98, 90) }, fuge = c(84, 80, 74), riss = c(80, 75, 69), nass = c(82, 77, 70), fleck = c(90, 84, 76), strich = c(152, 128, 78), mat = M.Concrete, stoff = "BD_BetonFleck",
			pfuetzen = 14, flicken = 34, risse = 34, plaetze = 10 }, 460)
	end
	kisten(h, a, if h.stufe >= 3 then 240 else 10)
	if h.stufe >= 3 then fuss(h, a, 8) end
end

return A
