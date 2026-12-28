--!strict
-- Wie die Räume der Karte „Sperrwerk“ aussehen: Farben und Stoffe je Raum, Türen, Zäune, Geländer und die Einrichtung. server/ZmBau.luau ruft alles auf.
-- Die Einrichtung stellt nichts vor Türen, Einstiege oder Kaufplätze: Was dort hineinragte, fällt weg und steht in ZR.verworfen (die Prüfung zmkarte wird dann rot).
local RS = game:GetService("ReplicatedStorage")
local ZK = require(RS.Shared.ZmKarte)

local ZR = {}
local c = Color3.fromRGB
local V = Vector3.new
local M = Enum.Material

export type Stil = {
	boden: Color3, bodenStoff: Enum.Material, bodenBild: string?, wand: Color3, wandStoff: Enum.Material, wandBild: string?, decke: Color3, deckeStoff: Enum.Material,
	sockel: Color3?, sockelStoff: Enum.Material, sockelHoch: number, licht: Color3, hell: number, weit: number, kante: Color3,
}
-- Kurzform: Boden, Wand (je Farbe, Stoff, Bild), Decke, Sockel, Licht
local BF, BW, BL, ZI, DI, RI = "BD_BetonFleck", "BD_Beton", "BD_Blech", "BD_Ziegel", "BD_Diele", "BD_Riffel"
local WARM, KALT, NEUTRAL, GRUEN, ROT, BLAU, GELB = c(255, 220, 172), c(208, 230, 255), c(255, 242, 220), c(206, 255, 214), c(255, 190, 150), c(150, 200, 255), c(255, 224, 140)
local function s(boden: Color3, bs: Enum.Material, bb: string?, wand: Color3, ws: Enum.Material, wb: string?, decke: Color3, sockel: Color3?, licht: Color3, hell: number?): Stil
	-- Die Stoffe mit Bildern sind dunkler als die eingebauten: Böden, Wände und Decken darum etwas heller, sonst säße man im Finstern.
	-- Die Lampen (hell, weit) sind mit Absicht schwach: In Roblox scheinen sie durch Decken und Wände, bis zu 18 addieren sich. Mit 2,0 und 44 war in Studio alles weiß.
	local function heller(f: Color3, mal: number): Color3 return Color3.new(math.min(0.93, f.R * mal), math.min(0.93, f.G * mal), math.min(0.93, f.B * mal)) end
	return {
		boden = heller(boden, if bs == M.DiamondPlate then 1.5 else 1.35), bodenStoff = bs, bodenBild = bb, wand = heller(wand, 1.15), wandStoff = ws, wandBild = wb, decke = heller(decke, 1.25), deckeStoff = M.Concrete,
		sockel = sockel, sockelStoff = M.SmoothPlastic, sockelHoch = 3.6, licht = licht, hell = (hell or 1.5) * 0.3, weit = 34, kante = c(214, 178, 70),
	}
end
local STIL: { [string]: Stil } = {
	halle = s(c(150, 148, 142), M.Concrete, BF, c(186, 180, 166), M.Concrete, BW, c(120, 120, 118), c(74, 96, 104), NEUTRAL),
	umkl = s(c(140, 150, 152), M.Concrete, BF, c(178, 190, 188), M.Concrete, BW, c(130, 134, 134), c(66, 122, 124), KALT),
	pforte = s(c(126, 124, 120), M.Concrete, BF, c(168, 122, 98), M.Brick, ZI, c(116, 112, 106), nil, WARM),
	kantine = s(c(170, 150, 124), M.WoodPlanks, DI, c(212, 196, 158), M.Concrete, BW, c(150, 144, 132), c(166, 92, 58), WARM),
	giess = s(c(104, 100, 96), M.DiamondPlate, RI, c(134, 104, 88), M.Brick, ZI, c(74, 70, 68), nil, ROT, 2),
	kraft = s(c(132, 138, 142), M.DiamondPlate, RI, c(142, 158, 150), M.Metal, BL, c(92, 98, 98), c(196, 160, 54), GELB),
	kohle = s(c(104, 100, 96), M.Concrete, BF, c(150, 142, 132), M.Concrete, BW, c(96, 92, 88), c(112, 78, 52), WARM, 2),
	hof = s(c(118, 116, 110), M.Concrete, BF, c(150, 112, 92), M.Brick, ZI, c(100, 100, 100), nil, NEUTRAL),
	lager = s(c(142, 138, 130), M.Concrete, BF, c(158, 172, 178), M.Metal, BL, c(110, 112, 112), c(58, 88, 118), NEUTRAL),
	band = s(c(136, 138, 138), M.DiamondPlate, RI, c(180, 178, 168), M.Metal, BL, c(110, 110, 108), c(178, 84, 48), KALT),
	werk = s(c(134, 126, 116), M.Concrete, BF, c(156, 142, 120), M.Concrete, BW, c(110, 104, 96), c(64, 96, 76), WARM),
	fuhr = s(c(112, 112, 112), M.Concrete, BF, c(168, 170, 166), M.Concrete, BW, c(104, 104, 104), c(188, 156, 56), KALT),
	lade = s(c(130, 126, 118), M.Concrete, BF, c(172, 130, 104), M.Brick, ZI, c(112, 108, 102), nil, WARM),
	galerie = s(c(120, 122, 124), M.DiamondPlate, RI, c(134, 104, 88), M.Brick, ZI, c(74, 70, 68), nil, WARM),
	leit = s(c(84, 92, 102), M.Concrete, BF, c(118, 134, 150), M.Metal, BL, c(84, 90, 98), c(40, 62, 88), BLAU),
	server = s(c(108, 114, 122), M.DiamondPlate, RI, c(104, 118, 134), M.Metal, BL, c(74, 80, 88), nil, BLAU),
	labor = s(c(196, 202, 202), M.Concrete, BF, c(214, 222, 220), M.Concrete, BW, c(180, 186, 186), c(88, 158, 146), GRUEN),
	lack = s(c(150, 148, 146), M.Concrete, BF, c(188, 184, 176), M.Metal, BL, c(130, 128, 124), c(170, 70, 62), NEUTRAL),
	ruhe = s(c(158, 128, 98), M.WoodPlanks, DI, c(172, 182, 152), M.Concrete, BW, c(146, 142, 132), c(104, 82, 60), WARM),
	buero = s(c(118, 126, 134), M.Concrete, BF, c(202, 200, 188), M.Concrete, BW, c(158, 158, 152), c(92, 108, 128), NEUTRAL),
	pruef = s(c(126, 130, 132), M.DiamondPlate, RI, c(168, 162, 146), M.Metal, BL, c(100, 100, 98), c(206, 128, 42), KALT),
	funk = s(c(112, 116, 108), M.Concrete, BF, c(134, 146, 124), M.Concrete, BW, c(98, 104, 94), c(66, 80, 58), GRUEN),
	training = s(c(166, 136, 100), M.WoodPlanks, DI, c(178, 150, 128), M.Brick, ZI, c(118, 110, 100), nil, NEUTRAL),
	modell = s(c(176, 150, 116), M.WoodPlanks, DI, c(190, 206, 214), M.Concrete, BW, c(158, 162, 164), c(196, 142, 72), WARM),
	archiv = s(c(128, 104, 80), M.WoodPlanks, DI, c(170, 156, 132), M.Concrete, BW, c(120, 112, 100), c(94, 70, 50), WARM),
	dachw = s(c(116, 118, 120), M.Concrete, BF, c(150, 148, 142), M.Concrete, BW, c(100, 100, 100), nil, NEUTRAL),
	dacho = s(c(122, 118, 112), M.Concrete, BF, c(150, 148, 142), M.Concrete, BW, c(100, 100, 100), nil, NEUTRAL),
	kuehl = s(c(178, 196, 206), M.Concrete, BF, c(196, 214, 224), M.Metal, BL, c(160, 180, 192), nil, KALT),
	vorrat = s(c(122, 114, 104), M.Concrete, BF, c(156, 122, 100), M.Brick, ZI, c(98, 92, 86), nil, WARM),
	pumpe = s(c(104, 116, 118), M.DiamondPlate, RI, c(120, 142, 142), M.Concrete, BW, c(84, 94, 96), c(48, 98, 108), KALT),
	teile = s(c(130, 128, 122), M.Concrete, BF, c(150, 152, 146), M.Metal, BL, c(96, 98, 96), c(98, 104, 68), NEUTRAL),
	bahn = s(c(138, 136, 130), M.Concrete, BF, c(204, 198, 180), M.Brick, ZI, c(104, 104, 100), c(38, 104, 96), NEUTRAL),
	tunnel = s(c(122, 118, 112), M.Concrete, BF, c(152, 146, 136), M.Concrete, BW, c(100, 98, 94), c(120, 84, 48), GELB, 2.3),
	heiz = s(c(120, 112, 104), M.Concrete, BF, c(156, 118, 98), M.Brick, ZI, c(92, 86, 80), nil, ROT, 1.9),
	treppe = s(c(128, 128, 126), M.Concrete, BF, c(166, 164, 156), M.Concrete, BW, c(116, 116, 112), c(110, 84, 46), NEUTRAL),
}
function ZR.stil(n: string): Stil return STIL[n] or STIL.halle end
ZR.STIL = STIL
local function R0(r: any): Stil return STIL[r.stil] end
ZR.RAHMEN = { tor = c(74, 82, 92), schutt = c(86, 78, 68), gitter = c(150, 118, 44), frei = c(70, 74, 78) } :: { [string]: Color3 }

local EISEN, HELL, DUNKEL, HOLZ, KARTON, GUMMI = c(96, 100, 106), c(168, 172, 174), c(54, 57, 62), c(150, 114, 76), c(176, 142, 98), c(38, 39, 42)

