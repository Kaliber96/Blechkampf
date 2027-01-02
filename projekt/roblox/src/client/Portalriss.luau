--!strict
-- Portalriss (02.01., fünfte Fassung der Mitte): baut den Riss eines Portals – ein Loch in der Wirklichkeit, durch das man in eine andere Welt sieht. Hier steht nur, was wo hängt;
-- bewegt wird in Portalbild.luau. Der Riss steht mitten im Rahmen (server/Portalbau.luau) und man läuft durch ihn hindurch.
--   Bruchkante: Klötze und Scherben aus dem Stoff der Spielart, jede anders groß, dick und gekippt – kein Strich, keine Linie. Das Licht kommt aus dem Bruch dahinter:
--               Glutstücke stecken zwischen den Scherben, mal breit, mal nur ein Spalt. Von der Seite sieht man in dieselbe glühende Fuge
--   Welt:       ein dunkler Himmel (zwei feste Flächen), darin das glimmende Auge des Wirbels, am Boden die Umrisse der Karte (Portalwelt.luau) im Dunst. Portalbild schiebt alles gegen den Blick.
--               Es steht immer hinter der Öffnung, von welcher Seite man auch schaut: von hinten ist es derselbe Blick wie von vorn
--   Wirbel:     drei Scheiben aus gebogenen Lichtbahnen, hinten enger als vorn (Portalwirbel.luau)
--   Motiv:      das Wahrzeichen der Spielart als Standbild aus echten Körpern mit Lichtkante (Portalmotiv.luau)
--   Haut:       ein dünner, wabernder Schleier in der Öffnung, der sich einem entgegenwölbt
--   Krone:      das Wahrzeichen der Spielart (Portalkrone.luau) · Splitter: was darum schwebt
-- Achsen wie auf dem Server: X quer, Y hoch, −Z zur Mitte der Halle.
local PM = require(game:GetService("ReplicatedStorage").Shared.Portalmass)
local Leistung = require(script.Parent.Leistung)
local ST = require(script.Parent.Portalstoff)
local Krone = require(script.Parent.Portalkrone)
local Welt = require(script.Parent.Portalwelt)
local Wirbel = require(script.Parent.Portalwirbel)
local Motiv = require(script.Parent.Portalmotiv)
local R = {}

local traeger = ST.traeger
local FLECK, FLAMME, RAUCH = ST.FLECK, ST.FLAMME, ST.RAUCH
local V = Vector3.new
local PI = math.pi
local BLOCK, KEIL, WALZE = Enum.PartType.Block, Enum.PartType.Wedge, Enum.PartType.Cylinder

R.MITTE = V(0, 9, 0)
R.HINTEN = 1.5 -- so weit hinter der Öffnung steht der Himmel (die Randsteine sind dicker)
R.TIEFE = { 1.12, 0.66, 0.2 } -- Schattenrisse: fern, mittel, nah
-- Der Himmel: zwei feste Flächen, eine Platte und darüber ein auf die Spitze gestelltes Quadrat – zusammen der Umriss der Öffnung (Portalmass.UMRISS), gut einen halben Stud größer.
-- Feste Flächen statt Lichtbahnen: Durchsichtiges zeichnet Roblox nach Entfernung sortiert, dabei deckten Stücke des Himmels die Arme des Wirbels zu (waagerechte Kanten im Bild)
R.HIMMEL = { { V(15.4, 14.2, 0.1), CFrame.new(0, 7.2, 0) }, { V(10.6, 10.6, 0.1), CFrame.new(0.3, 13.1, 0.02) * CFrame.Angles(0, 0, math.pi / 4) } }
-- Zahlen je Stufe („Niedrig“, „Mittel“, „Hoch“)
R.SCHERBEN = { 0, 16, 34 }
R.KLOETZE = { 0, 7, 10 }
R.GLUT = { 4, 12, 18 }
R.KRONE = { 3, 8, 12 }
R.SPLITTER = { 0, 5, 21 }
R.ZIER = { 0, 0, 16 }

