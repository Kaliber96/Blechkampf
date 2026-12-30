--!strict
-- Raum (23.12.): eingerichtete Räume hinter echten Fenstern. In einige Häuser, in große Blöcke und in die Außenmauer kann man hineinschauen.
-- Der feste Körper bleibt genau so stehen, wird aber unsichtbar: Kugeln schlagen an der Scheibe ein, Wegenetz, Startpunkte und Schummel-Schutz
-- merken nichts. Zu sehen ist statt dessen eine Hülle aus Platten (Name „RaumHuelle“: Wände mit Fensteröffnungen, Rahmen, Scheiben) und dahinter
-- der Raum mit seinen Möbeln (Name „Raum“). Alles davon ist Zierde: kein Stoß, keine Kugel, keine Berührung.
-- Reihenfolge beim Bauen (Karten.luau): beginn (Plan) → mauer/koerper (Hülle und Räume) → übrige Zierde (fragt imWeg) → freiraeumen.
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local Ra = {}

local PI = math.pi
local M = Enum.Material
local c = Color3.fromRGB
local SCHWARZ, WEISS = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local WALZE, KUGEL, KEIL = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Wedge

type Zufall = () -> number
type Fenster = { x: number, b: number } -- Mitte entlang der Wand (vom Raum aus gesehen) und Breite
export type Stelle = { -- ein Raum
	b: CFrame, -- Außenseite der Wand am Boden, Mitte des Raumes; +Z zeigt nach draußen, +X vom Betrachter aus nach rechts
	breit: number, tief: number, -- lichte Breite; Tiefe von der Außenseite der Wand bis zur Rückwand
	boden: number, decke: number,
	fenster: { Fenster },
	wert: number, -- von wie vielen Stellen vor dem Haus man das Fenster sieht
	art: string, zweite: boolean, -- Einrichtung; zweite: Sie steht schon einmal auf der Karte (dann spiegelverkehrt und mit anderer Wandfarbe)
	blick: number, -- hier (entlang der Wand) steht die Hauptgruppe (nur für die Prüfung und zum Zeichnen)
	wo: string,
}
type Koerper = { basis: CFrame, L: number, B: number, h: number, haus: boolean, boden: number, decke: number, seiten: { [number]: Stelle } }

-- Stellschrauben (in echtem Studio nachstellen: das Licht lässt sich nur dort beurteilen)
Ra.LICHT = { tag = 1, nacht = 0.5 } -- Helligkeit der einen Lampe je Raum
Ra.NACHT = { wand = 0.5, moebel = 0.7 } -- so hell bleiben Farben drinnen bei Nacht: Lampe, Grundlicht und Belichtung zusammen brannten helle Wände weiß aus
Ra.TAG = { wand = 0.85, moebel = 0.95 } -- und am Tag (in Studio nachgestellt: mit Lampe 1,9 und vollen Farben war von der Einrichtung nur Weiß zu sehen)
Ra.WEITE = 13 -- Reichweite der Lampe (Vorgabe: höchstens 14)
Ra.SCHEIBE = 0.86 -- Durchsicht der Scheibe
Ra.BRUESTUNG, Ra.OBEN = 1.9, 6.05 -- Unter- und Oberkante der Fenster (Augenhöhe der Roboter: rund 4)
Ra.ZIEL, Ra.ZIEL_GROSS = 6, 10 -- Räume je Karte
Ra.TEILE = 70 -- höchstens so viele Teile je Raum

local WAND = 0.3 -- Dicke der Platten an Häusern
local MAUER = 3 -- Dicke der Außenmauer
local HOCH = 7 -- lichte Höhe der Räume

-- Zustand der Karte, die gerade gebaut wird
type Plan = { koerper: { [any]: Koerper }, mauer: { [number]: { Stelle } }, felder: { [number]: { [number]: number } }, alle: { Stelle } }
local LEER: Plan = { koerper = {}, mauer = {}, felder = {}, alle = {} }
local plan: Plan = LEER
local welt, nacht = "hall", false
local huelle: Instance = nil :: any -- Platten, Rahmen, Scheiben: stehen sofort da
local moebel: Instance = nil :: any -- Möbel: kommen mit der übrigen Zierde nach und nach
Ra.aus = false -- true: Karten ohne Räume bauen (für den Vergleich in der Prüfung)
Ra.zahl = {} :: { number } -- Teile je Raum (nur für die Prüfung)

-- ---------------------------------------------------------------------------------------------------------
-- 1. Der Plan: wo lohnt sich ein Raum?
-- ---------------------------------------------------------------------------------------------------------

-- Geht die Strecke a → b (von oben gesehen) durch das Rechteck? Kurz vor dem Ziel zählt nicht mehr (das ist die Wand mit dem Fenster selbst)
local function spanne(a: number, d: number, u: number, o: number): (number, number)
	if math.abs(d) < 1e-6 then
		if a < u or a > o then return 1, 0 end
		return 0, 1
	end
	return math.min((u - a) / d, (o - a) / d), math.max((u - a) / d, (o - a) / d)
end
local function trifft(ax: number, az: number, bx: number, bz: number, x0: number, x1: number, z0: number, z1: number): boolean
	local a0, a1 = spanne(ax, bx - ax, x0, x1)
	local b0, b1 = spanne(az, bz - az, z0, z1)
	return math.min(a1, b1, 0.985) - math.max(a0, b0, 0) > 0.001
end

-- Von wie vielen Stellen im Umkreis von 32 Studs vor dem Fenster sieht ein Roboter hinein? (nur aus m.parts gerechnet)
local function sicht(m: any, b: CFrame, x: number): number
	local W, H = m.w :: number, m.h :: number
	local ziel = (b * CFrame.new(x, 0, 0.1)).Position
	local wert = 0
	for d = 3, 31, 4 do
		for q = -math.floor(d / 4), math.floor(d / 4) do
			local o = (b * CFrame.new(x + q * 4, 0, d)).Position
			if math.abs(o.X) < W / 2 - 1 and math.abs(o.Z) < H / 2 - 1 then
				local gut = true
				for _, p in m.parts :: { { any } } do
					local x0, x1, z0, z1 = p[1] - W / 2, p[1] + p[3] - W / 2, p[2] - H / 2, p[2] + p[4] - H / 2
					-- steht dort etwas im Weg (ein Roboter passt nicht hin) …
					if p[5] < 4 and p[6] > 1.6 and o.X > x0 - 1 and o.X < x1 + 1 and o.Z > z0 - 1 and o.Z < z1 + 1 then
						gut = false
						break
					end
					-- … oder verdeckt etwas die Sicht auf Augenhöhe?
					if p[5] < 4 and p[6] > 3.4 and trifft(o.X, o.Z, ziel.X, ziel.Z, x0, x1, z0, z1) then
						gut = false
						break
					end
				end
				if gut then
					wert += 1
				elseif q == 0 and d < 8 then
					return 0 -- direkt davor steht etwas: hier käme niemand ans Fenster
				end
			elseif q == 0 and d < 8 then
				return 0
			end
		end
	end
	return wert
end

-- Fenster einer Wand der Länge S. tuer: Haustür in der Mitte; saeulen: Tempel (vier Pfeiler vor der Wand); eins: ein großes statt zwei kleiner
local function fensterplan(S: number, tuer: boolean, saeulen: boolean, eins: boolean): { Fenster }
	if S >= 13.6 then
		local bis = S / 2 - 0.75
		local von = if tuer then math.min(2.85, bis - 3.6) else 1.6 -- neben Haustür, Lampe und Rettungsring
		if saeulen then von, bis = (S - 0.8) / 6 + 0.48, (S - 0.8) / 2 - 0.48 end -- zwischen den Pfeilern
		local b = math.min(5, bis - von)
		local x = math.max(von + b / 2, math.min(S / 4 + 0.3, bis - b / 2))
		return { { x = -x, b = b }, { x = x, b = b } }
	end
	if eins or S < 10 then return { { x = 0, b = math.min(6, S - 3) } } end
	local b = math.min(4.4, (S - 2.6) / 2)
	return { { x = -(b + 0.9) / 2, b = b }, { x = (b + 0.9) / 2, b = b } }
end

-- Plätze an der Außenmauer: Hinter den langen Mauern stehen Tribünen, die Tafel und in der Mitte die Beine der Wahrzeichen – dort nicht.
local function mauerplatz(seite: number, x: number, halb: number, tribuenen: { number }, lang: number): boolean
	if seite > 2 then return true end
	local wx = if seite == 1 then x else -x -- örtliches x der Tafel ist auf beiden Seiten +25,5
	for _, t in tribuenen do
		if math.abs(x - t) < lang / 2 + halb + 1.2 then return false end
	end
	return math.abs(wx - 25.5) > halb + 8.5 and math.abs(x) > halb + 5
end

local plaene: { [any]: Plan } = {}

local function planen(m: any, w: string, tribuenen: { number }, lang: number): Plan
	local W, H = m.w :: number, m.h :: number
	local neu: Plan = { koerper = {}, mauer = {}, felder = {}, alle = {} }
	local ziel = if m.big then Ra.ZIEL_GROSS else Ra.ZIEL
	-- a) Häuser und große Blöcke: je Bau das bessere Paar gegenüberliegender Seiten (oder eine Seite)
	type Wahl = { p: any, k: Koerper, seite: number, s: Stelle, nr: number }
	local wahl: { Wahl } = {}
	for i, p in m.parts :: { { any } } do
		Takt.punkt()
		local haus = p[7] == "haus"
		if (haus or not p[7]) and p[5] < 0.1 and p[6] >= 7 and math.min(p[3], p[4]) >= 8 then
			local L, B, h = math.max(p[3], p[4]), math.min(p[3], p[4]), p[6] :: number
			local basis = CFrame.new(p[1] + p[3] / 2 - W / 2, 0, p[2] + p[4] / 2 - H / 2) * (if p[3] >= p[4] then CFrame.new() else CFrame.Angles(0, PI / 2, 0))
			local boden = if haus then 1.12 else 1.45 -- über dem Haussockel und über den Fußleisten der Wände (Weltding.wandseite)
			local k: Koerper = { basis = basis, L = L, B = B, h = h, haus = haus, boden = boden, decke = math.min(boden + HOCH, h - 0.8), seiten = {} }
			local orte: { [number]: Stelle } = {}
			for s = 1, 4 do
				local S, D = if s < 3 then L else B, if s < 3 then B else L
				local b = basis * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[s], 0) * CFrame.new(0, 0, D / 2)
				local f = fensterplan(S, haus and s == 1, haus and w == "temple" and s < 3, s % 2 == 0)
				local wert = (sicht(m, b, -S * 0.25) + sicht(m, b, S * 0.25)) / 2
				orte[s] = { b = b, breit = S - 2 * WAND - 0.3, tief = math.min(8.2, D - 0.7), boden = k.boden, decke = k.decke, fenster = f, wert = wert, art = "", zweite = false, blick = 0, wo = if haus then "Haus" else "Block" }
			end
			-- zwei Räume Rücken an Rücken brauchen zusammen mindestens 10,5 Studs
			local best, was = 0, {}
			for _, paar in { { 1, 2, B }, { 3, 4, L } } do
				local a, b = orte[paar[1]].wert, orte[paar[2]].wert
				if paar[3] >= 10.5 and a >= 12 and b >= 12 and a + b > best then best, was = a + b, { paar[1], paar[2] } end
			end
			for s = 1, 4 do
				if orte[s].wert >= 12 and orte[s].wert * 1.15 > best then best, was = orte[s].wert, { s } end
			end
			for _, s in was do
				if #was == 2 then orte[s].tief = math.min(8.2, ((if s < 3 then B else L) - 0.3) / 2) end
				table.insert(wahl, { p = p, k = k, seite = s, s = orte[s], nr = i * 4 + s })
			end
		end
	end
	local function besser(a: Wahl, b: Wahl): boolean
		if math.abs(a.s.wert - b.s.wert) > 0.01 then return a.s.wert > b.s.wert end
		return a.nr < b.nr
	end
	table.sort(wahl, besser)
	for _, v in wahl do
		Takt.punkt()
		if #neu.alle >= ziel - 2 then break end
		neu.koerper[v.p] = v.k
		v.k.seiten[v.seite] = v.s
		table.insert(neu.alle, v.s)
	end
	-- b) Außenmauer: füllt auf (mindestens zwei Räume), nie zwei dicht nebeneinander
	local mauer: { Wahl } = {}
	for i, r in { { 0, -H / 2, W, 0 }, { 0, H / 2, W, PI }, { -W / 2, 0, H, PI / 2 }, { W / 2, 0, H, -PI / 2 } } do
		local basis = CFrame.new(r[1], 0, r[2]) * CFrame.Angles(0, r[4], 0)
		local laenge = r[3] - 8 -- dieselben Felder wie in Kulisse.wandzeug
		local anz = math.max(3, math.floor(laenge / 27))
		for j = 1, anz do
			local b = basis * CFrame.new(-laenge / 2 + (j - 0.5) * laenge / anz, 0, 0)
			local eins = (i + j) % 2 == 0
			local breit = if eins then 9.4 else 10.4
			if mauerplatz(i, b.Position.X, breit / 2 + 0.5, tribuenen, lang) then
				local f = fensterplan(breit + 0.9, false, false, eins)
				local wert = (sicht(m, b, -2.5) + sicht(m, b, 2.5)) / 2
				if wert >= 12 then
					table.insert(mauer, { p = i, k = nil :: any, seite = j, s = { b = b, breit = breit, tief = 7.6, boden = 1, decke = 1 + HOCH, fenster = f, wert = wert, art = "", zweite = false, blick = 0, wo = "Mauer" }, nr = i * 100 + j })
				end
			end
		end
	end
	table.sort(mauer, besser)
	for _, v in mauer do
		Takt.punkt()
		if #neu.alle >= ziel then break end
		local weit = true
		for _, s in neu.alle do
			if s.wo == "Mauer" and (s.b.Position - v.s.b.Position).Magnitude < 40 then weit = false end
		end
		if weit then
			local i = v.p :: number
			neu.mauer[i] = neu.mauer[i] or {}
			neu.felder[i] = neu.felder[i] or {}
			table.insert(neu.mauer[i], v.s)
			neu.felder[i][v.seite] = v.s.breit + 1.4
			table.insert(neu.alle, v.s)
		end
	end
	return neu
end

-- ---------------------------------------------------------------------------------------------------------
-- 2. Baukasten
-- ---------------------------------------------------------------------------------------------------------

local g = CFrame.new() -- Grundlage der Möbelgruppe, die gerade entsteht: Boden an der Wand, +Z in den Raum, +X nach rechts
local ziel: Instance = nil :: any
local stueck = "Raum"
local gezaehlt = 0
local zu: Zufall = function() return 0.5 end
local gebaut: { Part } = {} -- Möbel des Raumes, der gerade entsteht (für die Suche nach einer freien Wand)
local hoehe = 7 -- so hoch ist der Raum, der gerade entsteht (Rohre und Schnüre reichen bis an die Decke)

-- Farbe für drinnen: am Tag eine Spur dunkler, nachts deutlich dunkler und etwas kräftiger
local function drinnen(f: Color3, tags: number, nachts: number, satt: number): Color3
	local h, s, v = f:ToHSV()
	return Color3.fromHSV(h, if nacht then math.min(1, s * satt) else s, v * (if nacht then nachts else tags))
end
local function neu(form: Enum.PartType?, size: Vector3, cf: CFrame, f: Color3, m: Enum.Material): Part
	Takt.punkt()
	local p = Instance.new("Part")
	p.Name = stueck
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	if form then p.Shape = form end
	p.Size = size
	p.CFrame = cf
	p.Color = if stueck == "Raum" and m ~= Enum.Material.Neon then drinnen(f, Ra.TAG.moebel, Ra.NACHT.moebel, 1.1) else f
	p.Material = m
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ziel
	gezaehlt += 1
	if stueck == "Raum" then table.insert(gebaut, p) end
	return p
end
local function dunkler(f: Color3, t: number): Color3
	return f:Lerp(SCHWARZ, t)
end
local function heller(f: Color3, t: number): Color3
	return f:Lerp(WEISS, t)
end
-- Kasten: Maße, dann Mitte x, UNTERKANTE y, Mitte z (gedreht wird um die Mitte)
local function K(sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, rx: number?, ry: number?, rz: number?): Part
	local cf = g * CFrame.new(x, y + sy / 2, z)
	if rx or ry or rz then cf = cf * CFrame.Angles(0, ry or 0, 0) * CFrame.Angles(rx or 0, 0, rz or 0) end
	return neu(nil, Vector3.new(sx, sy, sz), cf, f, m or M.SmoothPlastic)
end
-- Stehende Walze: Höhe, Durchmesser, x, UNTERKANTE y, z
local function S(h: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, rx: number?, rz: number?): Part
	return neu(WALZE, Vector3.new(h, d, d), g * CFrame.new(x, y + h / 2, z) * CFrame.Angles(rx or 0, 0, rz or 0) * CFrame.Angles(0, 0, PI / 2), f, m or M.SmoothPlastic)
end
-- Scheibe, die zum Fenster zeigt (Uhr, Rad, Teller): Dicke, Durchmesser, MITTE x, y, z
local function R(dick: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?): Part
	return neu(WALZE, Vector3.new(dick, d, d), g * CFrame.new(x, y, z) * CFrame.Angles(0, PI / 2, 0), f, m or M.SmoothPlastic)
end
-- Liegende Walze entlang der Wand: Länge, Durchmesser, MITTE x, y, z (rz kippt, ry dreht)
local function Q(l: number, d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, ry: number?, rz: number?): Part
	return neu(WALZE, Vector3.new(l, d, d), g * CFrame.new(x, y, z) * CFrame.Angles(0, ry or 0, rz or 0), f, m or M.SmoothPlastic)
end
-- Kugel: Durchmesser, MITTE x, y, z
local function B(d: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?): Part
	return neu(KUGEL, Vector3.new(d, d, d), g * CFrame.new(x, y, z), f, m or M.SmoothPlastic)
end
-- Dreieck auf der Wand (Hieb, Auge, Zahn, Klinge): Winkel bei (x, y), l lang in Richtung w spitz zu, q breit nach links davon (q < 0: nach rechts), MITTE z, Dicke t
local function D(x: number, y: number, w: number, l: number, q: number, z: number, t: number, f: Color3, m: Enum.Material?): Part
	local a, s = Vector3.new(math.cos(w), math.sin(w), 0), if q < 0 then -1 else 1
	local e = Vector3.new(-a.Y * s, a.X * s, 0)
	return neu(KEIL, Vector3.new(t, math.abs(q), l), g * CFrame.fromMatrix(Vector3.new(x, y, z) + a * (l / 2) + e * (math.abs(q) / 2), a:Cross(e), e, -a), f, m or M.SmoothPlastic)
end
-- Keil: Maße, Mitte x, UNTERKANTE y, Mitte z; die hohe Seite zeigt nach hinten (+Z = in den Raum), ry dreht
local function V(sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, ry: number?, rz: number?): Part
	return neu(KEIL, Vector3.new(sx, sy, sz), g * CFrame.new(x, y + sy / 2, z) * CFrame.Angles(0, ry or 0, rz or 0), f, m or M.SmoothPlastic)
end

-- Platte zwischen zwei Ecken in der Grundlage b (Hülle). schatten: wirft Schatten wie die Wand vorher
local function platte(b: CFrame, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, f: Color3, m: Enum.Material, schatten: boolean?): Part
	local p = neu(nil, Vector3.new(x1 - x0, y1 - y0, z1 - z0), b * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), f, m)
	p.CastShadow = schatten == true
	return p
end
-- Wand mit Fensteröffnungen: b = Außenseite am Boden, +Z nach draußen; f und m wie der Körper vorher
local function wand(b: CFrame, x0: number, x1: number, y1: number, oeffnungen: { Fenster }, f: Color3, m: Enum.Material)
	local u, o = Ra.BRUESTUNG, Ra.OBEN
	if #oeffnungen == 0 then
		platte(b, x0, x1, 0, y1, -WAND, 0, f, m, true)
		return
	end
	platte(b, x0, x1, 0, u, -WAND, 0, f, m, true)
	platte(b, x0, x1, o, y1, -WAND, 0, f, m, true)
	local x = x0
	for _, w in oeffnungen do
		platte(b, x, w.x - w.b / 2, u, o, -WAND, 0, f, m, true)
		x = w.x + w.b / 2
	end
	platte(b, x, x1, u, o, -WAND, 0, f, m, true)
end

