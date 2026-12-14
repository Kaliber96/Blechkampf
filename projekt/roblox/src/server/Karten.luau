-- Baut eine Karte aus den Maßen von Blechduell (Rechtecke mit Unter- und Oberkante) und stellt das Licht der Welt ein.
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)

local K = {}
K.aktuell = nil :: any
K.ordner = nil :: Model?

-- Baustoffe je Welt: Boden, Wand, Kiste
local STOFF: { [string]: { Enum.Material } } = {
	hall = { Enum.Material.DiamondPlate, Enum.Material.Metal, Enum.Material.WoodPlanks },
	neon = { Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Metal },
	temple = { Enum.Material.Cobblestone, Enum.Material.Sandstone, Enum.Material.Limestone },
	moon = { Enum.Material.Slate, Enum.Material.Metal, Enum.Material.Metal },
	ice = { Enum.Material.Glacier, Enum.Material.Ice, Enum.Material.WoodPlanks },
	desert = { Enum.Material.Sand, Enum.Material.Sandstone, Enum.Material.WoodPlanks },
	lava = { Enum.Material.Basalt, Enum.Material.Rock, Enum.Material.Metal },
	port = { Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.Metal },
	sakura = { Enum.Material.Grass, Enum.Material.Wood, Enum.Material.WoodPlanks },
	cave = { Enum.Material.Rock, Enum.Material.Slate, Enum.Material.WoodPlanks },
	roof = { Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.WoodPlanks },
	zmb = { Enum.Material.Concrete, Enum.Material.CorrodedMetal, Enum.Material.WoodPlanks },
}

