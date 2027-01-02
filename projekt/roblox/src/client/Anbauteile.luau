--!strict
-- Anbauteile: gemeinsame Handgriffe für die eigenen Anbauten der Karten (Anbauhoehe, Anbautempel): Flecken, Flicken und Risse am Boden, Latten an Kisten, Haufen am Fuß der Wände.
-- Das Werkzeug h erklärt shared/Bildart.luau (Anbauzeug).
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))

local Weichfleck = require(script.Parent.Weichfleck)

local V = Vector3.new
local M = Enum.Material
local PI = math.pi

-- ---------- Was flach am Boden liegt ----------
-- Verschieden Gefärbtes übereinander braucht mindestens 0,03 Studs Abstand, sonst flimmert es aus der Ferne; darum liegt nie zweierlei an derselben Stelle
local OBEN = 0.04
export type Lage = {
	platz: (x: number, z: number, r: number, wand: boolean?) -> number?, -- nil = besetzt; sonst Oberkante der untersten Lage dort
	platte: (l: number, t: number, oben: number, x: number, z: number, w: number, f: Color3, mat: Enum.Material, stoff: string?) -> Part,
	scheibe: (d: number, oben: number, x: number, z: number, f: Color3, mat: Enum.Material) -> Part,
	viele: (saat: number, zahl: number, bis: number, tu: (x: number, z: number, i: number) -> ()) -> (),
}
local function lage(h: Bildart.Anbauzeug): Lage
	local da: { Vector3 } = {} -- X, Z = Ort, Y = Umkreis
	local flach: { { cf: CFrame, a: Vector3, b: Vector3, ha: number, hb: number, oben: number } } = {} -- Wege, Fugen, Striche; a, b = waagerechte Achsen, ha, hb = halbe Länge
	for _, t in h.karte:GetDescendants() do
		if not t:IsA("BasePart") or t.Transparency >= 1 or t.Name == "Boden" or t.Position.Y > 0.7 or t.Position.Y < -1 then continue end
		local g, u = t.Size, t.CFrame:VectorToObjectSpace(V(0, 1, 0))
		local oben = t.Position.Y + (math.abs(u.X) * g.X + math.abs(u.Y) * g.Y + math.abs(u.Z) * g.Z) / 2
		if oben < 0.005 then continue end
		local quer, laengs, ha, hb = V(1, 0, 0), V(0, 0, 1), g.X / 2, g.Z / 2
		if math.abs(u.X) > 0.7 then quer, laengs, ha, hb = V(0, 1, 0), V(0, 0, 1), g.Y / 2, g.Z / 2 elseif math.abs(u.Z) > 0.7 then quer, laengs, ha, hb = V(1, 0, 0), V(0, 1, 0), g.X / 2, g.Y / 2 end
		table.insert(flach, { cf = t.CFrame, a = quer, b = laengs, ha = ha, hb = hb, oben = oben })
	end
	return {
		platz = function(x: number, z: number, r: number, wand: boolean?): number?
			if not wand and (math.abs(x) > h.breite / 2 - r - 3 or math.abs(z) > h.tiefe / 2 - r - 3 or not h.frei(x, z, r)) then return nil end
			for _, o in da do
				if (o.X - x) ^ 2 + (o.Z - z) ^ 2 < (o.Y + r) ^ 2 then return nil end
			end
			local hoch = 0
			for _, k in flach do
				local o = k.cf:PointToObjectSpace(V(x, k.cf.Position.Y, z))
				local dx, dz = math.max(0, math.abs(o:Dot(k.a)) - k.ha), math.max(0, math.abs(o:Dot(k.b)) - k.hb)
				if dx * dx + dz * dz < r * r then hoch = math.max(hoch, k.oben) end
			end
			if hoch > 0.15 then return nil end
			if not wand then table.insert(da, V(x, r, z)) end
			return hoch + OBEN
		end,
		platte = function(l: number, t: number, oben: number, x: number, z: number, w: number, f: Color3, mat: Enum.Material, stoff: string?): Part
			return h.teil(V(l, 0.05, t), CFrame.new(x, oben - 0.025, z) * CFrame.Angles(0, w, 0), f, mat, nil, stoff)
		end,
		scheibe = function(d: number, oben: number, x: number, z: number, f: Color3, mat: Enum.Material): Part
			return h.teil(V(0.05, d, d), CFrame.new(x, oben - 0.025, z) * CFrame.Angles(0, 0, PI / 2), f, mat, Enum.PartType.Cylinder)
		end,
		viele = function(saat: number, zahl: number, bis: number, tu: (x: number, z: number, i: number) -> ())
			h.saat(saat)
			for i = 1, zahl do
				if h.platz() < bis or not h.weiter() then return end
				tu((h.z() - 0.5) * h.breite, (h.z() - 0.5) * h.tiefe, i)
			end
		end,
	}
