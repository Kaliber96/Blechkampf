--!strict
-- Baut den Hubschrauber der Flucht: ein zusammengeflickter Lastenflieger aus der Schrottwelt. Maße in Studs, vorn −Z, links −X, y 0 = Unterkante der Kufen.
-- Jeder Teil nennt die Grafikstufe, ab der er da ist (1 Niedrig, 2 Mittel, 3 Hoch). Bewegt wird alles in Fluchtbild.luau.
local rgb = Color3.fromRGB
local M = Enum.Material
local LACK, LACK2, FLICK, FLICK2 = rgb(86, 104, 92), rgb(68, 84, 76), rgb(158, 86, 46), rgb(112, 122, 134)
local DUNKEL, STAHL, HELL = rgb(38, 42, 48), rgb(120, 126, 134), rgb(196, 200, 204)
local GLASBLAU, WARM, POLSTER = rgb(96, 150, 170), rgb(255, 214, 150), rgb(120, 66, 40)

export type Gruppe = { teile: { BasePart }, orte: { CFrame }, um: CFrame }
export type Hub = {
	modell: Model, fest: Gruppe, haupt: Gruppe, heck: Gruppe, lampe: Gruppe, scheibe: BasePart, heckscheibe: BasePart, blaetter: { BasePart }, strahler: SpotLight?, innen: PointLight?, blink: BasePart, abgas: { Vector3 },
	kasten: { BasePart }, kegel: { BasePart }, alle: { BasePart }, ziele: { CFrame },
}