-- Fensterrahmen je Welt (nachts nie zu dunkel: Dunkles bleibt trotz Lampe schwarz)
local STIL: { [string]: { any } } = {
	hall = { c(232, 184, 62), M.Metal }, neon = { c(160, 128, 240), M.Metal }, temple = { c(204, 150, 74), M.Wood }, moon = { c(240, 134, 50), M.Metal },
	ice = { c(240, 243, 246), M.Wood }, desert = { c(58, 142, 150), M.Wood }, lava = { c(176, 160, 152), M.Metal }, port = { c(242, 240, 232), M.Wood },
	sakura = { c(150, 66, 52), M.Wood }, cave = { c(186, 134, 90), M.Wood }, roof = { c(244, 240, 230), M.Wood }, zmb = { c(168, 146, 118), M.Wood },
}
local GLAS = c(206, 230, 244)
local WARM_TAG, WARM_NACHT = c(255, 214, 140), c(206, 144, 84) -- nachts überstrahlt Neon: der dunklere Ton leuchtet warm statt weiß
local function warm(): Color3
	return if nacht then WARM_NACHT else WARM_TAG
end
-- Leuchtstoff in einer Farbe: nachts etwas dunkler, sonst brennt er weiß aus
local function glut(f: Color3): Color3
	return if nacht then dunkler(f, 0.2) else f
end

local lichtDa = false
-- Das eine Licht des Raumes hängt an diesem Teil
local function leuchte(p: Part, f: Color3?, flackert: boolean?)
	if lichtDa then return end
	lichtDa = true
	local l = Instance.new("PointLight")
	l.Name = if flackert then "Flackerlicht" else "Raumlampe" -- Flackerlicht: siehe client/Leben.luau
	l.Color = f or c(255, 206, 150)
	l.Range = Ra.WEITE
	l.Brightness = if nacht then Ra.LICHT.nacht else Ra.LICHT.tag
	l.Shadows = false
	l.Parent = p
end

-- Ein Fenster in seine Öffnung setzen. extra: „vorhang“, „rollo“ oder „kasten“ (Blumen) in der Farbe ef
local function fenster(s: Stelle, w: Fenster, extra: string?, ef: Color3?)
	local st = STIL[welt] or STIL.hall
	local f: Color3, m: Enum.Material = st[1], st[2]
	local u, o, b = Ra.BRUESTUNG, Ra.OBEN, w.b
	local hoch = o - u
	g = s.b * CFrame.new(w.x, 0, 0)
	stueck, ziel = "RaumHuelle", huelle
	for _, v in { -1, 1 } do K(0.28, hoch, 0.29, v * (b / 2 - 0.14), u, -0.175, f, m) end
	K(b - 0.56, 0.28, 0.29, 0, o - 0.28, -0.175, f, m)
	-- Fensterbank: ragt 0,38 heraus; mit Blumenkasten davor schließt sie bündig ab
	if extra == "kasten" then K(b + 0.5, 0.22, 0.4, 0, u - 0.06, -0.14, heller(f, 0.15), m) else K(b + 0.5, 0.22, 0.72, 0, u - 0.06, 0.02, heller(f, 0.15), m) end
	-- Sprossen: Querholz und darüber kurze Pfosten – die große Scheibe darunter bleibt frei, damit man gut hineinsieht
	local quer = u + hoch * 0.74
	K(b - 0.56, 0.16, 0.16, 0, quer, -0.13, f, m)
	local n = if b > 5.3 then 2 else 1
	for i = 1, n do K(0.14, o - 0.28 - quer - 0.16, 0.12, (i / (n + 1) - 0.5) * b, quer + 0.16, -0.13, f, m) end
	local gl = K(b - 0.52, hoch - 0.4, 0.05, 0, u + 0.14, -0.13, GLAS, M.SmoothPlastic)
	gl.Transparency = Ra.SCHEIBE
	gl.Reflectance = 0.04
	stueck, ziel = "Raum", moebel
	if extra == "vorhang" then
		for _, v in { -1, 1 } do K(b * 0.15, hoch + 0.5, 0.16, v * (b * 0.447), u - 0.25, -0.62, ef or WEISS, M.Leather) end
		Q(b + 0.8, 0.14, 0, o + 0.3, -0.62, heller(f, 0.2), M.Metal)
	elseif extra == "rollo" then
		K(b - 0.3, 1.15, 0.08, 0, o - 1.05, -0.48, ef or WEISS, M.SmoothPlastic)
		Q(b - 0.2, 0.2, 0, o - 1.05, -0.48, dunkler(ef or WEISS, 0.2), M.SmoothPlastic)
	elseif extra == "kasten" then
		K(b - 0.8, 0.5, 0.38, 0, u - 0.46, 0.26, ef or c(178, 104, 64), M.WoodPlanks)
		K(b - 1.1, 0.16, 0.3, 0, u + 0.02, 0.26, c(96, 176, 84), M.Carpet)
		for i = -1, 1 do B(0.5, i * (b - 1.6) * 0.42, u + 0.28, 0.24, if i == 0 then c(255, 214, 80) else c(236, 88, 104), M.SmoothPlastic) end
	end
end

-- ---------------------------------------------------------------------------------------------------------
-- 3. Einrichtungen
-- ---------------------------------------------------------------------------------------------------------
-- Jede Einrichtung hat eine Hauptgruppe (höchstens 6 breit, steht gegenüber dem Fenster), zwei Nebengruppen (höchstens 3,6 breit) und manchmal etwas
-- in der Mitte. Alle Maße in Studs, Boden = 0, Rückwand = z 0. Das Wichtigste liegt auf Höhe 1 bis 5 und trägt kräftige Farben.
local HOLZ, HOLZD, HOLZH = c(178, 118, 68), c(128, 82, 52), c(222, 180, 122)
local ROT, BLAU, GRUEN, GELB, ORANGE, TUERKIS = c(214, 62, 52), c(58, 116, 206), c(84, 168, 84), c(246, 200, 66), c(240, 138, 48), c(44, 170, 172)
local ROSA, LILA, CREME, STAHL, DUNKEL, GOLD = c(240, 130, 172), c(140, 92, 200), c(248, 240, 222), c(172, 182, 198), c(62, 68, 86), c(250, 194, 58)
local CYAN, PINK = c(90, 214, 255), c(255, 88, 206)
local HOLZ_M, METALL, LEDER, NEON = M.Wood, M.Metal, M.Leather, M.Neon

type Gruppe = () -> ()
local E: { [string]: Gruppe } = {} -- Möbelgruppen

-- Topfpflanze, Bücherreihe, Roboterkopf: kommen öfter vor
local function pflanze(x: number, z: number, y: number, gross: number, topf: Color3)
	S(0.7 * gross, 0.8 * gross, x, y, z, topf)
	B(1.2 * gross, x, y + 1.15 * gross, z, c(74, 156, 74))
	B(0.85 * gross, x + 0.4 * gross, y + 1.7 * gross, z + 0.1, c(120, 190, 84))
end
local function buecher(b: number, x: number, y: number, z: number)
	-- eine Reihe Bücher als drei Blöcke verschiedener Höhe
	local f = { ROT, BLAU, GELB, GRUEN, LILA, ORANGE, TUERKIS, CREME }
	local ab = math.floor(zu() * 8)
	for i = 0, 2 do K(b * (0.26 + (i % 2) * 0.05), 0.85 + ((i + ab) % 3) * 0.14, 0.62, x + (i - 1) * b * 0.32, y, z, f[1 + (ab + i * 3) % 8]) end
end
-- Spitzer Berg auf einem Bild (zwei Keile, flach an der Wand)
local function berg(breit: number, hoch: number, x: number, y: number, z: number, f: Color3)
	for _, v in { -1, 1 } do V(0.06, hoch, breit / 2, x + v * breit / 4, y, z, f, nil, -v * PI / 2) end
end
local function roboterkopf(x: number, y: number, z: number, g0: number, f: Color3, auge: Color3)
	K(1.3 * g0, 1.05 * g0, 1.1 * g0, x, y, z, f, METALL)
	K(1 * g0, 0.42 * g0, 0.1, x, y + 0.4 * g0, z + 0.55 * g0, c(40, 44, 58))
	for _, v in { -1, 1 } do K(0.26 * g0, 0.26 * g0, 0.1, x + v * 0.26 * g0, y + 0.48 * g0, z + 0.6 * g0, auge, NEON) end
end

-- ---------- Halle: Werkstatt ----------
E.werkbank = function()
	-- Lochwand mit Werkzeug
	K(5.8, 2.9, 0.12, 0, 2.95, 0.1, c(250, 226, 170))
	K(0.24, 1.6, 0.14, -2.2, 3.2, 0.26, HOLZ, HOLZ_M) -- Hammer
	K(1.1, 0.46, 0.34, -2.2, 4.75, 0.3, c(96, 106, 126), METALL)
	K(0.3, 1.9, 0.12, -1.05, 3.2, 0.24, BLAU, METALL) -- Schraubenschlüssel
	R(0.12, 0.8, -1.05, 5.25, 0.24, BLAU, METALL)
	K(1.7, 0.6, 0.08, 0.55, 4.5, 0.24, c(206, 214, 228), METALL, nil, nil, 0.12) -- Säge
	K(0.6, 0.85, 0.18, 1.6, 4.5, 0.26, ROT)
	for i = 0, 2 do -- Schraubendreher
		local f = ({ ROT, GELB, GRUEN })[i + 1]
		K(0.26, 0.75, 0.2, 0.2 + i * 0.6, 3.75, 0.28, f)
		K(0.1, 0.65, 0.08, 0.2 + i * 0.6, 3.15, 0.26, STAHL, METALL)
	end
	-- Bank mit rotem Schubladenblock
	K(5.8, 0.34, 2, 0, 2.05, 1.15, HOLZH, HOLZ_M)
	K(1.9, 2.05, 1.7, -1.8, 0, 1.1, ROT, METALL)
	for i = 0, 1 do K(1.2, 0.16, 0.12, -1.8, 0.6 + i * 0.75, 2, CREME) end
	K(0.4, 2.05, 1.7, 2.5, 0, 1.1, HOLZD, HOLZ_M)
	roboterkopf(0.5, 2.39, 1.2, 1, ORANGE, CYAN)
	K(0.95, 0.7, 0.8, 2.1, 2.39, 1.3, BLAU, METALL) -- Schraubstock
	Q(1.3, 0.24, 2.1, 2.9, 1.75, STAHL, METALL)
end
E.teileregal = function()
	-- Regal voller Roboterteile
	K(3.4, 5.3, 0.16, 0, 0, 0.1, DUNKEL, METALL)
	for i = 0, 3 do K(3.5, 0.18, 1.2, 0, 0.1 + i * 1.7, 0.7, ORANGE, METALL) end
	R(0.4, 1.3, -0.95, 0.95, 0.9, c(90, 98, 116), METALL)
	K(1.2, 1, 0.8, 0.8, 0.3, 0.8, GELB)
	roboterkopf(-0.8, 1.98, 0.75, 0.9, TUERKIS, GELB)
	Q(1.5, 0.5, 0.8, 2.3, 0.8, STAHL, METALL)
	B(0.8, 0.9, 2.85, 0.8, ROT)
	K(1, 1.1, 0.8, -0.9, 3.68, 0.8, BLAU)
	K(1.2, 0.7, 0.8, 0.7, 3.68, 0.8, GRUEN)
end
E.werkzeugwagen = function()
	K(2.6, 3.5, 1.5, 0, 0, 0.95, ROT, METALL)
	for i = 0, 3 do K(2.3, 0.1, 0.1, 0, 0.75 + i * 0.7, 1.72, CREME) end
	K(2.8, 0.2, 1.7, 0, 3.5, 0.95, DUNKEL, METALL)
	R(0.35, 1.7, 0, 5.4, 0.3, c(74, 80, 98)) -- Reifen an der Wand
	R(0.3, 0.8, 0, 5.4, 0.38, STAHL, METALL)
	S(0.7, 0.6, -0.8, 3.7, 0.9, GELB)
end

-- ---------- Halle: Montage (ein halb fertiger Roboter) ----------
E.montage = function()
	K(4.6, 0.4, 2.8, 0, 0, 1.7, GELB, METALL)
	for i = -1, 1 do K(0.5, 0.46, 2.9, i * 1.5, 0, 1.7, DUNKEL, METALL) end
	-- Gestell
	for _, v in { -1, 1 } do K(0.35, 5.8, 0.4, v * 2.7, 0, 0.5, c(96, 128, 190), METALL) end
	K(5.8, 0.4, 0.5, 0, 5.8, 0.5, c(96, 128, 190), METALL)
	S(1.85, 0.12, 0, 4.12, 1.12, STAHL, METALL, -0.57) -- Kabel vom Querbalken zum Kopf
	-- Körper, Kopf, ein Arm; der andere liegt daneben
	K(1.7, 0.9, 1.2, 0, 0.4, 1.7, c(120, 130, 150), METALL)
	K(2.3, 1.7, 1.5, 0, 1.3, 1.7, ORANGE, METALL)
	K(1.2, 0.7, 0.12, 0, 1.75, 2.48, c(60, 66, 84))
	B(0.42, 0, 2.1, 2.5, glut(CYAN), NEON)
	roboterkopf(0, 3.1, 1.7, 1.15, ORANGE, CYAN)
	B(0.8, -1.5, 2.7, 1.7, STAHL, METALL)
	K(0.6, 1.5, 0.6, -1.65, 1.1, 1.8, ORANGE, METALL, nil, nil, -0.15)
	K(1.7, 0.6, 0.6, 1.5, 0.45, 2.6, ORANGE, METALL, nil, 0.4)
	B(0.7, 1.35, 2.7, 1.7, STAHL, METALL)
end
E.schalttafel = function()
	K(3, 3, 0.4, 0, 1.6, 0.25, STAHL, METALL)
	K(2, 1.1, 0.1, 0, 3.1, 0.5, glut(c(70, 190, 240)), NEON)
	for i = 0, 2 do K(0.44, 0.44, 0.16, -0.8 + i * 0.8, 2.2, 0.5, ({ ROT, GELB, GRUEN })[i + 1]) end
	K(1.6, 0.2, 0.2, 0, 5.2, 0.12, glut(ROT), NEON)
	S(1.6, 1.3, 0, 0, 1, c(96, 128, 190), METALL)
end