end
-- Weicher, unregelmäßiger Fleck: Pfütze (spiegel), Moos, Staub. Kennt Roblox die weichen Formen nicht, drei Scheiben einer Farbe
local function fleck(h: Bildart.Anbauzeug, l: Lage, x: number, z: number, r: number, f: Color3, mat: Enum.Material, spiegel: number?)
	local oben = l.platz(x, z, r * 1.5)
	if not oben then return end
	if Weichfleck.geht() then
		Weichfleck.fleck(h, x, z, r * 1.15, f, if spiegel and spiegel > 0.1 then "nass" else "matt")
		return
	end
	local w = h.z() * 6
	for j = 1, 3 do
		local s = (if j % 2 == 0 then 1 else -1) * r * (0.16 + j * 0.2)
		local p = l.scheibe(r * (1.7 - j * 0.3), oben + j * 0.006, x + math.cos(w) * s, z + math.sin(w) * s + (h.z() - 0.5) * r * 0.5, f, mat)
		if spiegel then p.Reflectance = spiegel end
	end
end
-- Ausgebesserte Stelle: Rand, darin neuer Belag
local function flicken(h: Bildart.Anbauzeug, l: Lage, x: number, z: number, rand: Color3, f: Color3, mat: Enum.Material, stoff: string?)
	local a, t = 3.6 + h.z() * 5, 2.4 + h.z() * 2.6
	local w = math.floor(h.z() * 4) * PI / 2 + (h.z() - 0.5) * 0.1
	local oben = l.platz(x, z, a * 0.56)
	if not oben then return end
	l.platte(a + 0.34, t + 0.34, oben, x, z, w, rand, M.SmoothPlastic)
	l.platte(a, t, oben + 0.035, x, z, w, f, mat, stoff)
end
local function riss(h: Bildart.Anbauzeug, l: Lage, x: number, z: number, f: Color3)
	local w = h.z() * PI * 2
	local oben = l.platz(x, z, 5)
	if not oben then return end
	x, z = x - math.cos(w) * 4, z - math.sin(w) * 4
	for j = 1, 5 do
		local a = 1.2 + h.z() * 0.8
		local nx, nz = x + math.cos(w) * a, z + math.sin(w) * a
		l.platte(a + 0.08, 0.1 - j * 0.012, oben, (x + nx) / 2, (z + nz) / 2, -w, f, M.SmoothPlastic)
		x, z = nx, nz
		w += (h.z() - 0.5) * 1.1
	end
end

-- ---------- Kisten und Wandfüße ----------
-- Eckwinkel und Leisten statt nackter Kästen
local function kisten(h: Bildart.Anbauzeug, blech: Color3, latte: Color3, bis: number, duenn: number?)
	for nr, t in h.bloecke do
		if t.Name ~= "Kiste" or not t:IsA("Part") or t.Shape ~= Enum.PartType.Block or t.Size.Y < 1.2 or t.CFrame.UpVector.Y < 0.99 then continue end
		if h.platz() < bis or not h.weiter() then return end
		local holz = t.Material == M.WoodPlanks
		local f, mat = if holz then latte else blech, if holz then M.WoodPlanks else M.Metal
		local breit = if holz then 0.34 else 0.26
		local dick, flach = 0.128 + nr % 3 * 0.007, (duenn or 0.038) + nr % 3 * 0.007 -- Nachbarkisten ungleich dick, sonst lägen die Winkel in einer Ebene
		for i, s in h.seiten(t) do
			for _, q in { -1, 1 } do h.teil(V(breit, s.h - 0.06, dick), s.cf * CFrame.new(q * (s.b / 2 - breit / 2 + 0.06), 0, dick / 2), f, mat) end
			if h.stufe < 3 then continue end
			h.teil(V(s.b - 2 * breit, breit, flach), s.cf * CFrame.new(0, s.h / 2 - breit / 2 - 0.05, flach / 2), f:Lerp(Color3.new(), 0.12), mat)
			h.teil(V(s.b - 2 * breit, breit, flach), s.cf * CFrame.new(0, -s.h / 2 + breit / 2 + (if holz then 0.12 else 0.36), flach / 2), f:Lerp(Color3.new(), 0.2), mat)
			if holz and i % 2 == 1 and s.h > 2 then
				h.teil(V(math.sqrt((s.b - 0.6) ^ 2 + (s.h - 0.8) ^ 2), 0.3, 0.03), s.cf * CFrame.new(0, 0, 0.015) * CFrame.Angles(0, 0, math.atan2(s.h - 0.8, s.b - 0.6)), f:Lerp(Color3.new(1, 1, 1), 0.05), mat)
			end
		end
	end