export type Knoten = { a: Attachment, x: number, y: number, z: number }
export type Splitter = { t: BasePart, lage: CFrame, aussen: Vector3, achse: Vector3, i: number, u: number, k: number, seite: number, gluht: boolean, kreis: number, gross: number, aus: number, hoch: number, dreh: number, fest: boolean }
export type Schatten = { t: BasePart, x: number, y: number, dreh: CFrame, e: number }
export type Riss = {
	leer: Part, basis: CFrame, himmel: { Part }, sonne: { Beam }, himmelteil: Part, weltteil: Part, weltlage: CFrame, dunst: { Beam }, haut: { Beam }, hautteil: Part, naht: { Knoten }, hof: { Beam }, aura: Beam, boden: Beam?,
	glut: { BasePart }, felsen: { BasePart }, kante: { Splitter }, krone: { Splitter }, splitter: { Splitter }, ruhende: { Splitter }, kreisende: { Splitter }, zier: { BasePart }, schatten: { Schatten }, szene: string?, weit: number, wirbel: Wirbel.Wirbel, motiv: Motiv.Stand?,
}

local saat = 1
local function ein(f: Color3): ColorSequence return ColorSequence.new(f) end
local function zufall(a: number, b: number): number
	saat = (saat * 16807) % 2147483647
	return a + (b - a) * (saat % 10007) / 10007
end

local function strahl(an: Instance, a: Attachment, b: Attachment, breit0: number, breit1: number, durch: number | NumberSequence, vorn: number): Beam
	local s = Instance.new("Beam")
	s.Attachment0, s.Attachment1 = a, b
	s.Width0, s.Width1 = breit0, breit1
	s.Transparency = if type(durch) == "number" then NumberSequence.new(durch) else durch
	s.LightEmission, s.LightInfluence = 1, 0
	s.Segments = 1 -- gerade Stücke: zwei Dreiecke je Bahn
	s.FaceCamera = false
	s.ZOffset = vorn
	s.Parent = an
	return s
end
local HOCH = CFrame.fromMatrix(V(), V(0, 1, 0), V(1, 0, 0)) -- Bahn läuft nach oben, ihre Breite liegt waagerecht
local function punkt(an: BasePart, x: number, y: number, z: number): Attachment
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.new(x, y, z) * HOCH
	a.Parent = an
	return a
end
local function bild(s: Beam, textur: string, lang: number, tempo: number)
	s.Texture, s.TextureMode, s.TextureLength, s.TextureSpeed = textur, Enum.TextureMode.Stretch, lang, tempo
end
local function teil(name: string, o: Instance, schatten: boolean?): Part
	local t = Instance.new("Part")
	t.Name = name
	t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, schatten == true
	t.TopSurface, t.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	t.Parent = o
	return t
end
-- Keil in der Ebene des Portals: Spitze zeigt nach hoch, die hohe Seite liegt bei hinten
local function lageKeil(p: Vector3, hoch: Vector3, hinten: Vector3): CFrame
	return CFrame.fromMatrix(p, hoch:Cross(hinten), hoch, hinten)
end

local function ding(t: BasePart, lage: CFrame, basis: CFrame, aussen: Vector3, i: number, u: number, k: number, gross: number, fest: boolean): Splitter
	t.CFrame = basis * lage
	return { t = t, lage = basis * lage, aussen = basis:VectorToWorldSpace(aussen), achse = V(zufall(-1, 1), zufall(-1, 1), zufall(-1, 1)).Unit, i = i, u = u, k = k, seite = if u > 0.5 then 1 else -1, gluht = false, kreis = 0,
		gross = gross, aus = 0, hoch = 0, dreh = 0, fest = fest }
end