-- ---------- Türen ----------
-- m = Modell der Tür, cf = Mitte der Öffnung am Boden (X quer zum Durchgang)
function ZR.tuer(m: Model, t: ZK.Tuer, cf: CFrame)
	local function teil(name: string, g: Vector3, o: CFrame, f: Color3, st: Enum.Material, fest: boolean, bild: string?): Part
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Size, p.CFrame, p.Color, p.Material = name, true, g, cf * o, f, st
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if not fest then p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false end
		if bild then p:SetAttribute("Stoff", bild) end
		p.Parent = m
		return p
	end
	local b, h = t.breite, t.hoch
	if t.art == "tor" then
		-- Rolltor: ein Blatt mit waagrechten Rippen, unten eine Leiste mit Warnstreifen
		teil("Tuerblatt", V(b, h, 0.9), CFrame.new(0, h / 2, 0), c(116, 132, 144), M.Metal, true, BL)
		for i = 1, 5 do teil("Rippe", V(b - 0.2, 0.3, 1.2), CFrame.new(0, i * h / 6 + 0.6, 0), c(86, 100, 112), M.Metal, false) end
		teil("Leiste", V(b - 0.1, 1.1, 1.3), CFrame.new(0, 0.6, 0), c(212, 168, 48), M.Metal, false)
		for i = -1, 1 do teil("Leiste", V(b / 7, 1.12, 1.34), CFrame.new(i * b / 3.2, 0.6, 0), c(44, 44, 46), M.Metal, false) end
	elseif t.art == "gitter" then
		-- Scherengitter: Stäbe vor einer dunklen Platte aus Lochblech
		local p = teil("Tuerblatt", V(b, h, 0.5), CFrame.new(0, h / 2, 0), c(58, 62, 66), M.Metal, true)
		p.Transparency = 0.25
		local n = math.floor(b / 1.7)
		for i = 0, n do teil("Stab", V(0.3, h, 0.9), CFrame.new((i / n - 0.5) * (b - 0.5), h / 2, 0), c(178, 142, 58), M.Metal, false) end
		for _, y in { 0.5, h / 2, h - 0.5 } do teil("Stab", V(b, 0.45, 1.1), CFrame.new(0, y, 0), c(134, 108, 48), M.Metal, false) end
	else
		-- Schutt: Der ganze Kasten ist dicht (unsichtbarer Kern), davor liegen Brocken, Platten und Balken
		local k = teil("Tuerblatt", V(b, h, 1.6), CFrame.new(0, h / 2, 0), c(70, 66, 62), M.Concrete, true)
		local saat = string.byte(t.id, 1) * 31 + string.byte(t.id, -1) * 7 + #t.id
		local function z(): number -- eigener fester Zufall: Jeder Haufen sieht bei allen und immer gleich aus
			saat = (saat * 1103 + 377) % 9973
			return saat / 9973
		end
		k.Color = c(62, 58, 54)
		for i = 1, 11 do
			local y = (i - 0.5) / 11 * (h - 1)
			local g = 2.6 + z() * 1.8
			teil("Brocken", V(g, g * 0.7, 2.2 + z() * 0.9), CFrame.new((z() - 0.5) * (b - g), y + g * 0.3, 0) * CFrame.Angles(z() * 0.5, z() * 0.6 - 0.3, z() - 0.5),
				if i % 3 == 0 then c(140, 96, 76) else c(134, 128, 118), if i % 3 == 0 then M.Brick else M.Concrete, false)
		end
		teil("Balken", V(b * 1.02, 0.8, 0.8), CFrame.new(0, h * 0.45, 1.2) * CFrame.Angles(0, 0, 0.42), HOLZ, M.WoodPlanks, false)
		teil("Balken", V(b * 1.02, 0.8, 0.8), CFrame.new(0, h * 0.5, -1.2) * CFrame.Angles(0, 0, -0.5), HOLZ, M.WoodPlanks, false)
	end
end

-- ---------- Zäune, Geländer ----------
function ZR.gelaender(B: any, x0: number, x1: number, z: number, y: number)
	-- Brüstung der Galerie: unten Blech, oben ein Holm. Dicht, damit Schüsse und Zombies nicht dazwischenhängen
	B.teil("Gelaender", V(x1 - x0, 2.6, 0.5), CFrame.new((x0 + x1) / 2, y + 1.3, z + 0.3), c(92, 98, 104), M.Metal, true, BL)
	B.teil("Gelaender", V(x1 - x0, 0.4, 0.9), CFrame.new((x0 + x1) / 2, y + 3.4, z + 0.3), c(206, 164, 56), M.Metal, true)
	for i = 0, 12 do B.teil("Pfosten", V(0.4, 3.4, 0.4), CFrame.new(x0 + 0.3 + (x1 - x0 - 0.6) * i / 12, y + 1.7, z + 0.3), c(74, 78, 84), M.Metal, false) end
end
function ZR.zaun(B: any, r: any, y: number)
	-- Maschendraht auf der Brüstung
	local function lang(x0: number, x1: number, z0: number, z1: number)
		local quer = x1 - x0 < z1 - z0
		local L = if quer then z1 - z0 else x1 - x0
		local p = B.teil("Zaun", V(math.max(0.2, x1 - x0), 6.6, math.max(0.2, z1 - z0)), CFrame.new((x0 + x1) / 2, y + 6.7, (z0 + z1) / 2), c(150, 156, 160), M.DiamondPlate, true)
		p.Transparency, p.CastShadow = 0.72, false
		B.teil("Zaunholm", V(math.max(0.35, x1 - x0), 0.35, math.max(0.35, z1 - z0)), CFrame.new((x0 + x1) / 2, y + 10, (z0 + z1) / 2), c(110, 116, 120), M.Metal, false)
		local n = math.max(1, math.floor(L / 12))
		for i = 0, n do
			local q = (i / n - 0.5) * (L - 0.6)
			B.teil("Zaunpfosten", V(0.5, 6.8, 0.5), CFrame.new((x0 + x1) / 2 + (if quer then 0 else q), y + 6.7, (z0 + z1) / 2 + (if quer then q else 0)), c(96, 102, 106), M.Metal, false)
		end
	end
	lang(r.x0, r.x1, r.z0 + 0.5, r.z0 + 0.5)
	-- im Süden stehen die Treppenhäuser: dort kein Zaun
	local ab = r.x0
	for _, t in ZK.TREPPEN do
		if t.oben == r.y and t.x0 >= r.x0 and t.x1 <= r.x1 then
			lang(ab, t.x0, r.z1 - 0.5, r.z1 - 0.5)
			ab = t.x1
		end
	end
	lang(ab, r.x1, r.z1 - 0.5, r.z1 - 0.5)
	local x = if r.x0 < 0 then r.x0 + 0.5 else r.x1 - 0.5
	lang(x, x, r.z0, r.z1)
end
function ZR.handlauf(B: any, t: ZK.Treppe, ab: number)
	local L, hoch = ZK.RAMPE, t.oben - t.unten
	local neig = math.atan2(hoch, L) * -t.auf
	for _, x in { t.x0 + 1.4, t.x1 - 1.4 } do
		B.teil("Handlauf", V(0.35, 0.35, math.sqrt(L * L + hoch * hoch)), CFrame.new(x, t.unten + hoch / 2 + 3.4, ab + t.auf * L / 2) * CFrame.Angles(neig, 0, 0), c(196, 154, 60), M.Metal, false)
	end
end