-- ---------- Büro ----------
E.chefbuero = function()
	-- Tafel mit Balken und Kurve
	K(4.4, 2.5, 0.1, 0, 3.3, 0.08, CREME)
	K(4.6, 0.14, 0.2, 0, 3.2, 0.12, STAHL, METALL)
	for i = 0, 3 do K(0.6, 0.6 + i * 0.4, 0.06, -1.5 + i * 0.8, 3.5, 0.16, ({ ROT, ORANGE, GELB, GRUEN })[i + 1]) end
	K(1.2, 0.8, 0.06, 1.35, 4.75, 0.22, BLAU)
	-- Chefsessel hinter dem Schreibtisch
	K(1.5, 2.5, 0.4, -0.2, 1.1, 0.9, ROT, LEDER)
	K(1.6, 1.4, 1.3, -0.2, 0, 1.4, dunkler(ROT, 0.2), LEDER)
	-- Schreibtisch: Platte, zwei Schränke, Bildschirm, Lampe, Akten
	K(5.4, 0.26, 1.7, 0, 2, 2.7, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do K(1.3, 2, 1.5, v * 1.95, 0, 2.7, HOLZD, HOLZ_M) end
	K(1.9, 1.35, 0.14, 1.2, 2.6, 2.6, DUNKEL)
	K(1.65, 1.1, 0.06, 1.2, 2.72, 2.7, glut(c(90, 190, 240)), NEON)
	K(0.95, 0.4, 0.4, 1.2, 2.26, 2.6, DUNKEL)
	K(1, 0.5, 0.8, -1.9, 2.26, 2.8, GRUEN)
	K(0.9, 0.24, 0.8, -1.85, 2.76, 2.8, GELB)
end
E.aktenschrank = function()
	K(2.6, 4.6, 1.5, -0.2, 0, 0.85, c(120, 160, 190), METALL)
	for i = 0, 3 do
		K(2.3, 0.08, 0.06, -0.2, 1.1 + i * 1.12, 1.62, DUNKEL)
		K(0.8, 0.16, 0.14, -0.2, 0.7 + i * 1.12, 1.66, CREME)
	end
	pflanze(-0.2, 0.9, 4.6, 0.74, ORANGE) -- (so fehlt sie auf „Niedrig“ ganz, statt ohne Topf zu schweben)
end
E.wasserspender = function()
	K(1.3, 2.8, 1.2, -0.8, 0, 0.8, CREME)
	S(1.6, 1.1, -0.8, 2.8, 0.8, c(110, 190, 240)).Transparency = 0.2
	K(0.7, 0.3, 0.2, -0.8, 2, 1.45, BLAU)
	-- Uhr
	R(0.16, 1.5, 1, 5, 0.12, DUNKEL)
	R(0.22, 1.25, 1, 5, 0.15, CREME)
	K(0.1, 0.5, 0.06, 1, 5, 0.3, ROT)
	K(0.42, 0.1, 0.06, 1.2, 4.95, 0.28, DUNKEL)
	K(1.4, 1.8, 1.2, 1, 0, 0.8, HOLZ, HOLZ_M)
end

-- ---------- Pausenraum ----------
E.automat = function()
	-- Getränkeautomat mit drei Reihen Dosen
	K(2.5, 5.4, 1.7, -1.6, 0, 0.95, ROT, METALL)
	K(1.6, 3.2, 0.1, -1.85, 1.9, 1.82, CREME, NEON).Color = if nacht then c(170, 178, 190) else c(236, 242, 250)
	for r = 0, 2 do K(1.4, 0.7, 0.16, -1.85, 2.1 + r * 1, 1.9, ({ BLAU, ORANGE, GRUEN })[r + 1]) end
	K(0.45, 1.2, 0.12, -0.7, 2.9, 1.84, DUNKEL)
	K(1.6, 0.6, 0.12, -1.6, 0.6, 1.84, DUNKEL)
	-- Küchenzeile mit Kaffeemaschine
	K(3, 2.1, 1.6, 1.4, 0, 0.9, c(96, 168, 190))
	K(3.1, 0.2, 1.75, 1.4, 2.1, 0.95, CREME)
	for i = 0, 1 do K(0.9, 0.12, 0.1, 0.75 + i * 1.4, 1.6, 1.74, STAHL, METALL) end
	K(1.2, 1.5, 1, 0.8, 2.3, 0.8, DUNKEL, METALL)
	K(0.7, 0.24, 0.1, 0.8, 3.3, 1.32, glut(ROT), NEON)
	S(0.45, 0.45, 0.8, 2.35, 1.4, CREME)
	S(0.5, 0.5, 2, 2.3, 1, GELB)
	K(2.9, 1.3, 0.9, 1.4, 4.3, 0.5, c(96, 168, 190))
end
E.stehtisch = function()
	S(0.2, 2.4, 0, 2.6, 1.7, CREME)
	S(2.6, 0.4, 0, 0, 1.7, STAHL, METALL)
	for _, v in { -1, 1 } do
		S(0.24, 1.1, v * 1.2, 1.5, 2.3, ROT)
		S(1.5, 0.24, v * 1.2, 0, 2.3, STAHL, METALL)
	end
	K(0.9, 0.24, 0.7, 0.2, 2.8, 1.7, GELB) -- belegtes Brot
	S(0.5, 0.4, -0.6, 2.8, 1.6, BLAU)
end
E.pinnwand = function()
	K(3.2, 2.4, 0.14, 0, 2.7, 0.1, HOLZ, HOLZ_M)
	for i = 0, 4 do K(0.75, 0.85, 0.06, -1.05 + (i % 3) * 1.05, if i < 3 then 4 else 2.95, 0.2, ({ GELB, ROSA, CREME, c(140, 210, 240), GRUEN })[i + 1], nil, nil, nil, (i % 3 - 1) * 0.1) end
	K(2.6, 1.4, 1.1, 0, 0, 0.8, BLAU, METALL)
end

-- ---------- Neon: Spielhalle ----------
E.spielautomaten = function()
	for i = -1, 1 do
		local f = ({ c(238, 72, 96), c(64, 132, 246), c(250, 186, 58) })[i + 2]
		local x = i * 2
		K(1.75, 2.5, 1.9, x, 0, 1.15, f)
		K(1.6, 3.1, 1.2, x, 2.5, 0.8, dunkler(f, 0.25))
		K(1.4, 1.4, 0.12, x, 2.95, 1.46, glut(({ c(90, 220, 255), c(255, 120, 220), c(120, 240, 130) })[i + 2]), NEON, -0.12)
		K(1.68, 0.8, 1.5, x, 4.9, 1, glut(({ GELB, PINK, CYAN })[i + 2]), NEON)
		K(1.84, 0.24, 0.9, x, 2.45, 1.85, DUNKEL)
		B(0.32, x - 0.35, 2.85, 1.9, ROT)
	end
end
E.greifer = function()
	-- Greifautomat mit Plüschtieren
	K(2.7, 1.9, 2.2, 0, 0, 1.3, PINK)
	K(2.7, 0.8, 2.2, 0, 5, 1.3, PINK)
	K(1.9, 0.4, 0.1, 0, 5.2, 2.44, glut(GELB), NEON)
	local gl = K(2.5, 3.1, 2, 0, 1.9, 1.3, GLAS)
	gl.Transparency = 0.8
	for i = -1, 1 do B(0.95, i * 0.75, 2.35, 1.3 + (i % 2) * 0.35, ({ c(90, 200, 250), GELB, c(120, 220, 120) })[i + 2]) end
	S(1.3, 0.12, 0.2, 3.7, 1.4, STAHL, METALL)
	K(0.9, 0.3, 0.9, 0.2, 3.5, 1.4, STAHL, METALL)
end
E.preise = function()
	for i = 0, 2 do K(3.4, 0.16, 1, 0, 1.4 + i * 1.5, 0.6, LILA) end
	B(1, -1, 2.05, 0.7, ORANGE)
	B(0.9, 0.3, 2, 0.7, c(110, 210, 250))
	K(0.9, 0.9, 0.7, 1.3, 1.56, 0.7, ROSA)
	roboterkopf(-0.8, 3.06, 0.6, 0.85, GELB, PINK)
	B(1, 0.8, 3.55, 0.7, GRUEN)
	R(0.2, 1.2, 0, 5.3, 0.5, glut(CYAN), NEON)
	K(3.4, 1.4, 1.2, 0, 0, 0.7, c(110, 76, 190))
end

-- ---------- Neon: Nudelbar ----------
E.nudelbar = function()
	-- Leuchtbild: Schüssel mit Dampf und Stäbchen
	K(3, 1, 0.14, 0, 4.2, 0.12, glut(PINK), NEON)
	K(2, 0.4, 0.14, 0, 3.8, 0.12, glut(PINK), NEON)
	for i = -1, 1 do K(0.16, 0.8, 0.12, i * 0.75, 5.35, 0.14, glut(CYAN), NEON, nil, nil, 0.25) end
	-- Bord mit Schüsseln, Dosen und Gewürzgläsern
	K(5.6, 0.18, 0.7, 0, 3.05, 0.45, HOLZH, HOLZ_M)
	for i = 0, 4 do -- flach und breit wie Schüsseln, dazwischen kurze Dosen und Gläser
		local g = ({ { 0.3, 0.78 }, { 0.4, 0.34 }, { 0.3, 0.8 }, { 0.42, 0.4 }, { 0.34, 0.3 } })[i + 1]
		S(g[1], g[2], ({ -2.3, -1.55, 1.2, 1.95, 2.45 })[i + 1], 3.23, 0.45, ({ CREME, c(150, 84, 60), c(196, 210, 214), c(176, 160, 122), c(150, 96, 40) })[i + 1])
	end
	-- Tresen mit Leuchtkante, davor drei Hocker
	K(6, 2.3, 1.1, 0, 0, 2.2, c(214, 60, 74))
	K(6.2, 0.2, 1.4, 0, 2.3, 2.25, HOLZH, HOLZ_M)
	K(6, 0.14, 0.1, 0, 1.9, 2.8, glut(GELB), NEON)
	for i = -1, 1 do
		S(0.26, 1.1, i * 1.9, 1.5, 3.6, c(90, 210, 220))
		S(1.5, 0.24, i * 1.9, 0, 3.6, STAHL, METALL)
	end
	for i = -1, 1, 2 do S(0.4, 0.95, i * 1.5, 2.5, 2.3, CREME) end
end
E.kuehlregal = function()
	K(3, 5.4, 1.5, 0, 0, 0.85, c(70, 96, 190), METALL)
	K(2.5, 4.2, 0.1, 0, 0.8, 1.62, if nacht then c(150, 190, 214) else c(214, 240, 252), NEON)
	for i = 0, 2 do
		K(2.5, 0.1, 0.24, 0, 0.9 + i * 1.35, 1.72, STAHL, METALL)
		K(1, 0.85, 0.2, -0.6, 1 + i * 1.35, 1.74, ({ ORANGE, GRUEN, ROSA })[i + 1])
		K(1, 0.7, 0.2, 0.6, 1 + i * 1.35, 1.74, ({ LILA, ROT, BLAU })[i + 1])
	end
end
E.laternen = function()
	for i = -1, 1 do
		B(1.1, i * 1.15, 4.9 - math.abs(i) * 0.5, 0.9, if i == 0 then GELB else ROT, NEON).Color = if i == 0 then warm() else glut(c(226, 66, 54))
		S(hoehe - 5.38 + math.abs(i) * 0.5, 0.1, i * 1.15, 5.36 - math.abs(i) * 0.5, 0.9, DUNKEL) -- Schnur bis zur Decke
	end
	K(3.2, 1.5, 1.4, 0, 0, 0.9, c(214, 60, 74))
	S(0.9, 1.2, 0, 1.5, 0.9, STAHL, METALL)
	S(0.2, 1.3, 0, 2.4, 0.9, DUNKEL, METALL)
end

-- ---------- Neon: Rechenzentrum ----------
E.server = function()
	for i = -1, 1 do
		local x = i * 1.95
		K(1.8, 5.5, 1.6, x, 0, 0.9, c(84, 92, 134), METALL)
		K(1.5, 5, 0.06, x, 0.25, 1.72, c(48, 52, 80))
		for r = 0, 4 do K(1.25, 0.2, 0.08, x, 0.7 + r * 0.95, 1.76, glut(({ CYAN, c(110, 240, 140), PINK, GELB })[1 + (r * 2 + i) % 4]), NEON) end
	end
end
E.bedienpult = function()
	K(3.4, 2, 1.4, 0, 0, 1.2, c(120, 112, 180), METALL)
	K(3.5, 0.2, 1.7, 0, 2, 1.25, CREME)
	for _, v in { -1, 1 } do
		K(1.5, 1.3, 0.14, v * 0.85, 2.2, 0.9, DUNKEL, nil, nil, -v * 0.2)
		K(1.3, 1.1, 0.06, v * 0.85, 2.3, 1, glut(if v == 1 then CYAN else c(120, 240, 150)), NEON, nil, -v * 0.2)
	end
	K(1.4, 0.12, 0.6, 0, 2.2, 1.7, DUNKEL)
	R(0.1, 1.4, 0, 5, 0.1, glut(PINK), NEON)
	R(0.1, 1.05, 0, 5, 0.16, c(84, 92, 134))
end
E.kabelwand = function()
	for i = 0, 3 do K(0.3, 6.6, 0.3, -1.2 + i * 0.8, 0, 0.25, ({ ORANGE, CYAN, GELB, PINK })[i + 1]) end
	K(3.2, 1.7, 1.2, 0, 0, 0.8, c(120, 112, 180), METALL)
	K(3.2, 0.9, 0.5, 0, 3.6, 0.4, c(84, 92, 134), METALL)
	K(2.4, 0.2, 0.1, 0, 3.95, 0.68, glut(c(110, 240, 140)), NEON)
end

-- ---------- Hutladen ----------
E.huete = function()
	for i = 0, 1 do K(5.8, 0.2, 1.3, 0, 1.6 + i * 2, 0.75, HOLZH, HOLZ_M) end
	K(5.8, 1.6, 1.3, 0, 0, 0.75, c(236, 226, 210))
	-- Zylinder, Kappe, Cowboyhut / Krone, Partyhut, Bommelmütze
	S(0.14, 1.6, -2, 1.8, 0.8, DUNKEL)
	S(0.95, 1.05, -2, 1.94, 0.8, DUNKEL)
	S(0.22, 1.08, -2, 2.02, 0.8, ROT)
	B(1.2, 0, 2.15, 0.75, BLAU)
	K(1, 0.14, 0.9, 0, 2.05, 1.4, BLAU)
	S(0.14, 1.8, 2, 1.8, 0.95, HOLZ, LEDER)
	K(0.85, 0.75, 0.9, 2, 1.94, 0.95, HOLZ, LEDER)
	S(0.6, 1.2, -2, 3.8, 0.8, GOLD, METALL)
	for i = -1, 1 do K(0.3, 0.4, 0.14, -2 + i * 0.4, 4.35, 1.32 - math.abs(i) * 0.14, GOLD, METALL, nil, nil, PI / 4) end
	B(1.2, 0, 4.2, 0.8, ROT)
	S(0.35, 1.24, 0, 3.8, 0.8, CREME)
	B(0.45, 0, 4.95, 0.8, CREME)
	S(0.12, 1.5, 2, 3.8, 0.8, GRUEN)
	S(0.8, 0.95, 2, 3.92, 0.8, GRUEN)
	K(0.14, 0.9, 0.3, 2.45, 4.2, 0.9, GELB, nil, nil, nil, -0.3)
end
E.spiegel = function()
	K(1.9, 4.6, 0.2, -0.6, 0.5, 0.2, GOLD, HOLZ_M)
	local s = K(1.55, 4.2, 0.1, -0.6, 0.7, 0.3, c(190, 220, 236))
	s.Reflectance = 0.25
	S(0.5, 1.5, 1.1, 0, 1.2, ROT, LEDER)
	S(0.14, 1.6, 1.1, 0.5, 1.2, dunkler(ROT, 0.2), LEDER)
end
E.kasse = function()
	K(3, 2.2, 1.3, 0, 0, 1.4, TUERKIS)
	K(3.2, 0.2, 1.5, 0, 2.2, 1.4, HOLZH, HOLZ_M)
	K(1.2, 0.8, 0.9, 0.6, 2.4, 1.4, DUNKEL, METALL)
	K(0.8, 0.4, 0.1, 0.6, 3.2, 1.3, glut(c(120, 240, 150)), NEON)
	S(0.5, 0.94, -0.9, 2.4, 1.4, ROSA)
	S(0.12, 0.98, -0.9, 2.86, 1.4, CREME)
	K(2.6, 1, 0.12, 0, 4.4, 0.1, ROT)
	K(2, 0.3, 0.1, 0, 4.75, 0.18, CREME)
end

-- ---------- Tempel: Schatzkammer ----------
E.schatz = function()
	-- goldene Totenmaske an der Wand: glühende Augen, zwei Reißzähne, roter Stein in der Stirn
	R(0.2, 2.6, 0, 5, 0.12, GOLD, METALL)
	R(0.3, 0.44, 0, 5.82, 0.17, ROT)
	for _, v in { -1, 1 } do
		D(v * 1.02, 5.02, if v > 0 then PI + 0.34 else -0.34, 0.95, -v * 0.44, 0.24, 0.1, ROT, NEON)
		D(v * 0.5, 4.6, -PI / 2 - v * 0.1, 0.95, -v * 0.34, 0.24, 0.1, WEISS)
	end
	-- offene Truhe, aus der das Gold quillt
	K(3, 1.4, 1.9, 0, 0, 1.9, c(166, 92, 48), HOLZ_M)
	for i = -1, 1 do K(0.3, 1.46, 2, i * 1.2, 0, 1.9, GOLD, METALL) end
	K(3, 1.5, 0.4, 0, 1.4, 0.8, c(190, 108, 58), HOLZ_M, -0.25)
	for i = -1, 1 do B(1.3, i * 0.8, 1.35, 1.9, GOLD, METALL) end
	K(0.5, 0.5, 0.5, -0.45, 1.9, 2.3, ROT, nil, 0.6, 0.6)
	K(0.5, 0.5, 0.5, 0.5, 1.85, 2.4, c(60, 160, 240), nil, 0.6, 0.3)
	B(0.9, -2, 0.45, 2.6, GOLD, METALL)
	B(0.7, 2.1, 0.35, 2.8, GOLD, METALL)
	-- zwei Götzen auf Sockeln
	for _, v in { -1, 1 } do
		K(1.2, 1.9, 1.2, v * 2.4, 0, 0.8, c(214, 196, 150), M.Limestone)
		K(0.8, 1.1, 0.7, v * 2.4, 1.9, 0.8, TUERKIS)
		K(1, 0.8, 0.8, v * 2.4, 3, 0.8, GOLD, METALL)
	end
end
E.amphoren = function()
	for i = -1, 1 do
		local f = ({ c(206, 98, 58), TUERKIS, c(226, 160, 80) })[i + 2]
		local x, z = i * 1.15, 0.9 + math.abs(i) * 0.2
		S(0.95, 0.6, x, 0, z, dunkler(f, 0.3))
		B(1.2, x, 1, z, f)
		S(1.1, 0.4, x, 1.4, z, f)
		S(0.14, 0.7, x, 2.4, z, dunkler(f, 0.3))
	end
	K(2.8, 1.7, 0.1, 0, 3.4, 0.1, c(214, 78, 56), M.Carpet)
	K(2, 0.9, 0.06, 0, 3.8, 0.18, GOLD, M.Carpet)
end
E.fackel = function()
	K(1.1, 3.4, 1.1, 0, 0, 0.9, c(214, 196, 150), M.Limestone)
	S(0.5, 1.5, 0, 3.4, 0.9, GOLD, METALL)
	leuchte(B(1, 0, 4.25, 0.9, c(255, 150, 50), NEON), c(255, 190, 120))
	B(0.6, 0.15, 4.85, 0.9, glut(c(255, 210, 90)), NEON)
	K(1.6, 0.5, 1.5, 0, 0, 0.95, c(170, 148, 104), M.Limestone)
end

-- ---------- Tempel: Schriftrollen ----------
E.schriften = function()
	-- Fächer mit Rollen (man sieht ihre runden Enden)
	K(5.6, 3.3, 0.2, 0, 2.6, 0.1, c(112, 72, 46), HOLZ_M)
	for i = 0, 2 do K(5.8, 0.2, 1.1, 0, 2.5 + i * 1.65, 0.6, c(204, 140, 76), HOLZ_M) end
	for i = 0, 8 do
		local r, s = i // 5, i % 5
		R(0.9, 0.85, -2.2 + s * 1.05 + r * 0.45, 3.15 + r * 1.65, 0.65, if (i * 3) % 4 == 0 then c(222, 94, 66) else c(250, 230, 180))
	end
	-- Lesepult mit offener Rolle und Kerze
	K(4.4, 0.24, 1.7, 0, 2, 2.2, c(204, 140, 76), HOLZ_M)
	for _, v in { -1, 1 } do K(0.6, 2, 1.4, v * 1.7, 0, 2.2, c(166, 104, 58), HOLZ_M) end
	K(2.2, 0.1, 1.2, -0.2, 2.24, 2.3, c(252, 238, 200))
	for _, v in { -1, 1 } do S(1.3, 0.34, -0.2 + v * 1.15, 1.76, 2.3, c(222, 94, 66), nil, PI / 2) end
	S(0.95, 0.34, 1.7, 2.09, 2.1, CREME)
	B(0.34, 1.7, 3.2, 2.1, warm(), NEON)
end
E.himmelskugel = function()
	S(1.6, 0.4, 0, 0, 1.2, GOLD, METALL)
	S(0.3, 1.5, 0, 0, 1.2, GOLD, METALL)
	B(1.8, 0, 2.7, 1.2, c(52, 120, 180))
	R(0.16, 2.5, 0, 2.7, 1.2, GOLD, METALL)
	K(2.4, 0.16, 0.3, 0, 2.62, 2.1, GOLD, METALL, nil, nil, 0.4)
	K(2.6, 1.6, 0.1, 0, 4.6, 0.1, c(250, 230, 180))
	for i = 0, 3 do D(-0.5 + i * 0.5, 6 - (i % 3) * 0.12, -PI / 2 - 0.4, 1.2 - (i % 3) * 0.2, 0.2, 0.18, 0.06, ROT) end
end

-- ---------- Tempel: Gemach mit Harfe ----------
E.gemach = function()
	-- Ruhebett mit Baldachin
	K(5, 0.8, 2.2, 0, 0.3, 1.4, c(204, 140, 76), HOLZ_M)
	K(4.7, 0.5, 2, 0, 1.1, 1.4, c(214, 70, 62), LEDER)
	for _, v in { -1, 1 } do
		S(6, 0.35, v * 2.55, 0, 0.5, GOLD, METALL)
		K(0.9, 4.5, 0.16, v * 2, 1.5, 0.35, c(244, 226, 190), LEDER)
	end
	K(5.6, 0.9, 0.9, 0, 5.2, 0.6, c(214, 70, 62), LEDER)
	K(5.7, 0.2, 1, 0, 5.1, 0.6, GOLD, LEDER)
	S(2, 0.8, -1.9, 1.35, 1.4, GOLD, LEDER, PI / 2)
	K(1, 0.9, 0.35, 0.4, 1.6, 0.8, TUERKIS, LEDER, -0.3, nil, 0.3)
	K(1, 0.9, 0.35, 1.5, 1.6, 0.8, GELB, LEDER, -0.3, nil, -0.2)
end
E.harfe = function()
	K(0.3, 3.8, 0.4, -1, 0.3, 1.1, GOLD, HOLZ_M)
	K(3, 0.35, 0.45, 0.2, 3.5, 1.1, GOLD, HOLZ_M, nil, nil, -0.42)
	K(3.5, 0.5, 0.6, 0.2, 1.16, 1.1, c(204, 140, 76), HOLZ_M, nil, nil, 0.75)
	for i = 0, 4 do K(0.07, 2.9 - i * 0.55, 0.07, -0.7 + i * 0.42, 0.8 + i * 0.35, 1.1, WEISS) end
	K(2.6, 0.3, 1.2, 0, 0, 1.1, c(166, 104, 58), HOLZ_M)
end
E.obst = function()
	S(0.24, 2.6, 0, 1.5, 1.3, c(222, 206, 166), M.Limestone)
	S(1.5, 0.8, 0, 0, 1.3, c(206, 186, 140), M.Limestone)
	S(0.4, 1.6, 0, 1.74, 1.3, GOLD, METALL)
	for i = 0, 4 do B(0.6, math.cos(i * 1.26) * 0.42, 2.3, 1.3 + math.sin(i * 1.26) * 0.42, ({ ROT, GRUEN, ORANGE, LILA, GELB })[i + 1]) end
	K(2.4, 2.4, 0.1, 0, 3.6, 0.1, TUERKIS, M.Carpet)
	D(0.8, 5.7, -PI / 2 - 0.62, 2.3, 0.5, 0.18, 0.06, GOLD, M.Carpet)
end

-- ---------- Mond: Labor ----------
E.labortank = function()
	-- großer Glastank mit einem Gewächs vom Mond
	S(0.8, 2.8, -1.6, 0, 1.6, STAHL, METALL)
	S(0.7, 2.8, -1.6, 5.2, 1.6, STAHL, METALL)
	local w = S(4.4, 2.4, -1.6, 0.8, 1.6, c(90, 240, 160))
	w.Transparency = 0.55
	S(2.4, 0.4, -1.6, 0.8, 1.6, c(176, 80, 200))
	B(1.3, -1.6, 3.6, 1.6, c(236, 96, 200))
	for i = -1, 1, 2 do B(0.7, -1.6 + i * 0.6, 2.4 + i * 0.4, 1.8, c(250, 170, 80)) end
	S(0.16, 2.9, -1.6, 0.85, 1.6, glut(c(120, 255, 170)), NEON)
	-- Labortisch mit bunten Kolben und Bildschirm
	K(2.9, 0.2, 1.8, 1.55, 2.2, 1.2, WEISS)
	K(2.7, 2.2, 1.5, 1.55, 0, 1.1, c(96, 132, 190), METALL)
	for i = 0, 2 do
		local f = ({ c(250, 90, 120), c(90, 190, 255), c(250, 206, 70) })[i + 1]
		B(0.7, 0.6 + i * 0.85, 2.72, 1.5, f)
		S(0.6, 0.24, 0.6 + i * 0.85, 2.95, 1.5, GLAS)
	end
	K(2.6, 1.6, 0.14, 1.6, 4, 0.2, DUNKEL)
	K(2.35, 1.35, 0.06, 1.6, 4.12, 0.3, glut(c(80, 180, 240)), NEON)
	for i = 0, 2 do K(0.3, 0.4 + i * 0.3, 0.06, 0.95 + i * 0.6, 4.25, 0.36, WEISS) end
end
E.mikroskop = function()
	K(3.2, 2.2, 1.5, 0, 0, 0.9, c(96, 132, 190), METALL)
	K(3.4, 0.2, 1.7, 0, 2.2, 0.95, WEISS)
	K(0.9, 0.2, 1, -0.7, 2.4, 1.1, DUNKEL)
	K(0.24, 1.5, 0.3, -0.7, 2.5, 0.7, ORANGE)
	S(1.3, 0.42, -0.7, 3.1, 1.15, ORANGE, METALL, 0.35)
	for i = 0, 2 do S(0.95, 0.3, 0.3 + i * 0.45, 2.4, 1.1, ({ ROT, GRUEN, LILA })[i + 1]) end
	K(1.5, 0.16, 0.5, 0.75, 2.75, 1.1, STAHL, METALL)
	R(0.14, 1.8, 0, 5, 0.1, c(110, 190, 250))
	R(0.2, 0.7, 0.2, 5.1, 0.13, WEISS)
end
E.raumanzug = function()
	-- Raumanzug am Ständer
	K(1.5, 1.9, 1, 0, 2, 0.9, WEISS)
	B(1.4, 0, 4.4, 0.9, WEISS)
	B(1.15, 0, 4.4, 1.1, c(240, 160, 50)).Reflectance = 0.2
	for _, v in { -1, 1 } do
		K(0.5, 1.7, 0.6, v * 1.05, 2.1, 0.9, WEISS, nil, nil, nil, v * 0.12)
		K(0.62, 1.8, 0.8, v * 0.42, 0.3, 0.9, c(226, 232, 242))
	end
	K(1, 0.7, 0.16, 0, 2.9, 1.45, ORANGE)
	K(2.8, 0.3, 1.6, 0, 0, 0.9, c(96, 132, 190), METALL)
	K(2.8, 6.2, 0.14, 0, 0, 0.1, c(70, 104, 170), METALL)
end

-- ---------- Mond: Gewächshaus ----------
E.beete = function()
	for _, y in { 0.9, 3.6 } do
		K(5.8, 0.7, 1.7, 0, y, 1.1, c(250, 250, 250))
		K(5.5, 0.1, 1.4, 0, y + 0.7, 1.1, c(134, 88, 58))
		K(5.6, 0.16, 0.3, 0, y + 2.4, 1, glut(c(255, 120, 220)), NEON)
	end
	for i = 0, 3 do
		B(1.25, -2.1 + i * 1.4, 2.1, 1.1, if i % 2 == 0 then c(80, 176, 84) else c(120, 200, 80))
		B(1.15, -2.1 + i * 1.4, 4.8, 1.1, if i % 2 == 0 then c(120, 200, 80) else c(80, 176, 84))
		B(0.42, -1.9 + i * 1.4, 2.1, 1.7, ROT)
		if i < 3 then B(0.42, -1.5 + i * 1.4, 4.7, 1.65, ORANGE) end
	end
	for _, v in { -1, 1 } do K(0.24, 6.3, 0.3, v * 2.85, 0, 0.9, STAHL, METALL) end
end
E.wasserrohr = function()
	S(4.6, 1.6, 0.6, 0, 1, c(70, 160, 230), METALL)
	S(0.3, 1.7, 0.6, 2.2, 1, WEISS)
	Q(2, 0.4, -0.7, 4.2, 0.8, ORANGE)
	S(3, 0.4, -1.5, 1.2, 0.8, ORANGE)
	R(0.2, 1, -1.5, 2.6, 1.15, ROT)
	pflanze(-1.2, 1.4, 0, 0.9, WEISS)
end
E.riesenblume = function()
	S(1, 1.6, 0, 0, 1.2, ORANGE)
	S(3, 0.3, 0, 1, 1.2, c(80, 176, 84))
	for i = 0, 4 do B(1, math.cos(i * 1.257) * 0.85, 4.4 + math.sin(i * 1.257) * 0.85, 1.2, GELB) end
	B(1.1, 0, 4.4, 1.4, c(166, 92, 48))
	for _, v in { -1, 1 } do B(0.9, v * 0.6, 2 + v * 0.3, 1.2, c(120, 200, 80)) end
end

-- ---------- Mond: Schlafkoje ----------
E.koje = function()
	-- Etagenbett mit Leiter
	for _, v in { -1, 1 } do K(0.3, 5.6, 2.2, v * 2.65, 0, 1.3, c(230, 234, 242), METALL) end
	for i, y in { 0.6, 3.4 } do
		K(5, 0.4, 2.1, 0, y, 1.3, c(96, 132, 190), METALL)
		K(4.9, 0.35, 1.9, 0, y + 0.4, 1.3, WEISS)
		K(3.4, 0.5, 2.06, 0.7, y + 0.42, 1.32, if i == 1 then ORANGE else BLAU, LEDER)
		K(0.95, 0.4, 1.4, -1.85, y + 0.75, 1.3, if i == 1 then c(140, 210, 240) else GELB, LEDER)
	end
	for _, v in { -1, 1 } do K(0.14, 4.4, 0.14, 1.6 + v * 0.42, 0, 2.5, GELB, METALL) end
	for i = 0, 3 do K(0.84, 0.14, 0.14, 1.6, 0.8 + i * 0.95, 2.5, GELB, METALL) end
	-- Bullauge mit der Erde
	R(0.2, 1.9, -0.9, 5.5, 0.1, c(230, 234, 242), METALL)
	R(0.24, 1.6, -0.9, 5.5, 0.14, c(24, 34, 74))
	R(0.28, 0.9, -0.8, 5.5, 0.16, c(70, 160, 240))
end
E.spind = function()
	for i = 0, 1 do
		local f = if i == 0 then ORANGE else c(96, 132, 190)
		K(1.55, 5.2, 1.4, -0.85 + i * 1.7, 0, 0.8, f, METALL)
		for r = 0, 2 do K(0.8, 0.1, 0.08, -0.85 + i * 1.7, 4.2 + r * 0.25, 1.52, DUNKEL) end
		K(0.14, 0.6, 0.14, -0.35 + i * 1.7, 2.6, 1.55, CREME)
	end
	B(1.2, -0.85, 5.75, 0.8, WEISS)
end

-- ---------- Mond: Leitzentrale ----------
E.zentrale = function()
	-- Bildwand mit Planet und Bahn
	K(6, 3.1, 0.2, 0, 3, 0.12, c(120, 134, 164), METALL)
	K(5.7, 2.8, 0.08, 0, 3.15, 0.24, c(30, 44, 104))
	R(0.12, 2, -1, 4.55, 0.26, c(60, 150, 235))
	R(0.14, 1.1, -0.75, 4.75, 0.3, c(100, 200, 110))
	K(4.6, 0.1, 0.06, 0.2, 4.5, 0.4, glut(ORANGE), NEON, nil, nil, 0.3)
	R(0.16, 0.6, 1.9, 5.05, 0.3, c(230, 230, 236))
	for i = 0, 2 do K(0.18, 0.18, 0.06, 0.9 + i * 0.7, 3.5 + (i % 2) * 0.4, 0.32, WEISS, NEON) end
	-- Pult mit bunten Tasten
	K(5.6, 1.9, 1.1, 0, 0, 2.2, WEISS, METALL)
	K(5.7, 0.2, 1.6, 0, 1.95, 2.3, c(96, 132, 190), METALL, 0.35)
	for i = 0, 5 do K(0.5, 0.2, 0.45, -2.2 + i * 0.88, 2.12, 2.35, ({ ROT, GELB, GRUEN, CYAN, ORANGE, PINK })[i + 1], nil, 0.35) end
	K(1.5, 1.4, 0.3, 0, 2.2, 1.2, ORANGE, LEDER)
end
E.funkgeraet = function()
	K(3.2, 2.2, 1.4, 0, 0, 0.9, WEISS, METALL)
	K(2.4, 1.9, 1, -0.2, 2.2, 0.9, ORANGE, METALL)
	R(0.14, 1.1, -0.7, 3.2, 1.45, DUNKEL)
	R(0.18, 0.9, -0.7, 3.2, 1.49, glut(c(110, 240, 140)), NEON)
	for i = 0, 1 do R(0.3, 0.45, 0.45, 2.75 + i * 0.75, 1.45, CREME) end
	S(2.4, 0.12, 0.9, 4.1, 0.9, STAHL, METALL)
	B(0.35, 0.9, 6.4, 0.9, glut(ROT), NEON)
end

-- ---------- Eis: Hüttenstube mit Ofen ----------
E.ofen = function()
	-- gusseiserner Ofen mit Feuer, Rohr und Kessel
	K(3, 0.3, 2.6, -1.4, 0, 1.4, c(150, 152, 160), M.Cobblestone)
	K(2.1, 2.3, 1.6, -1.4, 0.7, 1.2, c(92, 98, 118), METALL)
	for _, v in { -1, 1 } do K(0.3, 0.5, 1.4, -1.4 + v * 0.8, 0.3, 1.2, c(70, 74, 90), METALL) end
	K(1.4, 1.1, 0.14, -1.4, 1.2, 2.02, c(60, 62, 76), METALL)
	leuchte(K(1.05, 0.8, 0.12, -1.4, 1.35, 2.08, c(255, 140, 46), NEON), c(255, 178, 110))
	K(2.4, 0.22, 1.9, -1.4, 3, 1.2, c(70, 74, 90), METALL)
	S(hoehe - 3.22, 0.6, -1.4, 3.2, 0.8, c(92, 98, 118), METALL)
	B(0.95, -1.9, 3.6, 1.6, ROT)
	-- Holzstapel
	for i = 0, 5 do R(1.4, 0.72, 0.55 + (i % 3) * 0.74 + (i // 3) * 0.37, 0.36 + (i // 3) * 0.64, 1, if i % 2 == 0 then HOLZH else c(200, 146, 90), HOLZ_M) end
	-- Skier an der Wand
	for _, v in { -1, 1 } do K(0.36, 4.4, 0.12, 1.4 + v * 0.55, 1.9, 0.23, ROT, nil, nil, nil, v * 0.24) end
	K(1.2, 0.8, 0.14, 1.4, 5.5, 0.16, CREME)
end
E.schaukelstuhl = function()
	K(1.9, 2.3, 0.3, 0, 1.4, 0.8, c(60, 130, 90), LEDER, -0.2)
	K(1.9, 0.4, 1.7, 0, 1.3, 1.6, c(60, 130, 90), LEDER)
	for _, v in { -1, 1 } do
		K(0.2, 0.24, 3, v * 0.85, 0.1, 1.5, HOLZ, HOLZ_M)
		K(0.24, 1.7, 0.24, v * 0.95, 0.3, 2.1, HOLZ, HOLZ_M)
		K(0.3, 0.2, 1.7, v * 0.95, 2.1, 1.5, HOLZ, HOLZ_M)
	end
	K(1.3, 0.12, 1.1, 0.1, 1.72, 1.7, ROT, M.Carpet)
end
E.geweih = function()
	-- Elchkopf aus Holz
	K(1.5, 1.9, 0.2, 0, 4, 0.1, HOLZD, HOLZ_M)
	K(0.9, 1.2, 1.1, 0, 4.3, 0.7, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do
		K(1.5, 0.3, 0.3, v * 1, 5.4, 0.6, HOLZH, HOLZ_M, nil, nil, v * 0.35)
		K(0.28, 0.9, 0.28, v * 1.6, 5.6, 0.6, HOLZH, HOLZ_M)
		K(0.28, 0.7, 0.28, v * 1, 5.4, 0.6, HOLZH, HOLZ_M)
	end
	K(3, 1.4, 1.3, 0, 0, 0.8, HOLZ, HOLZ_M)
	S(0.8, 0.7, -0.8, 1.4, 0.8, ROT)
	S(0.8, 0.7, 0.2, 1.4, 0.8, BLAU)
end

-- ---------- Eis: Forschungsstation ----------
E.forschung = function()
	-- Karte vom Eis mit roten Fähnchen
	K(4.4, 2.7, 0.12, 0, 3.4, 0.08, HOLZ, HOLZ_M)
	K(4.1, 2.4, 0.06, 0, 3.55, 0.16, c(70, 150, 214))
	R(0.08, 1.9, -0.3, 4.75, 0.18, WEISS)
	R(0.09, 1.2, 0.8, 4.5, 0.18, WEISS)
	for i = 0, 2 do K(0.3, 0.42, 0.1, -0.8 + i * 0.75, 4.3 + (i % 2) * 0.5, 0.26, ROT) end
	-- Tisch mit Funkgerät, Lampe und Eisproben
	K(5.4, 0.24, 1.8, 0, 2, 1.4, HOLZH, HOLZ_M)
	for _, v in { -1, 1 } do K(0.4, 2, 1.5, v * 2.4, 0, 1.4, HOLZ, HOLZ_M) end
	K(1.7, 1.1, 0.9, -1.6, 2.24, 1.2, ORANGE, METALL)
	R(0.16, 0.7, -1.9, 2.8, 1.68, CREME)
	S(1.6, 0.1, -0.95, 3.3, 1.2, DUNKEL, METALL)
	for i = 0, 2 do S(1.3, 0.42, 0.5 + i * 0.6, 2.24, 1.4, c(150, 224, 255), M.SmoothPlastic) end
	K(2, 0.3, 0.6, 1.1, 2.5, 1.4, STAHL, METALL)
	K(1.4, 1.2, 1.2, 0, 0, 1.4, BLAU, METALL)
end
E.pinguin = function()
	-- ein Pinguin wohnt mit
	S(0.5, 2.6, 0, 0, 1.4, WEISS, M.Snow)
	B(1.7, 0, 1.4, 1.4, c(58, 66, 92))
	B(1.35, 0, 1.35, 1.66, WEISS)
	B(1.15, 0, 2.6, 1.4, c(58, 66, 92))
	V(0.4, 0.3, 0.5, 0, 2.45, 2.1, ORANGE, nil, PI)
	for _, v in { -1, 1 } do
		B(0.24, v * 0.25, 2.8, 1.9, WEISS)
		K(0.2, 1.1, 0.6, v * 0.88, 0.95, 1.4, c(58, 66, 92), nil, nil, nil, v * 0.3)
	end
	K(1, 0.2, 0.9, 0, 0.5, 1.8, ORANGE)
	K(2.8, 1.6, 0.1, 0, 4.2, 0.1, c(140, 210, 240))
	berg(2, 1.1, 0.1, 4.3, 0.2, WEISS)
end
E.schlitten = function()
	for _, v in { -1, 1 } do K(3, 0.7, 0.2, 0, 0, 1.4 + v * 0.6, STAHL, METALL) end
	K(3, 0.24, 1.6, 0, 0.7, 1.4, ROT, HOLZ_M)
	K(1.2, 1, 1.2, -0.6, 0.94, 1.4, c(60, 130, 90))
	K(1, 0.7, 1.1, 0.7, 0.94, 1.4, GELB)
	Q(1.6, 0.7, 0, 2.3, 1.4, BLAU, LEDER)
	K(0.16, 2.8, 0.16, -0.75, 2.6, 0.3, HOLZ, HOLZ_M, nil, nil, 0.3) -- Eispickel
	K(1.3, 0.24, 0.2, -1.17, 5.3, 0.3, STAHL, METALL, nil, nil, 0.3)
	Q(0.4, 1.2, 1, 4.4, 0.4, ORANGE, nil, PI / 2) -- Seilrolle
	Q(0.5, 0.6, 1, 4.4, 0.4, dunkler(ORANGE, 0.35), nil, PI / 2)
end

-- ---------- Schlafzimmer (Hütte, Hafen, Dachgarten) ----------
local function bett(decke: Color3, streif: Color3, holz: Color3)
	K(5.4, 0.7, 2.4, 0, 0.25, 1.5, holz, HOLZ_M)
	K(0.35, 2.9, 2.6, -2.75, 0, 1.5, dunkler(holz, 0.2), HOLZ_M)
	K(0.35, 1.7, 2.6, 2.75, 0, 1.5, dunkler(holz, 0.2), HOLZ_M)
	K(5.1, 0.5, 2.3, 0, 0.95, 1.5, WEISS)
	K(1.2, 0.5, 1.7, -1.85, 1.4, 1.5, c(180, 220, 246), LEDER)
	K(3.5, 0.66, 2.5, 0.8, 0.95, 1.52, decke, LEDER)
	K(0.5, 0.74, 2.6, -0.75, 0.95, 1.52, streif, LEDER)
end
E.bett = function()
	bett(c(74, 120, 214), GELB, HOLZ)
	-- Teddy
	B(0.8, 0.9, 1.95, 1.4, c(196, 132, 76))
	B(0.62, 0.9, 2.55, 1.4, c(196, 132, 76))
	for _, v in { -1, 1 } do B(0.24, 0.9 + v * 0.26, 2.85, 1.4, c(196, 132, 76)) end
	-- Bild: Blutmond, von drei Krallen zerrissen
	K(3.4, 1.9, 0.12, -0.2, 3.7, 0.08, WEISS)
	K(3.1, 1.6, 0.06, -0.2, 3.85, 0.16, c(44, 58, 130))
	R(0.08, 1.1, -0.9, 4.7, 0.2, ROT)
	for i = 0, 2 do D(-0.2 + i * 0.52, 5.35 - (i % 2) * 0.02, -PI / 2 - 0.45, 1.45 - math.abs(i - 1) * 0.25, 0.2, 0.22, 0.06, WEISS) end
end
E.huettenbett = function()
	bett(c(206, 58, 54), WEISS, HOLZH)
	K(0.5, 0.74, 2.6, 1.2, 0.95, 1.52, WEISS, LEDER)
	K(3.1, 1.9, 0.12, 0, 3.7, 0.08, HOLZD, HOLZ_M)
	K(2.8, 1.6, 0.06, 0, 3.85, 0.16, c(126, 200, 244))
	berg(1.7, 1.2, -0.4, 3.9, 0.22, WEISS)
	K(2.8, 0.2, 0.08, 0, 3.86, 0.24, c(60, 130, 90))
end
E.schrank = function()
	K(3.2, 5.2, 1.5, 0, 0, 0.85, HOLZH, HOLZ_M)
	K(3.4, 0.3, 1.7, 0, 5.2, 0.85, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do
		K(1.35, 4.3, 0.1, v * 0.76, 0.5, 1.62, HOLZ, HOLZ_M)
		B(0.22, v * 0.22, 2.6, 1.74, GOLD, METALL)
	end
	K(1.6, 0.9, 1.1, -0.4, 5.5, 0.8, ROT, LEDER) -- Koffer
end
E.nachttisch = function()
	K(1.6, 1.7, 1.4, 0, 0, 0.9, HOLZ, HOLZ_M)
	K(1.2, 0.5, 0.1, 0, 0.95, 1.62, HOLZH, HOLZ_M)
	S(0.95, 0.5, 0, 1.4, 0.9, TUERKIS)
	leuchte(S(0.8, 1.2, 0, 2.3, 0.9, warm(), NEON))
	K(2.6, 0.2, 0.8, 0, 4.2, 0.45, HOLZ, HOLZ_M)
	buecher(2.2, 0, 4.4, 0.5)
end

-- ---------- Wüste: Basar ----------
E.basar = function()
	-- gestreiftes Tuchdach auf zwei Stangen
	for i = 0, 5 do K(1, 0.14, 2.5, -2.5 + i, 4.9, 1.6, if i % 2 == 0 then ROT else CREME, LEDER, 0.32) end
	for _, v in { -1, 1 } do K(0.22, 4.9, 0.22, v * 2.8, 0, 2.7, HOLZ, HOLZ_M) end
	-- Tisch mit Gewürzen in Schalen
	K(6, 1.7, 1.9, 0, 0, 1.8, TUERKIS, LEDER)
	K(6.1, 0.3, 2, 0, 1.6, 1.8, HOLZH, HOLZ_M)
	for i = 0, 3 do
		local f = ({ c(222, 64, 40), GELB, c(120, 170, 60), c(238, 130, 40) })[i + 1]
		S(0.5, 1.2, -2.2 + i * 1.47, 1.9, 2.1, HOLZD, HOLZ_M)
		B(1.05, -2.2 + i * 1.47, 2.4, 2.1, f)
	end
	-- Regal dahinter: Krüge
	K(5.6, 0.2, 0.8, 0, 3.4, 0.5, HOLZ, HOLZ_M)
	for i = 0, 3 do S(0.8, 0.6, -2.1 + i * 1.4, 3.6, 0.5, ({ TUERKIS, ORANGE, LILA, GOLD })[i + 1]) end
end
E.teppiche = function()
	for i = 0, 2 do S(4.4 - i * 0.5, 0.85, -1.1 + i * 0.95, 0, 0.8 + i * 0.1, ({ ROT, LILA, TUERKIS })[i + 1], M.Carpet, nil, (i - 1) * 0.05) end
	for i = 0, 2 do S(0.3, 0.88, -1.1 + i * 0.95, 3 - i * 0.5, 0.8 + i * 0.1, GOLD, M.Carpet) end
	K(1.2, 0.5, 1.4, 1.3, 0, 1.6, ORANGE, M.Carpet)
	K(1.1, 0.5, 1.3, 1.3, 0.5, 1.6, BLAU, M.Carpet)
end
E.haengelampen = function()
	for i = -1, 1 do
		local y = 4.4 + math.abs(i) * 0.7
		S(hoehe - 0.02 - y, 0.08, i * 1.1, y, 0.9, DUNKEL, METALL)
		B(0.9, i * 1.1, y, 0.9, ({ glut(c(240, 90, 60)), warm(), glut(c(60, 180, 190)) })[i + 2], NEON)
		S(0.24, 0.5, i * 1.1, y + 0.4, 0.9, GOLD, METALL)
	end
	K(3, 1.5, 1.4, 0, 0, 0.9, HOLZ, HOLZ_M)
	S(0.9, 0.8, -0.8, 1.5, 0.9, GOLD, METALL)
	B(0.8, 0.6, 1.8, 0.9, ORANGE)
end

-- ---------- Wüste: Teezimmer ----------
E.teezimmer = function()
	-- Wandteppich mit drei Dolchen
	K(4.4, 2.8, 0.1, 0, 3.2, 0.08, c(190, 54, 60), M.Carpet)
	K(4.5, 0.3, 0.16, 0, 3.15, 0.1, GOLD, M.Carpet)
	K(4.5, 0.3, 0.16, 0, 5.75, 0.1, GOLD, M.Carpet)
	for i = -1, 1 do D(i * 1.4 - 0.35, 5.55, -PI / 2, if i == 0 then 2 else 1.6, 0.7, 0.16, 0.08, if i == 0 then GOLD else TUERKIS, M.Carpet) end
	-- Polsterbank mit Kissen
	K(5.8, 0.8, 1.9, 0, 0, 1.1, TUERKIS, LEDER)
	for i = 0, 3 do K(1.25, 1.15, 0.4, -2.1 + i * 1.4, 0.85, 0.6, ({ ORANGE, LILA, GELB, ROSA })[i + 1], LEDER, -0.25) end
	-- rundes Messingtischchen mit Kanne und Gläsern
	S(0.18, 2.5, 0, 1.25, 3, GOLD, METALL)
	S(1.25, 0.7, 0, 0, 3, HOLZ, HOLZ_M)
	B(0.8, -0.2, 1.8, 3, c(210, 220, 232), METALL)
	S(0.4, 0.2, -0.2, 2.1, 3, c(210, 220, 232), METALL)
	Q(0.7, 0.16, 0.3, 1.95, 3, c(210, 220, 232), METALL, nil, 0.6)
	for _, v in { -1, 1 } do S(0.42, 0.34, v * 0.85, 1.43, 3.2, glut(ORANGE), NEON) end
end

-- ---------- Wüste: Töpferei ----------
E.toepferei = function()
	for i = 0, 1 do K(5.8, 0.2, 1.1, 0, 2.5 + i * 1.9, 0.65, HOLZ, HOLZ_M) end
	for i = 0, 3 do
		local f = ({ TUERKIS, ORANGE, CREME, c(196, 84, 56) })[i + 1]
		local x = -2.1 + i * 1.4
		B(1.05, x, 3.15, 0.7, f)
		S(0.5, 0.5, x, 3.5, 0.7, f)
		S(1 + (i % 2) * 0.4, 0.75, x, 4.6, 0.7, ({ ROT, GELB, TUERKIS, BLAU })[i + 1])
	end
	-- Töpferscheibe mit einem Krug in Arbeit
	S(1.6, 1, 0, 0, 2.6, HOLZD, HOLZ_M)
	S(0.24, 2.4, 0, 1.6, 2.6, c(230, 214, 186))
	B(1.2, 0, 2.3, 2.6, c(214, 120, 76))
	S(0.7, 0.7, 0, 2.7, 2.6, c(214, 120, 76))
	S(0.24, 1.1, 1.9, 1.3, 2.8, TUERKIS)
	S(1.3, 0.3, 1.9, 0, 2.8, HOLZ, HOLZ_M)
	S(1, 1.1, -2, 0, 2.4, c(96, 160, 214))
end
E.brennofen = function()
	K(3, 2.6, 2, 0, 0, 1.1, c(206, 120, 84), M.Brick)
	Q(2, 3, 0, 2.6, 1.1, c(206, 120, 84), M.Brick, PI / 2)
	S(3, 0.9, 0, 3.8, 0.9, c(176, 98, 68), M.Brick)
	R(0.2, 1.7, 0, 1.6, 2.12, c(84, 60, 54))
	R(0.24, 1.3, 0, 1.6, 2.14, glut(c(255, 140, 46)), NEON)
end

-- ---------- Wohnzimmer (Atomsiedlung, Dachgarten) ----------
E.sofa = function()
	K(3.8, 0.4, 1.7, -0.6, 0, 1.3, HOLZD, HOLZ_M)
	K(4, 0.7, 1.9, -0.6, 0.4, 1.35, ROT, LEDER)
	K(4, 1.7, 0.6, -0.6, 1, 0.45, dunkler(ROT, 0.14), LEDER)
	for _, v in { -1, 1 } do K(0.6, 1.5, 2, -0.6 + v * 2.15, 0.3, 1.38, dunkler(ROT, 0.14), LEDER) end
	K(1, 1, 0.35, -1.75, 1.15, 1.05, GELB, LEDER, -0.25, nil, 0.2)
	K(1, 1, 0.35, 0.55, 1.15, 1.05, TUERKIS, LEDER, -0.25, nil, -0.2)
	-- Bild: Sonnenuntergang über dem Meer
	K(3.4, 2, 0.12, -0.6, 3.5, 0.08, HOLZD, HOLZ_M)
	K(3.1, 1.7, 0.06, -0.6, 3.65, 0.16, c(250, 176, 110))
	R(0.08, 1.1, -0.4, 4.5, 0.19, c(255, 236, 130))
	K(3.1, 0.75, 0.06, -0.6, 3.65, 0.25, c(50, 130, 190))
	-- Stehlampe
	S(4.2, 0.14, 2.35, 0, 0.9, GOLD, METALL)
	S(0.14, 1, 2.35, 0, 0.9, GOLD, METALL)
	leuchte(S(1, 1.4, 2.35, 4.1, 0.9, warm(), NEON))
end
E.fernseher = function()
	K(3.5, 1.1, 1.3, 0, 0.3, 0.8, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do K(0.2, 0.3, 1, v * 1.4, 0, 0.8, HOLZD, HOLZ_M) end
	K(3, 2.2, 0.8, 0, 1.4, 0.7, c(238, 150, 60))
	K(2.2, 1.75, 0.1, -0.25, 1.62, 1.14, glut(c(96, 200, 250)), NEON)
	-- im Fernsehen läuft gerade ein Roboter
	K(0.7, 0.6, 0.06, -0.3, 2, 1.22, DUNKEL)
	for _, v in { -1, 1 } do K(0.15, 0.15, 0.06, -0.3 + v * 0.17, 2.25, 1.27, GELB) end
	for i = 0, 1 do R(0.12, 0.34, 1.15, 2 + i * 0.6, 1.14, DUNKEL) end
	for _, v in { -1, 1 } do K(0.08, 1.4, 0.08, v * 0.45, 3.55, 0.7, STAHL, METALL, nil, nil, -v * 0.45) end
end
E.buecherregal = function()
	K(3.4, 5.6, 0.16, 0, 0, 0.1, HOLZD, HOLZ_M)
	for _, v in { -1, 1 } do K(0.18, 5.6, 1.1, v * 1.7, 0, 0.6, HOLZH, HOLZ_M) end
	for i = 0, 3 do K(3.3, 0.16, 1, 0, 0.1 + i * 1.75, 0.6, HOLZH, HOLZ_M) end
	buecher(3, 0, 0.26, 0.6)
	buecher(3, 0, 2.01, 0.6)
	pflanze(-0.9, 0.65, 3.76, 0.6, ORANGE)
	K(1.1, 0.9, 0.5, 0.7, 3.76, 0.6, TUERKIS)
end
E.couchtisch = function()
	K(4.6, 0.06, 2.4, 0, 0, 0, c(70, 150, 160), M.Carpet)
	K(4, 0.11, 1.8, 0, 0, 0, CREME, M.Carpet)
	S(0.18, 2, 0, 1.05, 0, HOLZH, HOLZ_M)
	S(1.05, 0.5, 0, 0.05, 0, HOLZD, HOLZ_M)
	S(0.3, 0.8, 0.2, 1.23, 0, BLAU)
	B(0.4, 0.2, 1.62, 0, ORANGE)
end

-- ---------- Küche ----------
local function kueche(front: Color3, kuehl: Color3, kachel: Color3)
	-- Herd mit Topf, darüber die Haube
	K(1.6, 2.1, 1.7, -2.2, 0, 0.9, WEISS, METALL)
	K(1.2, 1, 0.1, -2.2, 0.45, 1.78, DUNKEL)
	K(0.9, 0.6, 0.08, -2.2, 0.6, 1.84, glut(c(255, 160, 60)), NEON)
	S(0.8, 1, -2.2, 2.2, 0.9, ROT, METALL)
	S(0.12, 1.1, -2.2, 3, 0.9, dunkler(ROT, 0.25), METALL)
	V(1.8, 0.8, 1.3, -2.2, 4.5, 0.7, STAHL, METALL, PI)
	K(0.7, hoehe - 5.22, 0.7, -2.2, 5.2, 0.4, STAHL, METALL)
	-- Schränke, Arbeitsplatte, Kacheln
	K(2.8, 2.1, 1.7, 0, 0, 0.9, front)
	K(4.5, 0.18, 1.85, -0.85, 2.1, 0.95, CREME)
	for i = 0, 1 do K(1.2, 1.6, 0.06, -0.66 + i * 1.34, 0.3, 1.78, heller(front, 0.25)) end
	K(4.4, 1.9, 0.06, -0.8, 2.3, 0.04, kachel)
	K(2.8, 1.6, 1, 0, 4.2, 0.55, front)
	for i = 0, 1 do K(1.2, 1.3, 0.06, -0.66 + i * 1.34, 4.35, 1.08, heller(front, 0.25)) end
	B(0.5, -0.4, 2.55, 1, ORANGE)
	B(0.5, 0.05, 2.55, 1.2, GRUEN)
	-- Kühlschrank
	K(1.7, 5.2, 1.8, 2.2, 0, 0.95, kuehl, METALL)
	K(1.8, 0.1, 1.9, 2.2, 3.5, 0.95, dunkler(kuehl, 0.35))
	for i = 0, 1 do K(0.14, 1, 0.16, 1.57, 2.2 + i * 1.6, 1.92, if kuehl == WEISS then STAHL else WEISS, METALL) end
end
E.kueche = function() kueche(TUERKIS, c(246, 120, 100), c(252, 236, 180)) end
E.kombuese = function() kueche(BLAU, WEISS, c(236, 244, 250)) end
E.esstisch = function()
	-- Tisch mit karierter Decke, zwei Stühle
	K(2.4, 0.2, 2, 0, 2, 1.6, WEISS)
	K(2.5, 0.34, 0.8, 0, 1.91, 1.6, ROT)
	S(2, 0.5, 0, 0, 1.6, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do
		K(0.18, 1.9, 1.1, v * 1.7, 1.3, 1.6, HOLZH, HOLZ_M)
		K(0.9, 0.18, 1.1, v * 1.34, 1.2, 1.6, HOLZH, HOLZ_M)
		K(0.7, 1.2, 0.9, v * 1.36, 0, 1.6, HOLZ, HOLZ_M)
	end
	S(0.7, 0.34, 0, 2.2, 1.6, BLAU)
	B(0.6, 0, 3.1, 1.6, GELB)
end
E.tellerbord = function()
	for i = 0, 1 do K(3.3, 0.16, 0.8, 0, 3.2 + i * 1.5, 0.45, HOLZH, HOLZ_M) end
	for i = 0, 2 do R(0.12, 1.05, -1.05 + i * 1.05, 3.9, 0.36, ({ BLAU, GELB, ROT })[i + 1]) end
	for i = 0, 2 do S(0.6, 0.55, -1 + i, 4.86, 0.5, ({ ORANGE, TUERKIS, ROSA })[i + 1]) end
	K(3, 2, 1.4, 0, 0, 0.8, HOLZ, HOLZ_M)
	pflanze(0.8, 0.8, 2, 0.6, WEISS)
end

-- ---------- Atelier ----------
E.staffelei = function()
	-- großes Bild auf der Staffelei
	for _, v in { -1, 1 } do K(0.22, 5.6, 0.22, -0.8 + v * 0.95, 0, 1.6, HOLZ, HOLZ_M, -0.12, nil, v * 0.12) end
	K(3.4, 0.2, 0.6, -0.8, 1.7, 2.05, HOLZH, HOLZ_M)
	K(3.3, 2.7, 0.14, -0.8, 1.9, 1.9, WEISS, nil, -0.1)
	K(3, 2.4, 0.08, -0.8, 2.05, 1.99, c(120, 200, 246), nil, -0.1)
	K(3, 0.8, 0.08, -0.8, 2.08, 2.12, GRUEN, nil, -0.1)
	K(1, 0.8, 0.08, -1.3, 2.7, 2.12, ROT, nil, -0.1)
	K(0.75, 0.75, 0.06, -1.3, 3.2, 2.08, ORANGE, nil, -0.1, nil, PI / 4)
	R(0.1, 0.7, 0.15, 3.9, 1.92, GELB)
	-- Farbtöpfe auf einem Bord, Hocker mit Palette
	K(2.2, 1.5, 1.2, 1.9, 0, 0.8, HOLZ, HOLZ_M)
	for i = 0, 2 do S(0.7, 0.55, 1.2 + i * 0.7, 1.5, 0.9, ({ ROT, BLAU, GELB })[i + 1]) end
	S(0.2, 1.2, 1.7, 1.3, 2.7, HOLZH, HOLZ_M)
	S(1.3, 0.3, 1.7, 0, 2.7, HOLZ, HOLZ_M)
	-- bunte Kleckse an der Wand
	for i = 0, 2 do R(0.06, 0.7 + i * 0.2, 1.3 + i * 0.65, 4.3 + (i % 2) * 0.8, 0.05, ({ PINK, CYAN, ORANGE })[i + 1]) end
end
E.leinwaende = function()
	K(2.4, 2.9, 0.16, -0.5, 0.05, 0.75, c(250, 206, 84), nil, -0.16)
	K(1.9, 2.2, 0.14, 0.7, 0.05, 1.25, c(236, 96, 130), nil, -0.16)
	R(0.1, 1.2, 0.7, 1.2, 1.36, WEISS)
	K(2.6, 1.8, 0.12, 0, 4, 0.1, WEISS)
	K(2.3, 1.5, 0.06, 0, 4.15, 0.18, c(110, 84, 190))
	R(0.08, 0.8, 0.4, 5, 0.2, c(250, 240, 180))
end

-- ---------- Lava: Schmiede ----------
E.schmiede = function()
	-- Esse mit Glut und Rauchfang
	K(3.4, 2, 2, -1.2, 0, 1.1, c(170, 96, 78), M.Brick)
	K(2.8, 0.3, 1.5, -1.2, 1.85, 1.15, c(255, 118, 36), NEON).Color = glut(c(255, 126, 40))
	for i = 0, 2 do B(0.5, -2 + i * 0.8, 2.2, 1.2 + (i % 2) * 0.3, c(255, 190, 70), NEON) end
	for _, v in { -1, 1 } do K(0.4, 2, 0.5, -1.2 + v * 1.5, 2, 0.5, c(150, 84, 70), M.Brick) end
	V(3.6, 1.4, 1.9, -1.2, 4, 1.05, c(120, 126, 146), METALL, PI)
	K(1.3, hoehe - 5.22, 0.9, -1.2, 5.2, 0.55, c(120, 126, 146), METALL)
	-- Amboss mit glühendem Eisen und Hammer
	S(1.2, 1.2, 1.7, 0, 2.3, HOLZ, HOLZ_M)
	K(0.95, 0.5, 0.7, 1.7, 1.2, 2.3, c(104, 112, 134), METALL)
	K(1.7, 0.5, 0.8, 1.6, 1.7, 2.3, c(150, 160, 184), METALL)
	V(0.7, 0.5, 0.7, 2.65, 1.7, 2.3, c(150, 160, 184), METALL, -PI / 2)
	K(1.5, 0.14, 0.24, 1.2, 2.22, 2.3, glut(c(255, 130, 50)), NEON)
	-- Schwert und Axt an der Wand
	K(0.4, 2.1, 0.12, 1.1, 3.5, 0.2, c(220, 228, 240), METALL)
	K(1, 0.24, 0.2, 1.1, 3.35, 0.22, GOLD, METALL)
	K(0.24, 0.7, 0.2, 1.1, 2.7, 0.22, ROT)
	K(0.22, 2.8, 0.16, 2.4, 2.8, 0.2, HOLZ, HOLZ_M)
	K(1.2, 0.9, 0.14, 2.4, 4.6, 0.26, STAHL, METALL)
end
E.wasserfass = function()
	S(2, 1.7, -0.6, 0, 1.1, HOLZ, HOLZ_M)
	for i = 0, 1 do S(0.2, 1.78, -0.6, 0.35 + i * 1.1, 1.1, STAHL, METALL) end
	S(0.1, 1.45, -0.6, 1.98, 1.1, c(70, 160, 230))
	R(0.24, 1.9, 0.2, 4.6, 0.2, ROT, METALL) -- Schild
	R(0.34, 1.6, 0.2, 4.6, 0.2, c(96, 24, 26), METALL)
	D(0.72, 5.2, -PI / 2 - 0.62, 1.7, 0.28, 0.36, 0.1, STAHL, METALL) -- zerkratzt
	K(1.1, 0.9, 1.1, 1.1, 0, 0.9, DUNKEL)
	B(0.8, 1.1, 1, 0.9, glut(ORANGE), NEON)
end
E.zangen = function()
	K(3.2, 0.24, 0.24, 0, 4.9, 0.25, HOLZD, HOLZ_M)
	for i = 0, 3 do K(0.18, 1.9 + (i % 2) * 0.4, 0.14, -1.2 + i * 0.8, 2.9 - (i % 2) * 0.4, 0.3, STAHL, METALL) end
	for i = 0, 1 do K(0.8, 0.5, 0.3, -1.2 + i * 1.6, 2.5, 0.3, c(120, 128, 150), METALL) end
	for i = 0, 2 do K(2.4 - i * 0.2, 0.4, 1.1, 0, i * 0.44, 0.9, if i == 2 then glut(c(255, 130, 50)) else c(150, 160, 184), if i == 2 then NEON else METALL) end
end

-- ---------- Lava: Leitstand ----------
E.leitstand = function()
	-- drei Uhren mit Zeigern
	K(6, 2.7, 0.3, 0, 3.2, 0.2, c(150, 158, 178), METALL)
	for i = -1, 1 do
		R(0.14, 1.7, i * 1.95, 4.6, 0.4, DUNKEL)
		R(0.18, 1.4, i * 1.95, 4.6, 0.43, CREME)
		K(0.14, 0.65, 0.08, i * 1.95 + i * 0.16, 4.6, 0.56, ROT, nil, nil, nil, -i * 0.6)
	end
	-- Pult mit Hebeln und Knöpfen
	K(6, 1.9, 1.2, 0, 0, 1.9, c(214, 110, 52), METALL)
	K(6, 0.2, 1.5, 0, 1.95, 1.95, c(96, 102, 122), METALL, 0.3)
	for i = 0, 2 do
		K(0.14, 0.9, 0.14, -2.3 + i * 0.7, 2.1, 1.9, STAHL, METALL, 0.3)
		B(0.4, -2.3 + i * 0.7, 3.05, 2.05, ({ ROT, GELB, GRUEN })[i + 1])
	end
	for i = 0, 2 do K(0.55, 0.3, 0.5, 0.5 + i * 0.85, 2.1, 1.95, glut(({ ROT, GELB, c(110, 240, 140) })[i + 1]), NEON, 0.3) end
end
E.ventile = function()
	for i = -1, 1 do S(6.4, 0.5, i * 1.1, 0, 0.5, ({ ORANGE, c(160, 170, 192), TUERKIS })[i + 2], METALL) end
	for i = 0, 1 do
		local x, y = -1.1 + i * 2.2, 2.6 + i * 1.4
		R(0.16, 1.3, x, y, 0.95, ROT, METALL)
		R(0.16, 0.95, x, y, 0.99, c(120, 104, 100)) -- (0,2 dick bei 0,98: Rückseite nur 0,01 vor der des Rades, das flackert)
		K(1.2, 0.18, 0.18, x, y - 0.09, 1.04, ROT, METALL)
		K(0.18, 1.2, 0.18, x, y - 0.6, 1.04, ROT, METALL)
	end
end
E.helme = function()
	K(3.2, 0.24, 0.24, 0, 4.9, 0.25, HOLZD, HOLZ_M)
	for i = -1, 1 do
		B(1.15, i * 1.1, 4.3, 0.75, ({ GELB, ORANGE, WEISS })[i + 2])
		K(0.95, 0.14, 0.7, i * 1.1, 3.95, 1.2, ({ GELB, ORANGE, WEISS })[i + 2])
	end
	for i = 0, 1 do K(1.35, 3, 1.2, -0.75 + i * 1.5, 0, 0.75, c(214, 110, 52), METALL) end
	for i = 0, 1 do K(0.8, 0.12, 0.1, -0.75 + i * 1.5, 2.4, 1.4, DUNKEL) end
end

-- ---------- Lava: Rüstkammer ----------
E.ruestung = function()
	-- Ritterrüstung, links und rechts gekreuzte Schwerter mit Schild
	K(2, 0.4, 1.6, 0, 0, 1.2, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do
		K(0.62, 1.9, 0.7, v * 0.4, 0.4, 1.2, c(186, 196, 216), METALL)
		B(0.85, v * 1, 3.75, 1.2, GOLD, METALL)
		K(0.5, 1.7, 0.55, v * 1.08, 1.9, 1.2, c(186, 196, 216), METALL)
	end
	K(1.6, 1.8, 1, 0, 2.2, 1.2, c(206, 216, 234), METALL)
	K(0.5, 1.2, 0.1, 0, 2.5, 1.74, ROT)
	K(1, 1.1, 1, 0, 4.1, 1.2, c(206, 216, 234), METALL)
	K(0.8, 0.2, 0.1, 0, 4.6, 1.74, DUNKEL)
	K(0.24, 0.9, 0.9, 0, 5.1, 1, ROT)
	for _, v in { -1, 1 } do
		for _, r in { -1, 1 } do K(0.3, 2.8, 0.1, v * 2, 2.9, 0.2, c(220, 228, 240), METALL, nil, nil, r * 0.7) end
		R(0.24, 1.6, v * 2, 4.3, 0.4, if v < 0 then ROT else BLAU, METALL)
		R(0.34, 0.6, v * 2, 4.3, 0.42, GOLD, METALL)
	end
end
E.waffenstaender = function()
	K(3.2, 0.3, 1.2, 0, 1, 0.8, HOLZ, HOLZ_M)
	K(3.2, 0.3, 0.6, 0, 3.4, 0.5, HOLZ, HOLZ_M)
	for i = 0, 2 do
		K(0.18, 5, 0.18, -1.1 + i * 1.1, 0.2, 0.9, HOLZH, HOLZ_M)
		D(-0.86 + i * 1.1, 5.1, PI / 2, 1.1, 0.48, 0.9, 0.12, c(220, 228, 240), METALL)
	end
	K(2.6, 1.3, 1.1, 0, 0, 2, c(170, 60, 56), HOLZ_M)
	K(2.7, 0.3, 1.2, 0, 1.2, 2, GOLD, METALL)
end

-- ---------- Hafen: Kapitänszimmer ----------
E.steuerrad = function()
	-- Steuerrad an der Wand
	R(0.2, 2.9, 0, 4.7, 0.3, c(190, 112, 58), HOLZ_M)
	R(0.24, 2.2, 0, 4.7, 0.33, c(236, 242, 246))
	for i = 0, 3 do K(3.7, 0.24, 0.2, 0, 4.58, 0.42, c(166, 92, 48), HOLZ_M, nil, nil, i * PI / 4) end
	R(0.5, 0.8, 0, 4.7, 0.45, GOLD, METALL)
	-- Tisch mit Seekarte, Fernrohr, Laterne
	K(5.6, 0.26, 2, 0, 2, 1.8, HOLZ, HOLZ_M)
	for _, v in { -1, 1 } do K(1, 2, 1.7, v * 2, 0, 1.8, HOLZD, HOLZ_M) end
	K(2.8, 0.08, 1.5, -0.2, 2.26, 1.9, c(250, 232, 180))
	K(0.9, 0.06, 0.7, -0.7, 2.34, 1.8, c(90, 170, 220))
	K(0.7, 0.06, 0.6, 0.5, 2.34, 2, GRUEN)
	Q(1.3, 0.4, -1.9, 2.6, 2.3, GOLD, METALL, 0.5)
	Q(0.7, 0.54, -2.35, 2.6, 2.05, GOLD, METALL, 0.5)
	S(0.2, 0.95, 2.2, 2.26, 1.7, GOLD, METALL)
	S(0.8, 0.6, 2.2, 2.46, 1.7, warm(), NEON)
	S(0.24, 0.8, 2.2, 3.26, 1.7, GOLD, METALL)
end
E.schiffsmodell = function()
	-- Segelschiff auf der Kommode
	K(3.2, 2.4, 1.4, 0, 0, 0.8, HOLZ, HOLZ_M)
	for i = 0, 1 do K(2.6, 0.14, 0.1, 0, 0.7 + i * 0.8, 1.54, GOLD, METALL) end
	K(1.9, 0.55, 0.7, 0, 2.4, 0.9, c(190, 70, 56), HOLZ_M)
	V(0.7, 0.55, 0.6, 1.25, 2.4, 0.9, c(190, 70, 56), HOLZ_M, -PI / 2)
	K(0.12, 2.6, 0.12, 0, 2.9, 0.9, HOLZD, HOLZ_M)
	K(1.6, 1.1, 0.1, 0, 3.1, 1, WEISS)
	K(1.2, 0.8, 0.1, 0, 4.3, 1, WEISS)
	K(0.6, 0.3, 0.08, 0.3, 5.3, 0.9, ROT)
end
E.anker = function()
	K(0.36, 3, 0.24, 0, 2.7, 0.25, c(70, 110, 170), METALL)
	K(1.8, 0.34, 0.3, 0, 4.9, 0.28, c(70, 110, 170), METALL)
	R(0.24, 0.9, 0, 6, 0.25, c(70, 110, 170), METALL)
	for _, v in { -1, 1 } do K(1.5, 0.4, 0.3, v * 0.6, 2.75, 0.28, c(70, 110, 170), METALL, nil, nil, v * 0.5) end
	S(1.7, 1.5, -0.8, 0, 1, HOLZ, HOLZ_M)
	S(0.24, 1.56, -0.8, 1, 1, GOLD, METALL)
	Q(0.4, 1.4, 0.8, 0.7, 1.2, c(226, 190, 124), M.Carpet, PI / 2)
end

-- ---------- Hafen: Fischladen ----------
E.fischladen = function()
	-- gestreifte Markise
	for i = 0, 5 do K(1, 0.14, 1.8, -2.5 + i, 5.2, 1, if i % 2 == 0 then c(58, 130, 206) else WEISS, LEDER, 0.4) end
	-- Schild mit Fisch
	K(3.4, 1.5, 0.1, 0, 3.2, 0.1, WEISS)
	R(0.26, 1, 0.15, 3.95, 0.26, ORANGE)
	K(0.7, 0.7, 0.1, -0.65, 3.6, 0.2, ORANGE, nil, nil, nil, PI / 4)
	B(0.18, 0.4, 4.05, 0.4, DUNKEL)
	-- Theke mit Eis und bunten Fischen
	K(6, 1.7, 1.7, 0, 0, 2, c(58, 130, 206))
	K(6.1, 0.2, 1.9, 0, 1.7, 2, WEISS)
	K(5.6, 0.36, 1.6, 0, 1.8, 2, c(214, 240, 252), nil, 0.18)
	for i = 0, 3 do
		local f = ({ c(240, 110, 80), c(250, 196, 70), c(90, 190, 200), c(232, 120, 160) })[i + 1]
		local x = -2 + i * 1.35
		Q(0.95, 0.5, x, 2.4, 2.2, f, nil, 0.25)
		K(0.42, 0.42, 0.14, x - 0.6, 2.2, 2.35, f, nil, nil, nil, PI / 4)
	end
end
E.netz = function()
	K(3.2, 2.6, 0.12, 0, 3, 0.1, c(40, 150, 140), M.Carpet, nil, nil, 0.08)
	R(0.24, 1.5, -0.7, 4.6, 0.25, ROT)
	R(0.28, 0.8, -0.7, 4.6, 0.29, WEISS)
	B(0.8, 0.8, 3.7, 0.4, ORANGE)
	B(0.6, 1.2, 4.8, 0.35, GELB)
	for i = 0, 1 do K(1.6, 1.1, 1.4, -0.85 + i * 1.7, 0, 0.9, if i == 0 then ROT else c(58, 130, 206)) end
	K(1.6, 1, 1.3, 0, 1.1, 0.9, WEISS)
end
E.waage = function()
	K(3, 2.2, 1.4, 0, 0, 0.9, WEISS)
	K(1.4, 0.9, 0.8, -0.4, 2.2, 0.9, ROT, METALL)
	R(0.14, 0.7, -0.4, 2.65, 1.35, WEISS)
	S(0.12, 1.6, -0.4, 3.2, 0.9, STAHL, METALL)
	S(1, 0.9, 1, 2.2, 0.9, c(90, 190, 200))
	K(2.8, 1.4, 0.12, 0, 4.4, 0.1, c(40, 80, 90))
	for i = 0, 1 do K(1.8 - i * 0.5, 0.2, 0.06, -0.1, 5.2 - i * 0.45, 0.18, WEISS) end
end

-- ---------- Kirschgarten: Teestube ----------
E.teestube = function()
	-- Rollbild: rote Sonne und Kirschzweig
	K(1.9, 3.4, 0.1, -0.2, 2.7, 0.08, c(252, 248, 236))
	for i = 0, 1 do K(2.2, 0.24, 0.2, -0.2, 2.6 + i * 3.4, 0.12, c(96, 60, 46), HOLZ_M) end
	R(0.06, 1.05, 0.05, 5, 0.15, c(220, 50, 48))
	K(1.7, 0.14, 0.06, -0.3, 3.7, 0.17, c(96, 60, 46), nil, nil, nil, 0.5)
	for i = 0, 2 do B(0.36, -0.8 + i * 0.45, 3.6 + i * 0.42, 0.16, c(250, 150, 184)) end
	-- niedriger Tisch mit Kanne und Schalen, rote Sitzkissen
	K(3.6, 0.24, 1.9, 0, 1.1, 2.6, c(150, 84, 54), HOLZ_M)
	for _, v in { -1, 1 } do K(0.3, 1.1, 1.6, v * 1.4, 0, 2.6, c(120, 66, 46), HOLZ_M) end
	B(0.85, 0, 1.7, 2.6, c(70, 130, 110))
	Q(0.6, 0.18, 0.5, 1.85, 2.6, c(70, 130, 110), nil, nil, 0.6)
	for _, v in { -1, 1 } do S(0.34, 0.42, v * 1.1, 1.34, 2.8, WEISS) end
	for _, v in { -1, 1 } do K(1.4, 0.35, 1.4, v * 2.3, 0, 2.4, c(214, 60, 60), LEDER) end
	-- Bonsai auf einem Bänkchen
	K(1.5, 1.3, 1, 2.3, 0, 0.7, c(150, 84, 54), HOLZ_M)
	K(1, 0.35, 0.6, 2.3, 1.3, 0.7, c(66, 112, 180))
	K(0.24, 1.2, 0.24, 2.4, 1.6, 0.7, c(120, 80, 56), HOLZ_M, nil, nil, 0.4)
	B(1, 2, 2.95, 0.7, c(84, 160, 82))
	B(0.8, 2.6, 2.6, 0.75, c(110, 184, 90))
end
E.papierwand = function()
	-- Schiebetür aus Papier mit Holzgitter
	K(3.3, 5.5, 0.12, 0, 0.35, 0.09, c(255, 248, 226))
	for i = 0, 3 do K(0.14, 5.7, 0.16, -1.65 + i * 1.1, 0.25, 0.16, c(120, 66, 46), HOLZ_M) end
	for i = 0, 3 do K(3.4, 0.14, 0.14, 0, 0.3 + i * 1.86, 0.14, c(120, 66, 46), HOLZ_M) end
	S(2, 1.2, 0.9, 0, 1.2, warm(), NEON)
	S(0.16, 1.3, 0.9, 2, 1.2, c(120, 66, 46), HOLZ_M)
end
E.faecher = function()
	-- großer Fächer an der Wand über einer Truhe
	for i = -2, 2 do K(0.62, 2.1, 0.08, i * 0.5, 3.5 - math.abs(i) * 0.12, 0.12 + (i % 2) * 0.05, if i % 2 == 0 then c(220, 50, 48) else GOLD, nil, nil, nil, -i * 0.26) end
	B(0.4, 0, 3.4, 0.2, c(96, 60, 46))
	K(3, 1.6, 1.4, 0, 0, 0.8, c(150, 84, 54), HOLZ_M)
	for _, v in { -1, 1 } do K(0.24, 1.66, 1.5, v * 1.1, 0, 0.8, GOLD, METALL) end
	S(1.1, 0.6, -0.7, 1.6, 0.8, c(66, 112, 180))
	B(0.7, -0.7, 2.95, 0.8, c(250, 150, 184))
end

-- ---------- Kirschgarten: Schlafzimmer ----------
E.futon = function()
	-- Wandschirm mit Kranich-Sonne
	for i = 0, 3 do K(1.45, 3.9, 0.12, -2.15 + i * 1.42, 0.3, 0.7 + (i % 2) * 0.1, if i % 2 == 0 then c(250, 214, 120) else c(246, 200, 96), nil, nil, if i % 2 == 0 then 0.3 else -0.3) end
	R(0.1, 1.7, 0.7, 3, 0.95, c(220, 50, 48))
	for i = 0, 1 do K(2.6 - i * 0.7, 0.2, 0.1, -1 + i * 0.3, 1.5 + i * 0.7, 0.98, c(66, 112, 180), nil, nil, nil, 0.12) end
	-- Futon mit blauer Decke
	K(4.8, 0.45, 2.3, -0.6, 0, 2.6, WEISS, LEDER)
	K(3.2, 0.5, 2.4, 0.1, 0.06, 2.6, c(66, 100, 190), LEDER)
	K(0.5, 0.52, 2.48, -1.2, 0.1, 2.6, c(250, 150, 184), LEDER)
	Q(1.5, 0.6, -2.3, 0.75, 2.6, c(220, 50, 48), LEDER, PI / 2)
	-- Bodenlaterne
	K(0.9, 1.5, 0.9, 2.45, 0.1, 1.5, warm(), NEON)
	K(1.1, 0.16, 1.1, 2.45, 1.6, 1.5, c(120, 66, 46), HOLZ_M)
end
E.kimono = function()
	K(3.4, 0.2, 0.2, 0, 4.9, 0.6, c(120, 66, 46), HOLZ_M)
	for _, v in { -1, 1 } do K(0.2, 5, 0.2, v * 1.6, 0, 0.6, c(120, 66, 46), HOLZ_M) end
	K(1.5, 3.6, 0.3, 0, 1.1, 0.7, c(226, 70, 110), LEDER)
	for _, v in { -1, 1 } do K(0.95, 1.7, 0.26, v * 1.15, 3, 0.7, c(226, 70, 110), LEDER) end
	K(1.6, 0.7, 0.42, 0, 2.7, 0.7, GOLD, LEDER)
	for i = 0, 2 do R(0.1, 0.5, -0.4 + i * 0.4, 1.6 + (i % 2) * 0.5, 0.88, WEISS) end
	K(0.2, 1, 0.1, -0.12, 3.8, 0.9, WEISS, nil, nil, nil, 0.3)
end

-- ---------- Kirschgarten: Süßigkeiten ----------
E.suessladen = function()
	-- Vorhang über der Theke
	for i = 0, 4 do K(1.05, 1.1, 0.1, -2.2 + i * 1.1, 4.7, 1.4, if i % 2 == 0 then c(66, 100, 190) else WEISS, LEDER) end
	Q(5.8, 0.18, 0, 5.85, 1.4, c(120, 66, 46), HOLZ_M)
	for _, v in { -1, 1 } do S(hoehe - 5.87, 0.1, v * 2.6, 5.85, 1.4, c(120, 66, 46), HOLZ_M) end -- die Stange hängt an der Decke
	-- Theke mit Spießen aus drei Kugeln
	K(5.8, 2, 1.6, 0, 0, 1.9, c(196, 74, 62), HOLZ_M)
	K(6, 0.2, 1.8, 0, 2, 1.9, HOLZH, HOLZ_M)
	for i = 0, 3 do
		local x = -2.1 + i * 1.4
		for j, f in { c(150, 206, 120), WEISS, c(250, 150, 184) } do B(0.62, x, 2.05 + j * 0.56, 2, f) end
	end
	-- Regal mit Dosen
	K(5.6, 0.18, 0.7, 0, 3, 0.4, HOLZH, HOLZ_M)
	for i = 0, 3 do S(0.9, 0.7, -2.1 + i * 1.4, 3.18, 0.4, ({ GELB, TUERKIS, ROSA, GRUEN })[i + 1]) end
end

-- ---------- Höhle: Bergmannsstube ----------
E.lore = function()
	-- Lore voller Edelsteine auf Schienen
	for _, v in { -1, 1 } do K(5.6, 0.2, 0.2, 0, 0.1, 1.9 + v * 0.75, STAHL, METALL) end
	K(3, 1.4, 1.8, 0, 0.9, 1.9, c(206, 104, 56), METALL)
	K(3.3, 0.3, 2.1, 0, 2.2, 1.9, c(120, 128, 150), METALL)
	for _, v in { -1, 1 } do R(0.3, 1, v * 0.95, 0.75, 2.95, c(120, 128, 150), METALL) end
	for i = 0, 3 do K(0.7, 1.3, 0.7, -1 + i * 0.68, 2 + (i % 2) * 0.2, 1.9, glut(({ c(80, 210, 240), c(236, 90, 200), c(130, 230, 120), c(250, 180, 60) })[i + 1]), NEON, nil, i * 0.5, (i - 1.5) * -0.3) end
	-- gekreuzte Spitzhacken
	for _, v in { -1, 1 } do
		K(0.26, 3.4, 0.2, 0, 3.1, 0.2 + v * 0.05, HOLZ, HOLZ_M, nil, nil, v * 0.75)
		K(1.9, 0.36, 0.24, -v * 1.13, 5.85, 0.24 + v * 0.05, STAHL, METALL, nil, nil, v * 0.75)
	end
	-- Laterne
	S(0.24, 0.95, 2.5, 3.3, 0.7, GOLD, METALL)
	S(0.8, 0.6, 2.5, 3.54, 0.7, warm(), NEON)
	S(0.24, 0.7, 2.5, 4.34, 0.7, GOLD, METALL)
	K(0.9, 3.3, 0.9, 2.5, 0, 0.7, HOLZ, HOLZ_M)
end
E.grubenhelme = function()
	K(3.3, 0.24, 0.9, 0, 3.6, 0.5, HOLZ, HOLZ_M)
	for i = 0, 1 do
		B(1.15, -0.85 + i * 1.7, 4.1, 0.6, if i == 0 then GELB else ROT)
		B(0.4, -0.85 + i * 1.7, 4.35, 1.15, warm(), NEON)
	end
	for i = 0, 1 do S(2, 1.45, -0.8 + i * 1.6, 0, 0.95, HOLZ, HOLZ_M) end
	for i = 0, 1 do S(0.24, 1.52, -0.8 + i * 1.6, 1.2, 0.95, STAHL, METALL) end
	S(0.3, 1.2, -0.8, 2, 0.95, c(80, 170, 230))
end
E.haengematte = function()
	for _, v in { -1, 1 } do K(0.4, 4.4, 0.4, v * 1.58, 0, 1, HOLZ, HOLZ_M) end
	K(1.7, 0.2, 1.5, 0, 1.7, 1.1, c(80, 190, 150), M.Carpet)
	for _, v in { -1, 1 } do K(1.2, 0.2, 1.5, v * 1.1, 2.15, 1.1, c(240, 200, 90), M.Carpet, nil, nil, v * 0.7) end
	K(0.9, 0.4, 1.1, -0.9, 2.2, 1.1, WEISS, LEDER, nil, nil, -0.6)
	K(2.2, 1.6, 0.1, 0, 4.4, 0.1, c(250, 230, 180))
	K(1.4, 0.14, 0.06, 0, 5.1, 0.18, ROT, nil, nil, nil, 0.5)
end

-- ---------- Höhle: Kristallsammlung ----------
E.kristalle = function()
	for i = -1, 1 do
		local x = i * 2
		local f: Color3 = ({ c(236, 80, 200), c(70, 200, 240), c(250, 180, 60) })[i + 2]
		local h = if i == 0 then 2 else 1.6
		K(1.6, h, 1.5, x, 0, 1.3, c(226, 214, 238), M.Marble)
		K(1.8, 0.24, 1.7, x, h, 1.3, GOLD, METALL)
		K(0.75, 2.3, 0.75, x, h + 0.2, 1.3, glut(f), NEON, nil, 0.6)
		K(0.55, 1.5, 0.55, x - 0.42, h + 0.1, 1.4, heller(glut(f), 0.25), NEON, nil, 0.3, 0.4)
		K(0.5, 1.2, 0.5, x + 0.45, h + 0.1, 1.4, dunkler(f, 0.2), NEON, nil, 0.9, -0.45)
	end
	-- Wandteppich mit drei Kristallscherben
	K(5.4, 1.4, 0.1, 0, 5, 0.1, c(96, 60, 150), M.Carpet)
	for i = -1, 1 do D(i * 1.5 + 0.3, 5.12, PI / 2 - i * 0.3, 1.2 - math.abs(i) * 0.25, 0.56, 0.18, 0.06, if i == 0 then c(255, 120, 230) else c(150, 230, 255), M.Carpet) end
end
E.lupe = function()
	-- Forschertisch mit großer Lupe
	K(3.2, 0.24, 1.6, 0, 2, 1, HOLZH, HOLZ_M)
	for _, v in { -1, 1 } do K(0.6, 2, 1.3, v * 1.2, 0, 1, HOLZ, HOLZ_M) end
	S(0.2, 1, -0.4, 2.24, 1, GOLD, METALL)
	S(1.3, 0.16, -0.4, 2.4, 1, GOLD, METALL)
	R(0.2, 1.5, -0.4, 4.2, 1, GOLD, METALL)
	R(0.3, 1.2, -0.4, 4.2, 1, c(180, 224, 246))
	K(0.5, 0.9, 0.5, 0.9, 2.2, 1.1, glut(c(130, 230, 120)), NEON, nil, 0.5, 0.2)
	K(0.8, 0.3, 0.9, 0.3, 2.24, 1.3, ROT)
end
E.steinregal = function()
	for i = 0, 2 do K(3.3, 0.2, 1, 0, 1 + i * 1.6, 0.6, HOLZ, HOLZ_M) end
	for i = 0, 5 do
		local f = ({ c(236, 80, 200), c(250, 180, 60), c(70, 200, 240), c(130, 230, 120), c(240, 90, 80), c(150, 110, 230) })[i + 1]
		K(0.7, 0.9, 0.6, -0.9 + (i % 2) * 1.7 + (i // 2) * 0.1, 1.25 + (i // 2) * 1.6, 0.65, f, nil, nil, i * 0.7, 0.2)
	end
	K(3.3, 1, 1.1, 0, 0, 0.65, HOLZD, HOLZ_M)
end

-- ---------- Verbarrikadiert (Schrottplatz, Atomsiedlung, Zombie-Welt) ----------
E.barrikade = function()
	-- mit Brettern vernagelte Tür
	K(3, 5.6, 0.16, 0, 0, 0.1, c(110, 150, 150), HOLZ_M)
	K(3.4, 0.3, 0.3, 0, 5.6, 0.15, HOLZD, HOLZ_M)
	for i = 0, 3 do K(4.6, 0.7, 0.2, 0, 0.8 + i * 1.3, 0.36 + (i % 2) * 0.12, if i % 2 == 0 then HOLZH else HOLZ, HOLZ_M, nil, nil, ({ 0.14, -0.2, 0.1, -0.12 })[i + 1]) end
	-- umgestürzter Tisch, Kiste; durch den Spalt zwischen den Brettern starrt etwas
	K(3.4, 2.2, 0.24, -1, 0, 1.7, HOLZ, HOLZ_M, -0.3)
	for _, v in { -1, 1 } do K(0.24, 0.24, 1.6, -1 + v * 1.4, 1.7, 2.4, HOLZD, HOLZ_M) end
	K(1.5, 1.4, 1.4, 1.9, 0, 1.6, c(226, 176, 60), HOLZ_M)
	K(1.2, 1.1, 1.1, 1.9, 1.4, 1.6, c(206, 84, 60), HOLZ_M, nil, 0.4)
	for _, v in { -1, 1 } do D(v * 1.1, 4.6, if v > 0 then PI + 0.26 else -0.26, 0.9, -v * 0.36, 0.22, 0.08, ROT, NEON) end
	K(2.9, 0.7, 0.06, 0, 4.1, 0.19, DUNKEL)
end
E.notlager = function()
	-- Matratze, Konserven, Funkgerät
	K(3.4, 0.5, 1.9, 0, 0, 1.3, c(196, 206, 190), LEDER)
	K(2, 0.3, 2.02, 0.5, 0.42, 1.3, c(190, 80, 66), LEDER)
	K(0.8, 0.35, 1.3, -1.2, 0.5, 1.3, WEISS, LEDER)
	K(3.2, 0.2, 0.9, 0, 2.6, 0.5, HOLZ, HOLZ_M)
	for i = 0, 3 do S(0.7, 0.5, -1.2 + i * 0.58, 2.8, 0.5, ({ ROT, GELB, GRUEN, ORANGE })[i + 1]) end
	K(1, 0.8, 0.6, 1.1, 2.8, 0.5, c(96, 150, 120), METALL)
	K(0.08, 1.1, 0.08, 1.5, 3.6, 0.5, STAHL, METALL)
end
E.kerzen = function()
	K(2.6, 1.6, 1.4, 0, 0, 0.9, HOLZ, HOLZ_M)
	for i = 0, 2 do
		S(0.95 + (i % 2) * 0.4, 0.3, -0.7 + i * 0.7, 1.15, 1, CREME)
		B(0.3, -0.7 + i * 0.7, 2.3 + (i % 2) * 0.4, 1, warm(), NEON)
	end
	for i = 0, 3 do K(0.12, 1, 0.06, -1 + i * 0.35, 3.6, 0.1, ROT) end -- Strichliste
	K(1.5, 0.12, 0.06, -0.5, 4.05, 0.14, ROT, nil, nil, nil, 0.3)
	K(1.3, 1.6, 0.06, 0.9, 3.5, 0.1, c(250, 230, 180), nil, nil, nil, -0.1)
end

-- ---------------------------------------------------------------------------------------------------------
-- 4. Welche Einrichtung in welche Welt
-- ---------------------------------------------------------------------------------------------------------

type Art = {
	wand: Color3, wm: Enum.Material?, boden: { any }, leiste: Color3, -- Wandfarbe (und Baustoff), Boden, Sockelleiste und Tür
	haupt: string, neben: string, extra: string, mitte: string?,
	lampe: string, lf: Color3?, -- Art der Deckenleuchte, Farbe des Lichts
	fenster: string?, ff: Color3?, -- Zugabe am Fenster: vorhang, rollo, kasten
}
local KALT = c(214, 230, 255)
local BRETT, STEIN = M.WoodPlanks, M.Limestone
local ART: { [string]: Art } = {
	werkstatt = { wand = c(96, 162, 170), boden = { c(182, 186, 194), M.Concrete }, leiste = c(232, 184, 62), haupt = "werkbank", neben = "teileregal", extra = "werkzeugwagen", lampe = "roehre" },
	montage = { wand = c(240, 222, 184), boden = { c(134, 146, 172), M.DiamondPlate }, leiste = c(96, 128, 190), haupt = "montage", neben = "teileregal", extra = "schalttafel", lampe = "roehre" },
	buero = { wand = c(164, 206, 178), boden = { c(190, 138, 92), BRETT }, leiste = HOLZ, haupt = "chefbuero", neben = "aktenschrank", extra = "wasserspender", lampe = "haenge", fenster = "rollo", ff = CREME },
	pause = { wand = c(252, 222, 140), boden = { c(214, 218, 222), M.SmoothPlastic }, leiste = ORANGE, haupt = "automat", neben = "stehtisch", extra = "pinnwand", lampe = "haenge" },
	spielhalle = { wand = c(104, 80, 190), boden = { c(120, 90, 196), M.Carpet }, leiste = CYAN, haupt = "spielautomaten", neben = "greifer", extra = "preise", lampe = "roehre", lf = c(255, 196, 240) },
	imbiss = { wand = c(64, 134, 168), boden = { c(210, 170, 120), BRETT }, leiste = c(214, 60, 74), haupt = "nudelbar", neben = "kuehlregal", extra = "laternen", lampe = "laterne" },
	server = { wand = c(196, 204, 230), boden = { c(150, 158, 190), M.DiamondPlate }, leiste = c(84, 92, 134), haupt = "server", neben = "bedienpult", extra = "kabelwand", lampe = "roehre", lf = KALT },
	hutladen = { wand = c(250, 184, 196), boden = { c(206, 158, 108), BRETT }, leiste = WEISS, haupt = "huete", neben = "kasse", extra = "spiegel", lampe = "haenge" },
	schatz = { wand = c(178, 84, 66), boden = { c(206, 186, 140), STEIN }, leiste = GOLD, haupt = "schatz", neben = "amphoren", extra = "fackel", lampe = "schale" },
	schriften = { wand = c(106, 164, 152), boden = { c(206, 186, 140), STEIN }, leiste = c(204, 140, 76), haupt = "schriften", neben = "himmelskugel", extra = "amphoren", lampe = "schale" },
	gemach = { wand = c(116, 176, 190), boden = { c(222, 204, 164), STEIN }, leiste = GOLD, haupt = "gemach", neben = "harfe", extra = "obst", lampe = "schale" },
	labor = { wand = c(204, 226, 242), boden = { c(196, 206, 222), M.SmoothPlastic }, leiste = c(96, 132, 190), haupt = "labortank", neben = "mikroskop", extra = "raumanzug", lampe = "roehre", lf = KALT },
	gewaechs = { wand = c(120, 178, 218), boden = { c(196, 206, 222), M.SmoothPlastic }, leiste = WEISS, haupt = "beete", neben = "wasserrohr", extra = "riesenblume", lampe = "roehre", lf = c(255, 226, 240) },
	koje = { wand = c(244, 200, 138), boden = { c(150, 160, 186), M.SmoothPlastic }, leiste = ORANGE, haupt = "koje", neben = "spind", extra = "raumanzug", lampe = "haenge" },
	zentrale = { wand = c(176, 190, 216), boden = { c(150, 160, 186), M.DiamondPlate }, leiste = ORANGE, haupt = "zentrale", neben = "funkgeraet", extra = "raumanzug", lampe = "roehre", lf = KALT },
	stube = { wand = c(214, 162, 108), wm = BRETT, boden = { c(172, 122, 82), BRETT }, leiste = HOLZD, haupt = "ofen", neben = "schaukelstuhl", extra = "geweih", lampe = "haenge", fenster = "vorhang", ff = c(222, 76, 66) },
	forschung = { wand = c(238, 214, 150), boden = { c(170, 184, 204), M.DiamondPlate }, leiste = ORANGE, haupt = "forschung", neben = "pinguin", extra = "schlitten", lampe = "roehre" },
	schlafhuette = { wand = c(150, 198, 224), wm = BRETT, boden = { c(188, 138, 94), BRETT }, leiste = WEISS, haupt = "huettenbett", neben = "schrank", extra = "nachttisch", lampe = "haenge", fenster = "vorhang", ff = c(250, 240, 220) },
	basar = { wand = c(244, 214, 160), boden = { c(222, 184, 130), M.Sandstone }, leiste = TUERKIS, haupt = "basar", neben = "teppiche", extra = "haengelampen", lampe = "schale" },
	teezimmer = { wand = c(250, 230, 188), boden = { c(204, 146, 98), M.Sandstone }, leiste = LILA, haupt = "teezimmer", neben = "haengelampen", extra = "teppiche", lampe = "schale", fenster = "vorhang", ff = LILA },
	toepferei = { wand = c(250, 236, 208), boden = { c(214, 172, 122), M.Sandstone }, leiste = c(196, 84, 56), haupt = "toepferei", neben = "brennofen", extra = "teppiche", lampe = "haenge" },
	wohn = { wand = c(146, 206, 190), boden = { c(196, 144, 98), BRETT }, leiste = WEISS, haupt = "sofa", neben = "fernseher", extra = "buecherregal", mitte = "couchtisch", lampe = "haenge", fenster = "vorhang", ff = c(252, 212, 110) },
	kueche = { wand = c(252, 232, 206), boden = { c(230, 226, 214), M.SmoothPlastic }, leiste = c(246, 120, 100), haupt = "kueche", neben = "esstisch", extra = "tellerbord", lampe = "haenge", fenster = "kasten", ff = c(244, 240, 230) },
	schlaf = { wand = c(212, 188, 234), boden = { c(206, 158, 108), BRETT }, leiste = WEISS, haupt = "bett", neben = "schrank", extra = "nachttisch", lampe = "haenge", fenster = "vorhang", ff = c(96, 150, 230) },
	atelier = { wand = c(252, 240, 216), boden = { c(206, 158, 108), BRETT }, leiste = TUERKIS, haupt = "staffelei", neben = "leinwaende", extra = "buecherregal", lampe = "haenge", fenster = "kasten", ff = c(90, 150, 190) },
	schmiede = { wand = c(226, 178, 112), boden = { c(166, 150, 146), M.Cobblestone }, leiste = c(110, 118, 140), haupt = "schmiede", neben = "wasserfass", extra = "zangen", lampe = "schale" },
	leitstand = { wand = c(110, 160, 172), boden = { c(150, 158, 178), M.DiamondPlate }, leiste = c(214, 110, 52), haupt = "leitstand", neben = "ventile", extra = "helme", lampe = "roehre" },
	ruestkammer = { wand = c(196, 92, 74), boden = { c(176, 160, 152), M.Cobblestone }, leiste = GOLD, haupt = "ruestung", neben = "waffenstaender", extra = "wasserfass", lampe = "schale" },
	kapitaen = { wand = c(236, 242, 246), wm = BRETT, boden = { c(178, 124, 80), BRETT }, leiste = c(70, 110, 170), haupt = "steuerrad", neben = "schiffsmodell", extra = "anker", lampe = "haenge" },
	fischladen = { wand = c(140, 212, 212), boden = { c(222, 230, 234), M.SmoothPlastic }, leiste = WEISS, haupt = "fischladen", neben = "waage", extra = "netz", lampe = "haenge" },
	kombuese = { wand = c(252, 220, 140), boden = { c(188, 138, 94), BRETT }, leiste = BLAU, haupt = "kombuese", neben = "esstisch", extra = "tellerbord", lampe = "haenge", fenster = "kasten", ff = WEISS },
	teestube = { wand = c(196, 208, 150), boden = { c(222, 210, 146), M.SmoothPlastic }, leiste = c(120, 66, 46), haupt = "teestube", neben = "papierwand", extra = "faecher", lampe = "laterne" },
	futon = { wand = c(158, 190, 156), boden = { c(222, 210, 146), M.SmoothPlastic }, leiste = c(120, 66, 46), haupt = "futon", neben = "kimono", extra = "papierwand", lampe = "laterne" },
	suess = { wand = c(252, 216, 204), boden = { c(206, 158, 108), BRETT }, leiste = c(120, 66, 46), haupt = "suessladen", neben = "faecher", extra = "papierwand", lampe = "laterne" },
	bergmann = { wand = c(176, 146, 190), boden = { c(166, 124, 90), BRETT }, leiste = c(186, 134, 90), haupt = "lore", neben = "grubenhelme", extra = "haengematte", lampe = "haenge" },
	kristalle = { wand = c(132, 108, 186), boden = { c(190, 176, 206), M.Marble }, leiste = GOLD, haupt = "kristalle", neben = "lupe", extra = "steinregal", lampe = "schale" },
	bergwerkstatt = { wand = c(208, 156, 108), wm = BRETT, boden = { c(166, 124, 90), BRETT }, leiste = c(120, 84, 60), haupt = "werkbank", neben = "haengematte", extra = "steinregal", lampe = "haenge" },
	barrikade = { wand = c(168, 190, 176), boden = { c(172, 164, 152), M.Concrete }, leiste = c(120, 140, 130), haupt = "barrikade", neben = "notlager", extra = "kerzen", lampe = "birne" },
}
-- Reihenfolge: Die Räume mit der besten Sicht bekommen die ersten. Kommt eine Einrichtung ein zweites Mal vor, steht sie spiegelverkehrt.
local LISTE: { [string]: { string } } = {
	hall = { "werkstatt", "montage", "pause", "buero" },
	neon = { "spielhalle", "imbiss", "hutladen", "server" },
	temple = { "schatz", "schriften", "gemach" },
	moon = { "labor", "gewaechs", "zentrale", "koje" },
	ice = { "stube", "forschung", "schlafhuette" },
	desert = { "basar", "teezimmer", "toepferei" },
	lava = { "schmiede", "leitstand", "ruestkammer" },
	port = { "kapitaen", "fischladen", "kombuese" },
	sakura = { "teestube", "futon", "suess" },
	cave = { "bergmann", "kristalle", "bergwerkstatt" },
	roof = { "wohn", "kueche", "atelier", "schlaf" },
	zmb = { "barrikade", "wohn", "werkstatt" },
	-- einzelne Karten mit eigener Mischung
	Schrottplatz = { "werkstatt", "barrikade", "montage", "pause" },
	Atomsiedlung = { "wohn", "kueche", "hutladen", "schlaf", "barrikade" },
}
Ra.ART, Ra.LISTE, Ra.GRUPPEN = ART, LISTE, E -- (für die Prüfung und zum Zeichnen)

-- ---------------------------------------------------------------------------------------------------------
-- 5. Einen Raum bauen
-- ---------------------------------------------------------------------------------------------------------

local function tuer(f: Color3)
	local m = if welt == "moon" or welt == "neon" then METALL else HOLZ_M
	if welt == "sakura" then -- Schiebetür mit Papier
		K(2.8, 6.2, 0.12, 0, 0, 0.06, f, m)
		K(2.3, 5.9, 0.12, 0, 0, 0.12, c(252, 246, 230), M.SmoothPlastic)
		K(0.2, 1, 0.12, -0.9, 2.4, 0.2, f, m)
		return
	end
	if welt == "desert" then -- Durchgang mit Tuch
		K(2.8, 6.2, 0.12, 0, 0, 0.06, c(236, 204, 146), M.Sandstone)
		K(2.1, 5.7, 0.12, 0, 0.1, 0.12, f, M.SmoothPlastic)
		return
	end
	K(2.8, 6.2, 0.12, 0, 0, 0.06, heller(f, 0.35), m)
	K(2.3, 5.9, 0.12, 0, 0, 0.12, f, m)
	B(0.3, -0.85, 2.9, 0.26, GOLD, METALL)
end

-- Längste freie Strecke an einer Seitenwand (v: -1 links, 1 rechts): Abstand hinter der Außenwand, wo sie anfängt, und ihre Länge
local function freieWand(s: Stelle, v: number): (number, number)
	local inv = s.b:Inverse()
	local belegt: { { number } } = { { s.tief - 0.15, s.tief } }
	for _, p in gebaut do
		local q, h = inv * p.CFrame, p.Size / 2
		local r, u, l = q.RightVector, q.UpVector, q.LookVector
		local hx = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
		local hy = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z
		local hz = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
		if v * q.X + hx > s.breit / 2 - 1.1 and q.Y - hy < s.boden + 6.3 then table.insert(belegt, { -q.Z - hz, -q.Z + hz }) end
	end
	table.sort(belegt, function(a: { number }, b: { number }) return a[1] < b[1] end)
	local ab, von, lang = 0.6, 0.6, 0
	for _, e in belegt do
		if e[1] - ab > lang then von, lang = ab, e[1] - ab end
		ab = math.max(ab, e[2])
	end
	return von, lang
end

local function deckenlampe(art: string, lf: Color3?)
	if art == "roehre" then
		K(3.8, 0.22, 0.9, 0, -0.24, 0, STAHL, METALL)
		leuchte(K(3.4, 0.16, 0.5, 0, -0.36, 0, if nacht then c(206, 200, 180) else c(255, 250, 230), NEON), lf)
	elseif art == "laterne" then
		S(0.95, 0.08, 0, -0.95, 0, DUNKEL) -- alle Schnüre länger als 0,9: Kürzeres löscht „Niedrig“ (Leistung.luau), dann schwebte die Lampe
		leuchte(S(1.3, 1.2, 0, -1.9, 0, warm(), NEON), lf)
		for i = 0, 1 do S(0.16, 0.9, 0, -2 + i * 1.36, 0, c(170, 50, 46)) end
	elseif art == "schale" then
		S(0.95, 0.12, 0, -0.95, 0, GOLD, METALL)
		leuchte(B(0.8, 0, -1.05, 0, warm(), NEON), lf)
		S(0.3, 1.5, 0, -1.55, 0, GOLD, METALL)
	elseif art == "birne" then
		S(1.2, 0.07, 0, -1.2, 0, DUNKEL)
		leuchte(B(0.6, 0, -1.4, 0, warm(), NEON), lf, true)
	else
		S(0.95, 0.09, 0, -0.95, 0, DUNKEL)
		S(0.5, 1.7, 0, -1.3, 0, TUERKIS)
		leuchte(B(0.75, 0, -1.4, 0, warm(), NEON), lf)
	end
end

local function hinstellen(name: string, b: CFrame)
	g = b
	E[name]()
end

-- Wie viele Teile hat eine Gruppe? (einmal trocken gebaut und gemerkt)
local groessen: { [string]: number } = {}
local function groesse(name: string): number
	local n = groessen[name]
	if not n then
		local z0, zi, st, zf, li, gb = gezaehlt, ziel, stueck, zu, lichtDa, gebaut
		local m0 = Instance.new("Model")
		gezaehlt, ziel, lichtDa, gebaut = 0, m0, true, {}
		zu = function() return 0.5 end
		hinstellen(name, CFrame.new())
		n = gezaehlt
		m0:Destroy()
		gezaehlt, ziel, stueck, zu, lichtDa, gebaut = z0, zi, st, zf, li, gb
		groessen[name] = n
	end
	return n
end

local function raum(s: Stelle)
	local a = ART[s.art]
	local b, w, t, f, d = s.b, s.breit, s.tief, s.boden, s.decke
	gezaehlt, lichtDa, hoehe, gebaut = 0, false, s.decke - s.boden, {}
	local zweite = s.zweite
	local farbe = a.wand
	if zweite then -- zweiter Raum derselben Art: etwas andere Wandfarbe
		local h, sa, v = farbe:ToHSV()
		farbe = Color3.fromHSV((h + 0.07) % 1, sa, v)
	end
	local function wandfarbe(x: Color3): Color3 return drinnen(x, Ra.TAG.wand, Ra.NACHT.wand, 1.25) end
	-- Boden, Decke, drei Innenwände, Fußleiste
	stueck, ziel = "RaumHuelle", huelle
	local glatt = a.boden[2] == M.SmoothPlastic or a.boden[2] == M.WoodPlanks or a.boden[2] == M.Wood -- rauer Belag ist von sich aus dunkler
	platte(b, -w / 2 - 0.06, w / 2 + 0.06, f - 0.12, f, -t - 0.06, -WAND - 0.02, if glatt then wandfarbe(a.boden[1]) else drinnen(a.boden[1], 1, 0.85, 1), a.boden[2])
	platte(b, -w / 2 - 0.06, w / 2 + 0.06, d, d + 0.12, -t - 0.06, -WAND - 0.02, wandfarbe(heller(farbe, 0.6)), M.SmoothPlastic, true)
	local frei = s.wo == "Mauer" -- steht hinter der Mauer im Freien: Ohne Schatten schiene die Sonne von hinten durch die Wände
	platte(b, -w / 2 - 0.1, w / 2 + 0.1, f - 0.06, d + 0.06, -t - 0.12, -t, wandfarbe(farbe), a.wm or M.SmoothPlastic, frei)
	for _, v in { -1, 1 } do
		local x = v * (w / 2 + 0.06)
		platte(b, x - 0.06, x + 0.06, f - 0.06, d + 0.06, -t, -WAND - 0.02, wandfarbe(dunkler(farbe, 0.1)), a.wm or M.SmoothPlastic, frei)
	end
	platte(b, -w / 2, w / 2, f, f + 0.4, -t, -t + 0.08, wandfarbe(a.leiste), M.SmoothPlastic)
	-- Fenster; die Zugabe bekommt nur das letzte, damit die anderen freie Sicht haben
	for i, v in s.fenster do fenster(s, v, if i == #s.fenster and (#s.fenster > 1 or a.fenster == "kasten") then a.fenster else nil, a.ff) end
	-- Möbel an die Rückwand (und in tiefen Räumen an die Seitenwände, vorn beim Fenster)
	stueck, ziel = "Raum", moebel
	local r = b * CFrame.new(0, f, -t)
	local sp = if zweite then -1 else 1 -- spiegelverkehrt: Haupt- und Nebengruppe tauschen die Seite
	local breit = w >= 13
	if breit then lichtDa = true end -- hier leuchtet nur die Lampe in der Mitte
	local grenze = Ra.TEILE - 4 -- der Rest ist für die Deckenlampe
	local hx, nx, ex = 0, nil :: number?, nil :: number?
	if breit and t >= 7 then -- breit und tief: alles weiter nach außen, die dritte Gruppe an die Seitenwand (von der Mitte aus schaut man schräg hinein)
		hx, nx = 3.1 - w / 2, w / 2 - 2.6
	elseif breit then
		hx = -math.min(w / 2 - 3.15, math.max(3.2, math.abs(s.fenster[1].x)))
		nx, ex = w / 2 - 5.45, w / 2 - 1.85
	elseif w >= 9.7 then
		hx = -w / 2 + 3.1
		nx = w / 2 - 1.85
	end
	hinstellen(a.haupt, r * CFrame.new(hx * sp, 0, 0))
	s.blick = hx * sp
	if a.mitte and t >= 5.6 and gezaehlt + groesse(a.mitte) <= grenze then hinstellen(a.mitte, r * CFrame.new(hx * sp, 0, 4)) end
	local links, rechts = r * CFrame.new(-w / 2, 0, t - 2.35) * CFrame.Angles(0, PI / 2, 0), r * CFrame.new(w / 2, 0, t - 2.35) * CFrame.Angles(0, -PI / 2, 0)
	local mitNeben = gezaehlt + groesse(a.neben) <= grenze
	local mitExtra = gezaehlt + (if mitNeben then groesse(a.neben) else 0) + groesse(a.extra) <= grenze
	if breit and t < 7 and not (mitNeben and mitExtra) then -- nur eines passt noch: dann genau hinter das zweite Fenster
		local x = math.min(w / 2 - 1.9, math.abs(s.fenster[1].x))
		nx, ex = x, x
	end
	if mitNeben then
		if nx then hinstellen(a.neben, r * CFrame.new(nx * sp, 0, 0)) elseif t >= 7 then hinstellen(a.neben, if zweite then rechts else links) end
	end
	if mitExtra then
		if ex then hinstellen(a.extra, r * CFrame.new(ex * sp, 0, 0)) elseif t >= 7 then hinstellen(a.extra, if zweite then links else rechts) end
	end
	-- Tür: in sehr breiten Räumen an der Rückwand zwischen den Möbeln, sonst an der Seitenwand mit dem meisten Platz (so weit hinten wie möglich)
	if gezaehlt + 3 <= grenze and hoehe >= 6.5 then
		if breit and w >= 16.4 then
			g = r * CFrame.new(((hx + 3) + (nx :: number) - 1.7) / 2 * sp, 0, 0)
			tuer(a.leiste)
		else
			local vl, ll = freieWand(s, -1)
			local vr, lr = freieWand(s, 1)
			local v = if lr > ll then 1 else -1
			local von, lang = if v > 0 then vr else vl, math.max(ll, lr)
			if lang >= 3 then
				g = b * CFrame.new(v * w / 2, f, -(von + lang - 1.5)) * CFrame.Angles(0, -v * PI / 2, 0)
				tuer(a.leiste)
			end
		end
	end
	if breit then lichtDa = false end
	if not lichtDa then
		g = b * CFrame.new(if breit then 0 else hx * 0.3 * sp, d, -t * 0.48)
		deckenlampe(a.lampe, a.lf)
	end
	table.insert(Ra.zahl, gezaehlt)
end

-- ---------------------------------------------------------------------------------------------------------
-- 6. Aufrufe aus Karten.luau, Kulisse.luau, Weltding.luau und Detail.luau
-- ---------------------------------------------------------------------------------------------------------

-- Plan machen und alles bereitlegen. ord: Kartenmodell (Hülle), deko: Zierde (Möbel). tribuenen/lang: siehe Horizont.tribuenen
function Ra.beginn(m: any, w: string, istNacht: boolean, ord: Instance, deko: Instance, z: Zufall, tribuenen: { number }, lang: number)
	welt, nacht, zu = w, istNacht, z
	Ra.zahl = {}
	moebel = deko
	if m.rk or Ra.aus then -- Raketenfeld: eigenes Maß, eigene Bauten, keine Räume
		plan = LEER
		return
	end
	local p = plaene[m]
	if not p then
		p = planen(m, w, tribuenen, lang)
		plaene[m] = p
		local liste = LISTE[m.n] or LISTE[w] or LISTE.hall
		for i, s in p.alle do
			s.art = liste[1 + (i - 1) % #liste]
			s.zweite = ((i - 1) // #liste) % 2 == 1
		end
	end
	plan = p
	local h = Instance.new("Model")
	h.Name = "Raeume"
	h.Parent = ord
	huelle = h
end
function Ra.stellen(): { Stelle }
	return plan.alle
end

-- Wo am unsichtbaren Körper Fenster sitzen (Mitte und Breite): client/Effekte.luau lässt Kugeln dort auf Glas einschlagen
local function fensterMerken(k: Part, s: Stelle)
	for _, w in s.fenster do
		local n = 1
		while k:GetAttribute("Fenster" .. n) do n += 1 end
		local o = (s.b * CFrame.new(w.x, 0, 0)).Position
		k:SetAttribute("Fenster" .. n, Vector3.new(o.X, w.b, o.Z))
	end
end
local function unsichtbar(k: Part)
	k.Transparency = 1
	k.CastShadow = false
end

-- Haus oder Block mit Räumen: Der Körper wird unsichtbar, an seine Stelle treten Platten in derselben Farbe
function Ra.koerper(p: any, k: Part)
	local e = plan.koerper[p]
	if not e then return end
	local f, m = k.Color, k.Material
	unsichtbar(k)
	stueck, ziel = "RaumHuelle", huelle
	local oben = e.decke + 0.2
	platte(e.basis, -e.L / 2, e.L / 2, oben, e.h, -e.B / 2, e.B / 2, f, m, true)
	for s = 1, 4 do
		local S1, D = if s < 3 then e.L else e.B, if s < 3 then e.B else e.L
		local b = e.basis * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[s], 0) * CFrame.new(0, 0, D / 2)
		local x = S1 / 2 - (if s < 3 then 0 else WAND)
		local st = e.seiten[s]
		wand(b, -x, x, oben, if st then st.fenster else {}, f, m)
	end
	for s = 1, 4 do
		local st = e.seiten[s]
		if st then
			raum(st)
			fensterMerken(k, st)
		end
	end
end
-- Hat dieses Haus Räume? Dann eine Frage: Trifft etwas mit den halben Maßen hb/hh an der Stelle cf (an der Wand, +Z nach draußen) ein Fenster?
function Ra.frage(p: any): ((cf: CFrame, hb: number, hh: number) -> boolean)?
	local e = plan.koerper[p]
	if not e then return nil end
	return function(cf: CFrame, hb: number, hh: number): boolean
		for _, st in e.seiten do
			local o = st.b:Inverse() * cf
			if math.abs(o.Position.Z) < 1 and o.LookVector.Z < -0.5 then
				for _, v in st.fenster do
					if math.abs(o.Position.X - v.x) < v.b / 2 + hb + 0.3 and o.Position.Y + hh > Ra.BRUESTUNG - 0.3 and o.Position.Y - hh < Ra.OBEN + 0.3 then return true end
				end
			end
		end
		return false
	end
end

-- Außenmauer (nr: Reihenfolge wie in Karten.bauen): zwischen den Räumen die volle Mauer, vor den Räumen eine Wand mit Fenstern
function Ra.mauer(nr: number, k: Part)
	local raeume = plan.mauer[nr]
	if not raeume then return end
	local f, m = k.Color, k.Material
	unsichtbar(k)
	stueck, ziel = "RaumHuelle", huelle
	local lang, hoch = math.max(k.Size.X, k.Size.Z), k.Size.Y
	local b = CFrame.new(k.Position.X, 0, k.Position.Z) * CFrame.Angles(0, ({ 0, PI, PI / 2, -PI / 2 })[nr], 0) * CFrame.new(0, 0, MAUER / 2)
	local inv = b:Inverse()
	local reihe: { { any } } = {}
	for _, s in raeume do table.insert(reihe, { (inv * s.b).Position.X, s }) end
	table.sort(reihe, function(u: { any }, v: { any }) return u[1] < v[1] end)
	local x = -lang / 2
	for _, e in reihe do
		local s: Stelle = e[2]
		local h = s.breit / 2 + 0.2
		platte(b, x, e[1] - h, 0, hoch, -MAUER, 0, f, m, true)
		wand(s.b, -h, h, hoch, s.fenster, f, m)
		platte(s.b, -h, h, s.decke + 0.16, s.decke + 0.5, -s.tief - 0.2, -WAND - 0.02, f, m, true) -- Dach des Raumes hinter der Mauer
		x = e[1] + h
	end
	platte(b, x, lang / 2, 0, hoch, -MAUER, 0, f, m, true)
	for _, e in reihe do
		raum(e[2])
		fensterMerken(k, e[2])
	end
end
-- Breite des Raumes in diesem Mauerfeld (Kulisse.wandzeug lässt die Stelle frei) oder nil
function Ra.mauerfeld(nr: number, feld: number): number?
	local l = plan.felder[nr]
	return if l then l[feld] else nil
end
-- Liegt dieser Ort hinter der Mauer dort, wo ein Raum steht? (Horizont.luau rückt Bäume und Bauten dann weiter weg)
function Ra.hinter(x: number, zz: number): boolean
	for _, l in plan.mauer do
		for _, s in l do
			local o = s.b:Inverse() * Vector3.new(x, 0, zz)
			if math.abs(o.X) < s.breit / 2 + 7 and o.Z < 1 and o.Z > -s.tief - 9 then return true end
		end
	end
	return false
end

-- Steht an diesem Ort (Kreis mit Radius r) etwas im Blickfeld eines Fensters? Pflanzen, Steine und Dinge am Wandfuß bleiben dort weg.
function Ra.imWeg(x: number, zz: number, r: number): boolean
	for _, s in plan.alle do
		local o = s.b.Position
		local dx, dz = x - o.X, zz - o.Z
		if dx * dx + dz * dz < 500 then
			local v, u = s.b.LookVector, s.b.RightVector
			local lz, lx = -(dx * v.X + dz * v.Z), dx * u.X + dz * u.Z
			if lz > -0.6 and lz < 10 + r then
				for _, w in s.fenster do
					if math.abs(lx - w.x) < w.b / 2 + 0.8 + lz * 0.2 + r then return true end
				end
			end
		end
	end
	return false
end

-- Berührt das Teil (Mitte q, Achsen a/b/c, halbe Maße h – alles im Raum der Stelle) den Quader mit Mitte m und halben Maßen e?
local function beruehrt(form: Enum.PartType, q: Vector3, a: Vector3, b: Vector3, c1: Vector3, h: Vector3, m: Vector3, e: Vector3): boolean
	local d = q - m
	if form == KUGEL then
		local x, y, z = math.max(math.abs(d.X) - e.X, 0), math.max(math.abs(d.Y) - e.Y, 0), math.max(math.abs(d.Z) - e.Z, 0)
		local r = math.min(h.X, h.Y, h.Z)
		return x * x + y * y + z * z < r * r
	end
	if math.abs(d.X) >= e.X + math.abs(a.X) * h.X + math.abs(b.X) * h.Y + math.abs(c1.X) * h.Z then return false end
	if math.abs(d.Y) >= e.Y + math.abs(a.Y) * h.X + math.abs(b.Y) * h.Y + math.abs(c1.Y) * h.Z then return false end
	if math.abs(d.Z) >= e.Z + math.abs(a.Z) * h.X + math.abs(b.Z) * h.Y + math.abs(c1.Z) * h.Z then return false end
	local function weite(n: Vector3): number
		return math.abs(n.X) * e.X + math.abs(n.Y) * e.Y + math.abs(n.Z) * e.Z
	end
	if math.abs(d:Dot(a)) >= h.X + weite(a) or math.abs(d:Dot(b)) >= h.Y + weite(b) or math.abs(d:Dot(c1)) >= h.Z + weite(c1) then return false end
	if form == KEIL then -- über der Schräge ist nichts (c1 zeigt nach vorn, zur flachen Seite)
		local n = (b * h.Z + c1 * h.Y).Unit
		if -d:Dot(n) >= weite(n) then return false end
	end
	return true
end

-- Zum Schluss: Schmuck, der doch vor einem Fenster hängt oder in einen Raum ragt, verschwindet. Senkrechte Platten und Leisten,
-- die weit über das Fenster hinausreichen, werden nur gekürzt – sie beginnen dann über dem Fenster.
function Ra.freiraeumen(deko: Instance)
	if #plan.alle == 0 then return end
	local u, o = Ra.BRUESTUNG, Ra.OBEN
	local invs: { CFrame }, innen: { { Vector3 } } = {}, {}
	for i, s in plan.alle do
		invs[i] = s.b:Inverse()
		innen[i] = { Vector3.new(0, (s.boden + s.decke) / 2 + 0.03, (-s.tief - WAND) / 2), Vector3.new(s.breit / 2, (s.decke - s.boden) / 2 - 0.03, (s.tief - WAND) / 2 - 0.02) }
	end
	for _, k in deko:GetDescendants() do
		Takt.punkt()
		if k:IsA("BasePart") and k.Name ~= "Raum" then
			local t = k :: Part
			local p, h = t.Position, t.Size / 2
			local r = h.Magnitude
			for i, s in plan.alle do
				local d = p - s.b.Position
				if d.X * d.X + d.Z * d.Z < (r + 14) * (r + 14) then
					local w = invs[i] * t.CFrame
					local q, a, b, c1 = w.Position, w.RightVector, w.UpVector, w.LookVector
					local form = if t.Shape == KUGEL or t.Shape == KEIL then t.Shape else Enum.PartType.Block
					local weg, kurz = beruehrt(form, q, a, b, c1, h, innen[i][1], innen[i][2]), false
					if not weg then
						for _, f in s.fenster do
							if beruehrt(form, q, a, b, c1, h, Vector3.new(f.x, (u + o) / 2 + 0.09, 0.65), Vector3.new(f.b / 2 + 0.12, (o - u) / 2 + 0.15, 1.15)) then
								weg = true
								kurz = b.Y > 0.999 and t.Shape ~= WALZE and form == Enum.PartType.Block and q.Y + h.Y > o + 2
							end
						end
					end
					if weg then
						if kurz then
							local oben = q.Y + h.Y
							-- dünne Rahmen beginnen etwas tiefer als die dickeren Tafeln davor
							local unten = o + 0.3 + math.min(h.X, h.Z) * 0.8
							t.Size = Vector3.new(h.X * 2, oben - unten, h.Z * 2)
							t.CFrame = t.CFrame * CFrame.new(0, (oben + unten) / 2 - q.Y, 0)
						else
							local e = t.Parent
							if e and e ~= deko and e:IsA("Model") then e:Destroy() else t:Destroy() end
						end
						break
					end
				end
			end
		end
	end
end

return Ra