local B = {}
function B.bauen(stufe: number): Hub
	local modell = Instance.new("Model")
	modell.Name = "Fluchthubschrauber"
	local function gruppe(um: CFrame): Gruppe return { teile = {}, orte = {}, um = um } end
	local fest = gruppe(CFrame.new())
	local haupt = gruppe(CFrame.new(0, 9.35, 0.5))
	local heck = gruppe(CFrame.new(-0.75, 7.6, 19.4))
	local lampe = gruppe(CFrame.new(0, 1.75, -6.6))
	local kasten: { BasePart } = {}
	local function teil(g: Gruppe, ab: number, form: string, gr: { number }, o: { number }, farbe: Color3, stoff: Enum.Material, dreh: { number }?, durch: number?): any
		if stufe < ab then return nil end
		local p: any
		if form == "keil" then
			p = Instance.new("WedgePart")
		elseif form == "eck" then
			p = Instance.new("Part")
			p.Shape = Enum.PartType.CornerWedge
		else
			p = Instance.new("Part")
			if form == "walze" then p.Shape = Enum.PartType.Cylinder elseif form == "kugel" then p.Shape = Enum.PartType.Ball end
		end
		p.Name = "Hub"
		p.Size = Vector3.new(gr[1], gr[2], gr[3])
		p.Color, p.Material, p.Transparency = farbe, stoff, durch or 0
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
		p.CastShadow = stufe >= 2 and (durch or 0) < 0.3 and gr[1] * gr[2] * gr[3] > 1.5
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local d = dreh or { 0, 0, 0 }
		table.insert(g.teile, p)
		table.insert(g.orte, CFrame.new(o[1], o[2], o[3]) * CFrame.Angles(math.rad(d[1]), math.rad(d[2]), math.rad(d[3])))
		p.Parent = modell
		return p
	end
	local function f(...: any): any return teil(fest, ...) end

	-- ---- Kabine: Boden, Dach, rechte Wand mit Fenstern, offene linke Seite mit Rahmen ----
	table.insert(kasten, f(1, "block", { 6, 0.5, 9.4 }, { 0, 1.75, 0.5 }, LACK2, M.DiamondPlate))
	f(1, "block", { 5.4, 0.55, 9.4 }, { 0, 7.0, 0.5 }, LACK, M.Metal)
	f(1, "keil", { 9.4, 0.55, 0.9 }, { -2.85, 6.95, 0.5 }, LACK, M.Metal, { 0, -90, 0 })
	f(1, "keil", { 9.4, 0.55, 0.9 }, { 2.85, 6.95, 0.5 }, LACK, M.Metal, { 0, 90, 0 })
	table.insert(kasten, f(1, "block", { 0.35, 2.2, 9.4 }, { 2.95, 3.0, 0.5 }, LACK, M.Metal))
	f(1, "block", { 0.35, 0.7, 9.4 }, { 2.95, 6.4, 0.5 }, LACK, M.Metal)
	for _, z in { -3.9, 0.5, 4.9 } do f(1, "block", { 0.36, 2.1, 0.6 }, { 2.95, 5.1, z }, LACK, M.Metal) end
	for _, z in { -1.7, 2.7 } do f(1, "block", { 0.12, 1.9, 3.8 }, { 2.95, 5.1, z }, GLASBLAU, M.Glass, nil, 0.55) end
	for _, z in { -3.95, 4.95 } do f(1, "block", { 0.4, 5, 0.5 }, { -2.95, 4.4, z }, LACK, M.Metal) end
	f(1, "block", { 0.4, 0.45, 9.4 }, { -2.95, 6.7, 0.5 }, LACK2, M.Metal)
	f(1, "block", { 0.55, 0.3, 8.4 }, { -3.05, 1.95, 0.5 }, FLICK, M.CorrodedMetal) -- abgetretene Schwelle
	table.insert(kasten, f(1, "block", { 5.7, 5, 0.3 }, { 0, 4.4, 5.1 }, LACK2, M.Metal))
	-- Rückenbank, Halteschlaufen, Kisten
	f(1, "block", { 1.0, 0.5, 8.4 }, { 1.9, 2.75, 0.5 }, POLSTER, M.Leather)
	f(1, "block", { 0.3, 1.8, 8.4 }, { 2.6, 3.9, 0.5 }, POLSTER, M.Leather)
	f(2, "walze", { 8.8, 0.18, 0.18 }, { -1.5, 6.55, 0.5 }, HELL, M.Metal, { 0, 90, 0 })
	for i = 0, 3 do
		f(3, "block", { 0.12, 0.7, 0.35 }, { -1.5, 6.15, -2.7 + i * 2.1 }, FLICK, M.Leather)
		f(3, "block", { 0.9, 0.08, 0.12 }, { 1.9, 3.03, -2.4 + i * 1.9 }, DUNKEL, M.Leather)
	end
	f(2, "block", { 1.5, 1.2, 1.1 }, { 0.6, 2.6, 4.3 }, FLICK2, M.Metal)

	-- ---- Bug: Kanzel mit Glas, Nase, zwei Sitze, Pult ----
	table.insert(kasten, f(1, "block", { 5.6, 2.2, 3.2 }, { 0, 2.7, -5.7 }, LACK, M.Metal))
	f(1, "keil", { 5.6, 2.2, 2.6 }, { 0, 2.7, -8.55 }, LACK, M.Metal)
	f(1, "keil", { 5.0, 0.8, 2.4 }, { 0, 1.25, -7.9 }, LACK2, M.Metal, { 0, 0, 180 })
	f(1, "block", { 5.4, 0.5, 2.0 }, { 0, 7.0, -5.1 }, LACK, M.Metal)
	f(1, "keil", { 5.2, 3.0, 2.6 }, { 0, 5.3, -7.35 }, GLASBLAU, M.Glass, nil, 0.45)
	for _, x in { -1, 1 } do
		f(1, "block", { 0.12, 2.8, 2.0 }, { 2.7 * x, 5.3, -5.2 }, GLASBLAU, M.Glass, nil, 0.5)
		f(1, "block", { 0.3, 0.3, 4.1 }, { 2.62 * x, 5.25, -7.35 }, LACK2, M.Metal, { -49, 0, 0 })
		f(2, "block", { 0.3, 3.0, 0.35 }, { 2.72 * x, 5.3, -6.15 }, LACK2, M.Metal)
		f(1, "block", { 1.5, 0.4, 1.5 }, { 1.3 * x, 2.7, -6.4 + 0.2 }, POLSTER, M.Leather)
		f(1, "block", { 1.5, 2.2, 0.35 }, { 1.3 * x, 4.1, -5.35 }, POLSTER, M.Leather)
		f(2, "block", { 0.9, 0.7, 0.3 }, { 1.3 * x, 5.5, -5.35 }, DUNKEL, M.Leather)
	end
	f(2, "block", { 0.25, 0.3, 4.1 }, { 0, 5.3, -7.33 }, LACK2, M.Metal, { -49, 0, 0 })
	f(2, "block", { 4.6, 0.7, 0.8 }, { 0, 3.9, -7.6 }, DUNKEL, M.Metal, { 20, 0, 0 })
	for i = -2, 2 do f(3, "block", { 0.5, 0.35, 0.1 }, { i * 0.8, 4.1, -7.2 }, if i % 2 == 0 then rgb(120, 230, 180) else rgb(255, 170, 80), M.Neon, { 20, 0, 0 }) end
	f(3, "walze", { 1.5, 0.16, 0.16 }, { -1.3, 3.4, -6.9 }, DUNKEL, M.Metal, { 0, 0, 80 })

	-- ---- Heck: Übergang, Ausleger, Leitwerk ----
	f(1, "keil", { 5.4, 2.8, 4.2 }, { 0, 3.3, 7.2 }, LACK2, M.Metal, { 180, 0, 0 })
	table.insert(kasten, f(1, "block", { 4.6, 2.5, 4.2 }, { 0, 5.9, 7.2 }, LACK, M.Metal))
	f(1, "block", { 2.0, 1.9, 6.0 }, { 0, 6.2, 12.0 }, LACK, M.Metal)
	f(1, "block", { 1.45, 1.4, 5.0 }, { 0, 6.4, 17.2 }, FLICK2, M.Metal)
	for _, z in { 9.4, 14.9 } do f(2, "block", { if z < 10 then 2.6 else 2.15, if z < 10 then 2.3 else 2.05, 0.3 }, { 0, 6.25, z }, DUNKEL, M.Metal) end
	f(1, "keil", { 0.45, 3.4, 3.2 }, { 0, 8.7, 18.7 }, LACK, M.Metal, { 0, 180, 0 })
	f(1, "block", { 0.45, 3.4, 0.9 }, { 0, 8.7, 20.6 }, FLICK, M.Metal)
	f(2, "keil", { 0.4, 1.5, 2.2 }, { 0, 5.1, 19.2 }, LACK2, M.Metal, { 180, 180, 0 })
	for _, x in { -1, 1 } do
		f(1, "block", { 3.0, 0.25, 1.6 }, { 2.1 * x, 6.6, 16.6 }, LACK, M.Metal)
		f(2, "block", { 0.2, 1.5, 1.8 }, { 3.6 * x, 6.8, 16.7 }, FLICK, M.Metal)
	end

	-- ---- Triebwerke über der Kabine, Mast ----
	f(1, "block", { 3.4, 1.1, 5.6 }, { 0, 7.8, 1.6 }, LACK2, M.Metal)
	f(1, "keil", { 3.4, 1.1, 1.8 }, { 0, 7.8, -2.1 }, LACK2, M.Metal)
	local abgas = {}
	for _, x in { -1, 1 } do
		f(1, "walze", { 4.6, 1.5, 1.5 }, { 1.9 * x, 7.9, 1.8 }, STAHL, M.Metal, { 0, 90, 0 })
		f(1, "walze", { 0.4, 1.7, 1.7 }, { 1.9 * x, 7.9, -0.6 }, DUNKEL, M.Metal, { 0, 90, 0 })
		f(1, "walze", { 1.7, 0.95, 0.95 }, { 2.2 * x, 8.15, 4.6 }, FLICK, M.CorrodedMetal, { 0, 90 - 18 * x, 12 })
		f(2, "walze", { 0.2, 0.7, 0.7 }, { 2.48 * x, 8.33, 5.42 }, rgb(255, 128, 54), M.Neon, { 0, 90 - 18 * x, 12 })
		for i = 0, 2 do f(3, "walze", { 0.14, 1.62, 1.62 }, { 1.9 * x, 7.9, 0.6 + i * 1.2 }, DUNKEL, M.Metal, { 0, 90, 0 }) end
		table.insert(abgas, Vector3.new(2.6 * x, 8.35, 5.7))
	end
	f(1, "walze", { 1.6, 0.8, 0.8 }, { 0, 8.7, 0.5 }, DUNKEL, M.Metal, { 0, 0, 90 })

	-- ---- Kufen ----
	for _, x in { -1, 1 } do
		f(1, "walze", { 11.5, 0.42, 0.42 }, { 3.1 * x, 0.22, 0 }, DUNKEL, M.Metal, { 0, 90, 0 })
		f(1, "walze", { 1.6, 0.42, 0.42 }, { 3.1 * x, 0.7, -6.35 }, DUNKEL, M.Metal, { 0, 90, 38 })
		for _, z in { -3, 3.6 } do f(1, "block", { 0.3, 1.9, 0.4 }, { 2.75 * x, 1.0, z }, STAHL, M.Metal, { 0, 0, 22 * x }) end
		f(2, "block", { 0.9, 0.12, 3.4 }, { 3.35 * x, 0.95, 0.4 }, STAHL, M.DiamondPlate)
	end

	-- ---- Schiebetür: nach hinten aufgeschoben, hängt an zwei Schienen ----
	f(1, "block", { 0.25, 4.3, 4.6 }, { -3.25, 4.35, 7.7 }, FLICK2, M.Metal)
	f(1, "block", { 0.27, 1.5, 2.4 }, { -3.26, 5.2, 7.6 }, GLASBLAU, M.Glass, nil, 0.4)
	f(2, "block", { 0.2, 0.22, 13.6 }, { -3.2, 6.72, 3.1 }, STAHL, M.Metal)
	f(2, "block", { 0.2, 0.2, 5.0 }, { -2.95, 2.2, 7.4 }, STAHL, M.Metal)
	f(2, "walze", { 1.1, 0.16, 0.16 }, { -3.45, 4.0, 5.8 }, HELL, M.Metal, { 0, 0, 90 })

	-- ---- Flicken, Nähte, Nieten, Farbstreifen ----
	f(1, "block", { 5.75, 0.45, 3.25 }, { 0, 3.35, -5.7 }, FLICK, M.Metal)
	f(2, "block", { 0.1, 1.3, 2.4 }, { 3.15, 2.9, 2.6 }, FLICK, M.CorrodedMetal)
	f(2, "block", { 1.8, 0.12, 2.0 }, { 0.3, 7.2, 7.6 }, FLICK2, M.Metal, { 0, 8, 0 })
	f(2, "block", { 0.12, 1.1, 1.8 }, { 1.03, 6.2, 12.4 }, FLICK, M.CorrodedMetal, { 6, 0, 0 })
	f(2, "block", { 0.12, 1.0, 2.2 }, { -1.03, 6.3, 11.2 }, FLICK2, M.Metal)
	for i = 0, 5 do
		f(3, "kugel", { 0.2, 0.2, 0.2 }, { 3.2, 3.9 - (i % 2) * 1.8, -3.2 + i * 1.45 }, HELL, M.Metal)
		f(3, "kugel", { 0.2, 0.2, 0.2 }, { -3.36, 6.2 - (i % 2) * 3.6, 5.9 + (i // 2) * 1.8 }, HELL, M.Metal)
	end
	for _, z in { -7.1, -4.3 } do f(3, "block", { 5.7, 2.25, 0.08 }, { 0, 2.7, z }, DUNKEL, M.Metal) end
	-- Antennen und Kabel
	f(2, "walze", { 2.6, 0.1, 0.1 }, { 0.7, 8.4, 10.5 }, HELL, M.Metal, { 0, 0, 78 })
	f(3, "walze", { 5.4, 0.12, 0.12 }, { -0.8, 7.35, 11.4 }, DUNKEL, M.Rubber, { 0, 90, 3 })

	-- ---- Lampen ----
	f(1, "block", { 0.35, 0.35, 0.35 }, { -3.85, 6.8, 16.0 }, rgb(255, 76, 60), M.Neon)
	f(1, "block", { 0.35, 0.35, 0.35 }, { 3.85, 6.8, 16.0 }, rgb(90, 255, 140), M.Neon)
	local blink = f(1, "block", { 0.4, 0.4, 0.4 }, { 0, 10.55, 20.6 }, rgb(255, 250, 235), M.Neon)
	f(1, "block", { 1.6, 0.14, 0.5 }, { 0, 6.66, 1.5 }, WARM, M.Neon)
	for _, x in { -1, 1 } do f(2, "walze", { 0.25, 0.7, 0.7 }, { 1.7 * x, 2.5, -8.95 }, rgb(255, 244, 214), M.Neon, { 0, 90, 0 }) end
	local innen: PointLight? = nil
	if stufe >= 2 then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = WARM, 11, 1.1, false
		l.Parent = fest.teile[1]
		innen = l
	end

	-- ---- Suchscheinwerfer unter dem Bug: drehbar, sein Auge schaut nach unten ----
	teil(lampe, 1, "kugel", { 1.3, 1.3, 1.3 }, { 0, -0.45, 0 }, DUNKEL, M.Metal)
	local glas = teil(lampe, 1, "walze", { 0.5, 1.05, 1.05 }, { 0, -0.45, -0.55 }, rgb(255, 246, 220), M.Neon, { 0, 90, 0 })
	local strahler: SpotLight? = nil
	if stufe >= 2 then
		local s = Instance.new("SpotLight")
		s.Face, s.Angle, s.Range, s.Brightness, s.Color = Enum.NormalId.Right, 26, 60, 6, rgb(255, 244, 214)
		s.Shadows = stufe >= 3
		s.Parent = glas
		strahler = s
	end
	-- sichtbarer Lichtkegel: drei ineinander geschobene, sehr durchsichtige Walzen, nach unten breiter
	local kegel = {}
	for i = 1, stufe do
		kegel[i] = teil(lampe, 1, "walze", { 9, 1.1 + i * 1.5, 1.1 + i * 1.5 }, { 0, -0.45, -5.2 - (i - 1) * 8.6 }, rgb(255, 246, 220), M.Neon, { 0, 90, 0 }, 0.9 + i * 0.022)
	end

	-- ---- Rotoren ----
	teil(haupt, 1, "walze", { 0.7, 1.7, 1.7 }, { 0, 0.1, 0 }, STAHL, M.Metal, { 0, 0, 90 })
	teil(haupt, 2, "walze", { 0.4, 0.9, 0.9 }, { 0, 0.6, 0 }, FLICK, M.Metal, { 0, 0, 90 })
	local blaetter = {}
	for i = 0, 3 do
		local w = i * 90
		local c, s = math.cos(math.rad(w)), math.sin(math.rad(w))
		teil(haupt, 2, "block", { 2.6, 0.25, 0.5 }, { 1.4 * c, 0.15, -1.4 * s }, DUNKEL, M.Metal, { 0, w, 0 })
		local b = teil(haupt, 1, "block", { 11.6, 0.14, 1.05 }, { 7.4 * c, 0.15, -7.4 * s }, DUNKEL, M.Metal, { 5, w, 0 })
		table.insert(blaetter, b)
		table.insert(blaetter, teil(haupt, 1, "block", { 0.7, 0.16, 1.07 }, { 12.9 * c, 0.15, -12.9 * s }, rgb(214, 150, 60), M.Metal, { 5, w, 0 }))
	end
	local scheibe = teil(haupt, 1, "walze", { 0.06, 26.4, 26.4 }, { 0, 0.15, 0 }, rgb(70, 76, 84), M.SmoothPlastic, { 0, 0, 90 }, 1)
	teil(heck, 1, "walze", { 0.5, 0.6, 0.6 }, { 0, 0, 0 }, STAHL, M.Metal)
	for i = 0, 2 do
		local w = math.rad(i * 120)
		table.insert(blaetter, teil(heck, 1, "block", { 0.1, 2.1, 0.4 }, { -0.2, 1.15 * math.cos(w), 1.15 * math.sin(w) }, DUNKEL, M.Metal, { i * 120, 0, 0 }))
	end
	local heckscheibe = teil(heck, 1, "walze", { 0.05, 4.5, 4.5 }, { -0.2, 0, 0 }, rgb(70, 76, 84), M.SmoothPlastic, nil, 1)
	scheibe.CastShadow, heckscheibe.CastShadow = false, false

	local alle: { BasePart } = {}
	for _, g in { fest, haupt, heck, lampe } do
		for _, p in g.teile do table.insert(alle, p) end
	end
	return { modell = modell, fest = fest, haupt = haupt, heck = heck, lampe = lampe, scheibe = scheibe, heckscheibe = heckscheibe, blaetter = blaetter, strahler = strahler, innen = innen, blink = blink, abgas = abgas,
		kasten = kasten, kegel = kegel, alle = alle, ziele = table.create(#alle, CFrame.new()) }
end

-- Alles an seinen Ort: wo = Lage des Hubschraubers, dreh = Rotorwinkel (Bogenmaß), blick = Lage des Suchscheinwerfers (in seinem Raum)
function B.stellen(h: Hub, wo: CFrame, dreh: number, blick: CFrame)
	local n = 0
	local ziele = h.ziele
	local function hin(g: Gruppe, basis: CFrame)
		for _, o in g.orte do
			n += 1
			ziele[n] = basis * o
		end
	end
	hin(h.fest, wo)
	hin(h.haupt, wo * h.haupt.um * CFrame.Angles(0.03, dreh, 0))
	hin(h.heck, wo * h.heck.um * CFrame.Angles(dreh * 2.3, 0, 0))
	hin(h.lampe, wo * h.lampe.um * blick)
	workspace:BulkMoveTo(h.alle, ziele, Enum.BulkMoveMode.FireCFrameChanged)
end
-- tempo 0 bis 1: Je schneller, desto mehr verschwimmen die Blätter zu einer Scheibe
function B.tempo(h: Hub, tempo: number)
	local u = math.clamp((tempo - 0.35) / 0.65, 0, 1)
	h.scheibe.Transparency = 1 - 0.2 * u
	h.heckscheibe.Transparency = 1 - 0.24 * u
	for _, b in h.blaetter do b.Transparency = 0.5 * u end
end

-- Lichtkegel nur so weit, wie bis zum Boden Platz ist: Sonst leuchtete er durch das Dach in die Räume darunter
function B.kegel(h: Hub, hoehe: number)
	for i, p in h.kegel do p.Transparency = 1 - (0.1 - i * 0.022) * math.clamp((hoehe - 8.6 * i) / 8, 0, 1) end
end

-- ---------- Funkgerät: steht an der Wand, vorn −Z, Ursprung am Boden an der Wand ----------
function B.funk(stufe: number): Model
	local m = Instance.new("Model")
	m.Name = "Funkgeraet"
	local function f(ab: number, form: string, gr: { number }, o: { number }, farbe: Color3, stoff: Enum.Material, dreh: { number }?, name: string?): any
		if stufe < ab then return nil end
		local p = Instance.new("Part")
		if form == "walze" then p.Shape = Enum.PartType.Cylinder elseif form == "kugel" then p.Shape = Enum.PartType.Ball end
		p.Name = name or "Funk"
		p.Size, p.Color, p.Material = Vector3.new(gr[1], gr[2], gr[3]), farbe, stoff
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, name == "Kasten", false, false
		p.CastShadow = stufe >= 2 and gr[1] * gr[2] * gr[3] > 1
		local d = dreh or { 0, 0, 0 }
		p.CFrame = CFrame.new(o[1], o[2], o[3]) * CFrame.Angles(math.rad(d[1]), math.rad(d[2]), math.rad(d[3]))
		p.Parent = m
		return p
	end
	local AUS = rgb(70, 60, 52)
	local boden = f(1, "block", { 3.8, 0.5, 1.7 }, { 0, 0.25, -0.85 }, DUNKEL, M.DiamondPlate, nil, "Kasten")
	f(1, "block", { 3.4, 2.6, 1.4 }, { 0, 1.8, -0.8 }, LACK, M.Metal, nil, "Kasten")
	f(1, "block", { 3.6, 0.3, 1.9 }, { 0, 3.2, -0.95 }, STAHL, M.Metal)
	f(1, "block", { 3.0, 1.9, 0.9 }, { 0, 4.3, -0.5 }, LACK2, M.Metal)
	f(1, "block", { 1.3, 1.0, 0.1 }, { -0.7, 4.4, -0.98 }, DUNKEL, M.Metal)
	f(1, "block", { 1.15, 0.85, 0.1 }, { -0.7, 4.4, -1.02 }, rgb(110, 220, 190), M.Neon)
	for i = 0, 2 do f(2, "walze", { 0.2, 0.42, 0.42 }, { 0.35 + i * 0.45, 4.75, -1.0 }, HELL, M.Metal, { 0, 90, 0 }) end
	for i = 0, 3 do f(2, "block", { 1.2, 0.1, 0.08 }, { 0.75, 3.75 + i * 0.18, -0.98 }, DUNKEL, M.Metal) end
	-- Hörer mit Kabel
	f(2, "block", { 0.35, 0.3, 1.2 }, { 1.25, 3.5, -1.2 }, DUNKEL, M.SmoothPlastic)
	f(3, "walze", { 1.6, 0.1, 0.1 }, { 1.75, 2.7, -1.1 }, DUNKEL, M.Rubber, { 0, 0, 78 })
	f(1, "block", { 3.42, 0.35, 1.42 }, { 0, 1.2, -0.8 }, FLICK, M.CorrodedMetal)
	-- Mast an der Wand hinauf, oben und unterwegs Lampen: von überall in der Halle zu sehen
	f(1, "walze", { 0.9, 0.9, 0.9 }, { 0, 12.4, -0.7 }, AUS, M.Neon, { 0, 0, 90 }, "Lampe")
	f(1, "walze", { 7.2, 0.3, 0.3 }, { 0, 8.6, -0.5 }, STAHL, M.Metal, { 0, 0, 90 })
	for i = 0, 2 do
		f(1, "block", { 2.6 - i * 0.6, 0.16, 0.16 }, { 0, 8.2 + i * 1.4, -0.5 }, STAHL, M.Metal)
		f(1, "block", { 0.35, 0.35, 0.35 }, { 1.3 - i * 0.3, 8.2 + i * 1.4, -0.6 }, AUS, M.Neon, nil, "Lampe")
		f(1, "block", { 0.35, 0.35, 0.35 }, { -1.3 + i * 0.3, 8.2 + i * 1.4, -0.6 }, AUS, M.Neon, nil, "Lampe")
	end
	f(1, "block", { 3.0, 0.14, 0.14 }, { 0, 5.32, -0.95 }, AUS, M.Neon, nil, "Lampe")
	m.PrimaryPart = boden
	m.WorldPivot = CFrame.new()
	return m
end

return B