-- Bruchkante: je Stück Rand eine Glut im Spalt, davor Klötze und Scherben in zwei Lagen (vorn und hinten gleich viele)
local function kanteBauen(r: Riss, s: number, o: Instance)
	local n = #PM.UMRISS - 1
	local basis = r.basis
	for i = 1, R.GLUT[s] do -- erst abwechselnd links und rechts von unten nach oben
		local seite = if i % 2 == 1 then -1 else 1
		local j = if s == 1 then i * 2 - 1 else (i - 1) // 2 + 1
		if s == 1 then j = math.min(n - 1, (i - 1) * 2 + 1) end
		local x, y, nx, ny, lang = PM.stueck(seite, j, math.min(n + 1, j + (if s == 1 then 2 else 1)))
		local dick = zufall(0.35, 1.05)
		local t = teil("Glut", o)
		t.Material = Enum.Material.Neon
		t.Size = V(dick, lang * zufall(0.92, 1.04), zufall(1, 1.7))
		t.CFrame = basis * CFrame.fromMatrix(V(x + nx * (dick * 0.5 + 0.12), y + ny * (dick * 0.5 + 0.12), zufall(-0.2, 0.2)), V(nx, ny, 0), V(-ny, nx, 0)) * CFrame.Angles(0, zufall(-0.15, 0.15), zufall(-0.12, 0.12))
		table.insert(r.glut, t)
	end
	for i = 1, R.KLOETZE[s] do
		local seite = if i % 2 == 1 then -1 else 1
		local j = (i - 1) // 2 * 2 % n + 1 + (if i % 4 < 2 then 0 else 1)
		local x, y, nx, ny, lang = PM.stueck(seite, math.min(j, n), math.min(j, n) + 1)
		local dick = zufall(1.3, 2.3)
		local t = teil("Bruchklotz", o, true)
		t.Size = V(dick, lang * zufall(0.55, 0.85), zufall(2.6, 4.4))
		local lage = CFrame.fromMatrix(V(x + nx * (dick * 0.5 + 0.55), y + ny * (dick * 0.5 + 0.55), zufall(-0.3, 0.3)), V(nx, ny, 0), V(-ny, nx, 0)) * CFrame.Angles(zufall(-0.12, 0.12), zufall(-0.35, 0.35), zufall(-0.3, 0.3))
		table.insert(r.felsen, t)
		table.insert(r.kante, ding(t, lage, basis, V(nx, ny, 0), i, if seite < 0 then y / 46 else 1 - y / 46, 0.35, dick, true))
	end
	for i = 1, R.SCHERBEN[s] do
		local seite = if i % 2 == 1 then -1 else 1
		local vorn = if i % 4 < 2 then -1 else 1
		local j = math.min(n, math.floor((i - 1) / R.SCHERBEN[s] * n) + 1)
		local x, y, nx, ny, lang = PM.stueck(seite, j, j + 1)
		local f = zufall(-0.42, 0.42)
		local h, b = zufall(1.4, 3.9), zufall(1.1, 2.5) -- hoch (nach außen) und breit (den Rand entlang)
		if i % 5 == 0 then h, b = h * 1.35, b * 1.2 end
		local hoch = V(nx * 0.95 - ny * f, ny * 0.95 + nx * f, 0).Unit
		local quer = V(-hoch.Y, hoch.X, 0) * (if i % 3 == 0 then 1 else -1)
		local p = V(x - ny * f * lang + nx * (h * 0.34 + 0.1), y + nx * f * lang + ny * (h * 0.34 + 0.1), vorn * zufall(1.1, 1.9))
		local t = teil("Scherbe", o, i % 2 == 0)
		t.Shape = KEIL
		t.Size = V(zufall(0.55, 1.5), h, b)
		local lage = lageKeil(p, hoch, quer) * CFrame.Angles(0, zufall(-0.45, 0.45), 0) * CFrame.Angles(vorn * zufall(-0.1, 0.34) * (if i % 3 == 0 then 1 else -1), 0, 0)
		table.insert(r.felsen, t)
		table.insert(r.kante, ding(t, lage, basis, V(nx, ny, vorn * 0.5), i, if seite < 0 then y / 46 else 1 - y / 46, zufall(0.5, 1), h, true))
	end
	for i = 1, R.KRONE[s] do
		local t = teil("Krone", o, true)
		table.insert(r.krone, ding(t, CFrame.new(), basis, V(0, 1, 0), i, 0.5, 1, 4, true))
	end
	-- was darum schwebt: innen größer, außen kleiner, ein Teil kreist um den Riss
	for i = 1, R.SPLITTER[s] do
		local u = (i - 0.5) / R.SPLITTER[s]
		local p, h = Krone.am(math.clamp(u, 0.03, 0.97), zufall(2.4, 5.4), 0)
		local seite = if i % 2 == 0 then 1 else -1
		p = V(p.X, math.max(1.2, p.Y), seite * zufall(1.6, 4.2))
		local gross = zufall(0.45, 1.5)
		local t = teil("Splitter", o)
		local hoch = V(h.X + zufall(-0.5, 0.5), h.Y + zufall(-0.4, 0.6), zufall(-0.5, 0.5)).Unit
		local quer = hoch:Cross(V(0, 0, 1)).Unit
		local d = ding(t, lageKeil(p, hoch, quer), basis, V(h.X, h.Y, seite * 0.6), i, u, zufall(0.8, 1.4), gross, false)
		d.gluht = i % 4 == 0
		if i % 4 == 3 then d.kreis = zufall(7.4, 9.6) end
		table.insert(r.splitter, d)
		table.insert(if d.kreis > 0 then r.kreisende else r.ruhende, d)
	end