-- ---------- Einrichtung ----------
ZR.verworfen = {} :: { string }
ZR.gestellt = 0
function ZR.einrichten(B: any, Weg: any)
	ZR.verworfen, ZR.gestellt = {}, 0
	-- Was frei bleiben muss
	local frei: { { number } } = {} -- x0, x1, z0, z1, y
	for _, liste in { ZK.TUEREN, ZK.DURCHGAENGE } do
		for _, t in liste do
			local b = t.breite / 2 + 0.5
			table.insert(frei, if t.quer then { t.pos.X - 7, t.pos.X + 7, t.pos.Z - b, t.pos.Z + b, t.pos.Y } else { t.pos.X - b, t.pos.X + b, t.pos.Z - 7, t.pos.Z + 7, t.pos.Y })
		end
	end
	for _, p in ZK.PLAETZE do
		local m = ZK.MASS[p.art]
		local vorn = if p.wand then (if m.fest then m.t else 0) + 5 else m.t / 2 + 3.5
		local hint = if p.wand then 0 else m.t / 2 + 3.5
		local sb = m.b / 2 + (if p.wand then 1 else 3.5)
		local cf = CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0)
		local a, b = cf * V(-sb, 0, -vorn), cf * V(sb, 0, hint)
		table.insert(frei, { math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Z, b.Z), math.max(a.Z, b.Z), p.pos.Y })
	end
	for _, e in ZK.EINSTIEGE do table.insert(frei, { e.pos.X - 2.8, e.pos.X + 2.8, e.pos.Z - 2.8, e.pos.Z + 2.8, e.pos.Y }) end

	local R: ZK.Raum = nil :: any -- der Raum, der gerade dran ist
	local nummer = 0
	-- Platz belegen (Mitte x/z, Breite, Tiefe, Höhe). false = dort darf nichts stehen
	local function platz(x: number, z: number, b: number, t: number, h: number): boolean
		nummer += 1
		local x0, x1, z0, z1 = x - b / 2, x + b / 2, z - t / 2, z + t / 2
		if x0 < R.x0 + 0.9 or x1 > R.x1 - 0.9 or z0 < R.z0 + 0.9 or z1 > R.z1 - 0.9 then
			table.insert(ZR.verworfen, string.format("%s Nr. %d bei %.0f/%.0f: ragt aus dem Raum", R.n, nummer, x, z))
			return false
		end
		for _, f in frei do
			if math.abs(f[5] - R.y) < 1 and x1 > f[1] and x0 < f[2] and z1 > f[3] and z0 < f[4] then
				table.insert(ZR.verworfen, string.format("%s Nr. %d bei %.0f/%.0f: steht vor einer Tür, einem Einstieg oder einem Kaufplatz", R.n, nummer, x, z))
				return false
			end
		end
		ZR.gestellt += 1
		Weg.fest(x0, x1, z0, z1, R.y, R.y + h)
		return true
	end
	-- Teile: Maße b (x), h (y), t (z); y = Unterkante über dem Boden
	local function k(x: number, z: number, y: number, b: number, h: number, t: number, f: Color3, st: Enum.Material, bild: string?, name: string?): BasePart
		return B.teil(name or "Moebel", V(b, h, t), CFrame.new(x, R.y + y + h / 2, z), f, st, true, bild)
	end
	local function zier(x: number, z: number, y: number, b: number, h: number, t: number, f: Color3, st: Enum.Material): BasePart
		return B.teil("Zmzier", V(b, h, t), CFrame.new(x, R.y + y + h / 2, z), f, st, false)
	end
	local function walze(x: number, z: number, y: number, r: number, h: number, f: Color3, st: Enum.Material, bild: string?): BasePart
		return B.teil("Moebel", V(h, r * 2, r * 2), CFrame.new(x, R.y + y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), f, st, true, bild, "rohr")
	end
	-- liegende Walze, laengs = in x-Richtung
	local function rolle(x: number, z: number, y: number, r: number, l: number, laengs: boolean, f: Color3, st: Enum.Material, fest: boolean): BasePart
		return B.teil(if fest then "Moebel" else "Zmzier", V(l, r * 2, r * 2), CFrame.new(x, R.y + y, z) * CFrame.Angles(0, if laengs then 0 else math.pi / 2, 0), f, st, fest, nil, "rohr")
	end
	-- ---- fertige Dinge ----
	local function kisten(x: number, z: number, art: number?)
		local a = art or 1
		if not platz(x, z, 7, 5, 7) then return end
		k(x - 1.6, z, 0, 3.6, 3.6, 4.4, KARTON, M.WoodPlanks, "BD_Kistenholz", "Kiste")
		k(x + 2, z + 0.4, 0, 3, 3, 3.6, if a == 2 then c(92, 116, 98) else HOLZ, M.WoodPlanks, "BD_Kistenholz", "Kiste")
		if a ~= 3 then k(x - 1.3, z - 0.2, 3.6, 3, 2.8, 3.2, HOLZ, M.WoodPlanks, "BD_Kistenholz", "Kiste") end
	end
	local function regal(x: number, z: number, l: number, laengs: boolean, f: Color3, voll: number)
		-- laengs: steht in x-Richtung
		if not platz(x, z, if laengs then l else 3, if laengs then 3 else l, 9) then return end
		local function q(lang: number, quer: number, y: number, bl: number, h: number, bq: number, fa: Color3, st: Enum.Material, bi: string?)
			if laengs then k(x + lang, z + quer, y, bl, h, bq, fa, st, bi) else k(x + quer, z + lang, y, bq, h, bl, fa, st, bi) end
		end
		for _, e in { -1, 1 } do q(e * (l / 2 - 0.2), 0, 0, 0.4, 9, 3, f, M.Metal) end
		for _, y in { 0.4, 3.3, 6.2 } do q(0, 0, y, l - 0.8, 0.3, 2.8, HELL, M.Metal) end
		-- Kartons und Kanister darin
		local n = math.max(1, math.floor(l / 5))
		for i = 1, n do
			for e = 0, 2 do
				local w = (i * 7 + e * 5 + voll * 3) % 5
				if w == 0 then continue end
				local fb = if w == 1 then KARTON elseif w == 2 then c(120, 132, 140) elseif w == 3 then c(150, 88, 62) else HOLZ
				q((i - 0.5) / n * (l - 1.4) - (l - 1.4) / 2, 0, 0.7 + e * 2.9, 2.2 + w * 0.4, 1.3 + (w % 3) * 0.4, 2.2, fb, if w == 2 then M.Metal else M.Cardboard)
			end
		end
	end
	local function saeule(x: number, z: number, f: Color3?, hoch: number?)
		if not platz(x, z, 3, 3, 16) then return end
		k(x, z, 0, 2.6, hoch or 16, 2.6, f or R0(R).wand, M.Concrete, BW, "Saeule")
		zier(x, z, 0, 3, 3.4, 3, R0(R).sockel or DUNKEL, M.Metal)
	end
	local function tank(x: number, z: number, r: number, h: number, f: Color3, st: Enum.Material?, bild: string?)
		if not platz(x, z, r * 2, r * 2, h) then return end
		walze(x, z, 0.6, r * 0.96, h - 0.6, f, st or M.Metal, bild)
		walze(x, z, 0, r, 0.8, DUNKEL, M.Metal)
		walze(x, z, h * 0.62, r, 0.7, EISEN, M.Metal)
	end
	local function maschine(x: number, z: number, b: number, t: number, h: number, f: Color3, licht: Color3?)
		if not platz(x, z, b, t, h) then return end
		k(x, z, 0, b, h * 0.62, t, f, M.Metal, BL)
		k(x, z, h * 0.62, b * 0.7, h * 0.38, t * 0.8, f:Lerp(Color3.new(0, 0, 0), 0.2), M.Metal)
		zier(x, z, 0, b + 0.2, 0.7, t + 0.2, DUNKEL, M.Metal)
		for _, e in { -1, 1 } do
			zier(x - b * 0.2, z + e * (t / 2), h * 0.3, b * 0.34, h * 0.22, 0.2, DUNKEL, M.SmoothPlastic)
			zier(x + b * 0.22, z + e * (t / 2), h * 0.4, 0.7, 0.7, 0.25, licht or c(255, 180, 70), M.Neon)
		end
	end
	local function tisch(x: number, z: number, b: number, t: number, f: Color3, baenke: boolean?)
		if not platz(x, z, b, t + (if baenke then 4.4 else 0), 3) then return end
		k(x, z, 2.6, b, 0.4, t, f, M.WoodPlanks)
		for _, e in { -1, 1 } do k(x + e * (b / 2 - 0.7), z, 0, 0.5, 2.6, t - 0.6, EISEN, M.Metal) end
		if baenke then
			for _, e in { -1, 1 } do k(x, z + e * (t / 2 + 1.5), 1.3, b, 0.4, 1.3, f:Lerp(Color3.new(0, 0, 0), 0.2), M.WoodPlanks); k(x, z + e * (t / 2 + 1.5), 0, b * 0.7, 1.3, 0.6, EISEN, M.Metal) end
		end
	end
	local function pult(x: number, z: number, b: number, laengs: boolean, seite: number, f: Color3, schirm: Color3)
		-- Schaltpult mit schrägen Bildschirmen; seite = wohin die Schirme schauen
		if not platz(x, z, if laengs then b else 3.4, if laengs then 3.4 else b, 5) then return end
		k(x, z, 0, if laengs then b else 3.4, 3, if laengs then 3.4 else b, f, M.Metal, BL)
		local n = math.max(1, math.floor(b / 4.5))
		for i = 1, n do
			local q = (i - 0.5) / n * b - b / 2
			local o = if laengs then CFrame.new(x + q, R.y + 4.1, z) * CFrame.Angles(0, if seite > 0 then math.pi else 0, 0) else CFrame.new(x, R.y + 4.1, z + q) * CFrame.Angles(0, if seite > 0 then -math.pi / 2 else math.pi / 2, 0)
			B.teil("Moebel", V(3.4, 2.2, 0.4), o * CFrame.Angles(-0.18, 0, 0), DUNKEL, M.SmoothPlastic, true)
			B.teil("Zmzier", V(3, 1.8, 0.1), o * CFrame.Angles(-0.18, 0, 0) * CFrame.new(0, 0, -0.26), schirm:Lerp(Color3.new(0, 0, 0), (i * 3 % 5) * 0.09), M.Neon, false)
		end
	end
	local function container(x: number, z: number, laengs: boolean, f: Color3)
		if not platz(x, z, if laengs then 18 else 7.5, if laengs then 7.5 else 18, 8) then return end
		k(x, z, 0.3, if laengs then 18 else 7.5, 7.7, if laengs then 7.5 else 18, f, M.Metal, BL)
		for i = -3, 3 do
			if laengs then zier(x + i * 2.6, z, 0.3, 0.5, 7.7, 7.8, f:Lerp(Color3.new(0, 0, 0), 0.22), M.Metal) else zier(x, z + i * 2.6, 0.3, 7.8, 7.7, 0.5, f:Lerp(Color3.new(0, 0, 0), 0.22), M.Metal) end
		end
	end
	local function laster(x: number, z: number, laengs: boolean, f: Color3, plane: Color3)
		if not platz(x, z, if laengs then 20 else 7, if laengs then 7 else 20, 9) then return end
		local function q(l: number, s: number, y: number, bl: number, h: number, bs: number, fa: Color3, st: Enum.Material, zi: boolean?)
			local g = if laengs then V(bl, h, bs) else V(bs, h, bl)
			B.teil(if zi then "Zmzier" else "Moebel", g, CFrame.new(x + (if laengs then l else s), R.y + y + h / 2, z + (if laengs then s else l)), fa, st, not zi)
		end
		q(-7.4, 0, 1.4, 5, 5.6, 6.4, f, M.Metal)
		q(-9.8, 0, 4, 0.3, 2.2, 5.6, c(40, 52, 60), M.Glass, true)
		q(2.6, 0, 2.4, 14.4, 6.4, 6.8, plane, M.Fabric)
		q(0, 0, 1.3, 19, 1.1, 5, DUNKEL, M.Metal)
		for _, l in { -7, 3.4, 7 } do
			for _, s in { -1, 1 } do rolle(x + (if laengs then l else s * 2.9), z + (if laengs then s * 2.9 else l), 1.4, 1.4, 1.1, not laengs, GUMMI, M.SmoothPlastic, true) end
		end
	end
	local function rohr(x0: number, z0: number, x1: number, z1: number, y: number, r: number, f: Color3)
		-- Rohrleitung unter der Decke (hängt hoch, niemand stößt daran)
		local laengs = math.abs(x1 - x0) > math.abs(z1 - z0)
		rolle((x0 + x1) / 2, (z0 + z1) / 2, y, r, if laengs then math.abs(x1 - x0) else math.abs(z1 - z0), laengs, f, M.Metal, false)
	end
	local function spinde(x: number, z: number, n: number, f: Color3)
		-- zwei Reihen Rücken an Rücken, in z-Richtung
		local l = n * 2.4
		if not platz(x, z, 3.6, l, 7.4) then return end
		k(x, z, 0, 3.6, 7.4, l, f, M.Metal, BL)
		for i = 1, n - 1 do zier(x, z - l / 2 + i * 2.4, 0.3, 3.75, 6.9, 0.14, f:Lerp(Color3.new(0, 0, 0), 0.45), M.Metal) end
		for i = 1, n do zier(x, z - l / 2 + (i - 0.5) * 2.4, 5.4, 3.78, 0.7, 1.3, f:Lerp(Color3.new(0, 0, 0), 0.35), M.Metal) end
	end
	local function faesser(x: number, z: number, f: Color3, g: Color3?)
		if not platz(x, z, 5.4, 5, 4) then return end
		for i, o in { { -1.4, -1.2 }, { 1.4, -1 }, { 0, 1.3 } } do
			walze(x + o[1], z + o[2], 0, 1.25, 3.8, if i == 2 and g then g else f, M.Metal, nil)
			B.teil("Zmzier", V(0.3, 2.66, 2.66), CFrame.new(x + o[1], R.y + 2, z + o[2]) * CFrame.Angles(0, 0, math.pi / 2), DUNKEL, M.Metal, false, nil, "rohr")
		end
	end
	local function raum(id: string) R = ZK.RAEUME[id]; nummer = 0; B.schattenlos = not R.himmel end

	-- ---- Erdgeschoss ----
	raum("halle")
	for _, x in { -10.5, 10.5 } do
		for _, z in { -13.5, 13.5 } do saeule(x, z) end
	end
	if platz(0, 0, 13, 5, 4) then -- Empfang
		k(0, 1.6, 0, 13, 3.8, 1.6, c(74, 96, 104), M.Metal, BL)
		k(-5.6, -0.9, 0, 1.8, 3.8, 3.2, c(74, 96, 104), M.Metal)
		k(5.6, -0.9, 0, 1.8, 3.8, 3.2, c(74, 96, 104), M.Metal)
		zier(0, 1.6, 3.8, 13.4, 0.3, 2.2, HOLZ, M.WoodPlanks)
		zier(-2, 1.2, 4.1, 1.8, 1.4, 0.4, DUNKEL, M.SmoothPlastic)
	end
	for _, z in { 9.5, 13.5 } do
		if platz(-20, z, 9, 2, 3) then
			k(-20, z, 1.3, 9, 0.4, 1.8, c(150, 92, 58), M.WoodPlanks)
			k(-20, z, 0, 7, 1.3, 0.7, EISEN, M.Metal)
		end
	end
	kisten(28, -21.5, 3)
	rohr(-32, -8, 32, -8, 14.6, 0.7, c(150, 92, 58))
	rohr(-32, 8, 32, 8, 14.6, 0.5, EISEN)
	raum("umkl")
	spinde(-57, -4.5, 7, c(70, 128, 130))
	spinde(-46, 3, 6, c(70, 128, 130))
	if platz(-51.5, -2, 2, 12, 2) then
		k(-51.5, -2, 1.2, 2, 0.4, 12, HOLZ, M.WoodPlanks)
		k(-51.5, -2, 0, 0.7, 1.2, 9, EISEN, M.Metal)
	end
	rohr(-68, -20, -34, -20, 14.4, 0.5, HELL)
	raum("pforte")
	if platz(-33, 51, 10, 10, 9) then -- Wachhäuschen
		k(-33, 51, 0, 10, 4, 10, c(96, 112, 84), M.Metal, BL)
		k(-33, 51, 4, 9.6, 3.6, 9.6, c(60, 78, 86), M.Glass)
		k(-33, 51, 7.6, 11, 1, 11, c(84, 88, 84), M.Metal)
		for _, e in { { -4.7, -4.7 }, { 4.7, -4.7 }, { -4.7, 4.7 }, { 4.7, 4.7 } } do zier(-33 + e[1], 51 + e[2], 4, 0.6, 3.6, 0.6, c(76, 90, 66), M.Metal) end
	end
	if platz(-21.5, 50, 2.4, 6, 4) then k(-21.5, 50, 0, 2.4, 3.8, 6, c(150, 140, 112), M.Fabric) end
	if platz(-42, 62, 9, 2.4, 4) then k(-42, 62, 0, 9, 3.4, 2.4, c(150, 140, 112), M.Fabric) end
	faesser(-20, 39, c(92, 116, 98), c(170, 120, 52))
	kisten(-46, 41, 2)
	raum("kantine")
	if platz(56, 20.5, 14, 3, 5) then -- Theke
		k(56, 20.5, 0, 14, 3.8, 3, c(166, 92, 58), M.WoodPlanks)
		k(56, 20.5, 3.8, 14.4, 0.4, 3.4, HELL, M.Metal)
		for i = -1, 1 do zier(56 + i * 4, 20.5, 4.2, 2.6, 0.5, 1.8, c(120, 128, 134), M.Metal) end
	end
	for _, x in { 45, 70 } do
		for _, z in { -9, 6.5 } do tisch(x, z, 9, 3.4, c(196, 158, 108), true) end
	end
	rohr(34, 14, 80, 14, 14.4, 0.8, HELL)
	raum("giess")
	if platz(-15, -58, 15, 15, 24) then -- Schmelzofen
		k(-15, -58, 0, 15, 2.4, 15, c(84, 80, 78), M.Concrete, BW)
		walze(-15, -58, 2.4, 6.6, 15, c(112, 84, 72), M.Metal, "BD_Rostblech")
		walze(-15, -58, 17.4, 3.6, 16.4, c(86, 72, 66), M.Metal, "BD_Rostblech")
		for _, y in { 5, 9.5, 14 } do walze(-15, -58, y, 6.95, 0.8, DUNKEL, M.Metal) end
		for _, z in { -65, -51 } do zier(-15, z, 4, 4.4, 3.4, 1.4, c(255, 120, 40), M.Neon) end
	end
	if platz(12, -60, 10, 10, 7) then -- Gießkübel
		walze(12, -60, 0.8, 4.6, 5.4, c(98, 88, 82), M.Metal, "BD_Rostblech")
		walze(12, -60, 5.9, 4, 0.4, c(255, 136, 48), M.Neon)
		k(12, -60, 0, 9.6, 0.8, 9.6, DUNKEL, M.Metal)
	end
	if platz(18, -77, 9, 5, 3) then
		k(18, -77, 0, 9, 1.8, 5, c(120, 108, 96), M.Concrete)
		for i = -1, 1 do zier(18 + i * 2.8, -77, 1.8, 2, 0.2, 3.6, c(255, 140, 60), M.Neon) end
	end
	saeule(-33, -42, c(92, 88, 84), 16)
	saeule(15, -42, c(92, 88, 84), 16)
	saeule(39, -39, c(92, 88, 84), 16)
	kisten(-39, -57, 1)
	zier(0, -58, 30, 88, 1.6, 2, c(196, 150, 50), M.Metal) -- Kranbahn
	zier(12, -58, 27, 5, 3, 4, c(196, 150, 50), M.Metal)
	zier(12, -58, 14, 0.4, 13, 0.4, DUNKEL, M.Metal)
	raum("kraft")
	for _, o in { { 75, -52 }, { 93, -46 } } do -- Turbinen
		local x, z = o[1], o[2]
		if platz(x, z, 9, 16, 8) then
			k(x, z, 0, 9, 1.6, 16, DUNKEL, M.Metal)
			rolle(x, z - 2, 4.6, 3.6, 10, false, c(86, 128, 116), M.Metal, true)
			rolle(x, z + 5.4, 4.2, 2.6, 5, false, c(190, 150, 60), M.Metal, true)
			for _, q in { -6.6, -2, 2.6 } do rolle(x, z + q, 4.6, 3.8, 0.6, false, EISEN, M.Metal, false) end
		end
	end
	maschine(92, -66, 7, 5, 9, c(142, 150, 146), c(120, 255, 150))
	pult(62, -62, 9, true, 1, c(110, 120, 118), c(120, 220, 160))
	maschine(52, -36, 5, 6, 7, c(150, 142, 110))
	rohr(46, -42, 107, -42, 14, 1, c(190, 150, 60))
	rohr(84, -76, 84, -26, 12.6, 0.8, HELL)
	raum("kohle")
	if platz(134, -60, 15, 15, 7) then -- Kohlehaufen
		for i, o in { { 0, 0, 13, 3.4, 13, 0.1 }, { -1, 1, 9, 6, 9, 0.7 }, { 3, -2, 7, 5.2, 7, 0.3 }, { -4, -3, 5, 4.4, 6, 1.1 } } do
			B.teil("Moebel", V(o[3], o[4], o[5]), CFrame.new(134 + o[1], R.y + o[4] / 2 - 0.4, -60 + o[2]) * CFrame.Angles(0.06 * i, o[6], 0.05), c(66 + i * 7, 66 + i * 7, 74 + i * 7), M.Slate, true)
		end
	end
	if platz(117, -69, 9, 6, 9) then
		k(117, -69, 0, 9, 8, 6, c(104, 92, 82), M.Metal, "BD_Rostblech")
		zier(117, -65.9, 1, 4, 3, 0.4, c(255, 130, 50), M.Neon)
	end
	kisten(114, -34, 3)
	rohr(109, -40, 143, -40, 14, 0.9, c(104, 92, 82))
	raum("hof")
	container(-126, -52, false, c(62, 96, 124))
	container(-111, -60, true, c(164, 86, 54))
	container(-86, -56, false, c(92, 116, 84))
	faesser(-136, -36, c(170, 120, 52))
	kisten(-94, -34, 1)
	if platz(-70, -52, 5, 9, 7) then -- Stapler
		k(-70, -50, 0.8, 4.4, 2.8, 5, c(206, 156, 48), M.Metal)
		k(-70, -49, 3.6, 4, 3, 3, DUNKEL, M.Metal)
		k(-70, -53, 0.6, 3.6, 6.4, 0.5, EISEN, M.Metal)
		k(-70, -54.6, 0.4, 3, 0.3, 3, EISEN, M.Metal)
		for _, e in { { -2, -51.6 }, { 2, -51.6 }, { -2, -48.4 }, { 2, -48.4 } } do rolle(-70 + e[1], e[2], 0.9, 0.9, 0.7, true, GUMMI, M.SmoothPlastic, true) end
	end
	for _, o in { { -140, -29 }, { -98, -66 }, { -64, -30 } } do -- Laternen
		if platz(o[1], o[2], 1.4, 1.4, 14) then
			walze(o[1], o[2], 0, 0.35, 14, DUNKEL, M.Metal)
			local l = zier(o[1], o[2], 14, 2.6, 0.5, 2.6, c(255, 226, 170), M.Neon)
			l.Name = "Zmlampe"
			local p = Instance.new("PointLight")
			p.Range, p.Brightness, p.Color, p.Shadows = 40, 0.8, c(255, 226, 170), false
			p.Parent = l
		end
	end
	raum("lager")
	for i, x in { -134.5, -124.5, -103, -93.5 } do regal(x, if i == 1 then 2 else -1, 21, false, c(58, 88, 118), i) end
	kisten(-124, 18, 3)
	rohr(-143, 14, -85, 14, 14.4, 0.6, EISEN)
	raum("band")
	for _, z in { 42, 60 } do -- zwei Fließbänder, in der Mitte unterbrochen
		for _, x in { -121.5, -88.5 } do
			if platz(x, z, 24, 5, 4) then
				k(x, z, 0.8, 24, 1.6, 5, EISEN, M.Metal, BL)
				k(x, z, 2.4, 24, 0.3, 4.2, GUMMI, M.SmoothPlastic)
				for i = -1, 1 do k(x + i * 9, z, 0, 1, 0.8, 4.4, DUNKEL, M.Metal) end
				for i = -1, 1 do k(x + i * 7, z, 2.7, 4.2, 2 + (i + 1) * 0.5, 3, if i == 0 then c(178, 84, 48) else c(134, 146, 154), M.Metal) end
			end
		end
	end
	for _, x in { -121.5, -88.5 } do -- Greifarme
		if platz(x, 51, 5, 5, 11) then
			walze(x, 51, 0, 2.3, 1.6, DUNKEL, M.Metal)
			k(x, 51, 1.6, 1.8, 6, 1.8, c(206, 128, 42), M.Metal)
			B.teil("Moebel", V(1.4, 1.4, 6.4), CFrame.new(x, R.y + 8.2, 48.6) * CFrame.Angles(0.25, 0, 0), c(206, 128, 42), M.Metal, true)
			zier(x, 45.6, 5.6, 1.6, 2, 1.6, DUNKEL, M.Metal)
		end
	end
	maschine(-138.5, 67, 7, 9, 9, c(134, 146, 154))
	kisten(-58, 32, 2)
	rohr(-143, 36, -52, 36, 14.2, 0.9, c(178, 84, 48))
	raum("werk")
	for _, o in { { 14, 46 }, { 36, 46 }, { 14, 60 } } do -- Werkbänke mit Schraubstock und Lampe
		if platz(o[1], o[2], 12, 4, 4) then
			k(o[1], o[2], 2.8, 12, 0.6, 4, HOLZ, M.WoodPlanks, "BD_Kistenholz")
			for _, e in { -1, 1 } do k(o[1] + e * 5, o[2], 0, 1, 2.8, 3.4, EISEN, M.Metal) end
			k(o[1] + 3.6, o[2], 3.4, 1.6, 1.2, 1.4, c(64, 96, 130), M.Metal)
			zier(o[1] - 3, o[2], 3.4, 2.6, 0.7, 1.2, c(172, 64, 48), M.Metal)
		end
	end
	if platz(37, 62, 14, 7, 6) then -- Wagen auf der Hebebühne
		k(37, 62, 0, 14, 0.7, 7, c(196, 160, 54), M.Metal)
		k(37, 62, 1.6, 13, 1.8, 6, c(150, 58, 46), M.Metal)
		k(38, 62, 3.4, 7, 1.8, 5.4, c(56, 66, 74), M.Glass)
		for _, e in { { -4.4, -2.7 }, { 4.4, -2.7 }, { -4.4, 2.7 }, { 4.4, 2.7 } } do rolle(37 + e[1], 62 + e[2], 1.7, 1.2, 0.9, false, GUMMI, M.SmoothPlastic, true) end
	end
	rohr(1, 70, 53, 70, 14.2, 0.6, EISEN)
	raum("fuhr")
	laster(80, 42, true, c(74, 104, 82), c(142, 138, 112))
	laster(80, 61, true, c(150, 66, 50), c(112, 124, 136))
	laster(112, 57, false, c(66, 92, 128), c(170, 160, 132))
	faesser(136, 47, c(150, 66, 50), c(66, 92, 128))
	kisten(135, 30.5, 2)
	if platz(97, 48, 2.6, 2.6, 7) then -- Zapfsäule
		k(97, 48, 0, 2.4, 6.4, 1.8, c(196, 66, 48), M.Metal)
		zier(97, 47, 4, 1.6, 1.4, 0.2, c(230, 236, 220), M.Neon)
	end
	for _, z in { 36.4, 47.6, 55.4, 66.6 } do zier(80, z, 0.02, 24, 0.05, 0.5, c(214, 178, 70), M.SmoothPlastic) end
	raum("lade")
	kisten(112, -3, 1)
	kisten(127, -8, 2)
	kisten(111, 12, 2)
	kisten(130, 11, 1)
	if platz(121, 2.5, 6, 6, 4) then -- Palette mit Säcken
		k(121, 2.5, 0, 6, 0.8, 6, HOLZ, M.WoodPlanks)
		k(121, 2.5, 0.8, 5.4, 2.6, 5.4, c(176, 164, 134), M.Fabric)
	end
	rohr(97, 20, 143, 20, 14.2, 0.6, EISEN)

	-- Was die freien Ecken füllt (überall bleibt ringsum genug Platz zum Laufen)
	raum("fuhr")
	kisten(66, 78, 1)
	regal(88, 82.5, 13, true, c(188, 156, 56), 3)
	faesser(112, 78, c(96, 104, 110))
	raum("band")
	kisten(-119, 79, 2)
	regal(-100, 30, 11, true, c(178, 84, 48), 1)
	raum("giess")
	kisten(36, -78, 1)
	faesser(-14, -80, c(112, 84, 72), c(150, 118, 44))
	raum("lade")
	kisten(103, 18, 3)
	raum("werk")
	regal(18, 82.5, 7, true, c(64, 96, 76), 2)
	faesser(36, 80, c(64, 96, 76))
	-- ---- Obergeschoss ----
	raum("galerie")
	pult(-10, -30, 9, true, -1, c(92, 98, 104), c(255, 170, 90))
	kisten(20, -30, 3)
	raum("leit")
	for _, z in { -58, -46 } do
		pult(72, z, 14, true, 1, c(70, 84, 100), c(90, 180, 255))
		pult(91, z, 14, true, 1, c(70, 84, 100), c(120, 230, 200))
	end
	if platz(81.5, -52, 3, 3, 4) then
		walze(81.5, -52, 0, 1.4, 3.4, c(70, 84, 100), M.Metal)
		zier(81.5, -52, 3.4, 2.4, 0.3, 2.4, c(120, 230, 255), M.Neon)
	end
	for i = 0, 2 do zier(107, -68 + i * 4.6, 7, 0.3, 4, 4.2, c(70 + i * 20, 140 + i * 20, 210), M.Neon) end
	raum("server")
	for i, x in { 118.5, 124.8, 131.1 } do
		if platz(x, -53, 3.4, 15, 9) then
			k(x, -53, 0, 3.4, 9, 15, c(44, 50, 58), M.Metal, BL)
			for e = 0, 4 do
				for _, q in { -1, 1 } do zier(x + q * 1.72, -59 + e * 3, 1.5 + ((e * 3 + i) % 4) * 1.7, 0.12, 0.35, 2, if (e + i) % 3 == 0 then c(255, 170, 70) else c(90, 220, 255), M.Neon) end
			end
		end
	end
	rohr(109, -40, 143, -40, 14, 0.7, c(60, 90, 120))
	raum("labor")
	for _, o in { { -124, -6 }, { -108, 6 } } do -- Labortische mit Geräten
		if platz(o[1], o[2], 5, 17, 5) then
			k(o[1], o[2], 0, 4.4, 2.8, 16.4, c(210, 216, 216), M.SmoothPlastic)
			k(o[1], o[2], 2.8, 5, 0.4, 17, c(72, 82, 88), M.SmoothPlastic)
			for i = -1, 1 do
				k(o[1], o[2] + i * 5.4, 3.2, 2, 1.7, 2.4, if i == 0 then c(88, 158, 146) else c(196, 200, 204), M.Metal)
				zier(o[1] + 1.05, o[2] + i * 5.4, 3.9, 0.1, 0.6, 1.4, c(120, 255, 180), M.Neon)
			end
		end
	end
	for _, z in { -7.5, 1.5 } do -- Glaszylinder
		if platz(-137, z, 5, 5, 9) then
			walze(-137, z, 0, 2.4, 1.4, DUNKEL, M.Metal)
			walze(-137, z, 1.4, 2, 6, c(130, 240, 180), M.Glass).Transparency = 0.45
			walze(-137, z, 7.4, 2.4, 1.2, DUNKEL, M.Metal)
			zier(-137, z, 1.5, 1.2, 5.6, 1.2, c(90, 220, 150), M.Neon)
		end
	end
	tisch(-90, 13, 8, 4, c(214, 220, 220))
	raum("lack")
	if platz(-55.5, 6, 17, 10, 10) then -- Lackierkabine
		k(-55.5, 10.6, 0, 17, 9, 0.6, c(196, 200, 198), M.Metal, BL)
		k(-63.7, 6, 0, 0.6, 9, 9.4, c(196, 200, 198), M.Metal)
		k(-47.3, 6, 0, 0.6, 9, 9.4, c(196, 200, 198), M.Metal)
		k(-55.5, 6, 9, 17, 0.6, 10, c(170, 174, 172), M.Metal)
		k(-55.5, 6, 0, 11, 3.4, 5, c(190, 62, 52), M.Metal)
		k(-54.5, 6, 3.4, 6, 1.8, 4.4, c(56, 66, 74), M.Glass)
		zier(-55.5, 6, 8.7, 12, 0.25, 1, c(255, 250, 235), M.Neon)
	end
	faesser(-70, 13, c(66, 120, 170), c(196, 150, 48))
	faesser(-41, -14, c(88, 146, 84), c(190, 62, 52))
	kisten(-61, -10, 3)
	rohr(-55.5, -25, -55.5, 25, 13.6, 1.2, HELL)
	raum("ruhe")
	for _, o in { { 0, -9, 0 }, { 0, 5.5, 1 } } do -- Sofas
		if platz(o[1], o[2], 11, 4, 4) then
			k(o[1], o[2], 0, 11, 1.8, 4, c(92, 112, 84), M.Fabric)
			k(o[1], o[2] + (if o[3] == 0 then -1.6 else 1.6), 1.8, 11, 2, 0.9, c(82, 100, 74), M.Fabric)
			for _, e in { -1, 1 } do k(o[1] + e * 5, o[2], 1.8, 1, 0.9, 4, c(82, 100, 74), M.Fabric) end
		end
	end
	tisch(0, -1.8, 6, 3, HOLZ)
	if platz(20, -9, 9, 5, 4) then -- Tischtennis
		k(20, -9, 2.6, 9, 0.3, 5, c(46, 96, 112), M.SmoothPlastic)
		zier(20, -9, 2.9, 0.1, 0.7, 5.4, c(235, 235, 235), M.SmoothPlastic)
		for _, e in { -1, 1 } do k(20 + e * 3.6, -9, 0, 0.4, 2.6, 4, EISEN, M.Metal) end
	end
	tisch(24, 14.5, 7, 3.4, HOLZ, true)
	if platz(-30, 17, 3, 3, 6) then
		walze(-30, 17, 0, 1.3, 2, c(150, 86, 60), M.Concrete)
		B.teil("Zmzier", V(4, 4, 4), CFrame.new(-30, R.y + 4.4, 17), c(74, 112, 58), M.Grass, false, nil, "kugel")
	end
	raum("buero")
	for _, o in { { 45, -11 }, { 45, 10 }, { 71, -11 }, { 67.5, 8 } } do -- Schreibtische zu zweit
		if platz(o[1], o[2], 9, 7, 5) then
			for _, e in { -1, 1 } do
				k(o[1], o[2] + e * 1.7, 2.5, 9, 0.35, 3.2, c(196, 176, 142), M.WoodPlanks)
				k(o[1] + e * 2.2, o[2] + e * 1.4, 2.85, 2.4, 1.6, 0.3, DUNKEL, M.SmoothPlastic)
				zier(o[1] + e * 2.2, o[2] + e * 1.58, 3, 2.1, 1.3, 0.1, c(150, 200, 235), M.Neon)
				k(o[1] + e * 4, o[2], 0, 0.8, 2.5, 6.2, c(150, 152, 150), M.Metal)
			end
			zier(o[1], o[2], 2.8, 9, 1.8, 0.2, c(92, 108, 128), M.Fabric)
		end
	end
	raum("pruef")
	if platz(111, 0, 20, 9, 10) then -- Prüfstand: ein Triebwerk auf Böcken
		k(105, 0, 0, 2, 4, 7, c(206, 128, 42), M.Metal)
		k(117, 0, 0, 2, 4, 7, c(206, 128, 42), M.Metal)
		rolle(110, 0, 6, 2.8, 14, true, c(170, 174, 178), M.Metal, true)
		rolle(118.6, 0, 6, 3.6, 3.6, true, c(96, 90, 88), M.Metal, true)
		rolle(120.5, 0, 6, 2.6, 0.3, true, c(255, 130, 60), M.Neon, false)
		for _, x in { 105, 109, 113 } do rolle(x, 0, 6, 3, 0.5, true, EISEN, M.Metal, false) end
	end
	if platz(131, 0, 2, 13, 9) then k(131, 0, 0, 1.4, 8, 13, c(112, 104, 98), M.Metal, "BD_Rostblech") end
	pult(97, 12, 9, true, 1, c(120, 124, 126), c(255, 190, 90))
	maschine(100, -15, 7, 5, 8, c(150, 152, 146))
	kisten(129, 19, 2)
	rohr(82, -10, 143, -10, 14.2, 0.8, c(206, 128, 42))
	raum("funk")
	pult(-127, 46, 13, true, -1, c(84, 96, 74), c(130, 255, 150))
	for _, o in { { -137, 62 }, { -120, 58 } } do
		if platz(o[1], o[2], 6, 4, 9) then
			k(o[1], o[2], 0, 6, 9, 3.6, c(74, 84, 66), M.Metal, BL)
			for i = 0, 3 do for _, e in { -1, 1 } do zier(o[1] - 1.5 + i, o[2] + e * 1.85, 6 - i % 2, 0.5, 0.5, 0.15, if i % 2 == 0 then c(255, 190, 80) else c(120, 255, 150), M.Neon) end end
		end
	end
	if platz(-129, 60, 3, 3, 14) then
		walze(-129, 60, 0, 0.5, 15, EISEN, M.Metal)
		for i = 1, 4 do zier(-129, 60, 4 + i * 2.4, 4.4 - i * 0.7, 0.3, 0.3, HELL, M.Metal) end
	end
	raum("training")
	if platz(-60, 49, 17, 17, 6) then -- Ring
		k(-60, 49, 0, 17, 1.8, 17, c(62, 84, 120), M.Fabric)
		zier(-60, 49, 1.8, 15.5, 0.08, 15.5, c(196, 190, 172), M.Fabric)
		for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do k(-60 + e[1] * 7.8, 49 + e[2] * 7.8, 1.8, 0.7, 4, 0.7, c(170, 60, 50), M.Metal) end
		for _, y in { 3.2, 4.6 } do
			for _, e in { -1, 1 } do zier(-60, 49 + e * 7.8, y, 15.6, 0.2, 0.2, c(226, 222, 208), M.Fabric); zier(-60 + e * 7.8, 49, y, 0.2, 0.2, 15.6, c(226, 222, 208), M.Fabric) end
		end
	end
	for _, z in { 38, 50 } do -- Sandsäcke
		if platz(-34, z, 3, 3, 9) then
			walze(-34, z, 1.6, 1.4, 5.4, c(120, 62, 46), M.Fabric)
			zier(-34, z, 7, 0.2, 9, 0.2, DUNKEL, M.Metal)
		end
	end
	if platz(-82, 55, 5, 12, 4) then -- Hanteln
		k(-82, 55, 0, 4.4, 2.4, 11.6, DUNKEL, M.Metal)
		for i = -2, 2 do rolle(-82, 55 + i * 2.3, 3, 0.7, 3.4, true, c(60, 62, 66), M.Metal, true) end
	end
	if platz(-28, 63, 9, 5, 1) then k(-28, 63, 0, 9, 0.5, 5, c(54, 108, 118), M.Fabric) end
	raum("modell")
	if platz(33, 49, 22, 11, 6) then -- Modellstadt
		k(33, 49, 0, 21, 2.4, 10, c(150, 108, 70), M.WoodPlanks)
		k(33, 49, 2.4, 22, 0.4, 11, c(96, 128, 82), M.SmoothPlastic)
		for i = 0, 9 do k(24.5 + (i % 5) * 4.3, 46.6 + math.floor(i / 5) * 4.8, 2.8, 2, 1.2 + (i * 7 % 5) * 0.5, 2, if i % 3 == 0 then c(200, 188, 164) elseif i % 3 == 1 then c(156, 92, 70) else c(130, 150, 164), M.SmoothPlastic) end
		zier(33, 49, 2.82, 21, 0.06, 1, c(70, 72, 76), M.SmoothPlastic)
	end
	tisch(10, 52, 5, 11, HOLZ)
	tisch(56, 50, 5, 11, HOLZ)
	tisch(24, 66, 9, 4, HOLZ)
	regal(33, 29.5, 15, true, c(196, 142, 72), 2)
	raum("archiv")
	for i, x in { 91, 100 } do regal(x, 46.5, 21, false, c(110, 82, 58), i) end
	for i, x in { 123, 132 } do regal(x, 55, 21, false, c(110, 82, 58), i + 1) end
	tisch(111.5, 52, 5, 9, HOLZ)

	raum("training")
	tisch(-36, 80, 9, 3, HOLZ)
	regal(-69, 82.5, 9, true, c(90, 96, 104), 2)
	raum("modell")
	kisten(8, 78, 2)
	regal(21, 82.5, 7, true, c(196, 142, 72), 1)
	raum("archiv")
	regal(132, 34, 9, true, c(110, 82, 58), 2)
	tisch(112, 76, 8, 4, HOLZ)
	raum("labor")
	regal(-127, -22.6, 5, true, c(150, 170, 176), 3)
	tisch(-110, 19.5, 9, 4, c(214, 220, 220))
	raum("leit")
	regal(103, -80, 7, true, c(70, 84, 100), 1)
	kisten(103, -36, 2)
	raum("funk")
	kisten(-137, 80, 2)
	raum("server")
	kisten(114, -80, 3)
	-- ---- Dach ----
	raum("dachw")
	for _, i in { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 } do -- Ring des Landeplatzes
		local w = i / 12 * 2 * math.pi
		B.teil("Zmzier", V(5.4, 0.06, 1), CFrame.new(-112 + math.sin(w) * 13, R.y + 0.04, math.cos(w) * 13) * CFrame.Angles(0, w, 0), c(226, 190, 80), M.SmoothPlastic, false)
	end
	for _, o in { { -88, -15, 9, 6, 5 }, { -48, 12, 11, 7, 6 }, { -36, -12, 7, 7, 5 }, { -14, 9, 6, 9, 5 } } do -- Lüfter
		if platz(o[1], o[2], o[3], o[4], o[5]) then
			k(o[1], o[2], 0, o[3], o[5], o[4], c(158, 164, 166), M.Metal, BL)
			walze(o[1], o[2], o[5], 2.2, 0.5, DUNKEL, M.Metal)
			for _, e in { -1, 1 } do zier(o[1], o[2] + e * o[4] / 2, o[5] * 0.3, o[3] * 0.7, o[5] * 0.45, 0.15, DUNKEL, M.Metal) end
		end
	end
	if platz(-22, -14, 4, 4, 14) then
		walze(-22, -14, 0, 0.5, 20, EISEN, M.Metal)
		k(-22, -14, 0, 4, 1, 4, DUNKEL, M.Metal)
		zier(-22, -14, 20, 1, 1, 1, c(255, 70, 60), M.Neon)
	end
	raum("dacho")
	for _, x in { 57, 95, 124 } do -- Kühltürme
		local z = -3
		if platz(x, z, 18, 18, 14) then
			walze(x, z, 0, 9, 3, c(120, 118, 114), M.Concrete, BW)
			walze(x, z, 3, 8.2, 11, c(172, 170, 164), M.Concrete, BW)
			walze(x, z, 14, 8.7, 0.9, c(150, 66, 50), M.Metal)
			walze(x, z, 14.9, 6.6, 0.1, c(40, 44, 48), M.SmoothPlastic)
		end
	end
	if platz(38, -13, 9, 6, 5) then
		k(38, -13, 0, 9, 5, 6, c(158, 164, 166), M.Metal, BL)
		walze(38, -13, 5, 2.2, 0.5, DUNKEL, M.Metal)
	end
	kisten(110, 14, 3)
	for _, o in { { "dachw", -70, -22.5 }, { "dachw", -121, 22.5 }, { "dachw", -6, -22.5 }, { "dacho", 76, -22 }, { "dacho", 138, 21 }, { "dacho", 40, 22.6 } } do -- Dachleuchten
		raum(o[1] :: string)
		local x, z = o[2] :: number, o[3] :: number
		if platz(x, z, 1.4, 1.4, 9) then
			walze(x, z, 0, 0.35, 9, DUNKEL, M.Metal)
			local l = zier(x, z, 9, 2.4, 0.5, 2.4, c(255, 236, 200), M.Neon)
			l.Name = "Zmlampe"
			local p = Instance.new("PointLight")
			p.Range, p.Brightness, p.Color, p.Shadows = 38, 0.7, c(255, 236, 200), false
			p.Parent = l
		end
	end

	-- ---- Keller ----
	raum("kuehl")
	for i, x in { -131, -122 } do regal(x, -1, 24, false, c(150, 178, 194), i) end
	for i, x in { -103, -94 } do regal(x, -2, 21, false, c(150, 178, 194), i + 2) end
	for i = 0, 4 do -- Eisblöcke und Reif
		local x, z = -139 + i * 9.5, 20.5
		if math.abs(x + 114) > 8 and platz(x, z, 4.6, 3.6, 3) then k(x, z, 0, 4.4, 2.8, 3.4, c(176, 218, 236), M.Ice).Transparency = 0.15 end
	end
	rohr(-143, 14, -85, 14, 14.2, 0.9, c(196, 214, 224))
	raum("vorrat")
	regal(-57, -2, 24, false, c(120, 96, 66), 1)
	regal(-49, -2, 21, false, c(120, 96, 66), 3)
	regal(-25, -4, 21, false, c(120, 96, 66), 2)
	faesser(-23, 17, c(120, 96, 66), c(96, 120, 130))
	kisten(-46, 18.5, 1)
	saeule(-33, -6)
	raum("pumpe")
	for _, o in { { 42, -4 }, { 60, -4 } } do -- Pumpen
		if platz(o[1], o[2], 9, 11, 7) then
			k(o[1], o[2], 0, 9, 1, 11, DUNKEL, M.Metal)
			rolle(o[1], o[2] - 1.5, 3.8, 2.8, 7, false, c(48, 98, 108), M.Metal, true)
			rolle(o[1], o[2] + 3.8, 3.4, 2, 3, false, c(196, 150, 48), M.Metal, true)
			walze(o[1], o[2] - 1.5, 6.4, 1.1, 9.6, c(48, 98, 108), M.Metal)
		end
	end
	tank(20, 14, 4, 11, c(120, 142, 142))
	tank(29, -14, 4, 11, c(120, 142, 142))
	tank(73, -6, 4, 11, c(120, 142, 142))
	rohr(1, -8, 80, -8, 14, 1.1, c(48, 98, 108))
	rohr(1, 12, 80, 12, 14, 0.7, c(196, 150, 48))
	if platz(56, 16, 12, 4, 4) then -- Rohrstück auf Böcken
		rolle(56, 16, 2.4, 1.6, 12, true, c(48, 98, 108), M.Metal, true)
		for _, e in { -4, 4 } do k(56 + e, 16, 0, 1, 1.2, 3.4, DUNKEL, M.Metal) end
	end
	raum("teile")
	for i, x in { 110, 119, 130 } do regal(x, if i == 3 then -2 else -4, 21, false, c(98, 104, 68), i) end
	kisten(134, 13, 2)
	raum("bahn")
	-- Gleise im Boden, darauf zwei Wagen
	for _, z in { 48.6, 53.4 } do zier(-72, z, 0.02, 142, 0.22, 0.5, c(130, 126, 122), M.Metal) end
	for i = 0, 23 do zier(-141 + i * 6, 51, 0.01, 1.6, 0.1, 7.6, c(84, 70, 58), M.WoodPlanks) end
	for _, o in { { -93, 36 }, { -42, 24 } } do
		local x, l = o[1], o[2]
		if platz(x, 51, l, 9, 10) then
			k(x, 51, 0.6, l - 1, 1, 7, DUNKEL, M.Metal)
			k(x, 51, 1.6, l, 3, 9, c(38, 104, 96), M.Metal, BL)
			k(x, 51, 4.6, l - 0.6, 3.2, 8.6, c(48, 62, 68), M.Glass)
			k(x, 51, 7.8, l, 1.6, 9, c(206, 200, 184), M.Metal, BL)
			local n = math.floor(l / 6)
			for i = 0, n do
				local q = x - l / 2 + 0.5 + (l - 1) * i / n
				zier(q, 51, 4.6, 0.9, 3.2, 9.06, c(206, 200, 184), M.Metal)
			end
			zier(x, 51, 4, l + 0.06, 0.5, 9.08, c(214, 168, 60), M.SmoothPlastic)
		end
	end
	for _, x in { -126, -102, -57, -27 } do saeule(x, 39) end
	for _, z in { 44.4, 57.6 } do zier(-72, z, 0.03, 142, 0.05, 0.8, c(214, 178, 70), M.SmoothPlastic) end
	for _, x in { -104, -45 } do
		if platz(x, 66, 9, 2, 3) then
			k(x, 66, 1.3, 9, 0.4, 1.8, c(150, 92, 58), M.WoodPlanks)
			k(x, 66, 0, 7, 1.3, 0.7, EISEN, M.Metal)
		end
	end
	raum("tunnel")
	for _, z in { 48.6, 53.4 } do zier(72, z, 0.02, 142, 0.22, 0.5, c(130, 126, 122), M.Metal) end
	for i = 0, 23 do zier(3 + i * 6, 51, 0.01, 1.6, 0.1, 7.6, c(84, 70, 58), M.WoodPlanks) end
	if platz(60, 51, 26, 8, 8) then -- offener Güterwagen mit Schotter
		k(60, 51, 0.6, 25, 1, 6, DUNKEL, M.Metal)
		k(60, 51, 1.6, 26, 3.6, 8, c(120, 84, 66), M.Metal, "BD_Rostblech")
		B.teil("Moebel", V(23, 2.4, 6.4), CFrame.new(60, R.y + 5.6, 51) * CFrame.Angles(0.04, 0.02, 0.05), c(112, 106, 98), M.Slate, true)
		for i = -4, 4 do zier(60 + i * 3, 51, 1.6, 0.5, 3.6, 8.2, c(92, 66, 54), M.Metal) end
	end
	container(112, 58, true, c(120, 112, 66))
	faesser(22, 38, c(170, 120, 52))
	kisten(24, 66, 1)
	kisten(97, 41, 2)
	for i = 0, 5 do -- Tragbögen
		local x = 12 + i * 24
		zier(x, 51, 14.6, 1.4, 1.4, 49, c(92, 84, 76), M.Metal)
		for _, z in { 27, 75 } do zier(x, z, 0, 1.4, 16, 1, c(92, 84, 76), M.Metal) end
	end
	raum("heiz")
	for _, o in { { -45, -57 }, { -10, -57 } } do -- Kessel
		if platz(o[1], o[2], 20, 9, 9) then
			k(o[1], o[2], 0, 18, 1.4, 7, c(96, 72, 60), M.Brick, ZI)
			rolle(o[1], o[2], 5, 3.8, 18, true, c(120, 78, 62), M.Metal, true)
			for _, e in { -7, 0, 7 } do rolle(o[1] + e, o[2], 5, 4, 0.7, true, EISEN, M.Metal, false) end
			rolle(o[1] - 9.2, o[2], 4.2, 1.7, 0.8, true, c(255, 130, 50), M.Neon, false)
			walze(o[1] + 5, o[2], 8.4, 1, 7.6, EISEN, M.Metal)
		end
	end
	kisten(-15, -36, 1)
	faesser(-57, -38, c(120, 78, 62), c(80, 84, 88))
	tank(10, -62, 4, 12, c(142, 108, 90))
	rohr(-68, -46, 20, -46, 14, 1, c(150, 92, 58))
	rohr(-68, -68, 20, -68, 13.6, 0.7, EISEN)

	-- ---- Einstiege ----
	for _, e in ZK.EINSTIEGE do ZR.einstieg(B, e) end