local function block(eltern: Instance, name: string, size: Vector3, pos: Vector3, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = farbe
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = eltern
	return p
end

-- Liste für Strahlen, die nur die Karte treffen sollen
function K.nurKarte(): { Instance }
	return if K.ordner then { K.ordner :: Instance } else {}
end

function K.abbauen()
	if K.ordner then
		K.ordner:Destroy()
		K.ordner = nil
	end
	K.aktuell = nil
end

local function licht(th: any)
	local hemi = Bau.farbe(th.hemi[1])
	Lighting.ClockTime = if th.night then 0 else 14
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = if th.night then 1.2 else 2.4
	Lighting.Ambient = hemi:Lerp(Color3.new(0, 0, 0), if th.night then 0.35 else 0.5)
	Lighting.OutdoorAmbient = hemi:Lerp(Color3.new(0, 0, 0), if th.night then 0.3 else 0.45)
	Lighting.ColorShift_Top = Bau.farbe(th.sun[1])
	Lighting.FogColor = Bau.farbe(th.fog)
	Lighting.FogStart = th.fn[1] * 8
	Lighting.FogEnd = th.fn[2] * 10
	Lighting.ExposureCompensation = if th.night then 0.35 else 0
	local at: Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	at.Parent = Lighting
	at.Density = 0.28
	at.Offset = 0.1
	at.Color = Bau.farbe(th.sky[2])
	at.Decay = Bau.farbe(th.fog)
	at.Glare = 0
	at.Haze = if th.night then 1.2 else 0.6
end

-- Karte Nr. nr (1 … #D.KARTEN) aufbauen
function K.bauen(nr: number)
	K.abbauen()
	local m = D.KARTEN[nr] or D.KARTEN[1]
	local th = D.WELTEN[m.th] or D.WELTEN.hall
	local st = STOFF[m.th] or STOFF.hall
	local ord = Instance.new("Model")
	ord.Name = "Karte"
	local W, H = m.w, m.h
	local fc, wc = th.fc, th.wc

	block(ord, "Boden", Vector3.new(W + 60, 4, H + 60), Vector3.new(0, -2, 0), Bau.farbe(fc[1]), st[1])
	-- Leuchtstreifen am Rand und in der Mitte (Akzentfarbe der Welt)
	local akz = Bau.farbe(fc[3])
	for _, z in { -H / 2 + 0.5, 0, H / 2 - 0.5 } do
		local s = block(ord, "Streifen", Vector3.new(W, 0.1, 0.5), Vector3.new(0, 0.03, z), akz, Enum.Material.Neon)
		s.CanCollide = false
		s.CanQuery = false
	end
	-- Außenmauer und unsichtbare Sperre darüber (niemand springt hinaus)
	local mauer = Bau.farbe(wc[1]):Lerp(Color3.new(0, 0, 0), 0.25)
	for _, r in { { 0, -H / 2 - 1.5, W + 6, 3 }, { 0, H / 2 + 1.5, W + 6, 3 }, { -W / 2 - 1.5, 0, 3, H }, { W / 2 + 1.5, 0, 3, H } } do
		block(ord, "Mauer", Vector3.new(r[3], 14, r[4]), Vector3.new(r[1], 7, r[2]), mauer, st[2])
		local sp = block(ord, "Sperre", Vector3.new(r[3], 60, r[4]), Vector3.new(r[1], 44, r[2]), mauer, Enum.Material.SmoothPlastic)
		sp.Transparency = 1
		sp.CanQuery = false
	end
	for i, p in m.parts do
		local h0, h1 = p[5], p[6]
		local hoch = h1 - h0
		if hoch > 0.05 and p[3] > 0.05 and p[4] > 0.05 then
			local kiste = h1 <= 4.8 and h0 == 0
			local turm = h1 >= 14
			local farbe = if kiste then Bau.farbe(wc[3]):Lerp(Color3.fromRGB(120, 84, 48), 0.55) elseif turm then Bau.farbe(wc[1]):Lerp(Color3.new(0, 0, 0), 0.15) else Bau.farbe(wc[(i % 2) + 1])
			local b = block(ord, if kiste then "Kiste" else "Wand", Vector3.new(p[3], hoch, p[4]),
				Vector3.new(p[1] + p[3] / 2 - W / 2, (h0 + h1) / 2, p[2] + p[4] / 2 - H / 2), farbe, if kiste then st[3] else st[2])
			if not kiste and h0 == 0 and hoch > 6 then
				-- Leuchtkante oben auf jeder Wand
				local k = block(ord, "Kante", Vector3.new(p[3] + 0.1, 0.25, p[4] + 0.1), b.Position + Vector3.new(0, hoch / 2 + 0.12, 0), akz, Enum.Material.Neon)
				k.CanCollide = false
				k.CanQuery = false
			end
		end
	end
	-- Lampen, damit Nachtkarten spielbar hell sind
	local nx, nz = math.max(2, math.floor(W / 45)), math.max(2, math.floor(H / 45))
	for ix = 1, nx do
		for iz = 1, nz do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new((ix - 0.5) / nx * W - W / 2, 20, (iz - 0.5) / nz * H - H / 2)
			a.Parent = ord:FindFirstChild("Boden")
			local l = Instance.new("PointLight")
			l.Range = 60
			l.Brightness = if th.night then 1.1 else 0.3
			l.Color = Bau.farbe(th.sun[1])
			l.Shadows = false
			l.Parent = a
		end
	end
	licht(th)
	ord.Parent = workspace
	K.ordner = ord
	K.aktuell = m
	return m
end

-- Liegt der Punkt (Kartenmitte = 0/0) frei? rand = Abstand zu Wänden in Studs
function K.frei(x: number, z: number, rand: number): boolean
	local m = K.aktuell
	if not m then return false end
	local px, pz = x + m.w / 2, z + m.h / 2
	if px < rand or pz < rand or px > m.w - rand or pz > m.h - rand then return false end
	for _, p in m.parts do
		if p[5] < 6 and px > p[1] - rand and px < p[1] + p[3] + rand and pz > p[2] - rand and pz < p[2] + p[4] + rand then return false end
	end
	return true
end

-- Startpunkt: frei und möglichst weit weg von den Punkten in „meiden“. seite: 0 links, 1 rechts, nil überall
function K.startpunkt(seite: number?, meiden: { Vector3 }?): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	local best, wert = nil, -1
	for _ = 1, 40 do
		local fx = if seite == 0 then math.random() * 0.26 + 0.03 elseif seite == 1 then 0.71 + math.random() * 0.26 else 0.04 + math.random() * 0.92
		local x, z = fx * m.w - m.w / 2, (0.05 + math.random() * 0.9) * m.h - m.h / 2
		if K.frei(x, z, 3) then
			local d = 1e9
			for _, v in meiden or {} do
				d = math.min(d, (Vector3.new(x, 0, z) - Vector3.new(v.X, 0, v.Z)).Magnitude)
			end
			d = math.min(d, 90)
			if d > wert then
				best, wert = Vector3.new(x, 3.2, z), d
			end
		end
	end
	return best or Vector3.new(0, 3.2, 0)
end

-- Punkt am Kartenrand (Zombies kommen von außen)
function K.randpunkt(): Vector3
	local m = K.aktuell
	if not m then return Vector3.new(0, 4, 0) end
	for _ = 1, 30 do
		local t = math.random()
		local s = math.random(1, 4)
		local x = if s == 1 then 3 elseif s == 2 then m.w - 3 else t * (m.w - 6) + 3
		local z = if s == 3 then 3 elseif s == 4 then m.h - 3 else t * (m.h - 6) + 3
		if K.frei(x - m.w / 2, z - m.h / 2, 2.5) then return Vector3.new(x - m.w / 2, 3.4, z - m.h / 2) end
	end
	return K.startpunkt()
end

return K