end
-- Kleine Haufen am Fuß der Wände. legen bekommt den Ort, die Höhe des Bodens und eine laufende Nummer; art = Zufallszahl des ganzen Haufens
export type Legen = (p: Vector3, y: number, j: number, art: number, dreh: CFrame) -> ()
local function fuss(h: Bildart.Anbauzeug, je: number, zahl: number, bis: number, legen: Legen)
	local platten: { BasePart } = {}
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and not t.CanCollide and t.Transparency < 1 and t.Position.Y < 0.5 and t.Position.Y > -1 and t.Name ~= "Boden" and math.max(t.Size.X, t.Size.Y, t.Size.Z) > 0.3 then table.insert(platten, t) end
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
			local haufen = math.clamp(math.floor(s.b / je + 0.5), 1, 12)
			for i = 1, haufen do
				if h.platz() < bis or not h.weiter() then return end
				h.saat(9000 + nr * 97 + si * 13 + i * 7)
				local mitte = s.cf * CFrame.new(((i - 0.2 - h.z() * 0.6) / haufen - 0.5) * (s.b - 2), 0, 0)
				local art = h.z()
				for j = 1, zahl do
					local p = (mitte * CFrame.new((h.z() - 0.5) * 3.4, 0, 0.4 + h.z() * h.z() * 1.7)).Position
					if math.abs(p.X) > h.breite / 2 - 0.4 or math.abs(p.Z) > h.tiefe / 2 - 0.4 or not h.frei(p.X, p.Z, 0.3) or drunter(p.X, p.Z) then continue end
					local y = h.boden(p.X, p.Z)
					if y <= 0.12 then legen(V(p.X, 0, p.Z), y, j, art, s.cf.Rotation) end
				end
			end
		end
	end
end
local function brocken(h: Bildart.Anbauzeug, p: Vector3, y: number, f: Color3, mat: Enum.Material)
	local g = 0.18 + h.z() * h.z() * 0.26
	h.teil(V(g * 1.5, g, g * 1.1), CFrame.new(p.X, y + g * 0.3, p.Z) * CFrame.Angles(h.z() * 0.5, h.z() * 6, h.z() * 0.5), f, mat)
end
local function blatt(h: Bildart.Anbauzeug, p: Vector3, y: number, j: number, f: Color3)
	local g = 0.2 + h.z() * 0.26
	h.teil(V(g, 0.03, g * 0.7), CFrame.new(p.X, y + 0.03 + j * 0.007, p.Z) * CFrame.Angles(0, h.z() * 6, 0), f, M.Leather)
end
-- Grasbüschel: drei schräge Halme
local function bueschel(h: Bildart.Anbauzeug, x: number, y: number, z: number, f: Color3)
	for i = 1, 3 do
		local hoch = 0.24 + h.z() * 0.18
		h.teil(V(0.04, hoch, 0.09), CFrame.new(x + (i - 2) * 0.08, y + hoch * 0.42, z + (h.z() - 0.5) * 0.2) * CFrame.Angles((h.z() - 0.5) * 0.7, h.z() * 6, (i - 2) * 0.35), f:Lerp(Color3.new(), h.z() * 0.2), M.Grass)
	end
end
local function aus(h: Bildart.Anbauzeug, l: { Color3 }): Color3 return l[1 + math.floor(h.z() * #l) % #l] end

-- Karten mit eigenen Straßen und Wegen auf dem Boden: Alles Flache liegt 0,02 Studs höher. So hat die unterste Schicht (0,034) genug Abstand zum Boden und alle anderen behalten ihren zueinander
local function gehoben(h: Bildart.Anbauzeug): Bildart.Anbauzeug
	if h.stufe < 3 then return h end
	local n, teil = table.clone(h), h.teil
	n.teil = function(groesse: Vector3, cf: CFrame, farbe: Color3, stoff: Enum.Material, form: Enum.PartType?, variante: string?): Part
		return teil(groesse, if cf.Position.Y < 0.11 then cf + V(0, 0.02, 0) else cf, farbe, stoff, form, variante)
	end
	return n
end

-- Wandbilder bleiben frei: gibt eine Frage zurück, ob ein Brett dieser Größe an dieser Stelle vor einem Bild läge
local function vorBild(h: Bildart.Anbauzeug): (cf: CFrame, g: Vector3) -> boolean
	local bilder: { BasePart } = {}
	for _, t in h.karte:GetDescendants() do
		if t:IsA("BasePart") and t:GetAttribute("Graffiti") ~= nil then table.insert(bilder, t) end
	end
	return function(cf: CFrame, g: Vector3): boolean
		for _, b in bilder do
			local o = b.CFrame:PointToObjectSpace(cf.Position)
			local r, u = b.CFrame:VectorToObjectSpace(cf.RightVector), b.CFrame:VectorToObjectSpace(cf.UpVector)
			local dick = b.Size / 2
			local function weit(a: number, rr: number, uu: number, halb: number): boolean return math.abs(a) < halb + math.abs(rr) * g.X / 2 + math.abs(uu) * g.Y / 2 + 0.1 end
			if weit(o.X, r.X, u.X, math.max(dick.X, 0.5)) and weit(o.Y, r.Y, u.Y, math.max(dick.Y, 0.5)) and weit(o.Z, r.Z, u.Z, math.max(dick.Z, 0.5)) then return true end
		end
		return false
	end
end

return { vorBild = vorBild, gehoben = gehoben, lage = lage, fleck = fleck, flicken = flicken, riss = riss, kisten = kisten, fuss = fuss, brocken = brocken, blatt = blatt, bueschel = bueschel, aus = aus }