end


-- Woher die Zombies kommen: vernageltes Fenster, offener Lüftungsschacht, Loch mit Schutt, Gully. Flach an der Wand, niemand stößt daran
function ZR.einstieg(B: any, e: ZK.Einstieg)
	local cf = CFrame.new(e.pos) * CFrame.Angles(0, math.rad(e.blick), 0) * CFrame.new(0, 0, if e.art == "gully" then 0 else 2.4) -- Wandfläche; nach vorn (-Z) in den Raum
	local function z(g: Vector3, o: CFrame, f: Color3, st: Enum.Material) B.teil("Einstieg", g, cf * o, f, st, false) end
	local SCHWARZ = c(16, 17, 19)
	if e.art == "gully" then
		B.teil("Einstieg", V(0.12, 5.4, 5.4), CFrame.new(e.pos + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2), c(74, 76, 80), M.DiamondPlate, false, nil, "rohr")
		B.teil("Einstieg", V(0.14, 4.4, 4.4), CFrame.new(e.pos + V(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2), SCHWARZ, M.SmoothPlastic, false, nil, "rohr")
		B.teil("Einstieg", V(4.2, 0.35, 4.2), CFrame.new(e.pos + V(3.4, 0.4, 1.2)) * CFrame.Angles(0.05, 0.4, 0.16), c(92, 94, 98), M.DiamondPlate, false)
	elseif e.art == "fenster" then
		z(V(5.4, 6.4, 0.2), CFrame.new(0, 5, -0.05), SCHWARZ, M.SmoothPlastic)
		for _, s2 in { -1, 1 } do z(V(0.5, 7, 0.5), CFrame.new(s2 * 2.8, 5, -0.15), c(104, 92, 76), M.WoodPlanks) end
		z(V(6.2, 0.6, 0.8), CFrame.new(0, 1.6, -0.3), c(104, 92, 76), M.WoodPlanks)
		z(V(6.4, 0.9, 0.3), CFrame.new(0, 6.6, -0.35) * CFrame.Angles(0, 0, 0.16), HOLZ, M.WoodPlanks)
		z(V(6.4, 0.9, 0.3), CFrame.new(0.2, 4.2, -0.4) * CFrame.Angles(0, 0, -0.24), KARTON, M.WoodPlanks)
	elseif e.art == "schacht" then
		z(V(5, 5, 0.2), CFrame.new(0, 2.6, -0.05), SCHWARZ, M.SmoothPlastic)
		for _, s2 in { -1, 1 } do z(V(0.5, 5.4, 0.6), CFrame.new(s2 * 2.6, 2.7, -0.2), HELL, M.Metal) end
		z(V(5.7, 0.5, 0.6), CFrame.new(0, 5.3, -0.2), HELL, M.Metal)
		z(V(4.8, 4.6, 0.25), CFrame.new(3.9, 2.3, -0.45) * CFrame.Angles(0, 0, 0.3), EISEN, M.DiamondPlate) -- das abgerissene Gitter lehnt daneben
	else
		z(V(6, 6.4, 0.2), CFrame.new(0, 3.2, -0.05), SCHWARZ, M.SmoothPlastic)
		for i, o in { { -3, 1, 2.6 }, { 3.1, 0.8, 2.2 }, { -2.8, 3.6, 1.9 }, { 2.9, 3.4, 2.2 }, { -1.4, 6.4, 2.4 }, { 1.6, 6.3, 2 }, { 0, 0.3, 1.4 } } do
			z(V(o[3], o[3] * 0.8, 1), CFrame.new(o[1], o[2], -0.3) * CFrame.Angles(0.2, 0.2 * i, i * 0.7), c(120 + i * 3, 112 + i * 2, 102), M.Concrete)
		end
	end
end

-- Was man vom Dach und über die Mauern des Hofs sieht: Nachbarwerk, Schlote, Wasserturm, Bäume. Alles weit weg, niemand kommt dorthin, darum ist nichts davon fest
function ZR.ferne(B: any)
	local M = Enum.Material
	local V = Vector3.new
	local function k(x: number, z: number, y: number, b: number, h: number, t: number, f: Color3, m: Enum.Material) return B.teil("Fern", V(b, h, t), CFrame.new(x, y + h / 2, z), f, m, false) end
	local function rund(x: number, z: number, y: number, r: number, h: number, f: Color3, m: Enum.Material) return B.teil("Fern", V(h, r * 2, r * 2), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), f, m, false, nil, "rohr") end
	local LICHT, ROT = c(255, 206, 130), c(255, 70, 60)
	-- Hallen mit Sägezahndach: x, z, Breite, Höhe, Tiefe, schaut nach (1 = +z, -1 = -z)
	for i, h in { { -120, -190, 96, 26, 44, 1 }, { 4, -214, 120, 34, 50, 1 }, { 132, -186, 88, 22, 40, 1 }, { -150, 192, 90, 24, 44, -1 }, { -20, 204, 110, 30, 46, -1 }, { 118, 190, 100, 26, 44, -1 } } do
		local x, z, b, hh, t, s = h[1], h[2], h[3], h[4], h[5], h[6]
		local f = c(70 + i * 5, 66 + i * 3, 72 + (i % 3) * 8)
		k(x, z, -1, b, hh + 1, t, f, M.Brick)
		local n = math.floor(b / 24)
		for j = 1, n do
			local xx = x - b / 2 + (j - 0.5) * b / n
			B.teil("Fern", V(t, 9, b / n), CFrame.new(xx, hh + 4.5, z) * CFrame.Angles(0, math.pi / 2, 0), c(58, 62, 70), M.Metal, false, nil, "keil")
			-- jedes zweite, dritte Fenster hat noch Licht
			k(xx, z + s * (t / 2 + 0.1), hh * 0.45, b / n * 0.6, hh * 0.28, 0.4, if (i + j) % 3 == 0 then LICHT else c(38, 46, 58), if (i + j) % 3 == 0 then M.Neon else M.Glass)
		end
	end
	for _, o in { { -226, -40, 30, 15 }, { -230, 40, 24, 13 }, { 228, -46, 36, 14 }, { 232, 34, 26, 15 } } do -- Silos und Speicher links und rechts
		for i = -1, 1 do rund(o[1], o[2] + i * o[4] * 1.9, -1, o[4] * 0.9, o[3] + (i + 1) * 3, c(104, 108, 112), M.Metal) end
		k(o[1], o[2], o[3] + 6, 8, 5, o[4] * 5, c(66, 70, 78), M.Metal)
	end
	for i, o in { { -66, -226, 92, 5 }, { -48, -232, 78, 4.4 }, { 82, -236, 104, 5.6 }, { 60, 232, 84, 4.8 }, { -92, 238, 96, 5.2 }, { 246, -4, 88, 5 } } do -- Schlote mit rotem Licht an der Spitze
		rund(o[1], o[2], -1, o[4], o[3], c(122, 84, 72), M.Brick)
		rund(o[1], o[2], o[3] - 14, o[4] + 0.15, 6, c(196, 190, 180), M.Concrete)
		rund(o[1], o[2], o[3] - 1, o[4] + 0.5, 1.6, c(62, 58, 60), M.Concrete)
		if i % 2 == 1 then k(o[1], o[2], o[3] + 0.6, 1.6, 1.6, 1.6, ROT, M.Neon) end
	end
	for _, o in { { 196, 118 }, { -204, -112 } } do -- Wassertürme
		for _, e in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do k(o[1] + e[1] * 7, o[2] + e[2] * 7, -1, 1.4, 45, 1.4, c(72, 76, 84), M.Metal) end
		for _, y in { 14, 29 } do
			for _, e in { -1, 1 } do
				k(o[1], o[2] + e * 7, y, 14, 0.9, 0.9, c(72, 76, 84), M.Metal)
				k(o[1] + e * 7, o[2], y, 0.9, 0.9, 14, c(72, 76, 84), M.Metal)
			end
		end
		rund(o[1], o[2], 44, 11.5, 16, c(112, 128, 132), M.Metal)
		rund(o[1], o[2], 60, 8, 3, c(84, 94, 100), M.Metal)
		k(o[1], o[2], 63, 1.4, 1.4, 1.4, ROT, M.Neon)
	end
	-- Baumreihen zwischen Werk und Nachbarn
	for i = 0, 33 do
		local x = -196 + i * 12 + (i * 7 % 5)
		for _, z in { -128 - (i * 13 % 17), 126 + (i * 11 % 19) } do
			if (i + (if z > 0 then 2 else 0)) % 4 == 3 then continue end
			local h = 13 + (i * 5 % 7)
			k(x, z, -1, 1.3, h * 0.6, 1.3, c(72, 56, 44), M.Wood)
			B.teil("Fern", V(h * 0.72, h * 0.72, h * 0.72), CFrame.new(x, h * 0.78, z), c(44 + i % 3 * 6, 66 + i % 4 * 5, 48), M.Grass, false, nil, "kugel")
			B.teil("Fern", V(h * 0.5, h * 0.5, h * 0.5), CFrame.new(x + h * 0.2, h * 0.58, z + 1), c(38, 58, 44), M.Grass, false, nil, "kugel")
		end
	end