end

-- Feinheiten am Gestell, die nur „Hoch“ zeigt, passend zur Bauart (Portalmass.ART): Rippen, Muttern, Schellen, Glut in den Schlitzen – vorn und hinten dieselben.
-- rechts?, Glied, Anteil, quer nach außen, Maße (quer, entlang, tief), Art (g glüht, d dunkel, r Rost, w dunkle Walze quer durch)
type Zier = { any }
local ZIER: { [string]: { Zier } } = {
	traeger = {
		{ false, 1, 0.24, 0, V(4.2, 0.45, 5.3), "r" }, { false, 1, 0.6, 0, V(4.2, 0.45, 5.3), "d" }, { false, 2, 0.5, 0, V(3.7, 0.4, 4.5), "r" }, { false, 3, 0.45, 0, V(3, 0.4, 3.9), "d" },
		{ true, 1, 0.3, 0, V(3.9, 0.45, 5), "r" }, { true, 1, 0.68, 0, V(3.9, 0.45, 5), "d" }, { true, 2, 0.5, 0, V(3.1, 0.4, 4.1), "r" },
		{ false, 1, 0.42, 0, V(1.1, 1.6, 2.2), "g" }, { true, 1, 0.49, 0, V(1, 1.4, 2), "g" }, { false, 2, 0.24, 0, V(0.9, 1.2, 1.9), "g" },
		{ false, 1, 1, 0, V(1.5, 6.4, 1.5), "w" }, { true, 1, 1, 0, V(1.3, 5.8, 1.3), "w" }, { false, 2, 1, 0, V(1.2, 5.4, 1.2), "w" },
		{ false, 1, 0.12, 2.5, V(1.1, 0.8, 5), "d" }, { true, 1, 0.12, 2.3, V(1.1, 0.8, 4.6), "d" }, { true, 2, 1, 0, V(1.1, 4.4, 1.1), "w" },
	},
	hydraulik = {
		{ false, 1, 0.1, 1.73, V(3, 0.6, 3), "d" }, { false, 1, 0.6, 1.73, V(3, 0.7, 3), "d" }, { false, 2, 0.6, 1.54, V(2.7, 0.7, 2.7), "d" }, { false, 3, 0.6, 1.28, V(2.2, 0.6, 2.2), "d" },
		{ true, 1, 0.6, 1.6, V(2.7, 0.7, 2.7), "d" }, { true, 2, 0.6, 1.34, V(2.3, 0.6, 2.3), "d" },
		{ false, 1, 0.34, -1.4, V(1.2, 0.7, 4), "g" }, { false, 2, 0.5, -1.3, V(1, 2.2, 3.3), "g" }, { true, 1, 0.34, -1.35, V(1.1, 0.7, 3.7), "g" }, { true, 2, 0.5, -1.1, V(0.9, 1.8, 3.05), "g" },
		{ false, 1, 1, 0, V(1.9, 6.3, 1.9), "w" }, { true, 1, 1, 0, V(1.7, 5.8, 1.7), "w" }, { false, 2, 1, 0, V(1.6, 5.5, 1.6), "w" },
		{ false, 1, 0.78, -1.4, V(3, 0.5, 4.1), "r" }, { true, 1, 0.8, -1.3, V(2.8, 0.5, 3.8), "r" }, { false, 3, 0.36, -1, V(2.3, 0.5, 3), "r" },
	},
	kette = {
		{ false, 1, 1, 0, V(3.6, 4.2, 3.6), "w" }, { true, 1, 1, 0, V(3.2, 3.8, 3.2), "w" }, { false, 1, 1, 0, V(1.4, 6.4, 1.4), "w" }, { true, 1, 1, 0, V(1.3, 5.9, 1.3), "w" },
		{ false, 2, 1, 0, V(2.6, 3.6, 2.6), "w" }, { false, 2, 1, 0, V(1.2, 4.8, 1.2), "w" }, { true, 2, 1, 0, V(2, 3.6, 2), "w" },
		{ false, 1, 0.2, 0.1, V(3.4, 0.5, 5.8), "g" }, { false, 1, 0.3, 0.1, V(2.6, 0.4, 5.8), "g" }, { true, 1, 0.2, 0.1, V(3.1, 0.5, 5.4), "g" }, { true, 1, 0.3, 0.1, V(2.4, 0.4, 5.4), "g" },
		{ false, 1, 0.62, 0.1, V(4.4, 0.8, 5.9), "r" }, { true, 1, 0.62, 0.1, V(4.1, 0.8, 5.5), "r" }, { false, 1, 0.06, 0.1, V(6, 0.8, 6.2), "d" }, { true, 1, 0.06, 0.1, V(5.6, 0.8, 5.8), "d" }, { false, 3, 1, 0, V(1.6, 3.6, 1.6), "w" },
	},
}
local function zierBauen(r: Riss, nr: number, s: number, o: Instance)
	local l = ZIER[PM.ART[PM.REIHE[nr]] or "traeger"]
	for i = 1, math.min(#l, R.ZIER[s]) do
		local q: any = l[i]
		local art = q[6]
		local t = teil(if art == "g" then "Zierglut" else "Zier", o)
		t.Material = if art == "g" then Enum.Material.Neon elseif art == "r" then Enum.Material.CorrodedMetal else Enum.Material.Metal
		t.Color = if art == "r" then Color3.fromRGB(118, 74, 52) else Color3.fromRGB(44, 47, 56)
		local lage = r.basis * PM.amArm(q[1], q[2], q[3], q[4])
		if art == "w" then
			t.Shape = WALZE
			t.Size = V(q[5].Y, q[5].X, q[5].Z)
			t.CFrame = lage * CFrame.Angles(0, PI / 2, 0)
		else
			t.Size = q[5]
			t.CFrame = lage
		end
		table.insert(r.zier, t)
	end
end

-- Baut alles; Farben setzt R.faerben, die Welt dahinter R.welt. basis: Mitte am Boden
function R.bauen(basis: CFrame, nr: number, o: Instance): Riss
	local s = math.clamp(Leistung.stufe, 1, 3)
	saat = 41 + nr * 977
	local leer = traeger("Rissleere", basis, V(1, 1, 1), o)
	local himmel: { Part } = {}
	for i, q in R.HIMMEL do
		local h = teil("Risshimmel", o)
		h.Material = Enum.Material.Neon -- unabhängig vom Licht der Halle; dunkel gefärbt glüht es nicht
		h.Size, h.CFrame = q[1] :: Vector3, basis * q[2] :: CFrame
		himmel[i] = h
	end
	-- „Niedrig“ bewegt nichts: Dort trägt die Platte auch, was sonst am eigenen Träger hängt
	local weltteil = if s == 1 then himmel[1] else traeger("Rissdunst", basis, V(1, 1, 1), o)
	local weltlage = if s == 1 then (R.HIMMEL[1][2] :: CFrame):Inverse() * CFrame.new(0, 0, -0.2) else CFrame.new()
	local r: Riss = { leer = leer, weltteil = weltteil, weltlage = weltlage, basis = basis, himmel = himmel, sonne = {}, himmelteil = himmel[1], dunst = {}, haut = {}, hautteil = leer, naht = {}, hof = {}, aura = nil :: any, boden = nil, glut = {}, felsen = {}, kante = {}, krone = {},
		splitter = {}, ruhende = {}, kreisende = {}, zier = {}, schatten = {}, szene = nil, weit = -1, wirbel = nil :: any, motiv = nil }
	-- Das Auge des Wirbels: ein weiter Schein und darin ein kleiner, heller – ganz hinten, hinter Umrissen und Armen
	for i = 1, if s == 1 then 1 else 2 do
		local g = strahl(weltteil, punkt(weltteil, 0, 2, 0.1), punkt(weltteil, 0, 12, 0.1), 10, 10, 0.1, -0.3)
		bild(g, FLECK, 1, 0)
		table.insert(r.sonne, g)
	end
	-- Haut: wabernder Schleier, wölbt sich nach vorn
	if s >= 3 then
		local h = traeger("Risshaut", basis, V(1, 1, 1), o)
		r.hautteil = h
		for i = 1, 3, 2 do
			local x = (i - 2) * 3.7
			local a, b = punkt(h, x * 0.8, 0.8, 0), punkt(h, x * 0.55 + 0.1, 15.8, 0)
			a.CFrame *= CFrame.Angles(0, 0.6, 0) -- die Bahn verlässt den Boden schräg nach vorn und kommt oben zurück
			b.CFrame *= CFrame.Angles(0, -0.6, 0)
			local b1 = strahl(h, a, b, 5.6, 4.2, ST.reihe(0, 1, 0.18, 0.62, 0.7, 0.66, 1, 1), 0.1)
			b1.Segments = 6
			b1.CurveSize0, b1.CurveSize1 = 5, 5
			bild(b1, FLAMME, 1.7, if i == 1 then 0.07 else -0.11)
			table.insert(r.haut, b1)
		end
	end
	if s >= 2 then
		-- Dunst zwischen fern und nah
		for i = 1, s do
			local x = ({ -2.6, 2.8, 0.2 })[i]
			local z = ({ 0.42, 0.42, 0.9 })[i]
			local b2 = strahl(weltteil, punkt(weltteil, x, 0.6, z - R.HINTEN), punkt(weltteil, x * 0.7, ({ 9, 10.5, 5.6 })[i], z - R.HINTEN), if i == 3 then 11.5 else 7.4, if i == 3 then 10 else 5,
				if i == 3 then ST.reihe(0, 0.12, 0.4, 0.5, 1, 1) else ST.reihe(0, 0.35, 0.4, 0.55, 1, 1), 0) -- der vorderste liegt als Bodennebel über Geröll und Füßen der Umrisse
			b2.LightEmission = 0.35
			b2.Segments = 3 -- (sonst zeigte Roblox vom Verlauf nur Anfang und Ende)
			bild(b2, RAUCH, 1, ({ 0.03, -0.04, 0.02 })[i])
			table.insert(r.dunst, b2)
		end
	end
	-- Lichthof: weicher Schein, der aus dem Bruch über die Kante quillt
	local n = #PM.UMRISS
	for i = 1, n do table.insert(r.naht, { a = punkt(leer, PM.UMRISS[i][2] - 0.4, PM.UMRISS[i][1], 0), x = PM.UMRISS[i][2] - 0.4, y = PM.UMRISS[i][1], z = 0 }) end
	for i = n, 1, -1 do table.insert(r.naht, { a = punkt(leer, PM.UMRISS[i][3] + 0.4, PM.UMRISS[i][1], 0), x = PM.UMRISS[i][3] + 0.4, y = PM.UMRISS[i][1], z = 0 }) end
	if s >= 2 then
		for i = 1, #r.naht - 1, 2 do -- lange Stücke über zwei Ecken: sie folgen dem Rand nur ungefähr, sonst zeichneten sie seine Zacken als Linie nach
			local k = math.min(#r.naht, i + 2)
			local h = strahl(leer, r.naht[i].a, r.naht[k].a, zufall(3.4, 5), zufall(3.4, 5), 0.5, 0.6)
			h.FaceCamera = true
			bild(h, FLECK, 0.06, 0)
			h:SetTextureOffset(0.5)
			table.insert(r.hof, h)
		end
	end
	-- Hinter dem Riss glüht die Luft
	r.aura = strahl(leer, punkt(leer, 0.2, -3, 0), punkt(leer, 0.2, 27, 0), 26, 22, 0.55, -4)
	r.aura.FaceCamera = true
	bild(r.aura, FLECK, 1, 0)
	-- Licht auf dem Boden (die Bahn liegt flach: ihre Breite zeigt quer)
	if s >= 2 then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame = CFrame.fromMatrix(V(0, 0.72, -13), V(0, 0, 1), V(1, 0, 0)), CFrame.fromMatrix(V(0, 0.72, 13), V(0, 0, 1), V(1, 0, 0))
		a.Parent, b.Parent = leer, leer
		local l = strahl(leer, a, b, 24, 24, 0.5, 0)
		bild(l, FLECK, 1, 0)
		r.boden = l
	end
	r.wirbel = Wirbel.bauen(basis, s, o, weltteil, weltlage * CFrame.new(0, 0, -R.HINTEN + 0.2))
	kanteBauen(r, s, o)
	zierBauen(r, nr, s, o)
	for i = 1, Welt.MENGE[s] do
		local t = teil("Schatten", o)
		t.Material = Enum.Material.Neon -- Neon: unabhängig vom Licht der Halle; dunkel gefärbt bleibt es dunkel
		table.insert(r.schatten, { t = t, x = 0, y = 0, dreh = CFrame.new(), e = 3 })
	end
	return r
end

-- Der Himmel, das Auge des Wirbels und die Umrisse einer Kartenwelt, in den Farben der Spielart
function R.welt(r: Riss, th: string?, st: ST.Stoff)
	local sz = Welt.szene(th)
	r.szene = th
	local licht, mitte, oben = st.himmel[3], st.himmel[2], st.himmel[1]
	local A = Wirbel.MITTE
	-- Der Grund ist dunkel, das Auge legt seinen Schein darauf: Der Blick fällt in die Tiefe, und nichts ist weiß
	for _, h in r.himmel do h.Color = mitte:Lerp(oben, 0.5) end
	for i, b in r.sonne do
		local g = if i == 1 then 21 else 8
		local a0, a1 = b.Attachment0, b.Attachment1
		if a0 and a1 then a0.CFrame, a1.CFrame = r.weltlage * CFrame.new(0, A - g / 2, 0.1) * HOCH, r.weltlage * CFrame.new(0, A + g / 2, 0.1) * HOCH end
		b.Width0, b.Width1 = math.min(g, 15.4), math.min(g, 15.4)
		b.Color = ein(if i == 1 then mitte:Lerp(licht, 0.3) else licht:Lerp(mitte, 0.12))
	end
	for i, b in r.dunst do b.Color, b.Brightness = ein(mitte:Lerp(if i == 3 then licht else oben, if i == 3 then 0.3 else 0.2)), 0.8 end
	local team = st.kante2
	local teile = Welt.auswahl(sz, #r.schatten)
	for i, x in r.schatten do
		local q = teile[i]
		local t = x.t :: Part
		if not q then t.Transparency = 1; continue end
		local e, form, w, ton = q[1] :: number, q[2] :: string, math.rad(q[7] or 0), q[8]
		x.e, x.x, x.y = e, q[3], q[4]
		local tief = 0.3 - i * 0.01 -- jedes anders tief: Zwei Flächen an derselben Stelle flimmerten ineinander
		if ton then tief += 0.2 end -- Lichter stehen vor ihrem Haus
		if form == "o" then
			t.Shape, t.Size = WALZE, V(tief * 0.6, q[5], q[6])
			x.dreh = CFrame.Angles(0, PI / 2, 0)
		elseif form == "b" then
			t.Shape, t.Size = BLOCK, V(q[5], q[6], tief)
			x.dreh = CFrame.Angles(0, 0, w)
		else
			t.Shape, t.Size = KEIL, V(tief, q[6], q[5])
			x.dreh = CFrame.Angles(0, 0, w) * CFrame.Angles(0, if form == "k" then PI / 2 else -PI / 2, 0)
		end
		-- Luftperspektive: das Ferne fast so hell wie der Himmel dahinter, das Nahe dunkel – aber nie schwarz
		local f = mitte:Lerp(st.schatten, ({ 0.34, 0.54, 0.78 })[e])
		if ton == 1 then f = sz.a:Lerp(st.kante, 0.35) elseif ton == 2 then f = sz.b:Lerp(st.kante, 0.35) elseif ton == 3 then f = mitte:Lerp(licht, 0.25)
		elseif team then f = f:Lerp(if x.x < 0 then st.kante else team, 0.2 * (3 - e) + 0.06) end
		t.Color, t.Transparency = f, 0
	end
end

-- Die Öffnung reißt weiter auf (weit 0 = Ruhe, 1 = eben ist jemand hindurch): Die Glut quillt breiter aus dem Bruch
function R.reissen(r: Riss, weit: number)
	for i, k in r.naht do
		local m = 1 + weit * (0.06 + 0.3 * math.exp(-((k.y - 5) / 6) ^ 2))
		k.a.CFrame = CFrame.new(k.x * m, k.y, 0) * HOCH
		if i % 2 == 1 and r.hof[(i + 1) // 2] then r.hof[(i + 1) // 2].Width0 = 4.2 + weit * 2.4 end
	end
end

-- 0 = die Welt ist zu sehen, 1 = man schaut hindurch in die Halle dahinter (solange man selbst oder die Kamera im Riss steckt)
function R.oeffnen(r: Riss, wie: number)
	for _, h in r.himmel do h.LocalTransparencyModifier = wie end
	for _, l in { r.sonne, r.dunst } do
		for _, b in l do b.LocalTransparencyModifier = wie end
	end
	for _, b in r.haut do b.LocalTransparencyModifier = if wie > 0.95 then 0.94 else wie * 0.75 end
	-- Steckt die Kamera selbst im Riss, färbten Schein und Lichthof sonst das ganze Bild
	r.aura.LocalTransparencyModifier = if wie > 0.95 then 1 else wie * 0.8
	for _, b in r.hof do b.LocalTransparencyModifier = if wie > 0.95 then 0.8 else 0 end
	for _, x in r.schatten do x.t.LocalTransparencyModifier = wie end
	Wirbel.oeffnen(r.wirbel, wie)
	if r.motiv then Motiv.oeffnen(r.motiv, wie) end
end

-- Feinheiten, die man aus der Ferne nicht sieht
function R.fein(r: Riss, an: boolean)
	for _, b in r.haut do b.Enabled = an end
end

-- Farben, Stoffe und Wahrzeichen der Spielart
function R.faerben(r: Riss, st: any, modus: string?)
	local k1, k2, kern = st.kante, st.kante2 or st.kante, st.kern
	for i, t in r.glut do
		local f = if i % 2 == 1 then k1 else k2 -- (ungerade = links)
		t.Color = f:Lerp(kern, if i % 5 == 0 then 0.5 elseif i % 3 == 0 then 0.22 else 0.04)
	end
	for i, t in r.felsen do
		local links = r.basis:PointToObjectSpace(t.Position).X < 0
		local f = st.fels[i % 2 + 1]
		t.Material, t.Reflectance = st.felsstoff, st.felsglanz or 0
		t.Color = f:Lerp(if links then k1 else k2, (if st.kante2 then 0.34 else 0.1) + (if i % 6 == 0 then 0.28 else 0)) -- jede sechste Scherbe ist frisch gebrochen und trägt mehr Farbe
	end
	for _, b in r.haut do b.Color = ein(ST.glutton(k1:Lerp(k2, 0.5):Lerp(kern, 0.3))) end
	for i, b in r.hof do b.Color, b.Brightness = ein(if i <= #r.hof / 2 then k1 else k2), 1 end
	r.aura.Color, r.aura.Brightness = ein(k1:Lerp(k2, 0.5)), 0.5
	local l = r.boden
	if l then l.Color, l.Brightness = ein(k1:Lerp(k2, 0.5)), 0.6 end
	for _, t in r.zier do
		if t.Name == "Zierglut" then t.Color = if r.basis:PointToObjectSpace(t.Position).X < 0 then k1 else k2 end
	end
	Wirbel.faerben(r.wirbel, st)
	r.motiv = Motiv.bauen(modus or "dm", st, math.clamp(Leistung.stufe, 1, 3), r.leer.Parent :: Instance, r.motiv)
	for i, x in r.krone do
		local q = Krone.zacke(modus, i)
		local t = x.t :: Part
		t.Shape, t.Size = q.form, Krone.groesse(q)
		t.Material, t.Color, t.Reflectance, t.Transparency = q.m, q.f, q.glanz or 0, q.durch or 0
		x.lage = r.basis * Krone.lage(q)
		x.aussen = r.basis:VectorToWorldSpace(q.h)
		x.k = q.k or 1
		x.u = if q.p.X < 0 then q.p.Y / 46 else 1 - q.p.Y / 46
		x.seite = if q.p.X < 0 then -1 else 1
		x.aus, x.hoch, x.dreh = 0, 0, 0
		t.CFrame = x.lage
	end
	for _, x in r.splitter do
		local t = x.t :: Part
		local f = st.farben[(x.i * 7) % #st.farben + 1]
		if st.kante2 then f = if x.seite < 0 then st.farben[1] else st.farben[2] end
		local h = x.gross
		if x.gluht then
			t.Material, t.Color, t.Transparency, t.Reflectance = Enum.Material.Neon, if st.kante2 and x.seite > 0 then st.kante2 else st.glut, 0, 0
		else
			t.Material, t.Color, t.Transparency, t.Reflectance = st.stoff, f, st.durch or 0, st.glanz
		end
		if st.rund then t.Shape, t.Size = WALZE, V(0.6 + h, 0.22 + h * 0.22, 0.22 + h * 0.22)
		elseif st.platte and x.i % 3 ~= 0 then t.Shape, t.Size = BLOCK, V(0.18 + h * 0.05, h, h * 0.7)
		else t.Shape, t.Size = KEIL, V(math.max(0.16, h * (0.2 + (x.i % 5) * 0.05)), h * 1.2, h * (0.5 + (x.i % 4) * 0.1)) end
	end
end
return R