end

-- ---------- Was an Wänden und Decken hängt ----------
-- Pfeiler, Leitungen, Schaltkästen, Lüftungsgitter, Aushänge und Deckenträger. Alles liegt flach an (höchstens einen halben Stud tief) und ist darum nicht fest.
-- Türen, Einstiege und Kaufplätze bleiben frei
function ZR.wandschmuck(B: any)
	local V = Vector3.new
	local D = ZK.WAND
	local BUERO = { buero = true, leit = true, archiv = true, ruhe = true, labor = true, modell = true, kantine = true, training = true } :: { [string]: boolean }
	for id, r in ZK.RAEUME do
		if r.himmel then continue end
		local s = STIL[r.stil]
		local dunkler, heller = s.wand:Lerp(Color3.new(0, 0, 0), 0.22), s.wand:Lerp(Color3.new(1, 1, 1), 0.12)
		local saat = string.byte(id, 1) + #id * 3
		for seite = 1, 4 do
			if id == "galerie" and seite == 3 then continue end
			local quer = seite <= 2
			local wo = if seite == 1 then r.x0 + D elseif seite == 2 then r.x1 - D elseif seite == 3 then r.z0 + D else r.z1 - D
			local rein = if seite == 1 or seite == 3 then 1 else -1
			local von, bis = (if quer then r.z0 else r.x0) + D, (if quer then r.z1 else r.x1) - D
			-- ein flaches Teil an der Wand: längs, Unterkante, Breite, Höhe, Tiefe, Abstand davor
			local function an(l: number, y: number, b: number, h: number, t: number, vor: number, f: Color3, st: Enum.Material): BasePart
				local o = wo + rein * (vor + t / 2)
				return B.teil("Zmwand", if quer then V(t, h, b) else V(b, h, t), CFrame.new(if quer then o else l, r.y + y + h / 2, if quer then l else o), f, st, false)
			end
			-- was hier schon ist: { Mitte, halbe Breite, bis zu welcher Höhe }
			local weg: { { number } } = {}
			for _, liste in { ZK.TUEREN, ZK.DURCHGAENGE } do
				for _, t in liste do
					if (t.a == id or t.b == id) and t.quer == quer and math.abs((if quer then t.pos.X else t.pos.Z) - (wo - rein * D)) < 0.2 then table.insert(weg, { if quer then t.pos.Z else t.pos.X, t.breite / 2 + 1.4 }) end
				end
			end
			for _, e in ZK.EINSTIEGE do
				if e.raum == id and e.art ~= "gully" and math.abs((if quer then e.pos.X else e.pos.Z) - wo) < 4 then table.insert(weg, { if quer then e.pos.Z else e.pos.X, 4.6 }) end
			end
			for _, k in ZK.PLAETZE do
				if k.raum == id and k.wand and math.abs((if quer then k.pos.X else k.pos.Z) - wo) < 0.2 then table.insert(weg, { if quer then k.pos.Z else k.pos.X, ZK.MASS[k.art].b / 2 + 0.6 }) end
			end
			local function frei(l: number, b: number): boolean
				if l - b / 2 < von + 0.2 or l + b / 2 > bis - 0.2 then return false end
				for _, w in weg do if math.abs(l - w[1]) < w[2] + b / 2 then return false end end
				return true
			end
			-- Leitung über den Türen, die ganze Wand entlang, darunter ein schmales Kabel
			an((von + bis) / 2, 12.3, bis - von, 0.55, 0.45, 0.02, if s.sockel then (s.sockel :: Color3):Lerp(heller, 0.25) else EISEN, M.Metal)
			an((von + bis) / 2, 11.8, bis - von, 0.16, 0.16, 0.02, DUNKEL, M.SmoothPlastic)
			local n = math.max(2, math.floor((bis - von) / 11 + 0.5))
			for i = 0, n do
				local l = von + (bis - von) * i / n
				if i > 0 and i < n and frei(l, 1.2) then
					an(l, 0, 1.2, 16, 0.42, 0, dunkler, M.Concrete)
					an(l, 0, 1.5, 0.9, 0.5, 0, DUNKEL, M.Metal)
				end
				if i == n then break end
				local m = l + (bis - von) / n / 2
				saat = (saat * 31 + 17) % 97
				local was = saat % 6
				if was == 0 and frei(m, 3) then -- Schaltkasten mit Lämpchen und Zuleitung
					an(m, 4, 2.4, 3.2, 0.45, 0.02, c(132, 140, 142), M.Metal)
					an(m, 7.2, 0.3, 4.6, 0.25, 0.02, EISEN, M.Metal)
					an(m - 0.6, 6.4, 0.3, 0.3, 0.1, 0.46, c(120, 255, 150), M.Neon)
					an(m, 6.4, 0.3, 0.3, 0.1, 0.46, c(255, 170, 70), M.Neon)
				elseif was == 1 and frei(m, 4.4) then -- Lüftungsgitter
					an(m, 8.4, 4, 2.4, 0.3, 0.02, EISEN, M.Metal)
					for e = 0, 2 do an(m, 8.75 + e * 0.65, 3.5, 0.32, 0.12, 0.3, DUNKEL, M.Metal) end
				elseif was == 2 and frei(m, 5) then -- Aushang: Tafel mit Zetteln
					an(m, 4.4, 4.6, 3, 0.25, 0.02, if BUERO[id] then c(150, 112, 74) else c(92, 100, 104), if BUERO[id] then M.WoodPlanks else M.Metal)
					for e = -1, 1 do an(m + e * 1.35, 4.9 + (e * e) * 0.3, 1, 1.5, 0.06, 0.27, if e == 0 then c(236, 226, 196) elseif e < 0 then c(206, 222, 230) else c(228, 204, 170), M.SmoothPlastic) end
				elseif was == 3 and frei(m, 2) then -- Fallrohr
					an(m, 0, 0.6, 12.3, 0.45, 0.02, EISEN, M.Metal)
					for _, y in { 2.6, 7.4 } do an(m, y, 1, 0.35, 0.5, 0.02, DUNKEL, M.Metal) end
				elseif was == 4 and frei(m, 6) then -- Blechfeld mit Sicken oder ein Bilderrahmen
					if BUERO[id] then
						an(m, 5, 4.2, 3.2, 0.3, 0.02, c(74, 60, 48), M.WoodPlanks)
						an(m, 5.3, 3.6, 2.6, 0.08, 0.31, c(116, 150, 158), M.SmoothPlastic)
						an(m, 5.3, 3.6, 1, 0.05, 0.38, c(96, 122, 88), M.SmoothPlastic)
					else
						an(m, 4.2, 5.4, 5.2, 0.22, 0.02, heller, M.Metal)
						for e = -1, 1 do an(m + e * 1.6, 4.5, 0.3, 4.6, 0.12, 0.24, dunkler, M.Metal) end
					end
				elseif was == 5 and frei(m, 2.6) then -- Schlauchrolle
					local o = wo + rein * 0.25
					B.teil("Zmwand", V(0.5, 2.4, 2.4), CFrame.new(if quer then o else m, r.y + 5.4, if quer then m else o) * CFrame.Angles(0, if quer then 0 else math.pi / 2, 0), c(142, 58, 48), M.Metal, false, nil, "rohr")
					B.teil("Zmwand", V(0.6, 1, 1), CFrame.new(if quer then o else m, r.y + 5.4, if quer then m else o) * CFrame.Angles(0, if quer then 0 else math.pi / 2, 0), DUNKEL, M.Metal, false, nil, "rohr")
				end
			end
		end
		-- Träger unter der Decke, quer zur längeren Seite
		if id ~= "giess" then
			local lang = r.x1 - r.x0 >= r.z1 - r.z0
			local a, b = if lang then r.x0 else r.z0, if lang then r.x1 else r.z1
			local n = math.max(2, math.floor((b - a) / 17 + 0.5))
			for i = 1, n - 1 do
				local l = a + (b - a) * i / n
				B.teil("Zmwand", if lang then V(1.1, 0.8, r.z1 - r.z0 - 2) else V(r.x1 - r.x0 - 2, 0.8, 1.1), CFrame.new(if lang then l else (r.x0 + r.x1) / 2, r.y + 15.6, if lang then (r.z0 + r.z1) / 2 else l), dunkler:Lerp(Color3.new(0, 0, 0), 0.25), M.Metal, false)
			end
		end
	end
end

-- Flache Dinge auf dem Boden: Teppiche in den Zimmern, gemalte Laufwege in den Hallen, Roste und Fahrspuren. Keine Zeichen, nur Linien und Flächen
function ZR.bodenbild(B: any)
	local function flach(id: string, x: number, z: number, b: number, t: number, f: Color3, st: Enum.Material, hoch: number?)
		local y = hoch or 0.05
		B.teil("Zmzier", Vector3.new(b, y, t), CFrame.new(x, ZK.RAEUME[id].y + y / 2, z), f, st, false)
	end
	-- Teppich mit Rand
	local function teppich(id: string, x: number, z: number, b: number, t: number, f: Color3)
		flach(id, x, z, b, t, f:Lerp(Color3.new(0, 0, 0), 0.35), M.Fabric, 0.05)
		flach(id, x, z, b - 1.2, t - 1.2, f, M.Fabric, 0.08)
	end
	-- Rahmen aus vier Streifen, ab = Abstand von der Wand
	local function rahmen(id: string, ab: number, f: Color3)
		local r = ZK.RAEUME[id]
		local x, z, b, t = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.x1 - r.x0 - 2 * ab, r.z1 - r.z0 - 2 * ab
		for _, e in { -1, 1 } do
			flach(id, x, z + e * t / 2, b, 0.4, f, M.Concrete)
			flach(id, x + e * b / 2, z, 0.4, t, f, M.Concrete)
		end
	end
	local GELB, WEISS = c(206, 164, 52), c(196, 200, 200)
	for id, f in { halle = GELB, giess = GELB, band = GELB, kraft = GELB, lager = WEISS, werk = WEISS, lade = GELB, fuhr = WEISS, pruef = GELB, pumpe = GELB, heiz = GELB, lack = WEISS } :: { [string]: Color3 } do rahmen(id, 7, f) end
	teppich("ruhe", -8, 12, 20, 13, c(150, 66, 54))
	teppich("ruhe", 18, -14, 13, 11, c(70, 104, 112))
	teppich("buero", 57, 0, 26, 9, c(82, 100, 126))
	teppich("leit", 80, -42, 22, 10, c(60, 78, 100))
	teppich("archiv", 116, 60, 9, 34, c(122, 70, 52))
	teppich("modell", 33, 71, 20, 9, c(74, 108, 86))
	teppich("funk", -127, 66, 16, 12, c(110, 88, 60))
	for i = -1, 1 do flach("training", -55 + i * 9, 72, 8, 9, if i == 0 then c(60, 96, 140) else c(156, 58, 48), M.Rubber, 0.12) end
	-- Tunnel und Bahnsteig: heller Rand am Gleis entlang, Abläufe
	for _, z in { 33, 80 } do
		flach("tunnel", 72, z, 138, 0.5, WEISS, M.Concrete)
		flach("bahn", -72, z, 138, 0.5, WEISS, M.Concrete)
	end
	-- Dach: Nähte der Dachbahnen, Laufroste
	for _, id in { "dachw", "dacho" } do
		local r = ZK.RAEUME[id]
		for i = 1, 8 do flach(id, r.x0 + (r.x1 - r.x0) * i / 9, 0, 0.5, r.z1 - r.z0 - 2, c(58, 62, 70), M.Slate) end
		flach(id, (r.x0 + r.x1) / 2, 18, r.x1 - r.x0 - 4, 3, c(112, 118, 124), M.DiamondPlate, 0.1)
	end
end

return ZR
